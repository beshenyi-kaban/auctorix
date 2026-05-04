       IDENTIFICATION DIVISION.
       PROGRAM-ID.    AUCSORT.
      ******************************************************************
      *                                                                 *
      *  AUCSORT - Sort the validated bid journal into bid-book order  *
      *  for the allocation engine.                                    *
      *                                                                 *
      *  Output ordering:                                              *
      *      1. Auction id ascending                                    *
      *      2. Bid type   (non-competitive first, then competitive)    *
      *      3. Yield      ascending  (lowest yield first wins)         *
      *      4. Timestamp  ascending  (FIFO at the margin)              *
      ******************************************************************
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT BID-IN  ASSIGN TO BIDJNL
               ORGANIZATION IS SEQUENTIAL.
           SELECT BID-OUT ASSIGN TO BIDBOOK
               ORGANIZATION IS SEQUENTIAL.
           SELECT SORT-WK ASSIGN TO SORTWK01.

       DATA DIVISION.
       FILE SECTION.
       SD  SORT-WK.
           COPY BIDREC.

       FD  BID-IN
           RECORD CONTAINS 256 CHARACTERS.
       01  BID-IN-REC                 PIC X(256).

       FD  BID-OUT
           RECORD CONTAINS 256 CHARACTERS.
       01  BID-OUT-REC                PIC X(256).

       WORKING-STORAGE SECTION.
       01  WS-RANK                    PIC 9(1).

       PROCEDURE DIVISION.
       0000-MAIN.
           SORT SORT-WK
               ON ASCENDING  KEY BID-AUCTION-ID
               ON DESCENDING KEY BID-TYPE
               ON ASCENDING  KEY BID-YIELD
               ON ASCENDING  KEY BID-TIMESTAMP
               USING  BID-IN
               GIVING BID-OUT.
           GOBACK.
