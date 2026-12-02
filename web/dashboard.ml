open Trip_tab

let refresh () =
  let trip = Web_session.trip () in
  let travelers = Trip.travelers trip in
  let expenses = Trip.expenses trip in
  let total = Money.sum (List.map Expense.total expenses) in

  Dom_helpers.set_text "trip-name" (Trip.name trip);
  Dom_helpers.set_text "total-spent" ("$" ^ Money.to_string total);
  Dom_helpers.set_text "traveler-count" (string_of_int (List.length travelers));
  Dom_helpers.set_text "expense-count" (string_of_int (List.length expenses))

let render_navigation selected =
  List.iter
    (fun panel ->
      let id = Navigation.button_id panel in
      if panel = selected then Dom_helpers.add_class id "active"
      else Dom_helpers.remove_class id "active")
    Navigation.all_panels
(* shows the button as selected *)

let render_panel panel =
  Dom_helpers.set_text "panel-title" (Navigation.panel_title panel);
  Dom_helpers.clear "panel-content";
  match panel with
  (* | Navigation.AddTraveler -> Add_traveler.render ~refresh *)
  (*this would be the actual way to render Add_Traveler screen ^^^*)
  | Navigation.AddTraveler ->
      (*this one is just to display the example panel that uses all the reusable
        components from ui.mli*)
      Dom_helpers.set_text "panel-title" "Example Panel";
      (*this extra panel title definition is JUST for this example panel*)
      Example_panel.render ~refresh
  | _ -> Dom_helpers.set_text "panel-content" "Panel content goes here."

let select_panel panel =
  Navigation.set (Navigation.Dashboard panel);
  render_navigation panel;
  render_panel panel

let init () =
  List.iter
    (fun panel ->
      Dom_helpers.on_click (Navigation.button_id panel) (fun () ->
          select_panel panel))
    Navigation.all_panels
