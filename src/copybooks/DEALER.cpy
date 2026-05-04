      ******************************************************************
      *  DEALER -  Primary-dealer reference record                      *
      ******************************************************************
       01  DEALER-RECORD.
           05  DLR-ID                     PIC X(8).
           05  DLR-NAME                   PIC X(40).
           05  DLR-LEI                    PIC X(20).
           05  DLR-STATUS                 PIC X(1).
               88  DLR-ACTIVE             VALUE 'A'.
               88  DLR-SUSPENDED          VALUE 'S'.
               88  DLR-PENDING            VALUE 'P'.
      *    Single-bidder award limit, expressed as a fraction of the
      *    offering amount.  Treasury rule: 35% per bidder per issue.
           05  DLR-AWARD-CAP-PCT          PIC S9(1)V9(4) COMP-3.
      *    Dollar exposure cap per auction (overrides the percentage
      *    limit when smaller).
           05  DLR-EXPOSURE-CAP           PIC S9(13)V99 COMP-3.
           05  DLR-NET-LONG-POS           PIC S9(13)V99 COMP-3.
           05  DLR-CONTACT-EMAIL          PIC X(40).
           05  DLR-API-TOKEN              PIC X(64).
           05  DLR-LAST-AUTH-TS           PIC X(26).
           05  DLR-FILLER                 PIC X(20).
