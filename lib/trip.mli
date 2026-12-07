(** A trip: its travelers, logged expenses, and per-category and per-person
    budgets.

    [Trip.t] is the single piece of shared state that {!Session} threads through
    the program. It is {b immutable}: every operation that "changes" a trip
    returns a new trip and leaves the old one untouched, so a failed command can
    never leave the state half-updated.

    Operations that can fail return [(t, string) result]. The [Error] message is
    a complete, human-readable sentence fragment that {!Session} can print as
    is. This matches {!Expense.make}.

    {b Ordering guarantees} (other modules and tests rely on these):
    - {!travelers} lists people in the order they were added.
    - {!expenses} lists expenses in the order they were added.
    - {!edit_expense} keeps the edited expense in its original position.
    - {!budgets} lists categories in the order of {!Types.all_categories}.

    {b Invariants} (maintained by every operation; a value of type [t] always
    satisfies them):
    - traveler names are nonempty and pairwise distinct;
    - expense ids are pairwise distinct;
    - payment ids are pairwise distinct;
    - the payer of every expense, and every person in its shares, is a traveler;
    - the payer and payee of every payment are travelers;
    - every budget is nonnegative.

    {!Expense.make} deliberately does not check that people belong to a trip;
    this module is where that check lives. *)

type t
(** A trip. *)

(** Creating a trip *)

val create : name:string -> t
(** [create ~name] is a new trip called [name] with no travelers, no expenses,
    and no budgets. *)

val name : t -> string
(** [name t] is the name [t] was created with. *)

(** Travelers *)

val add_traveler : t -> Types.person -> (t, string) result
(** [add_traveler t p] is [Ok t'], where [t'] is [t] with the trimmed form of
    [p] (leading and trailing whitespace removed) added at the {e end} of
    {!travelers}. It is [Error msg] if that trimmed name is empty or is already
    a traveler. So [" Sandy"] and ["Sandy "] are the same traveler as ["Sandy"].
    Names are otherwise compared exactly, so ["amy"] and ["Amy"] are different
    travelers (see {!Types.person}). *)

val remove_traveler : t -> Types.person -> (t, string) result
(** [remove_traveler t p] is [Ok t'], where [t'] is [t] without [p] and without
    any person budget for [p]. It is [Error msg] if [p] is not a traveler, is
    the payer of or has a share in any expense, or is the payer or payee of any
    payment. The caller must delete or edit those expenses and payments first. *)

val travelers : t -> Types.person list
(** [travelers t] is every traveler of [t], in the order they were added. This
    includes travelers who appear in no expense. *)

val is_traveler : t -> Types.person -> bool
(** [is_traveler t p] is [true] iff [p] is a traveler of [t]. *)

(** Expenses *)

val next_id : t -> int
(** [next_id t] is an id that {!add_expense} will accept next. It differs from
    the id of every expense currently in [t] and from every id used by an
    earlier {!add_expense} on [t]'s history, so deleting an expense never causes
    its id to be handed out again. Callers build expenses with
    [Expense.make ~id:(Trip.next_id t) ...]. *)

val add_expense : t -> Expense.t -> (t, string) result
(** [add_expense t e] is [Ok t'], where [t'] is [t] with [e] added at the
    {e end} of {!expenses}. It is [Error msg] if the payer of [e] or anyone in
    its shares is not a traveler of [t], [t] already has an expense with the
    same id as [e], or adding [e] would exceed a hard category or person budget.
    The payer need not be among the people sharing the expense. *)

val edit_expense : t -> Expense.t -> (t, string) result
(** [edit_expense t e] is [Ok t'], where [t'] is [t] with the expense whose id
    equals [Expense.id e] replaced by [e], {e in the same position} in
    {!expenses}. It is [Error msg] if [t] has no expense with that id, if the
    payer or anyone in the shares of [e] is not a traveler, or replacing the
    expense would exceed a hard category or person budget. *)

val delete_expense : t -> int -> (t, string) result
(** [delete_expense t id] is [Ok t'], where [t'] is [t] without the expense
    whose id is [id]. It is [Error msg] if [t] has no such expense. *)

val find_expense : t -> int -> Expense.t option
(** [find_expense t id] is the expense of [t] with id [id], or [None]. *)

val expenses : t -> Expense.t list
(** [expenses t] is every expense of [t], in the order they were added. *)

(** Payments *)

val next_payment_id : t -> int
(** [next_payment_id t] is an id that {!add_payment} will accept next. It
    differs from the id of every payment currently in [t] and from every id used
    by an earlier {!add_payment} on [t]'s history, so deleting a payment never
    causes its id to be handed out again. This counter is separate from
    {!next_id}; a payment and an expense may share the same numeric id without
    conflict. *)

val add_payment : t -> Payment.t -> (t, string) result
(** [add_payment t p] is [Ok t'], where [t'] is [t] with [p] added at the
    {e end} of {!payments}. It is [Error msg] if the payer or payee of [p] is
    not a traveler of [t], or if [t] already has a payment with the same id as
    [p]. *)

val edit_payment : t -> Payment.t -> (t, string) result
(** [edit_payment t p] is [Ok t'], where [t'] is [t] with the payment whose id
    equals [Payment.id p] replaced by [p], {e in the same position} in
    {!payments}. It is [Error msg] if [t] has no payment with that id, or if the
    payer or payee of [p] is not a traveler. *)

val delete_payment : t -> int -> (t, string) result
(** [delete_payment t id] is [Ok t'], where [t'] is [t] without the payment
    whose id is [id]. It is [Error msg] if [t] has no such payment. *)

val find_payment : t -> int -> Payment.t option
(** [find_payment t id] is the payment of [t] with id [id], or [None]. *)

val payments : t -> Payment.t list
(** [payments t] is every payment of [t], in the order they were added. *)

(** Budgets *)

val set_category_budget :
  t -> Types.category -> Money.t -> Budget.mode -> (t, string) result
(** [set_category_budget t category amount mode] sets the category budget and
    mode. It is [Error msg] if [amount] is negative or the proposed hard limit
    is already exceeded by [t]'s expenses. *)

val set_person_budget :
  t -> Types.person -> Money.t -> Budget.mode -> (t, string) result
(** [set_person_budget t person amount mode] sets the budget and mode for
    [String.trim person]. It is [Error msg] if that name is empty or is not a
    traveler, [amount] is negative, or the proposed hard limit is already
    exceeded by [t]'s expenses. *)

val budgets : t -> (Types.category * Money.t) list
(** [budgets t] is the budget of each category that has one, in the order of
    {!Types.all_categories}. Categories with no budget are omitted. *)

val budget_state : t -> Budget.t
(** [budget_state t] returns the category-budget and person-budget state of [t]. *)

val balances : t -> Balance.t
(** [balances t] is the net balance of every traveler of [t], after accounting
    for both expenses and recorded payments: first {!Balance.compute} on
    {!travelers} and {!expenses}, then adjusted so that each payment in
    {!payments} raises its payer's balance and lowers its payee's balance by its
    amount (the same adjustment {!Settle.apply} makes for a settle-up payment).
    This is the balance the [balances] and [settle] commands should use, not
    {!Balance.compute} directly, so that recorded payments are reflected. *)
