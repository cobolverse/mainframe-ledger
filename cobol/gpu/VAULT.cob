       IDENTIFICATION DIVISION.
       PROGRAM-ID. VAULT.
      *----------------------------------------------------------------
      * The last pass: the screen. Ledger paper behind everything, a
      * ring for every account, sized by what it holds, and the trails
      * that FLOW and SPARK left in the picture called TRAIL.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 GRID                 COMP-1 VALUE 0.10.
          88 GRID-RANGE        VALUE 0.02 THRU 0.5.
       01 SCANLINES            COMP-1 VALUE 0.10.
          88 SCANLINES-RANGE   VALUE 0 THRU 0.6.
       01 RING-WIDTH           COMP-1 VALUE 0.006.
          88 RING-WIDTH-RANGE  VALUE 0.001 THRU 0.03.
       LOCAL-STORAGE SECTION.
       01 K                    PIC S9(4) COMP-5.
       01 ROW-NO               PIC S9(9) COMP-5.
       01 COL-NO               PIC S9(9) COMP-5.
       01 VX                   COMP-1.
       01 VY                   COMP-1.
       01 DX                   COMP-1.
       01 DY                   COMP-1.
       01 D                    COMP-1.
       01 R                    COMP-1.
       01 EDGE                 COMP-1.
       01 HALO                 COMP-1.
       01 LINE-GLOW            COMP-1.
       01 INK-R                COMP-1.
       01 INK-G                COMP-1.
       01 INK-B                COMP-1.
       01 SUM-R                COMP-1.
       01 SUM-G                COMP-1.
       01 SUM-B                COMP-1.
       LINKAGE SECTION.
       01 FRAME.
          05 SCREEN-W          COMP-1.
          05 SCREEN-H          COMP-1.
          05 CLOCK             COMP-1.
       01 SPOTS.
          05 SPOT              OCCURS 12 TIMES.
             10 SPOT-X         COMP-1.
             10 SPOT-Y         COMP-1.
             10 SPOT-SIZE      COMP-1.
             10 SPOT-HEAT      COMP-1.
      *    What kind each account is, whether it is overdrawn, and
      *    how recently it bounced something.
       01 SPOT-LOOKS.
          05 SPOT-LOOK         OCCURS 12 TIMES.
             10 SPOT-KIND      COMP-1.
             10 SPOT-OVERDRAWN COMP-1.
             10 SPOT-BOUNCE    COMP-1.
       01 TRAIL.
          05 TRAIL-ROW         OCCURS 8192 TIMES.
             10 TRAIL-DOT      OCCURS 8192 TIMES.
                15 TRAIL-R     COMP-1.
                15 TRAIL-G     COMP-1.
                15 TRAIL-B     COMP-1.
       01 PIXEL.
          05 PIXEL-X           COMP-1.
          05 PIXEL-Y           COMP-1.
       01 COLOR-OUT.
          05 OUT-R             COMP-1.
          05 OUT-G             COMP-1.
          05 OUT-B             COMP-1.
       PROCEDURE DIVISION USING FRAME SPOTS SPOT-LOOKS TRAIL PIXEL
                                COLOR-OUT.
       MAIN-LINE.
      *    Vault space: the screen's height goes from -1 to 1.
           COMPUTE VX = (PIXEL-X * 2 - SCREEN-W) / SCREEN-H
           COMPUTE VY = (PIXEL-Y * 2 - SCREEN-H) / SCREEN-H
           PERFORM LEDGER-PAPER
           PERFORM VARYING K FROM 1 BY 1 UNTIL K > 12
               PERFORM ONE-ACCOUNT
           END-PERFORM
           COMPUTE COL-NO = PIXEL-X + 0.5
           COMPUTE ROW-NO = PIXEL-Y + 0.5
           ADD TRAIL-R(ROW-NO, COL-NO) TO SUM-R
           ADD TRAIL-G(ROW-NO, COL-NO) TO SUM-G
           ADD TRAIL-B(ROW-NO, COL-NO) TO SUM-B
      *    Bright things saturate softly, as phosphor does.
           COMPUTE OUT-R = 1 - FUNCTION EXP(0 - SUM-R)
           COMPUTE OUT-G = 1 - FUNCTION EXP(0 - SUM-G)
           COMPUTE OUT-B = 1 - FUNCTION EXP(0 - SUM-B)
      *    And a CRT's scanlines on top.
           COMPUTE LINE-GLOW = 1 - SCANLINES * (0.5 + 0.5
                   * FUNCTION SIN(PIXEL-Y * 3.14159))
           COMPUTE OUT-R = OUT-R * LINE-GLOW
           COMPUTE OUT-G = OUT-G * LINE-GLOW
           COMPUTE OUT-B = OUT-B * LINE-GLOW
           GOBACK.

      *    Green-bar paper: faint rules, a darker edge.
       LEDGER-PAPER.
           COMPUTE DX = FUNCTION ABS(FUNCTION MOD(VX + 10, GRID)
                                     - GRID / 2)
           COMPUTE DY = FUNCTION ABS(FUNCTION MOD(VY + 10, GRID)
                                     - GRID / 2)
           COMPUTE EDGE = FUNCTION MAX(0,
                   1 - FUNCTION MIN(GRID / 2 - DX, GRID / 2 - DY)
                   * SCREEN-H * 0.9)
           COMPUTE D = VX * VX * 0.25 + VY * VY * 0.6
           COMPUTE SUM-R = 0.010 + 0.010 * EDGE
           COMPUTE SUM-G = 0.030 + 0.045 * EDGE
           COMPUTE SUM-B = 0.030 + 0.030 * EDGE
           COMPUTE SUM-R = SUM-R * (1 - D * 0.7)
           COMPUTE SUM-G = SUM-G * (1 - D * 0.7)
           COMPUTE SUM-B = SUM-B * (1 - D * 0.7).

       ONE-ACCOUNT.
           COMPUTE DX = VX - SPOT-X(K)
           COMPUTE DY = VY - SPOT-Y(K)
           COMPUTE D = FUNCTION SQRT(DX * DX + DY * DY)
           MOVE SPOT-SIZE(K) TO R
           EVALUATE SPOT-KIND(K)
      *        The bank's own books: old gold.
               WHEN 9
                   MOVE 1.00 TO INK-R MOVE 0.78 TO INK-G
                   MOVE 0.35 TO INK-B
      *        Businesses: blue.
               WHEN 3
                   MOVE 0.35 TO INK-R MOVE 0.55 TO INK-G
                   MOVE 1.00 TO INK-B
      *        Savings: teal.
               WHEN 2
                   MOVE 0.20 TO INK-R MOVE 0.95 TO INK-G
                   MOVE 0.85 TO INK-B
      *        Checking: phosphor green.
               WHEN OTHER
                   MOVE 0.30 TO INK-R MOVE 1.00 TO INK-G
                   MOVE 0.40 TO INK-B
           END-EVALUATE
           IF SPOT-OVERDRAWN(K) > 0
               MOVE 1.00 TO INK-R MOVE 0.20 TO INK-G
               MOVE 0.15 TO INK-B
           END-IF
      *    The ring, a faint fill, and a halo that flares when money
      *    comes or goes.
           COMPUTE EDGE = (D - R) / RING-WIDTH
           COMPUTE EDGE = FUNCTION EXP(0 - EDGE * EDGE) * 0.9
           IF D < R
               ADD 0.05 TO EDGE
           END-IF
           COMPUTE HALO = (SPOT-HEAT(K) * 0.5 + 0.06)
                   * FUNCTION EXP((R - D) * 14)
           IF D < R
               COMPUTE HALO = SPOT-HEAT(K) * 0.5 + 0.06
           END-IF
           COMPUTE HALO = HALO * 0.35
           ADD SPOT-BOUNCE(K) TO HALO
           COMPUTE SUM-R = SUM-R + (EDGE + HALO) * INK-R
           COMPUTE SUM-G = SUM-G + (EDGE + HALO) * INK-G
           COMPUTE SUM-B = SUM-B + (EDGE + HALO) * INK-B
           IF SPOT-BOUNCE(K) > 0
               COMPUTE SUM-R = SUM-R + SPOT-BOUNCE(K)
                       * FUNCTION EXP((R - D) * 8)
           END-IF.
