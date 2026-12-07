open Trip_tab

(** Refreshes the dashboard and opens its traveler-management panel. *)
open Js_of_ocaml

let show_dashboard () =
  Dashboard.refresh ();
  Dashboard.select_panel Navigation.ManageTravelers

(** Attempts to load a saved trip, displaying an error or opening the dashboard
    when loading completes. *)
let open_saved_trip () =
  Dom_helpers.hide "welcome-error";
  Web_storage.load (fun result ->
      match result with
      | Error msg ->
          Dom_helpers.set_text "welcome-error" msg;
          Dom_helpers.show "welcome-error"
      | Ok trip ->
          Web_session.set (Session.create trip);
          show_dashboard ())

(** Creates a trip from the entered name and opens the dashboard. *)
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

(** Registers welcome and new-trip screen handlers and displays the welcome
    screen. *)
let init () =
  Dom_helpers.on_click "new-trip" (fun () ->
      Dom_helpers.hide "welcome-error";
      Navigation.set Navigation.NewTrip);

  Dom_helpers.on_click "back-to-welcome" (fun () ->
      Dom_helpers.hide "new-trip-error";
      Dom_helpers.hide "welcome-error";
      Navigation.set Navigation.Welcome);

  Dom_helpers.on_click "create-trip" create_trip;
  Dom_helpers.on_click "open-saved-trip" open_saved_trip;

  Navigation.set Navigation.Welcome
