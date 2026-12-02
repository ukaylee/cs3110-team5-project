(* Placeholder: replace with the Add Expense panel. See add_expense.mli for its spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Add Expense: coming soon.")
