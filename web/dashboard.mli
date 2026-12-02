(** Renders the dashboard and coordinates panel navigation, summary statistics,
    and trip save/load interactions. *)
    
val select_panel : Navigation.panel -> unit
(** [select_panel panel] selects [panel], updates the navigation
    highlighting and panel title, and renders the selected panel. *)

val init : unit -> unit
(** [init ()] registers the click event handlers for dashboard
    navigation and trip save/load buttons. *)

val refresh : unit -> unit
(** [refresh ()] updates the trip name and summary statistics using
    the current session. Panels should call this after successfully
    modifying trip data. *)