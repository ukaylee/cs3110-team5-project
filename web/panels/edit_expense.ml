open Trip_tab
open Js_of_ocaml

(** [render_at ~refresh selected message] clears the panel and draws the Edit
    Expense panel from the current trip. The dropdown starts on the expense with
    id [selected] if it still exists, and on the first expense otherwise. If
    [message] is [Some text], [text] is shown as a success message below the
    Save button. *)
let rec render_at ~refresh selected message =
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
          (string_of_int (Expense.id expense), Expense_form.option_label expense))
        expenses
    in
    let expense_select = Ui.dropdown options in
    Dom_helpers.append container (Ui.field ~label:"Expense" expense_select);

    let form_container = Ui.container () in
    Dom_helpers.append container form_container;

    (* [render_form expense] clears [form_container] and rebuilds the edit form,
       pre-filled with [expense]'s current values. *)
    let render_form expense message =
      Dom_helpers.set_element_text form_container "";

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

      let category_select = Ui.dropdown Expense_form.category_options in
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

      let equal_section = Ui.container () in
      Dom_helpers.append equal_section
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
      Dom_helpers.append equal_section checkbox_group;
      Dom_helpers.append form_container equal_section;

      let exact_section = Ui.container () in
      Dom_helpers.append exact_section
        (Ui.help_text
           "For an exact split, enter each traveler's share (leave others \
            blank):");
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

      Expense_form.wire_split_toggle ~equal_radio ~exact_radio ~equal_section
        ~equal_inputs:(List.map snd participant_checkboxes)
        ~exact_section
        ~exact_inputs:(List.map snd exact_inputs);
      let submit = Ui.button ~class_name:"button-full" "Save Changes" in
      Dom_helpers.append form_container submit;
      let feedback = Ui.container ~class_name:"form-feedback" () in
      Dom_helpers.append form_container feedback;
      Option.iter
        (fun text -> Dom_helpers.append feedback (Ui.success_message text))
        message;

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
                    Expense_form.equal_shares total selected
                  else
                    Expense_form.exact_shares total
                      (List.map
                         (fun (person, input) -> (person, Ui.input_value input))
                         exact_inputs)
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
                            render_at ~refresh
                              (Some (Expense.id updated))
                              (Some "Expense edited successfully!")
                        | Error msg ->
                            Dom_helpers.append feedback (Ui.error_message msg)))
                ))
    in

    expense_select##.onchange :=
      Dom_html.handler (fun _ ->
          let id = int_of_string (Ui.dropdown_value expense_select) in
          (match List.find_opt (fun e -> Expense.id e = id) expenses with
          | Some expense -> render_form expense None
          | None -> ());
          Js._true);

    let initial =
      Option.bind selected (fun id ->
          List.find_opt (fun e -> Expense.id e = id) expenses)
      |> Option.value ~default:(List.hd expenses)
    in
    expense_select##.value := Js.string (string_of_int (Expense.id initial));
    render_form initial message
  end

let render ~refresh = render_at ~refresh None None
