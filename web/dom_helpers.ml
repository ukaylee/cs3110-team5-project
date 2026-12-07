open Js_of_ocaml

(** [get_element id] retrieves the HTML element with ID [id]. *)
let get_element id = Dom_html.getElementById id

(** [set_text id text] replaces the text content of the element with ID [id]. *)
let set_text id text =
  let element = get_element id in
  element##.textContent := Js.some (Js.string text)

(** [clear id] removes the text content of the element with ID [id]. *)
let clear id = set_text id ""

(** [show id] removes the hidden attribute from the element with ID [id]. *)
let show id =
  let element = get_element id in
  element##removeAttribute (Js.string "hidden")

(** [hide id] hides the element with ID [id] by setting its hidden attribute. *)
let hide id =
  let element = get_element id in
  element##setAttribute (Js.string "hidden") (Js.string "")

(** [on_click id action] registers [action] as a click handler for [id]. *)
let on_click id action =
  let element = get_element id in
  element##.onclick :=
    Dom_html.handler (fun _ ->
        action ();
        Js._true)

(** [add_class id class_name] adds a CSS class to the element with ID [id]. *)
let add_class id class_name =
  let element = get_element id in
  element##.classList##add (Js.string class_name)

(** [remove_class id class_name] removes a CSS class from the element with ID
    [id]. *)
let remove_class id class_name =
  let element = get_element id in
  element##.classList##remove (Js.string class_name)

(** [append parent child] appends [child] to [parent] in the DOM. *)
let append parent child = Dom.appendChild parent child

(** [set_element_text element text] replaces [element]'s text content with
    [text]. *)
let set_element_text element text =
  element##.textContent := Js.some (Js.string text)

(** [set_element_class element class_name] replaces [element]'s CSS class name. *)
let set_element_class element class_name =
  element##.className := Js.string class_name
