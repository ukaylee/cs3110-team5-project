open Trip_tab

(** [status] is whether a traveler is owed money, owes money, or is even. *)
type status =
  | Owed  (** the traveler's net balance is positive *)
  | Owes  (** the traveler's net balance is negative *)
  | Settled  (** the traveler's net balance is zero *)

(** [status_of amount] is [Owed] if [amount] is positive, [Owes] if it is
    negative, and [Settled] if it is zero. *)
let status_of amount =
  let sign = Money.compare amount Money.zero in
  if sign > 0 then Owed else if sign < 0 then Owes else Settled

(** [status_class s] is the CSS class that colours a balance with status [s]. *)
let status_class = function
  | Owed -> "balance-owed"
  | Owes -> "balance-owes"
  | Settled -> "balance-settled"

(** [describe amount] is the text shown for a net balance of [amount], e.g.
    ["Is owed $40.00"], ["Owes $25.00"] or ["Settled up"]. Matches the wording
    of [Balance.to_string], showing the absolute value of negative amounts. *)
let describe amount =
  match status_of amount with
  | Owed -> "Is owed $" ^ Money.to_string amount
  | Owes -> "Owes $" ^ Money.to_string (Money.neg amount)
  | Settled -> "Settled up"

(** [balance_row (person, amount)] is a [list-row] with [person] on the left and
    [describe amount] on the right, styled by [status_class]. *)
let balance_row (person, amount) =
  let row = Ui.container ~class_name:"list-row" () in
  let name = Ui.container () in
  let value =
    Ui.container
      ~class_name:("balance-amount " ^ status_class (status_of amount))
      ()
  in
  Dom_helpers.set_element_text name person;
  Dom_helpers.set_element_text value (describe amount);
  Dom_helpers.append row name;
  Dom_helpers.append row value;
  row

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let balances = Trip.balances (Web_session.trip ()) in
  match Balance.to_list balances with
  | [] ->
      Dom_helpers.append container
        (Ui.notice "No travelers have been added to this trip yet.")
  | entries ->
      if Settle.is_settled balances then
        Dom_helpers.append container (Ui.notice "Everyone is settled up.");
      Dom_helpers.append container
        (Ui.help_text
           "Positive balances are owed money; negative balances owe money. \
            Includes all expenses and recorded payments.");
      let heading = Ui.container ~class_name:"subsection-heading" () in
      Dom_helpers.set_element_text heading "Net Balances";
      Dom_helpers.append container heading;
      List.iter
        (fun entry -> Dom_helpers.append container (balance_row entry))
        entries
