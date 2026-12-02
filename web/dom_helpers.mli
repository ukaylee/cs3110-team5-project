open Js_of_ocaml

val get_element : string -> Dom_html.element Js.t
(** Retrieves an HTML element by its ID. *)

val set_text : string -> string -> unit
(** Sets the text content of an element. *)

val clear : string -> unit
(** Clears the content of an element. *)

val show : string -> unit
(** Makes an element visible. *)

val hide : string -> unit
(** Hides an element. *)

val on_click : string -> (unit -> unit) -> unit
(** Registers a click handler for an element. *)