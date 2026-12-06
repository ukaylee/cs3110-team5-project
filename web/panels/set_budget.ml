open Trip_tab
open Js_of_ocaml

(** [target] is which tab of the panel is shown: [Category] for per-category
    budgets, or [Person] for per-traveler budgets. *)
type target =
  | Category
  | Person

(** [category_label category] is the display name of [category] with its first
    letter capitalized, e.g. ["Dining"] for [Types.Dining]. *)
let category_label category =
  String.capitalize_ascii (Types.category_to_string category)

(** [tab_button ~label ~active] is a tab button displaying [label]. It has the
    ["active"] class if [active], so it is drawn as the selected tab. *)
let tab_button ~label ~active =
  Ui.button ~class_name:(if active then "active" else "") label

(** [draw ~refresh target] clears the panel and draws the Category/Person tab
    bar with [target] selected, followed by [target]'s budget form and its list
    of current budgets. Clicking a tab redraws the panel on that tab. A
    successful save calls [refresh ()] and redraws the same tab; invalid input
    or a rejected update shows an error and leaves the session unchanged. *)
let rec draw ~refresh target =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in
  let budgets = Trip.budget_state trip in

  let mode_options = [ ("soft", "Soft"); ("hard", "Hard") ] in
  let selected_mode dropdown =
    if Ui.dropdown_value dropdown = "hard" then Budget.Hard else Budget.Soft
  in
  let mode_name = function
    | Budget.Soft -> "Soft"
    | Budget.Hard -> "Hard"
  in

  (* Category / Person tabs *)
  let tabs = Ui.container ~class_name:"toggle-group" () in
  let category_tab = tab_button ~label:"Category" ~active:(target = Category) in
  let person_tab = tab_button ~label:"Person" ~active:(target = Person) in
  Dom_helpers.append tabs category_tab;
  Dom_helpers.append tabs person_tab;
  Dom_helpers.append container tabs;
  Ui.on_click category_tab (fun () -> draw ~refresh Category);
  Ui.on_click person_tab (fun () -> draw ~refresh Person);

  match target with
  | Category -> (
      (* Category budget form *)
      let category_heading = Ui.container ~class_name:"subsection-heading" () in
      Dom_helpers.set_element_text category_heading "Category Budgets";
      Dom_helpers.append container category_heading;

      let category =
        Ui.dropdown
          (("", "Choose category")
          :: List.map
               (fun category ->
                 (Types.category_to_string category, category_label category))
               Types.all_categories)
      in
      Dom_helpers.append container (Ui.field ~label:"Category" category);

      let category_amount = Ui.number_input ~placeholder:"0.00" () in
      Dom_helpers.append container
        (Ui.field ~label:"Budget amount ($)" category_amount);

      let category_mode = Ui.dropdown mode_options in
      Dom_helpers.append container (Ui.field ~label:"Budget type" category_mode);

      Dom_helpers.append container
        (Ui.help_text
           "Soft budgets warn as spending approaches the limit (preliminary \
            warning when only 15% of budget is remaining and dire warning when \
            only 5% of budget is remaining), while hard budgets prevent \
            spending beyond it.");

      let category_feedback = Ui.container () in
      Dom_helpers.append container category_feedback;

      let category_submit =
        Ui.button ~class_name:"button-full" "Set Category Budget"
      in
      category_submit##setAttribute
        (Js.string "style")
        (Js.string "margin-top: 18px;");
      Dom_helpers.append container category_submit;

      Ui.on_click category_submit (fun () ->
          Dom_helpers.set_element_text category_feedback "";
          match
            Money.of_string (String.trim (Ui.input_value category_amount))
          with
          | None ->
              Dom_helpers.append category_feedback
                (Ui.error_message "Enter a valid nonnegative dollar amount.")
          | Some money -> (
              match Types.category_of_string (Ui.dropdown_value category) with
              | None ->
                  Dom_helpers.append category_feedback
                    (Ui.error_message "Choose a valid category.")
              | Some chosen_category -> (
                  match
                    Web_session.update (fun session ->
                        Session.set_category_budget session chosen_category
                          money
                          (selected_mode category_mode))
                  with
                  | Ok () ->
                      refresh ();
                      draw ~refresh Category
                  | Error msg ->
                      Dom_helpers.append category_feedback
                        (Ui.error_message msg))));

      let category_list_heading =
        Ui.container ~class_name:"subsection-heading" ()
      in
      Dom_helpers.set_element_text category_list_heading
        "Current Category Budgets";
      Dom_helpers.append container category_list_heading;

      match Budget.category_limits budgets with
      | [] ->
          Dom_helpers.append container
            (Ui.notice "No category budgets have been set yet.")
      | limits ->
          List.iter
            (fun (category, limit) ->
              let row = Ui.container ~class_name:"list-row" () in
              Dom_helpers.set_element_text row
                (Printf.sprintf "%s: $%s (%s)" (category_label category)
                   (Money.to_string limit.Budget.amount)
                   (mode_name limit.Budget.mode));
              Dom_helpers.append container row)
            limits)
  | Person -> (
      (* Person budget form *)
      let person_heading = Ui.container ~class_name:"subsection-heading" () in
      Dom_helpers.set_element_text person_heading "Traveler Budgets";
      Dom_helpers.append container person_heading;

      let travelers = Trip.travelers trip in
      (match travelers with
      | [] ->
          Dom_helpers.append container
            (Ui.notice "Add a traveler before setting a per-traveler budget.")
      | _ ->
          let person =
            Ui.dropdown
              (("", "Choose traveler")
              :: List.map (fun name -> (name, name)) travelers)
          in
          Dom_helpers.append container (Ui.field ~label:"Traveler" person);

          let person_amount = Ui.number_input ~placeholder:"0.00" () in
          Dom_helpers.append container
            (Ui.field ~label:"Budget amount ($)" person_amount);

          let person_mode = Ui.dropdown mode_options in
          Dom_helpers.append container
            (Ui.field ~label:"Budget type" person_mode);

          Dom_helpers.append container
            (Ui.help_text
               "A person's spending is the sum of their assigned expense \
                shares.");

          let person_feedback = Ui.container () in
          Dom_helpers.append container person_feedback;

          let person_submit =
            Ui.button ~class_name:"button-full" "Set Traveler Budget"
          in
          person_submit##setAttribute
            (Js.string "style")
            (Js.string "margin-top: 18px;");
          Dom_helpers.append container person_submit;

          Ui.on_click person_submit (fun () ->
              Dom_helpers.set_element_text person_feedback "";
              if Ui.dropdown_value person = "" then
                Dom_helpers.append person_feedback
                  (Ui.error_message "Choose a traveler.")
              else
                match
                  Money.of_string (String.trim (Ui.input_value person_amount))
                with
                | None ->
                    Dom_helpers.append person_feedback
                      (Ui.error_message
                         "Enter a valid nonnegative dollar amount.")
                | Some money -> (
                    match
                      Web_session.update (fun session ->
                          Session.set_person_budget session
                            (Ui.dropdown_value person) money
                            (selected_mode person_mode))
                    with
                    | Ok () ->
                        refresh ();
                        draw ~refresh Person
                    | Error msg ->
                        Dom_helpers.append person_feedback
                          (Ui.error_message msg))));

      let person_list_heading =
        Ui.container ~class_name:"subsection-heading" ()
      in
      Dom_helpers.set_element_text person_list_heading
        "Current Traveler Budgets";
      Dom_helpers.append container person_list_heading;

      match Budget.person_limits budgets with
      | [] ->
          Dom_helpers.append container
            (Ui.notice "No traveler budgets have been set yet.")
      | limits ->
          List.iter
            (fun (person, limit) ->
              let row = Ui.container ~class_name:"list-row" () in
              Dom_helpers.set_element_text row
                (Printf.sprintf "%s: $%s (%s)" person
                   (Money.to_string limit.Budget.amount)
                   (mode_name limit.Budget.mode));
              Dom_helpers.append container row)
            limits)

let render ~refresh = draw ~refresh Category
