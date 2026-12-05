(** Manages the current trip and session state of the web application. *)

open Trip_tab

val get : unit -> Session.t
(** [get ()] returns the current session. *)

val trip : unit -> Trip.t
(** [trip ()] returns the trip stored in the current session. *)

val set : Session.t -> unit
(** [set session] replaces the current session with [session]. *)

val update : (Session.t -> (Session.t, string) result) -> (unit, string) result
(** [update operation] applies [operation] to the current session. Returns
    [Ok ()] and replaces the current session with the updated session if the
    operation succeeds. Returns [Error msg] and leaves the current session
    unchanged if the operation fails. *)
