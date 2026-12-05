(* Placeholder: replace with the Set Budget panel. See set_budget.mli for its
   spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Set Budget: coming soon.")
