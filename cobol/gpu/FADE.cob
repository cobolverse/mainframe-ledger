       IDENTIFICATION DIVISION.
       PROGRAM-ID. FADE.
      *----------------------------------------------------------------
      * The first pass of a frame: what the particles drew last frame,
      * a little dimmer, so that every transfer leaves a trail.
      *----------------------------------------------------------------
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 AFTERGLOW            COMP-1 VALUE 0.86.
          88 AFTERGLOW-RANGE   VALUE 0 THRU 0.97.
       LOCAL-STORAGE SECTION.
       01 ROW-NO               PIC S9(9) COMP-5.
       01 COL-NO               PIC S9(9) COMP-5.
       LINKAGE SECTION.
       01 LAST-FRAME.
          05 LAST-ROW          OCCURS 8192 TIMES.
             10 LAST-DOT       OCCURS 8192 TIMES.
                15 LAST-R      COMP-1.
                15 LAST-G      COMP-1.
                15 LAST-B      COMP-1.
       01 PIXEL.
          05 PIXEL-X           COMP-1.
          05 PIXEL-Y           COMP-1.
       01 COLOR-OUT.
          05 OUT-R             COMP-1.
          05 OUT-G             COMP-1.
          05 OUT-B             COMP-1.
       PROCEDURE DIVISION USING LAST-FRAME PIXEL COLOR-OUT.
       MAIN-LINE.
           COMPUTE COL-NO = PIXEL-X + 0.5
           COMPUTE ROW-NO = PIXEL-Y + 0.5
           COMPUTE OUT-R = LAST-R(ROW-NO, COL-NO) * AFTERGLOW
           COMPUTE OUT-G = LAST-G(ROW-NO, COL-NO) * AFTERGLOW
           COMPUTE OUT-B = LAST-B(ROW-NO, COL-NO) * AFTERGLOW
           GOBACK.
