(** Tests for {!Trip}. Expected values are worked out by hand, mostly from the
    team's balance/settle scenario 1 (Amy, Sandy, Jennifer, Kaylee; gas, dinner,
    souvenirs). Expenses are built directly with [Expense.make] and
    [Money.of_cents]. *)

open OUnit2
open Trip_tab

(* ---------- helpers ---------- *)

let cents = Money.of_cents

(** [ok r] is the value inside [Ok]; fails the test on [Error]. *)
let ok = function
  | Ok x -> x
  | Error msg -> assert_failure ("expected Ok but got Error: " ^ msg)

(** [assert_error what r] fails unless [r] is an [Error]. *)
let assert_error what = function
  | Ok _ -> assert_failure (what ^ ": expected Error but got Ok")
  | Error _ -> ()

(** [expense ~id ~payer ~total shares] builds a dining expense; amounts are in
    cents. *)
let expense ~id ~payer ~total shares =
  ok
    (Expense.make ~id ~description:"test" ~payer ~category:Types.Dining
       ~total:(cents total)
       ~shares:(List.map (fun (p, c) -> (p, cents c)) shares))

(** [payment ~id ~payer ~payee ~amount] builds a payment; amount is in cents. *)
let payment ~id ~payer ~payee ~amount =
  ok (Payment.make ~id ~payer ~payee ~amount:(cents amount) ~description:"test")

let payment_ids t = List.map Payment.id (Trip.payments t)

(** [cents_of b p] is [p]'s balance in cents, from [Trip.balances]. *)
let cents_of balances p = Money.to_cents (Balance.net balances p)

let trip_with names =
  List.fold_left
    (fun t p -> ok (Trip.add_traveler t p))
    (Trip.create ~name:"Weekend")
    names

let four = [ "Amy"; "Sandy"; "Jennifer"; "Kaylee" ]
let ids t = List.map Expense.id (Trip.expenses t)
let string_of_ints l = "[" ^ String.concat "; " (List.map string_of_int l) ^ "]"
let string_of_strings l = "[" ^ String.concat "; " l ^ "]"

let budgets_str t =
  List.map
    (fun (c, m) -> Types.category_to_string c ^ "=" ^ Money.to_string m)
    (Trip.budgets t)

let check_ids what expected t =
  assert_equal ~msg:what ~printer:string_of_ints expected (ids t)

let check_people what expected t =
  assert_equal ~msg:what ~printer:string_of_strings expected (Trip.travelers t)

(* Scenario 1 expenses. Payer need not be a participant (souvenirs). *)
let gas () =
  expense ~id:1 ~payer:"Sandy" ~total:4000
    [ ("Amy", 1000); ("Sandy", 1000); ("Jennifer", 1000); ("Kaylee", 1000) ]

let dinner () =
  expense ~id:2 ~payer:"Amy" ~total:6000
    [ ("Amy", 2000); ("Sandy", 1500); ("Jennifer", 2500) ]

let souvenirs () =
  expense ~id:3 ~payer:"Jennifer" ~total:3000
    [ ("Amy", 1500); ("Kaylee", 1500) ]

(** [scenario1 ()] is the four travelers with all three expenses added. *)
let scenario1 () =
  let t = trip_with four in
  let t = ok (Trip.add_expense t (gas ())) in
  let t = ok (Trip.add_expense t (dinner ())) in
  ok (Trip.add_expense t (souvenirs ()))

(* ---------- create ---------- *)

let test_create _ =
  let t = Trip.create ~name:"Weekend" in
  assert_equal ~printer:Fun.id "Weekend" (Trip.name t);
  check_people "no travelers" [] t;
  check_ids "no expenses" [] t;
  assert_equal ~printer:string_of_strings [] (budgets_str t);
  assert_equal ~printer:string_of_int 1 (Trip.next_id t)

(* ---------- travelers ---------- *)

let test_add_traveler_order _ =
  let t = trip_with four in
  check_people "insertion order" four t

let test_add_traveler_empty _ =
  let t = trip_with [ "Amy" ] in
  assert_error "empty name" (Trip.add_traveler t "");
  assert_error "spaces only" (Trip.add_traveler t "   ");
  check_people "unchanged after errors" [ "Amy" ] t

let test_add_traveler_duplicate _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  assert_error "duplicate" (Trip.add_traveler t "Amy");
  check_people "unchanged after error" [ "Amy"; "Sandy" ] t

let test_add_traveler_case_sensitive _ =
  (* Names are exact (Types.person). If the team decides to reject names that
     differ only by case, change this test with the code. *)
  let t = trip_with [ "Amy" ] in
  let t = ok (Trip.add_traveler t "amy") in
  check_people "both spellings" [ "Amy"; "amy" ] t

let test_add_traveler_trims _ =
  let t = trip_with [ "  Sandy " ] in
  check_people "stored without the spaces" [ "Sandy" ] t;
  assert_error "trailing space" (Trip.add_traveler t "Sandy ");
  assert_error "leading space" (Trip.add_traveler t " Sandy");
  check_people "unchanged after errors" [ "Sandy" ] t

let test_is_traveler _ =
  let t = trip_with [ "Amy" ] in
  assert_bool "Amy is a traveler" (Trip.is_traveler t "Amy");
  assert_bool "Zed is not" (not (Trip.is_traveler t "Zed"));
  assert_bool "exact match only" (not (Trip.is_traveler t "amy"))

let test_remove_traveler_unknown _ =
  let t = trip_with [ "Amy" ] in
  assert_error "unknown person" (Trip.remove_traveler t "Zed")

let test_remove_traveler_free _ =
  (* Nobody has expenses yet, so removal works and keeps the others' order. *)
  let t = trip_with four in
  let t = ok (Trip.remove_traveler t "Sandy") in
  check_people "Sandy gone, order kept" [ "Amy"; "Jennifer"; "Kaylee" ] t

let test_remove_traveler_in_expense _ =
  let t = scenario1 () in
  (* Jennifer only pays for souvenirs (not in its shares) but is in gas and
     dinner shares; Kaylee is in gas and souvenir shares. Each is involved. *)
  assert_error "payer/participant" (Trip.remove_traveler t "Jennifer");
  assert_error "participant" (Trip.remove_traveler t "Kaylee");
  check_people "unchanged after errors" four t

let test_remove_traveler_payer_only _ =
  (* Zoe pays but is not in the shares; she still cannot be removed. *)
  let t = trip_with [ "Amy"; "Zoe" ] in
  let e = expense ~id:1 ~payer:"Zoe" ~total:1000 [ ("Amy", 1000) ] in
  let t = ok (Trip.add_expense t e) in
  assert_error "payer only" (Trip.remove_traveler t "Zoe");
  (* After deleting the expense, removal succeeds. *)
  let t = ok (Trip.delete_expense t 1) in
  let t = ok (Trip.remove_traveler t "Zoe") in
  check_people "Zoe removed" [ "Amy" ] t

let test_remove_traveler_in_payment _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  assert_error "payer in payment" (Trip.remove_traveler t "Amy");
  assert_error "payee in payment" (Trip.remove_traveler t "Sandy");
  check_people "unchanged after errors" [ "Amy"; "Sandy" ] t

let test_remove_traveler_after_deleting_payment _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  assert_error "still blocked" (Trip.remove_traveler t "Amy");
  let t = ok (Trip.delete_payment t 1) in
  let t = ok (Trip.remove_traveler t "Amy") in
  check_people "Amy removed" [ "Sandy" ] t

let test_remove_traveler_checks_expenses_before_payments _ =
  (* Whichever is found first should name the right kind of record; here only an
     expense exists, so the error must mention the expense, not invent a
     payment. *)
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_expense t
         (expense ~id:1 ~payer:"Amy" ~total:1000 [ ("Amy", 1000) ]))
  in
  match Trip.remove_traveler t "Amy" with
  | Error msg ->
      assert_bool "mentions expense"
        (let len = String.length "expense" in
         let rec search i =
           i + len <= String.length msg
           && (String.sub msg i len = "expense" || search (i + 1))
         in
         search 0)
  | Ok _ -> assert_failure "expected Error"

(* ---------- add_expense ---------- *)

let test_add_expense_scenario1 _ =
  let t = scenario1 () in
  check_ids "insertion order" [ 1; 2; 3 ] t;
  assert_equal ~printer:string_of_int 4 (Trip.next_id t)

let test_add_expense_payer_not_participant _ =
  (* Souvenirs: Jennifer pays; her name is not in the shares. *)
  let t = trip_with four in
  let t = ok (Trip.add_expense t (souvenirs ())) in
  check_ids "accepted" [ 3 ] t

let test_add_expense_unknown_payer _ =
  let t = trip_with [ "Amy" ] in
  let e = expense ~id:1 ~payer:"Zed" ~total:1000 [ ("Amy", 1000) ] in
  assert_error "unknown payer" (Trip.add_expense t e)

let test_add_expense_unknown_participant _ =
  let t = trip_with [ "Amy" ] in
  let e =
    expense ~id:1 ~payer:"Amy" ~total:1000 [ ("Amy", 500); ("Zed", 500) ]
  in
  assert_error "unknown participant" (Trip.add_expense t e);
  check_ids "unchanged" [] t

let test_add_expense_duplicate_id _ =
  let t = trip_with four in
  let t = ok (Trip.add_expense t (gas ())) in
  let again = expense ~id:1 ~payer:"Amy" ~total:1000 [ ("Amy", 1000) ] in
  assert_error "duplicate id" (Trip.add_expense t again);
  check_ids "unchanged" [ 1 ] t

let test_find_expense _ =
  let t = scenario1 () in
  (match Trip.find_expense t 2 with
  | Some e -> assert_equal ~printer:Fun.id "Amy" (Expense.payer e)
  | None -> assert_failure "expense 2 should exist");
  assert_bool "id 99 missing" (Trip.find_expense t 99 = None)

(* ---------- next_expense_id ---------- *)

let test_next_id_not_reused_after_delete _ =
  let t = scenario1 () in
  (* Delete the newest expense: its id (3) must not be handed out again. *)
  let t = ok (Trip.delete_expense t 3) in
  assert_equal ~printer:string_of_int 4 (Trip.next_id t);
  (* Deleting a middle expense does not lower it either. *)
  let t = ok (Trip.delete_expense t 2) in
  assert_equal ~printer:string_of_int 4 (Trip.next_id t)

let test_next_id_after_hand_picked_id _ =
  let t = trip_with [ "Amy" ] in
  let big = expense ~id:10 ~payer:"Amy" ~total:100 [ ("Amy", 100) ] in
  let t = ok (Trip.add_expense t big) in
  assert_equal ~printer:string_of_int 11 (Trip.next_id t);
  (* Adding a smaller id later must not lower the counter. *)
  let small = expense ~id:5 ~payer:"Amy" ~total:100 [ ("Amy", 100) ] in
  let t = ok (Trip.add_expense t small) in
  assert_equal ~printer:string_of_int 11 (Trip.next_id t)

(* ---------- edit_expense ---------- *)

let test_edit_expense_in_place _ =
  let t = scenario1 () in
  (* New dinner: Sandy now paid; three-way even split of $60.00. *)
  let edited =
    expense ~id:2 ~payer:"Sandy" ~total:6000
      [ ("Amy", 2000); ("Sandy", 2000); ("Jennifer", 2000) ]
  in
  let t = ok (Trip.edit_expense t edited) in
  check_ids "same position and count" [ 1; 2; 3 ] t;
  (match Trip.find_expense t 2 with
  | Some e ->
      assert_equal ~printer:Fun.id "Sandy" (Expense.payer e);
      assert_equal ~printer:string_of_int 2000
        (Money.to_cents (Expense.share_of e "Jennifer"))
  | None -> assert_failure "expense 2 should still exist");
  (* Neighbours are untouched. *)
  match Trip.find_expense t 1 with
  | Some e -> assert_equal ~printer:Fun.id "Sandy" (Expense.payer e)
  | None -> assert_failure "expense 1 should still exist"

let test_edit_expense_missing _ =
  let t = trip_with four in
  assert_error "no such id" (Trip.edit_expense t (gas ()))

let test_edit_expense_unknown_person _ =
  let t = scenario1 () in
  let bad = expense ~id:2 ~payer:"Zed" ~total:6000 [ ("Amy", 6000) ] in
  assert_error "unknown payer" (Trip.edit_expense t bad);
  match Trip.find_expense t 2 with
  | Some e -> assert_equal ~printer:Fun.id "Amy" (Expense.payer e)
  | None -> assert_failure "expense 2 should be unchanged"

(* ---------- delete_expense ---------- *)

let test_delete_expense _ =
  let t = scenario1 () in
  let t = ok (Trip.delete_expense t 2) in
  check_ids "others keep their order" [ 1; 3 ] t

let test_delete_expense_missing _ =
  let t = scenario1 () in
  assert_error "no such id" (Trip.delete_expense t 99);
  check_ids "unchanged" [ 1; 2; 3 ] t

let test_old_value_unchanged _ =
  (* Immutability: a successful change must not affect the old trip. *)
  let t = scenario1 () in
  let _ = ok (Trip.delete_expense t 1) in
  check_ids "old trip still has all three" [ 1; 2; 3 ] t

(* ---------- add_payment ---------- *)

let test_add_payment _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  check_ids "payment list unaffected" [] t;
  assert_equal ~printer:string_of_ints [ 1 ] (payment_ids t);
  assert_equal ~printer:string_of_int 2 (Trip.next_payment_id t)

let test_add_payment_order _ =
  let t = trip_with [ "Amy"; "Sandy"; "Jennifer" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:2 ~payer:"Sandy" ~payee:"Jennifer" ~amount:500))
  in
  assert_equal ~printer:string_of_ints [ 1; 2 ] (payment_ids t)

let test_add_payment_unknown_payer _ =
  let t = trip_with [ "Amy" ] in
  let p = payment ~id:1 ~payer:"Zed" ~payee:"Amy" ~amount:1000 in
  assert_error "unknown payer" (Trip.add_payment t p);
  assert_equal ~printer:string_of_ints [] (payment_ids t)

let test_add_payment_unknown_payee _ =
  let t = trip_with [ "Amy" ] in
  let p = payment ~id:1 ~payer:"Amy" ~payee:"Zed" ~amount:1000 in
  assert_error "unknown payee" (Trip.add_payment t p);
  assert_equal ~printer:string_of_ints [] (payment_ids t)

let test_add_payment_duplicate_id _ =
  let t = trip_with [ "Amy"; "Sandy"; "Jennifer" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  let again = payment ~id:1 ~payer:"Sandy" ~payee:"Jennifer" ~amount:500 in
  assert_error "duplicate id" (Trip.add_payment t again);
  assert_equal ~printer:string_of_ints [ 1 ] (payment_ids t)

(* ---------- next_payment_id ---------- *)

let test_next_payment_id_not_reused_after_delete _ =
  let t = trip_with [ "Amy"; "Sandy"; "Jennifer" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:2 ~payer:"Sandy" ~payee:"Jennifer" ~amount:500))
  in
  let t = ok (Trip.delete_payment t 2) in
  assert_equal ~printer:string_of_int 3 (Trip.next_payment_id t)

let test_next_payment_id_after_hand_picked_id _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let big = payment ~id:10 ~payer:"Amy" ~payee:"Sandy" ~amount:100 in
  let t = ok (Trip.add_payment t big) in
  assert_equal ~printer:string_of_int 11 (Trip.next_payment_id t)

let test_next_payment_id_independent_of_next_id _ =
  (* Payment ids and expense ids are separate counters, so adding expenses must
     not move next_payment_id and vice versa. *)
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_expense t
         (expense ~id:1 ~payer:"Amy" ~total:1000 [ ("Amy", 1000) ]))
  in
  assert_equal ~printer:string_of_int 1 (Trip.next_payment_id t);
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:500))
  in
  assert_equal ~printer:string_of_int 2 (Trip.next_id t);
  assert_equal ~printer:string_of_int 2 (Trip.next_payment_id t)

(* ---------- find_payment ---------- *)

let test_find_payment _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  (match Trip.find_payment t 1 with
  | Some p -> assert_equal ~printer:Fun.id "Amy" (Payment.payer p)
  | None -> assert_failure "payment 1 should exist");
  assert_bool "id 99 missing" (Trip.find_payment t 99 = None)

(* ---------- edit_payment ---------- *)

let test_edit_payment_in_place _ =
  let t = trip_with [ "Amy"; "Sandy"; "Jennifer" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:2 ~payer:"Sandy" ~payee:"Jennifer" ~amount:500))
  in
  let edited = payment ~id:1 ~payer:"Amy" ~payee:"Jennifer" ~amount:2000 in
  let t = ok (Trip.edit_payment t edited) in
  assert_equal ~printer:string_of_ints [ 1; 2 ] (payment_ids t);
  match Trip.find_payment t 1 with
  | Some p ->
      assert_equal ~printer:Fun.id "Jennifer" (Payment.payee p);
      assert_equal ~printer:string_of_int 2000
        (Money.to_cents (Payment.amount p))
  | None -> assert_failure "payment 1 should still exist"

let test_edit_payment_missing _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let p = payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000 in
  assert_error "no such id" (Trip.edit_payment t p)

let test_edit_payment_unknown_person _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  let bad = payment ~id:1 ~payer:"Zed" ~payee:"Sandy" ~amount:1000 in
  assert_error "unknown payer" (Trip.edit_payment t bad);
  match Trip.find_payment t 1 with
  | Some p -> assert_equal ~printer:Fun.id "Amy" (Payment.payer p)
  | None -> assert_failure "payment 1 should be unchanged"

(* ---------- delete_payment ---------- *)

let test_delete_payment _ =
  let t = trip_with [ "Amy"; "Sandy"; "Jennifer" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:2 ~payer:"Sandy" ~payee:"Jennifer" ~amount:500))
  in
  let t = ok (Trip.delete_payment t 1) in
  assert_equal ~printer:string_of_ints [ 2 ] (payment_ids t)

let test_delete_payment_missing _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  assert_error "no such id" (Trip.delete_payment t 99);
  assert_equal ~printer:string_of_ints [ 1 ] (payment_ids t)

(* ---------- budgets ---------- *)

let test_budgets_optional _ =
  (* A trip with no budgets set is perfectly valid and reports none. *)
  let t = scenario1 () in
  assert_equal ~printer:string_of_strings [] (budgets_str t)

let test_set_category_budget _ =
  let t = trip_with [ "Amy" ] in
  let t =
    ok (Trip.set_category_budget t Types.Dining (cents 7000) Budget.Soft)
  in
  assert_equal ~printer:string_of_strings [ "dining=70.00" ] (budgets_str t)

let test_set_category_budget_replaces _ =
  let t = trip_with [ "Amy" ] in
  let t =
    ok (Trip.set_category_budget t Types.Dining (cents 7000) Budget.Soft)
  in
  let t =
    ok (Trip.set_category_budget t Types.Dining (cents 5000) Budget.Hard)
  in
  assert_equal ~printer:string_of_strings [ "dining=50.00" ] (budgets_str t)

let test_set_category_budget_order _ =
  (* Set Shopping before Travel; output follows Types.all_categories. *)
  let t = trip_with [ "Amy" ] in
  let t =
    ok (Trip.set_category_budget t Types.Shopping (cents 3000) Budget.Soft)
  in
  let t =
    ok (Trip.set_category_budget t Types.Travel (cents 10000) Budget.Hard)
  in
  assert_equal ~printer:string_of_strings
    [ "travel=100.00"; "shopping=30.00" ]
    (budgets_str t)

let test_set_category_budget_zero_and_negative _ =
  let t = trip_with [ "Amy" ] in
  let t = ok (Trip.set_category_budget t Types.Other Money.zero Budget.Soft) in
  assert_equal ~printer:string_of_strings [ "other=0.00" ] (budgets_str t);
  assert_error "negative"
    (Trip.set_category_budget t Types.Other (cents (-1)) Budget.Hard);
  assert_equal ~printer:string_of_strings [ "other=0.00" ] (budgets_str t)

let test_person_budget_requires_traveler_and_trims _ =
  let t = trip_with [ "Amy" ] in
  assert_error "unknown traveler"
    (Trip.set_person_budget t "Sandy" (cents 1000) Budget.Soft);
  assert_error "empty name"
    (Trip.set_person_budget t "  " (cents 1000) Budget.Soft);
  let updated =
    ok (Trip.set_person_budget t " Amy " (cents 1000) Budget.Hard)
  in
  let limit =
    Option.get (Budget.get_person_limit (Trip.budget_state updated) "Amy")
  in
  assert_equal ~printer:string_of_int 1000 (Money.to_cents limit.amount);
  assert_equal Budget.Hard limit.mode;
  assert_equal None (Budget.get_person_limit (Trip.budget_state t) "Amy");
  assert_error "negative amount"
    (Trip.set_person_budget updated "Amy" (cents (-1)) Budget.Soft)

let test_budget_modes_can_change _ =
  let t = trip_with [ "Amy" ] in
  let t =
    ok (Trip.set_category_budget t Types.Dining (cents 1000) Budget.Hard)
  in
  let t =
    ok (Trip.set_category_budget t Types.Dining (cents 2000) Budget.Soft)
  in
  let category =
    Option.get (Budget.get_category_limit (Trip.budget_state t) Types.Dining)
  in
  assert_equal Budget.Soft category.mode;
  assert_equal ~printer:string_of_int 2000 (Money.to_cents category.amount);
  let t = ok (Trip.set_person_budget t "Amy" (cents 1000) Budget.Soft) in
  let t = ok (Trip.set_person_budget t "Amy" (cents 2000) Budget.Hard) in
  let person =
    Option.get (Budget.get_person_limit (Trip.budget_state t) "Amy")
  in
  assert_equal Budget.Hard person.mode;
  assert_equal ~printer:string_of_int 2000 (Money.to_cents person.amount)

let test_hard_category_rejects_addition _ =
  let t = trip_with [ "Amy" ] in
  let t =
    ok (Trip.set_category_budget t Types.Dining (cents 1000) Budget.Hard)
  in
  let first = expense ~id:1 ~payer:"Amy" ~total:600 [ ("Amy", 600) ] in
  let second = expense ~id:2 ~payer:"Amy" ~total:500 [ ("Amy", 500) ] in
  let t = ok (Trip.add_expense t first) in
  assert_error "combined dining spending exceeds hard limit"
    (Trip.add_expense t second);
  check_ids "rejected expense not added" [ 1 ] t;
  assert_equal ~printer:string_of_int 2 (Trip.next_id t);
  let soft =
    ok (Trip.set_category_budget t Types.Dining (cents 1000) Budget.Soft)
  in
  let soft = ok (Trip.add_expense soft second) in
  check_ids "soft limit permits overage" [ 1; 2 ] soft

let test_hard_person_uses_assigned_shares _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t = ok (Trip.set_person_budget t "Amy" (cents 500) Budget.Hard) in
  let first =
    expense ~id:1 ~payer:"Amy" ~total:1200 [ ("Amy", 400); ("Sandy", 800) ]
  in
  let second = expense ~id:2 ~payer:"Sandy" ~total:200 [ ("Amy", 200) ] in
  let t = ok (Trip.add_expense t first) in
  assert_error "Amy's assigned shares exceed hard limit"
    (Trip.add_expense t second);
  check_ids "rejected expense not added" [ 1 ] t

let test_hard_edit_checks_complete_replacement_list _ =
  let t = trip_with [ "Amy" ] in
  let first = expense ~id:1 ~payer:"Amy" ~total:600 [ ("Amy", 600) ] in
  let second = expense ~id:2 ~payer:"Amy" ~total:400 [ ("Amy", 400) ] in
  let t = ok (Trip.add_expense t first) in
  let t = ok (Trip.add_expense t second) in
  let t =
    ok (Trip.set_category_budget t Types.Dining (cents 1000) Budget.Hard)
  in
  let too_large = expense ~id:1 ~payer:"Amy" ~total:700 [ ("Amy", 700) ] in
  assert_error "replacement would exceed hard limit"
    (Trip.edit_expense t too_large);
  assert_equal ~printer:string_of_int 600
    (Money.to_cents (Expense.total (Option.get (Trip.find_expense t 1))));
  let smaller = expense ~id:1 ~payer:"Amy" ~total:500 [ ("Amy", 500) ] in
  let updated = ok (Trip.edit_expense t smaller) in
  check_ids "edited expense stays in place" [ 1; 2 ] updated;
  assert_equal ~printer:string_of_int 500
    (Money.to_cents (Expense.total (Option.get (Trip.find_expense updated 1))))

let test_hard_person_limit_checks_edited_shares _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let original =
    expense ~id:1 ~payer:"Amy" ~total:1000 [ ("Amy", 700); ("Sandy", 300) ]
  in
  let t = ok (Trip.add_expense t original) in
  let t = ok (Trip.set_person_budget t "Sandy" (cents 500) Budget.Hard) in
  let too_much_for_sandy =
    expense ~id:1 ~payer:"Amy" ~total:1000 [ ("Amy", 400); ("Sandy", 600) ]
  in
  assert_error "edited share exceeds Sandy's hard limit"
    (Trip.edit_expense t too_much_for_sandy);
  assert_equal
    [ ("Amy", cents 700); ("Sandy", cents 300) ]
    (Expense.shares (Option.get (Trip.find_expense t 1)));
  let at_limit =
    expense ~id:1 ~payer:"Amy" ~total:1000 [ ("Amy", 500); ("Sandy", 500) ]
  in
  let updated = ok (Trip.edit_expense t at_limit) in
  assert_equal
    [ ("Amy", cents 500); ("Sandy", cents 500) ]
    (Expense.shares (Option.get (Trip.find_expense updated 1)))

let test_hard_limit_cannot_start_below_existing_spending _ =
  let t = trip_with [ "Amy" ] in
  let purchase = expense ~id:1 ~payer:"Amy" ~total:1200 [ ("Amy", 1200) ] in
  let t = ok (Trip.add_expense t purchase) in
  assert_error "category hard limit below existing spending"
    (Trip.set_category_budget t Types.Dining (cents 1000) Budget.Hard);
  assert_error "person hard limit below existing shares"
    (Trip.set_person_budget t "Amy" (cents 1000) Budget.Hard);
  assert_equal ~printer:string_of_strings [] (budgets_str t);
  let soft =
    ok (Trip.set_category_budget t Types.Dining (cents 1000) Budget.Soft)
  in
  assert_error "switching over-budget category from Soft to Hard"
    (Trip.set_category_budget soft Types.Dining (cents 1000) Budget.Hard);
  let hard =
    ok (Trip.set_category_budget soft Types.Dining (cents 1200) Budget.Hard)
  in
  let limit =
    Option.get (Budget.get_category_limit (Trip.budget_state hard) Types.Dining)
  in
  assert_equal Budget.Hard limit.mode

let test_remove_traveler_removes_person_budget _ =
  let original = trip_with [ "Amy"; "Sandy" ] in
  let original =
    ok (Trip.set_person_budget original "Amy" (cents 1000) Budget.Hard)
  in
  let removed = ok (Trip.remove_traveler original "Amy") in
  check_people "Amy removed" [ "Sandy" ] removed;
  assert_equal None (Budget.get_person_limit (Trip.budget_state removed) "Amy");
  assert_bool "old trip retains Amy's budget"
    (Budget.get_person_limit (Trip.budget_state original) "Amy" <> None);
  let readded = ok (Trip.add_traveler removed "Amy") in
  assert_equal None (Budget.get_person_limit (Trip.budget_state readded) "Amy")

let test_failed_removal_keeps_person_budget _ =
  let t = trip_with [ "Amy" ] in
  let t = ok (Trip.set_person_budget t "Amy" (cents 1000) Budget.Hard) in
  let e = expense ~id:1 ~payer:"Amy" ~total:100 [ ("Amy", 100) ] in
  let t = ok (Trip.add_expense t e) in
  assert_error "traveler appears in an expense" (Trip.remove_traveler t "Amy");
  assert_bool "Amy remains a traveler" (Trip.is_traveler t "Amy");
  assert_bool "Amy's budget remains"
    (Budget.get_person_limit (Trip.budget_state t) "Amy" <> None)
(* ---------- balances (expenses + payments combined) ---------- *)

let test_balances_no_payments_matches_balance_compute _ =
  let t = scenario1 () in
  let via_trip = Trip.balances t in
  let via_balance = Balance.compute (Trip.travelers t) (Trip.expenses t) in
  assert_equal (Balance.to_list via_balance) (Balance.to_list via_trip)

let test_balances_payment_settles_expense _ =
  (* Amy pays $40, split equally with Sandy: Sandy owes Amy $20. Sandy then pays
     Amy $20; everyone should be at zero. *)
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_expense t
         (expense ~id:1 ~payer:"Amy" ~total:4000
            [ ("Amy", 2000); ("Sandy", 2000) ]))
  in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Sandy" ~payee:"Amy" ~amount:2000))
  in
  let b = Trip.balances t in
  assert_equal ~printer:string_of_int 0 (cents_of b "Amy");
  assert_equal ~printer:string_of_int 0 (cents_of b "Sandy")

let test_balances_partial_payment _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_expense t
         (expense ~id:1 ~payer:"Amy" ~total:4000
            [ ("Amy", 2000); ("Sandy", 2000) ]))
  in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Sandy" ~payee:"Amy" ~amount:500))
  in
  let b = Trip.balances t in
  assert_equal ~printer:string_of_int 1500 (cents_of b "Amy");
  assert_equal ~printer:string_of_int (-1500) (cents_of b "Sandy")

let test_balances_payment_with_no_prior_expense _ =
  (* A payment can exist between two people with no shared expense at all. *)
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  let b = Trip.balances t in
  assert_equal ~printer:string_of_int 1000 (cents_of b "Amy");
  assert_equal ~printer:string_of_int (-1000) (cents_of b "Sandy")

let test_balances_overpayment_flips_balance _ =
  (* Sandy owes Amy $20 but pays $30; Sandy should now be owed $10. *)
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_expense t
         (expense ~id:1 ~payer:"Amy" ~total:4000
            [ ("Amy", 2000); ("Sandy", 2000) ]))
  in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Sandy" ~payee:"Amy" ~amount:3000))
  in
  let b = Trip.balances t in
  assert_equal ~printer:string_of_int (-1000) (cents_of b "Amy");
  assert_equal ~printer:string_of_int 1000 (cents_of b "Sandy")

let test_balances_multiple_payments_accumulate _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:2 ~payer:"Amy" ~payee:"Sandy" ~amount:500))
  in
  let b = Trip.balances t in
  assert_equal ~printer:string_of_int 1500 (cents_of b "Amy");
  assert_equal ~printer:string_of_int (-1500) (cents_of b "Sandy")

let test_balances_deleted_payment_excluded _ =
  let t = trip_with [ "Amy"; "Sandy" ] in
  let t =
    ok
      (Trip.add_payment t
         (payment ~id:1 ~payer:"Amy" ~payee:"Sandy" ~amount:1000))
  in
  let t = ok (Trip.delete_payment t 1) in
  let b = Trip.balances t in
  assert_equal ~printer:string_of_int 0 (cents_of b "Amy");
  assert_equal ~printer:string_of_int 0 (cents_of b "Sandy")

(* ---------- suite ---------- *)

let tests =
  "trip tests"
  >::: [
         "create" >:: test_create;
         "add_traveler keeps order" >:: test_add_traveler_order;
         "add_traveler rejects empty" >:: test_add_traveler_empty;
         "add_traveler rejects duplicate" >:: test_add_traveler_duplicate;
         "add_traveler is case-sensitive" >:: test_add_traveler_case_sensitive;
         "add_traveler trims whitespace" >:: test_add_traveler_trims;
         "is_traveler" >:: test_is_traveler;
         "remove_traveler unknown" >:: test_remove_traveler_unknown;
         "remove_traveler with no expenses" >:: test_remove_traveler_free;
         "remove_traveler in an expense" >:: test_remove_traveler_in_expense;
         "remove_traveler payer only" >:: test_remove_traveler_payer_only;
         "add_expense scenario 1" >:: test_add_expense_scenario1;
         "add_expense payer not a participant"
         >:: test_add_expense_payer_not_participant;
         "add_expense unknown payer" >:: test_add_expense_unknown_payer;
         "add_expense unknown participant"
         >:: test_add_expense_unknown_participant;
         "add_expense duplicate id" >:: test_add_expense_duplicate_id;
         "find_expense" >:: test_find_expense;
         "next_id not reused after delete"
         >:: test_next_id_not_reused_after_delete;
         "next_id after hand-picked id" >:: test_next_id_after_hand_picked_id;
         "edit_expense in place" >:: test_edit_expense_in_place;
         "edit_expense missing id" >:: test_edit_expense_missing;
         "edit_expense unknown person" >:: test_edit_expense_unknown_person;
         "delete_expense" >:: test_delete_expense;
         "delete_expense missing id" >:: test_delete_expense_missing;
         "old trip unchanged" >:: test_old_value_unchanged;
         "budgets are optional" >:: test_budgets_optional;
         "set category budget" >:: test_set_category_budget;
         "set category budget replaces" >:: test_set_category_budget_replaces;
         "set category budget order" >:: test_set_category_budget_order;
         "set category budget zero and negative"
         >:: test_set_category_budget_zero_and_negative;
         "person budget requires traveler and trims"
         >:: test_person_budget_requires_traveler_and_trims;
         "budget modes can change" >:: test_budget_modes_can_change;
         "hard category rejects addition"
         >:: test_hard_category_rejects_addition;
         "hard person uses assigned shares"
         >:: test_hard_person_uses_assigned_shares;
         "hard edit checks complete replacement list"
         >:: test_hard_edit_checks_complete_replacement_list;
         "hard person limit checks edited shares"
         >:: test_hard_person_limit_checks_edited_shares;
         "hard limit cannot start below existing spending"
         >:: test_hard_limit_cannot_start_below_existing_spending;
         "remove_traveler removes person budget"
         >:: test_remove_traveler_removes_person_budget;
         "failed removal keeps person budget"
         >:: test_failed_removal_keeps_person_budget;
         "add_payment" >:: test_add_payment;
         "add_payment order" >:: test_add_payment_order;
         "add_payment unknown payer" >:: test_add_payment_unknown_payer;
         "add_payment unknown payee" >:: test_add_payment_unknown_payee;
         "add_payment duplicate id" >:: test_add_payment_duplicate_id;
         "next_payment_id not reused after delete"
         >:: test_next_payment_id_not_reused_after_delete;
         "next_payment_id after hand-picked id"
         >:: test_next_payment_id_after_hand_picked_id;
         "next_payment_id independent of next_id"
         >:: test_next_payment_id_independent_of_next_id;
         "find_payment" >:: test_find_payment;
         "edit_payment in place" >:: test_edit_payment_in_place;
         "edit_payment missing id" >:: test_edit_payment_missing;
         "edit_payment unknown person" >:: test_edit_payment_unknown_person;
         "delete_payment" >:: test_delete_payment;
         "delete_payment missing id" >:: test_delete_payment_missing;
         "remove_traveler in a payment" >:: test_remove_traveler_in_payment;
         "remove_traveler after deleting payment"
         >:: test_remove_traveler_after_deleting_payment;
         "remove_traveler checks expenses before payments"
         >:: test_remove_traveler_checks_expenses_before_payments;
         "balances with no payments matches Balance.compute"
         >:: test_balances_no_payments_matches_balance_compute;
         "balances: payment settles an expense"
         >:: test_balances_payment_settles_expense;
         "balances: partial payment" >:: test_balances_partial_payment;
         "balances: payment with no prior expense"
         >:: test_balances_payment_with_no_prior_expense;
         "balances: overpayment flips balance"
         >:: test_balances_overpayment_flips_balance;
         "balances: multiple payments accumulate"
         >:: test_balances_multiple_payments_accumulate;
         "balances: deleted payment excluded"
         >:: test_balances_deleted_payment_excluded;
       ]

let () = run_test_tt_main tests
