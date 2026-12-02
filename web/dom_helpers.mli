(* Find, modify, show, and hide DOM elements *)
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
(** [on_click id action] registers [action] to execute when
    the element with HTML ID [id] is clicked, without preventing
    its default browser behavior. *)

val add_class : string -> string -> unit
(** [add_class id class_name] adds the CSS class [class_name]
    to the element with ID [id]. *)

val remove_class : string -> string -> unit
(** [remove_class id class_name] removes the CSS class [class_name]
    from the element with ID [id]. *)

val append :
  #Js_of_ocaml.Dom.node Js_of_ocaml.Js.t ->
  #Js_of_ocaml.Dom.node Js_of_ocaml.Js.t ->
  unit
(** [append parent child] appends [child] as the last child
    of [parent] in the DOM. *)

val set_element_text :
  #Js_of_ocaml.Dom_html.element Js_of_ocaml.Js.t ->
  string ->
  unit
(** [set_element_text element text] replaces the contents
    of [element] with [text]. *)

val set_element_class :
  #Js_of_ocaml.Dom_html.element Js_of_ocaml.Js.t ->
  string ->
  unit
(** [set_element_class element class_name] replaces all
    existing CSS classes of [element] with [class_name]. *)