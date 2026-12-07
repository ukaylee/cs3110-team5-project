open OUnit2
open Trip_tab

(* Helpers *)

let money cents = Money.of_cents cents
let cents amount = Money.to_cents amount

let make_expense ?(category = Types.Dining) id description amount =
  match
    Expense.make ~id ~description ~payer:"Amy" ~category
      ~total:(Money.of_cents amount)
      ~shares:[ ("Amy", Money.of_cents amount) ]
  with
  | Ok expense -> expense
  | Error msg -> failwith msg

let expense1 = make_expense 1 "Coffee" 500
let expense2 = make_expense 2 "Dinner" 2500
let expense3 = make_expense 3 "Hotel" 10000
let expense4 = make_expense 4 "Lunch" 1500
let expenses = [ expense1; expense2; expense3; expense4 ]

(* Expense count *)

let test_count_empty _ = assert_equal 0 (Statistics.expense_count [])
let test_count_multiple _ = assert_equal 4 (Statistics.expense_count expenses)
let test_count_one _ = assert_equal 1 (Statistics.expense_count [ expense1 ])

(* Total spending *)

let test_total_empty _ = assert_equal 0 (cents (Statistics.total_spending []))

let test_total_multiple _ =
  assert_equal 14500 (cents (Statistics.total_spending expenses))

let test_total_one _ =
  assert_equal 500 (cents (Statistics.total_spending [ expense1 ]))

(* Average expense *)

let test_average_empty _ = assert_equal None (Statistics.average_expense [])

let test_average_one _ =
  match Statistics.average_expense [ expense1 ] with
  | None -> assert_failure "Expected an average"
  | Some average -> assert_equal 500 (cents average)

let test_average_multiple _ =
  match Statistics.average_expense expenses with
  | None -> assert_failure "Expected an average"
  | Some average -> assert_equal 3625 (cents average)

(* Largest expense *)

let test_largest_empty _ = assert_equal None (Statistics.largest_expense [])

let test_largest_expense _ =
  match Statistics.largest_expense expenses with
  | None -> assert_failure "Expected a largest expense"
  | Some expense -> assert_equal 10000 (cents (Expense.total expense))

let test_largest_single _ =
  match Statistics.largest_expense [ expense1 ] with
  | None -> assert_failure "Expected an expense"
  | Some expense -> assert_equal 500 (cents (Expense.total expense))

(* Smallest expense *)

let test_smallest_empty _ = assert_equal None (Statistics.smallest_expense [])

let test_smallest_expense _ =
  match Statistics.smallest_expense expenses with
  | None -> assert_failure "Expected a smallest expense"
  | Some expense -> assert_equal 500 (cents (Expense.total expense))

(* Top expenses *)

let test_top_zero _ = assert_equal [] (Statistics.top_expenses 0 expenses)

let test_top_negative _ =
  assert_equal [] (Statistics.top_expenses (-1) expenses)

let test_top_one _ =
  match Statistics.top_expenses 1 expenses with
  | [ expense ] -> assert_equal 10000 (cents (Expense.total expense))
  | _ -> assert_failure "Expected exactly one expense"

let test_top_three _ =
  let result = Statistics.top_expenses 3 expenses in
  let amounts = List.map (fun e -> cents (Expense.total e)) result in
  assert_equal [ 10000; 2500; 1500 ] amounts

let test_top_more_than_count _ =
  assert_equal 4 (List.length (Statistics.top_expenses 10 expenses))

let test_top_empty _ = assert_equal [] (Statistics.top_expenses 3 [])

(* Largest category *)

let test_largest_category_empty _ =
  assert_equal None (Statistics.largest_category [])

let test_largest_category _ =
  let expenses =
    [
      make_expense ~category:Types.Dining 5 "Dinner" 2000;
      make_expense ~category:Types.Lodging 6 "Hotel" 10000;
      make_expense ~category:Types.Travel 7 "Flight" 5000;
      make_expense ~category:Types.Shopping 8 "Souvenirs" 1500;
    ]
  in
  assert_equal (Some Types.Lodging) (Statistics.largest_category expenses)

(** Checks that multiple expenses in one category are added together. *)
let test_largest_category_combined_totals _ =
  let expenses =
    [
      make_expense ~category:Types.Dining 9 "Dinner" 3000;
      make_expense ~category:Types.Dining 10 "Lunch" 3000;
      make_expense ~category:Types.Lodging 11 "Hotel" 5000;
    ]
  in
  assert_equal (Some Types.Dining) (Statistics.largest_category expenses)

(** Ties are resolved using the order in Types.all_categories. *)
let test_largest_category_tie _ =
  match Types.all_categories with
  | first :: second :: _ ->
      let expenses =
        [
          make_expense ~category:second 12 "Second category" 5000;
          make_expense ~category:first 13 "First category" 5000;
        ]
      in
      assert_equal (Some first) (Statistics.largest_category expenses)
  | _ -> assert_failure "Expected at least two categories"

(** Formatting tests *)

let test_format_expense_count _ =
  assert_equal "Number of expenses: 4"
    (Statistics.format_expense_count expenses)

let test_format_total_spending _ =
  assert_equal "Total spending: $145.00"
    (Statistics.format_total_spending expenses)

let test_format_average_expense _ =
  assert_equal "Average expense: $36.25"
    (Statistics.format_average_expense expenses)

let test_format_average_expense_empty _ =
  assert_equal "No expenses recorded." (Statistics.format_average_expense [])

let test_format_largest_expense _ =
  assert_equal "Largest expense: Hotel - lodging ($100.00)"
    (Statistics.format_largest_expense
       [ make_expense ~category:Types.Lodging 5 "Hotel" 10000 ])

let test_format_largest_expense_empty _ =
  assert_equal "No expenses recorded." (Statistics.format_largest_expense [])

let test_format_smallest_expense _ =
  assert_equal "Smallest expense: Coffee - dining ($5.00)"
    (Statistics.format_smallest_expense [ make_expense 6 "Coffee" 500 ])

let test_format_smallest_expense_empty _ =
  assert_equal "No expenses recorded." (Statistics.format_smallest_expense [])

let test_format_top_expenses _ =
  assert_equal
    "Top expenses:\n\
     Hotel - dining ($100.00)\n\
     Dinner - dining ($25.00)\n\
     Lunch - dining ($15.00)"
    (Statistics.format_top_expenses 3 expenses)

let test_format_top_expenses_empty _ =
  assert_equal "No expenses recorded." (Statistics.format_top_expenses 3 [])

let test_format_largest_category_empty _ =
  assert_equal "No expenses recorded." (Statistics.format_largest_category [])

let test_format_largest_category _ =
  let category_expenses =
    [
      make_expense ~category:Types.Dining 7 "Dinner" 2000;
      make_expense ~category:Types.Lodging 8 "Hotel" 10000;
      make_expense ~category:Types.Travel 9 "Flight" 5000;
    ]
  in
  assert_equal "Largest spending category: lodging ($100.00)"
    (Statistics.format_largest_category category_expenses)
(* Test suite *)

let suite =
  "Statistics tests"
  >::: [
         "count empty" >:: test_count_empty;
         "count multiple" >:: test_count_multiple;
         "count one" >:: test_count_one;
         "total empty" >:: test_total_empty;
         "total multiple" >:: test_total_multiple;
         "total one" >:: test_total_one;
         "average empty" >:: test_average_empty;
         "average one" >:: test_average_one;
         "average multiple" >:: test_average_multiple;
         "largest empty" >:: test_largest_empty;
         "largest expense" >:: test_largest_expense;
         "largest single" >:: test_largest_single;
         "smallest empty" >:: test_smallest_empty;
         "smallest expense" >:: test_smallest_expense;
         "top zero" >:: test_top_zero;
         "top negative" >:: test_top_negative;
         "top one" >:: test_top_one;
         "top three" >:: test_top_three;
         "top more than count" >:: test_top_more_than_count;
         "top empty" >:: test_top_empty;
         "largest category empty" >:: test_largest_category_empty;
         "largest category" >:: test_largest_category;
         "largest category tie" >:: test_largest_category_tie;
         "format expense count" >:: test_format_expense_count;
         "format total spending" >:: test_format_total_spending;
         "format average expense" >:: test_format_average_expense;
         "format average expense empty" >:: test_format_average_expense_empty;
         "format largest expense" >:: test_format_largest_expense;
         "format largest expense empty" >:: test_format_largest_expense_empty;
         "format smallest expense" >:: test_format_smallest_expense;
         "format smallest expense empty" >:: test_format_smallest_expense_empty;
         "format top expenses" >:: test_format_top_expenses;
         "format top expenses empty" >:: test_format_top_expenses_empty;
         "format largest category empty" >:: test_format_largest_category_empty;
         "format largest category" >:: test_format_largest_category;
         "format largest category combined totals">:: test_largest_category_combined_totals
       ]

let () = run_test_tt_main suite
