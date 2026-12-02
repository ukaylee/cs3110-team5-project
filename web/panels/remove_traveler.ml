(* Placeholder: replace with the Remove Traveler panel. See remove_traveler.mli for its spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Remove Traveler: coming soon.")
