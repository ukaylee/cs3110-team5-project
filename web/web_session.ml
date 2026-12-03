open Trip_tab

let current = ref (Session.create (Trip.create ~name:"My Trip"))
let get () = !current
let trip () = Session.trip !current
let set session = current := session

let update operation =
  match operation !current with
  | Ok session ->
      current := session;
      Ok ()
  | Error msg -> Error msg
