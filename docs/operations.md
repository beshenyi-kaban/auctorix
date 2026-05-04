# Operations runbook

## Daily schedule (ET)

| Time   | Step                         | JCL              |
|--------|------------------------------|------------------|
| 08:00  | Pre-stage AUCMSTR for the day's announcements |  manual    |
| 11:30  | Open intake (gateway online) |                  |
| 13:00  | Close intake; submit AUCDAILY| `AUCDAILY.JCL`   |
| 13:30  | Publish results              | (within AUCDAILY)|
| 15:00  | Settlement preview run       | `AUCSETL.JCL`    |
| T+1 06:00 | Reconciliation             | `AUCRECN` step   |

## Common breaks & resolution

* **E007 yield outside range.** Compare BID-YIELD against announced
  AUC-LOW-YIELD / AUC-HIGH-YIELD; usually a gateway scaling issue
  (basis points vs decimal).

* **E008 yield increment.** Tendered yield is not a multiple of
  0.005% (half basis point). Re-tender required.

* **E011 duplicate.** Same auction id and sequence number already in the
  bid journal. The gateway should regenerate the sequence; we do not
  back out the original.

* **Settlement break > $0.05.** Check pricing run log (AUCSETL); the
  most frequent cause is a missing AUC-COUPON-RATE on a reopened note.

## Restart points

`AUCALOC` is *not* idempotent. If the step abends after writing some
`BIDAWD` records, restart by deleting the partial output and rerunning
from STEP030. `AUCPOST` *is* idempotent provided the GL accepter
de-dupes on `GL-JOURNAL-ID`.
