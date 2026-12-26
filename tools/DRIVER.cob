       IDENTIFICATION DIVISION.
       PROGRAM-ID. DRIVER.
      *----------------------------------------------------------------
      * Runs LEDGER under GnuCOBOL for each NIGHT on the command line
      * and prints what it left behind, in the lines that
      * tools/run-js.mjs prints from cobgl. Every amount is printed
      * in cents, so the two have to agree to the cent.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 ARG                  PIC X(20).
       01 K                    PIC S9(9) COMP-5.
       01 CENTS                PIC S9(9) COMP-5.
       01 SHOWN                PIC +9(9).
       01 SHOWN-2              PIC +9(9).
       01 SHOWN-3              PIC +9(9).
       01 NO-2                 PIC 99.
       01 NO-3                 PIC 999.
       01 NO-4                 PIC 9999.
       01 FROM-2               PIC 99.
       01 TO-2                 PIC 99.
       01 DIGIT-1              PIC 9.
       01 DIGIT-2              PIC 9.
       01 DIGIT-3              PIC 9.
       01 SHOWN-NIGHT          PIC 9(9).
       01 LABEL-TEXT           PIC X(18).
           COPY LEDGREC.
       PROCEDURE DIVISION.
       MAIN-LINE.
           PERFORM UNTIL 1 = 0
               MOVE SPACES TO ARG
               ACCEPT ARG FROM ARGUMENT-VALUE
               IF ARG = SPACES
                   STOP RUN
               END-IF
               COMPUTE NIGHT = FUNCTION NUMVAL(ARG)
               MOVE 240 TO TAPE-LENGTH
               CALL "LEDGER" USING RUN-CARD ACCOUNTS JOURNAL
                                   CONTROL-TOTALS
               PERFORM PRINT-NIGHT
           END-PERFORM.

       PRINT-NIGHT.
           MOVE NIGHT TO SHOWN-NIGHT
           DISPLAY "NIGHT " SHOWN-NIGHT
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 12
               MOVE K TO NO-2
               COMPUTE CENTS = ACCT-OPEN(K) * 100
               MOVE CENTS TO SHOWN
               COMPUTE CENTS = ACCT-BALANCE(K) * 100
               MOVE CENTS TO SHOWN-2
               MOVE ACCT-BOUNCES(K) TO NO-4
               DISPLAY "ACCT " NO-2 " " ACCT-NAME(K) " " SHOWN " "
                       SHOWN-2 " " NO-4
           END-PERFORM
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > JOURNAL-LENGTH
               MOVE K TO NO-3
               MOVE J-PHASE(K) TO DIGIT-1
               MOVE J-KIND(K) TO DIGIT-2
               MOVE J-FROM(K) TO FROM-2
               MOVE J-TO(K) TO TO-2
               MOVE J-REJECTED(K) TO DIGIT-3
               COMPUTE CENTS = J-AMOUNT(K) * 100
               MOVE CENTS TO SHOWN
               COMPUTE CENTS = J-FROM-AFTER(K) * 100
               MOVE CENTS TO SHOWN-2
               COMPUTE CENTS = J-TO-AFTER(K) * 100
               MOVE CENTS TO SHOWN-3
               DISPLAY "J " NO-3 " " DIGIT-1 " " DIGIT-2 " " FROM-2 " "
                       TO-2 " " SHOWN " " DIGIT-3 " " SHOWN-2 " "
                       SHOWN-3
           END-PERFORM
           MOVE TAPE-READ TO CENTS
           MOVE "TAPE-READ" TO LABEL-TEXT PERFORM PRINT-TOTAL
           MOVE POSTED-COUNT TO CENTS
           MOVE "POSTED-COUNT" TO LABEL-TEXT PERFORM PRINT-TOTAL
           MOVE REJECTED-COUNT TO CENTS
           MOVE "REJECTED-COUNT" TO LABEL-TEXT PERFORM PRINT-TOTAL
           MOVE BALANCED TO CENTS
           MOVE "BALANCED" TO LABEL-TEXT PERFORM PRINT-TOTAL
           COMPUTE CENTS = TAPE-HASH * 100
           MOVE "TAPE-HASH" TO LABEL-TEXT PERFORM PRINT-TOTAL
           COMPUTE CENTS = REJECTED-SUM * 100
           MOVE "REJECTED-SUM" TO LABEL-TEXT PERFORM PRINT-TOTAL
           COMPUTE CENTS = OPENING-TOTAL * 100
           MOVE "OPENING-TOTAL" TO LABEL-TEXT PERFORM PRINT-TOTAL
           COMPUTE CENTS = CLOSING-TOTAL * 100
           MOVE "CLOSING-TOTAL" TO LABEL-TEXT PERFORM PRINT-TOTAL
           COMPUTE CENTS = CUSTOMER-OPENING * 100
           MOVE "CUSTOMER-OPENING" TO LABEL-TEXT PERFORM PRINT-TOTAL
           COMPUTE CENTS = CUSTOMER-CLOSING * 100
           MOVE "CUSTOMER-CLOSING" TO LABEL-TEXT PERFORM PRINT-TOTAL
           COMPUTE CENTS = DEPOSITS-IN * 100
           MOVE "DEPOSITS-IN" TO LABEL-TEXT PERFORM PRINT-TOTAL
           COMPUTE CENTS = WITHDRAWALS-OUT * 100
           MOVE "WITHDRAWALS-OUT" TO LABEL-TEXT PERFORM PRINT-TOTAL
           COMPUTE CENTS = FEES-CHARGED * 100
           MOVE "FEES-CHARGED" TO LABEL-TEXT PERFORM PRINT-TOTAL
           COMPUTE CENTS = INTEREST-CREDITED * 100
           MOVE "INTEREST-CREDITED" TO LABEL-TEXT PERFORM PRINT-TOTAL.

       PRINT-TOTAL.
           MOVE CENTS TO SHOWN
           DISPLAY "T " LABEL-TEXT " " SHOWN.
