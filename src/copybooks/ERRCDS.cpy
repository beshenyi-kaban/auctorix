      ******************************************************************
      *  ERRCDS -  Reject / error code constants                       *
      ******************************************************************
       01  ERROR-CODES.
           05  ERR-OK                     PIC X(4) VALUE '0000'.
           05  ERR-BAD-AUCTION            PIC X(4) VALUE 'E001'.
           05  ERR-BAD-CUSIP              PIC X(4) VALUE 'E002'.
           05  ERR-AUCTION-CLOSED         PIC X(4) VALUE 'E003'.
           05  ERR-DEALER-INACTIVE        PIC X(4) VALUE 'E004'.
           05  ERR-DEALER-UNAUTH          PIC X(4) VALUE 'E005'.
           05  ERR-AMT-INVALID            PIC X(4) VALUE 'E006'.
           05  ERR-YIELD-RANGE            PIC X(4) VALUE 'E007'.
           05  ERR-MIN-INCREMENT          PIC X(4) VALUE 'E008'.
           05  ERR-EXPOSURE-CAP           PIC X(4) VALUE 'E009'.
           05  ERR-NONCOMP-CAP            PIC X(4) VALUE 'E010'.
           05  ERR-DUPLICATE              PIC X(4) VALUE 'E011'.
           05  ERR-LATE                   PIC X(4) VALUE 'E012'.
           05  ERR-SYSTEM                 PIC X(4) VALUE 'E999'.
