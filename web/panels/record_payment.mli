(** Dashboard panel for recording a payment from one traveler to another.

    Will show a payer dropdown, a payee dropdown, and an amount, so a payment
    made in real life (e.g. one from the settle-up list) reduces the balances.

    Blocked: [Session] has no operation for recording payments yet. Until that
    exists, this panel only shows a placeholder notice. *)

include Panel.S
