val expense_count : Expense.t list -> int
(** Returns the number of expenses. *)

val total_spending : Expense.t list -> Money.t
(** Returns the total amount spent across all expenses. *)

val average_expense : Expense.t list -> Money.t option
(** Returns the average expense amount, or None if there are no expenses. *)

val largest_expense : Expense.t list -> Expense.t option
(** Returns the largest individual expense, if one exists. *)

val smallest_expense : Expense.t list -> Expense.t option
(** Returns the largest individual expense, if one exists. *)

val top_expenses : int -> Expense.t list -> Expense.t list
(** Returns at most [n] expenses, sorted from largest to smallest. *)

val largest_category : Expense.t list -> Types.category option
(** Returns the category with the highest total spending, if expenses exist. *)

val format_largest_category : Expense.t list -> string
(** Formats the category with the highest total spending. *)
