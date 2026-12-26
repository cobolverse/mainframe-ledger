      *----------------------------------------------------------------
      * LEDGREC: the records PIC 9 SAVINGS & TRUST's nightly batch
      * hands back. LEDGER.cob has them in its LINKAGE SECTION, and
      * the GnuCOBOL driver in its WORKING-STORAGE.
      *----------------------------------------------------------------
      *    What the page asks for: which night, and how long its tape.
       01 RUN-CARD.
          05 NIGHT             PIC S9(9) COMP-5.
          05 TAPE-LENGTH       PIC S9(9) COMP-5.
      *    The accounts, and where each one stands.
       01 ACCOUNTS.
          05 ACCOUNT           OCCURS 12 TIMES.
             10 ACCT-NAME      PIC X(24).
             10 ACCT-KIND      PIC S9(4) COMP-5.
             10 ACCT-LIMIT     PIC S9(4)V99 COMP-5.
             10 ACCT-OPEN      PIC S9(6)V99 COMP-5.
             10 ACCT-BALANCE   PIC S9(6)V99 COMP-5.
             10 ACCT-BOUNCES   PIC S9(4) COMP-5.
      *    Every posting the night made, in the order it made them,
      *    with what both accounts held just after.
       01 JOURNAL.
          05 JOURNAL-LENGTH    PIC S9(9) COMP-5.
          05 J-LINE            OCCURS 400 TIMES.
             10 J-PHASE        PIC S9(4) COMP-5.
             10 J-KIND         PIC S9(4) COMP-5.
             10 J-FROM         PIC S9(4) COMP-5.
             10 J-TO           PIC S9(4) COMP-5.
             10 J-AMOUNT       PIC S9(6)V99 COMP-5.
             10 J-REJECTED     PIC S9(4) COMP-5.
             10 J-FROM-AFTER   PIC S9(6)V99 COMP-5.
             10 J-TO-AFTER     PIC S9(6)V99 COMP-5.
      *    The control totals that prove the night balanced.
       01 CONTROL-TOTALS.
          05 TAPE-READ         PIC S9(9) COMP-5.
          05 TAPE-HASH         PIC S9(7)V99 COMP-5.
          05 POSTED-COUNT      PIC S9(9) COMP-5.
          05 REJECTED-COUNT    PIC S9(9) COMP-5.
          05 REJECTED-SUM      PIC S9(7)V99 COMP-5.
          05 OPENING-TOTAL     PIC S9(7)V99 COMP-5.
          05 CLOSING-TOTAL     PIC S9(7)V99 COMP-5.
          05 CUSTOMER-OPENING  PIC S9(7)V99 COMP-5.
          05 CUSTOMER-CLOSING  PIC S9(7)V99 COMP-5.
          05 DEPOSITS-IN       PIC S9(7)V99 COMP-5.
          05 WITHDRAWALS-OUT   PIC S9(7)V99 COMP-5.
          05 FEES-CHARGED      PIC S9(7)V99 COMP-5.
          05 INTEREST-CREDITED PIC S9(7)V99 COMP-5.
          05 BALANCED          PIC S9(4) COMP-5.
             88 IN-BALANCE     VALUE 1.
