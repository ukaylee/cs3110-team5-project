open Trip_tab
open Js_of_ocaml

let category_label = function
  | Types.Travel -> "Travel"
  | Types.Lodging -> "Lodging"
  | Types.Dining -> "Dining"
  | Types.Shopping -> "Shopping"
  | Types.Other -> "Other"

(** [option_label expense] is the text shown for [expense] in the dropdown, e.g.
    ["#3 Souvenirs — $15.00"]. *)
let option_label expense =
  Printf.sprintf "#%d %s — $%s" (Expense.id expense)
    (Expense.description expense)
    (Money.to_string (Expense.total expense))

(** [collect results] is [Ok values] if every element of [results] is [Ok v], in
    order, and otherwise the first [Error msg] encountered. *)
let rec collect = function
  | [] -> Ok []
  | Error msg :: _ -> Error msg
  | Ok value :: rest -> (
      match collect rest with
      | Ok values -> Ok (value :: values)
      | Error msg -> Error msg)

(** [equal_shares total participants] is the result of splitting [total] evenly
    among [participants] using {!Money.split_evenly}, or [Error msg] if
    [participants] is empty. *)
let equal_shares total participants =
  if participants = [] then
    Error "Select at least one traveler to split this expense with."
  else
    let amounts = Money.split_evenly total (List.length participants) in
    Ok (List.combine participants amounts)

(** [exact_shares total inputs] reads one optional amount per [(person, input)]
    pair in [inputs] (a blank input means that person has no share), and is
    [Ok shares] if every entered amount is valid and the shares sum to exactly
    [total], or [Error msg] otherwise. *)
let exact_shares total inputs =
  let entries =
    List.filter_map
      (fun (person, input) ->
        let raw = String.trim (Ui.input_value input) in
        if raw = "" then None
        else
          match Money.of_string raw with
          | Some amount -> Some (Ok (person, amount))
          | None ->
              Some (Error (Printf.sprintf "Invalid amount for %s." person)))
      inputs
  in
  match collect entries with
  | Error msg -> Error msg
  | Ok [] -> Error "Enter at least one exact share."
  | Ok shares ->
      let sum = Money.sum (List.map snd shares) in
      if Money.equal sum total then Ok shares
      else
        Error
          (Printf.sprintf "Exact shares add up to $%s but the total is $%s."
             (Money.to_string sum) (Money.to_string total))

let rec render ~refresh =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in
  let expenses = Trip.expenses trip in
  let travelers = Trip.travelers trip in

  if expenses = [] then
    Dom_helpers.append container (Ui.notice "There are no expenses to edit.")
  else begin
    let options =
      List.map
        (fun expense ->
          (string_of_int (Expense.id expense), option_label expense))
        expenses
    in
    let expense_select = Ui.dropdown options in
    Dom_helpers.append container (Ui.field ~label:"Expense" expense_select);

    let form_container = Ui.container () in
    Dom_helpers.append container form_container;

    let feedback = Ui.container () in

    (* [render_form expense] clears [form_container] and rebuilds the edit form,
       pre-filled with [expense]'s current values. Ui has no setter for an
       input's value, so this reaches into Js_of_ocaml directly. *)
    let render_form expense =
      Dom_helpers.set_element_text form_container "";
      Dom_helpers.set_element_text feedback "";

      let description_input = Ui.text_input () in
      description_input##.value := Js.string (Expense.description expense);
      Dom_helpers.append form_container
        (Ui.field ~label:"Description" description_input);

      let amount_input = Ui.number_input () in
      amount_input##.value :=
        Js.string (Money.to_string (Expense.total expense));
      Dom_helpers.append form_container
        (Ui.field ~label:"Total amount ($)" amount_input);

      let payer_select =
        Ui.dropdown (List.map (fun person -> (person, person)) travelers)
      in
      payer_select##.value := Js.string (Expense.payer expense);
      Dom_helpers.append form_container (Ui.field ~label:"Paid by" payer_select);

      let category_select =
        Ui.dropdown
          (List.map
             (fun c -> (Types.category_to_string c, category_label c))
             Types.all_categories)
      in
      category_select##.value :=
        Js.string (Types.category_to_string (Expense.category expense));
      Dom_helpers.append form_container
        (Ui.field ~label:"Category" category_select);

      (* Split method: default to exact amounts, pre-filled with the expense's
         current shares, since those are already known to sum to the total. The
         equal-split checkboxes are pre-checked with the current participants,
         for convenience if the user switches methods. *)
      let radio_group = Ui.container ~class_name:"radio-group" () in
      let equal_radio = Ui.radio ~name:"edit-split-method" ~value:"equal" () in
      let exact_radio =
        Ui.radio ~name:"edit-split-method" ~value:"exact" ~checked:true ()
      in
      Dom_helpers.append radio_group
        (Ui.labeled_option ~class_name:"radio-option" ~label:"Split equally"
           equal_radio);
      Dom_helpers.append radio_group
        (Ui.labeled_option ~class_name:"radio-option"
           ~label:"Enter exact amounts" exact_radio);
      Dom_helpers.append form_container radio_group;

      let current_shares = Expense.shares expense in

      Dom_helpers.append form_container
        (Ui.help_text "For an equal split, select who shares this expense:");
      let checkbox_group = Ui.container ~class_name:"checkbox-group" () in
      let participant_checkboxes =
        List.map
          (fun person ->
            let has_share = List.mem_assoc person current_shares in
            let checkbox = Ui.checkbox ~checked:has_share () in
            Dom_helpers.append checkbox_group
              (Ui.labeled_option ~class_name:"checkbox-option" ~label:person
                 checkbox);
            (person, checkbox))
          travelers
      in
      Dom_helpers.append form_container checkbox_group;

      Dom_helpers.append form_container
        (Ui.help_text
           "For an exact split, enter each traveler's share (leave others \
            blank):");

      let exact_section = Ui.container () in
      let exact_group = Ui.container ~class_name:"checkbox-group" () in
      let exact_inputs =
        List.map
          (fun person ->
            let input = Ui.number_input () in
            (match List.assoc_opt person current_shares with
            | Some amount -> input##.value := Js.string (Money.to_string amount)
            | None -> ());
            let field = Ui.field ~label:person input in
            Dom_helpers.set_element_class field
              "form-field traveler-amount-field";
            Dom_helpers.append exact_group field;
            (person, input))
          travelers
      in
      Dom_helpers.append exact_section exact_group;
      Dom_helpers.append form_container exact_section;

      let set_exact_enabled enabled =
        List.iter
          (fun (_, input) -> input##.disabled := Js.bool (not enabled))
          exact_inputs;

        List.iter
          (fun (_, checkbox) -> checkbox##.disabled := Js.bool enabled)
          participant_checkboxes;

        if enabled then begin
          exact_section##.classList##remove (Js.string "disabled-section");
          checkbox_group##.classList##add (Js.string "disabled-section")
        end
        else begin
          exact_section##.classList##add (Js.string "disabled-section");
          checkbox_group##.classList##remove (Js.string "disabled-section")
        end
      in
      set_exact_enabled false;

      Ui.on_click equal_radio (fun () -> set_exact_enabled false);
      Ui.on_click exact_radio (fun () -> set_exact_enabled true);
      let submit = Ui.button ~class_name:"button-full" "Save Changes" in
      Dom_helpers.append form_container submit;
      Dom_helpers.append form_container feedback;

      let feedback = Ui.container ~class_name:"form-feedback" () in
      Dom_helpers.append container feedback;

      Ui.on_click submit (fun () ->
          Dom_helpers.set_element_text feedback "";

          let entered_description =
            String.trim (Ui.input_value description_input)
          in
          let selected_payer = Ui.dropdown_value payer_select in
          let selected_category =
            Option.value
              (Types.category_of_string (Ui.dropdown_value category_select))
              ~default:Types.Other
          in

          if entered_description = "" then
            Dom_helpers.append feedback
              (Ui.error_message "Please enter a description.")
          else
            match
              Money.of_string (String.trim (Ui.input_value amount_input))
            with
            | None ->
                Dom_helpers.append feedback
                  (Ui.error_message "Please enter a valid amount.")
            | Some total -> (
                let shares_result =
                  if Ui.is_checked equal_radio then
                    let selected =
                      participant_checkboxes
                      |> List.filter (fun (_, checkbox) ->
                          Ui.is_checked checkbox)
                      |> List.map fst
                    in
                    equal_shares total selected
                  else exact_shares total exact_inputs
                in
                match shares_result with
                | Error msg ->
                    Dom_helpers.append feedback (Ui.error_message msg)
                | Ok shares -> (
                    match
                      Expense.make ~id:(Expense.id expense)
                        ~description:entered_description ~payer:selected_payer
                        ~category:selected_category ~total ~shares
                    with
                    | Error msg ->
                        Dom_helpers.append feedback (Ui.error_message msg)
                    | Ok updated -> (
                        match
                          Web_session.update (fun session ->
                              Session.edit_expense session updated)
                        with
                        | Ok () ->
                            refresh ();
                            Dom_helpers.append feedback
                              (Ui.notice "Expense edited successfully!")
                        | Error msg ->
                            Dom_helpers.append feedback (Ui.error_message msg)))
                ))
    in

    expense_select##.onchange :=
      Dom_html.handler (fun _ ->
          let id = int_of_string (Ui.dropdown_value expense_select) in
          (match List.find_opt (fun e -> Expense.id e = id) expenses with
          | Some expense -> render_form expense
          | None -> ());
          Js._true);

    render_form (List.hd expenses)
  end
