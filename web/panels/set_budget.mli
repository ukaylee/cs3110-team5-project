(** Dashboard panel for setting a category budget.

    Shows a category field, an amount, and the current budgets from
    [Trip.budgets]. On submit, parses the amount with [Money.of_string] and
    calls [Session.set_budget] through [Web_session.update]. On success, calls
    [refresh ()] and re-renders so the list shows the new budget. On failure,
    shows the error message and leaves the session unchanged.

    Per-person budgets wait on [Budget_complex] and are not supported yet. *)

include Panel.S
