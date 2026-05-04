# auctorix

Batch processing library for sovereign-debt (Treasury bill, note and bond)
auction lifecycle: bid capture, primary-dealer authorization, single-price
(Dutch) and multi-price (English) allocation, accrued-interest settlement,
fail tracking, and general-ledger posting.

The implementation targets IBM Enterprise COBOL 6.x running under z/OS with
DB2 v12 for reference data and VSAM KSDS for the auction master and bid
journal. JCL is provided for the daily auction window, settlement (T+1) and
the end-of-day GL feed.

## Module map

| Program  | Function                                                  |
|----------|-----------------------------------------------------------|
| AUCBID00 | Tendered bid intake & syntactic validation                |
| AUCAUTH  | Primary-dealer authorization & limit check                |
| AUCSORT  | Bid book sort (yield ascending, price descending)         |
| AUCALOC  | Stop-out determination & pro-rata allocation              |
| AUCSETL  | Settlement amount, accrued interest, day-count            |
| AUCPOST  | General-ledger journal generation                         |
| AUCRPT   | Auction results, awarded-bidder advice & TRACE feed       |
| AUCRECN  | T+1 reconciliation against Fedwire DTC confirmations      |

## Conventions

* Money: `PIC S9(13)V99 COMP-3`. All intermediate computations carry a
  one-cent tolerance which is swept to a residual rounding account at end
  of cycle.
* Yield/price: `PIC S9(3)V9(6) COMP-3` (basis points implicit *1e6).
* Dates: ISO 8601 in working storage, packed Lilian on disk.
* Day-count basis for Bills: ACT/360. Notes & bonds: ACT/ACT (ICMA).

## Building & running

Compile order (see `jcl/COMPALL.jcl`): copybooks first, then leaf programs,
then orchestrators. Programs use `CALL` with `BY REFERENCE` linkage; no
dynamic CALL is used in production paths.

## Status

Internal use only. Not for distribution. Field-tested against the 2018-2024
auction tape archive; cycle 2024Q4 reconciles within $0.04 across 312
issues.
