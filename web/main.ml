open Trip_tab

let main () =
  Dom_helpers.show "trip-name";
  Dom_helpers.show "trip-controls";
  Dom_helpers.hide "welcome-screen";
  Dom_helpers.show "dashboard-screen";

  Dashboard.init ();
  Dashboard.refresh ();
  Dashboard.select_panel Navigation.AddTraveler

let () = main ()
