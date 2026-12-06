open Trip_tab
open Js_of_ocaml

(** What the form at the top of the panel does when submitted. *)
type mode =
  | Adding of (Types.person * Types.person) option
      (** [Adding selected] records a new payment. If [selected] is
          [Some (payer, payee)], the From and To dropdowns start on those
          travelers, so the user's choice is kept after recording. If [None],
          they start on the first and second travelers. *)
  | Editing of Payment.t
      (** [Editing p] replaces [p], keeping its id, with the form prefilled from
          [p]. *)

(** [payment_label p] is the one-line summary of [p] shown in the list of
    recorded payments, e.g. ["Jennifer → Amy · $13.87"]. *)
let payment_label p =
  Printf.sprintf "%s → %s · $%s" (Payment.payer p) (Payment.payee p)
    (Money.to_string (Payment.amount p))

(** [draw ~refresh ~mode ~message] clears the panel and draws, from top to
    bottom: the payment form in [mode], [message] as a notice if it is
    [Some text], and the list of recorded payments. Each payment shows its
    description (if non-empty) above a summary row with Edit and Delete buttons,
    and a divider separates consecutive payments. Calls [refresh ()] after every
    successful change to the session. If the trip has fewer than two travelers,
    draws only a notice. *)
let rec draw ~refresh ~mode ~message =
  Ui.clear_panel ();
  let container = Ui.panel_content () in
  let trip = Web_session.trip () in

  match Trip.travelers trip with
  | [] | [ _ ] ->
      Dom_helpers.append container
        (Ui.notice "Add at least two travelers before recording a payment.")
  | first :: second :: _ as travelers -> (
      (* Editing notice *)
      (match mode with
      | Editing p ->
          Dom_helpers.append container
            (Ui.notice ("Editing payment: " ^ payment_label p))
      | Adding _ -> ());

      (* Traveler dropdowns *)
      let options = List.map (fun person -> (person, person)) travelers in
      let payer = Ui.dropdown options in
      Dom_helpers.append container (Ui.field ~label:"From" payer);

      let payee = Ui.dropdown options in
      Dom_helpers.append container (Ui.field ~label:"To" payee);

      (* Number input *)
      let amount = Ui.number_input ~placeholder:"0.00" () in
      Dom_helpers.append container (Ui.field ~label:"Amount ($)" amount);

      (* Text input *)
      let description = Ui.text_input ~placeholder:"e.g. Venmo for gas" () in
      Dom_helpers.append container (Ui.field ~label:"Description" description);

      (* Prefill the form. Ui has no setters for input values, so this sets them
         directly, the same way edit_expense.ml does. *)
      (match mode with
      | Adding selected ->
          let from_person, to_person =
            Option.value selected ~default:(first, second)
          in
          payer##.value := Js.string from_person;
          payee##.value := Js.string to_person
      | Editing p ->
          payer##.value := Js.string (Payment.payer p);
          payee##.value := Js.string (Payment.payee p);
          amount##.value := Js.string (Money.to_string (Payment.amount p));
          description##.value := Js.string (Payment.description p));

      (* Feedback container *)
      let feedback = Ui.container () in
      Dom_helpers.append container feedback;
      Option.iter
        (fun text -> Dom_helpers.append feedback (Ui.notice text))
        message;

      (* Buttons *)
      let actions = Ui.container ~class_name:"form-actions" () in
      let submit =
        Ui.button
          (match mode with
          | Adding _ -> "Record Payment"
          | Editing _ -> "Save Changes")
      in
      Dom_helpers.append actions submit;
      (match mode with
      | Editing _ ->
          let cancel = Ui.button ~class_name:"button-outline" "Cancel" in
          Ui.on_click cancel (fun () ->
              draw ~refresh ~mode:(Adding None) ~message:None);
          Dom_helpers.append actions cancel
      | Adding _ -> ());
      Dom_helpers.append container actions;

      (* Submit event *)
      Ui.on_click submit (fun () ->
          Dom_helpers.set_element_text feedback "";

          let from_person = Ui.dropdown_value payer in
          let to_person = Ui.dropdown_value payee in
          let entered_description = String.trim (Ui.input_value description) in

          if from_person = to_person then
            Dom_helpers.append feedback
              (Ui.error_message "Please choose two different travelers.")
          else
            match Money.of_string (String.trim (Ui.input_value amount)) with
            | None ->
                Dom_helpers.append feedback
                  (Ui.error_message "Please enter a valid amount.")
            | Some money when Money.equal money Money.zero ->
                Dom_helpers.append feedback
                  (Ui.error_message "Amount must be greater than zero.")
            | Some money -> (
                match
                  Web_session.update (fun session ->
                      let id =
                        match mode with
                        | Adding _ ->
                            Trip.next_payment_id (Session.trip session)
                        | Editing p -> Payment.id p
                      in
                      match
                        Payment.make ~id ~payer:from_person ~payee:to_person
                          ~amount:money ~description:entered_description
                      with
                      | Error msg -> Error msg
                      | Ok payment -> (
                          match mode with
                          | Adding _ -> Session.add_payment session payment
                          | Editing _ -> Session.edit_payment session payment))
                with
                | Ok () ->
                    refresh ();
                    let verb =
                      match mode with
                      | Adding _ -> "Recorded"
                      | Editing _ -> "Updated"
                    in
                    draw ~refresh
                      ~mode:(Adding (Some (from_person, to_person)))
                      ~message:
                        (Some
                           (Printf.sprintf "%s: %s paid %s $%s." verb
                              from_person to_person (Money.to_string money)))
                | Error msg ->
                    Dom_helpers.append feedback (Ui.error_message msg)));

      (* Recorded payments *)
      let heading = Ui.container ~class_name:"subsection-heading" () in
      Dom_helpers.set_element_text heading "Recorded Payments";
      Dom_helpers.append container heading;

      match Trip.payments trip with
      | [] ->
          Dom_helpers.append container
            (Ui.notice "No payments have been recorded yet.")
      | payments ->
          List.iter
            (fun p ->
              let entry = Ui.container ~class_name:"list-entry" () in

              if Payment.description p <> "" then
                Dom_helpers.append entry (Ui.help_text (Payment.description p));

              let row = Ui.container ~class_name:"list-row" () in

              let label = Ui.container () in
              Dom_helpers.set_element_text label (payment_label p);

              let buttons = Ui.container ~class_name:"list-row-actions" () in
              let edit_button = Ui.button ~class_name:"button-remove" "Edit" in
              let delete_button =
                Ui.button ~class_name:"button-remove" "Delete"
              in
              Dom_helpers.append buttons edit_button;
              Dom_helpers.append buttons delete_button;

              Dom_helpers.append row label;
              Dom_helpers.append row buttons;
              Dom_helpers.append entry row;
              Dom_helpers.append container entry;

              Ui.on_click edit_button (fun () ->
                  draw ~refresh ~mode:(Editing p) ~message:None);

              Ui.on_click delete_button (fun () ->
                  Dom_helpers.set_element_text feedback "";
                  match
                    Web_session.update (fun session ->
                        Session.delete_payment session (Payment.id p))
                  with
                  | Ok () ->
                      refresh ();
                      draw ~refresh ~mode:(Adding None)
                        ~message:
                          (Some
                             (match Payment.description p with
                             | "" -> "Deleted payment: " ^ payment_label p
                             | d -> "Deleted payment: " ^ d))
                  | Error msg ->
                      Dom_helpers.append feedback (Ui.error_message msg)))
            payments)

let render ~refresh = draw ~refresh ~mode:(Adding None) ~message:None
