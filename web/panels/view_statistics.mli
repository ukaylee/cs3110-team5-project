(** Read-only dashboard panel showing trip statistics.

    Computes statistics from [Trip.expenses trip] and displays the
    number of expenses, total spending, average expense, largest and
    smallest expenses, largest spending category, and top five expenses.

    Does not modify the session and does not call [refresh]. *)

include Panel.S 