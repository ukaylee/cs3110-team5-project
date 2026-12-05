open Trip_tab

(** [render_with ~refresh message] clears the panel and draws the Delete Expense
    form from the current trip. If [message] is [Some text], [text] is shown as
    a success message: below the button, or above the "no expenses" notice when
    the trip has no expenses left. *)
let rec render_with ~refresh message =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in
  let expenses = Trip.expenses trip in

  if expenses = [] then begin
    Option.iter
      (fun text -> Dom_helpers.append container (Ui.success_message text))
      message;
    Dom_helpers.append container (Ui.notice "There are no expenses to delete.")
  end
  else begin
    let options =
      List.map
        (fun expense ->
          (string_of_int (Expense.id expense), Expense_form.option_label expense))
        expenses
    in
    let expense_select = Ui.dropdown options in
    Dom_helpers.append container (Ui.field ~label:"Expense" expense_select);

    let submit = Ui.button ~class_name:"button-full" "Delete Expense" in
    Dom_helpers.append container submit;

    let feedback = Ui.container ~class_name:"form-feedback" () in
    Dom_helpers.append container feedback;
    Option.iter
      (fun text -> Dom_helpers.append feedback (Ui.success_message text))
      message;

    Ui.on_click submit (fun () ->
        Dom_helpers.set_element_text feedback "";

        let id = int_of_string (Ui.dropdown_value expense_select) in

        match
          Web_session.update (fun session -> Session.delete_expense session id)
        with
        | Ok () ->
            refresh ();
            render_with ~refresh (Some "Expense deleted successfully!")
        | Error msg -> Dom_helpers.append feedback (Ui.error_message msg))
  end

let render ~refresh = render_with ~refresh None
