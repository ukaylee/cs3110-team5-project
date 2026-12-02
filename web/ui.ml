(* Create reusable UI components *)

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
