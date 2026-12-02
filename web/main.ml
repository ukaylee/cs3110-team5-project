open Trip_tab

let main () =
  let trip = Web_session.trip () in
  Dom_helpers.set_text "trip-name" (Trip.name trip)

let () = main ()
