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
  Dom_helpers.set_text "panel-content" "Panel content goes here."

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
