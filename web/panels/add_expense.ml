open Trip_tab

(** [render_with ~refresh message] clears the panel and draws an empty Add
    Expense form built from the current trip. If [message] is [Some text],
    [text] is shown as a success message below the button. *)
let rec render_with ~refresh message =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in
  let travelers = Trip.travelers trip in

  if travelers = [] then
    Dom_helpers.append container
      (Ui.notice "Add at least one traveler before adding an expense.")
  else begin
    let description_input =
      Ui.text_input ~placeholder:"e.g. Dinner at Pokebowl" ()
    in
    Dom_helpers.append container
      (Ui.field ~label:"Description" description_input);

    let amount_input = Ui.number_input ~placeholder:"0.00" () in
    Dom_helpers.append container
      (Ui.field ~label:"Total amount ($)" amount_input);

    let payer_select =
      Ui.dropdown (List.map (fun person -> (person, person)) travelers)
    in
    Dom_helpers.append container (Ui.field ~label:"Paid by" payer_select);

    let category_select = Ui.dropdown Expense_form.category_options in

    Dom_helpers.append container (Ui.field ~label:"Category" category_select);

    (* Split method *)
    let radio_group = Ui.container ~class_name:"radio-group" () in
    let equal_radio =
      Ui.radio ~name:"split-method" ~value:"equal" ~checked:true ()
    in
    (* Participants, used for an equal split. *)
    let exact_radio = Ui.radio ~name:"split-method" ~value:"exact" () in
    Dom_helpers.append radio_group
      (Ui.labeled_option ~class_name:"radio-option" ~label:"Split equally"
         equal_radio);
    Dom_helpers.append radio_group
      (Ui.labeled_option ~class_name:"radio-option" ~label:"Enter exact amounts"
         exact_radio);
    Dom_helpers.append container radio_group;
    let equal_section = Ui.container () in
    Dom_helpers.append equal_section
      (Ui.help_text "For an equal split, select who shares this expense:");
    let checkbox_group = Ui.container ~class_name:"checkbox-group" () in
    let participant_checkboxes =
      List.map
        (fun person ->
          let checkbox = Ui.checkbox ~checked:true () in
          Dom_helpers.append checkbox_group
            (Ui.labeled_option ~class_name:"checkbox-option" ~label:person
               checkbox);
          (person, checkbox))
        travelers
    in
    Dom_helpers.append equal_section checkbox_group;
    Dom_helpers.append container equal_section;

    (* One amount field per traveler, used for an exact split. *)
    let exact_section = Ui.container () in
    Dom_helpers.append exact_section
      (Ui.help_text
         "For an exact split, enter each traveler's share (leave others blank):");

    let exact_group = Ui.container ~class_name:"checkbox-group" () in
    let exact_inputs =
      List.map
        (fun person ->
          let input = Ui.number_input ~placeholder:"0.00" () in
          let field = Ui.field ~label:person input in
          Dom_helpers.set_element_class field "form-field traveler-amount-field";
          Dom_helpers.append exact_group field;
          (person, input))
        travelers
    in
    Dom_helpers.append exact_section exact_group;
    Dom_helpers.append container exact_section;

    (* Disable exact amounts by default because equal splitting is selected. *)
    Expense_form.wire_split_toggle ~equal_radio ~exact_radio ~equal_section
      ~equal_inputs:(List.map snd participant_checkboxes)
      ~exact_section
      ~exact_inputs:(List.map snd exact_inputs);

    let submit = Ui.button ~class_name:"button-full" "Add Expense" in
    Dom_helpers.append container submit;
    let feedback = Ui.container ~class_name:"form-feedback" () in
    Dom_helpers.append container feedback;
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
          match Money.of_string (String.trim (Ui.input_value amount_input)) with
          | None ->
              Dom_helpers.append feedback
                (Ui.error_message "Please enter a valid amount.")
          | Some total -> (
              let shares_result =
                if Ui.is_checked equal_radio then
                  let selected =
                    participant_checkboxes
                    |> List.filter (fun (_, checkbox) -> Ui.is_checked checkbox)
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
              | Error msg -> Dom_helpers.append feedback (Ui.error_message msg)
              | Ok shares -> (
                  let id = Trip.next_id trip in
                  match
                    Expense.make ~id ~description:entered_description
                      ~payer:selected_payer ~category:selected_category ~total
                      ~shares
                  with
                  | Error msg ->
                      Dom_helpers.append feedback (Ui.error_message msg)
                  | Ok expense -> (
                      match
                        Web_session.update (fun session ->
                            Session.add_expense session expense)
                      with
                      | Ok () ->
                          refresh ();
                          render_with ~refresh
                            (Some "Expense added successfully!")
                      | Error msg ->
                          Dom_helpers.append feedback (Ui.error_message msg)))))
  end

let render ~refresh = render_with ~refresh None
