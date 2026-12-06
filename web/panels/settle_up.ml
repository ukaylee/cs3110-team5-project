open Trip_tab

(** [greedy_limit] is the number of travelers with a nonzero balance above which
    [Settle.payments] falls back to [Settle.greedy]. Must match the limit
    documented in [settle.mli]. *)
let greedy_limit = 12

(** [summary n] is the sentence shown above a plan of [n] payments, e.g.
    ["1 payment clears everyone."] or ["4 payments clear everyone."]. Requires:
    [n > 0]. *)
let summary n =
  if n = 1 then "1 payment clears everyone."
  else Printf.sprintf "%d payments clear everyone." n

(** [may_not_be_minimal balances] is [true] iff more than [greedy_limit]
    travelers in [balances] have a nonzero balance, in which case
    [Settle.payments balances] is the greedy plan and may not use the fewest
    payments possible. *)
let may_not_be_minimal balances =
  let unsettled =
    List.filter
      (fun (_, amount) -> not (Money.equal amount Money.zero))
      (Balance.to_list balances)
  in
  List.length unsettled > greedy_limit

(** [payment_row p] is a [list-row] showing ["PAYER pays PAYEE"] on the left and
    ["$AMOUNT"] on the right in bold. Together they hold the same text as
    [Settle.payment_to_string p], split into two columns. *)
let payment_row (p : Settle.payment) =
  let row = Ui.container ~class_name:"list-row" () in
  let who = Ui.container () in
  let amount = Ui.container ~class_name:"balance-amount" () in
  Dom_helpers.set_element_text who (p.payer ^ " pays " ^ p.payee);
  Dom_helpers.set_element_text amount ("$" ^ Money.to_string p.amount);
  Dom_helpers.append row who;
  Dom_helpers.append row amount;
  row

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in
  let balances = Trip.balances trip in
  if Trip.travelers trip = [] then
    Dom_helpers.append container (Ui.notice "No travelers yet.")
  else if Settle.is_settled balances then
    Dom_helpers.append container (Ui.notice "Everyone is settled up.")
  else begin
    let payments = Settle.payments balances in
    Dom_helpers.append container (Ui.help_text (summary (List.length payments)));
    List.iter (fun p -> Dom_helpers.append container (payment_row p)) payments;
    if may_not_be_minimal balances then
      Dom_helpers.append container
        (Ui.help_text
           "With more than 12 travelers owing or owed money, this plan is \
            valid but may not use the fewest payments possible.")
  end
