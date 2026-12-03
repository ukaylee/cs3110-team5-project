(* Placeholder: replace with the Edit Expense panel. See edit_expense.mli for
   its spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Edit Expense: coming soon.")
