(** Tests for {!Payment}. Expected results are the invariants stated in
    [payment.mli]: a positive amount, and a payer different from the payee.
    This module does not know about travelers or trips, so these tests build
    payments directly with arbitrary names. *)

open OUnit2
open Trip_tab

let cents = Money.of_cents

let ok = function
  | Ok x -> x
  | Error msg -> assert_failure ("expected Ok but got Error: " ^ msg)

let assert_error what = function
  | Ok _ -> assert_failure (what ^ ": expected Error but got Ok")
  | Error _ -> ()

let make ?(id = 1) ?(payer = "Amy") ?(payee = "Sandy") ?(amount = 1000)
    ?(description = "Venmo") () =
  Payment.make ~id ~payer ~payee ~amount:(cents amount) ~description

(* ---------- accessors ---------- *)

let test_accessors _ =
  let p =
    ok
      (Payment.make ~id:7 ~payer:"Amy" ~payee:"Sandy" ~amount:(cents 2500)
         ~description:"Gas station")
  in
  assert_equal ~printer:string_of_int 7 (Payment.id p);
  assert_equal ~printer:Fun.id "Amy" (Payment.payer p);
  assert_equal ~printer:Fun.id "Sandy" (Payment.payee p);
  assert_equal ~printer:string_of_int 2500 (Money.to_cents (Payment.amount p));
  assert_equal ~printer:Fun.id "Gas station" (Payment.description p)

let test_empty_description_allowed _ =
  (* Matches Expense.make: description emptiness is Command's job, not the
     data module's. *)
  let p = ok (make ~description:"" ()) in
  assert_equal ~printer:Fun.id "" (Payment.description p)

(* ---------- amount ---------- *)

let test_positive_amount_accepted _ =
  let p = ok (make ~amount:1 ()) in
  assert_equal ~printer:string_of_int 1 (Money.to_cents (Payment.amount p))

let test_zero_amount_rejected _ =
  assert_error "zero amount" (make ~amount:0 ())

let test_negative_amount_rejected _ =
  assert_error "negative amount" (make ~amount:(-500) ())

(* ---------- payer/payee ---------- *)

let test_same_payer_and_payee_rejected _ =
  assert_error "payer = payee" (make ~payer:"Amy" ~payee:"Amy" ())

let test_different_payer_and_payee_accepted _ =
  let p = ok (make ~payer:"Amy" ~payee:"Sandy" ()) in
  assert_equal ~printer:Fun.id "Amy" (Payment.payer p);
  assert_equal ~printer:Fun.id "Sandy" (Payment.payee p)

(* Payment does not check that payer/payee are travelers of any particular
   trip; that is Trip's job, exercised in test_trip.ml instead. Any two
   distinct strings are accepted here. *)
let test_no_traveler_check _ =
  let p = ok (make ~payer:"Zed" ~payee:"NotATraveler" ()) in
  assert_equal ~printer:Fun.id "Zed" (Payment.payer p)

(* ---------- suite ---------- *)

let tests =
  "payment tests"
  >::: [
         "accessors" >:: test_accessors;
         "empty description allowed" >:: test_empty_description_allowed;
         "positive amount accepted" >:: test_positive_amount_accepted;
         "zero amount rejected" >:: test_zero_amount_rejected;
         "negative amount rejected" >:: test_negative_amount_rejected;
         "same payer and payee rejected" >:: test_same_payer_and_payee_rejected;
         "different payer and payee accepted"
         >:: test_different_payer_and_payee_accepted;
         "no traveler check" >:: test_no_traveler_check;
       ]

let () = run_test_tt_main tests