       IDENTIFICATION DIVISION.
       PROGRAM-ID. LEDGER.
      *----------------------------------------------------------------
      * PIC 9 SAVINGS & TRUST, NIGHTLY BATCH.
      *
      * The bank is made up, and so are its customers. The batch is
      * the one every bank runs after the doors close: open the books,
      * run payroll, post the day's tape, charge fees, pay interest,
      * and prove that not a cent went missing.
      *
      * Every posting is two-sided, from one account to another, and
      * every amount is PIC 9V99: whole cents, never a float. The page
      * runs this program through cobgl's JavaScript back end, and
      * GnuCOBOL 3.2 runs it too; the two have to agree to the cent.
      *
      * The day's tape isn't a file (cobgl has no files). It is made
      * here from the NIGHT number, so night 7 is always night 7.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
      *    The bank's own books, which take the other side of things.
       78 VAULT                VALUE 1.
       78 FEE-INCOME           VALUE 2.
       78 INTEREST-PAID        VALUE 3.
       78 OVENWORKS            VALUE 4.
       78 LOOM                 VALUE 5.
       78 ACCOUNT-COUNT        VALUE 12.
      *    Kinds of account.
       78 BOOKS-OF-THE-BANK    VALUE 9.
       78 CHECKING             VALUE 1.
       78 SAVINGS              VALUE 2.
       78 BUSINESS             VALUE 3.
      *    Phases of the night.
       78 OPENING              VALUE 1.
       78 PAYROLL              VALUE 2.
       78 POSTING              VALUE 3.
       78 FEES                 VALUE 4.
       78 INTEREST             VALUE 5.
       78 RECONCILE            VALUE 6.
      *    Kinds of posting.
       78 DEPOSIT              VALUE 1.
       78 WITHDRAWAL           VALUE 2.
       78 TRANSFER             VALUE 3.
       78 BILL-PAY             VALUE 4.
       78 PAYCHECK             VALUE 5.
       78 NSF-FEE              VALUE 6.
       78 LOW-BALANCE-FEE      VALUE 7.
       78 OVERDRAFT-INTEREST   VALUE 8.
       78 SAVINGS-INTEREST     VALUE 9.
      *    The bank's price list.
       78 BOUNCE-FEE           VALUE 35.00.
       78 MAINTENANCE-FEE      VALUE 12.00.
       78 MINIMUM-BALANCE      VALUE 1500.00.
      *    4.25% a year paid on savings, 21.9% a year charged on an
      *    overdraft, both by the day.
       78 SAVINGS-DAILY-RATE   VALUE 0.0001164.
       78 OVERDRAFT-DAILY-RATE VALUE 0.0006.
       78 LONGEST-JOURNAL      VALUE 400.

       LOCAL-STORAGE SECTION.
       01 K                    PIC S9(9) COMP-5.
       01 E                    PIC S9(9) COMP-5.
       01 SEED                 PIC S9(5) COMP-5.
       01 HIGH-PART            PIC S9(5) COMP-5.
       01 N                    PIC S9(9) COMP-5.
       01 PICK                 PIC S9(9) COMP-5.
       01 RANDOM-NO            PIC S9(9) COMP-5.
       01 CENTS                PIC S9(9) COMP-5.
       01 WHO                  PIC S9(9) COMP-5.
       01 WHOM                 PIC S9(9) COMP-5.
       01 NIGHT-KIND           PIC S9(9) COMP-5.
       01 BOUNCED              PIC S9(9) COMP-5.
       01 AMOUNT               PIC S9(6)V99 COMP-5.
       01 AVAILABLE            PIC S9(7)V99 COMP-5.
       01 CHARGE               PIC S9(6)V99 COMP-5.
       01 CUSTOMER-SUM         PIC S9(7)V99 COMP-5.
       01 SHOULD-BE            PIC S9(7)V99 COMP-5.
       01 POSTED-SUM           PIC S9(7)V99 COMP-5.

       LINKAGE SECTION.
      *    The records the page and the batch share.
           COPY LEDGREC.

       PROCEDURE DIVISION USING RUN-CARD ACCOUNTS JOURNAL
                                CONTROL-TOTALS.
       NIGHTLY-BATCH.
           PERFORM OPEN-THE-BOOKS
           PERFORM RUN-PAYROLL
           PERFORM POST-THE-TAPE
           PERFORM CHARGE-FEES
           PERFORM PAY-INTEREST
           PERFORM RECONCILE-THE-DAY
           GOBACK.

      *----------------------------------------------------------------
      * PHASE 1: the master file, and the totals it opens with.
      *----------------------------------------------------------------
       OPEN-THE-BOOKS.
           INITIALIZE JOURNAL CONTROL-TOTALS
           MOVE "VAULT AND CLEARING" TO ACCT-NAME(1)
           MOVE "FEE INCOME" TO ACCT-NAME(2)
           MOVE "INTEREST PAID" TO ACCT-NAME(3)
           MOVE "OVENWORKS BAKERY" TO ACCT-NAME(4)
           MOVE "LOOM AND SHUTTLE" TO ACCT-NAME(5)
           MOVE "A. ABERNATHY" TO ACCT-NAME(6)
           MOVE "B. OKONKWO" TO ACCT-NAME(7)
           MOVE "C. MARCHETTI" TO ACCT-NAME(8)
           MOVE "D. NAKAMURA" TO ACCT-NAME(9)
           MOVE "E. LINDQVIST" TO ACCT-NAME(10)
           MOVE "F. DELACROIX" TO ACCT-NAME(11)
           MOVE "G. PATEL" TO ACCT-NAME(12)
           MOVE BOOKS-OF-THE-BANK TO ACCT-KIND(1) ACCT-KIND(2)
                                     ACCT-KIND(3)
           MOVE BUSINESS TO ACCT-KIND(4) ACCT-KIND(5)
           MOVE CHECKING TO ACCT-KIND(6) ACCT-KIND(7) ACCT-KIND(8)
                            ACCT-KIND(11)
           MOVE SAVINGS TO ACCT-KIND(9) ACCT-KIND(10) ACCT-KIND(12)
           MOVE 0 TO ACCT-LIMIT(1) ACCT-LIMIT(2) ACCT-LIMIT(3)
           MOVE 500.00 TO ACCT-LIMIT(4) ACCT-LIMIT(5)
           MOVE 100.00 TO ACCT-LIMIT(6) ACCT-LIMIT(7) ACCT-LIMIT(8)
           MOVE 0 TO ACCT-LIMIT(9) ACCT-LIMIT(10) ACCT-LIMIT(11)
                     ACCT-LIMIT(12)
           MOVE 250000.00 TO ACCT-OPEN(1)
           MOVE 0 TO ACCT-OPEN(2) ACCT-OPEN(3)
           MOVE 8412.07 TO ACCT-OPEN(4)
           MOVE 6230.55 TO ACCT-OPEN(5)
           MOVE 1874.20 TO ACCT-OPEN(6)
           MOVE 642.13 TO ACCT-OPEN(7)
           MOVE 2210.98 TO ACCT-OPEN(8)
           MOVE 15420.00 TO ACCT-OPEN(9)
           MOVE 3388.61 TO ACCT-OPEN(10)
           MOVE 57.40 TO ACCT-OPEN(11)
           MOVE 9105.33 TO ACCT-OPEN(12)
      *    The tape's random numbers start from the NIGHT number.
           COMPUTE SEED = 1 + FUNCTION MOD(NIGHT, 30268)
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > ACCOUNT-COUNT
               MOVE ACCT-OPEN(K) TO ACCT-BALANCE(K)
               MOVE 0 TO ACCT-BOUNCES(K)
               ADD ACCT-OPEN(K) TO OPENING-TOTAL
               IF ACCT-KIND(K) NOT = BOOKS-OF-THE-BANK
                   ADD ACCT-OPEN(K) TO CUSTOMER-OPENING
               END-IF
           END-PERFORM.

      *----------------------------------------------------------------
      * PHASE 2: the two businesses pay their people.
      *----------------------------------------------------------------
       RUN-PAYROLL.
           MOVE PAYROLL TO NIGHT-KIND
           MOVE PAYCHECK TO PICK
           MOVE 1412.50 TO AMOUNT
           MOVE OVENWORKS TO WHO MOVE 6 TO WHOM PERFORM POST-ONE
           MOVE 1188.04 TO AMOUNT
           MOVE OVENWORKS TO WHO MOVE 7 TO WHOM PERFORM POST-ONE
           MOVE 960.00 TO AMOUNT
           MOVE OVENWORKS TO WHO MOVE 11 TO WHOM PERFORM POST-ONE
           MOVE 2045.75 TO AMOUNT
           MOVE LOOM TO WHO MOVE 8 TO WHOM PERFORM POST-ONE
           MOVE 1730.10 TO AMOUNT
           MOVE LOOM TO WHO MOVE 9 TO WHOM PERFORM POST-ONE
           MOVE 1730.10 TO AMOUNT
           MOVE LOOM TO WHO MOVE 10 TO WHOM PERFORM POST-ONE
           MOVE 2296.66 TO AMOUNT
           MOVE LOOM TO WHO MOVE 12 TO WHOM PERFORM POST-ONE.

      *----------------------------------------------------------------
      * PHASE 3: the day's tape. Deposits, withdrawals, transfers and
      * bills, made up from NIGHT. A posting that would take an
      * account past its overdraft limit is rejected, not posted.
      *----------------------------------------------------------------
       POST-THE-TAPE.
           MOVE POSTING TO NIGHT-KIND
           COMPUTE N = FUNCTION MIN(TAPE-LENGTH, 300)
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > N
               PERFORM NEXT-RANDOM
               COMPUTE PICK = FUNCTION MOD(RANDOM-NO, 100)
               PERFORM NEXT-RANDOM
               COMPUTE WHO = 6 + FUNCTION MOD(RANDOM-NO, 7)
               PERFORM NEXT-RANDOM
               EVALUATE TRUE
                   WHEN PICK < 30
                       MOVE DEPOSIT TO PICK
                       MOVE WHO TO WHOM
                       MOVE VAULT TO WHO
                       COMPUTE CENTS = 2000
                               + FUNCTION MOD(RANDOM-NO, 50000)
                   WHEN PICK < 55
                       MOVE WITHDRAWAL TO PICK
                       MOVE VAULT TO WHOM
                       COMPUTE CENTS = 2000
                           + 2000 * FUNCTION MOD(RANDOM-NO, 30)
                   WHEN PICK < 80
                       MOVE TRANSFER TO PICK
                       COMPUTE WHOM = 6 + FUNCTION MOD(WHO - 5
                               + FUNCTION MOD(RANDOM-NO, 6), 7)
                       PERFORM NEXT-RANDOM
                       COMPUTE CENTS = 500
                               + FUNCTION MOD(RANDOM-NO, 90000)
                   WHEN OTHER
                       MOVE BILL-PAY TO PICK
                       COMPUTE WHOM = OVENWORKS
                               + FUNCTION MOD(RANDOM-NO, 2)
                       PERFORM NEXT-RANDOM
                       COMPUTE CENTS = 1234
                               + FUNCTION MOD(RANDOM-NO, 40000)
               END-EVALUATE
               COMPUTE AMOUNT = CENTS / 100
               ADD 1 TO TAPE-READ
               ADD AMOUNT TO TAPE-HASH
               PERFORM POST-ONE
               IF BOUNCED = 1
                   ADD 1 TO ACCT-BOUNCES(WHO)
               END-IF
           END-PERFORM.

      *----------------------------------------------------------------
      * PHASE 4: fees. A bounce costs BOUNCE-FEE, a checking account
      * that ends the day under MINIMUM-BALANCE pays MAINTENANCE-FEE,
      * and an overdraft pays a day's interest, ROUNDED. Fees post
      * even if they overdraw: the bank always gets paid.
      *----------------------------------------------------------------
       CHARGE-FEES.
           MOVE FEES TO NIGHT-KIND
           MOVE FEE-INCOME TO WHOM
           PERFORM VARYING K FROM 6 BY 1 UNTIL K > ACCOUNT-COUNT
               MOVE K TO WHO
               IF ACCT-BOUNCES(K) > 0
                   MOVE NSF-FEE TO PICK
                   COMPUTE AMOUNT = BOUNCE-FEE * ACCT-BOUNCES(K)
                   PERFORM POST-FEE
               END-IF
               IF ACCT-KIND(K) = CHECKING
                  AND ACCT-BALANCE(K) < MINIMUM-BALANCE
                   MOVE LOW-BALANCE-FEE TO PICK
                   MOVE MAINTENANCE-FEE TO AMOUNT
                   PERFORM POST-FEE
               END-IF
               IF ACCT-BALANCE(K) < 0
                   MOVE OVERDRAFT-INTEREST TO PICK
                   COMPUTE CHARGE ROUNDED =
                           ACCT-BALANCE(K) * OVERDRAFT-DAILY-RATE
                   COMPUTE AMOUNT = 0 - CHARGE
                   IF AMOUNT > 0
                       PERFORM POST-FEE
                   END-IF
               END-IF
           END-PERFORM.

      *----------------------------------------------------------------
      * PHASE 5: a day's interest on every savings account in credit,
      * ROUNDED to the cent, paid out of the bank's INTEREST PAID.
      *----------------------------------------------------------------
       PAY-INTEREST.
           MOVE INTEREST TO NIGHT-KIND
           MOVE SAVINGS-INTEREST TO PICK
           MOVE INTEREST-PAID TO WHO
           PERFORM VARYING K FROM 6 BY 1 UNTIL K > ACCOUNT-COUNT
               IF ACCT-KIND(K) = SAVINGS AND ACCT-BALANCE(K) > 0
                   COMPUTE AMOUNT ROUNDED =
                           ACCT-BALANCE(K) * SAVINGS-DAILY-RATE
                   IF AMOUNT > 0
                       MOVE K TO WHOM
                       PERFORM POST-ONE
                   END-IF
               END-IF
           END-PERFORM.

      *----------------------------------------------------------------
      * PHASE 6: prove it. Every posting moves money from one account
      * to another, so the bank's grand total can't change. And the
      * customers' total has to be what they opened with, plus what
      * came in over the counter and the interest, less what went out
      * and the fees. The posted journal has to add up to the same
      * money, entry by entry.
      *----------------------------------------------------------------
       RECONCILE-THE-DAY.
           MOVE 0 TO CUSTOMER-SUM POSTED-SUM
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > ACCOUNT-COUNT
               ADD ACCT-BALANCE(K) TO CLOSING-TOTAL
               IF ACCT-KIND(K) NOT = BOOKS-OF-THE-BANK
                   ADD ACCT-BALANCE(K) TO CUSTOMER-SUM
               END-IF
           END-PERFORM
           MOVE CUSTOMER-SUM TO CUSTOMER-CLOSING
           MOVE CUSTOMER-OPENING TO SHOULD-BE
           ADD DEPOSITS-IN TO SHOULD-BE
           ADD INTEREST-CREDITED TO SHOULD-BE
           SUBTRACT WITHDRAWALS-OUT FROM SHOULD-BE
           SUBTRACT FEES-CHARGED FROM SHOULD-BE
      *    Posted or rejected, every line of the tape is in the
      *    journal once.
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > JOURNAL-LENGTH
               IF J-PHASE(K) = POSTING
                   ADD J-AMOUNT(K) TO POSTED-SUM
               END-IF
           END-PERFORM
           IF CLOSING-TOTAL = OPENING-TOTAL
              AND CUSTOMER-CLOSING = SHOULD-BE
              AND POSTED-SUM = TAPE-HASH
              AND POSTED-COUNT + REJECTED-COUNT = JOURNAL-LENGTH
               SET IN-BALANCE TO TRUE
           ELSE
               MOVE 0 TO BALANCED
           END-IF.

      *----------------------------------------------------------------
      * One posting: AMOUNT from WHO to WHOM, of kind PICK.
      *----------------------------------------------------------------
       POST-ONE.
           MOVE 0 TO BOUNCED
           COMPUTE AVAILABLE = ACCT-BALANCE(WHO) + ACCT-LIMIT(WHO)
           IF ACCT-KIND(WHO) NOT = BOOKS-OF-THE-BANK
              AND AMOUNT > AVAILABLE
               MOVE 1 TO BOUNCED
           END-IF
           PERFORM WRITE-JOURNAL.

      *    A fee is never refused.
       POST-FEE.
           MOVE 0 TO BOUNCED
           PERFORM WRITE-JOURNAL.

       WRITE-JOURNAL.
           IF JOURNAL-LENGTH < LONGEST-JOURNAL
               ADD 1 TO JOURNAL-LENGTH
               MOVE JOURNAL-LENGTH TO E
               MOVE NIGHT-KIND TO J-PHASE(E)
               MOVE PICK TO J-KIND(E)
               MOVE WHO TO J-FROM(E)
               MOVE WHOM TO J-TO(E)
               MOVE AMOUNT TO J-AMOUNT(E)
               MOVE BOUNCED TO J-REJECTED(E)
               IF BOUNCED = 0
                   SUBTRACT AMOUNT FROM ACCT-BALANCE(WHO)
                   ADD AMOUNT TO ACCT-BALANCE(WHOM)
                   ADD 1 TO POSTED-COUNT
                   PERFORM COUNT-IT
               ELSE
                   ADD 1 TO REJECTED-COUNT
                   ADD AMOUNT TO REJECTED-SUM
               END-IF
               MOVE ACCT-BALANCE(WHO) TO J-FROM-AFTER(E)
               MOVE ACCT-BALANCE(WHOM) TO J-TO-AFTER(E)
           END-IF.

      *    What crossed the counter, and what the bank took and paid.
       COUNT-IT.
           EVALUATE PICK
               WHEN DEPOSIT
                   ADD AMOUNT TO DEPOSITS-IN
               WHEN WITHDRAWAL
                   ADD AMOUNT TO WITHDRAWALS-OUT
               WHEN NSF-FEE
               WHEN LOW-BALANCE-FEE
               WHEN OVERDRAFT-INTEREST
                   ADD AMOUNT TO FEES-CHARGED
               WHEN SAVINGS-INTEREST
                   ADD AMOUNT TO INTEREST-CREDITED
           END-EVALUATE.

      *    Two small generators, Wichmann and Hill's first, glued into
      *    one number of up to nine digits.
       NEXT-RANDOM.
           COMPUTE SEED = FUNCTION MOD(SEED * 171, 30269)
           MOVE SEED TO HIGH-PART
           COMPUTE SEED = FUNCTION MOD(SEED * 171, 30269)
           COMPUTE RANDOM-NO = HIGH-PART * 9000
                             + FUNCTION MOD(SEED, 9000).
