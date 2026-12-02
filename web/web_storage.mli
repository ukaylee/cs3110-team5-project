(** Browser-based saving and loading of trips. *)

open Trip_tab

val save : Trip.t -> (unit, string) result
(** [save trip] initiates a download of the serialized trip.
    Returns an error if serialization fails. *)

val load : ((Trip.t, string) result -> unit) -> unit
(** [load callback] opens a file picker and passes the result
    of reading and parsing the selected file to [callback]. *)