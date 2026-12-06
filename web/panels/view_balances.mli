(** Read-only dashboard panel showing each traveler's net balance.

    Computes [Trip.balances trip], which accounts for both expenses and recorded
    payments, and shows one row per traveler in the order of [Balance.to_list]:
    ["Is owed $X"] for a positive balance, ["Owes $X"] for a negative one, and
    ["Settled up"] for zero. Shows a notice instead if the trip has no
    travelers, and an "Everyone is settled up." notice above the list if every
    balance is zero. Does not modify the session and never calls [refresh]. *)

include Panel.S
