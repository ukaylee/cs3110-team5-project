(** A traveler, identified by name. *)
type person = string

(** The fixed categories used to classify trip expenses. *)
type category =
  | Travel
  | Lodging
  | Dining
  | Shopping
  | Other

(** The available categories in the order used by reports. *)
let all_categories = [ Travel; Lodging; Dining; Shopping; Other ]

(** [category_to_string category] returns the lowercase name of [category]. *)
let category_to_string = function
  | Travel -> "travel"
  | Lodging -> "lodging"
  | Dining -> "dining"
  | Shopping -> "shopping"
  | Other -> "other"

(** [category_of_string name] returns the matching category, ignoring case, or
    [None] if [name] is not a known category. *)
let category_of_string s =
  let s = String.lowercase_ascii s in
  List.find_opt (fun c -> category_to_string c = s) all_categories
