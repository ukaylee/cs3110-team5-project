open Trip_tab
open Js_of_ocaml

(** Opens a file picker, reads the selected save file asynchronously, and
    invokes [callback] with the parsed trip or an error. Does nothing if no file
    is selected. *)
let load callback =
  let input = Dom_html.createInput Dom_html.document in
  input##setAttribute (Js.string "type") (Js.string "file");

  (* Wait for the user to select a file *)
  input##.onchange :=
    Dom_html.handler (fun _ ->
        (* Get the selected file *)
        let files = input##.files in
        Js.Opt.iter
          (files##item 0)
          (fun file ->
            (* Read the file asynchronously *)
            Lwt.async (fun () ->
                Lwt.catch
                  (fun () ->
                    Lwt.map
                      (fun contents ->
                        match Storage.of_string (Js.to_string contents) with
                        | Ok trip -> callback (Ok trip)
                        | Error _ ->
                            callback
                              (Error "Please select a valid Trip Tab save file."))
                      (Js_of_ocaml_lwt.File.readAsText file))
                  (fun _ ->
                    callback
                      (Error
                         "Unable to read the selected file. Please try again.");
                    Lwt.return_unit)));
        Js._true);

  input##click

(** Serializes [trip] and triggers a browser download named after the trip.
    Returns a serialization error without starting a download if serialization
    fails. *)
let save trip =
  match Storage.to_string trip with
  | Error msg -> Error msg
  | Ok contents ->
      (*put the data and then make a link to download it*)
      let blob = File.blob_from_string ~contentType:"text/plain" contents in
      let url = Dom_html.window##._URL##createObjectURL blob in
      let link = Dom_html.createA Dom_html.document in
      link##.href := url;
      link##setAttribute (Js.string "download")
        (Js.string (Trip.name trip ^ ".txt"));

      (*trigger the download*)
      Dom.appendChild Dom_html.document##.body link;
      link##click;

      (*clean up*)
      Dom.removeChild Dom_html.document##.body link;
      Dom_html.window##._URL##revokeObjectURL url;
      Ok ()
