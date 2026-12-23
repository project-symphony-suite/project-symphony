# Service Port and Adapter Patterns

This guide applies the boundary rules in [ADR-0008](adr/0008-external-integration-port-adapter.md) to the polyglot service repositories. A use case depends on a service-owned interface (the port). A simulator, in-memory implementation, or remote client implements that interface. The composition root selects the adapter from configuration. Domain code does not import vendor SDKs, database clients, or transport-specific types.

## The implementation shape

1. Put an interface or protocol beside the use case that needs a capability.
1. Keep method inputs and outputs in domain-owned types.
1. Implement one deterministic in-memory or simulator adapter for local development.
1. Select the adapter in the service composition root using validated configuration.
1. Run the same contract tests against every adapter. Keep network tests behind local fixtures and bounded timeouts.
1. Add the production adapter only after that dependency's phase establishes its schema, protocol, and failure policy.

## Language patterns

| Language | Port form | Adapter form | Current Project Symphony example |
|---|---|---|---|
| Go | Small interface returning domain types and errors | Struct implementing the interface; inject it into handler/use case | Identity `UserRepository`; Matching `LocationClient` and fake client tests |
| Java | Domain-owned interface and records | Adapter class implementing the interface | Payment `PaymentProvider`, `SimulatedPaymentGatewayAdapter`, contract test |
| TypeScript | `interface` with domain request/receipt types | Class/object implementing the interface | Notification `EmailSender`, `SmsSender`, `PushSender`, simulator adapters, shared contract tests |
| Python | `typing.Protocol` | Concrete class implementing the protocol | Search `ListingIndex`/`InMemoryListingIndex`; Analytics `EventSink`/`InMemoryEventSink` |
| Rust | Trait with owned domain values and `Result` | Struct implementing the trait; pass it to the handler/use case | Location `LocationStore`/`InMemoryLocationStore`; HTTP parsing remains outside the domain model |

## Example: Go

```go
type LocationClient interface {
    Nearby(context.Context, float64, float64) ([]Candidate, error)
}

type RideService struct { locations LocationClient }
```

The HTTP client adapter owns URL construction, response decoding, and timeout policy. Tests inject a fake `LocationClient` and verify candidate selection without calling a live service.

## Example: Python

```python
class ListingIndex(Protocol):
    def upsert(self, document: dict[str, object]) -> None: ...
    def search(
        self, terms: list[str], city: str | None, limit: int
    ) -> list[tuple[int, dict[str, object]]]: ...
```

Search uses `InMemoryListingIndex` behind this protocol. Analytics follows the same boundary with `EventSink`; its in-memory implementation counts synthetic event types without retaining payload attributes.

## Example: Rust

```rust
trait LocationStore {
    fn upsert(&self, location: Location) -> Result<(), StoreError>;
    fn nearby(&self, lat: f64, lng: f64, radius_km: f64) -> Result<Vec<(f64, Location)>, StoreError>;
}
```

Location retains an `InMemoryLocationStore` for local domain tests and uses a Redis GEO adapter for persistent process-independent location lookup. Heartbeat TTLs bound freshness and stale members are removed from the GEO index.

## Example: Java

```java
public interface PaymentProvider {
  Authorization authorize(AuthorizationRequest request);
}
```

`SimulatedPaymentGatewayAdapter` implements this port. Payment use cases can be tested against a predictable provider contract without a vendor SDK.

## Example: TypeScript

```ts
export interface EmailSender {
  send(message: Message): Promise<DeliveryReceipt>;
}
```

`SimulatorSender` implements the email, SMS, and push contracts. The delivery endpoint receives the configured adapter from the composition root.

## Phase boundaries

- Phase 3 uses in-memory adapters and simulators to establish service behavior and contracts.
- Phase 4 defines per-service schemas and migration conventions and implements PostgreSQL, Redis, OpenSearch, and ClickHouse adapters.
- Phase 5 defines Kafka and notification queue contracts before producers, consumers, or workers are introduced.
- Phase 8 owns real-time WebSocket streaming behavior.

Do not label an in-memory adapter durable, and do not report a deferred infrastructure adapter as implemented. A remote adapter must validate upstream responses, set a timeout, return a domain error, and avoid logging credentials or payload PII.
