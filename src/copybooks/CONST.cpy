      ******************************************************************
      *  CONST -  System-wide constants                                 *
      ******************************************************************
       01  AUCTORIX-CONSTANTS.
           05  K-MIN-BID-AMT              PIC S9(13)V99 COMP-3
                                          VALUE +100.00.
           05  K-MAX-BID-AMT              PIC S9(13)V99 COMP-3
                                          VALUE +5000000000.00.
           05  K-NONCOMP-MAX              PIC S9(13)V99 COMP-3
                                          VALUE +10000000.00.
           05  K-MIN-YIELD-INC            PIC S9(3)V9(6) COMP-3
                                          VALUE +0.000050.
           05  K-DEALER-CAP-DEFAULT       PIC S9(1)V9(4) COMP-3
                                          VALUE +0.3500.
      *    Day-count divisors
           05  K-ACT360                   PIC 9(4) VALUE 360.
           05  K-ACT365                   PIC 9(4) VALUE 365.
      *    GL accounts
           05  K-ACCT-PROCEEDS            PIC X(10)
                                          VALUE '1011002000'.
           05  K-ACCT-DEBT-OUTSTAND       PIC X(10)
                                          VALUE '2120100000'.
           05  K-ACCT-ACCRUED-INT         PIC X(10)
                                          VALUE '2120200500'.
           05  K-ACCT-DISCOUNT            PIC X(10)
                                          VALUE '2120300100'.
           05  K-ACCT-PREMIUM             PIC X(10)
                                          VALUE '2120300200'.
           05  K-ACCT-RESIDUAL            PIC X(10)
                                          VALUE '9999999999'.
           05  K-CCY-USD                  PIC X(3) VALUE 'USD'.
