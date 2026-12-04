(* Placeholder: replace with the Add Bill panel. See add_bill.mli for its
   spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Add Bill: coming soon.")
