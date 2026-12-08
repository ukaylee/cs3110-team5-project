type t = {
  name : string;
  travelers : Types.person list; (* in the order added *)
  expenses : Expense.t list; (* in the order added *)
  payments : Payment.t list; (* in the order added *)
  budgets : Budget.t;
  next_id : int; (* never lowered, so deleted expense ids are not reused *)
  next_payment_id : int; (* separate counter; never lowered *)
}
(** AF:
    [{name; travelers; expenses; payments; budgets; next_id; next_payment_id}]
    is the trip called [name] with travelers listed in [travelers], expenses in
    [expenses], payments in [payments], and spending limits in [budgets].
    [next_id] and [next_payment_id] are the ids the next new expense and payment
    will get. RI: traveler names are nonempty and pairwise distinct; expense ids
    and payment ids are pairwise distinct; the payer and payee of each payment
    are in [travelers]; every budget is nonnegative; [next_id] is greater than
    every previous expense id and [next_payment_id] is greater than every
    previous payment id. *)

let create ~name =
  {
    name;
    travelers = [];
    expenses = [];
    payments = [];
    budgets = Budget.empty;
    next_id = 1;
    next_payment_id = 1;
  }

let name t = t.name
let travelers t = t.travelers
let expenses t = t.expenses
let next_id t = t.next_id
let next_payment_id t = t.next_payment_id
let is_traveler t p = List.mem p t.travelers

(* ---------- travelers ---------- *)

let add_traveler t p =
  let p = String.trim p in
  if p = "" then Error "a traveler's name cannot be empty"
  else if is_traveler t p then
    Error (Printf.sprintf "%s is already a traveler" p)
  else Ok { t with travelers = t.travelers @ [ p ] }

(* [involves_expense e p] is true iff [p] paid for [e] or has a share in it. *)
let involves_expense e p =
  Expense.payer e = p || List.exists (fun (q, _) -> q = p) (Expense.shares e)

(* [involves_payment pay p] is true iff [p] is the payer or payee of [pay]. *)
let involves_payment pay p = Payment.payer pay = p || Payment.payee pay = p

let remove_traveler t p =
  if not (is_traveler t p) then Error (Printf.sprintf "%s is not a traveler" p)
  else
    match List.find_opt (fun e -> involves_expense e p) t.expenses with
    | Some e ->
        Error
          (Printf.sprintf
             "%s is part of expense %d (%s); delete or edit it first" p
             (Expense.id e) (Expense.description e))
    | None -> (
        match List.find_opt (fun pay -> involves_payment pay p) t.payments with
        | Some pay ->
            Error
              (Printf.sprintf
                 "%s is part of payment %d (%s); delete or edit it first" p
                 (Payment.id pay) (Payment.description pay))
        | None ->
            Ok
              {
                t with
                travelers = List.filter (fun q -> q <> p) t.travelers;
                budgets = Budget.remove_person t.budgets p;
              })

(* ---------- expenses ---------- *)

(* [check_people t e] is [Ok ()] iff the payer and everyone in the shares of [e]
   are travelers of [t]. *)
let check_people t e =
  let people = Expense.payer e :: List.map fst (Expense.shares e) in
  match List.find_opt (fun p -> not (is_traveler t p)) people with
  | None -> Ok ()
  | Some p -> Error (Printf.sprintf "%s is not a traveler on this trip" p)

let find_expense t id = List.find_opt (fun e -> Expense.id e = id) t.expenses

let add_expense t e =
  Result.bind (check_people t e) (fun () ->
      match find_expense t (Expense.id e) with
      | Some _ ->
          Error
            (Printf.sprintf "an expense with id %d already exists"
               (Expense.id e))
      | None -> (
          let updated_expenses = t.expenses @ [ e ] in
          match Budget.validate_hard_limits t.budgets updated_expenses with
          | Error message -> Error message
          | Ok () ->
              Ok
                {
                  t with
                  expenses = updated_expenses;
                  next_id = max t.next_id (Expense.id e + 1);
                }))

let edit_expense t e =
  let id = Expense.id e in
  match find_expense t id with
  | None -> Error (Printf.sprintf "there is no expense with id %d" id)
  | Some _ ->
      Result.bind (check_people t e) (fun () ->
          let replace old = if Expense.id old = id then e else old in
          let updated_expenses = List.map replace t.expenses in
          match Budget.validate_hard_limits t.budgets updated_expenses with
          | Error message -> Error message
          | Ok () -> Ok { t with expenses = updated_expenses })

let delete_expense t id =
  match find_expense t id with
  | None -> Error (Printf.sprintf "there is no expense with id %d" id)
  | Some _ ->
      Ok
        {
          t with
          expenses = List.filter (fun e -> Expense.id e <> id) t.expenses;
        }

(* ---------- payments ---------- *)

(* [check_payment_people t p] is [Ok ()] iff the payer and payee of [p] are both
   travelers of [t]. *)
let check_payment_people t p =
  match
    List.find_opt
      (fun person -> not (is_traveler t person))
      [ Payment.payer p; Payment.payee p ]
  with
  | None -> Ok ()
  | Some person ->
      Error (Printf.sprintf "%s is not a traveler on this trip" person)

let find_payment t id = List.find_opt (fun p -> Payment.id p = id) t.payments

let add_payment t p =
  Result.bind (check_payment_people t p) (fun () ->
      match find_payment t (Payment.id p) with
      | Some _ ->
          Error
            (Printf.sprintf "a payment with id %d already exists" (Payment.id p))
      | None ->
          Ok
            {
              t with
              payments = t.payments @ [ p ];
              next_payment_id = max t.next_payment_id (Payment.id p + 1);
            })

let edit_payment t p =
  let id = Payment.id p in
  match find_payment t id with
  | None -> Error (Printf.sprintf "there is no payment with id %d" id)
  | Some _ ->
      Result.bind (check_payment_people t p) (fun () ->
          let replace old = if Payment.id old = id then p else old in
          Ok { t with payments = List.map replace t.payments })

let delete_payment t id =
  match find_payment t id with
  | None -> Error (Printf.sprintf "there is no payment with id %d" id)
  | Some _ ->
      Ok
        {
          t with
          payments = List.filter (fun p -> Payment.id p <> id) t.payments;
        }

let payments t = t.payments

(* ---------- budgets ---------- *)

let budgets t =
  List.filter_map
    (fun category ->
      match Budget.get_category_amount t.budgets category with
      | None -> None
      | Some amount -> Some (category, amount))
    Types.all_categories

let budget_state t = t.budgets

let set_category_budget t category amount mode =
  match Budget.set_category t.budgets category amount mode with
  | Error message -> Error message
  | Ok updated_budgets -> (
      match Budget.validate_hard_limits updated_budgets t.expenses with
      | Error message -> Error message
      | Ok () -> Ok { t with budgets = updated_budgets })

let set_person_budget t person amount mode =
  let person = String.trim person in
  if person = "" then Error "a person's name cannot be empty"
  else if not (is_traveler t person) then
    Error (person ^ " is not a traveler on this trip")
  else
    match Budget.set_person t.budgets person amount mode with
    | Error message -> Error message
    | Ok updated_budgets -> (
        match Budget.validate_hard_limits updated_budgets t.expenses with
        | Error message -> Error message
        | Ok () -> Ok { t with budgets = updated_budgets })

(* ---------- balances ---------- *)

(* [as_settle_payment p] views a recorded [Payment.t] as a [Settle.payment], so
   it can be applied to a [Balance.t] with [Settle.apply]. Payment.make already
   enforces a strictly positive amount and payer <> payee, exactly what
   Settle.apply requires, so this can never raise. *)
let as_settle_payment p : Settle.payment =
  {
    payer = Payment.payer p;
    payee = Payment.payee p;
    amount = Payment.amount p;
  }

let balances t =
  let from_expenses = Balance.compute t.travelers t.expenses in
  Settle.apply from_expenses (List.map as_settle_payment t.payments)
