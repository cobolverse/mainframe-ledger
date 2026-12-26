# Mainframe Ledger

**PIC 9 Savings & Trust** closes its doors, and its nightly batch starts. The batch is
COBOL, [`cobol/LEDGER.cob`](cobol/LEDGER.cob), and every posting it makes is drawn as a
stream of particles from one account to another, by COBOL shaders that
[cobgl](https://github.com/cobolverse/cobgl) compiles for your GPU as the page loads.

The bank is made up, and so are its customers and their money.

## The night

| Phase | What LEDGER.cob does |
|---|---|
| 1. Open the books | Loads the twelve accounts: the vault, the bank's fee income and interest paid, two businesses and seven customers |
| 2. Payroll | Ovenworks Bakery and Loom and Shuttle pay their people. A business that can't cover a paycheck is refused |
| 3. Post the tape | 240 deposits, withdrawals, transfers and bills, made from the NIGHT number, so night 7 is always night 7. A posting that would take an account past its overdraft limit is rejected and goes home red |
| 4. Fees | $35.00 a bounce, $12.00 for checking under $1,500.00, and a day's overdraft interest, `ROUNDED` |
| 5. Interest | A day's interest on savings at 4.25% a year, `ROUNDED`, paid out of the bank's own books |
| 6. Reconcile | The bank's grand total can't change, the customers' total has to be what they opened with plus deposits and interest less withdrawals and fees, and the journal has to add up to the tape. Only then is the night `IN-BALANCE` |

Every amount is `PIC S9(6)V99`: whole cents, never a float. cobgl's decimals are whole-number
arithmetic on every back end, so the page's balances are the ones GnuCOBOL gets.

## How do we know it's right?

GnuCOBOL 3.2 runs the same `LEDGER.cob`, called from [`tools/DRIVER.cob`](tools/DRIVER.cob),
for every night of a year, and has to print exactly the lines that cobgl's JavaScript back end
prints: every account, every journal line with both balances after it, and every control total,
in cents. [`tools/proofs.py`](tools/proofs.py) does that in CI, and every night has to balance.
The page gets the SHA-256 of GnuCOBOL's lines for each night and, when the night is over, says
whether its own run printed the same thing.

Then Chrome opens the page on WebGL 2 ([`tools/check.mjs`](tools/check.mjs)), at desktop and
phone size, and checks that the shaders compile, that particles reach the screen, that every
journal line is printed, that the labels show the closing balances to the cent, and that the
page agrees with GnuCOBOL. The screenshots are in the CI run's artifact.

## The pictures

| Program | Pass |
|---|---|
| [`FADE.cob`](cobol/gpu/FADE.cob) | Last frame's trails, a little dimmer (`AFTERGLOW`) |
| [`FLOW.cob`](cobol/gpu/FLOW.cob) | A vertex program, 48 particles for each journal line, on an arc from one account to the other. More money, more particles |
| [`SPARK.cob`](cobol/gpu/SPARK.cob) | Each particle, a soft dot, added onto the trails |
| [`VAULT.cob`](cobol/gpu/VAULT.cob) | Ledger paper, a ring for every account sized by its balance, the trails, and scanlines |

The page only schedules when each journal line leaves its account and hands the schedule to
the shaders; it never adds up money. Open **The COBOL** on the page to read all six files and
change them: the batch runs again as you type, and the shaders recompile.

## Try it

```sh
python3 tools/build.py && python3 -m http.server -d _site 8000
# then open http://localhost:8000/#night=7
```

`tools/ci.sh` is what CI runs. On main, CI also publishes the page to GitHub Pages, once
Pages is turned on for the repository (Settings, Pages, Source: GitHub Actions); until then
that step does nothing. `vendor/cobgl` is cobgl at the commit in
[`vendor/cobgl/COMMIT`](vendor/cobgl/COMMIT).
