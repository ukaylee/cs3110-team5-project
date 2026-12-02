(* every panel must have a render function!! *)
module type S = sig
  val render : refresh:(unit -> unit) -> unit
end

(* other rules:

   Every panel renders inside the panel-content element.

   Dashboard handles the panel title and navigation highlighting.

   Dashboard clears the previous panel's content before rendering a new one.

   Panels access and modify trip data through Web_session.

   Panels use the shared CSS classes and DOM helpers whenever possible. (there's
   also some resources in ui.mli!)*)
