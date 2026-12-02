open Trip_tab

let rec render ~refresh =
  Ui.clear_panel ();
  let container = Ui.panel_content () in

  (* Add traveler form *)
  let name = Ui.text_input ~placeholder:"Enter traveler name" () in
  Dom_helpers.append container (Ui.field ~label:"Name" name);

  let feedback = Ui.container () in
  Dom_helpers.append container feedback;

  let add_button = Ui.button ~class_name:"button-full" "Add Traveler" in
  Dom_helpers.append container add_button;

  (* Add traveler event *)
  Ui.on_click add_button (fun () ->
      Dom_helpers.set_element_text feedback "";
      let person = String.trim (Ui.input_value name) in
      if person = "" then
        Dom_helpers.append feedback (Ui.error_message "Please enter a name.")
      else
        match
          Web_session.update (fun session ->
              Session.add_traveler session person)
        with
        | Ok () ->
            refresh ();
            render ~refresh
        | Error msg -> Dom_helpers.append feedback (Ui.error_message msg));

  (* Current travelers *)
  let heading = Ui.container ~class_name:"subsection-heading" () in
  Dom_helpers.set_element_text heading "Current Travelers";
  Dom_helpers.append container heading;

  let travelers = Trip.travelers (Web_session.trip ()) in
  match travelers with
  | [] ->
      Dom_helpers.append container
        (Ui.notice "No travelers have been added to this trip yet.")
  | _ ->
      List.iter
        (fun person ->
          let row = Ui.container ~class_name:"list-row" () in
          Dom_helpers.set_element_text row person;
          Dom_helpers.append container row)
        travelers
