(** Session state and command execution for a trip. *)

type t
(** The current trip session. *)

val create : Trip.t -> t
(** [create trip] creates a session containing [trip]. *)

val trip : t -> Trip.t
(** [trip session] returns the trip stored in [session]. *)

val add_expense : t -> Expense.t -> (t, string) result
(** [add_expense session expense] adds an expense to the trip. *)

val add_traveler : t -> Types.person -> (t, string) result
(** [add_traveler session person] adds a traveler to the trip. *)

val remove_traveler : t -> Types.person -> (t, string) result
(** [remove_traveler session person] removes a traveler from the trip. *)

val delete_expense : t -> int -> (t, string) result
(** [delete_expense session id] removes the expense with identifier [id]. *)

val edit_expense : t -> Expense.t -> (t, string) result
(** [edit_expense session expense] replaces an existing expense with the same
    identifier as [expense]. This direct operation is implemented; the
    [Command.Edit_expense] dispatch is not yet implemented. *)

val add_payment : t -> Payment.t -> (t, string) result
(** [add_payment session payment] adds a payment to the trip. *)

val edit_payment : t -> Payment.t -> (t, string) result
(** [edit_payment session payment] replaces an existing payment with the same
    identifier as [payment]. *)

val delete_payment : t -> int -> (t, string) result
(** [delete_payment session id] removes the payment with identifier [id]. *)

val set_category_budget :
  t -> Types.category -> Money.t -> Budget.mode -> (t, string) result
(** [set_category_budget session category amount mode] sets the budget and mode
    for [category]. *)

val set_person_budget :
  t -> Types.person -> Money.t -> Budget.mode -> (t, string) result
(** [set_person_budget session person amount mode] sets the budget and mode for
    [person]. *)

val add_bill :
  t ->
  string ->
  Types.person ->
  Types.category ->
  Split.bill ->
  (t, string) result
(** [add_bill session description payer category bill] creates an itemized
    expense from [bill] and adds it to the trip. *)

val apply : t -> Command.t -> (t * string, string) result
(** [apply session command] executes [command]. On success, returns the
    resulting session and a user-facing message; otherwise returns [Error msg].

    For [Add_expense], [AddBill], [Edit_expense] and [Delete_expense], the
    message is a header naming the expense's id, description, payer, total and
    category, followed by an indented line describing how each traveler's
    balance changed: the differences of [Trip.balances] before and after the
    command. [Debts] returns {!Balance.debts_to_string} of {!Balance.pairwise}
    over the trip's travelers, expenses and payments. *)
