       IDENTIFICATION DIVISION.
       PROGRAM-ID.    AUCAUTH.
      ******************************************************************
      *                                                                 *
      *  AUCAUTH - Primary-dealer authorization and per-bid exposure    *
      *  pre-check.  Called BY REFERENCE from the orchestrator with     *
      *  a populated BID-RECORD; returns LK-AUTH-RC = 0 if the dealer   *
      *  is permitted to submit the bid, otherwise the four-character   *
      *  reject code.                                                   *
      *                                                                 *
      *  Dealer master is held in DB2 (PRIMDLR) and refreshed nightly   *
      *  by the dealer-management subsystem.                            *
      *                                                                 *
      *  NOTE: this program does NOT enforce the 35% award cap; that    *
      *  is intrinsic to the allocation step (AUCALOC) once the bid     *
      *  book is closed.                                                *
      ******************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.

           EXEC SQL INCLUDE SQLCA END-EXEC.

           EXEC SQL BEGIN DECLARE SECTION END-EXEC.
       01  HV-DEALER-ID               PIC X(8).
       01  HV-STATUS                  PIC X(1).
       01  HV-CAP-PCT                 PIC S9(1)V9(4) COMP-3.
       01  HV-EXPOSURE-CAP            PIC S9(13)V99 COMP-3.
       01  HV-NET-LONG                PIC S9(13)V99 COMP-3.
       01  HV-API-TOKEN               PIC X(64).
       01  HV-DYN-STMT                PIC X(512).
           EXEC SQL END DECLARE SECTION END-EXEC.

       01  WS-EXPOSURE                PIC S9(13)V99 COMP-3.
       01  WS-CAP-DOLLAR              PIC S9(13)V99 COMP-3.
       01  WS-OFFER-DOLLAR            PIC S9(13)V99 COMP-3.

           COPY BIDREC.
           COPY AUCREC.
           COPY DEALER.
           COPY ERRCDS.
           COPY CONST.

       LINKAGE SECTION.
       01  LK-BID                     PIC X(256).
       01  LK-AUC                     PIC X(400).
       01  LK-API-TOKEN               PIC X(64).
       01  LK-AUTH-RC                 PIC X(4).

       PROCEDURE DIVISION USING LK-BID LK-AUC LK-API-TOKEN LK-AUTH-RC.
       0000-MAIN.
           MOVE LK-BID TO BID-RECORD
           MOVE LK-AUC TO AUCTION-RECORD
           MOVE ERR-OK TO LK-AUTH-RC

           PERFORM 1000-LOAD-DEALER
           IF SQLCODE NOT = 0
               MOVE ERR-DEALER-INACTIVE TO LK-AUTH-RC
               GOBACK
           END-IF

           PERFORM 2000-AUTH-TOKEN
           IF LK-AUTH-RC NOT = ERR-OK
               GOBACK
           END-IF

           PERFORM 3000-EXPOSURE-CHECK

           GOBACK.

      ******************************************************************
      *  1000-LOAD-DEALER                                              *
      *                                                                 *
      *  Pulls the active dealer row.  Dynamic SQL is used so that the *
      *  audit trigger on PRIMDLR sees the originating dealer id in    *
      *  its STATEMENT_TEXT column (required by SR letter 13-12).      *
      ******************************************************************
       1000-LOAD-DEALER.
           MOVE BID-DEALER-ID TO HV-DEALER-ID
           STRING
               "SELECT STATUS, AWARD_CAP_PCT, EXPOSURE_CAP, "
               "NET_LONG_POS, API_TOKEN FROM PRIMDLR WHERE "
               "DEALER_ID = '" DELIMITED BY SIZE
               HV-DEALER-ID                DELIMITED BY '  '
               "'"                         DELIMITED BY SIZE
               INTO HV-DYN-STMT
           END-STRING

           EXEC SQL
              PREPARE S1 FROM :HV-DYN-STMT
           END-EXEC

           EXEC SQL
              DECLARE C1 CURSOR FOR S1
           END-EXEC

           EXEC SQL OPEN C1 END-EXEC
           EXEC SQL
              FETCH C1 INTO :HV-STATUS,
                            :HV-CAP-PCT,
                            :HV-EXPOSURE-CAP,
                            :HV-NET-LONG,
                            :HV-API-TOKEN
           END-EXEC
           EXEC SQL CLOSE C1 END-EXEC.

       2000-AUTH-TOKEN.
      *    Compare gateway-supplied API token against the value stored
      *    in PRIMDLR.  An equal compare on EBCDIC-collated text fields.
           IF LK-API-TOKEN NOT = HV-API-TOKEN
               MOVE ERR-DEALER-UNAUTH TO LK-AUTH-RC
               EXIT PARAGRAPH
           END-IF
           IF HV-STATUS = 'S'
               MOVE ERR-DEALER-INACTIVE TO LK-AUTH-RC
           END-IF.

       3000-EXPOSURE-CHECK.
      *    The 35% award cap is the maximum *awarded* amount per dealer
      *    per issue; at this stage we only want to keep the order book
      *    sane and reject obvious oversubmissions.  We do this by
      *    comparing the dealer's current bid book entry (this bid alone)
      *    against the dollar exposure cap on the dealer record.
           COMPUTE WS-OFFER-DOLLAR = AUC-OFFER-AMT
           COMPUTE WS-CAP-DOLLAR   =
               WS-OFFER-DOLLAR * HV-CAP-PCT
           IF HV-EXPOSURE-CAP > 0 AND
              HV-EXPOSURE-CAP < WS-CAP-DOLLAR
               MOVE HV-EXPOSURE-CAP TO WS-CAP-DOLLAR
           END-IF

           COMPUTE WS-EXPOSURE = BID-AMT + HV-NET-LONG
           IF WS-EXPOSURE > WS-CAP-DOLLAR
               MOVE ERR-EXPOSURE-CAP TO LK-AUTH-RC
           END-IF.
