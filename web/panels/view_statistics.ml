open Trip_tab
open Js_of_ocaml

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in
  let expenses = Trip.expenses trip in

  (* Page heading *)
  let heading = Ui.container ~class_name:"panel-heading" () in
  Dom_helpers.set_element_text heading "Trip Statistics";
  Dom_helpers.append container heading;

  (* Summary statistics *)
  let summary = Ui.container ~class_name:"statistics-grid" () in

  let add_summary_card label value =
    let card = Ui.container ~class_name:"card stat-card" () in

    let title = Ui.container ~class_name:"stat-label" () in
    Dom_helpers.set_element_text title label;

    let content = Ui.container ~class_name:"stat-value" () in
    Dom_helpers.set_element_text content value;

    Dom_helpers.append card title;
    Dom_helpers.append card content;
    Dom_helpers.append summary card
  in

  add_summary_card "Number of Expenses"
    (string_of_int (Statistics.expense_count expenses));

  add_summary_card "Total Spending"
    ("$" ^ Money.to_string (Statistics.total_spending expenses));

  add_summary_card "Average Expense"
    (match Statistics.average_expense expenses with
    | None -> "N/A"
    | Some average -> "$" ^ Money.to_string average);

  Dom_helpers.append container summary;

  (* Helper for creating titled statistic cards *)
  let add_stat_card title value parent =
    let card = Ui.container ~class_name:"card" () in

    let heading = Ui.container ~class_name:"card-heading" () in
    Dom_helpers.set_element_text heading title;

    let content = Ui.container () in
    Dom_helpers.set_element_text content value;

    content##setAttribute (Js.string "style")
      (Js.string
         "white-space: pre-wrap; overflow-wrap: anywhere; line-height: 1.6;");

    Dom_helpers.append card heading;
    Dom_helpers.append card content;
    Dom_helpers.append parent card
  in

  (* Largest and smallest expenses *)
  let expense_section = Ui.container ~class_name:"statistics-section" () in

  (* [format_optional_expense e] is the text shown inside a statistics card or
     ["No expenses recorded."] if [e = None]. The card's own title gives the
     label, so the text doesn't repeat it. *)
  let format_optional_expense = function
    | None -> "No expenses recorded."
    | Some expense -> Statistics.format_expense expense
  in

  add_stat_card "Largest Expense"
    (format_optional_expense (Statistics.largest_expense expenses))
    expense_section;

  add_stat_card "Smallest Expense"
    (format_optional_expense (Statistics.smallest_expense expenses))
    expense_section;

  (* Largest spending category *)
  add_stat_card "Largest Spending Category"
    (match Statistics.largest_category expenses with
    | None -> "No expenses recorded."
    | Some category ->
        Printf.sprintf "%s ($%s)"
          (Types.category_to_string category)
          (Money.to_string (Statistics.category_total category expenses)))
    expense_section;

  Dom_helpers.append container expense_section;

  (* Top five expenses *)
  let top_section = Ui.container ~class_name:"statistics-section" () in

  let top_expenses = Statistics.top_expenses 5 expenses in

  let top_content =
    match top_expenses with
    | [] -> "No expenses recorded."
    | expenses ->
        expenses
        |> List.mapi (fun index expense ->
            Printf.sprintf "%d. %s" (index + 1)
              (Statistics.format_expense expense))
        |> String.concat "\n"
  in

  add_stat_card "Top 5 Expenses" top_content top_section;

  Dom_helpers.append container top_section
