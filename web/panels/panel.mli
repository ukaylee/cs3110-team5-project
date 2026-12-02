(* 	Define the shared panel signature *)
module type S = sig
  val render : refresh:(unit -> unit) -> unit
  (** [render ~refresh] renders the panel inside the
      [panel-content] element. Calls [refresh ()] after
      successfully modifying the session. *)
end