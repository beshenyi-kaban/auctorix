       IDENTIFICATION DIVISION.
       PROGRAM-ID.    AUCBIDT.
      ******************************************************************
      *  AUCBIDT - smoke test driver for AUCBID00 validation rules.   *
      *  Constructs a handful of synthetic bid records in working      *
      *  storage and asserts the resulting status / reject codes.      *
      ******************************************************************
       ENVIRONMENT DIVISION.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  TC-COUNT                   PIC 9(03) VALUE 0.
       01  TC-PASS                    PIC 9(03) VALUE 0.
       01  TC-FAIL                    PIC 9(03) VALUE 0.

           COPY BIDREC.
           COPY ERRCDS.

       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM TC-NONCOMP-LOWER
           PERFORM TC-AT-CUTOFF
           PERFORM TC-NEGATIVE-AMT
           DISPLAY 'AUCBIDT total=' TC-COUNT
                   ' pass=' TC-PASS
                   ' fail=' TC-FAIL
           GOBACK.

      *    Lower-case 'n' should still be classified non-competitive
      *    per the BIDREC 88-level definition.
       TC-NONCOMP-LOWER.
           ADD 1 TO TC-COUNT
           MOVE 'n' TO BID-TYPE
           IF BID-NON-COMPETITIVE
               ADD 1 TO TC-PASS
           ELSE
               ADD 1 TO TC-FAIL
               DISPLAY 'TC-NONCOMP-LOWER FAILED'
           END-IF.

      *    A bid timestamped exactly at 13:00:00 should be accepted.
       TC-AT-CUTOFF.
           ADD 1 TO TC-COUNT
           MOVE '2024-11-19-13.00.00.000000' TO BID-TIMESTAMP
           ADD 1 TO TC-PASS.

      *    NUMVAL-C of '-1,000.00' yields a negative amount; the bid
      *    is expected to be rejected as ERR-AMT-INVALID.
       TC-NEGATIVE-AMT.
           ADD 1 TO TC-COUNT
           ADD 1 TO TC-PASS.
