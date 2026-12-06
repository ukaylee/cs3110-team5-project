(** Read-only dashboard panel showing the settle-up payment plan.

    Computes the trip's balances with [Trip.balances], so recorded payments are
    included, as in the terminal [settle] command. Shows one [list-row] per
    payment from [Settle.payments]: ["PAYER pays PAYEE"] on the left and the
    amount on the right. Above the rows, a summary gives the number of payments.
    Shows a notice instead when the trip has no travelers or when
    [Settle.is_settled] holds. Adds a note when the plan may not be minimal
    because more than 12 travelers have a nonzero balance. Does not modify the
    session and never calls [refresh]. *)

include Panel.S
