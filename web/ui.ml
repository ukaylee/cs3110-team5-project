open Js_of_ocaml

let text_input ?(placeholder = "") () =
  let input = Dom_html.createInput Dom_html.document in
  input##setAttribute (Js.string "type") (Js.string "text");
  input##.placeholder := Js.string placeholder;
  input

let number_input ?(placeholder = "") () =
  let input = Dom_html.createInput Dom_html.document in
  input##setAttribute (Js.string "type") (Js.string "number");
  input##.placeholder := Js.string placeholder;
  input##setAttribute (Js.string "step") (Js.string "0.01");
  input##setAttribute (Js.string "min") (Js.string "0");
  input

let button ?(class_name = "") text =
  let button = Dom_html.createButton Dom_html.document in
  button##setAttribute (Js.string "type") (Js.string "button");
  Dom_helpers.set_element_text button text;
  Dom_helpers.set_element_class button class_name;
  button

let input_value (input : Dom_html.inputElement Js.t) =
  Js.to_string input##.value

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

let dropdown_value (select : Dom_html.selectElement Js.t) =
  Js.to_string select##.value

(* labelled form fields *)
let field ~label element =
  let container = Dom_html.createDiv Dom_html.document in
  let label_element = Dom_html.createLabel Dom_html.document in
  Dom_helpers.set_element_class container "form-field";
  Dom_helpers.set_element_text label_element label;
  Dom_helpers.append label_element element;
  Dom_helpers.append container label_element;
  container

let checkbox ?(checked = false) () =
  let input = Dom_html.createInput Dom_html.document in
  input##setAttribute (Js.string "type") (Js.string "checkbox");
  input##.checked := Js.bool checked;
  input

let radio ~name ~value ?(checked = false) () =
  let input = Dom_html.createInput Dom_html.document in
  input##setAttribute (Js.string "type") (Js.string "radio");
  input##setAttribute (Js.string "name") (Js.string name);
  input##.value := Js.string value;
  input##.checked := Js.bool checked;
  input

let is_checked (input : Dom_html.inputElement Js.t) = Js.to_bool input##.checked

let labeled_option ~class_name ~label input =
  let container = Dom_html.createLabel Dom_html.document in
  let text = Dom_html.createSpan Dom_html.document in
  Dom_helpers.set_element_class container class_name;
  Dom_helpers.set_element_text text label;
  Dom_helpers.append container input;
  Dom_helpers.append container text;
  container

let on_click element action =
  element##.onclick :=
    Dom_html.handler (fun _ ->
        action ();
        Js._true)

let message ~class_name text =
  let element = Dom_html.createDiv Dom_html.document in
  Dom_helpers.set_element_class element class_name;
  Dom_helpers.set_element_text element text;
  element

let error_message text = message ~class_name:"error-message" text
let success_message text = message ~class_name:"success-message" text
let notice text = message ~class_name:"notice" text
let help_text text = message ~class_name:"help-text" text

let container ?(class_name = "") () =
  let element = Dom_html.createDiv Dom_html.document in
  Dom_helpers.set_element_class element class_name;
  element

let panel_content () = Dom_helpers.get_element "panel-content"
let clear_panel () = Dom_helpers.clear "panel-content"
