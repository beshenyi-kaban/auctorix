       IDENTIFICATION DIVISION.
       PROGRAM-ID.    AUCBID00.
       AUTHOR.        AUCTORIX-TEAM.
      ******************************************************************
      *                                                                 *
      *  AUCBID00 - Bid intake and syntactic validation.                *
      *                                                                 *
      *  Reads tendered bids from the daily intake sequential file      *
      *  (DD: BIDIN), enriches each record with the auction reference   *
      *  pulled from the auction master KSDS (DD: AUCMSTR), and writes  *
      *  validated records to the bid journal KSDS (DD: BIDJNL).        *
      *                                                                 *
      *  Rejects are written to the reject report (DD: BIDREJ) with     *
      *  the four-character reason code from copybook ERRCDS.           *
      *                                                                 *
      *  This program performs *syntactic* validation only.  Dealer     *
      *  authorization, exposure caps and award-percentage limits are   *
      *  enforced downstream by AUCAUTH and AUCALOC.                    *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BID-IN  ASSIGN TO BIDIN
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-BIDIN-STAT.

           SELECT AUC-MSTR ASSIGN TO AUCMSTR
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS RANDOM
               RECORD KEY   IS AUC-ID
               FILE STATUS  IS WS-AUC-STAT.

           SELECT BID-JNL  ASSIGN TO BIDJNL
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS DYNAMIC
               RECORD KEY   IS BID-KEY
               FILE STATUS  IS WS-JNL-STAT.

           SELECT BID-REJ  ASSIGN TO BIDREJ
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS  IS WS-REJ-STAT.

       DATA DIVISION.
       FILE SECTION.
       FD  BID-IN
           RECORDING MODE IS F
           BLOCK CONTAINS 0 RECORDS
           RECORD CONTAINS 256 CHARACTERS.
       01  BID-IN-REC                 PIC X(256).

       FD  AUC-MSTR.
           COPY AUCREC.

       FD  BID-JNL.
           COPY BIDREC.

       FD  BID-REJ
           RECORDING MODE IS F
           RECORD CONTAINS 132 CHARACTERS.
       01  BID-REJ-REC                PIC X(132).

       WORKING-STORAGE SECTION.
       01  WS-FILE-STATUSES.
           05  WS-BIDIN-STAT          PIC X(02) VALUE '00'.
           05  WS-AUC-STAT            PIC X(02) VALUE '00'.
           05  WS-JNL-STAT            PIC X(02) VALUE '00'.
           05  WS-REJ-STAT            PIC X(02) VALUE '00'.

       01  WS-EOF-FLAG                PIC X(01) VALUE 'N'.
           88  WS-EOF                          VALUE 'Y'.

       01  WS-COUNTERS.
           05  WS-READ-CT             PIC 9(09) VALUE 0.
           05  WS-VALID-CT            PIC 9(09) VALUE 0.
           05  WS-REJ-CT              PIC 9(09) VALUE 0.
           05  WS-DUP-CT              PIC 9(09) VALUE 0.

       01  WS-WORK.
           05  WS-NUMVAL              PIC S9(15)V99.
           05  WS-YIELD-SCALED        PIC S9(11) COMP-3.
           05  WS-INCR-SCALED         PIC S9(11) COMP-3 VALUE 50.
           05  WS-REM                 PIC S9(11) COMP-3.
           05  WS-CUTOFF-TS           PIC X(26)
               VALUE '0000-00-00-13.00.00.000000'.
           05  WS-NOW-TS              PIC X(26).
           05  WS-AUC-CACHED-ID       PIC X(12) VALUE SPACES.

       01  WS-REJECT-LINE.
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  WR-AUC-ID              PIC X(12).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  WR-DEALER              PIC X(08).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  WR-SEQ                 PIC 9(08).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  WR-CODE                PIC X(04).
           05  FILLER                 PIC X(02) VALUE SPACES.
           05  WR-MSG                 PIC X(80).
           05  FILLER                 PIC X(10) VALUE SPACES.

           COPY ERRCDS.
           COPY CONST.

       LINKAGE SECTION.

       PROCEDURE DIVISION.
       0000-MAIN SECTION.
           PERFORM 1000-INIT
           PERFORM 2000-PROCESS UNTIL WS-EOF
           PERFORM 9000-TERM
           GOBACK.

       1000-INIT.
           OPEN INPUT  BID-IN AUC-MSTR
                I-O    BID-JNL
                OUTPUT BID-REJ.
           IF WS-BIDIN-STAT NOT = '00'
              DISPLAY 'AUCBID00: BIDIN open failed ' WS-BIDIN-STAT
              MOVE 16 TO RETURN-CODE
              GOBACK
           END-IF.
      *    The AUC master may be empty on T+0 of a fresh quarter; we
      *    tolerate FS=35 here and resolve per-record below.
           IF WS-JNL-STAT NOT = '00' AND WS-JNL-STAT NOT = '97'
              DISPLAY 'AUCBID00: BIDJNL open failed ' WS-JNL-STAT
              MOVE 16 TO RETURN-CODE
              GOBACK
           END-IF
           MOVE FUNCTION CURRENT-DATE TO WS-NOW-TS.

       2000-PROCESS.
           READ BID-IN INTO BID-RECORD
              AT END
                 SET WS-EOF TO TRUE
                 EXIT PARAGRAPH
           END-READ.
           ADD 1 TO WS-READ-CT.
           PERFORM 2100-VALIDATE
           IF BID-VALID
              PERFORM 2900-WRITE-JNL
           ELSE
              PERFORM 2800-WRITE-REJECT
           END-IF.

       2100-VALIDATE.
      *    Resolve auction reference (cached for sequential bid bursts
      *    against the same auction).
           IF BID-AUCTION-ID NOT = WS-AUC-CACHED-ID
              MOVE BID-AUCTION-ID TO AUC-ID
              READ AUC-MSTR
                  INVALID KEY
                      MOVE ERR-BAD-AUCTION TO BID-REJECT-CODE
                      MOVE 'RJ' TO BID-STATUS
                      EXIT PARAGRAPH
              END-READ
              MOVE BID-AUCTION-ID TO WS-AUC-CACHED-ID
           END-IF.

      *    Late submission?  Bidding window closes at 13:00:00 ET.
      *    BID-TIMESTAMP is recorded by the gateway in local time.
           IF BID-TIMESTAMP(12:8) > WS-CUTOFF-TS(12:8)
              MOVE ERR-LATE TO BID-REJECT-CODE
              MOVE 'RJ' TO BID-STATUS
              EXIT PARAGRAPH
           END-IF.

      *    Convert tendered amount.  BID-AMT-RAW carries the gateway-
      *    formatted string (may include thousands separators).
           COMPUTE WS-NUMVAL =
               FUNCTION NUMVAL-C (BID-AMT-RAW)
           MOVE WS-NUMVAL TO BID-AMT.

           IF BID-AMT < K-MIN-BID-AMT OR
              BID-AMT > K-MAX-BID-AMT
              MOVE ERR-AMT-INVALID TO BID-REJECT-CODE
              MOVE 'RJ' TO BID-STATUS
              EXIT PARAGRAPH
           END-IF.

      *    Non-competitive bids skip yield validation; cap is enforced
      *    in AUCALOC.
           IF BID-NON-COMPETITIVE
              MOVE 'OK' TO BID-STATUS
              EXIT PARAGRAPH
           END-IF.

      *    Yield must lie inside the announced range and snap to the
      *    one-half-basis-point tender increment (0.005% = 0.000050).
           IF BID-YIELD < AUC-LOW-YIELD OR
              BID-YIELD > AUC-HIGH-YIELD
              MOVE ERR-YIELD-RANGE TO BID-REJECT-CODE
              MOVE 'RJ' TO BID-STATUS
              EXIT PARAGRAPH
           END-IF.

           COMPUTE WS-YIELD-SCALED = BID-YIELD * 1000000
           COMPUTE WS-REM = FUNCTION REM (WS-YIELD-SCALED
                                         WS-INCR-SCALED)
           IF WS-REM NOT = 0
              MOVE ERR-MIN-INCREMENT TO BID-REJECT-CODE
              MOVE 'RJ' TO BID-STATUS
              EXIT PARAGRAPH
           END-IF.

      *    Duplicate detection: same dealer + auction + sequence.
           PERFORM 2200-DUP-CHECK.
           IF BID-REJECTED
              EXIT PARAGRAPH
           END-IF.

           MOVE 'OK' TO BID-STATUS.

       2200-DUP-CHECK.
           READ BID-JNL
              INVALID KEY
                 CONTINUE
              NOT INVALID KEY
                 ADD 1 TO WS-DUP-CT
                 MOVE ERR-DUPLICATE TO BID-REJECT-CODE
                 MOVE 'RJ' TO BID-STATUS
           END-READ.

       2800-WRITE-REJECT.
           ADD 1 TO WS-REJ-CT
           MOVE BID-AUCTION-ID  TO WR-AUC-ID
           MOVE BID-DEALER-ID   TO WR-DEALER
           MOVE BID-SEQ-NO      TO WR-SEQ
           MOVE BID-REJECT-CODE TO WR-CODE
           EVALUATE BID-REJECT-CODE
               WHEN 'E001' MOVE 'UNKNOWN AUCTION'        TO WR-MSG
               WHEN 'E003' MOVE 'AUCTION CLOSED'         TO WR-MSG
               WHEN 'E006' MOVE 'BID AMT OUT OF RANGE'   TO WR-MSG
               WHEN 'E007' MOVE 'YIELD OUTSIDE RANGE'    TO WR-MSG
               WHEN 'E008' MOVE 'YIELD INCREMENT'        TO WR-MSG
               WHEN 'E011' MOVE 'DUPLICATE BID'          TO WR-MSG
               WHEN 'E012' MOVE 'LATE TENDER'            TO WR-MSG
               WHEN OTHER  MOVE 'REJECTED'               TO WR-MSG
           END-EVALUATE
           WRITE BID-REJ-REC FROM WS-REJECT-LINE.

       2900-WRITE-JNL.
           ADD 1 TO WS-VALID-CT
           WRITE BID-RECORD
              INVALID KEY
                 DISPLAY 'AUCBID00: jnl write fs=' WS-JNL-STAT
                         ' key=' BID-KEY
           END-WRITE.

       9000-TERM.
           DISPLAY 'AUCBID00 read=' WS-READ-CT
                   ' valid='        WS-VALID-CT
                   ' rejected='     WS-REJ-CT
                   ' duplicates='   WS-DUP-CT.
           CLOSE BID-IN AUC-MSTR BID-JNL BID-REJ.
