(** Read-only dashboard panel listing the current trip's travelers.

    Shows one row per traveler in [Trip.travelers], in trip order. Shows a
    notice if the trip has no travelers. Does not modify the session and never
    calls [refresh]. *)

include Panel.S
