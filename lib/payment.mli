(** A recorded payment: money that actually changed hands between two travelers,
    used to bring {!Balance}s closer to zero.

    This is distinct from {!Settle.payment}, which is only a *suggestion* for
    how to settle up. A [Payment.t] is a historical record: once added to a
    {!Trip}, it is combined with expenses to compute real balances (see
    {!Trip.balances}). It is also distinct from {!Expense.t}: a payment is not
    spending and never appears in {!Budget} or {!Report}.

    {b Invariants} (enforced by {!make}; a value of type [t] always satisfies
    them):
    - [amount] is strictly positive;
    - [payer] and [payee] are different people. *)

type t
(** A validated payment. *)

val make :
  id:int ->
  payer:Types.person ->
  payee:Types.person ->
  amount:Money.t ->
  description:string ->
  (t, string) result
(** [make ~id ~payer ~payee ~amount ~description] is [Ok p] if the invariants
    above hold, and otherwise [Error msg] where [msg] says which one failed.
    This module does not check that [payer] or [payee] belong to any particular
    trip; {!Trip} does that. *)

val id : t -> int
(** [id p] is the identifier [p] was made with. {!Trip} assigns unique ids,
    separate from {!Expense} ids. *)

val payer : t -> Types.person
(** [payer p] is who sent the money. *)

val payee : t -> Types.person
(** [payee p] is who received the money. *)

val amount : t -> Money.t
(** [amount p] is how much was sent. *)

val description : t -> string
(** [description p] is a short label, e.g. ["Venmo for gas"]. May be empty. *)
