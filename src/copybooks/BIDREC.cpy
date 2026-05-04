      ******************************************************************
      *  BIDREC  -  Bid record layout                                   *
      *                                                                 *
      *  Fixed 256-byte record written by the bid-intake program        *
      *  (AUCBID00) into the bid journal VSAM KSDS, key BID-KEY.        *
      *                                                                 *
      *  BID-AMT is tendered face amount in whole dollars.              *
      *  BID-YIELD is decimal yield (e.g. 0.04875 = 4.875%) carried     *
      *  with six implied decimals.                                     *
      *  Non-competitive bids (BID-TYPE = 'N') leave BID-YIELD zero.    *
      ******************************************************************
       01  BID-RECORD.
           05  BID-KEY.
               10  BID-AUCTION-ID         PIC X(12).
               10  BID-SEQ-NO             PIC 9(8).
           05  BID-DEALER-ID              PIC X(8).
           05  BID-CUSIP                  PIC X(9).
           05  BID-TYPE                   PIC X(1).
               88  BID-COMPETITIVE        VALUE 'C'.
               88  BID-NON-COMPETITIVE    VALUE 'N' 'n'.
               88  BID-INDIRECT           VALUE 'I'.
           05  BID-AMT-RAW                PIC X(15).
           05  BID-AMT                    PIC S9(13)V99 COMP-3.
           05  BID-YIELD                  PIC S9(3)V9(6) COMP-3.
           05  BID-PRICE                  PIC S9(3)V9(6) COMP-3.
           05  BID-TIMESTAMP              PIC X(26).
           05  BID-CHANNEL                PIC X(4).
               88  BID-CHAN-DIRECT        VALUE 'TAAP'.
               88  BID-CHAN-FEDWIRE       VALUE 'FW  '.
               88  BID-CHAN-MEMBER        VALUE 'MEMB'.
           05  BID-STATUS                 PIC X(2).
               88  BID-PENDING            VALUE 'PE'.
               88  BID-VALID              VALUE 'OK' 'VL'.
               88  BID-REJECTED           VALUE 'RJ'.
               88  BID-AWARDED-FULL       VALUE 'AF'.
               88  BID-AWARDED-PARTIAL    VALUE 'AP'.
           05  BID-AWARDED-AMT            PIC S9(13)V99 COMP-3.
           05  BID-REJECT-CODE            PIC X(4).
           05  BID-FILLER                 PIC X(64).
