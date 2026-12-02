(** Read-only dashboard panel showing the trip's spending report.

    Shows totals by category ([Report.totals_by_category]), totals by traveler
    ([Report.totals_by_person]), and each category's budget status (using
    [Trip.budget_state] with [Budget.compare_spending]), including warnings for
    categories that are nearly spent or over budget. Does not modify the session
    and never calls [refresh]. *)

include Panel.S
