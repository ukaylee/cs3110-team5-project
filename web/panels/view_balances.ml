(* Placeholder: replace with the Balances panel. See view_balances.mli for its
   spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Balances: coming soon.")
