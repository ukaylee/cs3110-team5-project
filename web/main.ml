open Trip_tab

let main () =
  let trip = Web_session.trip () in
  Dom_helpers.set_text "trip-name" (Trip.name trip);
  Dom_helpers.show "trip-name";
  Dom_helpers.show "trip-controls";
  Dom_helpers.hide "welcome-screen";
  Dom_helpers.show "dashboard-screen";

  Dashboard.init ();
  Dashboard.select_panel Navigation.AddTraveler

let () = main ()
