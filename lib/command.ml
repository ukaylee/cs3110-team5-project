(** Commands entered by the user in the terminal. *)

type split_spec =
  | Equal_all
  | Equal of Types.person list
  | Exact of (Types.person * Money.t) list

type bill_item = {
  name : string;
  price : Money.t;
  participants : Types.person list;
}
(** Parsed item in an itemized bill. *)

type bill = {
  items : bill_item list;
  tax : Money.t;
  tip : Money.t;
}
(** Parsed itemized bill. *)

(** Commands entered by the user in the terminal.

    [Add_traveler person] adds a traveler. [Remove_traveler person] removes a
    traveler. [Add_expense (payer, category, amount, split, description)] adds
    an expense with the specified split.
    [AddBill { payer; category; bill; description }] adds an itemized bill with
    tax, tip, and item-level participants. [Add_payment] adds a payment with an
    optional description. [Edit_expense {...}] edits an existing expense.
    [Edit_payment] edits an existing payment. [Delete_expense id] deletes an
    expense by ID. [Delete_payment id] deletes a payment by ID. [List_expenses]
    lists all expenses. [List_payments] lists all payments. [Balances] displays
    current balances. [Balance_of person] displays one [person]'s net balance.
    [Debts] lists every direct pairwise debt with its reasons. [Settle]
    calculates settlement transactions.
    [Set_category_budget (category, amount, mode)] and
    [Set_person_budget (person, amount, mode)] set category and person budgets
    with a specified mode. [Report] generates a report. [Save] saves the trip.
    [Help] displays command usage. [Quit] exits the program. *)
type t =
  | Add_traveler of Types.person
  | Remove_traveler of Types.person
  | Add_expense of Types.person * Types.category * Money.t * split_spec * string
  | AddBill of {
      payer : Types.person;
      category : Types.category;
      bill : bill;
      description : string;
    }
  | Add_payment of Types.person * Types.person * Money.t * string
  | Edit_expense of {
      id : int;
      payer : Types.person;
      category : Types.category;
      amount : Money.t;
      split : split_spec;
      description : string;
    }
  | Edit_payment of {
      id : int;
      payer : Types.person;
      payee : Types.person;
      amount : Money.t;
      description : string;
    }
  | Delete_expense of int
  | Delete_payment of int
  | List_expenses
  | List_payments
  | Balances
  | Balance_of of Types.person
  | Debts
  | Settle
  | Set_category_budget of Types.category * Money.t * Budget.mode
  | Set_person_budget of Types.person * Money.t * Budget.mode
  | Report
  | Expense_count
  | Total_spending
  | Average_expense
  | Largest_expense
  | Smallest_expense
  | Top_expenses of int
  | Largest_category
  | Save of string option
  | Help
  | Quit

(** Split tokens into the part before and after '|'. *)
let split_at_pipe tokens =
  let rec aux acc = function
    | [] -> Error "Please separate the command fields and description with '|'."
    | "|" :: description ->
        if List.mem "|" description then
          Error "Please use only one '|' separator."
        else Ok (List.rev acc, description)
    | token :: rest -> aux (token :: acc) rest
  in
  aux [] tokens

(** Parse a monetary amount. *)
let parse_money s =
  match Money.of_string s with
  | Some m -> Ok m
  | None -> Error ("Invalid monetary amount: " ^ s)

(** Parse a category. *)
let parse_category s =
  match Types.category_of_string s with
  | Some c -> Ok c
  | None -> Error ("Unknown category: " ^ s)

(** [parse_budget_mode s] returns the budget mode named by [s], or an error if
    [s] does not name a supported mode. *)
let parse_budget_mode s =
  match String.lowercase_ascii s with
  | "soft" -> Ok Budget.Soft
  | "hard" -> Ok Budget.Hard
  | _ -> Error "Budget mode must be soft or hard."

(** Parse an expense ID. *)
let parse_id s =
  try
    let id = int_of_string s in
    if id <= 0 then Error "Expense ID must be positive." else Ok id
  with Failure _ -> Error ("Invalid expense ID: " ^ s)

(** Split a string at its first occurrence of a character. *)
let split_first delimiter s =
  match String.index_opt s delimiter with
  | None -> (s, "")
  | Some i -> (String.sub s 0 i, String.sub s (i + 1) (String.length s - i - 1))

(** Split a string into nonempty words. *)
let clean_words s =
  String.split_on_char ' ' (String.trim s) |> List.filter (fun x -> x <> "")

(** Join words into a string. *)
let join_words = String.concat " "

(** Parse an exact split assignment such as Amy=20.00. *)
let parse_assignment s =
  let person, amount = split_first '=' s in
  if person = "" || amount = "" then
    Error ("Invalid exact split assignment: " ^ s)
  else
    match parse_money amount with
    | Ok money -> Ok (person, money)
    | Error msg -> Error msg

(** Parse a split specification.

    Supported formats: equal all equal Amy Sandy exact Amy=20.00 Sandy=15.00 *)
let parse_split tokens =
  match tokens with
  | "equal" :: "all" :: rest -> Ok (Equal_all, rest)
  | "equal" :: rest ->
      let rec take_people acc = function
        | person :: remaining -> take_people (person :: acc) remaining
        | [] ->
            if acc = [] then
              Error "Please specify at least one traveler for the split."
            else Ok (Equal (List.rev acc), [])
      in
      take_people [] rest
  | "exact" :: rest ->
      let rec take_assignments acc = function
        | assignment :: remaining -> (
            match parse_assignment assignment with
            | Ok value -> take_assignments (value :: acc) remaining
            | Error msg -> Error msg)
        | [] ->
            if acc = [] then Error "Please provide exact split assignments."
            else Ok (Exact (List.rev acc), [])
      in
      take_assignments [] rest
  | _ ->
      Error
        "Expected split format: equal all, equal NAME..., or exact \
         NAME=AMOUNT..."

(** Parse an add-expense command.

    add-expense PAYER CATEGORY AMOUNT SPLIT | DESCRIPTION *)
let parse_add_expense tokens =
  match tokens with
  | payer :: category :: amount :: rest -> (
      match (parse_category category, parse_money amount) with
      | Error msg, _ | _, Error msg -> Error msg
      | Ok category, Ok amount -> (
          match split_at_pipe rest with
          | Error msg -> Error msg
          | Ok (split_tokens, description_words) -> (
              let description = join_words description_words in
              if description = "" then
                Error "Please provide an expense description."
              else
                match parse_split split_tokens with
                | Error msg -> Error msg
                | Ok (split, leftover) ->
                    if leftover <> [] then
                      Error "Unexpected tokens in split specification."
                    else
                      Ok
                        (Add_expense
                           (payer, category, amount, split, description)))))
  | _ -> Error "Usage: add-expense PAYER CATEGORY AMOUNT SPLIT | DESCRIPTION"

(** Parse a bill item.

    Format: ITEM NAME PRICE PERSON1, PERSON2

    The item name can contain multiple words. Participants are separated by
    commas. *)
let parse_bill_item s =
  let words = clean_words s in

  let rec search prefix remaining =
    match remaining with
    | [] -> Error "Missing item price."
    | price_word :: rest -> (
        match parse_money price_word with
        | Error _ -> search (prefix @ [ price_word ]) rest
        | Ok price ->
            let name = join_words prefix in
            let participant_text = join_words rest in

            if name = "" then Error "Please provide an item name."
            else if participant_text = "" then
              Error "Please specify item participants."
            else
              let participants =
                String.split_on_char ',' participant_text
                |> List.map String.trim
              in

              if List.exists (fun p -> p = "") participants then
                Error "Invalid participant list."
              else Ok { name; price; participants })
  in

  search [] words

(** Parse an add-bill command.

    add-bill PAYER CATEGORY tax=X tip=Y | DESCRIPTION | ITEM PRICE PEOPLE | ITEM
    PRICE PEOPLE *)
let parse_add_bill input =
  let sections = String.split_on_char '|' input |> List.map String.trim in

  match sections with
  | header :: description :: item_sections when item_sections <> [] -> (
      match clean_words header with
      | [ "add-bill"; payer; category; tax_arg; tip_arg ] -> (
          let tax_name, tax_amount = split_first '=' tax_arg in
          let tip_name, tip_amount = split_first '=' tip_arg in

          if tax_name <> "tax" || tip_name <> "tip" then
            Error "Expected tax=X and tip=Y."
          else
            match
              ( parse_category category,
                parse_money tax_amount,
                parse_money tip_amount )
            with
            | Error msg, _, _ | _, Error msg, _ | _, _, Error msg -> Error msg
            | Ok category, Ok tax, Ok tip -> (
                let rec parse_items acc = function
                  | [] -> Ok (List.rev acc)
                  | section :: rest -> (
                      match parse_bill_item section with
                      | Error msg -> Error msg
                      | Ok item -> parse_items (item :: acc) rest)
                in

                match parse_items [] item_sections with
                | Error msg -> Error msg
                | Ok items ->
                    if description = "" then
                      Error "Please provide a bill description."
                    else
                      Ok
                        (AddBill
                           {
                             description;
                             payer;
                             category;
                             bill = { items; tax; tip };
                           })))
      | _ ->
          Error
            "Usage: add-bill PAYER CATEGORY tax=X tip=Y | DESCRIPTION | ITEM \
             PRICE PEOPLE")
  | _ ->
      Error
        "Usage: add-bill PAYER CATEGORY tax=X tip=Y | DESCRIPTION | ITEM PRICE \
         PEOPLE"

(** Parse an edit-expense command.

    edit-expense ID PAYER CATEGORY AMOUNT SPLIT | DESCRIPTION *)
let parse_edit_expense tokens =
  match tokens with
  | id :: payer :: category :: amount :: rest -> (
      match (parse_id id, parse_category category, parse_money amount) with
      | Error msg, _, _ | _, Error msg, _ | _, _, Error msg -> Error msg
      | Ok id, Ok category, Ok amount -> (
          match split_at_pipe rest with
          | Error msg -> Error msg
          | Ok (split_tokens, description_words) -> (
              let description = join_words description_words in
              if description = "" then
                Error "Please provide an expense description."
              else
                match parse_split split_tokens with
                | Error msg -> Error msg
                | Ok (split, leftover) ->
                    if leftover <> [] then
                      Error "Unexpected tokens in split specification."
                    else
                      Ok
                        (Edit_expense
                           { id; payer; category; amount; split; description }))
          ))
  | _ ->
      Error "Usage: edit-expense ID PAYER CATEGORY AMOUNT SPLIT | DESCRIPTION"

(** Parse an add-payment command.

    add-payment PAYER PAYEE AMOUNT | DESCRIPTION *)
let parse_add_payment tokens =
  match tokens with
  | payer :: payee :: amount :: rest -> (
      match parse_money amount with
      | Error msg -> Error msg
      | Ok amount -> (
          match rest with
          | [] -> Ok (Add_payment (payer, payee, amount, ""))
          | "|" :: _ -> (
              match split_at_pipe rest with
              | Error msg -> Error msg
              | Ok (_, description_words) ->
                  Ok
                    (Add_payment
                       (payer, payee, amount, join_words description_words)))
          | _ -> Error "Put the optional description after a '|'."))
  | _ -> Error "Usage: add-payment PAYER PAYEE AMOUNT [| DESCRIPTION]"

(** Parse an edit-payment command. The description is optional.

    edit-payment ID PAYER PAYEE AMOUNT | DESCRIPTION *)
let parse_edit_payment tokens =
  match tokens with
  | id :: payer :: payee :: amount :: rest -> (
      match (parse_id id, parse_money amount) with
      | Error msg, _ | _, Error msg -> Error msg
      | Ok id, Ok amount -> (
          match rest with
          | [] ->
              Ok (Edit_payment { id; payer; payee; amount; description = "" })
          | "|" :: _ -> (
              match split_at_pipe rest with
              | Error msg -> Error msg
              | Ok (_, description_words) ->
                  let description = join_words description_words in
                  Ok (Edit_payment { id; payer; payee; amount; description }))
          | _ -> Error "Put the optional description after a '|'."))
  | _ -> Error "Usage: edit-payment ID PAYER PAYEE AMOUNT [| DESCRIPTION]"

(** Parse a single-person balance command. *)
let parse_balance tokens =
  match tokens with
  | [ person ] -> Ok (Balance_of person)
  | _ -> Error "Usage: balance NAME"

(** Parse a terminal command. *)
let parse input =
  let input = String.trim input in
  let tokens = clean_words input in

  match tokens with
  | [] -> Error "Please enter a command."
  | [ "help" ] -> Ok Help
  | [ "quit" ] -> Ok Quit
  | [ "expenses" ] -> Ok List_expenses
  | [ "balances" ] -> Ok Balances
  | "balance" :: rest -> parse_balance rest
  | [ "debts" ] -> Ok Debts
  | [ "settle" ] -> Ok Settle
  | [ "report" ] -> Ok Report
  | [ "expense-count" ] -> Ok Expense_count
  | [ "total-spending" ] -> Ok Total_spending
  | [ "average-expense" ] -> Ok Average_expense
  | [ "largest-expense" ] -> Ok Largest_expense
  | [ "smallest-expense" ] -> Ok Smallest_expense
  | [ "top-expenses"; n ] -> (
      try
        let count = int_of_string n in
        if count <= 0 then Error "Number of expenses must be positive."
        else Ok (Top_expenses count)
      with Failure _ -> Error "Expected a positive integer for top-expenses.")
  | [ "largest-category" ] -> Ok Largest_category
  | [ "save" ] -> Ok (Save None)
  | [ "save"; path ] -> Ok (Save (Some path))
  | "save" :: _ -> Error "Usage: save [FILE]"
  | "add-traveler" :: [ person ] -> Ok (Add_traveler person)
  | "remove-traveler" :: [ person ] -> Ok (Remove_traveler person)
  | "edit-expense" :: rest -> parse_edit_expense rest
  | "delete-expense" :: [ id ] -> (
      match parse_id id with
      | Ok id -> Ok (Delete_expense id)
      | Error msg -> Error msg)
  | [ "payments" ] -> Ok List_payments
  | "add-payment" :: rest -> parse_add_payment rest
  | "edit-payment" :: rest -> parse_edit_payment rest
  | "delete-payment" :: [ id ] -> (
      match parse_id id with
      | Ok id -> Ok (Delete_payment id)
      | Error msg -> Error msg)
  | [ "budget"; "category"; category; amount; mode ] -> (
      match
        (parse_category category, parse_money amount, parse_budget_mode mode)
      with
      | Ok category, Ok amount, Ok mode ->
          Ok (Set_category_budget (category, amount, mode))
      | Error msg, _, _ | _, Error msg, _ | _, _, Error msg -> Error msg)
  | [ "budget"; "person"; person; amount; mode ] -> (
      match (parse_money amount, parse_budget_mode mode) with
      | Ok amount, Ok mode -> Ok (Set_person_budget (person, amount, mode))
      | Error msg, _ | _, Error msg -> Error msg)
  | "budget" :: _ ->
      Error
        "budget category CATEGORY AMOUNT MODE | budget person NAME AMOUNT MODE \
         (MODE is soft or hard)"
  | "add-expense" :: rest -> parse_add_expense rest
  | "add-bill" :: _ -> parse_add_bill input
  | _ -> Error "Unrecognized command. Type 'help' for available commands."

let is_quit = function
  | Quit -> true
  | _ -> false
