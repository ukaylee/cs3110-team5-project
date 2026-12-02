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
    └── example_panel.mli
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
| `notice`         | Creates an informational notice.                       |
| `help_text`      | Creates supplementary instructions.                    |
| `container`      | Creates a generic container with optional CSS classes. |
| `panel_content`  | Retrieves the shared panel content element.            |
| `clear_panel`    | Clears the shared panel content.                       |

Refer to `ui.mli` for function signatures and documentation.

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

The example panel is for development purposes only and does not modify trip or session data.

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

| CSS class         | Purpose                       |
| ----------------- | ----------------------------- |
| `button-full`     | Full-width button             |
| `button-outline`  | Secondary button              |
| `form-field`      | Labeled input                 |
| `form-actions`    | Group of action buttons       |
| `checkbox-group`  | Group of checkboxes           |
| `checkbox-option` | Labeled checkbox              |
| `radio-group`     | Group of radio buttons        |
| `radio-option`    | Labeled radio button          |
| `list-row`        | Row of displayed information  |
| `notice`          | Informational message         |
| `help-text`       | Supplementary instructions    |
| `error-message`   | Validation or operation error |

## Connecting a Panel

Each panel is connected to the dashboard through the `render_panel` function in `dashboard.ml`.

For example:

```ocaml
| Navigation.AddTraveler ->
    Add_traveler.render ~refresh
```

Coordinate changes to shared files to avoid merge conflicts.

## Before Opening a PR

- [ ] Run `dune build @all`.
- [ ] Run `dune runtest`.
- [ ] Test the panel in the browser.
- [ ] Test valid and invalid inputs.
- [ ] Verify that successful operations update trip data.
- [ ] Verify that the dashboard summary refreshes when appropriate.
- [ ] Verify that switching between panels works.
- [ ] Include documentation comments in new `.mli` files.
