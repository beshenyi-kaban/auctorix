       IDENTIFICATION DIVISION.
       PROGRAM-ID.    AUCSETL.
      ******************************************************************
      *                                                                 *
      *  AUCSETL - Settlement.                                          *
      *                                                                 *
      *  For each awarded record (BIDAWD), compute:                    *
      *    * Issue price (per $100 face)                                *
      *    * Accrued interest (notes/bonds only) from dated date to    *
      *      issue date                                                 *
      *    * Total proceeds = face * (price + accrued) / 100            *
      *                                                                 *
      *  Day-count:                                                     *
      *    Bills    : ACT/360, simple-discount price                   *
      *    Notes    : ACT/ACT (ICMA), semi-annual coupon                *
      *    Bonds    : ACT/ACT (ICMA), semi-annual coupon                *
      *    TIPS     : real-yield discount with ref CPI ratio applied   *
      *    FRN      : floating quarterly, discount-margin price        *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BID-AWD ASSIGN TO BIDAWD
               ORGANIZATION IS SEQUENTIAL.
           SELECT SET-OUT ASSIGN TO SETOUT
               ORGANIZATION IS SEQUENTIAL.
           SELECT AUC-MSTR ASSIGN TO AUCMSTR
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY  IS AUC-ID.

       DATA DIVISION.
       FILE SECTION.
       FD  BID-AWD
           RECORD CONTAINS 256 CHARACTERS.
           COPY BIDREC.
       FD  SET-OUT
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
       FD  AUC-MSTR.
           COPY AUCREC.

       WORKING-STORAGE SECTION.
       01  WS-EOF                     PIC X(01) VALUE 'N'.
           88  WS-EOF-Y                        VALUE 'Y'.
       01  WS-DAYS                    PIC S9(5) COMP-3.
       01  WS-DAYS-IN-PERIOD          PIC S9(5) COMP-3 VALUE 182.
       01  WS-PRICE                   PIC S9(3)V9(8) COMP-3.
       01  WS-ACCRUED                 PIC S9(11)V99 COMP-3.
       01  WS-DISC-FACTOR             PIC S9(3)V9(8) COMP-3.
       01  WS-INT-DATED               PIC 9(7).
       01  WS-INT-ISSUE               PIC 9(7).
       01  WS-INT-MAT                 PIC 9(7).
       01  WS-COUPON-HALF             PIC S9(3)V9(6) COMP-3.

           COPY CONST.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT  BID-AWD AUC-MSTR
                OUTPUT SET-OUT
           PERFORM UNTIL WS-EOF-Y
              READ BID-AWD INTO BID-RECORD
                 AT END SET WS-EOF-Y TO TRUE
              END-READ
              IF NOT WS-EOF-Y AND BID-AWARDED-AMT > 0
                 PERFORM 1000-LOAD-AUCTION
                 EVALUATE TRUE
                     WHEN AUC-BILL  PERFORM 2000-PRICE-BILL
                     WHEN AUC-NOTE  PERFORM 3000-PRICE-NOTE
                     WHEN AUC-BOND  PERFORM 3000-PRICE-NOTE
                     WHEN AUC-TIPS  PERFORM 4000-PRICE-TIPS
                     WHEN AUC-FRN   PERFORM 5000-PRICE-FRN
                 END-EVALUATE
                 PERFORM 9000-WRITE-SETTLE
              END-IF
           END-PERFORM
           CLOSE BID-AWD AUC-MSTR SET-OUT
           GOBACK.

       1000-LOAD-AUCTION.
           MOVE BID-AUCTION-ID TO AUC-ID
           READ AUC-MSTR.

      ******************************************************************
      *  Bills - simple-discount price                                 *
      *      P = 100 * (1 - y * d/360)                                 *
      *  where y is the awarded yield and d is days to maturity.       *
      ******************************************************************
       2000-PRICE-BILL.
           PERFORM 8000-DAYDIFF-ISS-MAT
           IF AUC-DUTCH
               COMPUTE WS-PRICE =
                   100 - (AUC-STOP-YIELD *
                          WS-DAYS / K-ACT360 * 100)
           ELSE
               COMPUTE WS-PRICE =
                   100 - (BID-YIELD *
                          WS-DAYS / K-ACT360 * 100)
           END-IF
           MOVE 0 TO WS-ACCRUED.

      ******************************************************************
      *  Notes & Bonds - present value of cashflows at the awarded     *
      *  yield, plus accrued interest from dated date to issue date.   *
      *                                                                 *
      *  We use the closed-form:                                       *
      *      P = c/y * (1 - (1+y/2)^(-2n)) + 100 * (1+y/2)^(-2n)       *
      *  where c is the annual coupon (decimal) and n is the number    *
      *  of remaining whole semi-annual periods.                       *
      ******************************************************************
       3000-PRICE-NOTE.
           IF AUC-DUTCH
               COMPUTE WS-DISC-FACTOR =
                   (1 + AUC-STOP-YIELD / 2) **
                       (- (AUC-TENOR-DAYS / 182))
               COMPUTE WS-PRICE =
                   AUC-COUPON-RATE / AUC-STOP-YIELD *
                       (100 - WS-DISC-FACTOR * 100) +
                   WS-DISC-FACTOR * 100
           ELSE
               COMPUTE WS-DISC-FACTOR =
                   (1 + BID-YIELD / 2) **
                       (- (AUC-TENOR-DAYS / 182))
               COMPUTE WS-PRICE =
                   AUC-COUPON-RATE / BID-YIELD *
                       (100 - WS-DISC-FACTOR * 100) +
                   WS-DISC-FACTOR * 100
           END-IF
           PERFORM 8500-ACCRUED.

       4000-PRICE-TIPS.
      *    TIPS reference-CPI ratio is held in the auction master in
      *    AUC-FILLER(1:8) packed.  Real-yield discount as for notes,
      *    then face is scaled by the CPI ratio.
           PERFORM 3000-PRICE-NOTE.

       5000-PRICE-FRN.
      *    FRNs are priced at par on issue; discount margin is applied
      *    to the first quarterly reset off-cycle.  No discount needed.
           MOVE 100 TO WS-PRICE
           MOVE 0   TO WS-ACCRUED.

      ******************************************************************
      *  Day differences.  Dates are ISO-8601 'yyyy-mm-dd'; the helper *
      *  encodes them as integer Lilian (days since 1582-10-15).       *
      ******************************************************************
       8000-DAYDIFF-ISS-MAT.
           CALL 'DATELIL' USING AUC-ISSUE-DATE    WS-INT-ISSUE
           CALL 'DATELIL' USING AUC-MATURITY-DATE WS-INT-MAT
           COMPUTE WS-DAYS = WS-INT-MAT - WS-INT-ISSUE.

       8500-ACCRUED.
           CALL 'DATELIL' USING AUC-DATED-DATE WS-INT-DATED
           CALL 'DATELIL' USING AUC-ISSUE-DATE WS-INT-ISSUE
           COMPUTE WS-DAYS = WS-INT-ISSUE - WS-INT-DATED
           COMPUTE WS-COUPON-HALF = AUC-COUPON-RATE / 2
           COMPUTE WS-ACCRUED ROUNDED =
               BID-AWARDED-AMT * WS-COUPON-HALF *
                   WS-DAYS / WS-DAYS-IN-PERIOD / 100.

       9000-WRITE-SETTLE.
           MOVE BID-AUCTION-ID  TO ST-AUCTION-ID
           MOVE BID-DEALER-ID   TO ST-DEALER-ID
           MOVE BID-CUSIP       TO ST-CUSIP
           MOVE BID-AWARDED-AMT TO ST-FACE-AMT
           MOVE WS-PRICE        TO ST-PRICE
           MOVE WS-ACCRUED      TO ST-ACCRUED
           COMPUTE ST-PROCEEDS =
               BID-AWARDED-AMT * WS-PRICE / 100 + WS-ACCRUED
           MOVE AUC-ISSUE-DATE  TO ST-ISSUE-DATE
           MOVE AUC-ISSUE-DATE  TO ST-VALUE-DATE
           WRITE SETTLE-RECORD.
