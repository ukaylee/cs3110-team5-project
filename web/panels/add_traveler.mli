(** Dashboard panel for adding a traveler to the current trip.

    Shows a text field for the traveler's name and a submit button. On submit,
    trims the name and calls [Session.add_traveler] through
    [Web_session.update]. On success, calls [refresh ()] and re-renders with an
    empty field. On failure (empty name, duplicate traveler), shows the error
    message and leaves the session unchanged. *)

include Panel.S
