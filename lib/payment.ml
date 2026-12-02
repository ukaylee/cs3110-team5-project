type t = {
  id : int;
  payer : Types.person;
  payee : Types.person;
  amount : Money.t;
  description : string;
}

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
