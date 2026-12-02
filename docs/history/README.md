# Design History Archive

This archive preserves the design discussions and experiments that led to the
standalone `duckdb-typed-query` library. The records below are historical
snapshots, not the current API contract or release plan. For current behavior,
see the [project README](../../README.md) and [v0.1.0 release plan](../release-plan-0.1.0.md).

## Timeline

1. **Parquet execution choices** — [Parquet approach study](parquet-approach.md)
   compares the DuckDB CLI, DuckDB C API, Arrow/Parquet FFI, and other options.
   The initial approach favored starting with the CLI and keeping an application
   boundary that could later switch to the C API.
2. **Lean Dataset experiment** — [Original Dataset design](archive/dataset-original-design.md)
   explored a TMD-inspired, typed Dataset API with DuckDB used for Parquet I/O
   and Lean used for in-memory operations.
3. **Dataset MVP plan and implementation record** —
   [Dataset MVP plan](archive/dataset-mvp-plan.md) records its proposed
   contracts and the later implementation status. This approach highlighted
   the distinction between compile-time schema knowledge, runtime validation,
   NULL semantics, and resource limits.
4. **Shift to DuckDB-executed queries** — [Query builder policy](duckdb-query-builder.md)
   records the change from materializing a Dataset in Lean to describing typed
   queries for DuckDB to execute.
5. **Implementation review** — [Pre-implementation review](duckdb-query-builder-review.md)
   identified open questions around scope, type guarantees, schema checks,
   NULLs, snapshots, SQL boundaries, errors, and resource targets.
6. **Initial contract and prototype** — [Initial query-builder specification](duckdb-query-builder-spec.md)
   captured the supported operations and types, expected SQL semantics, runtime
   validation, test cases, and prototype status before the library became
   standalone.

## Provenance and interpretation

These documents were copied from
`LeanWebStudy/docs/application-study` at source revision
[`b03d63cdd5262e28a2c2d22198d01ac5178815f8`](https://github.com/bgnori/LeanWebStudy/tree/b03d63cdd5262e28a2c2d22198d01ac5178815f8/docs/application-study).
Their full text is kept here so the reasoning and decisions can be followed
without opening that repository. Links to the former application source code
are pinned to the same revision and are supplementary context; the current
library sources and contract are in this repository.

The records describe successive, sometimes incompatible proposals. In
particular, the Dataset MVP's NULL and operation rules were not carried forward
as requirements for the DuckDB query builder. The policy, review, and initial
specification are also time-bound snapshots; use the current README for
implemented behavior.
