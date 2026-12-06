open OUnit2
open Trip_tab

let abc = [ "Amy"; "Sandy"; "Kaylee" ]

(** [expense ~payer ~total shares] is an expense in which [payer] paid [total]
    cents and each [(person, cents)] in [shares] owes that much. Fails the test
    if the expense is invalid. *)
let expense ?(id = 1) ~payer ~total shares =
  match
    Expense.make ~id ~description:"test" ~payer ~category:Types.Other
      ~total:(Money.of_cents total)
      ~shares:(List.map (fun (p, c) -> (p, Money.of_cents c)) shares)
  with
  | Ok e -> e
  | Error msg -> failwith ("bad test expense: " ^ msg)

(** [cents b] is [b] as (person, cents) pairs, easy to compare and print. *)
let cents b = List.map (fun (p, m) -> (p, Money.to_cents m)) (Balance.to_list b)

let print_cents entries =
  entries
  |> List.map (fun (p, c) -> Printf.sprintf "%s: %d" p c)
  |> String.concat "; " |> Printf.sprintf "[%s]"

let sum_cents b = List.fold_left (fun acc (_, c) -> acc + c) 0 (cents b)

(** [compute_test name travelers expenses expected] checks that
    [Balance.compute travelers expenses] is [expected] (in cents) and that the
    balances sum to zero. *)
let compute_test name travelers expenses expected =
  name >:: fun _ ->
  let b = Balance.compute travelers expenses in
  assert_equal expected (cents b) ~printer:print_cents;
  assert_equal 0 (sum_cents b) ~printer:string_of_int

(** [assert_invalid f] checks that [f ()] raises [Invalid_argument]. *)
let assert_invalid f =
  match f () with
  | _ -> assert_failure "expected Invalid_argument"
  | exception Invalid_argument _ -> ()

let compute_tests =
  [
    compute_test "no travelers, no expenses" [] [] [];
    compute_test "no expenses: everyone is even" abc []
      [ ("Amy", 0); ("Sandy", 0); ("Kaylee", 0) ];
    compute_test "Amy pays $30 split three ways" abc
      [
        expense ~payer:"Amy" ~total:3000
          [ ("Amy", 1000); ("Sandy", 1000); ("Kaylee", 1000) ];
      ]
      [ ("Amy", 2000); ("Sandy", -1000); ("Kaylee", -1000) ];
    compute_test "payer not sharing; Kaylee in no expense" abc
      [ expense ~payer:"Amy" ~total:1500 [ ("Sandy", 1500) ] ]
      [ ("Amy", 1500); ("Sandy", -1500); ("Kaylee", 0) ];
    compute_test "paying only for yourself changes nothing" abc
      [ expense ~payer:"Sandy" ~total:999 [ ("Sandy", 999) ] ]
      [ ("Amy", 0); ("Sandy", 0); ("Kaylee", 0) ];
    compute_test "$10.00 three ways, leftover cent to Amy" abc
      [
        expense ~payer:"Sandy" ~total:1000
          [ ("Amy", 334); ("Sandy", 333); ("Kaylee", 333) ];
      ]
      [ ("Amy", -334); ("Sandy", 667); ("Kaylee", -333) ];
    compute_test "two expenses that cancel out" abc
      [
        expense ~id:1 ~payer:"Amy" ~total:2000
          [ ("Amy", 1000); ("Sandy", 1000) ];
        expense ~id:2 ~payer:"Sandy" ~total:2000
          [ ("Amy", 1000); ("Sandy", 1000) ];
      ]
      [ ("Amy", 0); ("Sandy", 0); ("Kaylee", 0) ];
    compute_test "several expenses accumulate" abc
      [
        expense ~id:1 ~payer:"Amy" ~total:3000
          [ ("Amy", 1000); ("Sandy", 1000); ("Kaylee", 1000) ];
        expense ~id:2 ~payer:"Sandy" ~total:1200 [ ("Kaylee", 1200) ];
      ]
      [ ("Amy", 2000); ("Sandy", 200); ("Kaylee", -2200) ];
    compute_test "order follows travelers, not expenses"
      [ "Kaylee"; "Amy"; "Sandy" ]
      [ expense ~payer:"Amy" ~total:1500 [ ("Sandy", 1500) ] ]
      [ ("Kaylee", 0); ("Amy", 1500); ("Sandy", -1500) ];
    ( "unknown payer raises" >:: fun _ ->
      assert_invalid (fun () ->
          Balance.compute abc
            [ expense ~payer:"Zed" ~total:100 [ ("Amy", 100) ] ]) );
    ( "unknown sharer raises" >:: fun _ ->
      assert_invalid (fun () ->
          Balance.compute abc
            [ expense ~payer:"Amy" ~total:100 [ ("Zed", 100) ] ]) );
    ( "duplicate traveler raises" >:: fun _ ->
      assert_invalid (fun () -> Balance.compute [ "Amy"; "Amy" ] []) );
  ]

let m = Money.of_cents

let misc_tests =
  [
    ( "of_list accepts balances summing to zero" >:: fun _ ->
      match Balance.of_list [ ("Amy", m 500); ("Sandy", m (-500)) ] with
      | Ok b -> assert_equal [ ("Amy", 500); ("Sandy", -500) ] (cents b)
      | Error msg -> assert_failure msg );
    ( "of_list rejects a nonzero sum" >:: fun _ ->
      assert_bool "should be Error"
        (Result.is_error (Balance.of_list [ ("Amy", m 1) ])) );
    ( "of_list rejects a duplicate person" >:: fun _ ->
      assert_bool "should be Error"
        (Result.is_error (Balance.of_list [ ("Amy", m 5); ("Amy", m (-5)) ])) );
    ( "net of a present and an absent person" >:: fun _ ->
      let b =
        Balance.compute abc
          [ expense ~payer:"Amy" ~total:1500 [ ("Sandy", 1500) ] ]
      in
      assert_equal (-1500) (Money.to_cents (Balance.net b "Sandy"));
      assert_equal 0 (Money.to_cents (Balance.net b "Zed")) );
    ( "to_string with owed, owing, and settled" >:: fun _ ->
      let b =
        Balance.compute abc
          [ expense ~payer:"Amy" ~total:1500 [ ("Sandy", 1500) ] ]
      in
      assert_equal ~printer:Fun.id
        "Amy is owed $15.00\nSandy owes $15.00\nKaylee is settled up"
        (Balance.to_string b) );
    ( "to_string with no travelers" >:: fun _ ->
      assert_equal ~printer:Fun.id "No travelers yet."
        (Balance.to_string (Balance.compute [] [])) );
    ( "person_to_string for owed, owing, and settled" >:: fun _ ->
      let b =
        Balance.compute abc
          [ expense ~payer:"Amy" ~total:1500 [ ("Sandy", 1500) ] ]
      in
      assert_equal (Ok "Amy is owed $15.00") (Balance.person_to_string b "Amy");
      assert_equal (Ok "Sandy owes $15.00") (Balance.person_to_string b "Sandy");
      assert_equal (Ok "Kaylee is settled up")
        (Balance.person_to_string b "Kaylee") );
    ( "person_to_string for a non-traveler" >:: fun _ ->
      let b = Balance.compute abc [] in
      assert_bool "expected Error"
        (Result.is_error (Balance.person_to_string b "Zed"));
      assert_bool "case-sensitive"
        (Result.is_error (Balance.person_to_string b "amy")) );
  ]

(* per-expense effects *)

let five = [ "Amy"; "Sandy"; "Kaylee"; "Jennifer"; "Elizabeth" ]

let effect_tests =
  [
    ( "of_expense: $60 five ways, payer shares" >:: fun _ ->
      let e =
        expense ~payer:"Amy" ~total:6000 (List.map (fun p -> (p, 1200)) five)
      in
      assert_equal ~printer:print_cents
        [
          ("Amy", 4800);
          ("Sandy", -1200);
          ("Kaylee", -1200);
          ("Jennifer", -1200);
          ("Elizabeth", -1200);
        ]
        (cents (Balance.of_expense e)) );
    ( "of_expense: payer not sharing" >:: fun _ ->
      let e = expense ~payer:"Amy" ~total:1500 [ ("Sandy", 1500) ] in
      assert_equal ~printer:print_cents
        [ ("Amy", 1500); ("Sandy", -1500) ]
        (cents (Balance.of_expense e)) );
    ( "of_expense: leftover cent, payer first, sums to zero" >:: fun _ ->
      let e =
        expense ~payer:"Sandy" ~total:1000
          [ ("Amy", 334); ("Sandy", 333); ("Kaylee", 333) ]
      in
      let b = Balance.of_expense e in
      assert_equal ~printer:print_cents
        [ ("Sandy", 667); ("Amy", -334); ("Kaylee", -333) ]
        (cents b);
      assert_equal 0 (sum_cents b) );
    ( "of_expense: paying only for yourself" >:: fun _ ->
      let e = expense ~payer:"Sandy" ~total:999 [ ("Sandy", 999) ] in
      assert_equal ~printer:print_cents
        [ ("Sandy", 0) ]
        (cents (Balance.of_expense e)) );
    ( "diff: identical balances is empty" >:: fun _ ->
      let b =
        Balance.compute abc
          [ expense ~payer:"Amy" ~total:1500 [ ("Sandy", 1500) ] ]
      in
      assert_equal ~printer:print_cents []
        (cents (Balance.diff ~before:b ~after:b)) );
    ( "diff: adding an expense, zero changes dropped" >:: fun _ ->
      let e = expense ~payer:"Amy" ~total:1500 [ ("Sandy", 1500) ] in
      let before = Balance.compute abc [] in
      let after = Balance.compute abc [ e ] in
      assert_equal ~printer:print_cents
        [ ("Amy", 1500); ("Sandy", -1500) ]
        (cents (Balance.diff ~before ~after)) );
    ( "diff: deleting an expense negates it" >:: fun _ ->
      let e = expense ~payer:"Amy" ~total:1500 [ ("Sandy", 1500) ] in
      let before = Balance.compute abc [ e ] in
      let after = Balance.compute abc [] in
      assert_equal ~printer:print_cents
        [ ("Amy", -1500); ("Sandy", 1500) ]
        (cents (Balance.diff ~before ~after)) );
    ( "diff: after's order, then people only in before" >:: fun _ ->
      let ok = function
        | Ok b -> b
        | Error msg -> failwith msg
      in
      let before = ok (Balance.of_list [ ("Zed", m 500); ("Amy", m (-500)) ]) in
      let after = ok (Balance.of_list [ ("Amy", m 0) ]) in
      assert_equal ~printer:print_cents
        [ ("Amy", 500); ("Zed", -500) ]
        (cents (Balance.diff ~before ~after)) );
    ( "change_to_string: owed and owes" >:: fun _ ->
      let e = expense ~payer:"Amy" ~total:1500 [ ("Sandy", 1500) ] in
      assert_equal ~printer:Fun.id
        "Effect: Amy is owed $15.00, Sandy owes $15.00"
        (Balance.change_to_string (Balance.of_expense e)) );
    ( "change_to_string: all zero" >:: fun _ ->
      let e = expense ~payer:"Sandy" ~total:999 [ ("Sandy", 999) ] in
      assert_equal ~printer:Fun.id "Effect: no change to balances."
        (Balance.change_to_string (Balance.of_expense e)) );
  ]

(* pairwise debts *)

(** [payment ?id payer payee c] is a payment of [c] cents from [payer] to
    [payee] described as ["pay"]. Fails the test if it is invalid. *)
let payment ?(id = 1) payer payee c =
  match
    Payment.make ~id ~payer ~payee ~amount:(Money.of_cents c) ~description:"pay"
  with
  | Ok p -> p
  | Error msg -> failwith ("bad test payment: " ^ msg)

(** [summary d] is [(debtor, creditor, amount, reason amounts)] in cents. *)
let summary (d : Balance.debt) =
  ( d.Balance.debtor,
    d.Balance.creditor,
    Money.to_cents d.Balance.amount,
    List.map (fun (_, c) -> Money.to_cents c) d.Balance.reasons )

let print_summaries ss =
  ss
  |> List.map (fun (a, b, c, rs) ->
      Printf.sprintf "%s->%s %d [%s]" a b c
        (String.concat "; " (List.map string_of_int rs)))
  |> String.concat " | "

(** [debts_test name expenses payments expected] checks
    [Balance.pairwise abc expenses payments] against [expected] summaries. *)
let debts_test name expenses payments expected =
  name >:: fun _ ->
  assert_equal ~printer:print_summaries expected
    (List.map summary (Balance.pairwise abc expenses payments))

let debt_tests =
  [
    debts_test "no expenses, no debts" [] [] [];
    debts_test "one expense: each sharer owes the payer"
      [
        expense ~payer:"Amy" ~total:3000
          [ ("Amy", 1000); ("Sandy", 1000); ("Kaylee", 1000) ];
      ]
      []
      [ ("Sandy", "Amy", 1000, [ 1000 ]); ("Kaylee", "Amy", 1000, [ 1000 ]) ];
    debts_test "opposite expenses net out, both kept as reasons"
      [
        expense ~id:1 ~payer:"Amy" ~total:1000 [ ("Sandy", 1000) ];
        expense ~id:2 ~payer:"Sandy" ~total:400 [ ("Amy", 400) ];
      ]
      []
      [ ("Sandy", "Amy", 600, [ 1000; -400 ]) ];
    debts_test "exactly cancelling pair is left out"
      [
        expense ~id:1 ~payer:"Amy" ~total:2000
          [ ("Amy", 1000); ("Sandy", 1000) ];
        expense ~id:2 ~payer:"Sandy" ~total:2000
          [ ("Amy", 1000); ("Sandy", 1000) ];
      ]
      [] [];
    debts_test "payment reduces a debt"
      [ expense ~payer:"Amy" ~total:1000 [ ("Sandy", 1000) ] ]
      [ payment "Sandy" "Amy" 400 ]
      [ ("Sandy", "Amy", 600, [ 1000; -400 ]) ];
    debts_test "overpayment flips the direction"
      [ expense ~payer:"Amy" ~total:1000 [ ("Sandy", 1000) ] ]
      [ payment "Sandy" "Amy" 1500 ]
      [ ("Amy", "Sandy", 500, [ -1000; 1500 ]) ];
    debts_test "chains stay direct (not routed like settle)"
      [
        expense ~id:1 ~payer:"Amy" ~total:1000 [ ("Sandy", 1000) ];
        expense ~id:2 ~payer:"Sandy" ~total:1000 [ ("Kaylee", 1000) ];
      ]
      []
      [ ("Sandy", "Amy", 1000, [ 1000 ]); ("Kaylee", "Sandy", 1000, [ 1000 ]) ];
    ( "debts_involving keeps only that person's debts" >:: fun _ ->
      let ds =
        Balance.pairwise abc
          [
            expense ~id:1 ~payer:"Amy" ~total:1000 [ ("Sandy", 1000) ];
            expense ~id:2 ~payer:"Sandy" ~total:1000 [ ("Kaylee", 1000) ];
          ]
          []
      in
      assert_equal ~printer:print_summaries
        [ ("Sandy", "Amy", 1000, [ 1000 ]) ]
        (List.map summary (Balance.debts_involving ds "Amy")) );
    ( "debt_to_string shows signed reasons" >:: fun _ ->
      let ds =
        Balance.pairwise abc
          [ expense ~payer:"Amy" ~total:1000 [ ("Sandy", 1000) ] ]
          [ payment "Sandy" "Amy" 400 ]
      in
      assert_equal ~printer:Fun.id
        "Sandy owes Amy $6.00\n\
        \  + $10.00  #1 test (Amy paid)\n\
        \  - $4.00  payment #1 pay (Sandy paid Amy)"
        (Balance.debts_to_string ds) );
    ( "debts_to_string with no debts" >:: fun _ ->
      assert_equal ~printer:Fun.id "No one owes anyone."
        (Balance.debts_to_string []) );
  ]

(* randomized properties *)

let name i = "P" ^ string_of_int i

(** [random_trip_gen] generates [(n, expenses, payments)] with 2 to 6 travelers
    numbered [0..n-1]. An expense is [(payer, shares)] and a payment is
    [(payer, payee, cents)]. Invalid ones are dropped by {!to_expenses} and
    {!to_payments}. *)
let random_trip_gen =
  let open QCheck.Gen in
  int_range 2 6 >>= fun n ->
  let person = int_bound (n - 1) in
  let share = pair person (int_range 0 5000) in
  let exp = pair person (list_size (int_range 1 n) share) in
  let pay = triple person person (int_range 1 5000) in
  triple (return n) (list_size (int_bound 10) exp) (list_size (int_bound 5) pay)

let random_trip =
  QCheck.make
    ~print:
      QCheck.Print.(
        triple int
          (list (pair int (list (pair int int))))
          (list (triple int int int)))
    random_trip_gen

(** [to_expenses es] turns random expenses into valid ones with ids [1, 2, ...],
    keeping one share per person and dropping any with a zero total. *)
let to_expenses es =
  es
  |> List.mapi (fun i (payer, shares) ->
      (i + 1, payer, List.sort_uniq (fun (a, _) (b, _) -> compare a b) shares))
  |> List.filter_map (fun (id, payer, shares) ->
      let total = List.fold_left (fun acc (_, c) -> acc + c) 0 shares in
      if total = 0 then None
      else
        Some
          (expense ~id ~payer:(name payer) ~total
             (List.map (fun (p, c) -> (name p, c)) shares)))

(** [to_payments ps] turns random payments into valid ones with ids [1, 2, ...],
    dropping any paid to oneself. *)
let to_payments ps =
  ps
  |> List.mapi (fun i (a, b, c) -> (i + 1, a, b, c))
  |> List.filter_map (fun (id, a, b, c) ->
      if a = b then None else Some (payment ~id (name a) (name b) c))

(** [build_trip n expenses payments] is a trip with travelers [P0..P(n-1)] and
    the given expenses and payments. *)
let build_trip n expenses payments =
  let ok = function
    | Ok t -> t
    | Error msg -> failwith msg
  in
  let t =
    List.fold_left
      (fun t i -> ok (Trip.add_traveler t (name i)))
      (Trip.create ~name:"random")
      (List.init n Fun.id)
  in
  let t = List.fold_left (fun t e -> ok (Trip.add_expense t e)) t expenses in
  List.fold_left (fun t p -> ok (Trip.add_payment t p)) t payments

(** [property name prop] checks [prop] on 500 random trips. *)
let property name prop =
  QCheck_ounit.to_ounit2_test
    (QCheck.Test.make ~count:500 ~name random_trip prop)

(** [nonzero_sorted b] is the nonzero entries of [b] in cents, sorted, so two
    balances can be compared regardless of order. *)
let nonzero_sorted b =
  cents b |> List.filter (fun (_, c) -> c <> 0) |> List.sort compare

let property_tests =
  [
    property "pairwise debts add up to each person's net balance"
      (fun (n, es, ps) ->
        let expenses = to_expenses es and payments = to_payments ps in
        let trip = build_trip n expenses payments in
        let debts = Balance.pairwise (Trip.travelers trip) expenses payments in
        let total_where f =
          Money.sum
            (List.filter_map
               (fun d -> if f d then Some d.Balance.amount else None)
               debts)
        in
        List.for_all
          (fun p ->
            Money.equal
              (Money.sub
                 (total_where (fun d -> d.Balance.creditor = p))
                 (total_where (fun d -> d.Balance.debtor = p)))
              (Balance.net (Trip.balances trip) p))
          (Trip.travelers trip));
    property "every debt is positive and its reasons sum to it"
      (fun (n, es, ps) ->
        Balance.pairwise (List.init n name) (to_expenses es) (to_payments ps)
        |> List.for_all (fun d ->
            Money.compare d.Balance.amount Money.zero > 0
            && Money.equal d.Balance.amount
                 (Money.sum (List.map snd d.Balance.reasons))));
    property "of_expense matches diff of adding that expense" (fun (n, es, _) ->
        match List.rev (to_expenses es) with
        | [] -> true
        | last :: earlier_rev ->
            let travelers = List.init n name in
            let before = Balance.compute travelers (List.rev earlier_rev) in
            let after =
              Balance.compute travelers (List.rev earlier_rev @ [ last ])
            in
            sum_cents (Balance.of_expense last) = 0
            && nonzero_sorted (Balance.of_expense last)
               = nonzero_sorted (Balance.diff ~before ~after));
  ]

let tests =
  "balance tests"
  >::: compute_tests @ misc_tests @ effect_tests @ debt_tests @ property_tests

let _ = run_test_tt_main tests
 