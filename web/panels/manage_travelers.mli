(** Dashboard panel for managing travelers in the current trip.

    Displays the current travelers in trip order, a text field and
    button for adding travelers, and an individual remove button
    for each traveler.

    Adding a traveler trims the entered name and calls
    [Session.add_traveler] through [Web_session.update].

    Removing a traveler calls [Session.remove_traveler] through
    [Web_session.update] for the selected traveler.

    On successful addition or removal, calls [refresh ()] and
    re-renders the panel. On failure, displays an error message
    and leaves the session unchanged.

    Displays a notice when the trip has no travelers. *)

include Panel.S