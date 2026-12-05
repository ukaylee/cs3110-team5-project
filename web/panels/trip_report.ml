(* Placeholder: replace with the Report panel. See trip_report.mli for its
   spec. *)

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container (Ui.notice "Report: coming soon.")
