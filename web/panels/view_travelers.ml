open Trip_tab

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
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
