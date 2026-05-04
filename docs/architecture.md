# Architecture

## Overview

`auctorix` is structured as a chain of single-purpose batch programs that
exchange data through QSAM sequential files (`.BIDIN`, `.BIDBOOK`, `.BIDAWD`,
`.SETOUT`, `.GLFEED`) and two VSAM KSDS clusters: the auction master
(`AUCMSTR`, key = auction id) and the dealer-aggregate scratch
(`DLRAGG`, key = auction id + dealer id).

```
                  ┌──────────┐
   bid feed ───►  │ AUCBID00 │  ──► BIDJNL (KSDS) ──► BIDREJ (rejects)
                  └────┬─────┘
                       │
                       ▼
                  ┌──────────┐
                  │ AUCSORT  │  ──► BIDBOOK (sequential, sort order)
                  └────┬─────┘
                       │
                       ▼
                  ┌──────────┐                AUCMSTR (I/O)
                  │ AUCALOC  │  ◄─────────►   DLRAGG  (I/O)
                  └────┬─────┘
                       │
                       ▼
                    BIDAWD ──► AUCRPT ──► RESULT, ADVICE, TRACE
                       │
                       ▼
                  ┌──────────┐
                  │ AUCSETL  │  ──► SETOUT  ──► AUCPOST  ──► GLFEED
                  └────┬─────┘                     │
                       │                           ▼
                       └─► AUCRECN ◄── CONFIRM    GL accept (downstream)
```

## Concurrency

All pipeline steps are single-threaded batch jobs. The intake program is
the only one that may run concurrently with the gateway (which appends
to `BIDIN(+1)` between cycles); intake reads `BIDIN(0)` so the writer and
reader do not collide.

## Auction-master record locking

`AUCALOC` opens `AUCMSTR` `I-O` to update the stop-out yield, the
bid-to-cover ratio and the awarded totals. The intake program also opens
the master `INPUT` for reference. There is no application-level lock; we
rely on RLS (record-level sharing) on the KSDS to serialize the writers.
In practice intake and allocation never overlap inside the same auction
window so the RLS path is exercised only on day-end housekeeping.

## Error handling philosophy

Programs return:

* `RC=0`  — clean run, all records processed.
* `RC=4`  — non-fatal data condition (e.g. some bids rejected); downstream
            jobs may continue.
* `RC=8`  — at least one settlement break exceeded tolerance.
* `RC=16` — file I/O error or unexpected SQLCODE; pipeline halts.

Sub-cent rounding differences accumulate to a residual line written by
`AUCPOST` to GL account `9999999999`.
