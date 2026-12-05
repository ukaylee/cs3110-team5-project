(** Dashboard panel for adding an expense split equally, among selected
    travelers, or by exact amounts.

    Shows fields for description, total amount, payer (dropdown of
    [Trip.travelers]), category, participants (checkboxes), and split method
    (radio: equal or exact, with one amount per participant for exact). On
    submit, parses amounts with [Money.of_string], builds the expense with
    [Expense.make] using [Trip.next_id] (equal splits use [Money.split_evenly]),
    and adds it with [Session.add_expense] through [Web_session.update]. On
    success, calls [refresh ()] and re-renders an empty form. On failure
    (invalid amount, no participants, exact shares not summing to the total),
    shows the error message and leaves the session unchanged. *)

include Panel.S
