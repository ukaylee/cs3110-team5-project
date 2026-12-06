(** Returns the number of expenses. *)
let expense_count expenses = List.length expenses

(** Returns the total amount spent across all expenses. *)
let total_spending expenses =
  List.fold_left
    (fun total expense -> Money.add total (Expense.total expense))
    (Money.of_cents 0) expenses

(** Returns the average expense amount, or None if there are no expenses. *)
let average_expense expenses =
  match expenses with
  | [] -> None
  | _ ->
      let total = total_spending expenses in
      let count = List.length expenses in
      let cents = Money.to_cents total in
      Some (Money.of_cents (cents / count))

(** Returns the largest individual expense, if one exists. *)
let largest_expense expenses =
  match expenses with
  | [] -> None
  | first :: rest ->
      Some
        (List.fold_left
           (fun largest expense ->
             if
               Money.to_cents (Expense.total expense)
               > Money.to_cents (Expense.total largest)
             then expense
             else largest)
           first rest)

(** Returns at most [n] expenses, sorted from largest to smallest. *)
let smallest_expense expenses =
  match expenses with
  | [] -> None
  | first :: rest ->
      Some
        (List.fold_left
           (fun smallest expense ->
             if
               Money.to_cents (Expense.total expense)
               < Money.to_cents (Expense.total smallest)
             then expense
             else smallest)
           first rest)

(** Returns at most [n] expenses, sorted from largest to smallest. *)
let top_expenses n expenses =
  if n <= 0 then []
  else
    expenses
    |> List.stable_sort (fun e1 e2 ->
        compare
          (Money.to_cents (Expense.total e2))
          (Money.to_cents (Expense.total e1)))
    |> List.filteri (fun i _ -> i < n)

(** Returns the category with the highest total spending, if expenses exist.
    Ties are resolved using the order in [Types.all_categories]. *)
let largest_category expenses =
  match expenses with
  | [] -> None
  | _ ->
      let category_totals =
        List.map
          (fun category ->
            let total =
              List.fold_left
                (fun acc expense ->
                  if Expense.category expense = category then
                    Money.add acc (Expense.total expense)
                  else acc)
                (Money.of_cents 0) expenses
            in
            (category, total))
          Types.all_categories
      in
      let largest, _ =
        List.fold_left
          (fun (best_category, best_total) (category, total) ->
            if Money.compare total best_total > 0 then (category, total)
            else (best_category, best_total))
          (List.hd category_totals) (List.tl category_totals)
      in
      Some largest

(** Formats the number of expenses. *)
let format_expense_count expenses =
  Printf.sprintf "Number of expenses: %d" (expense_count expenses)

(** Formats the total spending. *)
let format_total_spending expenses =
  Printf.sprintf "Total spending: $%s"
    (Money.to_string (total_spending expenses))

(** Formats the average expense. *)
let format_average_expense expenses =
  match average_expense expenses with
  | None -> "No expenses recorded."
  | Some average ->
      Printf.sprintf "Average expense: $%s" (Money.to_string average)

(** Formats an expense. *)
let format_expense expense =
  Printf.sprintf "%s - %s ($%s)"
    (Expense.description expense)
    (Types.category_to_string (Expense.category expense))
    (Money.to_string (Expense.total expense))

(** Formats the largest expense. *)
let format_largest_expense expenses =
  match largest_expense expenses with
  | None -> "No expenses recorded."
  | Some expense -> "Largest expense: " ^ format_expense expense

(** Formats the smallest expense. *)
let format_smallest_expense expenses =
  match smallest_expense expenses with
  | None -> "No expenses recorded."
  | Some expense -> "Smallest expense: " ^ format_expense expense

(** Formats the top expenses*)
let format_top_expenses n expenses =
  match top_expenses n expenses with
  | [] -> "No expenses recorded."
  | top -> "Top expenses:\n" ^ String.concat "\n" (List.map format_expense top)

(** Formats the category with the highest total spending. *)
let format_largest_category expenses =
  match largest_category expenses with
  | None -> "No expenses recorded."
  | Some category ->
      let total =
        List.fold_left
          (fun total expense ->
            if Expense.category expense = category then
              Money.add total (Expense.total expense)
            else total)
          Money.zero expenses
      in
      Printf.sprintf "Largest spending category: %s ($%s)"
        (Types.category_to_string category)
        (Money.to_string total)