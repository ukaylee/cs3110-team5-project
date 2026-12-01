open Js_of_ocaml

let main () =
  let title = Dom_html.getElementById "title" in
  title##.textContent := Js.some (Js.string "Trip Tab")

let () = main ()
