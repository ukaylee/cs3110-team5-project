(** Net balance of expenses.*)

type t = (Types.person * Money.t) list
(** AF: [[(p1, m1); ...; (pn, mn)]] represents the balances in which person [pi]
    has net balance [mi] (positive means is owed money from others). RI: no
    person appears twice, and the [mi] sum to [Money.zero]. *)

(** [has_duplicates ppl] is true iff some person appears more than once in
    [ppl]. *)
let has_duplicates people =
  List.length (List.sort_uniq String.compare people) <> List.length people

(* computing balances *)

(** [amount_paid expense person] is the total expense if [person] paid
    [expense], and zero otherwise. *)
let amount_paid expense person =
  if Expense.payer expense = person then Expense.total expense else Money.zero

(** [net_balance expenses person] is the total [person] paid across [expenses]
    minus the sum of their shares in [expenses]. *)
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

(** [check_travelers travelers expense] is [()] if everyone in [expense] is in
    [travelers].
    @raise Invalid_argument naming the first person who is not. *)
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

let compute travelers expenses =
  if has_duplicates travelers then
    invalid_arg "Balance.compute: a traveler is listed more than once";
  List.iter (check_travelers travelers) expenses;
  List.map (fun person -> (person, net_balance expenses person)) travelers

(** [dedup people] is [people] with every repeat after the first removed,
    keeping the order of first appearance. *)
let dedup people =
  List.fold_left
    (fun acc p -> if List.mem p acc then acc else acc @ [ p ])
    [] people

let of_expense expense = compute (dedup (people_involved expense)) [ expense ]

(* building and reading *)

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

let to_list balances = balances

let net balances person =
  Option.value (List.assoc_opt person balances) ~default:Money.zero

let diff ~before ~after =
  dedup (List.map fst after @ List.map fst before)
  |> List.map (fun p -> (p, Money.sub (net after p) (net before p)))
  |> List.filter (fun (_, m) -> not (Money.equal m Money.zero))

(* rendering *)

(** [format_dollars amount] formats a nonnegative money amount as a string with
    ["$"] prepended to it. *)
let format_dollars amount = "$" ^ Money.to_string amount

(** [format_line (p, m)] is the text describing one person [p] being owed, owes,
    or is settled depending on if money [m] is positive, negative, or zero. *)
let format_line (person, balance) =
  let sign = Money.compare balance Money.zero in
  if sign > 0 then
    Printf.sprintf "%s is owed %s" person (format_dollars balance)
  else if sign < 0 then
    Printf.sprintf "%s owes %s" person (format_dollars (Money.neg balance))
  else Printf.sprintf "%s is settled up" person

let change_to_string change =
  match List.filter (fun (_, m) -> not (Money.equal m Money.zero)) change with
  | [] -> "Effect: no change to balances."
  | nonzero -> "Effect: " ^ String.concat ", " (List.map format_line nonzero)

let to_string = function
  | [] -> "No travelers yet."
  | balances -> String.concat "\n" (List.map format_line balances)

let person_to_string balances person =
  match List.assoc_opt person balances with
  | None -> Error (Printf.sprintf "%s is not a traveler on this trip" person)
  | Some balance -> Ok (format_line (person, balance))

(* pairwise debts *)

type reason =
  | Expense_reason of Expense.t
  | Payment_reason of Payment.t

type debt = {
  debtor : Types.person;
  creditor : Types.person;
  amount : Money.t;
  reasons : (reason * Money.t) list;
}

(** [expense_between a b e] is how much expense [e] adds to what [a] owes [b]:
    [a]'s share if [b] paid, minus [b]'s share if [a] paid, and zero otherwise.
    Requires [a <> b]. *)
let expense_between a b e =
  if Expense.payer e = b then Expense.share_of e a
  else if Expense.payer e = a then Money.neg (Expense.share_of e b)
  else Money.zero

(** [payment_between a b p] is how much [p] adds to what [a] owes [b]: minus the
    amount if [a] paid [b], plus the amount if [b] paid [a], and zero otherwise.
*)
let payment_between a b p =
  let amt = Payment.amount p in
  if Payment.payer p = a && Payment.payee p = b then Money.neg amt
  else if Payment.payer p = b && Payment.payee p = a then amt
  else Money.zero

(** [pair_reasons a b expenses payments] is every nonzero contribution to what
    [a] owes [b], expenses first, then payments, in trip order. *)
let pair_reasons a b expenses payments =
  List.map (fun e -> (Expense_reason e, expense_between a b e)) expenses
  @ List.map (fun p -> (Payment_reason p, payment_between a b p)) payments
  |> List.filter (fun (_, m) -> not (Money.equal m Money.zero))

(** [pair_debt a b expenses payments] is [Some d] with the direct debt between
    [a] and [b], oriented so that [d.amount > 0], or [None] if no money is owed
    between the pair. *)
let pair_debt a b expenses payments =
  let reasons = pair_reasons a b expenses payments in
  let total = Money.sum (List.map snd reasons) in
  let c = Money.compare total Money.zero in
  if c = 0 then None
  else if c > 0 then Some { debtor = a; creditor = b; amount = total; reasons }
  else
    Some
      {
        debtor = b;
        creditor = a;
        amount = Money.neg total;
        reasons = List.map (fun (r, m) -> (r, Money.neg m)) reasons;
      }

let pairwise travelers expenses payments =
  let rec pairs = function
    | [] -> []
    | a :: rest -> List.map (fun b -> (a, b)) rest @ pairs rest
  in
  List.filter_map
    (fun (a, b) -> pair_debt a b expenses payments)
    (pairs travelers)

let debts_involving debts p =
  List.filter (fun d -> d.debtor = p || d.creditor = p) debts

(** [reason_label r] identifies the source of [r]: an expense's id, description
    and payer, or a payment's id, description, payer and payee. *)
let reason_label = function
  | Expense_reason e ->
      Printf.sprintf "#%d %s (%s paid)" (Expense.id e) (Expense.description e)
        (Expense.payer e)
  | Payment_reason p ->
      Printf.sprintf "payment #%d %s (%s paid %s)" (Payment.id p)
        (Payment.description p) (Payment.payer p) (Payment.payee p)

(** [signed_dollars m] is ["+ $X"] if [m >= 0], and ["- $X"] otherwise, where
    [X] is the absolute value of [m]. *)
let signed_dollars m =
  if Money.compare m Money.zero >= 0 then "+ " ^ format_dollars m
  else "- " ^ format_dollars (Money.neg m)

let debt_to_string d =
  String.concat "\n"
    (Printf.sprintf "%s owes %s %s" d.debtor d.creditor
       (format_dollars d.amount)
    :: List.map
         (fun (r, m) ->
           Printf.sprintf "  %s  %s" (signed_dollars m) (reason_label r))
         d.reasons)

let debts_to_string = function
  | [] -> "No one owes anyone."
  | ds -> String.concat "\n" (List.map debt_to_string ds)
