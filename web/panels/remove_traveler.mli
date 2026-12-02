(** Dashboard panel for removing a traveler from the current trip.

    Shows a dropdown of [Trip.travelers] and a remove button. On submit, calls
    [Session.remove_traveler] through [Web_session.update]. On success, calls
    [refresh ()] and re-renders so the dropdown no longer lists that traveler.
    On failure (e.g. the traveler still appears in an expense), shows the error
    message and leaves the session unchanged. If the trip has no travelers,
    shows a notice instead of the form. *)

include Panel.S
