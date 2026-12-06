(** Dashboard panel for adding an expense split equally, among selected
    travelers, or by exact amounts.

    Shows fields for description, total amount, payer (dropdown of
    [Trip.travelers]), category, participants (checkboxes), and split method
    (radio: equal or exact, with one amount per participant for exact). On
    submit, parses amounts with [Money.of_string], builds the expense with
    [Expense.make] using [Trip.next_id] (equal splits use [Money.split_evenly]),
    and adds it with [Session.add_expense] through [Web_session.update]. On
    success, calls [refresh ()], re-renders an empty form from the updated trip,
    and shows a success message below the button. On failure, shows the error
    message and leaves the session unchanged. Only the inputs for the selected
    split method are enabled; the other section is dimmed. *)

include Panel.S
