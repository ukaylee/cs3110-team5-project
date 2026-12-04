open Trip_tab
open Js_of_ocaml

(** [target] is what a budget limits: total spending in a category, or one
    traveler's total assigned shares. *)
type target =
  | Category
  | Person

(** [mode] is how a limit is enforced. [Soft] warns as spending nears the limit
    but allows overspending; [Hard] rejects expenses that would exceed it.
    Mirrors [Budget.mode] on the jennifer branch so this panel compiles before
    that branch is merged. *)
type mode =
  | Soft
  | Hard

(** [complex_budgets_available] is whether the per-person and soft/hard budget
    backend (jennifer branch) has been merged. While [false], the Person toggle
    and the Hard radio are shown but disabled, and only soft category budgets
    can be saved. Set to [true] after the merge. *)
let complex_budgets_available = false

(** [category_label category] is the display name of [category] with its first
    letter capitalized, e.g. ["Dining"] for [Types.Dining]. *)
let category_label category =
  String.capitalize_ascii (Types.category_to_string category)

(** [mode_label mode] is the display name of [mode], ["Soft"] or ["Hard"]. *)
let mode_label = function
  | Soft -> "Soft"
  | Hard -> "Hard"

(** [entries trip target] is one [(key, label, spent)] triple per thing that
    [target] can budget in [trip]: every category in [Types.all_categories]
    order for [Category], or every traveler in [Trip.travelers] order for
    [Person]. [key] is the dropdown value passed to [limit_of], [status_of] and
    [save_budget] (the lowercase category name, or the traveler's name). [label]
    is the displayed name. [spent] is the category's total spending, or the
    traveler's total assigned shares. *)
let entries trip target =
  let expenses = Trip.expenses trip in
  match target with
  | Category ->
      List.map
        (fun (c, spent) ->
          (Types.category_to_string c, category_label c, spent))
        (Report.totals_by_category expenses)
  | Person ->
      List.map
        (fun (person, spent) -> (person, person, spent))
        (Report.totals_by_person (Trip.travelers trip) expenses)

(* ---- Budget adapters ------------------------------------------------------
   [limit_of], [status_of] and [save_budget] are the only code that depends on
   which Budget interface is merged. The versions below use main's category-only
   Budget. The versions for after the jennifer merge are in the comment block
   that follows. *)

(** [limit_of trip target key] is [Some (amount, mode)] if [key] has a [target]
    budget in [trip], and [None] otherwise. Before the merge, only category
    budgets exist, and they are all soft. *)
let limit_of trip target key =
  let budgets = Trip.budget_state trip in
  match (target, Types.category_of_string key) with
  | Category, Some c ->
      Option.map (fun amount -> (amount, Soft)) (Budget.get budgets c)
  | Category, None | Person, _ -> None

(** [status_of trip target key spent] is the budget status of [spent] against
    [key]'s [target] budget in [trip], or [Budget.Unbudgeted] if [key] has no
    such budget. *)
let status_of trip target key spent =
  let budgets = Trip.budget_state trip in
  match (target, Types.category_of_string key) with
  | Category, Some c -> Budget.compare_spending budgets c spent
  | Category, None | Person, _ -> Budget.Unbudgeted

(** [save_budget target key amount mode session] is [session] with [key]'s
    [target] budget set to [amount] and enforced by [mode]. It is [Error msg] if
    [key] is not a valid category or traveler, if the backend rejects the
    budget, or if [target] or [mode] is not supported yet. *)
let save_budget target key amount mode session =
  match (target, mode, Types.category_of_string key) with
  | Category, Soft, Some c -> Session.set_budget session c amount
  | Category, _, None -> Error "Please choose a category."
  | Category, Hard, Some _ -> Error "Hard limits are not available yet."
  | Person, _, _ -> Error "Person budgets are not available yet."

(* AFTER MERGING jennifer: delete the three adapters above, uncomment this
   block, and set [complex_budgets_available] to [true].

   (** [to_budget_mode mode] is the [Budget.mode] corresponding to [mode]. *)
   let to_budget_mode = function | Soft -> Budget.Soft | Hard -> Budget.Hard

   (** [of_budget_mode mode] is the panel [mode] corresponding to [mode]. *) let
   of_budget_mode = function | Budget.Soft -> Soft | Budget.Hard -> Hard

   (** [limit_of trip target key] is [Some (amount, mode)] if [key] has a
   [target] budget in [trip], and [None] otherwise. *) let limit_of trip target
   key = let budgets = Trip.budget_state trip in let limit = match target with |
   Category -> Option.bind (Types.category_of_string key)
   (Budget.get_category_limit budgets) | Person -> Budget.get_person_limit
   budgets key in Option.map (fun (l : Budget.limit) -> (l.amount,
   of_budget_mode l.mode)) limit

   (** [status_of trip target key spent] is the budget status of [spent] against
   [key]'s [target] budget in [trip], or [Budget.Unbudgeted] if none. *) let
   status_of trip target key spent = let budgets = Trip.budget_state trip in
   match target with | Category -> ( match Types.category_of_string key with |
   Some c -> Budget.compare_category_spending budgets c spent | None ->
   Budget.Unbudgeted) | Person -> Budget.compare_person_spending budgets key
   spent

   (** [save_budget target key amount mode session] is [session] with [key]'s
   [target] budget set to [amount] and enforced by [mode], or [Error msg] if
   [key] is invalid or the backend rejects the budget (e.g. a hard limit already
   exceeded by existing expenses). *) let save_budget target key amount mode
   session = match target with | Category -> ( match Types.category_of_string
   key with | Some c -> Session.set_category_budget session c amount
   (to_budget_mode mode) | None -> Error "Please choose a category.") | Person
   -> Session.set_person_budget session key amount (to_budget_mode mode) *)

(* ---- Display helpers ---- *)

(** [status_text status] is a short description of [status] for display, with
    the dollar amount it carries, e.g. ["Over budget by $12.50"]. *)
let status_text = function
  | Budget.Unbudgeted -> "No budget set"
  | Budget.Within_budget left ->
      Printf.sprintf "Within budget · $%s left" (Money.to_string left)
  | Budget.Preliminary_warning left ->
      Printf.sprintf "Approaching limit · $%s left" (Money.to_string left)
  | Budget.Urgent_warning left ->
      Printf.sprintf "Nearly spent · $%s left" (Money.to_string left)
  | Budget.Overbudget over ->
      Printf.sprintf "Over budget by $%s" (Money.to_string over)

(** [status_class status] is the CSS classes for a row's status line:
    ["budget-status"] always, plus ["budget-status-warning"] for either warning
    and ["budget-status-over"] when spending exceeds the budget. *)
let status_class = function
  | Budget.Unbudgeted | Budget.Within_budget _ -> "budget-status"
  | Budget.Preliminary_warning _ | Budget.Urgent_warning _ ->
      "budget-status budget-status-warning"
  | Budget.Overbudget _ -> "budget-status budget-status-over"

(** [summary_text trip target key spent] is the second line of [key]'s row, e.g.
    ["$40.00 of $100.00 spent · Soft limit · Within budget · $60.00 left"], or
    ["$40.00 spent · No budget set"] if [key] has no budget. Person rows say
    "assigned" instead of "spent". *)
let summary_text trip target key spent =
  let verb =
    match target with
    | Category -> "spent"
    | Person -> "assigned"
  in
  match limit_of trip target key with
  | None -> Printf.sprintf "$%s %s · No budget set" (Money.to_string spent) verb
  | Some (limit, mode) ->
      Printf.sprintf "$%s of $%s %s · %s limit · %s" (Money.to_string spent)
        (Money.to_string limit) verb (mode_label mode)
        (status_text (status_of trip target key spent))

(** [toggle_button ~label ~active ~enabled] is a Category/Person toggle button
    displaying [label]. It has the ["active"] class if [active] and is disabled
    unless [enabled]. *)
let toggle_button ~label ~active ~enabled =
  let button = Ui.button ~class_name:(if active then "active" else "") label in
  button##.disabled := Js.bool (not enabled);
  button

(* ---- Rendering ---- *)

(** [draw ~refresh target] renders the Set Budget panel with the [target] side
    of the Category/Person toggle selected. Calls [refresh ()] and redraws on
    the same side after a successful save. *)
let rec draw ~refresh target =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in

  (* Category / Person toggle *)
  let toggle = Ui.container ~class_name:"toggle-group" () in
  let category_button =
    toggle_button ~label:"Category" ~active:(target = Category) ~enabled:true
  in
  let person_button =
    toggle_button ~label:"Person" ~active:(target = Person)
      ~enabled:complex_budgets_available
  in
  Dom_helpers.append toggle category_button;
  Dom_helpers.append toggle person_button;
  Dom_helpers.append container toggle;
  Ui.on_click category_button (fun () -> draw ~refresh Category);
  Ui.on_click person_button (fun () -> draw ~refresh Person);

  let rows = entries trip target in
  if rows = [] then
    (* Only possible on the Person side when the trip has no travelers. *)
    Dom_helpers.append container
      (Ui.notice "Add travelers before setting person budgets.")
  else begin
    (* Category or traveler dropdown *)
    let key = Ui.dropdown (List.map (fun (k, label, _) -> (k, label)) rows) in
    let key_label =
      match target with
      | Category -> "Category"
      | Person -> "Traveler"
    in
    Dom_helpers.append container (Ui.field ~label:key_label key);

    (* Limit amount *)
    let limit = Ui.number_input ~placeholder:"0.00" () in
    Dom_helpers.append container (Ui.field ~label:"Limit ($)" limit);

    (* Limit type radios *)
    let soft = Ui.radio ~name:"budget-mode" ~value:"soft" ~checked:true () in
    let hard = Ui.radio ~name:"budget-mode" ~value:"hard" () in
    hard##.disabled := Js.bool (not complex_budgets_available);

    let radio_group = Ui.container ~class_name:"radio-group" () in
    Dom_helpers.append radio_group
      (Ui.labeled_option ~class_name:"radio-option"
         ~label:"Soft: warn me, allow overspending" soft);
    Dom_helpers.append radio_group
      (Ui.labeled_option ~class_name:"radio-option"
         ~label:"Hard: block expenses over the limit" hard);
    Dom_helpers.append container (Ui.help_text "Choose a limit type.");
    Dom_helpers.append container radio_group;

    if not complex_budgets_available then
      Dom_helpers.append container
        (Ui.help_text "WIP: Person budgets and hard limits are coming soon.");

    let feedback = Ui.container () in
    Dom_helpers.append container feedback;

    let save = Ui.button ~class_name:"button-full" "Save Budget" in
    Dom_helpers.append container save;

    (* Save budget event *)
    Ui.on_click save (fun () ->
        Dom_helpers.set_element_text feedback "";
        let mode = if Ui.is_checked hard then Hard else Soft in
        match Money.of_string (String.trim (Ui.input_value limit)) with
        | None ->
            Dom_helpers.append feedback
              (Ui.error_message
                 "Please enter a valid limit, such as 100 or 100.50.")
        | Some amount -> (
            match
              Web_session.update
                (save_budget target (Ui.dropdown_value key) amount mode)
            with
            | Ok () ->
                refresh ();
                draw ~refresh target
            | Error msg -> Dom_helpers.append feedback (Ui.error_message msg)));

    (* Current budgets *)
    let heading = Ui.container ~class_name:"subsection-heading" () in
    Dom_helpers.set_element_text heading
      (match target with
      | Category -> "Category Budgets"
      | Person -> "Traveler Budgets");
    Dom_helpers.append container heading;

    List.iter
      (fun (k, label, spent) ->
        let current = limit_of trip target k in
        let row = Ui.container ~class_name:"list-row" () in

        let info = Ui.container () in
        let name = Ui.container () in
        Dom_helpers.set_element_text name label;
        let summary =
          Ui.container
            ~class_name:(status_class (status_of trip target k spent))
            ()
        in
        Dom_helpers.set_element_text summary (summary_text trip target k spent);
        Dom_helpers.append info name;
        Dom_helpers.append info summary;

        let edit_button =
          Ui.button ~class_name:"button-remove"
            (match current with
            | Some _ -> "Edit"
            | None -> "Set")
        in
        Dom_helpers.append row info;
        Dom_helpers.append row edit_button;
        Dom_helpers.append container row;

        (* Edit event: load this row into the form above. *)
        Ui.on_click edit_button (fun () ->
            Dom_helpers.set_element_text feedback "";
            key##.value := Js.string k;
            (match current with
            | Some (amount, mode) ->
                limit##.value := Js.string (Money.to_string amount);
                if mode = Hard then hard##.checked := Js._true
                else soft##.checked := Js._true
            | None ->
                limit##.value := Js.string "";
                soft##.checked := Js._true);
            limit##focus))
      rows
  end

let render ~refresh = draw ~refresh Category
