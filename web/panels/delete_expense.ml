open Trip_tab

(** [option_label expense] is the text shown for [expense] in the dropdown, e.g.
    ["#3 Souvenirs — $15.00"]. *)
let option_label expense =
  Printf.sprintf "#%d %s — $%s" (Expense.id expense)
    (Expense.description expense)
    (Money.to_string (Expense.total expense))

let rec render ~refresh =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in
  let expenses = Trip.expenses trip in

  if expenses = [] then
    Dom_helpers.append container (Ui.notice "There are no expenses to delete.")
  else begin
    let options =
      List.map
        (fun expense ->
          (string_of_int (Expense.id expense), option_label expense))
        expenses
    in
    let expense_select = Ui.dropdown options in
    Dom_helpers.append container (Ui.field ~label:"Expense" expense_select);

    let submit = Ui.button ~class_name:"button-full" "Delete Expense" in
    Dom_helpers.append container submit;

    let feedback = Ui.container ~class_name:"form-feedback" () in
    Dom_helpers.append container feedback;

    Ui.on_click submit (fun () ->
        Dom_helpers.set_element_text feedback "";

        let id = int_of_string (Ui.dropdown_value expense_select) in

        match
          Web_session.update (fun session -> Session.delete_expense session id)
        with
        | Ok () ->
            refresh ();
            Dom_helpers.append feedback
              (Ui.notice "Expense deleted successfully!")
        | Error msg -> Dom_helpers.append feedback (Ui.error_message msg))
  end
