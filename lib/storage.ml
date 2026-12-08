(* custom operator to chain steps that can fail *)
let ( let* ) = Result.bind

(* ---------- saving ---------- *)

(** [bad_text s] is [true] iff [s] contains a newline or ['|'], which would make
    a line ambiguous. This tells us whether [s] can't be written into a save
    file as free text. *)
let bad_text s = String.contains s '\n' || String.contains s '|'

(** [bad_name s] is [true] iff [bad_text s] is true, or if [s] contains either
    [','] or ['=']. This tells us whether [s] can't be saved as a traveler's
    name. *)
let bad_name s = bad_text s || String.contains s ',' || String.contains s '='

(** [check label bad s] verifies whether the string [s] can be saved before
    anything is written, or if it is unsafe and should be refused. *)
let check label bad s =
  if bad s then
    Error
      (Printf.sprintf
         "cannot save %s %S: it contains a newline, '|', ',' or '=' that the \
          file format reserves"
         label s)
  else Ok ()

let to_string t =
  let problems =
    List.concat
      [
        [ check "the trip name" bad_text (Trip.name t) ];
        List.map (check "traveler" bad_name) (Trip.travelers t);
        List.map
          (fun e -> check "description" bad_text (Expense.description e))
          (Trip.expenses t);
        List.map
          (fun p -> check "description" bad_text (Payment.description p))
          (Trip.payments t);
      ]
  in
  match
    List.find_map
      (function
        | Error m -> Some m
        | Ok () -> None)
      problems
  with
  | Some msg -> Error msg
  | None ->
      let travelers = List.map (fun p -> "traveler " ^ p) (Trip.travelers t) in
      let mode_text = function
        | Budget.Soft -> "soft"
        | Budget.Hard -> "hard"
      in
      let budgets =
        List.map
          (fun (category, limit) ->
            Printf.sprintf "budget category|%s|%d|%s"
              (Types.category_to_string category)
              (Money.to_cents limit.Budget.amount)
              (mode_text limit.Budget.mode))
          (Budget.category_limits (Trip.budget_state t))
        @ List.map
            (fun (person, limit) ->
              Printf.sprintf "budget person|%s|%d|%s" person
                (Money.to_cents limit.Budget.amount)
                (mode_text limit.Budget.mode))
            (Budget.person_limits (Trip.budget_state t))
      in
      let expense e =
        let shares =
          Expense.shares e
          |> List.map (fun (p, m) ->
              Printf.sprintf "%s=%d" p (Money.to_cents m))
          |> String.concat ","
        in
        Printf.sprintf "expense %d|%s|%s|%d|%s|%s" (Expense.id e)
          (Expense.payer e)
          (Types.category_to_string (Expense.category e))
          (Money.to_cents (Expense.total e))
          (Expense.description e) shares
      in
      let payment p =
        Printf.sprintf "payment %d|%s|%s|%d|%s" (Payment.id p) (Payment.payer p)
          (Payment.payee p)
          (Money.to_cents (Payment.amount p))
          (Payment.description p)
      in
      let lines =
        List.concat
          [
            [ "triptab 1"; "trip " ^ Trip.name t ];
            travelers;
            budgets;
            List.map expense (Trip.expenses t);
            List.map payment (Trip.payments t);
          ]
      in
      Ok (String.concat "\n" lines ^ "\n")
(* ---------- loading ---------- *)

let is_digit c = c >= '0' && c <= '9'

(** [parse_cents s] is the nonnegative integer written in [s], if [s] is nothing
    but digits. *)
let parse_cents s =
  if s <> "" && String.for_all is_digit s then int_of_string_opt s else None

(** [map_result f xs] applies [f] to every element of [xs] and returns all the
    results, or the first error if any element fails. *)
let rec map_result f = function
  | [] -> Ok []
  | x :: rest ->
      let* y = f x in
      let* ys = map_result f rest in
      Ok (y :: ys)

(** [split_keyword line] is the first word of [line] and everything after the
    first space. *)
let split_keyword line =
  match String.index_opt line ' ' with
  | None -> (line, "")
  | Some i ->
      (String.sub line 0 i, String.sub line (i + 1) (String.length line - i - 1))

(** [parse_mode s] is [Ok Budget.Soft] if [s] is ["soft"], [Ok Budget.Hard] if
    [s] is ["hard"], and [Error msg] otherwise. *)
let parse_mode = function
  | "soft" -> Ok Budget.Soft
  | "hard" -> Ok Budget.Hard
  | text -> Error (Printf.sprintf "unknown budget mode %s" text)

(** [parse_budget trip rest] restores one saved category or person budget onto
    [trip]. Returns an error if the line is malformed or the budget is refused.
*)
let parse_budget trip rest =
  match String.split_on_char '|' rest with
  | [ "category"; category_text; amount_text; mode_text ] ->
      let* category =
        Option.to_result
          ~none:(Printf.sprintf "unknown category %S" category_text)
          (Types.category_of_string category_text)
      in
      let* cents =
        Option.to_result
          ~none:(Printf.sprintf "bad budget amount %S" amount_text)
          (parse_cents amount_text)
      in
      let* mode = parse_mode mode_text in
      Trip.set_category_budget trip category (Money.of_cents cents) mode
  | [ "person"; person; amount_text; mode_text ] ->
      let* cents =
        Option.to_result
          ~none:(Printf.sprintf "bad budget amount %S" amount_text)
          (parse_cents amount_text)
      in
      let* mode = parse_mode mode_text in
      Trip.set_person_budget trip person (Money.of_cents cents) mode
  | _ ->
      Error
        "expected: budget category|CATEGORY|CENTS|MODE or budget \
         person|NAME|CENTS|MODE"

(** [parse_share s] reads one entry of a share list and returns the person and
    the amount they owe. *)
let parse_share s =
  match String.split_on_char '=' s with
  | [ person; amount ] -> (
      match parse_cents amount with
      | Some n -> Ok (person, Money.of_cents n)
      | None -> Error (Printf.sprintf "bad share amount %S" amount))
  | _ -> Error (Printf.sprintf "bad share %S (expected person=cents)" s)

(** [parse_expense trip rest] restores one saved expense onto [trip], keeping
    its original id. Returns an error if the line is malformed or the expense is
    invalid. *)
let parse_expense trip rest =
  match String.split_on_char '|' rest with
  | [ f_id; payer; f_category; f_total; description; f_shares ] ->
      let* id =
        Option.to_result
          ~none:(Printf.sprintf "bad expense id %S" f_id)
          (parse_cents f_id)
      in
      let* category =
        Option.to_result
          ~none:(Printf.sprintf "unknown category %S" f_category)
          (Types.category_of_string f_category)
      in
      let* total =
        Option.to_result
          ~none:(Printf.sprintf "bad total %S" f_total)
          (parse_cents f_total)
      in
      let* shares =
        if f_shares = "" then Ok []
        else map_result parse_share (String.split_on_char ',' f_shares)
      in
      let* e =
        Expense.make ~id ~description ~payer ~category
          ~total:(Money.of_cents total) ~shares
      in
      Trip.add_expense trip e
  | fields ->
      Error
        (Printf.sprintf "expected 6 fields separated by '|' but found %d"
           (List.length fields))

(** [parse_payment trip rest] restores one saved repayment onto [trip], keeping
    its original id. Returns an error if the line is malformed or the payment is
    invalid. *)
let parse_payment trip rest =
  match String.split_on_char '|' rest with
  | [ f_id; payer; payee; f_amount; description ] ->
      let* id =
        Option.to_result
          ~none:(Printf.sprintf "bad payment id %S" f_id)
          (parse_cents f_id)
      in
      let* amount =
        Option.to_result
          ~none:(Printf.sprintf "bad amount %S" f_amount)
          (parse_cents f_amount)
      in
      let* p =
        Payment.make ~id ~payer ~payee ~amount:(Money.of_cents amount)
          ~description
      in
      Trip.add_payment trip p
  | fields ->
      Error
        (Printf.sprintf "expected 5 fields separated by '|' but found %d"
           (List.length fields))

(* Section order in the file: travelers (0), budgets (1), expenses (2), payment
   (2). A line may not go back to an earlier section. *)
let parse_line trip phase line =
  let keyword, rest = split_keyword line in
  let in_section n =
    if phase > n then Error "lines are out of order" else Ok ()
  in
  match keyword with
  | "trip" -> Error "only one trip line is allowed, right after the header"
  | "traveler" ->
      let* () = in_section 0 in
      let* trip = Trip.add_traveler trip rest in
      Ok (trip, 0)
  | "budget" ->
      let* () = in_section 1 in
      let* trip = parse_budget trip rest in
      Ok (trip, 1)
  | "expense" ->
      let* trip = parse_expense trip rest in
      Ok (trip, 2)
  | "payment" ->
      let* trip = parse_payment trip rest in
      Ok (trip, 2)
  | other -> Error (Printf.sprintf "unknown line type %S" other)

(** [strip_cr l] removes a trailing ['\r'] from [l], so files with Windows line
    endings still load. *)
let strip_cr l =
  let n = String.length l in
  if n > 0 && l.[n - 1] = '\r' then String.sub l 0 (n - 1) else l

let of_string s =
  let lines =
    String.split_on_char '\n' s
    |> List.mapi (fun i l -> (i + 1, strip_cr l))
    |> List.filter (fun (_, l) -> String.trim l <> "")
  in
  let at n msg = Error (Printf.sprintf "line %d: %s" n msg) in
  let rec go trip phase = function
    | [] -> Ok trip
    | (n, line) :: rest -> (
        match parse_line trip phase line with
        | Error msg -> at n msg
        | Ok (trip, phase) -> go trip phase rest)
  in
  match lines with
  | [] -> Error "the file is empty"
  | (n, header) :: _ when header <> "triptab 1" ->
      at n "expected the header \"triptab 1\""
  | [ _ ] -> Error "the file has a header but no trip line"
  | _ :: (n, trip_line) :: rest -> (
      match split_keyword trip_line with
      | "trip", name -> go (Trip.create ~name) 0 rest
      | _ -> at n "expected a line of the form \"trip NAME\"")

(* ---------- files ---------- *)

let save t path =
  match to_string t with
  | Error msg -> Error msg
  | Ok text -> (
      try
        Out_channel.with_open_text path (fun channel ->
            output_string channel text);
        Ok ()
      with Sys_error msg -> Error msg)

let load path =
  match In_channel.with_open_text path In_channel.input_all with
  | text -> of_string text
  | exception Sys_error msg -> Error msg
