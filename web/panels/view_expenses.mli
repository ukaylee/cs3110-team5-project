(** Read-only dashboard panel listing the current trip's expenses.

    Shows one row per expense in [Trip.expenses] with its id, description,
    payer, category, total, and each traveler's share ([Expense.shares]). Shows
    a notice if the trip has no expenses. Does not modify the session and never
    calls [refresh]. *)

include Panel.S
