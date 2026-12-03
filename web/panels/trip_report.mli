(** Read-only dashboard panel showing the trip's spending report.

    Produced by [Report.format_report]. Shows totals by category
    ([Report.totals_by_category]), totals by traveler
    ([Report.totals_by_person]), budget limit amounts and modes for categories
    and travelers, and each budget statuses, including warnings or notices for
    categories that are nearly spent or over budget. Does not modify the session
    and never calls [refresh]. *)

include Panel.S
