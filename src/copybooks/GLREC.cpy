      ******************************************************************
      *  GLREC -  General-ledger journal record                        *
      *  One physical record per debit or credit leg.                   *
      ******************************************************************
       01  GL-RECORD.
           05  GL-BATCH-ID                PIC X(12).
           05  GL-JOURNAL-ID              PIC X(16).
           05  GL-LINE-NO                 PIC 9(5).
           05  GL-VALUE-DATE              PIC X(10).
           05  GL-POST-DATE               PIC X(10).
           05  GL-ACCOUNT                 PIC X(10).
           05  GL-COST-CENTER             PIC X(6).
           05  GL-CCY                     PIC X(3).
           05  GL-DR-CR                   PIC X(1).
               88  GL-DEBIT               VALUE 'D'.
               88  GL-CREDIT              VALUE 'C'.
           05  GL-AMOUNT                  PIC S9(13)V99 COMP-3.
           05  GL-AMOUNT-LCY              PIC S9(13)V99 COMP-3.
           05  GL-FX-RATE                 PIC S9(7)V9(8) COMP-3.
           05  GL-AUCTION-ID              PIC X(12).
           05  GL-DEALER-ID               PIC X(8).
           05  GL-DESCRIPTION             PIC X(60).
           05  GL-FILLER                  PIC X(40).
