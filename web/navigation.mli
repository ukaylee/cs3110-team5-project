(** Tracks the selected application screen and dashboard panel. *)

(** Represents a dashboard panel. Each constructor has exactly one
    navigation button and one panel module in [web/panels/].
    [Example] is a temporary development panel demonstrating the
    shared [Ui] components. *)
type panel =
  | ManageTravelers
  | AddExpense
  | AddBill
  | EditExpense
  | DeleteExpense
  | RecordPayment
  | SetBudget
  | Travelers
  | Expenses
  | Balances
  | SettleUp
  | Report
  | Statistics
  | Example

(** Represents the current application screen. [Dashboard panel]
    represents the dashboard with [panel] selected. *)
type screen =
  | Welcome
  | NewTrip
  | Dashboard of panel

val get : unit -> screen
(** [get ()] returns the current application screen. *)

val set : screen -> unit
(** [set screen] updates the current application screen to [screen]
    and updates the visibility of the corresponding HTML elements. *)

val button_id : panel -> string
(** [button_id panel] returns the HTML ID of the navigation
    button associated with [panel]. *)

val all_panels : panel list
(** [all_panels] contains all available dashboard panels in
    navigation order. *)

val panel_title : panel -> string
(** [panel_title panel] returns the display title of [panel]. *)