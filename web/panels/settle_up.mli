(** Read-only dashboard panel showing the minimal settle-up payment list.

    Computes the trip's balances with [Balance.compute] and shows one row per
    payment from [Settle.payments] (formatted with [Settle.payment_to_string]).
    Shows a notice when [Settle.is_settled] holds. Does not modify the session
    and never calls [refresh]. *)

include Panel.S
