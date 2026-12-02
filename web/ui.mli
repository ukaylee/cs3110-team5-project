(* Create reusable UI components *)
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

val dropdown :
  (string * string) list -> Dom_html.selectElement Js.t
(** [dropdown options] creates a dropdown containing
    [options], where each pair consists of an internal
    value and a displayed label, respectively. *)

val dropdown_value : Dom_html.selectElement Js.t -> string
(** [dropdown_value select] returns the currently selected
    value of [select] as an OCaml string. *)

val field :
  label:string ->
  #Dom_html.element Js.t ->
  Dom_html.divElement Js.t
(** [field ~label element] creates a labeled form field
    containing [element] using the shared form-field style. *)

val checkbox :
  ?checked:bool -> unit -> Dom_html.inputElement Js.t
(** [checkbox ~checked ()] creates a checkbox with the
    specified initial checked state, defaulting to false. *)

val radio :
  name:string ->
  value:string ->
  ?checked:bool ->
  unit ->
  Dom_html.inputElement Js.t
(** [radio ~name ~value ~checked ()] creates a radio button
    belonging to the group [name] with the specified [value]
    and initial checked state. *)

val is_checked : Dom_html.inputElement Js.t -> bool
(** [is_checked input] returns whether [input] is checked. *)

val labeled_option :
  class_name:string ->
  label:string ->
  Dom_html.inputElement Js.t ->
  Dom_html.labelElement Js.t
(** [labeled_option ~class_name ~label input] creates a
    labeled checkbox or radio option using [class_name]. *)

val on_click :
  #Dom_html.element Js.t -> (unit -> unit) -> unit
(** [on_click element action] registers [action] to execute
    when [element] is clicked, without preventing the element's
    default browser behavior. *)

val error_message : string -> Dom_html.divElement Js.t
(** [error_message text] creates a styled error message
    displaying [text]. *)

val notice : string -> Dom_html.divElement Js.t
(** [notice text] creates a styled informational notice
    displaying [text]. *)

val help_text : string -> Dom_html.divElement Js.t
(** [help_text text] creates styled supplementary text
    displaying [text]. *)

val container :
  ?class_name:string -> unit -> Dom_html.divElement Js.t
(** [container ~class_name ()] creates an empty div
    with the specified CSS classes. *)

val panel_content : unit -> Dom_html.element Js.t
(** [panel_content ()] returns the dashboard's shared
    panel content element. *)

val clear_panel : unit -> unit
(** [clear_panel ()] removes all content from the
    dashboard's shared panel content element. *)