(** Helpers shared by the Add, Edit, and Delete expense panels and the expense
    list: display labels, share calculation, and enabling or disabling the
    equal-split and exact-split sections of the form. *)

open Trip_tab
open Js_of_ocaml

val category_label : Types.category -> string
(** [category_label c] is the capitalized display name of [c], e.g. ["Dining"].
    {!Types.category_to_string} is lowercase, which suits [Storage] but not a UI
    label. *)

val category_options : (string * string) list
(** [category_options] is the [(value, label)] list for a category dropdown: one
    entry per element of [Types.all_categories], in that order, with value
    [Types.category_to_string c] and label [category_label c]. *)

val option_label : Expense.t -> string
(** [option_label e] is the dropdown text for [e], e.g.
    ["#3 Souvenirs — $15.00"]. *)

val equal_shares :
  Money.t -> Types.person list -> ((Types.person * Money.t) list, string) result
(** [equal_shares total people] is [Ok shares], pairing each person in [people]
    (in order) with their part of [total] as split by [Money.split_evenly]. It
    is [Error msg] if [people] is empty. *)

val exact_shares :
  Money.t ->
  (Types.person * string) list ->
  ((Types.person * Money.t) list, string) result
(** [exact_shares total entries] reads [entries] as [(person, raw)] pairs, where
    [raw] is the text the user typed for that person. A blank [raw] (after
    trimming) means that person has no share. The result is [Ok shares], in
    order, if every non-blank [raw] is a valid amount, at least one is
    non-blank, and the amounts sum to exactly [total]. Otherwise it is
    [Error msg] describing the first problem. *)

val wire_split_toggle :
  equal_radio:Dom_html.inputElement Js.t ->
  exact_radio:Dom_html.inputElement Js.t ->
  equal_section:Dom_html.divElement Js.t ->
  equal_inputs:Dom_html.inputElement Js.t list ->
  exact_section:Dom_html.divElement Js.t ->
  exact_inputs:Dom_html.inputElement Js.t list ->
  unit
(** [wire_split_toggle ~equal_radio ~exact_radio ~equal_section ~equal_inputs
     ~exact_section ~exact_inputs] keeps the two split sections consistent with
    the selected radio button. While [exact_radio] is checked, [exact_inputs]
    are enabled and [equal_inputs] are disabled, and the ["disabled-section"]
    class goes on [equal_section]. Otherwise the reverse holds. It applies this
    state immediately and again whenever either radio button changes. *)
