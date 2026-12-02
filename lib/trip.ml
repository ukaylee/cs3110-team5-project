type t = {
  name : string;
  travelers : Types.person list; (* in the order added *)
  expenses : Expense.t list; (* in the order added *)
  budgets : Budget.t;
  next_id : int; (* never lowered, so deleted ids are not reused *)
}

let create ~name =
  { name; travelers = []; expenses = []; budgets = Budget.empty; next_id = 1 }

let name t = t.name
let travelers t = t.travelers
let expenses t = t.expenses
let next_id t = t.next_id
let is_traveler t p = List.mem p t.travelers

(* ---------- travelers ---------- *)

let add_traveler t p =
  let p = String.trim p in
  if p = "" then Error "a traveler's name cannot be empty"
  else if is_traveler t p then
    Error (Printf.sprintf "%s is already a traveler" p)
  else Ok { t with travelers = t.travelers @ [ p ] }

(* [involves e p] is true iff [p] paid for [e] or has a share in it. *)
let involves e p =
  Expense.payer e = p || List.exists (fun (q, _) -> q = p) (Expense.shares e)

let remove_traveler t p =
  if not (is_traveler t p) then Error (Printf.sprintf "%s is not a traveler" p)
  else
    match List.find_opt (fun e -> involves e p) t.expenses with
    | Some e ->
        Error
          (Printf.sprintf
             "%s is part of expense %d (%s); delete or edit it first" p
             (Expense.id e) (Expense.description e))
    | None ->
        Ok
          {
            t with
            travelers = List.filter (fun q -> q <> p) t.travelers;
            budgets = Budget.remove_person t.budgets p;
          }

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

(* will be removed later, currently here so that session and storage maintain
   more of their budget functionality than if this were to be removed *)
let set_budget t category amount =
  set_category_budget t category amount Budget.Soft
