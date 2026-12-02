(* Render the dashboard and coordinate panels *)
val select_panel : Navigation.panel -> unit
(** Selects a dashboard panel and updates its display. *)

val init : unit -> unit
(** Registers the dashboard navigation event handlers. *)

val refresh : unit -> unit
(** Refreshes the trip name and summary statistics using
    the current session. *)