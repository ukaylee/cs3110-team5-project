(** Net balance of expenses.*)

type t = (Types.person * Money.t) list
(** AF: [[(p1, m1); ...; (pn, mn)]] represents the balances in which person [pi]
    has net balance [mi] (positive means is owed money from others). RI: no
    person appears twice, and the [mi] sum to [Money.zero]. *)

let has_duplicates people =
  List.length (List.sort_uniq String.compare people) <> List.length people

(* computing balances *)

(* The total expense if [person] paid. *)
let amount_paid expense person =
  if Expense.payer expense = person then Expense.total expense else Money.zero

let net_balance expenses person =
  List.fold_left
    (fun acc expense ->
      Money.add acc
        (Money.sub
           (amount_paid expense person)
           (Expense.share_of expense person)))
    Money.zero expenses

(** [people_involved expense] lists everyone that [expense] mentions, the payer
    and everyone with a share. *)
let people_involved expense =
  Expense.payer expense :: List.map fst (Expense.shares expense)

let check_travelers travelers expense =
  match
    List.find_opt
      (fun person -> not (List.mem person travelers))
      (people_involved expense)
  with
  | None -> ()
  | Some person ->
      invalid_arg
        (Printf.sprintf "Balance.compute: %s in expense #%d is not a traveler"
           person (Expense.id expense))

(** [compute travelers expenses] is the net balance of every person in
    [travelers], in that order. A person's balance is the total of the expenses
    they paid minus the sum of their shares across [expenses]. Travelers who
    appear in no expense have a balance of {!Money.zero}. Requires: [travelers]
    has no duplicates, and the payer and every person in the shares of each
    expense is in [travelers].
    @raise Invalid_argument if the requirements do not hold. *)
let compute travelers expenses =
  if has_duplicates travelers then
    invalid_arg "Balance.compute: a traveler is listed more than once";
  List.iter (check_travelers travelers) expenses;
  List.map (fun person -> (person, net_balance expenses person)) travelers

(* building and reading *)

(** [of_list entries] is [Ok b], where [b] has exactly the balances in [entries]
    in the same order. It is [Error msg] if a person appears more than once or
    the amounts do not sum to zero. *)
let of_list entries =
  if has_duplicates (List.map fst entries) then
    Error "a person is listed more than once"
  else
    let sum = Money.sum (List.map snd entries) in
    if Money.equal sum Money.zero then Ok entries
    else
      Error
        (Printf.sprintf "balances add up to %s cents instead of zero"
           (string_of_int (Money.to_cents sum)))

(** [to_list b] is every person in [b] with their balance, in the order [b] was
    built with. *)
let to_list balances = balances

(** [net b p] is [p]'s balance in [b], or zero if [p] is not in [b]. *)
let net balances person =
  Option.value (List.assoc_opt person balances) ~default:Money.zero

(* rendering *)

(** [format_dollars amount] formats a nonnegative money amount as a string with
    ["$"] prepended to it. *)
let format_dollars amount = "$" ^ Money.to_string amount

let format_line (person, balance) =
  let sign = Money.compare balance Money.zero in
  if sign > 0 then
    Printf.sprintf "%s is owed %s" person (format_dollars balance)
  else if sign < 0 then
    Printf.sprintf "%s owes %s" person (format_dollars (Money.neg balance))
  else Printf.sprintf "%s is settled up" person

(** [to_string b] is the text printed by the [balances] command: one line per
    person in the order of [b] describing how much money they owe or are owed.
    Returns ["No travelers yet."] if [b] has no people. *)
let to_string = function
  | [] -> "No travelers yet."
  | balances -> String.concat "\n" (List.map format_line balances)

(** [person_to_string b p] represents the text printed by the [balance NAME]
    command for person [p], either ["p is owed $X"], ["p owes $X"], or
    ["p is settled up"]. Returns [Error msg] if [p] is not in [b]. *)
let person_to_string balances person =
  match List.assoc_opt person balances with
  | None -> Error (Printf.sprintf "%s is not a traveler on this trip" person)
  | Some balance -> Ok (format_line (person, balance))
