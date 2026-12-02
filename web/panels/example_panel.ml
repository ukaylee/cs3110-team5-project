let rec render ~refresh =
  Ui.clear_panel ();
  let container = Ui.panel_content () in

  (* Development notice *)
  Dom_helpers.append container
    (Ui.notice
       "NOTE: This panel is intended to showcase reusable UI components during \
        development. It does not modify any trip or session data.");

  (* Text input *)
  let name = Ui.text_input ~placeholder:"Enter name" () in
  Dom_helpers.append container (Ui.field ~label:"Name" name);

  (* Number input *)
  let amount = Ui.number_input ~placeholder:"0.00" () in
  Dom_helpers.append container (Ui.field ~label:"Amount" amount);

  (* Dropdown *)
  let category =
    Ui.dropdown
      [ ("food", "Food"); ("transport", "Transportation"); ("other", "Other") ]
  in
  Dom_helpers.append container (Ui.field ~label:"Category" category);

  (* Checkboxes *)
  let checkbox_group = Ui.container ~class_name:"checkbox-group" () in

  let travelers =
    List.map
      (fun person ->
        let checkbox = Ui.checkbox () in
        Dom_helpers.append checkbox_group
          (Ui.labeled_option ~class_name:"checkbox-option" ~label:person
             checkbox);
        (person, checkbox))
      [ "Amy"; "Jennifer"; "Elizabeth"; "Sandy"; "Kaylee" ]
  in

  Dom_helpers.append container (Ui.help_text "Select participating travelers.");
  Dom_helpers.append container checkbox_group;

  (* Radio buttons *)
  let radio_group = Ui.container ~class_name:"radio-group" () in

  let equal = Ui.radio ~name:"split" ~value:"equal" ~checked:true () in
  let exact = Ui.radio ~name:"split" ~value:"exact" () in

  Dom_helpers.append radio_group
    (Ui.labeled_option ~class_name:"radio-option" ~label:"Equal split" equal);

  Dom_helpers.append radio_group
    (Ui.labeled_option ~class_name:"radio-option" ~label:"Exact split" exact);

  Dom_helpers.append container (Ui.help_text "Choose a split method.");
  Dom_helpers.append container radio_group;

  (* Feedback container *)
  let feedback = Ui.container () in
  Dom_helpers.append container feedback;

  (* Buttons *)
  let actions = Ui.container ~class_name:"form-actions" () in
  let submit = Ui.button "Submit" in
  let reset = Ui.button ~class_name:"button-outline" "Reset" in

  Dom_helpers.append actions submit;
  Dom_helpers.append actions reset;
  Dom_helpers.append container actions;

  (* Submit event *)
  Ui.on_click submit (fun () ->
      Dom_helpers.set_element_text feedback "";

      let entered_name = String.trim (Ui.input_value name) in
      let entered_amount = Ui.input_value amount in
      let selected_category = Ui.dropdown_value category in

      let selected_travelers =
        travelers
        |> List.filter (fun (_, checkbox) -> Ui.is_checked checkbox)
        |> List.map fst
      in

      let split_method = if Ui.is_checked equal then "Equal" else "Exact" in

      if entered_name = "" then
        Dom_helpers.append feedback (Ui.error_message "Please enter a name.")
      else
        let result =
          Printf.sprintf
            "Name: %s | Amount: %s | Category: %s | Travelers: %s | Split: %s"
            entered_name entered_amount selected_category
            (String.concat ", " selected_travelers)
            split_method
        in
        Dom_helpers.append feedback (Ui.notice result));

  (* Reset event *)
  Ui.on_click reset (fun () -> render ~refresh)
