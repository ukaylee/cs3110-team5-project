(** Dashboard panel for entering an itemized bill with tax and tip.

    Shows fields for description, payer, category, a growable list of items
    (name, price, and the travelers sharing it), tax, and tip. On submit, parses
    amounts with [Money.of_string], builds a [Split.bill], and calls
    [Session.add_bill] through [Web_session.update], which divides tax and tip
    in proportion to each traveler's items. On success, calls [refresh ()] and
    re-renders an empty form. On failure (invalid amount, an item with no
    sharers, exceeding of hard budget), shows the error message and leaves the
    session unchanged. *)

include Panel.S
