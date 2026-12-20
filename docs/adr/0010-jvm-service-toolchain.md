# ADR-0010: Use Java 21 and Maven for JVM Service Scaffolds

- **Status:** Accepted for service scaffolding
- **Date:** 2026-12-20

## Context

The Booking and Payment services need a consistent JVM toolchain before their domain and persistence work begins. The initial technology mapping permits Java or Kotlin, so an explicit choice is needed for reproducible scaffolds.

## Decision

Use Java 21 and Maven 3.10.3 for both service repositories. Use the JDK HTTP server for the initial operational endpoints and JUnit for tests. Keep each service independently buildable and deployable.

## Alternatives Considered

1. Kotlin with Maven: strong null-safety, but introduces a second language choice and compiler configuration for these first scaffolds.
1. Java with Gradle: viable JVM build option, but Maven gives a smaller, familiar initial configuration for the lab.

## Consequences

- Both repositories share a strict compiler, formatting, static checks, test, build, and scan command contract.
- The Java choice stays within the approved Java/Kotlin service mapping.
- No framework, database, or domain workflow is selected by this ADR; those choices remain for later implementation work.
