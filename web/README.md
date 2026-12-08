# Frontend Development Guide

## Overview

The TripTab frontend uses OCaml and Js_of_ocaml to create an interactive browser interface connected to our existing backend modules.

Shared UI components, navigation, dashboard rendering, and session management are provided so that each panel can be developed independently.

## File Structure

```text
web/
├── main.ml
├── dom_helpers.ml
├── dom_helpers.mli
├── web_session.ml
├── web_session.mli
├── web_storage.ml
├── web_storage.mli
├── start.ml
├── start.mli
├── navigation.ml
├── navigation.mli
├── dashboard.ml
├── dashboard.mli
├── ui.ml
├── ui.mli
└── panels/
    ├── panel.ml
    ├── panel.mli
    ├── example_panel.ml
    ├── example_panel.mli
    ├── manage_travelers.ml
    ├── manage_travelers.mli
    ├── expense_form.ml
    ├── expense_form.mli
    ├── add_expense.ml
    ├── add_expense.mli
    ├── add_bill.ml
    ├── add_bill.mli
    ├── edit_expense.ml
    ├── edit_expense.mli
    ├── delete_expense.ml
    ├── delete_expense.mli
    ├── record_payment.ml
    ├── record_payment.mli
    ├── set_budget.ml
    ├── set_budget.mli
    │
    ├── view_travelers.ml
    ├── view_travelers.mli
    ├── view_expenses.ml
    ├── view_expenses.mli
    ├── view_balances.ml
    ├── view_balances.mli
    ├── settle_up.ml
    ├── settle_up.mli
    ├── view_statistics.ml
    ├── view_statistics.mli
    ├── trip_report.ml
    └── trip_report.mli

```

Shared CSS styles are located in `public/styles/`.

## Running the Frontend

From the project root, run:

```bash
dune build public/index.html
```

Then start a local server:

```bash
cd _build/default/public
python3 -m http.server 8000
```

Open `http://localhost:8000` in your browser.

## Creating a Panel

Never name a new module the same as a module in `lib/`, because `open Trip_tab` will shadow it.

Each panel should have its own `.ml` and `.mli` file inside `web/panels/`.

The `.mli` file should include our shared panel signature:

```ocaml
include Panel.S
```

The `.ml` file should implement the following function:

```ocaml
let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container
    (Ui.notice "Panel content goes here.")
```

The `refresh` callback updates the dashboard summary after changes to the trip. Use `~refresh` instead of `~refresh:_` if your panel needs to call it.

## Shared UI Components

Use the `Ui` module whenever possible to maintain consistent styling across panels.

| Function         | Description                                            |
| ---------------- | ------------------------------------------------------ |
| `text_input`     | Creates a text input.                                  |
| `number_input`   | Creates a numeric input.                               |
| `button`         | Creates a styled button.                               |
| `input_value`    | Retrieves an input's value.                            |
| `dropdown`       | Creates a dropdown from value-label pairs.             |
| `dropdown_value` | Retrieves the selected dropdown value.                 |
| `field`          | Groups a label and input.                              |
| `checkbox`       | Creates a checkbox.                                    |
| `radio`          | Creates a radio button.                                |
| `is_checked`     | Checks whether an option is selected.                  |
| `labeled_option` | Groups a checkbox or radio button with a label.        |
| `on_click`       | Registers a click callback.                            |
| `error_message`  | Creates a styled error message.                        |
| `success_message`| Creates a styled success message.                      |
| `notice`         | Creates an informational notice.                       |
| `help_text`      | Creates supplementary instructions.                    |
| `container`      | Creates a generic container with optional CSS classes. |
| `panel_content`  | Retrieves the shared panel content element.            |
| `clear_panel`    | Clears the shared panel content.                       |

Refer to `ui.mli` for function signatures and documentation. See below for usage examples.

## Example Panel

Refer to `web/panels/example_panel.ml` for a working demonstration of:

- Creating inputs and buttons.
- Creating dropdowns, checkboxes, and radio buttons.
- Grouping and displaying components.
- Reading user input.
- Validating monetary amounts.
- Handling button clicks.
- Displaying errors and notices.
- Resetting a panel.

The example panel is for development purposes only. It is not connected to the dashboard navigation and does not modify trip or session data.

## Accessing Trip Data

Use `Web_session.trip ()` to retrieve the current trip.

```ocaml
open Trip_tab

let trip = Web_session.trip () in
let travelers = Trip.travelers trip in
let expenses = Trip.expenses trip in
```

Always retrieve current trip data when rendering a panel rather than storing a separate copy.

## Updating Trip Data

Use `Web_session.update` with the appropriate `Session` operation.

For example:

```ocaml
match
  Web_session.update (fun session ->
      Session.add_traveler session name)
with
| Ok () ->
    refresh ();
    render ~refresh
| Error msg ->
    Dom_helpers.append feedback
      (Ui.error_message msg)
```

If `render` calls itself, declare it using `let rec`.

After a successful operation, call `refresh ()` to update the dashboard summary. Rerender the panel if its displayed content needs to change.

If an operation fails, display the error without modifying the session.

## Saving and Loading Trips

Use `Web_storage.save trip` to serialize a trip and initiate a browser download
named after the trip. Serialization errors are returned to the caller.

Use `Web_storage.load callback` to open a file picker and asynchronously read a
saved trip. The callback receives either the parsed trip or an error message;
it is not called if the user cancels the file picker.

## Input Validation

Validate user input before passing it to backend operations.

For monetary inputs, use `Money.of_string` rather than manually converting strings to floats.

```ocaml
match Money.of_string (Ui.input_value amount) with
| None ->
    Dom_helpers.append feedback
      (Ui.error_message "Invalid amount.")
| Some money ->
    (* Use the validated monetary amount. *)
    ()
```

## Shared CSS Classes

Use existing CSS classes before introducing new styles.

| CSS class            | Purpose                                    |
| -------------------- | ------------------------------------------ |
| `button-full`        | Full-width button                          |
| `button-outline`     | Outlined secondary action button           |
| `button-secondary`   | Sage-colored secondary button              |
| `button-remove`      | Inline, underlined removal button          |
| `section-heading`    | Primary section heading with bottom border |
| `subsection-heading` | Smaller, muted heading within a panel      |
| `card`               | Bordered content container                 |
| `card-sage`          | Sage-colored card background               |
| `form-field`         | Labeled input                              |
| `form-actions`       | Group of action buttons                    |
| `form-feedback`      | Container for a form's error or success messages |
| `traveler-amount-field` | Per-traveler amount input row           |
| `checkbox-group`     | Group of checkboxes                        |
| `checkbox-option`    | Labeled checkbox                           |
| `radio-group`        | Group of radio buttons                     |
| `radio-option`       | Labeled radio button                       |
| `list-row`           | Row of displayed information               |
| `list-entry`         | Entry within a list of displayed items     |
| `notice`             | Informational message                      |
| `help-text`          | Supplementary instructions                 |
| `error-message`      | Validation or operation error              |
| `success-message`    | Successful operation confirmation          |
| `balance-amount`     | Bold, right-aligned amount in a `list-row` |
| `balance-owed`       | Amount owed to a traveler                  |
| `balance-owes`       | Amount a traveler owes (accent color)      |
| `balance-settled`    | Zero balance (muted)                       |
| `list-row-actions`      | Group of buttons inside a `list-row`         |
| `toggle-group`          | Segmented button toggle; mark one `active`   |

## Connecting a Panel

Each panel is connected to the dashboard through the `render_panel` function in `dashboard.ml`.

For example:

```ocaml
| Navigation.ManageTravelers ->
    Manage_travelers.render ~refresh
```

Coordinate changes to shared files to avoid merge conflicts.

## UI Component Usage Examples

UI components are created using the `Ui` module and inserted
into the webpage using `Dom_helpers.append`.

The following examples assume that we are inside a panel's
`render` function and have access to the panel container:

```ocaml
let container = Ui.panel_content () in
```

A subsection heading:

```ocaml
let heading = Ui.container ~class_name:"subsection-heading" () in
Dom_helpers.set_element_text heading "Current Travelers";
Dom_helpers.append container heading;
```

Use subsection headings to visually separate groups of content
within a panel.

### 1. `text_input`

Creates a text input with an optional placeholder.

```ocaml
let name = Ui.text_input ~placeholder:"Enter name" () in
Dom_helpers.append container name;
```

### 2. `number_input`

Creates a numeric input with a minimum value of zero and
a step of 0.01.

```ocaml
let amount = Ui.number_input ~placeholder:"0.00" () in
Dom_helpers.append container amount;
```

Use `Money.of_string` to validate monetary values. The
numeric input alone does not guarantee valid input.

### 3. `button`

Creates a styled button.

```ocaml
let submit = Ui.button "Submit" in
Dom_helpers.append container submit;
```

For a full-width button:

```ocaml
let submit = Ui.button ~class_name:"button-full" "Submit" in
Dom_helpers.append container submit;
```

For a secondary button:

```ocaml
let cancel = Ui.button ~class_name:"button-outline" "Cancel" in
Dom_helpers.append container cancel;
```

For a remove button:

```ocaml
let remove = Ui.button ~class_name:"button-remove" "Remove" in
Dom_helpers.append container remove;
```

### 4. `input_value`

Returns the current value of a text or numeric input as
an OCaml string.

```ocaml
let entered_name = Ui.input_value name in
let entered_amount = Ui.input_value amount in
```

Read the input value inside an event handler to retrieve
the user's latest input.

### 5. `dropdown`

Creates a dropdown from a list of `(value, label)` pairs.

The value is used internally, while the label is displayed
to the user.

```ocaml
let payer =
  Ui.dropdown
    [
      ("Amy", "Amy");
      ("Jennifer", "Jennifer");
      ("Elizabeth", "Elizabeth");
    ]
in
Dom_helpers.append container payer;
```

Dropdown options can also be generated dynamically:

```ocaml
let travelers = Trip.travelers (Web_session.trip ()) in
let payer =
  Ui.dropdown (List.map (fun person -> (person, person)) travelers)
in
Dom_helpers.append container payer;
```

### 6. `dropdown_value`

Returns the currently selected dropdown value.

```ocaml
let selected_payer = Ui.dropdown_value payer in
```

### 7. `field`

Groups an input or dropdown with a label using the shared
form-field styling.

```ocaml
let name = Ui.text_input ~placeholder:"Enter name" () in
let name_field = Ui.field ~label:"Traveler name" name in
Dom_helpers.append container name_field;
```

This also works with numeric inputs and dropdowns:

```ocaml
Dom_helpers.append container
  (Ui.field ~label:"Amount" amount);

Dom_helpers.append container
  (Ui.field ~label:"Paid by" payer);
```

Append the field rather than the input itself when using
this helper.

### 8. `checkbox`

Creates a checkbox with an optional initial checked state.

```ocaml
let checkbox = Ui.checkbox () in
Dom_helpers.append container checkbox;
```

To create an initially checked checkbox:

```ocaml
let checkbox = Ui.checkbox ~checked:true () in
Dom_helpers.append container checkbox;
```

Use `labeled_option` to display a label beside the checkbox.

### 9. `radio`

Creates a radio button with a group name, value, and
optional initial checked state.

```ocaml
let equal =
  Ui.radio ~name:"split" ~value:"equal" ~checked:true ()
in
let exact =
  Ui.radio ~name:"split" ~value:"exact" ()
in

Dom_helpers.append container equal;
Dom_helpers.append container exact;
```

Radio buttons with the same group name are mutually
exclusive.

Use distinct group names for unrelated sets of radio buttons.

### 10. `is_checked`

Returns whether a checkbox or radio button is selected.

```ocaml
let selected = Ui.is_checked checkbox in
```

For radio buttons:

```ocaml
let split_method =
  if Ui.is_checked equal then "equal"
  else "exact"
in
```

For a list of traveler-checkbox pairs:

```ocaml
let selected_travelers =
  travelers
  |> List.filter (fun (_, checkbox) ->
         Ui.is_checked checkbox)
  |> List.map fst
in
```

### 11. `labeled_option`

Groups a checkbox or radio button with a label.

For a checkbox:

```ocaml
let checkbox = Ui.checkbox () in

Dom_helpers.append container
  (Ui.labeled_option
     ~class_name:"checkbox-option"
     ~label:"Elizabeth"
     checkbox);
```

For a radio button:

```ocaml
let equal =
  Ui.radio ~name:"split" ~value:"equal" ~checked:true ()
in

Dom_helpers.append container
  (Ui.labeled_option
     ~class_name:"radio-option"
     ~label:"Equal split"
     equal);
```

Append the labeled option rather than the input itself.

### 12. `on_click`

Registers a function to execute when an element is clicked.

```ocaml
let submit = Ui.button "Submit" in

Ui.on_click submit (fun () ->
    let entered_name = Ui.input_value name in
    Dom_helpers.append container
      (Ui.notice entered_name));

Dom_helpers.append container submit;
```

The callback executes when the user clicks the button,
not when the button is created.

### 13. `error_message`

Creates a styled error message.

```ocaml
Dom_helpers.append container
  (Ui.error_message "Please enter a valid amount.");
```

This can also display errors returned by backend operations:

```ocaml
match Web_session.update operation with
| Ok () -> refresh ()
| Error msg ->
    Dom_helpers.append container (Ui.error_message msg)
```

### 14. `notice`

Creates a styled informational message.

```ocaml
Dom_helpers.append container
  (Ui.notice "No expenses have been added yet.");
```

Notices can also display confirmation messages:

```ocaml
Dom_helpers.append container
  (Ui.notice "Traveler added successfully.");
```

### 15. `help_text`

Creates smaller supplementary instructional text.

```ocaml
Dom_helpers.append container
  (Ui.help_text "Select all travelers who participated in this expense.");
```

Use help text for instructions that do not require an
error message or prominent notice.

### 16. `container`

Creates an empty div with optional CSS classes.

A generic container:

```ocaml
let feedback = Ui.container () in
Dom_helpers.append container feedback;
```

A group of action buttons:

```ocaml
let actions = Ui.container ~class_name:"form-actions" () in
let submit = Ui.button "Submit" in
let cancel = Ui.button ~class_name:"button-outline" "Cancel" in

Dom_helpers.append actions submit;
Dom_helpers.append actions cancel;
Dom_helpers.append container actions;
```

A group of checkboxes:

```ocaml
let group = Ui.container ~class_name:"checkbox-group" () in

List.iter
  (fun person ->
    let checkbox = Ui.checkbox () in
    Dom_helpers.append group
      (Ui.labeled_option
         ~class_name:"checkbox-option"
         ~label:person
         checkbox))
  ["Amy"; "Jennifer"; "Elizabeth"];

Dom_helpers.append container group;
```

If you need to retrieve the checked states later, retain
the checkbox elements using `List.map` instead of `List.iter`.

Other useful container classes include:

- `radio-group`
- `list-row`
- `form-actions`
- `checkbox-group`

### 17. `panel_content`

Returns the shared dashboard panel content element.

```ocaml
let container = Ui.panel_content () in
Dom_helpers.append container
  (Ui.notice "Panel content goes here.");
```

All panel-specific content should be appended to this
container or one of its child elements.

### 18. `clear_panel`

Removes all existing content from the shared panel.

Call this at the beginning of a panel's render function
so that rerendering does not duplicate elements.

```ocaml
let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  Dom_helpers.append container
    (Ui.notice "Panel content goes here.")
```

## Useful DOM Helpers

The `Ui` module creates components, but `Dom_helpers`
is used to insert and manipulate them.

### Appending an element

```ocaml
Dom_helpers.append container element;
```

### Updating an element's text

```ocaml
Dom_helpers.set_element_text element "Updated text";
```

### Clearing a feedback container

```ocaml
Dom_helpers.set_element_text feedback "";
```

### Assigning CSS classes

```ocaml
Dom_helpers.set_element_class element "list-row";
```

Note that `set_element_class` replaces existing classes.

Refer to `dom_helpers.mli` for additional functions.

## Complete Panel Example

The following example combines UI components, event handling,
input validation, session updates, and dashboard refreshing.

```ocaml
open Trip_tab

let rec render ~refresh =
  Ui.clear_panel ();
  let container = Ui.panel_content () in

  let feedback = Ui.container () in
  let name = Ui.text_input ~placeholder:"Enter name" () in
  let submit = Ui.button ~class_name:"button-full" "Add Traveler" in

  Dom_helpers.append container feedback;

  Dom_helpers.append container
    (Ui.field ~label:"Traveler name" name);

  Dom_helpers.append container submit;

  Ui.on_click submit (fun () ->
      Dom_helpers.set_element_text feedback "";

      let entered_name = String.trim (Ui.input_value name) in

      if entered_name = "" then
        Dom_helpers.append feedback
          (Ui.error_message "Please enter a name.")
      else
        match
          Web_session.update (fun session ->
              Session.add_traveler session entered_name)
        with
        | Ok () ->
            refresh ();
            render ~refresh
        | Error msg ->
            Dom_helpers.append feedback
              (Ui.error_message msg))
```

The corresponding `.mli` file should contain:

```ocaml
include Panel.S
```

For a more comprehensive demonstration of the available UI
components, refer to `web/panels/example_panel.ml`.

## Before Opening a PR

- [ ] Run `dune build @all`.
- [ ] Run `dune runtest`.
- [ ] Test the panel in the browser.
- [ ] Test valid and invalid inputs.
- [ ] Verify that successful operations update trip data.
- [ ] Verify that the dashboard summary refreshes when appropriate.
- [ ] Verify that switching between panels works.
- [ ] Keep `.mli` API documentation current and document implementation-only helpers in `.ml` files.
