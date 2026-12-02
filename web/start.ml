open Trip_tab
open Js_of_ocaml

let show_dashboard () =
  Dashboard.refresh ();
  Dashboard.select_panel Navigation.Example

let create_trip () =
  let input =
    Dom_html.getElementById_coerce "new-trip-name" Dom_html.CoerceTo.input
  in
  let name =
    match input with
    | Some input -> String.trim (Ui.input_value input)
    | None -> ""
  in
  let name = if name = "" then "Untitled trip" else name in
  let trip = Trip.create ~name in
  Web_session.set (Session.create trip);
  show_dashboard ()

let init () =
  Dom_helpers.on_click "new-trip" (fun () -> Navigation.set Navigation.NewTrip);

  Dom_helpers.on_click "back-to-welcome" (fun () ->
      Navigation.set Navigation.Welcome);

  Dom_helpers.on_click "create-trip" create_trip;

  Navigation.set Navigation.Welcome
