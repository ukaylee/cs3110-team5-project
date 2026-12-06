open Trip_tab
open Js_of_ocaml

(** [render ~refresh] displays a form for building an itemized bill. On
    successful submission, it updates the trip, refreshes the dashboard, and
    displays a new empty form. *)
let rec render ~refresh =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let travelers = Trip.travelers (Web_session.trip ()) in

  if travelers = [] then
    Dom_helpers.append container
      (Ui.notice "Add at least one traveler before creating a bill.")
  else
    let items : Split.item list ref = ref [] in
    let feedback = Ui.container () in
    let draft_feedback = Ui.container () in

    let show_error target message =
      Dom_helpers.set_element_text target "";
      Dom_helpers.append target (Ui.error_message message)
    in

    let description = Ui.text_input ~placeholder:"Dinner" () in
    Dom_helpers.append container (Ui.field ~label:"Description" description);

    let payer =
      Ui.dropdown
        (("", "Choose traveler")
        :: List.map (fun person -> (person, person)) travelers)
    in
    Dom_helpers.append container (Ui.field ~label:"Paid by" payer);

    let category =
      Ui.dropdown
        (("", "Choose category")
        :: List.map
             (fun category ->
               let name = Types.category_to_string category in
               (name, name))
             Types.all_categories)
    in
    Dom_helpers.append container (Ui.field ~label:"Category" category);

    (* Blank tax and tip inputs count as zero. *)
    let tax = Ui.number_input ~placeholder:"0.00" () in
    Dom_helpers.append container (Ui.field ~label:"Tax ($)" tax);

    let tip = Ui.number_input ~placeholder:"0.00" () in
    Dom_helpers.append container (Ui.field ~label:"Tip ($)" tip);

    let items_heading = Ui.container ~class_name:"subsection-heading" () in
    Dom_helpers.set_element_text items_heading "Items on this bill";
    Dom_helpers.append container items_heading;

    let item_list = Ui.container () in
    Dom_helpers.append container item_list;

    let parse_optional_amount input field_name =
      let text = String.trim (Ui.input_value input) in
      if text = "" then Ok Money.zero
      else
        match Money.of_string text with
        | Some amount -> Ok amount
        | None ->
            Error
              ("Enter a valid nonnegative " ^ field_name ^ " amount in dollars.")
    in

    let validated_amounts () =
      match parse_optional_amount tax "tax" with
      | Error message -> Error message
      | Ok tax_amount -> (
          match parse_optional_amount tip "tip" with
          | Error message -> Error message
          | Ok tip_amount -> Ok (tax_amount, tip_amount))
    in

    let validated_fields () =
      if Ui.dropdown_value payer = "" then
        Error "Choose a traveler to pay the bill."
      else
        match Types.category_of_string (Ui.dropdown_value category) with
        | None -> Error "Choose a category."
        | Some chosen_category -> (
            match validated_amounts () with
            | Error message -> Error message
            | Ok (tax_amount, tip_amount) ->
                Ok (tax_amount, tip_amount, chosen_category))
    in

    let total_display = Ui.container () in
    total_display##setAttribute
      (Js.string "style")
      (Js.string
         "border-top: 1px solid #aeb9b5; margin-top: 22px; margin-bottom: \
          18px; padding: 20px 0 4px; font-size: 13px;");

    (* A preview checks the draft without changing the stored trip. *)
    let update_summary () =
      Dom_helpers.set_element_text feedback "";
      Dom_helpers.set_element_text draft_feedback "";

      match validated_amounts () with
      | Error message -> Dom_helpers.set_element_text total_display message
      | Ok (tax_amount, tip_amount) -> (
          let subtotal =
            Money.sum (List.map (fun (item : Split.item) -> item.price) !items)
          in
          let total = Money.add subtotal (Money.add tax_amount tip_amount) in
          Dom_helpers.set_element_text total_display
            (Printf.sprintf "Subtotal + tax + tip: $%s" (Money.to_string total));

          if !items <> [] && Ui.dropdown_value payer <> "" then
            match Types.category_of_string (Ui.dropdown_value category) with
            | None -> ()
            | Some chosen_category -> (
                let draft_bill : Split.bill =
                  { items = !items; tax = tax_amount; tip = tip_amount }
                in
                match
                  Session.add_bill (Web_session.get ()) "Draft bill"
                    (Ui.dropdown_value payer) chosen_category draft_bill
                with
                | Ok _ -> ()
                | Error message ->
                    show_error draft_feedback
                      ("This bill cannot be submitted yet: " ^ message)))
    in

    (* Only the item rows are redrawn; the rest of the form stays filled in. *)
    let rec redraw_items () =
      Dom_helpers.set_element_text item_list "";

      if !items = [] then
        Dom_helpers.append item_list (Ui.notice "No items added yet.")
      else
        List.iteri
          (fun index (item : Split.item) ->
            let row = Ui.container ~class_name:"list-row" () in
            row##setAttribute (Js.string "style")
              (Js.string "align-items: flex-start;");

            let details = Ui.container () in
            details##setAttribute (Js.string "style")
              (Js.string "flex: 1; min-width: 0;");

            let name = Ui.container () in
            Dom_helpers.set_element_text name item.name;

            let sharers = Ui.container () in
            Dom_helpers.set_element_text sharers
              ("Shared by: " ^ String.concat ", " item.participants);
            sharers##setAttribute (Js.string "style")
              (Js.string "color: #65716d; font-size: 12px; margin-top: 3px;");

            Dom_helpers.append details name;
            Dom_helpers.append details sharers;

            let price = Ui.container () in
            Dom_helpers.set_element_text price ("$" ^ Money.to_string item.price);
            price##setAttribute (Js.string "style")
              (Js.string "font-weight: 600; white-space: nowrap;");

            let remove = Ui.button ~class_name:"button-remove" "Remove" in

            Dom_helpers.append row details;
            Dom_helpers.append row price;
            Dom_helpers.append row remove;
            Dom_helpers.append item_list row;

            Ui.on_click remove (fun () ->
                items := List.filteri (fun i _ -> i <> index) !items;
                redraw_items ()))
          !items;

      update_summary ()
    in

    (* The mockup uses a light inset editor, not the shared dark sage card. *)
    let editor = Ui.container () in
    editor##setAttribute (Js.string "style")
      (Js.string
         "background: #f4f6f5; border: 1px solid #e1e7e4; padding: 16px; \
          margin: 20px 0 14px;");

    let editor_heading = Ui.container () in
    Dom_helpers.set_element_text editor_heading "Add an item";
    editor_heading##setAttribute
      (Js.string "style")
      (Js.string
         "font-size: 11px; font-weight: 700; letter-spacing: 1.5px; \
          text-transform: uppercase; margin-bottom: 12px;");
    Dom_helpers.append editor editor_heading;

    (* Item and price sit next to each other. *)
    let field_row = Ui.container () in
    field_row##setAttribute (Js.string "style")
      (Js.string "display: flex; gap: 12px; align-items: flex-start;");

    let item_name = Ui.text_input ~placeholder:"Pizza" () in
    let name_field = Ui.field ~label:"Item" item_name in
    name_field##setAttribute (Js.string "style")
      (Js.string "flex: 2; min-width: 0; margin-bottom: 12px;");

    let item_price = Ui.number_input ~placeholder:"0.00" () in
    let price_field = Ui.field ~label:"Price ($)" item_price in
    price_field##setAttribute (Js.string "style")
      (Js.string "flex: 1; min-width: 0; margin-bottom: 12px;");

    Dom_helpers.append field_row name_field;
    Dom_helpers.append field_row price_field;
    Dom_helpers.append editor field_row;

    let sharers_label = Ui.container () in
    Dom_helpers.set_element_text sharers_label "Who shared it?";
    sharers_label##setAttribute
      (Js.string "style")
      (Js.string
         "font-size: 11px; font-weight: 600; letter-spacing: 1px; \
          text-transform: uppercase; color: #65716d; margin: 4px 0 10px;");
    Dom_helpers.append editor sharers_label;

    let traveler_buttons = Ui.container () in
    traveler_buttons##setAttribute
      (Js.string "style")
      (Js.string
         "display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 16px;");

    let set_traveler_button_style button selected =
      let colors =
        if selected then
          "background: #262626; color: #ffffff; border: 1px solid #262626;"
        else "background: #ffffff; color: #262626; border: 1px solid #d5ddda;"
      in
      button##setAttribute (Js.string "style")
        (Js.string
           (colors
          ^ "padding: 8px 12px; font-size: 12px; font-weight: 400; \
             letter-spacing: 0; text-transform: none;"))
    in

    let sharer_buttons =
      List.map
        (fun person ->
          let selected = ref false in
          let button = Ui.button person in
          set_traveler_button_style button false;
          Dom_helpers.append traveler_buttons button;

          Ui.on_click button (fun () ->
              selected := not !selected;
              set_traveler_button_style button !selected);

          (person, selected, button))
        travelers
    in
    Dom_helpers.append editor traveler_buttons;

    let add_item = Ui.button ~class_name:"button-outline" "+ Add Item" in
    Dom_helpers.append editor add_item;
    Dom_helpers.append container editor;

    Dom_helpers.append container total_display;
    Dom_helpers.append container draft_feedback;
    Dom_helpers.append container feedback;

    let submit = Ui.button ~class_name:"button-full" "Add Bill" in
    submit##setAttribute (Js.string "style") (Js.string "margin-top: 18px;");
    Dom_helpers.append container submit;

    let on_amount_change _ =
      update_summary ();
      Js._true
    in
    tax##.oninput := Dom_html.handler on_amount_change;
    tip##.oninput := Dom_html.handler on_amount_change;

    payer##.onchange :=
      Dom_html.handler (fun _ ->
          update_summary ();
          Js._true);

    category##.onchange :=
      Dom_html.handler (fun _ ->
          update_summary ();
          Js._true);

    Ui.on_click add_item (fun () ->
        Dom_helpers.set_element_text feedback "";

        let name = String.trim (Ui.input_value item_name) in
        let participants =
          sharer_buttons
          |> List.filter (fun (_, selected, _) -> !selected)
          |> List.map (fun (person, _, _) -> person)
        in

        if name = "" then show_error feedback "Enter an item name."
        else
          match Money.of_string (Ui.input_value item_price) with
          | None -> show_error feedback "Enter a valid nonnegative item price."
          | Some price ->
              if participants = [] then
                show_error feedback
                  "Select at least one traveler for this item."
              else
                let item : Split.item = { name; price; participants } in
                items := !items @ [ item ];
                item_name##.value := Js.string "";
                item_price##.value := Js.string "";

                List.iter
                  (fun (_, selected, button) ->
                    selected := false;
                    set_traveler_button_style button false)
                  sharer_buttons;

                redraw_items ());

    Ui.on_click submit (fun () ->
        Dom_helpers.set_element_text feedback "";
        Dom_helpers.set_element_text draft_feedback "";

        let entered_description = String.trim (Ui.input_value description) in

        if entered_description = "" then
          show_error feedback "Enter a bill description."
        else if !items = [] then show_error feedback "Add at least one item."
        else
          match validated_fields () with
          | Error message -> show_error feedback message
          | Ok (tax_amount, tip_amount, chosen_category) -> (
              let bill : Split.bill =
                { items = !items; tax = tax_amount; tip = tip_amount }
              in
              match
                Web_session.update (fun session ->
                    Session.add_bill session entered_description
                      (Ui.dropdown_value payer) chosen_category bill)
              with
              | Ok () ->
                  refresh ();
                  render ~refresh
              | Error message -> show_error feedback message));

    redraw_items ()
