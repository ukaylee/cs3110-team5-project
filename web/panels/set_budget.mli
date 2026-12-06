(** Dashboard panel for setting category and traveler budgets.

    Shows a Category tab and a Traveler tab, opening on Category. Each tab has a
    form for choosing a category (shown capitalized) or an existing traveler, a
    monetary amount to set as the limit (surrounding whitespace is ignored), and
    Soft or Hard mode, followed by the currently configured budgets of that
    kind. Successful updates refresh the dashboard and redraw the same tab,
    while invalid input or rejected updates display an error and keep the
    session state as is. *)

include Panel.S
