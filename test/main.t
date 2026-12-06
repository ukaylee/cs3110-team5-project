Quitting with "quit" prints the trip summary, the help hint, and says goodbye.

  $ printf 'Trip A\nquit\n' | ../bin/main.exe
  Trip "Trip A": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Goodbye!

Pressing Enter with no name falls back to "Untitled trip".

  $ printf '\nquit\n' | ../bin/main.exe
  Trip "Untitled trip": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Goodbye!

Blank lines between commands are ignored and produce no output.

  $ printf 'Trip C\n\nquit\n' | ../bin/main.exe
  Trip "Trip C": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Goodbye!

"help" prints the full command list.

  $ printf 'Trip D\nhelp\nquit\n' | ../bin/main.exe
  Trip "Trip D": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Available commands:
    add-traveler NAME
    remove-traveler NAME
    add-expense PAYER CATEGORY AMOUNT SPLIT | DESCRIPTION
    add-bill PAYER CATEGORY tax=X tip=Y | DESCRIPTION | ITEM PRICE PEOPLE
    edit-expense ID PAYER CATEGORY AMOUNT SPLIT | DESCRIPTION
    delete-expense ID
    expenses
    add-payment PAYER PAYEE AMOUNT [| DESCRIPTION]
    edit-payment ID PAYER PAYEE AMOUNT [| DESCRIPTION]
    delete-payment ID
    payments
    balances
    settle
    budget category CATEGORY AMOUNT soft|hard
    budget person NAME AMOUNT soft|hard
    report
    expense-count
    total-spending
    average-expense
    largest-expense
    smallest-expense
    top-expenses N
    largest-category
    save [FILE]
    help
    quit
  Goodbye!

An unrecognized command reports a parse error but keeps the session alive.

  $ printf 'Trip E\nnonsense\nquit\n' | ../bin/main.exe
  Trip "Trip E": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Error: Unrecognized command. Type 'help' for available commands.
  Goodbye!

A Session-level error (e.g. deleting an expense that doesn't exist) is reported
the same way and the session still continues.

  $ printf 'Trip F\ndelete-expense 99\nquit\n' | ../bin/main.exe
  Trip "Trip F": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Error: there is no expense with id 99
  Goodbye!

End-to-end flow: add travelers, log an equal-split expense, check balances,
then settle up.

  $ printf 'Weekend\nadd-traveler Amy\nadd-traveler Sandy\nadd-expense Amy dining 10.00 equal all | Lunch\nbalances\nsettle\nquit\n' | ../bin/main.exe
  Trip "Weekend": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Added traveler: Amy
  Added traveler: Sandy
  Added expense: Lunch
  Amy is owed $5.00
  Sandy owes $5.00
  Sandy pays Amy $5.00
  Goodbye!

Recording a payment reduces what's owed, reflected in balances and settle.

  $ printf 'Weekend\nadd-traveler Amy\nadd-traveler Sandy\nadd-expense Amy dining 10.00 equal all | Lunch\nadd-payment Sandy Amy 5.00 | Venmo\nbalances\nsettle\nquit\n' | ../bin/main.exe
  Trip "Weekend": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Added traveler: Amy
  Added traveler: Sandy
  Added expense: Lunch
  Added payment: Venmo
  Amy is settled up
  Sandy is settled up
  Everyone is settled up.
  Goodbye!

Listing payments shows what was recorded.

  $ printf 'Weekend\nadd-traveler Amy\nadd-traveler Sandy\nadd-payment Amy Sandy 20.00 | Gas station\npayments\nquit\n' | ../bin/main.exe
  Trip "Weekend": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Added traveler: Amy
  Added traveler: Sandy
  Added payment: Gas station
  1: Amy pays Sandy $20.00 | Gas station
  Goodbye!

Editing a nonexistent payment reports an error and keeps the session alive.

  $ printf 'Weekend\nadd-traveler Amy\nadd-traveler Sandy\nedit-payment 99 Amy Sandy 20.00 | Fix\nquit\n' | ../bin/main.exe
  Trip "Weekend": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Added traveler: Amy
  Added traveler: Sandy
  Error: there is no payment with id 99
  Goodbye!

Deleting a payment removes it from the list.

  $ printf 'Weekend\nadd-traveler Amy\nadd-traveler Sandy\nadd-payment Amy Sandy 20.00 | Gas station\ndelete-payment 1\npayments\nquit\n' | ../bin/main.exe
  Trip "Weekend": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Added traveler: Amy
  Added traveler: Sandy
  Added payment: Gas station
  Deleted payment: Gas station
  No payments yet.
  Goodbye!

Wrong number of command-line arguments exits with a usage message and status 1.

  $ ../bin/main.exe --load
  Usage: main.exe [--load FILE]
  [1]

  $ ../bin/main.exe foo bar
  Usage: main.exe [--load FILE]
  [1]

Loading a nonexistent file exits with status 1 and reports the OS error.

  $ ../bin/main.exe --load /nonexistent/triptab-cram-fixture.trip
  Could not load /nonexistent/triptab-cram-fixture.trip: /nonexistent/triptab-cram-fixture.trip: No such file or directory
  [1]

Saving to a named file, then loading that file back, reproduces the same
travelers, expenses, and balances. This is the full round trip through the
terminal.

  $ printf 'Weekend\nadd-traveler Amy\nadd-traveler Sandy\nadd-expense Amy dining 10.00 equal all | Lunch\nsave trip.save\nquit\n' | ../bin/main.exe
  Trip "Weekend": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Added traveler: Amy
  Added traveler: Sandy
  Added expense: Lunch
  Saved to trip.save
  Goodbye!

  $ printf 'expenses\nbalances\nsettle\nquit\n' | ../bin/main.exe --load trip.save
  Trip "Weekend": 2 traveler(s), 1 expense(s).
  Type "help" for commands or "quit" to leave.
  1: Lunch | Paid by Amy | Total: $10.00
     Shares: Amy $5.00, Sandy $5.00
  Amy is owed $5.00
  Sandy owes $5.00
  Sandy pays Amy $5.00
  Goodbye!

A bare "save" after "--load FILE" writes back to that same file without the
file being named again.

  $ printf 'add-traveler Jennifer\nsave\nquit\n' | ../bin/main.exe --load trip.save
  Trip "Weekend": 2 traveler(s), 1 expense(s).
  Type "help" for commands or "quit" to leave.
  Added traveler: Jennifer
  Saved to trip.save
  Goodbye!

  $ printf 'quit\n' | ../bin/main.exe --load trip.save
  Trip "Weekend": 3 traveler(s), 1 expense(s).
  Type "help" for commands or "quit" to leave.
  Goodbye!

A bare "save" with no "--load" and no earlier "save FILE" in this session is
an error, and the session continues.

  $ printf 'Trip\nsave\nquit\n' | ../bin/main.exe
  Trip "Trip": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Error: no file to save yet; use 'save FILE'
  Goodbye!

Naming a file for the first "save" lets a later bare "save" in the same
session reuse it, exactly as "--load" does.

  $ printf 'Trip\nadd-traveler Amy\nsave first.save\nadd-traveler Sandy\nsave\nquit\n' | ../bin/main.exe
  Trip "Trip": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Added traveler: Amy
  Saved to first.save
  Added traveler: Sandy
  Saved to first.save
  Goodbye!

  $ printf 'quit\n' | ../bin/main.exe --load first.save
  Trip "Trip": 2 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Goodbye!

Saving to a path that cannot be written (its directory does not exist) reports
the error and does not forget whatever file was previously remembered.

  $ printf 'Trip\nsave /nonexistent/triptab-cram-dir/x.trip\nsave\nquit\n' | ../bin/main.exe
  Trip "Trip": 0 traveler(s), 0 expense(s).
  Type "help" for commands or "quit" to leave.
  Error: /nonexistent/triptab-cram-dir/x.trip: No such file or directory
  Error: no file to save yet; use 'save FILE'
  Goodbye!
