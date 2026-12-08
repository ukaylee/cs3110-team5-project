type t = { trip : Trip.t }
(** AF: A session wraps the current state of a trip as [{trip}]. RI: none. *)

(** [create trip] creates a session containing [trip]. *)
let create trip = { trip }

(** [trip session] returns the trip stored in [session]. *)
let trip session = session.trip

(* ACTIONS *)

(** [add_expense session expense] adds [expense] to the session's trip. *)
let add_expense session expense =
  match Trip.add_expense session.trip expense with
  | Error msg -> Error msg
  | Ok updated_trip -> Ok { trip = updated_trip }

(** [add_traveler session person] adds [person] to the session's trip. *)
let add_traveler session person =
  match Trip.add_traveler session.trip person with
  | Error msg -> Error msg
  | Ok updated_trip -> Ok { trip = updated_trip }

(** [remove_traveler session person] removes [person] from the session's trip.
*)
let remove_traveler session person =
  match Trip.remove_traveler session.trip person with
  | Error msg -> Error msg
  | Ok updated_trip -> Ok { trip = updated_trip }

(** [delete_expense session id] removes the expense with identifier [id]. *)
let delete_expense session id =
  match Trip.delete_expense session.trip id with
  | Error msg -> Error msg
  | Ok updated_trip -> Ok { trip = updated_trip }

(** [edit_expense session expense] replaces the matching expense in the trip. *)
let edit_expense session expense =
  match Trip.edit_expense session.trip expense with
  | Error msg -> Error msg
  | Ok updated_trip -> Ok { trip = updated_trip }

(** [add_payment session payment] adds [payment] to the session's trip. *)
let add_payment session payment =
  match Trip.add_payment session.trip payment with
  | Error msg -> Error msg
  | Ok updated_trip -> Ok { trip = updated_trip }

(** [edit_payment session payment] replaces the matching payment in the trip. *)
let edit_payment session payment =
  match Trip.edit_payment session.trip payment with
  | Error msg -> Error msg
  | Ok updated_trip -> Ok { trip = updated_trip }

(** [delete_payment session id] removes the payment with identifier [id]. *)
let delete_payment session id =
  match Trip.delete_payment session.trip id with
  | Error msg -> Error msg
  | Ok updated_trip -> Ok { trip = updated_trip }

(** [set_category_budget session category amount mode] sets the budget for
    [category] to [amount] with the given [mode]. *)
let set_category_budget session category amount mode =
  match Trip.set_category_budget session.trip category amount mode with
  | Error msg -> Error msg
  | Ok updated_trip -> Ok { trip = updated_trip }

(** [set_person_budget session person amount mode] sets the budget for [person]
    to [amount] with the given [mode]. *)
let set_person_budget session person amount mode =
  match Trip.set_person_budget session.trip person amount mode with
  | Error msg -> Error msg
  | Ok updated_trip -> Ok { trip = updated_trip }

(** [add_bill session description payer category bill] creates an itemized
    expense from [bill] and adds it to the trip. *)
let add_bill session description payer category bill =
  let id = Trip.next_id session.trip in
  match Split.itemized id description payer category bill with
  | Error msg -> Error msg
  | Ok expense -> add_expense session expense

(* HELPERS *)

(* helpers subsection: formatters for printing *)

(** [format_shares expense] formats each person's share of [expense] as a
    comma-separated list. *)
let format_shares expense =
  Expense.shares expense
  |> List.map (fun (person, amount) ->
      Printf.sprintf "%s $%s" person (Money.to_string amount))
  |> String.concat ", "

(** [format_expense expense] formats [expense] for display, including its
    description, payer, total, and individual shares. *)
let format_expense expense =
  let shares = format_shares expense in

  Printf.sprintf "%d: %s | Paid by %s | Total: $%s\n   Shares: %s"
    (Expense.id expense)
    (Expense.description expense)
    (Expense.payer expense)
    (Money.to_string (Expense.total expense))
    shares

(** [format_payment payment] formats [payment] for display, including its
    description when one is present. *)
let format_payment payment =
  let base =
    Printf.sprintf "%d: %s pays %s $%s" (Payment.id payment)
      (Payment.payer payment) (Payment.payee payment)
      (Money.to_string (Payment.amount payment))
  in
  match Payment.description payment with
  | "" -> base
  | d -> base ^ " | " ^ d

(* formatters subsection end *)

(** [split_equally amount people] divides [amount] evenly among [people].
    Returns an error when the list is empty or the amount is negative. *)
let split_equally amount people =
  if people = [] then Error "Cannot split an expense among zero travelers."
  else if Money.compare amount Money.zero < 0 then
    Error "Cannot split a negative expense."
  else
    let amounts = Money.split_evenly amount (List.length people) in
    Ok (List.combine people amounts)

(** [calculate_shares session amount spec] calculates shares according to
    [spec], using all trip travelers for [Command.Equal_all]. *)
let calculate_shares session amount = function
  | Command.Equal_all -> split_equally amount (Trip.travelers session.trip)
  | Command.Equal people -> split_equally amount people
  | Command.Exact shares -> Ok shares

(** [add_split_expense session payer category amount split_spec description]
    creates and adds an expense with shares calculated from [split_spec]. *)
let add_split_expense session payer category amount split_spec description =
  let id = Trip.next_id session.trip in
  match calculate_shares session amount split_spec with
  | Error msg -> Error msg
  | Ok shares -> (
      match
        Expense.make ~id ~description ~payer ~category ~total:amount ~shares
      with
      | Error msg -> Error msg
      | Ok expense -> add_expense session expense)

(** [edit_split_expense session id payer category amount split_spec description]
    creates an updated expense with calculated shares and replaces the expense
    identified by [id]. *)
let edit_split_expense session id payer category amount split_spec description =
  match calculate_shares session amount split_spec with
  | Error msg -> Error msg
  | Ok shares -> (
      match
        Expense.make ~id ~description ~payer ~category ~total:amount ~shares
      with
      | Error msg -> Error msg
      | Ok expense -> edit_expense session expense)

(** [convert_bill bill] converts a Command.bill into a Split.bill. *)
let convert_bill (bill : Command.bill) : Split.bill =
  {
    items =
      List.map
        (fun (item : Command.bill_item) ->
          {
            Split.name = item.name;
            price = item.price;
            participants = item.participants;
          })
        bill.items;
    tax = bill.tax;
    tip = bill.tip;
  }

(** [action_with_message result message] preserves an action's error, or pairs
    its updated session with [message] on success. *)
let action_with_message result message =
  match result with
  | Ok updated_session -> Ok (updated_session, message)
  | Error msg -> Error msg

(** [expense_header action trip id] is ["<action> #<id>: <description>"]
    followed by an indented ["<payer> paid $<total> for <category>"] line, using
    the expense with id [id] in [trip]. [action] names what happened and to
    what, e.g. ["Added expense"] or ["Added bill"]. It is ["<action> #<id>"] if
    [trip] has no such expense. *)
let expense_header action trip id =
  match Trip.find_expense trip id with
  | None -> Printf.sprintf "%s #%d" action id
  | Some e ->
      Printf.sprintf "%s #%d: %s\n  %s paid $%s for %s" action id
        (Expense.description e) (Expense.payer e)
        (Money.to_string (Expense.total e))
        (Types.category_to_string (Expense.category e))

(** [with_balance_change session result header] is [Error msg] if [result] is
    [Error msg]. If [result] is [Ok s'], it is [Ok (s', msg)], where [msg] is
    [header s'.trip], a newline, and an indented [Balance.change_to_string] of
    the difference between [Trip.balances session.trip] and
    [Trip.balances s'.trip]. *)
let with_balance_change session result header =
  match result with
  | Error msg -> Error msg
  | Ok updated ->
      let change =
        Balance.diff
          ~before:(Trip.balances session.trip)
          ~after:(Trip.balances updated.trip)
      in
      Ok
        (updated, header updated.trip ^ "\n  " ^ Balance.change_to_string change)

(** [apply session command] executes [command] on [session]. Returns the updated
    session and a success message, or an error message if the command cannot be
    completed. *)
let apply session command =
  match command with
  | Command.Add_traveler person ->
      action_with_message
        (add_traveler session person)
        ("Added traveler: " ^ person)
  | Command.Remove_traveler person ->
      action_with_message
        (remove_traveler session person)
        ("Removed traveler: " ^ person)
  | Command.Add_expense (payer, category, amount, split_spec, description) ->
      let id = Trip.next_id session.trip in
      with_balance_change session
        (add_split_expense session payer category amount split_spec description)
        (fun trip -> expense_header "Added expense" trip id)
  | Command.AddBill { description; payer; category; bill } ->
      let split_bill = convert_bill bill in
      let id = Trip.next_id session.trip in
      with_balance_change session
        (add_bill session description payer category split_bill) (fun trip ->
          expense_header "Added bill" trip id)
  | Command.Edit_expense { id; payer; category; amount; split; description } ->
      with_balance_change session
        (edit_split_expense session id payer category amount split description)
        (fun trip -> expense_header "Edited expense" trip id)
  | Command.Delete_expense id ->
      with_balance_change session (delete_expense session id) (fun _ ->
          expense_header "Deleted expense" session.trip id)
  | Command.List_expenses ->
      let expenses = Trip.expenses session.trip in
      let message =
        if expenses = [] then "No expenses yet."
        else expenses |> List.map format_expense |> String.concat "\n"
      in
      Ok (session, message)
  | Command.Add_payment (payer, payee, amount, description) -> (
      let id = Trip.next_payment_id session.trip in
      match Payment.make ~id ~payer ~payee ~amount ~description with
      | Error msg -> Error msg
      | Ok payment ->
          action_with_message
            (add_payment session payment)
            (match description with
            | "" -> "Added payment"
            | d -> "Added payment: " ^ d))
  | Command.Edit_payment { id; payer; payee; amount; description } -> (
      match Payment.make ~id ~payer ~payee ~amount ~description with
      | Error msg -> Error msg
      | Ok payment ->
          action_with_message
            (edit_payment session payment)
            ("Edited payment: " ^ string_of_int id))
  | Command.Delete_payment id ->
      let description =
        match Trip.find_payment session.trip id with
        | Some p -> Payment.description p
        | None -> ""
      in
      action_with_message
        (delete_payment session id)
        (match description with
        | "" -> "Deleted payment"
        | d -> "Deleted payment: " ^ d)
  | Command.List_payments ->
      let payments = Trip.payments session.trip in
      let message =
        if payments = [] then "No payments yet."
        else payments |> List.map format_payment |> String.concat "\n"
      in
      Ok (session, message)
  | Command.Balances ->
      let balances = Trip.balances session.trip in
      Ok (session, Balance.to_string balances)
  | Command.Balance_of person -> (
      let balances = Trip.balances session.trip in
      match Balance.person_to_string balances person with
      | Error msg -> Error msg
      | Ok message -> Ok (session, message))
  | Command.Debts ->
      let trip = session.trip in
      Ok
        ( session,
          Balance.debts_to_string
            (Balance.pairwise (Trip.travelers trip) (Trip.expenses trip)
               (Trip.payments trip)) )
  | Command.Settle ->
      let balances = Trip.balances session.trip in
      let payments = Settle.payments balances in
      Ok (session, Settle.to_string payments)
  | Command.Set_category_budget (category, amount, mode) ->
      action_with_message
        (set_category_budget session category amount mode)
        "Category budget updated"
  | Command.Set_person_budget (person, amount, mode) ->
      action_with_message
        (set_person_budget session person amount mode)
        "Person budget updated"
  | Command.Report ->
      let travelers = Trip.travelers session.trip in
      let expenses = Trip.expenses session.trip in
      let budgets = Trip.budget_state session.trip in
      let report = Report.format_report travelers expenses budgets in
      Ok (session, report)
  | Command.Expense_count ->
      let expenses = Trip.expenses session.trip in
      Ok (session, Statistics.format_expense_count expenses)
  | Command.Total_spending ->
      let expenses = Trip.expenses session.trip in
      Ok (session, Statistics.format_total_spending expenses)
  | Command.Average_expense ->
      let expenses = Trip.expenses session.trip in
      Ok (session, Statistics.format_average_expense expenses)
  | Command.Largest_expense ->
      let expenses = Trip.expenses session.trip in
      Ok (session, Statistics.format_largest_expense expenses)
  | Command.Smallest_expense ->
      let expenses = Trip.expenses session.trip in
      Ok (session, Statistics.format_smallest_expense expenses)
  | Command.Top_expenses n ->
      let expenses = Trip.expenses session.trip in
      Ok (session, Statistics.format_top_expenses n expenses)
  | Command.Largest_category ->
      let expenses = Trip.expenses session.trip in
      Ok (session, Statistics.format_largest_category expenses)
  | Command.Save _ ->
      Error "save must be handled by the terminal, not Session.apply"
  | Command.Help ->
      Ok
        ( session,
          String.concat "\n"
            [
              "Available commands:";
              "  add-traveler NAME";
              "  remove-traveler NAME";
              "  add-expense PAYER CATEGORY AMOUNT SPLIT | DESCRIPTION";
              "  add-bill PAYER CATEGORY tax=X tip=Y | DESCRIPTION | ITEM \
               PRICE PEOPLE";
              "  edit-expense ID PAYER CATEGORY AMOUNT SPLIT | DESCRIPTION";
              "  delete-expense ID";
              "  expenses";
              "  add-payment PAYER PAYEE AMOUNT [| DESCRIPTION]";
              "  edit-payment ID PAYER PAYEE AMOUNT [| DESCRIPTION]";
              "  delete-payment ID";
              "  payments";
              "  balances";
              "  balance NAME";
              "  debts";
              "  settle";
              "  budget category CATEGORY AMOUNT soft|hard";
              "  budget person NAME AMOUNT soft|hard";
              "  report";
              "  expense-count";
              "  total-spending";
              "  average-expense";
              "  largest-expense";
              "  smallest-expense";
              "  top-expenses N";
              "  largest-category";
              "  save [FILE]";
              "  help";
              "  quit";
            ] )
  | Command.Quit -> Ok (session, "Goodbye!")
