# Preventing runtime failures before release

Run the repository checks locally and inspect the GitHub Actions job `Required quality` on the latest PR commit. Review the workflow and every script it calls when changing a gate. A green run covers the paths exercised and the patterns the analyzers recognize. It cannot guarantee production inputs, scheduling or resource availability.

## Checks and test design

| Repositories | Automated analysis | Failure cases to exercise when changing code |
| --- | --- | --- |
| Booking, Payment (Java) | NullAway with Error Prone, SpotBugs, PMD and JaCoCo | For null dereferences, bad casts, empty optionals, missing SQL rows and parsing errors, test missing fields, explicit nulls, wrong types and empty results. Test illegal state transitions, array bounds, zero divisors, overflow, concurrent modification and database timeouts. |
| Gateway, Notification (TypeScript) | Strict TypeScript, type-aware ESLint and Vitest | Compile unknown names and optional access out of the build. Validate external values before narrowing. Test malformed JSON and URI escapes, invalid ranges, unknown keys, rejected promises and shutdown errors. Await work and propagate uncaught failures to the process boundary. |
| Search, Analytics and platform scripts (Python) | Strict mypy and Pyright, Ruff and pytest | Check undefined or unbound names, optional attributes, invalid types, missing imports and forgotten awaits. Exercise missing keys, bad indexes, conversion errors, zero divisors, invalid state, timeouts and task exceptions. Await background tasks and test cancellation. |
| Identity, Matching (Go) | NilAway, Go vet, lint and race-enabled tests | Exercise nil pointers and typed nils, nil map writes, short slices, failed assertions, zero divisors and returned errors. Test concurrent map access, channel ownership, cancellation and bounded goroutine shutdown. |
| Location (Rust) | Compiler checks, Clippy and LLVM coverage | Propagate errors instead of unwrapping fallible values. Test malformed input, bounds, overflow, division by zero, borrow conflicts, poisoned locks, failed tasks and timeouts. Review unsafe code and lock lifetimes explicitly. |

## Verification

- In a disposable copy, introduce one failure at a time. Try a nullable dereference in Java or Go, an undefined identifier or floating promise in TypeScript, an optional attribute or unawaited coroutine in Python and an unchecked unwrap in Rust. Confirm the intended diagnostic and a failing exit code. Discard the copy.
- Exercise malformed input and dependency outages through the public boundary. Assert the response and durable effects, including absence of duplicate writes. Bound waits so a deadlock fails the test.
- Check line coverage of at least 80% and branch coverage of at least 75% in Java, TypeScript and Python. Go checks statements and instrumented lines at 80%. Rust checks LLVM lines at 80%. Neither of those last two measurements establishes branch coverage.
- Before a release involving resource-sensitive changes, run targeted load and soak tests with realistic limits. Track memory growth, stack depth, event loop lag, queue depth, outstanding tasks and lock waits. Exercise backpressure and graceful shutdown. These release tests require a representative environment and are separate from the PR checks.
- In production, monitor error rates, latency, restarts and resource saturation. Use staged rollout and rollback for failures that depend on real traffic, including memory exhaustion, recursion, starvation and rare races.

## TypeScript error handling

Use `async` and `await`. Prefer `try` and `catch` over promise chains when translating an error, adding context or recovering. Treat the thrown value as unknown until narrowed. Preserve the cause when wrapping it, avoid logging sensitive payloads and release owned resources in `finally`. Let callers handle failures when the current function has no recovery action. Test the rejection path, including failures during cleanup.

## Measuring effectiveness

For each release cohort, count distinct confirmed defects found before release and those first found in production during a fixed observation window. Divide the first count by the sum of both counts. Count each root cause once and report sample size, observation window and severity. Track CI discoveries separately from manual review. Compare like cohorts before and after introducing a gate. Synthetic probes and coverage percentages measure different things and do not enter this calculation.
