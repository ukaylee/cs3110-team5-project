open Trip_tab
open Js_of_ocaml

let category_label = function
  | Types.Travel -> "Travel"
  | Types.Lodging -> "Lodging"
  | Types.Dining -> "Dining"
  | Types.Shopping -> "Shopping"
  | Types.Other -> "Other"

let category_options =
  List.map
    (fun c -> (Types.category_to_string c, category_label c))
    Types.all_categories

let option_label expense =
  Printf.sprintf "#%d %s — $%s" (Expense.id expense)
    (Expense.description expense)
    (Money.to_string (Expense.total expense))

(** [collect results] is [Ok values] if every element of [results] is [Ok v], in
    order, and otherwise the first [Error msg] encountered. *)
let rec collect = function
  | [] -> Ok []
  | Error msg :: _ -> Error msg
  | Ok value :: rest -> (
      match collect rest with
      | Ok values -> Ok (value :: values)
      | Error msg -> Error msg)

let equal_shares total participants =
  if participants = [] then
    Error "Select at least one traveler to split this expense with."
  else
    let amounts = Money.split_evenly total (List.length participants) in
    Ok (List.combine participants amounts)

let exact_shares total entries =
  let parsed =
    List.filter_map
      (fun (person, raw) ->
        let raw = String.trim raw in
        if raw = "" then None
        else
          match Money.of_string raw with
          | Some amount -> Some (Ok (person, amount))
          | None ->
              Some (Error (Printf.sprintf "Invalid amount for %s." person)))
      entries
  in
  match collect parsed with
  | Error msg -> Error msg
  | Ok [] -> Error "Enter at least one exact share."
  | Ok shares ->
      let sum = Money.sum (List.map snd shares) in
      if Money.equal sum total then Ok shares
      else
        Error
          (Printf.sprintf "Exact shares add up to $%s but the total is $%s."
             (Money.to_string sum) (Money.to_string total))

(** [set_section_enabled section inputs enabled] sets every input in [inputs] to
    enabled when [enabled] is true and disabled otherwise. It removes the
    ["disabled-section"] class from [section] when [enabled] and adds it
    otherwise. *)
let set_section_enabled section inputs enabled =
  List.iter (fun input -> input##.disabled := Js.bool (not enabled)) inputs;
  if enabled then section##.classList##remove (Js.string "disabled-section")
  else section##.classList##add (Js.string "disabled-section")

let wire_split_toggle ~equal_radio ~exact_radio ~equal_section ~equal_inputs
    ~exact_section ~exact_inputs =
  (* [sync ()] makes both sections match whichever radio is checked now. *)
  let sync () =
    let exact = Ui.is_checked exact_radio in
    set_section_enabled equal_section equal_inputs (not exact);
    set_section_enabled exact_section exact_inputs exact
  in
  let on_change radio =
    radio##.onchange :=
      Dom_html.handler (fun _ ->
          sync ();
          Js._true)
  in
  on_change equal_radio;
  on_change exact_radio;
  sync ()
