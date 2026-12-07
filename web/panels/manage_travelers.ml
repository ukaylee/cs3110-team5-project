open Trip_tab

(** Renders the traveler management form and current traveler list. Adds and
    removes travelers through the current web session, showing errors in the
    panel and refreshing the dashboard after successful changes. *)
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
  (match travelers with
  | [] ->
      Dom_helpers.append container
        (Ui.notice "No travelers have been added to this trip yet.")
  | _ ->
      List.iter
        (fun person ->
          let row = Ui.container ~class_name:"list-row" () in

          let name_label = Ui.container () in
          Dom_helpers.set_element_text name_label person;

          let remove_button = Ui.button ~class_name:"button-remove" "Remove" in

          Dom_helpers.append row name_label;
          Dom_helpers.append row remove_button;
          Dom_helpers.append container row;

          Ui.on_click remove_button (fun () ->
              Dom_helpers.set_element_text feedback "";
              match
                Web_session.update (fun session ->
                    Session.remove_traveler session person)
              with
              | Ok () ->
                  refresh ();
                  render ~refresh
              | Error msg -> Dom_helpers.append feedback (Ui.error_message msg)))
        travelers);
  if travelers <> [] then
    Dom_helpers.append container
      (Ui.help_text
         "Travelers associated with existing expenses or payments cannot be \
          removed.")
