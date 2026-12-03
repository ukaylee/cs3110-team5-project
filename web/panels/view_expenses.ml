(* Placeholder: replace with the Expenses panel. See view_expenses.mli for its spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Expenses: coming soon.")
