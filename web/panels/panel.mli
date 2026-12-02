(** Shared interface for dashboard panels.

    Every panel renders inside the panel-content element and is
    responsible for clearing its existing content before rendering.
    Dashboard handles the panel title and navigation highlighting. *)
module type S = sig
  val render : refresh:(unit -> unit) -> unit
  (** [render ~refresh] renders the panel inside the
      [panel-content] element. Calls [refresh ()] after
      successfully modifying the session. *)
end