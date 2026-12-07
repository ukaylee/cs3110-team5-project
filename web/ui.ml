open Js_of_ocaml

(** [text_input ~placeholder ()] creates a text input with an optional
    placeholder. *)
let text_input ?(placeholder = "") () =
  let input = Dom_html.createInput Dom_html.document in
  input##setAttribute (Js.string "type") (Js.string "text");
  input##.placeholder := Js.string placeholder;
  input

(** [number_input ~placeholder ()] creates a non-negative numeric input with a
    step size of 0.01. *)
let number_input ?(placeholder = "") () =
  let input = Dom_html.createInput Dom_html.document in
  input##setAttribute (Js.string "type") (Js.string "number");
  input##.placeholder := Js.string placeholder;
  input##setAttribute (Js.string "step") (Js.string "0.01");
  input##setAttribute (Js.string "min") (Js.string "0");
  input

(** [button ~class_name text] creates a non-submitting button displaying
    [text]. *)
let button ?(class_name = "") text =
  let button = Dom_html.createButton Dom_html.document in
  button##setAttribute (Js.string "type") (Js.string "button");
  Dom_helpers.set_element_text button text;
  Dom_helpers.set_element_class button class_name;
  button

(** [input_value input] returns the current value of [input] as a string. *)
let input_value (input : Dom_html.inputElement Js.t) =
  Js.to_string input##.value

(** [dropdown options] creates a select element from value/label pairs. *)
let dropdown options =
  let select = Dom_html.createSelect Dom_html.document in
  List.iter
    (fun (value, label) ->
      let option = Dom_html.createOption Dom_html.document in
      option##.value := Js.string value;
      Dom_helpers.set_element_text option label;
      Dom_helpers.append select option)
    options;
  select

(** [dropdown_value select] returns the currently selected value. *)
let dropdown_value (select : Dom_html.selectElement Js.t) =
  Js.to_string select##.value

(* labelled form fields *)
(** [field ~label element] wraps [element] in a labeled form-field container. *)
let field ~label element =
  let container = Dom_html.createDiv Dom_html.document in
  let label_element = Dom_html.createLabel Dom_html.document in
  Dom_helpers.set_element_class container "form-field";
  Dom_helpers.set_element_text label_element label;
  Dom_helpers.append label_element element;
  Dom_helpers.append container label_element;
  container

(** [checkbox ~checked ()] creates a checkbox with the requested initial state. *)
let checkbox ?(checked = false) () =
  let input = Dom_html.createInput Dom_html.document in
  input##setAttribute (Js.string "type") (Js.string "checkbox");
  input##.checked := Js.bool checked;
  input

(** [radio ~name ~value ~checked ()] creates a radio input with the given group
    name, value, and initial checked state. *)
let radio ~name ~value ?(checked = false) () =
  let input = Dom_html.createInput Dom_html.document in
  input##setAttribute (Js.string "type") (Js.string "radio");
  input##setAttribute (Js.string "name") (Js.string name);
  input##.value := Js.string value;
  input##.checked := Js.bool checked;
  input

(** [is_checked input] returns whether [input] is checked. *)
let is_checked (input : Dom_html.inputElement Js.t) = Js.to_bool input##.checked

(** [labeled_option ~class_name ~label input] creates a labeled option
    containing [input]. *)
let labeled_option ~class_name ~label input =
  let container = Dom_html.createLabel Dom_html.document in
  let text = Dom_html.createSpan Dom_html.document in
  Dom_helpers.set_element_class container class_name;
  Dom_helpers.set_element_text text label;
  Dom_helpers.append container input;
  Dom_helpers.append container text;
  container

(** [on_click element action] registers [action] as a click handler. *)
let on_click element action =
  element##.onclick :=
    Dom_html.handler (fun _ ->
        action ();
        Js._true)

(** [message ~class_name text] creates a styled div containing [text]. *)
let message ~class_name text =
  let element = Dom_html.createDiv Dom_html.document in
  Dom_helpers.set_element_class element class_name;
  Dom_helpers.set_element_text element text;
  element

(** [error_message text] creates a styled error message. *)
let error_message text = message ~class_name:"error-message" text

(** [success_message text] creates a styled success message. *)
let success_message text = message ~class_name:"success-message" text

(** [notice text] creates a styled informational message. *)
let notice text = message ~class_name:"notice" text

(** [help_text text] creates a styled supplementary message. *)
let help_text text = message ~class_name:"help-text" text

(** [container ~class_name ()] creates an empty div with optional CSS classes. *)
let container ?(class_name = "") () =
  let element = Dom_html.createDiv Dom_html.document in
  Dom_helpers.set_element_class element class_name;
  element

(** [panel_content ()] returns the shared dashboard panel content element. *)
let panel_content () = Dom_helpers.get_element "panel-content"

(** [clear_panel ()] removes all content from the shared dashboard panel. *)
let clear_panel () = Dom_helpers.clear "panel-content"
