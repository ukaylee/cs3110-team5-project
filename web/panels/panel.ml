(* every panel must have a render function!! *)
module type S = sig
  val render : refresh:(unit -> unit) -> unit
end

(* Panel rules:

   Every panel renders inside the panel-content element.

   Each panel is responsible for clearing its own content by calling
   Ui.clear_panel () at the beginning of its render function.

   Dashboard handles the panel title and navigation highlighting. Individual
   panels should not modify these.

   Panels access and modify trip data through Web_session.

   Panels call refresh () after successfully modifying trip data to keep the
   dashboard summary up to date.

   Panels may call their own render function again to display updated data or
   reset their content.

   Panels should handle validation and display error messages within their own
   content area.

   Panels should use the shared UI components, CSS classes, and DOM helpers
   whenever possible.

   Refer to ui.mli, dom_helpers.mli, example_panel.ml, and web/README.md for
   available resources and usage examples. *)
