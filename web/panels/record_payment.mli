(** Dashboard panel for recording, editing, deleting, and listing payments
    between travelers.

    The form takes a payer, a payee, an amount, and an optional description.
    Below it, each recorded payment is listed with Edit and Delete buttons.
    Payments change balances and settle-up but not the total spent or budgets.

    Invalid input shows an error and leaves the trip unchanged. With fewer than
    two travelers, the panel shows only a notice. *)

include Panel.S
