# duckdb-typed-query v0.1.0 Release Plan

[Project README](../README.md)

The design decisions and earlier alternatives are preserved in the
[design history archive](history/README.md).

## Goal

Publish `v0.1.0` as a reproducible Lean library with a clearly documented
contract and supported installation path. This is intentionally not a general
SQL builder: it reads local Parquet files through DuckDB and validates declared
input and output schemas.

## Scope

- Read local Parquet files through DuckDB.
- Support the implemented filters, projection, inner joins, single-key
  aggregation, sorting, and limits.
- Document compile-time checks and runtime input/result validation.
- Define the contract for NULLs, supported types, failures, and in-memory
  result materialization.
- Document Lean/DuckDB versions and Lake consumer setup.

Out of scope are arbitrary SQL, other data sources, writes, streaming,
general-purpose large-result handling, performance guarantees, and integration
with any particular application.

## Work phases

### 1. Define the release contract

- [x] Document supported types, operations, NULL behavior, and error conditions.
- [x] Align README expectations with integration-test behavior.
- [x] Explain which guarantees come from compile-time checks and which depend
  on runtime DuckDB/FFI validation.

### 2. Test important behavior and boundaries

- [x] Cover representative filter, projection, join, grouping, sort, and limit
  behavior.
- [x] Cover NULL values, empty results, missing and mismatched input columns,
  output type/range mismatches, and quoted values/identifiers.
- [x] Preserve compile-time rejection of invalid column/type combinations.

### 3. Complete consumer setup and CI

- [x] Build and test the library in CI.
- [x] Build and execute the README query example from a separate Lake consumer.
- [x] Document why the consumer package must provide the DuckDB linker flags.
- [x] Pin and checksum-verify the DuckDB version used in CI.

### 4. Publish the initial release

- [ ] Confirm the release candidate on CI and through the consumer example.
- [ ] Create the `v0.1.0` tag and GitHub release notes.
- [ ] Publish a reproducible dependency revision for consumers.

## Acceptance checklist

- [x] Supported operations, types, NULL behavior, and unsupported scope are
  documented.
- [x] Runtime validation guarantees and representative errors are explained.
- [x] Automated tests cover normal behavior, NULLs, empty results, and key
  schema/decoding failures.
- [x] CI builds/tests the library and runs a separate consumer project.
- [ ] Release notes and the `v0.1.0` tag are available.

## Release notes should include

- Supported operations and DuckDB/Lean versions.
- The explicitly limited type and data-source support.
- Runtime schema/value validation and its boundaries.
- Full in-memory result materialization and the lack of snapshot guarantees
  across input inspection and query execution.
- Confirmation that CI and the consumer example passed for the release commit.
