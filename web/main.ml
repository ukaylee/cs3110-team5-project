open Trip_tab

(** [main ()] sets up the dashboard and shows the start screen. *)
let main () =
  Dashboard.init ();
  Start.init ()

let () = main ()
