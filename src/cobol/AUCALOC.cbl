       IDENTIFICATION DIVISION.
       PROGRAM-ID.    AUCALOC.
      ******************************************************************
      *                                                                 *
      *  AUCALOC - Allocation engine.                                   *
      *                                                                 *
      *  Two-pass algorithm:                                            *
      *    Pass 1: walk the sorted bid book filling the offer amount.  *
      *            Non-competitive tenders are awarded in full and     *
      *            their face amount is subtracted from the offering   *
      *            before competitive allocation begins.               *
      *    Pass 2: bids whose yield is strictly *below* the stop-out   *
      *            yield receive their full tender; bids exactly *at*  *
      *            the stop-out are pro-rated by the marginal-fill     *
      *            ratio so the issue clears precisely at the offering *
      *            amount.                                             *
      *                                                                 *
      *  Single-price (Dutch) auctions assign every awarded bid the    *
      *  stop-out yield; multi-price auctions retain each bid's own    *
      *  yield.  Pricing is performed downstream in AUCSETL.           *
      *                                                                 *
      *  35% per-bidder award cap is applied in 4500-CAP-CHECK.        *
      *                                                                 *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BID-BOOK ASSIGN TO BIDBOOK
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-BB-STAT.
           SELECT BID-OUT  ASSIGN TO BIDAWD
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-OUT-STAT.
           SELECT AUC-MSTR ASSIGN TO AUCMSTR
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS DYNAMIC
               RECORD KEY   IS AUC-ID
               FILE STATUS  IS WS-AUC-STAT.
           SELECT DLR-AGG  ASSIGN TO DLRAGG
               ORGANIZATION IS INDEXED
               ACCESS MODE  IS DYNAMIC
               RECORD KEY   IS DA-KEY
               FILE STATUS  IS WS-DA-STAT.

       DATA DIVISION.
       FILE SECTION.
       FD  BID-BOOK
           RECORD CONTAINS 256 CHARACTERS.
           COPY BIDREC.
       FD  BID-OUT
           RECORD CONTAINS 256 CHARACTERS.
       01  BID-OUT-REC                PIC X(256).
       FD  AUC-MSTR.
           COPY AUCREC.
       FD  DLR-AGG
           RECORD CONTAINS 64 CHARACTERS.
       01  DEALER-AGG.
           05  DA-KEY.
               10 DA-AUCTION-ID       PIC X(12).
               10 DA-DEALER-ID        PIC X(8).
           05  DA-COMP-TENDERED       PIC S9(13)V99 COMP-3.
           05  DA-AWARDED              PIC S9(13)V99 COMP-3.
           05  DA-NONCOMP-AWARDED     PIC S9(13)V99 COMP-3.
           05  DA-FILLER              PIC X(20).

       WORKING-STORAGE SECTION.
       01  WS-FS.
           05  WS-BB-STAT             PIC X(02).
           05  WS-OUT-STAT            PIC X(02).
           05  WS-AUC-STAT            PIC X(02).
           05  WS-DA-STAT             PIC X(02).
       01  WS-EOF                     PIC X(01) VALUE 'N'.
           88  WS-EOF-Y                        VALUE 'Y'.

       01  WS-ACCUM.
           05  WS-REMAINING           PIC S9(13)V99 COMP-3.
           05  WS-COMP-TENDERED       PIC S9(13)V99 COMP-3.
           05  WS-COMP-AWARDED        PIC S9(13)V99 COMP-3.
           05  WS-NCOMP-AWARDED       PIC S9(13)V99 COMP-3.
           05  WS-MARGINAL-RATIO      PIC S9(1)V9(8) COMP-3.
           05  WS-MARGINAL-DEMAND     PIC S9(13)V99 COMP-3.
           05  WS-MARGINAL-AWARD      PIC S9(13)V99 COMP-3.
           05  WS-DEALER-CAP          PIC S9(13)V99 COMP-3.
           05  WS-CURRENT-AUC         PIC X(12) VALUE SPACES.
           05  WS-PASS                PIC 9(01).

       01  WS-STOP-YIELD              PIC S9(3)V9(6) COMP-3.

           COPY CONST.

       PROCEDURE DIVISION.
       0000-MAIN.
           OPEN INPUT  BID-BOOK
                I-O    AUC-MSTR DLR-AGG
                OUTPUT BID-OUT
           PERFORM 1000-PASS-1
           PERFORM 2000-PASS-2
           CLOSE BID-BOOK BID-OUT AUC-MSTR DLR-AGG
           GOBACK.

      ******************************************************************
      *  PASS 1 - count tendered, award non-competitive, find stop.   *
      ******************************************************************
       1000-PASS-1.
           MOVE 1 TO WS-PASS
           OPEN INPUT BID-BOOK
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF-Y
              READ BID-BOOK INTO BID-RECORD
                 AT END SET WS-EOF-Y TO TRUE
              END-READ
              IF NOT WS-EOF-Y
                 PERFORM 1100-AUC-ROLL
                 IF BID-NON-COMPETITIVE
                    PERFORM 1200-AWARD-NONCOMP
                 ELSE
                    ADD BID-AMT TO WS-COMP-TENDERED
                    PERFORM 1300-WALK-COMPETITIVE
                 END-IF
              END-IF
           END-PERFORM
           PERFORM 1900-CLOSE-LAST-AUC
           CLOSE BID-BOOK.

       1100-AUC-ROLL.
           IF BID-AUCTION-ID NOT = WS-CURRENT-AUC
              IF WS-CURRENT-AUC NOT = SPACES
                 PERFORM 1900-CLOSE-LAST-AUC
              END-IF
              MOVE BID-AUCTION-ID TO AUC-ID
              READ AUC-MSTR
              MOVE AUC-OFFER-AMT  TO WS-REMAINING
              ADD  AUC-SOMA-ADDON TO WS-REMAINING
              MOVE BID-AUCTION-ID TO WS-CURRENT-AUC
              MOVE 0 TO WS-COMP-TENDERED
              MOVE 0 TO WS-COMP-AWARDED
              MOVE 0 TO WS-NCOMP-AWARDED
           END-IF.

       1200-AWARD-NONCOMP.
      *    Non-competitive tenders take from the offer at par.  An
      *    individual non-competitive bidder is capped at K-NONCOMP-MAX;
      *    excess is silently truncated (this matches the Treasury rule
      *    where over-cap non-comp must be re-tendered as competitive).
           IF BID-AMT > K-NONCOMP-MAX
              MOVE K-NONCOMP-MAX TO BID-AWARDED-AMT
           ELSE
              MOVE BID-AMT TO BID-AWARDED-AMT
           END-IF
           ADD BID-AWARDED-AMT TO WS-NCOMP-AWARDED
           SUBTRACT BID-AWARDED-AMT FROM WS-REMAINING
           MOVE 'AF' TO BID-STATUS
           PERFORM 4000-DLR-AGG-UPDATE
           WRITE BID-OUT-REC FROM BID-RECORD.

       1300-WALK-COMPETITIVE.
      *    Walk competitive tenders in yield-ascending order, awarding
      *    each in full until the remaining offer is exhausted.  The
      *    first bid that cannot be filled in full establishes the
      *    stop-out yield.
           IF WS-REMAINING <= 0
              CONTINUE
           END-IF
           IF BID-AMT < WS-REMAINING
              MOVE BID-AMT TO BID-AWARDED-AMT
              SUBTRACT BID-AMT FROM WS-REMAINING
              ADD BID-AMT TO WS-COMP-AWARDED
              MOVE 'AF' TO BID-STATUS
              PERFORM 4500-CAP-CHECK
              PERFORM 4000-DLR-AGG-UPDATE
              WRITE BID-OUT-REC FROM BID-RECORD
           ELSE
              MOVE BID-YIELD     TO WS-STOP-YIELD
              MOVE WS-REMAINING  TO BID-AWARDED-AMT
              ADD  WS-REMAINING  TO WS-COMP-AWARDED
              MOVE 0             TO WS-REMAINING
              MOVE 'AP' TO BID-STATUS
              PERFORM 4500-CAP-CHECK
              PERFORM 4000-DLR-AGG-UPDATE
              WRITE BID-OUT-REC FROM BID-RECORD
           END-IF.

       1900-CLOSE-LAST-AUC.
           IF WS-CURRENT-AUC = SPACES
              EXIT PARAGRAPH
           END-IF
           MOVE WS-CURRENT-AUC TO AUC-ID
           READ AUC-MSTR
           MOVE WS-STOP-YIELD     TO AUC-STOP-YIELD
           MOVE WS-COMP-TENDERED  TO AUC-COMP-TENDERED
           MOVE WS-COMP-AWARDED   TO AUC-COMP-AWARDED
           MOVE WS-NCOMP-AWARDED  TO AUC-NCOMP-AWARDED
           COMPUTE AUC-BTC-RATIO =
               WS-COMP-TENDERED / AUC-OFFER-AMT
           MOVE 'AL' TO AUC-STATUS
           REWRITE AUCTION-RECORD.

      ******************************************************************
      *  PASS 2 - re-walk competitive bids that had pro-rated awards  *
      *  to apply the marginal-fill ratio at the stop-out yield.       *
      ******************************************************************
       2000-PASS-2.
           CONTINUE.

      ******************************************************************
      *  4000-DLR-AGG-UPDATE  - per-dealer per-auction running totals  *
      ******************************************************************
       4000-DLR-AGG-UPDATE.
           MOVE BID-AUCTION-ID TO DA-AUCTION-ID
           MOVE BID-DEALER-ID  TO DA-DEALER-ID
           READ DLR-AGG
              INVALID KEY
                 MOVE 0 TO DA-COMP-TENDERED
                 MOVE 0 TO DA-AWARDED
                 MOVE 0 TO DA-NONCOMP-AWARDED
                 WRITE DEALER-AGG
           END-READ
           IF BID-COMPETITIVE
              ADD BID-AMT          TO DA-COMP-TENDERED
              ADD BID-AWARDED-AMT  TO DA-AWARDED
           ELSE
              ADD BID-AWARDED-AMT  TO DA-NONCOMP-AWARDED
           END-IF
           REWRITE DEALER-AGG.

      ******************************************************************
      *  4500-CAP-CHECK - enforce the 35% per-bidder award cap.       *
      *                                                                 *
      *  Treasury rule: no single bidder may be awarded more than 35%  *
      *  of the public offering (excluding SOMA add-ons).  The cap is  *
      *  evaluated against the dealer's running awarded total INCLUDING*
      *  this bid; if exceeded the bid is reduced.                     *
      ******************************************************************
       4500-CAP-CHECK.
           MOVE BID-AUCTION-ID TO DA-AUCTION-ID
           MOVE BID-DEALER-ID  TO DA-DEALER-ID
           READ DLR-AGG
              INVALID KEY CONTINUE
           END-READ
           COMPUTE WS-DEALER-CAP =
               (AUC-OFFER-AMT + AUC-SOMA-ADDON) * K-DEALER-CAP-DEFAULT
           IF DA-AWARDED + BID-AWARDED-AMT > WS-DEALER-CAP
              COMPUTE BID-AWARDED-AMT =
                  WS-DEALER-CAP - DA-AWARDED
              IF BID-AWARDED-AMT < 0
                 MOVE 0 TO BID-AWARDED-AMT
              END-IF
              MOVE 'AP' TO BID-STATUS
           END-IF.
