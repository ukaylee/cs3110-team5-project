(** Net balances and pairwise debts between travelers. *)

type t
(** Represents the net balance for each individual traveler. Each person appears
    at most once, and the balances sum to exactly zero. *)

val compute : Types.person list -> Expense.t list -> t
(** [compute travelers expenses] is the net balance of every person in
    [travelers], in that order. A person's balance is the total of the expenses
    they paid minus the sum of their shares across [expenses]. Travelers who
    appear in no expense have a balance of {!Money.zero}.

    Requires: [travelers] has no duplicates, and the payer and every person in
    the shares of each expense is in [travelers].
    @raise Invalid_argument if the requirements do not hold. *)

val of_list : (Types.person * Money.t) list -> (t, string) result
(** [of_list entries] is [Ok b], where [b] has exactly the balances in [entries]
    in the same order. It is [Error msg] if a person appears more than once or
    the amounts do not sum to zero. *)

val to_list : t -> (Types.person * Money.t) list
(** [to_list b] is every person in [b] with their balance, in the order [b] was
    built with. *)

val net : t -> Types.person -> Money.t
(** [net b p] is [p]'s balance in [b], or zero if [p] is not in [b]. *)

val diff : before:t -> after:t -> t
(** [diff ~before ~after] is [net after p - net before p] for every person [p]
    in [after], in the order of [after], then anyone who is only in [before].
    Excludes people whose change is zero. The result sums to zero. *)

val of_expense : Expense.t -> t
(** [of_expense e] is the change that the single expense [e] makes to balances.
    It equals [compute people [e]], where [people] is the payer of [e] followed
    by the sharers of [e], with repeats removed. The amounts sum to zero. *)

val change_to_string : t -> string
(** [change_to_string c] is ["Effect: "] followed by a comma-separated line of
    the money amount each person owes or is owed, in the order of [c], skipping
    zero entries. It is ["Effect: no change to balances."] if [c] has no nonzero
    entries. *)

val to_string : t -> string
(** [to_string b] is the text printed by the [balances] command: one line per
    person in the order of [b] describing how much money they owe or are owed.
    Returns ["No travelers yet."] if [b] has no people. *)

val person_to_string : t -> Types.person -> (string, string) result
(** [person_to_string b p] is the text printed by the [balance NAME] command for
    person [p], either ["p is owed $X"], ["p owes $X"], or ["p is settled up"].
    Returns [Error msg] if [p] is not in [b]. *)

(** Pairwise debts *)

(** A [reason] is what created part of a debt. *)
type reason =
  | Expense_reason of Expense.t
  | Payment_reason of Payment.t

type debt = {
  debtor : Types.person;
  creditor : Types.person;
  amount : Money.t;
  reasons : (reason * Money.t) list;
}
(** A [debt] says who owes whom directly for which expenses and payments that
    caused it. [debtor] owes [creditor] the [amount] directly. [amount] is
    strictly positive. [reasons] lists every expense, then every payment,
    between these two people that contributes a nonzero amount, in trip order.
    For each reason, a positive amount increases what [debtor] owes [creditor],
    negative amount decreases it. The signed amounts sum to [amount]. *)

val pairwise :
  Types.person list -> Expense.t list -> Payment.t list -> debt list
(** [pairwise travelers expenses payments] is one [debt] for each pair of
    distinct travelers whose direct net is nonzero. [pairwise] takes payments,
    unlike [compute]. Pairs are ordered by the first person's position in
    [travelers], then the second's. Pairs that cancel out exactly are left out.
    Requires: [travelers] has no duplicates. *)

val debts_involving : debt list -> Types.person -> debt list
(** [debts_involving ds p] is the debts in [ds] where [p] is the debtor or the
    creditor, keeping their order. *)

val debt_to_string : debt -> string
(** [debt_to_string d] is a header line stating that [d.debtor] owes
    [d.creditor] [d.amount] in dollars, followed by one indented line per
    reason, with positive or negative amounts indicated by expenses or payments.
*)

val debts_to_string : debt list -> string
(** [debts_to_string ds] is [debt_to_string] of each debt joined by newlines, or
    ["No one owes anyone."] if [ds] is empty. *)
