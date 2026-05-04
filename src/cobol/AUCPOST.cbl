       IDENTIFICATION DIVISION.
       PROGRAM-ID.    AUCPOST.
      ******************************************************************
      *  AUCPOST - Generate the GL feed for settled auctions.          *
      *                                                                 *
      *  For each settled record on SETOUT, generate the following     *
      *  journal entries (per leg):                                    *
      *                                                                 *
      *    DR  Cash / FRB clearing            (proceeds)               *
      *    CR  Debt outstanding               (face amount)            *
      *    CR  Premium / DR Discount          (face - face*price/100)  *
      *    CR  Accrued interest payable       (accrued)                *
      *                                                                 *
      *  Sub-cent residuals are accumulated in WS-RESIDUAL and posted  *
      *  to the rounding account at end of run.                        *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SET-IN  ASSIGN TO SETIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT GL-OUT  ASSIGN TO GLOUT
               ORGANIZATION IS SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  SET-IN
           RECORD CONTAINS 320 CHARACTERS.
       01  SETTLE-RECORD.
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
       FD  GL-OUT
           RECORD CONTAINS 200 CHARACTERS.
           COPY GLREC.

       WORKING-STORAGE SECTION.
       01  WS-EOF                     PIC X(01) VALUE 'N'.
           88  WS-EOF-Y                        VALUE 'Y'.
       01  WS-LINE-NO                 PIC 9(05) VALUE 0.
       01  WS-BATCH-ID                PIC X(12).
       01  WS-JOURNAL-ID              PIC X(16).
       01  WS-DISCOUNT                PIC S9(13)V99 COMP-3.
       01  WS-PREMIUM                 PIC S9(13)V99 COMP-3.
       01  WS-RESIDUAL                PIC S9(13)V99 COMP-3 VALUE 0.
       01  WS-DR-SUM                  PIC S9(13)V99 COMP-3.
       01  WS-CR-SUM                  PIC S9(13)V99 COMP-3.
       01  WS-FACE-VALUE-PRICED       PIC S9(13)V99 COMP-3.

           COPY CONST.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT  SET-IN
                OUTPUT GL-OUT
           ACCEPT WS-BATCH-ID FROM DATE
           PERFORM UNTIL WS-EOF-Y
              READ SET-IN
                 AT END SET WS-EOF-Y TO TRUE
              END-READ
              IF NOT WS-EOF-Y
                 PERFORM 1000-POST-ONE
              END-IF
           END-PERFORM
           PERFORM 9000-RESIDUAL
           CLOSE SET-IN GL-OUT
           GOBACK.

       1000-POST-ONE.
           STRING ST-AUCTION-ID DELIMITED BY SPACE
                  '-'           DELIMITED BY SIZE
                  ST-DEALER-ID  DELIMITED BY SPACE
               INTO WS-JOURNAL-ID
           END-STRING
           MOVE 0 TO WS-LINE-NO
           MOVE 0 TO WS-DR-SUM
           MOVE 0 TO WS-CR-SUM

           COMPUTE WS-FACE-VALUE-PRICED =
               ST-FACE-AMT * ST-PRICE / 100
           IF WS-FACE-VALUE-PRICED < ST-FACE-AMT
               COMPUTE WS-DISCOUNT =
                   ST-FACE-AMT - WS-FACE-VALUE-PRICED
               MOVE 0 TO WS-PREMIUM
           ELSE
               COMPUTE WS-PREMIUM  =
                   WS-FACE-VALUE-PRICED - ST-FACE-AMT
               MOVE 0 TO WS-DISCOUNT
           END-IF

      *    DR Cash for proceeds
           PERFORM 5000-EMIT-DR
              USING K-ACCT-PROCEEDS ST-PROCEEDS

      *    CR Debt outstanding for face
           PERFORM 5500-EMIT-CR
              USING K-ACCT-DEBT-OUTSTAND ST-FACE-AMT

      *    Discount or premium balancing leg
           IF WS-DISCOUNT > 0
              PERFORM 5000-EMIT-DR
                 USING K-ACCT-DISCOUNT WS-DISCOUNT
           END-IF
           IF WS-PREMIUM > 0
              PERFORM 5500-EMIT-CR
                 USING K-ACCT-PREMIUM WS-PREMIUM
           END-IF

      *    Accrued interest payable
           IF ST-ACCRUED > 0
              PERFORM 5500-EMIT-CR
                 USING K-ACCT-ACCRUED-INT ST-ACCRUED
           END-IF

      *    Track imbalance
           ADD WS-DR-SUM TO WS-RESIDUAL
           SUBTRACT WS-CR-SUM FROM WS-RESIDUAL.

       5000-EMIT-DR.
           ENTRY '5000-EMIT-DR' USING K-ACCT-PROCEEDS ST-PROCEEDS
           ADD 1 TO WS-LINE-NO
           MOVE WS-BATCH-ID    TO GL-BATCH-ID
           MOVE WS-JOURNAL-ID  TO GL-JOURNAL-ID
           MOVE WS-LINE-NO     TO GL-LINE-NO
           MOVE ST-VALUE-DATE  TO GL-VALUE-DATE
           MOVE ST-VALUE-DATE  TO GL-POST-DATE
           MOVE 'D'            TO GL-DR-CR
           MOVE K-CCY-USD      TO GL-CCY
           MOVE ST-AUCTION-ID  TO GL-AUCTION-ID
           MOVE ST-DEALER-ID   TO GL-DEALER-ID
           ADD GL-AMOUNT       TO WS-DR-SUM
           WRITE GL-RECORD.

       5500-EMIT-CR.
           ADD 1 TO WS-LINE-NO
           MOVE WS-BATCH-ID    TO GL-BATCH-ID
           MOVE WS-JOURNAL-ID  TO GL-JOURNAL-ID
           MOVE WS-LINE-NO     TO GL-LINE-NO
           MOVE ST-VALUE-DATE  TO GL-VALUE-DATE
           MOVE ST-VALUE-DATE  TO GL-POST-DATE
           MOVE 'C'            TO GL-DR-CR
           MOVE K-CCY-USD      TO GL-CCY
           MOVE ST-AUCTION-ID  TO GL-AUCTION-ID
           MOVE ST-DEALER-ID   TO GL-DEALER-ID
           ADD GL-AMOUNT       TO WS-CR-SUM
           WRITE GL-RECORD.

       9000-RESIDUAL.
           IF WS-RESIDUAL = 0
              EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-LINE-NO
           MOVE WS-BATCH-ID         TO GL-BATCH-ID
           MOVE 'RESIDUAL'          TO GL-JOURNAL-ID
           MOVE WS-LINE-NO          TO GL-LINE-NO
           MOVE K-ACCT-RESIDUAL     TO GL-ACCOUNT
           MOVE K-CCY-USD           TO GL-CCY
           MOVE WS-RESIDUAL         TO GL-AMOUNT
           IF WS-RESIDUAL > 0
               MOVE 'C' TO GL-DR-CR
           ELSE
               MOVE 'D' TO GL-DR-CR
           END-IF
           WRITE GL-RECORD.
