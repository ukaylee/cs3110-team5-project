type panel =
  | AddTraveler
  | RemoveTraveler
  | AddExpense
  | AddBill
  | EditExpense
  | DeleteExpense
  | RecordPayment
  | SetBudget
  | Travelers
  | Expenses
  | Balances
  | SettleUp
  | Report

type screen =
  | Welcome
  | NewTrip
  | Dashboard of panel

let current = ref Welcome
let get () = !current
let set screen = current := screen

let button_id = function
  | AddTraveler -> "nav-add-traveler"
  | RemoveTraveler -> "nav-remove-traveler"
  | AddExpense -> "nav-add-expense"
  | AddBill -> "nav-add-bill"
  | EditExpense -> "nav-edit-expense"
  | DeleteExpense -> "nav-delete-expense"
  | RecordPayment -> "nav-record-payment"
  | SetBudget -> "nav-set-budget"
  | Travelers -> "nav-travelers"
  | Expenses -> "nav-expenses"
  | Balances -> "nav-balances"
  | SettleUp -> "nav-settle-up"
  | Report -> "nav-report"

let all_panels =
  [
    AddTraveler;
    RemoveTraveler;
    AddExpense;
    AddBill;
    EditExpense;
    DeleteExpense;
    RecordPayment;
    SetBudget;
    Travelers;
    Expenses;
    Balances;
    SettleUp;
    Report;
  ]

let panel_title = function
  | AddTraveler -> "Add Traveler"
  | RemoveTraveler -> "Remove Traveler"
  | AddExpense -> "Add Expense"
  | AddBill -> "Add Bill"
  | EditExpense -> "Edit Expense"
  | DeleteExpense -> "Delete Expense"
  | RecordPayment -> "Record Payment"
  | SetBudget -> "Set Budget"
  | Travelers -> "Travelers"
  | Expenses -> "Expenses"
  | Balances -> "Balances"
  | SettleUp -> "Settle Up"
  | Report -> "Report"
