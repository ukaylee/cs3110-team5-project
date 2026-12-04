(** Dashboard panel for setting category and per-person budgets.

    A Category/Person toggle chooses what to budget. The form has a category or
    traveler dropdown, a limit, and Soft/Hard limit-type radios. On save, parses
    the limit with [Money.of_string] and sets the budget through
    [Web_session.update]. On success, calls [refresh ()] and re-renders on the
    same side of the toggle. On failure, shows the error message and leaves the
    session unchanged.

    Below the form, lists every category (or traveler) with its spending (or
    assigned shares), its limit and mode, and its budget status. Each row's
    Edit/Set button loads that row into the form.

    Until the per-person/soft-hard budget backend is merged, the Person toggle
    and Hard radio are disabled and only soft category budgets can be saved. *)

include Panel.S
