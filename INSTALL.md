# Installing and running Trip Tab

Trip Tab is a shared-expense tracker with two interfaces built on one OCaml
backend: a terminal program and a browser dashboard. This guide gets a fresh
checkout building and running both, plus the automated test suite.

All commands below are run **from the repository root** (the directory that
contains `dune-project`), unless a step says otherwise.

## 1. Supported platforms and OCaml version

- **Operating systems:** macOS, Linux, and Windows via WSL2 (Ubuntu). Native
  Windows (no WSL) is not supported, because the browser build and some test
  tooling assume a Unix shell.
- **OCaml:** 5.1 or newer, built with Dune 3.24 or newer (set by
  `dune-project`). We developed and tested against OCaml 5.2.0.
- **Tested setup:** macOS 15.7.4, OCaml 5.2.0, Dune 3.24.2, OPAM 2.6.1,
  and Python 3.13.12. Installation was independently tested by a teammate
  on a fresh repository clone and a new project-local OPAM switch.
  See the tester record in Section 7 for details.

No external services, accounts, or API keys are required anywhere in this
project — everything runs locally.

## 2. Install OPAM and system prerequisites

If you don't already have OPAM (the OCaml package manager) installed:

- **macOS:** `brew install opam`
- **Ubuntu/Debian/WSL:** `sudo apt update && sudo apt install opam`

Then initialize it once per machine (skip if you've used OPAM before):

```bash
opam init
eval $(opam env)
```

You'll also want **Python 3** on your `PATH` (`python3 --version`) — it's
only used in step 5 to serve the compiled browser build locally; it is not
required to build the project or run its tests.

## 3. Create a fresh OPAM switch and install the OCaml packages

From the repository root:

```bash
opam switch create . 5.2.0
eval $(opam env)
```

This creates a new, project-local switch (so it won't disturb any other
switch you have) and pins it to OCaml 5.2.0. If `5.2.0` isn't available on
your machine, any OCaml release `>= 5.1` will work — run
`opam switch list-available` to see what you have, substitute that version
above, and note it in the "Tester" line below.

Install the packages the project depends on:

```bash
opam install dune ounit2 qcheck-core qcheck-ounit js_of_ocaml-ppx js_of_ocaml-lwt
```

This installs the build system (`dune`), unit and property testing libraries
(`ounit2`, `qcheck-core`, and `qcheck-ounit`), and packages required by the
browser interface (`js_of_ocaml-ppx` and `js_of_ocaml-lwt`). OPAM automatically
installs their transitive dependencies, including `js_of_ocaml` and `lwt`.
The `unix` library, used by `bin/dune`, ships with the compiler and needs no
separate installation.

Confirm everything installed cleanly:

```bash
ocaml -version
dune --version
```

## 4. Data and assets

No external data files, API keys, or downloaded assets are required. The
only "assets" in the project are the CSS files under `public/styles/` and
the HTML template at `public/index.template.html`, both of which are
already included in the repository and copied into place automatically by
`dune build` (step 5).

## 5. Build the project and run the tests

From the repository root:

```bash
dune build @all
```

This builds both interfaces:

- The terminal executable, at `_build/default/bin/main.exe`.
- The browser build, at `_build/default/public/index.html` (plus its
  compiled JavaScript and copied stylesheets).

Run the automated test suite (OUnit unit/property tests plus a Cram
end-to-end suite that exercises the compiled terminal executable):

```bash
dune test
```

Everything should build with no errors and all tests should pass.

## 6. Try it: a short example

### Terminal interface

From the repository root, run:

```bash
dune exec bin/main.exe
```

When it asks you to name a trip, type `Weekend` and press Enter. Then enter
the following lines one at a time (press Enter after each):

```
add-traveler Amy
add-traveler Sandy
add-expense Amy dining 10.00 equal all | Lunch
balances
settle
quit
```

You should see output like this (the first two lines appear before you type
anything):

```
Trip "Weekend": 0 traveler(s), 0 expense(s).
Type "help" for commands or "quit" to leave.
Added traveler: Amy
Added traveler: Sandy
Added expense #1: Lunch
  Amy paid $10.00 for dining
  Effect: Amy is owed $5.00, Sandy owes $5.00
Amy is owed $5.00
Sandy owes $5.00
Sandy pays Amy $5.00
Goodbye!
```

What happened: Amy and Sandy were added as travelers; Amy paid $10.00 for
dining, split evenly between the two of them, so Sandy owes Amy $5.00;
`balances` shows each person's net position; `settle` reports the one
payment (Sandy → Amy, $5.00) that would bring both balances to zero.

Type `help` at any `>` prompt to see every available command (adding an
itemized bill, recording a real payment someone already made, setting a
per-category or per-person budget, saving the trip to a file, and more).

You can also pipe a whole session in at once instead of typing it
interactively, which is useful for trying the example quickly:

```bash
printf 'Weekend\nadd-traveler Amy\nadd-traveler Sandy\nadd-expense Amy dining 10.00 equal all | Lunch\nbalances\nsettle\nquit\n' | dune exec bin/main.exe
```

### Browser interface

From the repository root:

```bash
dune build public/index.html
cd _build/default/public
python3 -m http.server 8000
```

Then open `http://localhost:8000` in a browser. Click **New Trip**, name it
("Weekend"), then use **Manage Travelers** to add "Amy" and "Sandy", **Add
Expense** to log the same $10.00 dining expense split equally between them,
and the **Balances** / **Settle Up** read-only panels to confirm they show
the same numbers as the terminal example above (Sandy owes Amy $5.00).
Press Ctrl+C in the terminal to stop the local web server when you're done.

## 7. Tester record

- **Tester:** Kaylee Ulep
- **Operating system:** macOS 15.7.4
- **OCaml version used:** 5.2.0
- **Notes/fixes made during testing:** Tested on a fresh repository clone
  and a new project-local OPAM switch using OPAM 2.6.1, Dune 3.24.2, and
  Python 3.13.12. The original dependency installation command produced a
  warning because the repository did not contain a `.opam` package
  definition file. Updated the installation instructions to explicitly
  install the required packages. Removed the optional Bisect coverage
  instructions because the coverage report failed to generate and was not
  required to run the project. The project built successfully, all
  automated tests passed, both terminal examples produced the expected
  results, and the browser interface loaded successfully.
