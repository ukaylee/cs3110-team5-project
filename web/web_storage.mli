(** Browser-based saving and loading of trips. *)

open Trip_tab

val save : Trip.t -> (unit, string) result
(** [save trip] initiates a download of the serialized trip. Returns an error if
    serialization fails. *)

val load : ((Trip.t, string) result -> unit) -> unit
(** [load callback] opens a file picker and asynchronously reads and parses the
    selected file. Passes the resulting trip or an error message to [callback].
    If no file is selected, [callback] is not called. *)
