(** Dashboard panel for recording, editing, deleting, and viewing payments
    between travelers.

    The top of the panel is a form with From (payer) and To (payee) dropdowns,
    an amount, and an optional description. In add mode, submitting records a
    new {!Trip_tab.Payment.t} through {!Trip_tab.Session.add_payment}, and the
    From and To choices are kept for the next payment. Below the form, every
    recorded payment is listed in the order it was added, each with:
    - an Edit button, which fills the form with that payment. Saving replaces it
      through {!Trip_tab.Session.edit_payment}, keeping its id, and Cancel goes
      back to add mode;
    - a Delete button, which removes it through
      {!Trip_tab.Session.delete_payment}.

    Payments lower what the payer owes (and what the payee is owed) in the
    balances and settle-up views. They are not expenses, so they don't change
    the total spent or budgets. Invalid input (a malformed or zero amount, or
    the same traveler on both sides) shows an error and leaves the session
    unchanged. If the trip has fewer than two travelers, the panel shows only a
    notice. *)

include Panel.S
