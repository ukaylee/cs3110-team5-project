val expense_count : Expense.t list -> int
(** Returns the number of expenses. *)

val total_spending : Expense.t list -> Money.t
(** Returns the total amount spent across all expenses. *)

val average_expense : Expense.t list -> Money.t option
(** Returns the average expense amount, or None if there are no expenses. *)

val largest_expense : Expense.t list -> Expense.t option
(** Returns the largest individual expense, if one exists. *)

val smallest_expense : Expense.t list -> Expense.t option
(** Returns the smallest individual expense, if one exists. *)

val top_expenses : int -> Expense.t list -> Expense.t list
(** Returns at most [n] expenses, sorted from largest to smallest. *)

val largest_category : Expense.t list -> Types.category option
(** Returns the category with the highest total spending, if expenses exist. *)

val category_total : Types.category -> Expense.t list -> Money.t
(** [category_total category expenses] is the sum of [Expense.total e] over
    every [e] in [expenses] whose category is [category]. *)

val format_expense_count : Expense.t list -> string
(** Formats the number of expenses. *)

val format_total_spending : Expense.t list -> string
(** Formats the total spending. *)

val format_expense : Expense.t -> string
(** Formats the number of expenses. *)

val format_average_expense : Expense.t list -> string
(** Formats the average expense. *)

val format_largest_expense : Expense.t list -> string
(** Formats the largest expense. *)

val format_smallest_expense : Expense.t list -> string
(** Formats the smallest expense. *)

val format_top_expenses : int -> Expense.t list -> string
(** Formats the top expenses*)

val format_largest_category : Expense.t list -> string
(** Formats the category with the highest total spending. *)
