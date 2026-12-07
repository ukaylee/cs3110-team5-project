open Trip_tab

(** The web application's current session, initialized with a new trip. *)
let current = ref (Session.create (Trip.create ~name:"My Trip"))

(** [get ()] returns the current session. *)
let get () = !current

(** [trip ()] returns the trip in the current session. *)
let trip () = Session.trip !current

(** [set session] replaces the current session with [session]. *)
let set session = current := session

(** [update operation] applies [operation] to the current session and stores
    its result on success. On error, leaves the current session unchanged. *)
let update operation =
  match operation !current with
  | Ok session ->
      current := session;
      Ok ()
  | Error msg -> Error msg
