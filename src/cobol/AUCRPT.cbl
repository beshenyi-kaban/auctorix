       IDENTIFICATION DIVISION.
       PROGRAM-ID.    AUCRPT.
      ******************************************************************
      *  AUCRPT - Auction results announcement and per-bidder advice. *
      *                                                                 *
      *  Produces three deliverables:                                  *
      *    1. RESULT  - the public auction results press release       *
      *    2. ADVICE  - per-dealer awarded-bid advice (one row each)   *
      *    3. TRACE   - TRACE-formatted record for FINRA dissemination *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BID-AWD ASSIGN TO BIDAWD
               ORGANIZATION IS SEQUENTIAL.
           SELECT AUC-MSTR ASSIGN TO AUCMSTR
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY  IS AUC-ID.
           SELECT RPT-RESULT ASSIGN TO RESULT
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-ADVICE ASSIGN TO ADVICE
               ORGANIZATION IS SEQUENTIAL.
           SELECT RPT-TRACE  ASSIGN TO TRACE
               ORGANIZATION IS SEQUENTIAL.

       DATA DIVISION.
       FILE SECTION.
       FD  BID-AWD RECORD CONTAINS 256 CHARACTERS.
           COPY BIDREC.
       FD  AUC-MSTR.
           COPY AUCREC.
       FD  RPT-RESULT RECORD CONTAINS 132 CHARACTERS.
       01  RP-LINE                    PIC X(132).
       FD  RPT-ADVICE RECORD CONTAINS 132 CHARACTERS.
       01  AD-LINE                    PIC X(132).
       FD  RPT-TRACE  RECORD CONTAINS 200 CHARACTERS.
       01  TR-LINE                    PIC X(200).

       WORKING-STORAGE SECTION.
       01  WS-EOF                     PIC X(01) VALUE 'N'.
           88  WS-EOF-Y                        VALUE 'Y'.
       01  WS-CURRENT-AUC             PIC X(12) VALUE SPACES.
       01  WS-WAVG-NUM                PIC S9(15)V9(6) COMP-3.
       01  WS-WAVG-DEN                PIC S9(13)V99   COMP-3.
       01  WS-MEDIAN-AT               PIC S9(13)V99   COMP-3.
       01  WS-RUNNING-AWD             PIC S9(13)V99   COMP-3.

       01  WS-RESULT-LINE.
           05  RP-AUC-ID              PIC X(12).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  RP-CUSIP               PIC X(09).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  RP-OFFER               PIC ZZZ,ZZZ,ZZZ,ZZ9.99.
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  RP-STOP                PIC Z9.999999.
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  RP-WAVG                PIC Z9.999999.
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  RP-BTC                 PIC ZZ9.99.
           05  FILLER                 PIC X(50) VALUE SPACES.

       01  WS-ADV-LINE.
           05  AD-AUC                 PIC X(12).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  AD-DLR                 PIC X(08).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  AD-CUSIP               PIC X(09).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  AD-FACE                PIC ZZZ,ZZZ,ZZZ,ZZ9.99.
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  AD-YIELD               PIC Z9.999999.
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  AD-STATUS              PIC X(02).
           05  FILLER                 PIC X(54) VALUE SPACES.

           COPY CONST.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT  BID-AWD AUC-MSTR
                OUTPUT RPT-RESULT RPT-ADVICE RPT-TRACE
           PERFORM UNTIL WS-EOF-Y
              READ BID-AWD INTO BID-RECORD
                 AT END SET WS-EOF-Y TO TRUE
              END-READ
              IF NOT WS-EOF-Y
                 PERFORM 1000-PROCESS
              END-IF
           END-PERFORM
           PERFORM 8000-EMIT-RESULT
           CLOSE BID-AWD AUC-MSTR
                 RPT-RESULT RPT-ADVICE RPT-TRACE
           GOBACK.

       1000-PROCESS.
           IF BID-AUCTION-ID NOT = WS-CURRENT-AUC
              IF WS-CURRENT-AUC NOT = SPACES
                 PERFORM 8000-EMIT-RESULT
              END-IF
              MOVE BID-AUCTION-ID TO WS-CURRENT-AUC
              MOVE 0 TO WS-WAVG-NUM
              MOVE 0 TO WS-WAVG-DEN
              MOVE 0 TO WS-RUNNING-AWD
              MOVE BID-AUCTION-ID TO AUC-ID
              READ AUC-MSTR
           END-IF

           IF BID-AWARDED-AMT > 0
              IF BID-COMPETITIVE
                  COMPUTE WS-WAVG-NUM =
                      WS-WAVG-NUM + BID-AWARDED-AMT * BID-YIELD
                  ADD BID-AWARDED-AMT TO WS-WAVG-DEN
              END-IF
              ADD BID-AWARDED-AMT TO WS-RUNNING-AWD
              PERFORM 2000-WRITE-ADVICE
              PERFORM 3000-WRITE-TRACE
           END-IF.

       2000-WRITE-ADVICE.
           MOVE BID-AUCTION-ID  TO AD-AUC
           MOVE BID-DEALER-ID   TO AD-DLR
           MOVE BID-CUSIP       TO AD-CUSIP
           MOVE BID-AWARDED-AMT TO AD-FACE
           IF AUC-DUTCH
              MOVE AUC-STOP-YIELD TO AD-YIELD
           ELSE
              MOVE BID-YIELD     TO AD-YIELD
           END-IF
           MOVE BID-STATUS      TO AD-STATUS
           WRITE AD-LINE FROM WS-ADV-LINE.

       3000-WRITE-TRACE.
      *    Minimal TRACE feed - field 6 (yield) populated only for
      *    competitively awarded tenders.
           STRING 'TR|' DELIMITED BY SIZE
                  BID-CUSIP DELIMITED BY SIZE
                  '|' DELIMITED BY SIZE
                  BID-DEALER-ID DELIMITED BY SIZE
                  '|' DELIMITED BY SIZE
                  BID-AWARDED-AMT DELIMITED BY SIZE
                  '|' DELIMITED BY SIZE
               INTO TR-LINE
           END-STRING
           WRITE TR-LINE.

       8000-EMIT-RESULT.
           IF WS-WAVG-DEN > 0
              COMPUTE AUC-WAVG-YIELD =
                  WS-WAVG-NUM / WS-WAVG-DEN
           END-IF
           MOVE WS-CURRENT-AUC TO RP-AUC-ID
           MOVE AUC-CUSIP      TO RP-CUSIP
           MOVE AUC-OFFER-AMT  TO RP-OFFER
           MOVE AUC-STOP-YIELD TO RP-STOP
           MOVE AUC-WAVG-YIELD TO RP-WAVG
           MOVE AUC-BTC-RATIO  TO RP-BTC
           WRITE RP-LINE FROM WS-RESULT-LINE.
