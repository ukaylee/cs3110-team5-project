(* Placeholder: replace with the Record Payment panel. See record_payment.mli
   for its spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Record Payment: coming soon.")
