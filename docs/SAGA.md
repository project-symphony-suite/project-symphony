# Booking and payment consistency

[Sequence diagram](diagrams/booking-saga-flow.mmd) · [Event catalog](../contracts/events/README.md) · [Saga decision](adr/0005-saga-booking-payment.md)

## Reproduce the drill

Check out the latest main branches of Booking and Payment alongside this platform repository. Use Java 21, Maven, dbmate 2.39.0, Docker Compose and uv. Build the two packaged services from the platform directory.

```sh
make -C ../booking-service build
make -C ../payment-service build
uv run --locked python scripts/saga_demo.py
```

Set `JAVA` and `DBMATE` to executable paths if they are outside the shell search path. The drill uses the default local Compose credentials, a unique Compose project, disposable PostgreSQL and Kafka volumes and dynamically selected ports. It stops its own processes and removes its own project volumes on exit. This is a local cross-repository exercise. Hosted gates run within each repository.

## Observed behavior

The run used two nights priced at 1250 and 1500 USD minor units, each with one unit available. The client received HTTP 201 for a pending booking. Confirmation requires a matching authorization before the deadline.

| Experiment | Observation | Invariant |
|---|---|---|
| Start Booking with Payment offline | Four simultaneous requests with the same key produced identical responses. A changed request and a competing hold each returned 409. | One pending booking holds both nights. |
| Start Payment | The queued creation led to one authorization for 2750 and a confirmed booking. Both slots stayed at zero. | Recovery requires no second client request. |
| Cancel twice after confirmation | Both slots returned to one. A compensating ledger entry offset the authorization. | Release and reversal occur once. |
| Restart Payment in decline mode | Payment failed. Booking cancelled and both slots returned to one. | A decline cannot confirm or retain inventory. |
| Delay approval by 12 seconds with a 7-second hold | Booking expired before the intent committed. The late authorization was voided. Both slots returned to one and the two ledger entries summed to zero. | A late success cannot resurrect an expired booking. |

The payment simulator performs authorization only. A void reverses that authorization. Captured funds would require a different refund workflow.

## Consistency review

**CAP during a partition.** Blocking delivery to Payment leaves Booking able to accept a pending hold while its own database is reachable. It cannot promise confirmation without an outcome. If the store that owns inventory becomes unreachable, accepting an unverified hold could oversell the last room. Booking therefore needs a successful local transaction. The offline worker exercise demonstrates missing communication at the application level. It does not simulate a split PostgreSQL cluster.

**PACELC during normal operation.** Locking all requested nights in date order makes conflicting writers wait and prevents two owners of the last unit. A separate consumer group lets Search answer quickly while a revision is still in transit. Use the Booking record for a purchase decision. A stale search result can lead to a 409 at reservation time. The two paths choose different latency and consistency trade-offs.

**Two-phase commit versus a saga.** A two-phase coordinator would first collect durable prepare votes from the participants, then record and broadcast a commit or rollback decision. If the coordinator vanished after prepare, a participant might retain locks until it learned the decision. A payment provider that cannot prepare a transaction cannot participate in that protocol. Here each database commits its own business change with an outbox record. The hold can expire independently. Compensation is observable work, so an operator may see an expired booking and an outstanding authorization briefly.

**Replay and recovery.** A relay crash between broker acknowledgement and the publication mark can duplicate an event. A repeated command must reuse its idempotency key. Events use stable IDs and per-booking payment references. Search applies revisions so a delayed confirmation cannot replace a later cancellation. Inspect the authoritative booking, payment intent, ledger, unpublished rows, group lag and dead-letter references using the booking correlation ID before replay. Never issue a fresh payment ID to recover a stalled booking.

## Rollout

1. Apply the service migrations before starting new writers. Keep existing data and historical events.
1. Run `make topics`. Deploy the updated Search, Analytics and Notification consumers first. They must understand the new terminal event types.
1. Deploy Payment, then Booking with Kafka configured. The saga initiates payment from the quoted creation event. Legacy creations without payment instructions do not initiate a charge.
1. Monitor pending holds beyond their deadlines, unpublished events, consumer lag and dead letters. If a deployment fails, stop new booking intake first. Keep the expiry and compensation paths available to settle in-flight bookings before reverting workers. Preserve the inbox, outbox and ledger history.

## Phase 7.1 drill credentials

The disposable drill creates a fresh P-256 signing key and a synthetic guest per process. Booking and Payment receive only its public verification set. Each booking request carries a five-minute guest token for the same owner, including retries and cancellation. This isolates the saga from live credentials. Identity issuance and refresh are tested separately. Run with the Phase 7.1 service JARs and the locked platform dependencies.
