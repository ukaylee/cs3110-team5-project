open Js_of_ocaml

val text_input :
  ?placeholder:string -> unit -> Dom_html.inputElement Js.t
(** [text_input ~placeholder ()] creates a text input
    displaying [placeholder] when empty. *)

val number_input :
  ?placeholder:string -> unit -> Dom_html.inputElement Js.t
(** [number_input ~placeholder ()] creates a numeric input
    with a minimum value of zero and a step of 0.01. *)

val button :
  ?class_name:string -> string -> Dom_html.buttonElement Js.t
(** [button ~class_name text] creates a button displaying
    [text] with the CSS classes specified by [class_name].
    The button does not automatically submit a form. *)

val input_value : Dom_html.inputElement Js.t -> string
(** [input_value input] returns the current value of
    [input] as an OCaml string. *)