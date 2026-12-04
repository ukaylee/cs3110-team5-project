(** Dashboard panel for setting category and per-person budgets.

    The form chooses a category or traveler, a limit, and a soft or hard mode.
    Saving goes through [Web_session.update]: on success it calls [refresh ()]
    and re-renders, and on failure it shows the error. Below the form, each
    category or traveler is listed with its spending, limit and budget status.

    Person budgets and hard limits are disabled until the complex budget backend
    is merged. *)

include Panel.S
