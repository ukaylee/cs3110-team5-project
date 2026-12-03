(** Dashboard panel for setting category and traveler budget.

    Displays forms for choosing a category or existing traveler, a monetary
    amount to set as the limit, and Soft or Hard mode. Shows the currently
    configured budgets. Successful updates refresh the dashboard and panel,
    while invalid input or rejected updates display an error and keep the
    session state as is. *)

include Panel.S
