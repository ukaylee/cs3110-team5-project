open OUnit2
open Trip_tab

let parse input =
  match Command.parse input with
  | Ok command -> command
  | Error msg -> assert_failure ("Unexpected parse error: " ^ msg)

let test_add_traveler _ =
  match parse "add-traveler Amy" with
  | Command.Add_traveler "Amy" -> ()
  | _ -> assert_failure "Expected Add_traveler"

let test_remove_traveler _ =
  match parse "remove-traveler Amy" with
  | Command.Remove_traveler "Amy" -> ()
  | _ -> assert_failure "Expected Remove_traveler"

let test_add_expense_equal_all _ =
  match parse "add-expense Amy dining 60.00 equal all | Dinner" with
  | Command.Add_expense
      ("Amy", Types.Dining, amount, Command.Equal_all, "Dinner") ->
      assert_equal 6000 (Money.to_cents amount)
  | _ -> assert_failure "Expected Add_expense with Equal_all"

let test_add_expense_exact _ =
  match
    parse "add-expense Amy dining 60.00 exact Amy=20.00 Sandy=40.00 | Dinner"
  with
  | Command.Add_expense
      ("Amy", Types.Dining, amount, Command.Exact shares, "Dinner") ->
      assert_equal 6000 (Money.to_cents amount);
      assert_equal
        [ ("Amy", 2000); ("Sandy", 4000) ]
        (List.map
           (fun (person, money) -> (person, Money.to_cents money))
           shares)
  | _ -> assert_failure "Expected Add_expense with Exact split"

let test_add_expense_equal_people _ =
  match
    parse "add-expense Amy dining 40.00 equal Sandy Jennifer | Group dinner"
  with
  | Command.Add_expense
      ("Amy", Types.Dining, amount, Command.Equal people, "Group dinner") ->
      assert_equal 4000 (Money.to_cents amount);
      assert_equal [ "Sandy"; "Jennifer" ] people
  | _ -> assert_failure "Expected equal split with description"

let test_add_bill _ =
  match
    parse
      "add-bill Amy dining tax=5.00 tip=9.00 | Dinner at Pokebowl | Chicken \
       Pasta 18.00 Amy | Garlic Bread 8.00 Amy, Sandy"
  with
  | Command.AddBill { payer; category; bill; description } -> (
      assert_equal "Amy" payer;
      assert_equal Types.Dining category;
      assert_equal "Dinner at Pokebowl" description;
      assert_equal 500 (Money.to_cents bill.tax);
      assert_equal 900 (Money.to_cents bill.tip);
      assert_equal 2 (List.length bill.items);
      match bill.items with
      | [ first; second ] ->
          assert_equal "Chicken Pasta" first.name;
          assert_equal 1800 (Money.to_cents first.price);
          assert_equal [ "Amy" ] first.participants;

          assert_equal "Garlic Bread" second.name;
          assert_equal 800 (Money.to_cents second.price);
          assert_equal [ "Amy"; "Sandy" ] second.participants
      | _ -> assert_failure "Expected two bill items")
  | _ -> assert_failure "Expected Add_bill"

let test_delete_expense _ =
  match parse "delete-expense 3" with
  | Command.Delete_expense 3 -> ()
  | _ -> assert_failure "Expected Delete_expense"

let test_edit_expense _ =
  match
    parse "edit-expense 2 Amy dining 60.00 equal all | Dinner with friends"
  with
  | Command.Edit_expense { id; payer; category; amount; split; description } ->
      assert_equal 2 id;
      assert_equal "Amy" payer;
      assert_equal Types.Dining category;
      assert_equal 6000 (Money.to_cents amount);
      assert_equal Command.Equal_all split;
      assert_equal "Dinner with friends" description
  | _ -> assert_failure "Expected Edit_expense with updated fields"

let test_category_budget_modes _ =
  List.iter
    (fun (input, expected_category, expected_cents, expected_mode) ->
      match parse input with
      | Command.Set_category_budget (category, amount, mode) ->
          assert_equal expected_category category;
          assert_equal expected_cents (Money.to_cents amount);
          assert_equal expected_mode mode
      | _ -> assert_failure "Expected Set_category_budget")
    [
      ("budget category dining 70.00 hard", Types.Dining, 7000, Budget.Hard);
      ("budget category travel 3.50 soft", Types.Travel, 350, Budget.Soft);
    ]

let test_person_budget_modes _ =
  List.iter
    (fun (input, expected_person, expected_cents, expected_mode) ->
      match parse input with
      | Command.Set_person_budget (person, amount, mode) ->
          assert_equal expected_person person;
          assert_equal expected_cents (Money.to_cents amount);
          assert_equal expected_mode mode
      | _ -> assert_failure "Expected Set_person_budget")
    [
      ("budget person Jennifer 25.00 soft", "Jennifer", 2500, Budget.Soft);
      ("budget person Amy 10.50 hard", "Amy", 1050, Budget.Hard);
    ]

let test_budget_invalid_mode _ =
  List.iter
    (fun input ->
      match Command.parse input with
      | Error "Budget mode must be soft or hard." -> ()
      | Error message -> assert_failure ("Unexpected error: " ^ message)
      | Ok _ -> assert_failure "Expected invalid budget mode to be rejected")
    [ "budget category dining 70.00 strict"; "budget person Amy 10.00 strict" ]

let test_budget_malformed _ =
  List.iter
    (fun input ->
      match Command.parse input with
      | Error _ -> ()
      | Ok _ -> assert_failure ("Expected malformed budget command: " ^ input))
    [
      "budget dining 70.00";
      "budget category dining 70.00";
      "budget person Amy 10.00";
      "budget category unknown 70.00 hard";
      "budget person Amy invalid soft";
    ]

let test_balances _ =
  match parse "balances" with
  | Command.Balances -> ()
  | _ -> assert_failure "Expected Balances"

let test_balance_of _ =
  match parse "balance Kaylee" with
  | Command.Balance_of "Kaylee" -> ()
  | _ -> assert_failure "Expected Balance_of Kaylee"

let test_balance_usage _ =
  assert_bool "no name" (Result.is_error (Command.parse "balance"));
  assert_bool "two names" (Result.is_error (Command.parse "balance Amy Sandy"))

let test_debts _ =
  match parse "debts" with
  | Command.Debts -> ()
  | _ -> assert_failure "Expected Debts"

let test_debts_usage _ =
  assert_bool "extra word" (Result.is_error (Command.parse "debts Amy"))

let test_help _ =
  match parse "help" with
  | Command.Help -> ()
  | _ -> assert_failure "Expected Help"

let test_quit _ =
  match parse "quit" with
  | Command.Quit -> ()
  | _ -> assert_failure "Expected Quit"

let test_invalid_command _ =
  match Command.parse "not-a-command" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error for invalid command"

let test_invalid_money _ =
  match Command.parse "add-expense Amy dining abc equal all | Dinner" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error for invalid amount"

let test_invalid_id _ =
  match Command.parse "delete-expense abc" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error for invalid ID"

let test_missing_separator _ =
  match
    Command.parse
      "add-expense Amy dining 40.00 equal Sandy Jennifer Group dinner"
  with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error when separator is missing"

let test_missing_description _ =
  match Command.parse "add-expense Amy dining 40.00 equal all |" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error for missing description"

let test_edit_expense_exact _ =
  match
    parse "edit-expense 3 Amy dining 60.00 exact Amy=20.00 Sandy=40.00 | Dinner"
  with
  | Command.Edit_expense { id; payer; category; amount; split; description }
    -> (
      assert_equal 3 id;
      assert_equal "Amy" payer;
      assert_equal Types.Dining category;
      assert_equal 6000 (Money.to_cents amount);
      assert_equal "Dinner" description;
      match split with
      | Command.Exact shares ->
          assert_equal
            [ ("Amy", 2000); ("Sandy", 4000) ]
            (List.map
               (fun (person, money) -> (person, Money.to_cents money))
               shares)
      | Command.Equal_all ->
          assert_failure "Expected Exact split, got Equal_all"
      | Command.Equal _ -> assert_failure "Expected Exact split, got Equal)")
  | _ -> assert_failure "Expected Edit_expense with Exact split"

let test_add_expense_exact_with_description _ =
  match
    parse
      "add-expense Amy dining 60.00 exact Amy=20 Sandy=15 Jennifer=25 | Dinner"
  with
  | Command.Add_expense
      ("Amy", Types.Dining, amount, Command.Exact shares, description) ->
      assert_equal 6000 (Money.to_cents amount);
      assert_equal
        [ ("Amy", 2000); ("Sandy", 1500); ("Jennifer", 2500) ]
        (List.map
           (fun (person, money) -> (person, Money.to_cents money))
           shares);
      assert_equal "Dinner" description
  | _ -> assert_failure "Expected exact split with Dinner as the description"

let test_save_bare _ =
  match parse "save" with
  | Command.Save None -> ()
  | _ -> assert_failure "Expected Save None"

let test_save_with_path _ =
  match parse "save trip.save" with
  | Command.Save (Some "trip.save") -> ()
  | _ -> assert_failure "Expected Save (Some \"trip.save\")"

let test_save_too_many_args _ =
  match Command.parse "save a b" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error for extra save arguments"

let test_is_quit _ =
  assert_bool "quit is Quit" (Command.is_quit Command.Quit);
  assert_bool "help is not Quit" (not (Command.is_quit Command.Help));
  assert_bool "save is not Quit" (not (Command.is_quit (Command.Save None)))
(* ---------- payments ---------- *)

let test_add_payment _ =
  match parse "add-payment Amy Sandy 20.00 | Gas station" with
  | Command.Add_payment ("Amy", "Sandy", amount, "Gas station") ->
      assert_equal 2000 (Money.to_cents amount)
  | _ -> assert_failure "Expected Add_payment"

let test_edit_payment _ =
  match parse "edit-payment 3 Amy Sandy 25.00 | Corrected Venmo" with
  | Command.Edit_payment { id; payer; payee; amount; description } ->
      assert_equal 3 id;
      assert_equal "Amy" payer;
      assert_equal "Sandy" payee;
      assert_equal 2500 (Money.to_cents amount);
      assert_equal "Corrected Venmo" description
  | _ -> assert_failure "Expected Edit_payment"

let test_delete_payment _ =
  match parse "delete-payment 4" with
  | Command.Delete_payment 4 -> ()
  | _ -> assert_failure "Expected Delete_payment"

let test_list_payments _ =
  match parse "payments" with
  | Command.List_payments -> ()
  | _ -> assert_failure "Expected List_payments"

(* ---------- payment parsing errors ---------- *)

let test_add_payment_invalid_money _ =
  match Command.parse "add-payment Amy Sandy abc | Gas" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error for invalid amount"

let test_add_payment_missing_separator _ =
  match Command.parse "add-payment Amy Sandy 20.00 Gas station" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error when separator is missing"

let test_add_payment_empty_description _ =
  match parse "add-payment Amy Sandy 20.00 |" with
  | Command.Add_payment ("Amy", "Sandy", _, "") -> ()
  | _ -> assert_failure "Expected Add_payment with empty description"

let test_add_payment_no_description _ =
  match parse "add-payment Amy Sandy 20.00" with
  | Command.Add_payment ("Amy", "Sandy", _, "") -> ()
  | _ -> assert_failure "Expected Add_payment with empty description"

let test_edit_payment_no_description _ =
  match parse "edit-payment 3 Amy Sandy 25.00" with
  | Command.Edit_payment { id = 3; description = ""; _ } -> ()
  | _ -> assert_failure "Expected Edit_payment with empty description"

let test_add_payment_too_few_args _ =
  match Command.parse "add-payment Amy 20.00 | Gas" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error for missing payee"

let test_add_payment_extra_tokens_before_pipe _ =
  (* Nothing may appear between the amount and '|' for a payment. *)
  match Command.parse "add-payment Amy Sandy 20.00 extra | Gas" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error for unexpected tokens"

let test_edit_payment_invalid_id _ =
  match Command.parse "edit-payment abc Amy Sandy 20.00 | Gas" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error for invalid ID"

let test_delete_payment_invalid_id _ =
  match Command.parse "delete-payment abc" with
  | Error _ -> ()
  | Ok _ -> assert_failure "Expected an error for invalid ID"

let test_parse_largest_category _ =
  assert_equal
    (Ok Command.Largest_category)
    (Command.parse "largest-category")

let test_parse_expense_count _ =
  assert_equal (Ok Command.Expense_count)
    (Command.parse "expense-count")

let test_parse_total_spending _ =
  assert_equal (Ok Command.Total_spending)
    (Command.parse "total-spending")

let test_parse_average_expense _ =
  assert_equal (Ok Command.Average_expense)
    (Command.parse "average-expense")

let test_parse_largest_expense _ =
  assert_equal (Ok Command.Largest_expense)
    (Command.parse "largest-expense")

let test_parse_smallest_expense _ =
  assert_equal (Ok Command.Smallest_expense)
    (Command.parse "smallest-expense")

let test_parse_top_expenses _ =
  assert_equal (Ok (Command.Top_expenses 3))
    (Command.parse "top-expenses 3")

let test_parse_top_expenses_invalid _ =
  assert_bool "Expected invalid count to fail"
    (match Command.parse "top-expenses abc" with
    | Error _ -> true
    | Ok _ -> false)

let suite =
  "Command tests"
  >::: [
         "add traveler" >:: test_add_traveler;
         "remove traveler" >:: test_remove_traveler;
         "equal all expense" >:: test_add_expense_equal_all;
         "exact expense" >:: test_add_expense_exact;
         "edit expense exact" >:: test_edit_expense_exact;
         "equal people expense" >:: test_add_expense_equal_people;
         "add bill" >:: test_add_bill;
         "delete expense" >:: test_delete_expense;
         "edit expense" >:: test_edit_expense;
         "category budget modes" >:: test_category_budget_modes;
         "person budget modes" >:: test_person_budget_modes;
         "budget invalid mode" >:: test_budget_invalid_mode;
         "budget malformed" >:: test_budget_malformed;
         "balances" >:: test_balances;
         "balance NAME" >:: test_balance_of;
         "invalid balance usage" >:: test_balance_usage;
         "debts" >:: test_debts;
         "invalid debts usage" >:: test_debts_usage;
         "help" >:: test_help;
         "quit" >:: test_quit;
         "invalid command" >:: test_invalid_command;
         "invalid money" >:: test_invalid_money;
         "invalid ID" >:: test_invalid_id;
         "missing separator" >:: test_missing_separator;
         "missing description" >:: test_missing_description;
         "add_expense_exact_with_description"
         >:: test_add_expense_exact_with_description;
         "save bare" >:: test_save_bare;
         "save with path" >:: test_save_with_path;
         "save too many args" >:: test_save_too_many_args;
         "is_quit" >:: test_is_quit;
         "add payment" >:: test_add_payment;
         "edit payment" >:: test_edit_payment;
         "delete payment" >:: test_delete_payment;
         "list payments" >:: test_list_payments;
         "add payment invalid money" >:: test_add_payment_invalid_money;
         "add payment missing separator" >:: test_add_payment_missing_separator;
         "add payment empty description" >:: test_add_payment_empty_description;
         "add payment no description" >:: test_add_payment_no_description;
         "edit payment no description" >:: test_edit_payment_no_description;
         "add payment too few args" >:: test_add_payment_too_few_args;
         "add payment extra tokens before pipe"
         >:: test_add_payment_extra_tokens_before_pipe;
         "edit payment invalid id" >:: test_edit_payment_invalid_id;
         "delete payment invalid id" >:: test_delete_payment_invalid_id;
         "largest category">::test_parse_largest_category;
         "parse expense count" >:: test_parse_expense_count;
         "parse total spending" >:: test_parse_total_spending;
         "parse average expense" >:: test_parse_average_expense;
         "parse largest expense" >:: test_parse_largest_expense;
         "parse smallest expense" >:: test_parse_smallest_expense;
         "parse top expenses" >:: test_parse_top_expenses;
         "parse top expenses invalid" >:: test_parse_top_expenses_invalid;
       ]

let () = run_test_tt_main suite
