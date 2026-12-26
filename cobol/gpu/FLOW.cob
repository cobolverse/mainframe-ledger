       IDENTIFICATION DIVISION.
       PROGRAM-ID. FLOW.
      *----------------------------------------------------------------
      * A vertex program, CALLed once for every particle: 48 of them
      * for each line of the journal. A particle leaves the account
      * the money comes from when the batch posts that line, and
      * arrives at the other account TRAVEL seconds later, on an arc.
      * More money, more particles. A rejected posting gets halfway,
      * turns red and goes home.
      *
      * The amounts here are only for the picture, so they are
      * COMP-1. The money itself was worked out to the cent by
      * LEDGER.cob, and its balances are what the page prints.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       78 PER-LINE             VALUE 48.
       01 TRAVEL               COMP-1 VALUE 1.4.
          88 TRAVEL-RANGE      VALUE 0.3 THRU 4.
       01 BEND                 COMP-1 VALUE 0.32.
          88 BEND-RANGE        VALUE -1 THRU 1.
       01 SPREAD               COMP-1 VALUE 0.035.
          88 SPREAD-RANGE      VALUE 0 THRU 0.2.
       01 SPARK-SIZE           COMP-1 VALUE 7.
          88 SPARK-SIZE-RANGE  VALUE 1 THRU 24.
       LOCAL-STORAGE SECTION.
       01 LINE-NO              PIC S9(9) COMP-5.
       01 NTH                  PIC S9(9) COMP-5.
       01 A                    PIC S9(4) COMP-5.
       01 B                    PIC S9(4) COMP-5.
       01 KIND                 PIC S9(4) COMP-5.
       01 HOW-MANY             COMP-1.
       01 T                    COMP-1.
       01 U                    COMP-1.
       01 AX                   COMP-1.
       01 AY                   COMP-1.
       01 BX                   COMP-1.
       01 BY-Y                 COMP-1.
       01 CX                   COMP-1.
       01 CY                   COMP-1.
       01 X                    COMP-1.
       01 Y                    COMP-1.
       01 WIGGLE               COMP-1.
       01 FADE-IN-OUT          COMP-1.
       LINKAGE SECTION.
       01 FRAME.
          05 SCREEN-W          COMP-1.
          05 SCREEN-H          COMP-1.
          05 CLOCK             COMP-1.
      *    From the page: where each account sits on the screen...
       01 SPOTS.
          05 SPOT              OCCURS 12 TIMES.
             10 SPOT-X         COMP-1.
             10 SPOT-Y         COMP-1.
             10 SPOT-SIZE      COMP-1.
             10 SPOT-HEAT      COMP-1.
      *    ...and every line of the journal, with when it posts.
       01 FLOWS.
          05 FLOW-LINE         OCCURS 400 TIMES.
             10 FLOW-FROM      COMP-1.
             10 FLOW-TO        COMP-1.
             10 FLOW-AT        COMP-1.
             10 FLOW-SIZE      COMP-1.
       01 LOOKS.
          05 LOOK              OCCURS 400 TIMES.
             10 LOOK-KIND      COMP-1.
             10 LOOK-REJECTED  COMP-1.
       01 VERTEX.
          05 VERTEX-NO         PIC S9(9) COMP-5.
       01 PLACE.
          05 PLACE-X           COMP-1.
          05 PLACE-Y           COMP-1.
       01 POINT-SIZE           COMP-1.
       01 TINT.
          05 TINT-R            COMP-1.
          05 TINT-G            COMP-1.
          05 TINT-B            COMP-1.
          05 TINT-A            COMP-1.
       PROCEDURE DIVISION USING FRAME SPOTS FLOWS LOOKS VERTEX PLACE
                                POINT-SIZE TINT.
       PLACE-A-PARTICLE.
           COMPUTE LINE-NO = VERTEX-NO / PER-LINE + 1
           COMPUTE NTH = FUNCTION MOD(VERTEX-NO, PER-LINE)
      *    Out of sight unless it is on its way.
           MOVE 9 TO PLACE-X PLACE-Y
           MOVE 0 TO POINT-SIZE TINT-A
      *    FLOW-SIZE is 0 for a cent and 1 for ten thousand dollars.
           COMPUTE HOW-MANY = 6 + 42 * FLOW-SIZE(LINE-NO)
           IF NTH < HOW-MANY AND FLOW-FROM(LINE-NO) > 0
               COMPUTE T = (CLOCK - FLOW-AT(LINE-NO)
                            - NTH * 0.011) / TRAVEL
               IF T > 0 AND T < 1
                   PERFORM ON-THE-WAY
               END-IF
           END-IF
           GOBACK.

       ON-THE-WAY.
           MOVE FLOW-FROM(LINE-NO) TO A
           MOVE FLOW-TO(LINE-NO) TO B
           MOVE LOOK-KIND(LINE-NO) TO KIND
           MOVE SPOT-X(A) TO AX
           MOVE SPOT-Y(A) TO AY
           MOVE SPOT-X(B) TO BX
           MOVE SPOT-Y(B) TO BY-Y
      *    Eased, so a transfer leaves slowly and lands softly.
           COMPUTE U = T * T * (3 - 2 * T)
           IF LOOK-REJECTED(LINE-NO) > 0
               COMPUTE U = 0.55 * (1 - FUNCTION ABS(2 * U - 1))
           END-IF
      *    The control point of the arc is off to one side, and each
      *    particle's arc is a little different.
           COMPUTE WIGGLE = FUNCTION SIN(NTH * 12.9898
                                         + LINE-NO * 78.233)
           COMPUTE CX = (AX + BX) / 2 - (BY-Y - AY) * BEND
                        + WIGGLE * SPREAD * 4
           COMPUTE CY = (AY + BY-Y) / 2 + (BX - AX) * BEND
                        + FUNCTION COS(NTH * 4.1414) * SPREAD * 4
           COMPUTE X = (1 - U) ** 2 * AX + 2 * (1 - U) * U * CX
                     + U ** 2 * BX
           COMPUTE Y = (1 - U) ** 2 * AY + 2 * (1 - U) * U * CY
                     + U ** 2 * BY-Y
           COMPUTE PLACE-X = X * SCREEN-H / SCREEN-W
           MOVE Y TO PLACE-Y
           COMPUTE FADE-IN-OUT = FUNCTION MIN(1, T * 6, (1 - T) * 4)
           COMPUTE POINT-SIZE = SPARK-SIZE * SCREEN-H / 900
                              * (0.6 + 0.4 * FUNCTION ABS(WIGGLE))
           COMPUTE TINT-A = FADE-IN-OUT * 0.9
           PERFORM CHOOSE-INK
           IF LOOK-REJECTED(LINE-NO) > 0 AND T > 0.5
               MOVE 1.00 TO TINT-R
               MOVE 0.16 TO TINT-G
               MOVE 0.12 TO TINT-B
               COMPUTE POINT-SIZE = POINT-SIZE * 1.6
           END-IF.

      *    The colour says what kind of posting it is.
       CHOOSE-INK.
           EVALUATE KIND
      *        Deposits: phosphor green, in from the vault.
               WHEN 1
                   MOVE 0.25 TO TINT-R MOVE 1.00 TO TINT-G
                   MOVE 0.45 TO TINT-B
      *        Withdrawals: amber, out to the vault.
               WHEN 2
                   MOVE 1.00 TO TINT-R MOVE 0.62 TO TINT-G
                   MOVE 0.10 TO TINT-B
      *        Transfers between customers: cyan.
               WHEN 3
                   MOVE 0.20 TO TINT-R MOVE 0.80 TO TINT-G
                   MOVE 1.00 TO TINT-B
      *        Bills paid to a business: blue.
               WHEN 4
                   MOVE 0.35 TO TINT-R MOVE 0.45 TO TINT-G
                   MOVE 1.00 TO TINT-B
      *        Paychecks: violet.
               WHEN 5
                   MOVE 0.75 TO TINT-R MOVE 0.40 TO TINT-G
                   MOVE 1.00 TO TINT-B
      *        Interest: gold.
               WHEN 9
                   MOVE 1.00 TO TINT-R MOVE 0.85 TO TINT-G
                   MOVE 0.30 TO TINT-B
      *        Every kind of fee: hot pink, to the bank.
               WHEN OTHER
                   MOVE 1.00 TO TINT-R MOVE 0.25 TO TINT-G
                   MOVE 0.55 TO TINT-B
           END-EVALUATE.
