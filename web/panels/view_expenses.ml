open Trip_tab

(** [category_label category] is the capitalized display name for [category],
    e.g. ["Dining"]. {!Types.category_to_string} is lowercase, which reads fine
    in [Storage] but not as a UI label. *)
let category_label = function
  | Types.Travel -> "Travel"
  | Types.Lodging -> "Lodging"
  | Types.Dining -> "Dining"
  | Types.Shopping -> "Shopping"
  | Types.Other -> "Other"

(** [format_shares shares] is a one-line, human-readable rendering of
    [shares], e.g. ["Amy: $10.00, Sandy: $10.00"]. *)
let format_shares shares =
  shares
  |> List.map (fun (person, amount) ->
      Printf.sprintf "%s: $%s" person (Money.to_string amount))
  |> String.concat ", "

(** [render_expense_row container expense] appends one row describing
    [expense] to [container]: a summary line (id, description, payer,
    category, total) and a line listing each traveler's share. *)
let render_expense_row container expense =
  let row = Ui.container ~class_name:"list-row" () in

  let summary = Ui.container () in
  Dom_helpers.set_element_text summary
    (Printf.sprintf "#%d %s" (Expense.id expense) (Expense.description expense));

  let amount = Ui.container () in
  Dom_helpers.set_element_text amount ("$" ^ Money.to_string (Expense.total expense));

  Dom_helpers.append row summary;
  Dom_helpers.append row amount;
  Dom_helpers.append container row;

  let detail =
    Ui.help_text
      (Printf.sprintf "%s · paid by %s · %s"
         (category_label (Expense.category expense))
         (Expense.payer expense)
         (format_shares (Expense.shares expense)))
  in
  Dom_helpers.append container detail

let render ~refresh:_ =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in
  let expenses = Trip.expenses trip in

  if expenses = [] then
    Dom_helpers.append container
      (Ui.notice "No expenses have been added yet.")
  else List.iter (render_expense_row container) expenses