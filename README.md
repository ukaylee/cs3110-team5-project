# TripTab

TripTab is an expense-sharing application built in OCaml for CS 3110. It helps groups manage shared trip expenses, split costs among travelers, track budgets, and calculate who owes whom.

TripTab provides two interfaces that share the same underlying OCaml backend:

- **Command-line interface (CLI):** Manage trip expenses through terminal commands.
- **Browser interface:** Manage trip expenses through an interactive dashboard with forms, buttons, and visual summaries.

## CS 3110 Team Project: Team 5 - Team Slay

### Team Members

- Kaylee Ulep (klu6)
- Amy Yang (aly32)
- Jennifer Ng (jn576)
- Sandy Yang (syy6)
- Elizabeth Chen (ec975)

## Features

- **Traveler management:** Add and remove travelers from a trip.
- **Expense tracking:** Add, edit, delete, and list expenses.
- **Flexible expense splitting:** Split expenses equally among all travelers, equally among selected travelers, or using exact amounts.
- **Itemized bill splitting:** Assign individual items to specific travelers and distribute tax and tip proportionally.
- **Balance calculations:** View each traveler's net balance based on what they paid and owe, for everyone or one traveler at a time. Adding, editing, or deleting an expense shows how it changed each traveler's balance.
- **Pairwise debts:** See who owes whom directly, and which expenses and payments caused each debt.
- **Settlements:** Calculate payments needed to settle debts between travelers.
- **Budget tracking:** Set spending budgets per expense category or per traveler. Soft budgets warn as spending approaches the limit; hard budgets reject expenses that would exceed it.
- **Expense reports:** View summaries of spending by category and traveler.
- **Spending statistics:** View the expense count, total and average spending, the largest and smallest expenses, the top N expenses, and the highest-spending category.
- **Recorded payments:** Log actual payments between travelers so balances and settlements reflect money that has already changed hands.
- **Data persistence:** Save and load trip data: to a file from the CLI, or by downloading and uploading a save file in the browser.

## Getting Started

Make sure OCaml, OPAM, and Dune are installed. See [INSTALL.md](INSTALL.md) for detailed installation instructions.

All commands below should be run from the root directory of the project.

Install the project dependencies:

```bash
opam install . --deps-only
```

Build the project:

```bash
dune build
```

## Running the Project

### Option 1: Command-Line Interface

To run the terminal version of TripTab:

```bash
dune exec bin/main.exe
```

Enter commands directly into the terminal to manage your trip.

Enter `help` to display the available commands.

To resume a previously saved trip, load it at startup:

```bash
dune exec bin/main.exe -- --load FILE
```

### Option 2: Browser Interface

The browser version uses `js_of_ocaml` to compile OCaml code into JavaScript, allowing the application to run directly in a web browser.

Build the browser application:

```bash
dune build public/index.html
```

Open the generated HTML file in your browser.

On macOS:

```bash
open _build/default/public/index.html
```

Alternatively, serve the application locally using Python:

```bash
python3 -m http.server 8000 --directory _build/default/public
```

Then visit:

http://localhost:8000

The browser interface provides a dashboard with navigation buttons, trip summary statistics, and interactive panels for managing and viewing trip data.

After making changes to the frontend, rebuild the browser application and refresh the page.

## Available CLI Commands

| Command | Description |
|---|---|
| `add-traveler NAME` | Add a traveler |
| `remove-traveler NAME` | Remove a traveler |
| `add-expense PAYER CATEGORY AMOUNT SPLIT \| DESCRIPTION` | Add an expense |
| `add-bill PAYER CATEGORY tax=X tip=Y \| DESCRIPTION \| ITEM PRICE PEOPLE` | Add an itemized bill |
| `edit-expense ID PAYER CATEGORY AMOUNT SPLIT \| DESCRIPTION` | Edit an expense |
| `delete-expense ID` | Delete an expense |
| `add-payment PAYER PAYEE AMOUNT [\| DESCRIPTION]` | Record a payment between travelers |
| `edit-payment ID PAYER PAYEE AMOUNT [\| DESCRIPTION]` | Edit a recorded payment |
| `delete-payment ID` | Delete a recorded payment |
| `expenses` | List all expenses |
| `payments` | List all recorded payments |
| `balances` | Display travelers' net balances |
| `balance NAME` | Display one traveler's net balance |
| `debts` | List who owes whom directly, with the expenses and payments behind each debt |
| `settle` | Calculate settlement payments |
| `budget category CATEGORY AMOUNT soft\|hard` | Set a soft or hard category budget |
| `budget person NAME AMOUNT soft\|hard` | Set a soft or hard budget for one traveler |
| `report` | Generate an expense report |
| `expense-count` | Display the total number of expenses |
| `total-spending` | Display the total amount spent across all expenses |
| `average-expense` | Display the average expense amount |
| `largest-expense` | Display the largest expense |
| `smallest-expense` | Display the smallest expense |
| `top-expenses N` | Display the N largest expenses |
| `largest-category` | Display the category with the highest total spending |
| `save [FILE]` | Save the trip to `FILE`, or to the file it was last loaded from or saved to |
| `help` | Display available commands |
| `quit` | Exit the application |

Command arguments:

- `CATEGORY` is one of `travel`, `lodging`, `dining`, `shopping`, or `other`.
- `AMOUNT` is a dollar amount with at most two decimal places, such as `12`, `12.5`, or `12.50`.
- `SPLIT` is one of:
  - `equal all`: split equally among all travelers.
  - `equal NAME...`: split equally among the listed travelers.
  - `exact NAME=AMOUNT...`: assign each listed traveler an exact amount. The amounts must add up to the total.

The browser interface uses interactive components instead of requiring users to enter these commands manually.

## Project Structure

```text
.
├── bin/              # Command-line interface
├── lib/              # Shared OCaml backend and business logic
├── test/             # Automated tests
├── public/           # HTML and CSS for the browser interface
│   └── styles/       # Shared and page-specific stylesheets
├── web/              # OCaml browser interface
│   ├── panels/       # Individual dashboard panel modules
│   └── README.md     # Frontend development documentation
├── dune-project
├── AUTHORS.md
├── INSTALL.md        # Installation instructions
└── README.md
```

Both interfaces use the same backend modules in `lib/`, allowing expense calculations, validation, and trip management logic to be shared without duplicating functionality.

## Testing

### Automated Testing

The project uses OUnit for unit testing, QCheck for randomized property tests, and Cram for end-to-end tests of the terminal program (`test/main.t`). Tests cover trip management, expense splitting, itemized bills, command execution, balance calculations, pairwise debts, settlements, budgets, and error handling.

Run all automated tests:

```bash
dune runtest
```

Verify that the entire project builds:

```bash
dune build @all
```

### Browser Testing

The browser interface is tested manually by running the application and interacting with its components.

Frontend testing includes:

- Navigation between dashboard panels.
- Form input handling and validation.
- Button, dropdown, checkbox, and radio button behavior.
- Error and informational messages.
- Dashboard summary updates after session changes.
- Panel rendering and rerendering.

## Team

Team 5 (Team Slay) — Cornell CS 3110, Fall 2026.
