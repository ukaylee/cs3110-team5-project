(** Dashboard panel for editing an existing expense.

    Shows a dropdown of [Trip.expenses] (by id and description). Selecting one
    fills in the same fields as the Add Expense panel with that expense's
    current values. On submit, builds a replacement with [Expense.make] using
    the original id and calls [Session.edit_expense] through
    [Web_session.update]. On success, calls [refresh ()], re-renders from the
    updated trip with the edited expense still selected, and shows a success
    message. On failure, shows the error message and leaves the session
    unchanged. If the trip has no expenses, shows a notice instead of the form.
*)

include Panel.S
