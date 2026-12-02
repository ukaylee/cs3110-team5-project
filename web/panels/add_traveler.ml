(* placeholder template *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Add traveler form coming soon.")
