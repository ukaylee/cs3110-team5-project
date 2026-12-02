(* Track the selected screen and panel *)

(** A dashboard panel. Each constructor has exactly one navigation button and
    one panel module in [web/panels/]. [Example] is a temporary development
    panel showing the shared [Ui] components. *)
type panel =
  | AddTraveler
  | RemoveTraveler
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
  | Example

type screen =
  | Welcome
  | NewTrip
  | Dashboard of panel

val get : unit -> screen
(** Returns the current screen. *)

val set : screen -> unit
(** Updates the current screen. *)

val button_id : panel -> string
(** Returns the HTML navigation button ID for a panel. *)

val all_panels : panel list
(** All available dashboard panels. *)

val panel_title : panel -> string
(** Returns the display title of a panel. *)
