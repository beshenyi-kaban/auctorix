       IDENTIFICATION DIVISION.
       PROGRAM-ID.    AUCRECN.
      ******************************************************************
      *  AUCRECN - T+1 reconciliation against the FedWire / DTC        *
      *  settlement confirmation feed.                                 *
      *                                                                 *
      *  Inputs:                                                       *
      *    SETOUT  - the settlement file produced by AUCSETL           *
      *    CONFIRM - the inbound confirmation feed (one record per     *
      *              dealer/CUSIP combination, fixed format)           *
      *  Output:                                                       *
      *    BREAK   - exception report; one row per unmatched leg       *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SET-IN  ASSIGN TO SETOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT CONFIRM ASSIGN TO CONFIRM
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY  IS CF-KEY.
           SELECT BREAK   ASSIGN TO BREAKRPT
               ORGANIZATION IS SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  SET-IN RECORD CONTAINS 320 CHARACTERS.
       01  ST-REC.
           05  ST-AUCTION-ID          PIC X(12).
           05  ST-DEALER-ID           PIC X(8).
           05  ST-CUSIP               PIC X(9).
           05  ST-FACE-AMT            PIC S9(13)V99 COMP-3.
           05  ST-PRICE               PIC S9(3)V9(6) COMP-3.
           05  ST-ACCRUED             PIC S9(11)V99 COMP-3.
           05  ST-PROCEEDS            PIC S9(13)V99 COMP-3.
           05  ST-ISSUE-DATE          PIC X(10).
           05  ST-VALUE-DATE          PIC X(10).
           05  ST-FILLER              PIC X(241).

       FD  CONFIRM RECORD CONTAINS 200 CHARACTERS.
       01  CF-REC.
           05  CF-KEY.
              10  CF-DEALER-ID        PIC X(8).
              10  CF-CUSIP            PIC X(9).
           05  CF-PROCEEDS            PIC S9(13)V99 COMP-3.
           05  CF-ACCRUED             PIC S9(11)V99 COMP-3.
           05  CF-FACE                PIC S9(13)V99 COMP-3.
           05  CF-VALUE-DATE          PIC X(10).
           05  CF-WIRE-REF            PIC X(20).
           05  CF-FILLER              PIC X(132).

       FD  BREAK RECORD CONTAINS 132 CHARACTERS.
       01  BR-LINE                    PIC X(132).

       WORKING-STORAGE SECTION.
       01  WS-EOF                     PIC X(01) VALUE 'N'.
           88  WS-EOF-Y                        VALUE 'Y'.
       01  WS-DIFF                    PIC S9(13)V99 COMP-3.
       01  WS-TOLERANCE               PIC S9(5)V99   COMP-3 VALUE 0.05.
       01  WS-MATCHED                 PIC 9(09)      VALUE 0.
       01  WS-BREAKS                  PIC 9(09)      VALUE 0.

       01  WS-BR-LINE.
           05  BR-AUC                 PIC X(12).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  BR-DLR                 PIC X(08).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  BR-CUSIP               PIC X(09).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  BR-EXPECTED            PIC -ZZZ,ZZZ,ZZZ,ZZ9.99.
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  BR-ACTUAL              PIC -ZZZ,ZZZ,ZZZ,ZZ9.99.
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  BR-DIFF                PIC -ZZZ,ZZZ,ZZZ,ZZ9.99.
           05  FILLER                 PIC X(50) VALUE SPACES.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT  SET-IN CONFIRM
                OUTPUT BREAK
           PERFORM UNTIL WS-EOF-Y
              READ SET-IN
                 AT END SET WS-EOF-Y TO TRUE
              END-READ
              IF NOT WS-EOF-Y
                 PERFORM 1000-MATCH-ONE
              END-IF
           END-PERFORM
           DISPLAY 'AUCRECN matched=' WS-MATCHED
                   ' breaks='        WS-BREAKS
           CLOSE SET-IN CONFIRM BREAK
           GOBACK.

       1000-MATCH-ONE.
           MOVE ST-DEALER-ID TO CF-DEALER-ID
           MOVE ST-CUSIP     TO CF-CUSIP
           READ CONFIRM
              INVALID KEY
                 PERFORM 8000-EMIT-BREAK
                 EXIT PARAGRAPH
           END-READ
           COMPUTE WS-DIFF = ST-PROCEEDS - CF-PROCEEDS
           IF FUNCTION ABS (WS-DIFF) <= WS-TOLERANCE
              ADD 1 TO WS-MATCHED
           ELSE
              ADD 1 TO WS-BREAKS
              PERFORM 8000-EMIT-BREAK
           END-IF.

       8000-EMIT-BREAK.
           MOVE ST-AUCTION-ID TO BR-AUC
           MOVE ST-DEALER-ID  TO BR-DLR
           MOVE ST-CUSIP      TO BR-CUSIP
           MOVE ST-PROCEEDS   TO BR-EXPECTED
           MOVE CF-PROCEEDS   TO BR-ACTUAL
           MOVE WS-DIFF       TO BR-DIFF
           WRITE BR-LINE FROM WS-BR-LINE.
