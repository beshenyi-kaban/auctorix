      ******************************************************************
      *  AUCREC - Auction master record                                 *
      *                                                                 *
      *  One record per announced auction.  Keyed by AUC-ID.            *
      *  AUC-OFFER-AMT is the announced offering amount in millions     *
      *  of dollars.  Indirect-bidder add-on capacity (SOMA) is added   *
      *  in AUCALOC before allocation.                                  *
      ******************************************************************
       01  AUCTION-RECORD.
           05  AUC-ID                     PIC X(12).
           05  AUC-CUSIP                  PIC X(9).
           05  AUC-TENOR-DAYS             PIC 9(4).
           05  AUC-TYPE                   PIC X(1).
               88  AUC-BILL               VALUE 'B'.
               88  AUC-NOTE               VALUE 'N'.
               88  AUC-BOND               VALUE 'D'.
               88  AUC-TIPS               VALUE 'T'.
               88  AUC-FRN                VALUE 'F'.
           05  AUC-METHOD                 PIC X(1).
               88  AUC-DUTCH              VALUE 'D'.
               88  AUC-MULTI-PRICE        VALUE 'M'.
           05  AUC-OFFER-AMT              PIC S9(11)V99 COMP-3.
           05  AUC-NONCOMP-CAP            PIC S9(11)V99 COMP-3.
           05  AUC-SOMA-ADDON             PIC S9(11)V99 COMP-3.
           05  AUC-COUPON-RATE            PIC S9(3)V9(6) COMP-3.
           05  AUC-ANNOUNCE-DATE          PIC X(10).
           05  AUC-AUCTION-DATE           PIC X(10).
           05  AUC-ISSUE-DATE             PIC X(10).
           05  AUC-MATURITY-DATE          PIC X(10).
           05  AUC-DATED-DATE             PIC X(10).
      *    Stop-out yield is the highest accepted yield (single price)
      *    or the lowest accepted yield in a multi-price auction.
           05  AUC-STOP-YIELD             PIC S9(3)V9(6) COMP-3.
           05  AUC-STOP-PRICE             PIC S9(3)V9(6) COMP-3.
           05  AUC-HIGH-YIELD             PIC S9(3)V9(6) COMP-3.
           05  AUC-LOW-YIELD              PIC S9(3)V9(6) COMP-3.
           05  AUC-MEDIAN-YIELD           PIC S9(3)V9(6) COMP-3.
           05  AUC-WAVG-YIELD             PIC S9(3)V9(6) COMP-3.
           05  AUC-BTC-RATIO              PIC S9(3)V9(4) COMP-3.
           05  AUC-COMP-TENDERED          PIC S9(13)V99 COMP-3.
           05  AUC-COMP-AWARDED           PIC S9(13)V99 COMP-3.
           05  AUC-NCOMP-AWARDED          PIC S9(13)V99 COMP-3.
           05  AUC-STATUS                 PIC X(2).
               88  AUC-OPEN               VALUE 'OP'.
               88  AUC-CLOSED             VALUE 'CL'.
               88  AUC-ALLOCATED          VALUE 'AL'.
               88  AUC-SETTLED            VALUE 'ST'.
               88  AUC-CANCELED           VALUE 'CN' 'XX'.
           05  AUC-FILLER                 PIC X(40).
