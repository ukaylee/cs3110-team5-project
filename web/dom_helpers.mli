(** Helpers for finding, modifying, and interacting with DOM elements. *)

open Js_of_ocaml

val get_element : string -> Dom_html.element Js.t
(** [get_element id] retrieves the HTML element with ID [id].
    Raises [Not_found] if the element does not exist. *)

val set_text : string -> string -> unit
(** [set_text id text] replaces the text content of the element
    with ID [id] with [text]. *)

val clear : string -> unit
(** [clear id] removes all content from the element with ID [id]. *)

val show : string -> unit
(** [show id] removes the hidden attribute from the element
    with ID [id]. *)

val hide : string -> unit
(** [hide id] adds the hidden attribute to the element
    with ID [id]. *)

val on_click : string -> (unit -> unit) -> unit
(** [on_click id action] registers [action] to execute when
    the element with ID [id] is clicked, without preventing
    its default browser behavior. *)

val add_class : string -> string -> unit
(** [add_class id class_name] adds the CSS class [class_name]
    to the element with ID [id]. *)

val remove_class : string -> string -> unit
(** [remove_class id class_name] removes the CSS class [class_name]
    from the element with ID [id]. *)

val append : #Dom.node Js.t -> #Dom.node Js.t -> unit
(** [append parent child] appends [child] as the last child
    of [parent] in the DOM. *)

val set_element_text : #Dom_html.element Js.t -> string -> unit
(** [set_element_text element text] replaces the text content
    of [element] with [text]. *)

val set_element_class : #Dom_html.element Js.t -> string -> unit
(** [set_element_class element class_name] replaces all
    existing CSS classes of [element] with [class_name]. *)