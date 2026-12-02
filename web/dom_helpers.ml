open Js_of_ocaml

let get_element id = Dom_html.getElementById id

let set_text id text =
  let element = get_element id in
  element##.textContent := Js.some (Js.string text)

let clear id = set_text id ""

let show id =
  let element = get_element id in
  element##removeAttribute (Js.string "hidden")

let hide id =
  let element = get_element id in
  element##setAttribute (Js.string "hidden") (Js.string "")

let on_click id action =
  let element = get_element id in
  element##.onclick :=
    Dom_html.handler (fun _ ->
        action ();
        Js._false)
