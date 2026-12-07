(** Dashboard panel for deleting an expense.

    Shows a dropdown of [Trip.expenses] (by id, description, and total) and a
    delete button. On submit, calls [Session.delete_expense] with the selected
    id through [Web_session.update]. On success, calls [refresh ()] and
    re-renders so the deleted expense is no longer listed, and shows a success
    message. On failure, shows the error message and leaves the session
    unchanged. If the trip has no expenses, shows a notice instead of the form.
*)

include Panel.S
