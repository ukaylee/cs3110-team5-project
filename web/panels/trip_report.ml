open Trip_tab
open Js_of_ocaml

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in

  let report =
    Report.format_report (Trip.travelers trip) (Trip.expenses trip)
      (Trip.budget_state trip)
  in

  let card = Ui.container ~class_name:"card" () in
  let report_text = Ui.container () in

  report_text##setAttribute (Js.string "style")
    (Js.string
       "white-space: pre-wrap; overflow-wrap: anywhere; font-family: \
        ui-monospace, SFMono-Regular, Menlo, monospace; line-height: 1.6;");

  Dom_helpers.set_element_text report_text report;
  Dom_helpers.append card report_text;
  Dom_helpers.append container card
