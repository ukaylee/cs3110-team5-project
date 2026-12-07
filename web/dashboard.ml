open Trip_tab
open Js_of_ocaml

(** Refreshes the dashboard summary from the current trip session. *)
let refresh () =
  let trip = Web_session.trip () in
  let travelers = Trip.travelers trip in
  let expenses = Trip.expenses trip in
  let total = Money.sum (List.map Expense.total expenses) in

  Dom_helpers.set_text "trip-name" (Trip.name trip);
  Dom_helpers.set_text "total-spent" ("$" ^ Money.to_string total);
  Dom_helpers.set_text "traveler-count" (string_of_int (List.length travelers));
  Dom_helpers.set_text "expense-count" (string_of_int (List.length expenses))

(** Highlights the navigation button for [selected] and clears other highlights. *)
let render_navigation selected =
  List.iter
    (fun panel ->
      let id = Navigation.button_id panel in
      if panel = selected then Dom_helpers.add_class id "active"
      else Dom_helpers.remove_class id "active")
    Navigation.all_panels
(* shows the button as selected *)

(** Updates the panel title and renders the selected dashboard panel. *)
let render_panel panel =
  Dom_helpers.set_text "panel-title" (Navigation.panel_title panel);
  match panel with
  | Navigation.ManageTravelers -> Manage_travelers.render ~refresh
  | Navigation.AddExpense -> Add_expense.render ~refresh
  | Navigation.AddBill -> Add_bill.render ~refresh
  | Navigation.EditExpense -> Edit_expense.render ~refresh
  | Navigation.DeleteExpense -> Delete_expense.render ~refresh
  | Navigation.RecordPayment -> Record_payment.render ~refresh
  | Navigation.SetBudget -> Set_budget.render ~refresh
  | Navigation.Travelers -> View_travelers.render ~refresh
  | Navigation.Expenses -> View_expenses.render ~refresh
  | Navigation.Balances -> View_balances.render ~refresh
  | Navigation.SettleUp -> Settle_up.render ~refresh
  | Navigation.Report -> Trip_report.render ~refresh
  | Navigation.Statistics -> View_statistics.render ~refresh

(** Selects [panel], updates the navigation display, and renders its contents. *)
let select_panel panel =
  Navigation.set (Navigation.Dashboard panel);
  render_navigation panel;
  render_panel panel

(* button handler for save trip *)
(** Saves the current trip and alerts the user if saving fails. *)
let handle_save () =
  match Web_storage.save (Web_session.trip ()) with
  | Ok () -> ()
  | Error msg -> Dom_html.window##alert (Js.string msg)

(** Prompts before loading a saved trip, then replaces the session on success. *)
let handle_load () =
  let confirmed =
    Js.to_bool
      (Dom_html.window##confirm
         (Js.string
            "Loading another trip will replace your current trip. Any unsaved \
             changes will be lost. Do you want to continue?"))
  in
  if confirmed then
    Web_storage.load (fun result ->
        match result with
        | Error msg -> Dom_html.window##alert (Js.string msg)
        | Ok trip ->
            Web_session.set (Session.create trip);
            refresh ();
            select_panel Navigation.ManageTravelers)

(** Registers dashboard navigation and save/load button handlers. *)
let init () =
  Dom_helpers.on_click "save-trip" handle_save;
  Dom_helpers.on_click "load-trip" handle_load;
  List.iter
    (fun panel ->
      Dom_helpers.on_click (Navigation.button_id panel) (fun () ->
          select_panel panel))
    Navigation.all_panels
