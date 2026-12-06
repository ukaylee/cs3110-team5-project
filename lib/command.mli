(** Commands entered by the user in the terminal. *)
type split_spec =
  | Equal_all
  | Equal of Types.person list
  | Exact of (Types.person * Money.t) list

type bill_item = {
  name : string;
  price : Money.t;
  participants : Types.person list;
}
(** Parsed item in an itemized bill. *)

type bill = {
  items : bill_item list;
  tax : Money.t;
  tip : Money.t;
}
(** Parsed itemized bill. *)

(** Commands entered by the user in the terminal.

    [Add_traveler person] adds a traveler. [Remove_traveler person] removes a
    traveler. [Add_expense (payer, category, amount, split, description)] adds
    an expense with the specified split.
    [AddBill { payer; category; bill; description }] adds an itemized bill with
    tax, tip, and item-level participants. [Edit_expense {...}] edits an
    existing expense. [Delete_expense id] deletes an expense by ID.
    [List_expenses] lists all expenses. [Balances] displays current balances.
    [Balance_of person] displays one [person]'s net balance. [Debts] lists every
    direct pairwise debt with its reasons. [Settle] calculates settlement
    transactions. [Set_category_budget (category, amount, mode)] and
    [Set_person_budget (person, amount, mode)] set category and person budgets
    with a specified mode. [Report] generates a report. [Save] saves the trip.
    [Help] displays command usage. [Quit] exits the program. *)
type t =
  | Add_traveler of Types.person
  | Remove_traveler of Types.person
  | Add_expense of Types.person * Types.category * Money.t * split_spec * string
  | AddBill of {
      payer : Types.person;
      category : Types.category;
      bill : bill;
      description : string;
    }
  | Add_payment of Types.person * Types.person * Money.t * string
  | Edit_expense of {
      id : int;
      payer : Types.person;
      category : Types.category;
      amount : Money.t;
      split : split_spec;
      description : string;
    }
  | Edit_payment of {
      id : int;
      payer : Types.person;
      payee : Types.person;
      amount : Money.t;
      description : string;
    }
  | Delete_expense of int
  | Delete_payment of int
  | List_expenses
  | List_payments
  | Balances
  | Balance_of of Types.person
  | Debts
  | Settle
  | Set_category_budget of Types.category * Money.t * Budget.mode
  | Set_person_budget of Types.person * Money.t * Budget.mode
  | Report
  | Expense_count
  | Total_spending
  | Average_expense
  | Largest_expense
  | Smallest_expense
  | Top_expenses of int
  | Largest_category
  | Save of string option
  | Help
  | Quit

val parse : string -> (t, string) result
(** Parse a terminal command.

    [save] and [save FILE] both parse as [Save None] sand [Save (Some FILE)]*)

val is_quit : t -> bool
(** [is_quit command] is [true] iff [command] is {!Quit}. *)
