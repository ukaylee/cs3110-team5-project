(** Read-only dashboard panel showing each traveler's net balance.

    Computes [Balance.compute (Trip.travelers trip) (Trip.expenses trip)] and
    shows one row per traveler from [Balance.to_list]. A positive amount means
    the traveler is owed money and a negative amount means they owe. Does not
    modify the session and never calls [refresh]. *)

include Panel.S
