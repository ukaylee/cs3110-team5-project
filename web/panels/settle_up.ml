(* Placeholder: replace with the Settle Up panel. See settle_up.mli for its
   spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Settle Up: coming soon.")
