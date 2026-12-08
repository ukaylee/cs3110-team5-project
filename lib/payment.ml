type t = {
  id : int;
  payer : Types.person;
  payee : Types.person;
  amount : Money.t;
  description : string;
}
(** AF: [{id; payer; payee; amount; description}] is a payment of [amount] from
    [payer] to [payee], identified by [id] and labelled with [description]. RI:
    [amount] is positive and the [payer] is a different traveler than the
    [payee]. [description] may be empty. *)

let make ~id ~payer ~payee ~amount ~description =
  if Money.compare amount Money.zero <= 0 then
    Error "payment amount must be greater than $0.00"
  else if payer = payee then
    Error "a payment cannot be made from a person to themselves"
  else Ok { id; payer; payee; amount; description }

let id p = p.id
let payer p = p.payer
let payee p = p.payee
let amount p = p.amount
let description p = p.description
