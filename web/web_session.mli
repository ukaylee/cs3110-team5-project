(* Manage trip state *)
open Trip_tab

val get : unit -> Session.t
(** Returns the current session. *)

val trip : unit -> Trip.t
(** Returns the trip stored in the current session. *)

val set : Session.t -> unit
(** Replaces the current session. *)

val update : (Session.t -> (Session.t, string) result) -> (unit, string) result
(** Applies an operation to the current session, updating it only on success. *)