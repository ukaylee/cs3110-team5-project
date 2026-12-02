(* Placeholder: replace with the Delete Expense panel. See delete_expense.mli for its spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Delete Expense: coming soon.")
