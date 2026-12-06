(** Helpers for creating and interacting with reusable UI components. *)

open Js_of_ocaml

val text_input : ?placeholder:string -> unit -> Dom_html.inputElement Js.t
(** [text_input ~placeholder ()] creates a text input displaying [placeholder]
    when empty. The placeholder defaults to an empty string. *)

val number_input : ?placeholder:string -> unit -> Dom_html.inputElement Js.t
(** [number_input ~placeholder ()] creates a numeric input displaying
    [placeholder] when empty, with a minimum value of zero and a step of 0.01.
    The placeholder defaults to an empty string. Input values must still be
    validated separately. *)

val button : ?class_name:string -> string -> Dom_html.buttonElement Js.t
(** [button ~class_name text] creates a button displaying [text] with the CSS
    classes specified by [class_name]. The class name defaults to an empty
    string. The button does not automatically submit a form. *)

val input_value : Dom_html.inputElement Js.t -> string
(** [input_value input] returns the current value of [input] as an OCaml string.
*)

val dropdown : (string * string) list -> Dom_html.selectElement Js.t
(** [dropdown options] creates a dropdown containing [options], where each pair
    consists of an internal value and a displayed label, respectively. *)

val dropdown_value : Dom_html.selectElement Js.t -> string
(** [dropdown_value select] returns the currently selected value of [select] as
    an OCaml string. *)

val field : label:string -> #Dom_html.element Js.t -> Dom_html.divElement Js.t
(** [field ~label element] creates a form field containing [element] with the
    displayed label [label], using the shared form-field CSS class. *)

val checkbox : ?checked:bool -> unit -> Dom_html.inputElement Js.t
(** [checkbox ~checked ()] creates a checkbox with initial checked state
    [checked], defaulting to [false]. *)

val radio :
  name:string ->
  value:string ->
  ?checked:bool ->
  unit ->
  Dom_html.inputElement Js.t
(** [radio ~name ~value ~checked ()] creates a radio button belonging to the
    group [name], with value [value] and initial checked state [checked]. The
    checked state defaults to [false]. Radio buttons belonging to the same group
    are mutually exclusive. *)

val is_checked : Dom_html.inputElement Js.t -> bool
(** [is_checked input] returns whether the checkbox or radio button [input] is
    checked. *)

val labeled_option :
  class_name:string ->
  label:string ->
  Dom_html.inputElement Js.t ->
  Dom_html.labelElement Js.t
(** [labeled_option ~class_name ~label input] creates a labeled checkbox or
    radio option containing [input], displaying [label], and using the CSS
    classes specified by [class_name]. *)

val on_click : #Dom_html.element Js.t -> (unit -> unit) -> unit
(** [on_click element action] registers [action] to execute when [element] is
    clicked, without preventing its default browser behavior. *)

val error_message : string -> Dom_html.divElement Js.t
(** [error_message text] creates a styled error message displaying [text]. *)

val success_message : string -> Dom_html.divElement Js.t
(** [success_message text] creates a styled operation success message displaying
    [text]. *)

val notice : string -> Dom_html.divElement Js.t
(** [notice text] creates a styled informational notice displaying [text]. *)

val help_text : string -> Dom_html.divElement Js.t
(** [help_text text] creates styled supplementary text displaying [text]. *)

val container : ?class_name:string -> unit -> Dom_html.divElement Js.t
(** [container ~class_name ()] creates an empty div with the CSS classes
    specified by [class_name]. The class name defaults to an empty string. *)

val panel_content : unit -> Dom_html.element Js.t
(** [panel_content ()] returns the dashboard's shared panel content element. *)

val clear_panel : unit -> unit
(** [clear_panel ()] removes all content from the dashboard's shared panel
    content element. Each panel should call this at the beginning of its render
    function. *)
