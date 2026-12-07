(** A dashboard panel associated with a navigation button and panel renderer. *)
type panel =
  | ManageTravelers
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
  | Statistics

(** The currently visible application screen, including the selected panel when
    the dashboard is active. *)
type screen =
  | Welcome
  | NewTrip
  | Dashboard of panel

(** Display metadata used to build the dashboard navigation. *)
type panel_info = {
  panel : panel;
  title : string;
  button_id : string;
}

(** The screen currently displayed by the application. *)
let current = ref Welcome

(** [get ()] returns the current application screen. *)
let get () = !current

(** [set screen] updates the current screen and toggles the corresponding
    screen elements in the DOM. *)
let set screen =
  current := screen;

  Dom_helpers.hide "welcome-screen";
  Dom_helpers.hide "new-trip-screen";
  Dom_helpers.hide "dashboard-screen";
  Dom_helpers.hide "trip-name";
  Dom_helpers.hide "trip-controls";

  match screen with
  | Welcome -> Dom_helpers.show "welcome-screen"
  | NewTrip -> Dom_helpers.show "new-trip-screen"
  | Dashboard _ ->
      Dom_helpers.show "dashboard-screen";
      Dom_helpers.show "trip-name";
      Dom_helpers.show "trip-controls"

(** Metadata for every dashboard panel, in navigation order. *)
let panels =
  [
    {
      panel = ManageTravelers;
      title = "Manage Travelers";
      button_id = "nav-manage-travelers";
    };
    { panel = AddExpense; title = "Add Expense"; button_id = "nav-add-expense" };
    { panel = AddBill; title = "Add Bill"; button_id = "nav-add-bill" };
    {
      panel = EditExpense;
      title = "Edit Expense";
      button_id = "nav-edit-expense";
    };
    {
      panel = DeleteExpense;
      title = "Delete Expense";
      button_id = "nav-delete-expense";
    };
    {
      panel = RecordPayment;
      title = "Record Payment";
      button_id = "nav-record-payment";
    };
    { panel = SetBudget; title = "Set Budget"; button_id = "nav-set-budget" };
    { panel = Travelers; title = "Travelers"; button_id = "nav-travelers" };
    { panel = Expenses; title = "Expenses"; button_id = "nav-expenses" };
    { panel = Balances; title = "Balances"; button_id = "nav-balances" };
    { panel = SettleUp; title = "Settle Up"; button_id = "nav-settle-up" };
    { panel = Report; title = "Report"; button_id = "nav-report" };
    {
      panel = Statistics;
      title = "Trip Statistics";
      button_id = "nav-statistics";
    };
  ]

(** The available dashboard panels in navigation order. *)
let all_panels = List.map (fun info -> info.panel) panels

(** [find_panel panel] retrieves the navigation metadata for [panel]. *)
let find_panel panel = List.find (fun info -> info.panel = panel) panels

(** [panel_title panel] returns the display title associated with [panel]. *)
let panel_title panel = (find_panel panel).title

(** [button_id panel] returns the HTML ID of [panel]'s navigation button. *)
let button_id panel = (find_panel panel).button_id
