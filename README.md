# duckdb-typed-query

A Lean 4 typed query builder for local Parquet files executed by DuckDB. Queries
describe their input and output schemas in Lean; execution validates required
input columns, result columns and values. The supported operations include
filtering, projection, inner joins, single-key grouping, sorting and limiting.
Results are materialized in memory.

## Requirements and installation

Use Lean 4.35.0 (the version in `lean-toolchain`) and the DuckDB 1.4.4 C
library and header (`/usr/local/lib/libduckdb.so` and
`/usr/local/include/duckdb.h`). Ensure the dynamic loader can find the library,
for example by running `ldconfig` after installation. The included Lake
configuration links `/usr/local/lib`.

In a Lean project's `lakefile.lean`, pin a revision:

```lean
package myProject where
  moreLinkArgs := #["-L", "/usr/local/lib", "-lduckdb"]

require «duckdb-typed-query» from git
  "https://github.com/bgnori/duckdb-typed-query" @ "<commit>"
```

Lake does not propagate package link arguments to downstream executables, so
the consuming package must supply these arguments even though this library
also declares them. Run `lake update`, then `lake build`.

## Example

```lean
import DuckDBTypedQuery.QueryBuilder.Sales

open LeanWebStudy.QueryBuilder

def run (file : System.FilePath) : IO (Array Sales.CityRevenue) := do
  let connection ← LeanWebStudy.ParquetFFI.Connection.openMemory
  Sales.fetchCitiesByMinimumRevenue connection file 5000
```

The file must have nullable `city : VARCHAR` and `amount : INTEGER` columns.
`DuckDBTypedQuery.QueryBuilder.TextRecords` contains a further example.
The `LeanWebStudy.*` namespaces are retained for compatibility with the
original application; module imports use the `DuckDBTypedQuery` prefix.

## Supported contract

The API is deliberately narrower than SQL. It accepts local Parquet inputs and
the following DuckDB logical types:

| DuckDB type | Lean scalar type | Notes |
| --- | --- | --- |
| `BOOLEAN` | `Bool` | |
| `INTEGER` | `Int` | Filter parameters and decoded values are checked against signed 32-bit range. |
| `BIGINT` | `Int` | Filter parameters and decoded values are checked against signed 64-bit range. |
| `VARCHAR` | `String` | |

Other DuckDB types are not supported in query results. Input schemas list the
columns used by the query; each declared input field must be nullable because
the current Parquet schema inspection does not establish a non-null
constraint. Input column order is ignored, names must match exactly (with
case-insensitive ambiguity detection), and additional input columns are
allowed. Declared input nullability does not assert that the file contains a
NULL or that it does not.

Output fields are checked in order by exact name and type, including for empty
results. A nullable output field is represented as `Option`; a NULL in a
non-nullable output field is an error. Query values and file paths are bound as
parameters, and identifiers are quoted. Query and file-path strings containing
NUL bytes are rejected.

| Operation | Semantics |
| --- | --- |
| Filter | DuckDB comparison semantics apply. A predicate evaluating to NULL is excluded by `WHERE`. |
| Inner join | Equality semantics apply; NULL join keys do not match. |
| Grouping | One key is supported; NULL keys form a group. `count(*)` counts rows, while `sum` ignores NULLs and returns NULL for an all-NULL group. |
| Sum | The supported sum input is nullable `INTEGER`; its aggregate is cast to nullable `BIGINT`. A DuckDB cast/execution error is reported if the result cannot fit. |
| Sort | Explicit keys only; NULLs are last in both directions. String keys use binary collation. Equal keys have no additional stable-order guarantee. |
| Limit | A non-negative `Nat` count; zero yields no rows. |

Queries validate each source's required names and exact logical types before
execution, then validate result names, types, widths and values. Failures are
reported as `IO` errors with an invalid-query, invalid-result-schema,
input-inspection, input-schema, query-execution or result-validation context.
An empty result is a successful result, not an error. Source inspection and
query execution are separate reads: callers must not modify input files during
an `execute` call; the library does not promise a cross-read snapshot. Results
are fully materialized in memory, with no streaming, timeout or cancellation
API.

This is an experimental, intentionally limited API, not a general SQL builder.

## Development

For a reproducible development environment, install Docker and the VS Code Dev
Containers extension, then use **Dev Containers: Reopen in Container**. The
container installs the Lean toolchain from `lean-toolchain`, the Lean VS Code
extension, a C compiler, and the same DuckDB 1.4.4 library used in CI. The
container currently targets Linux amd64; other hosts need amd64 emulation.
Rebuild the container after changing `lean-toolchain` or the container
configuration.

Run `lake build` and `lake test`. The integration tests create temporary
Parquet files using the DuckDB C library and cover NULLs, empty results,
filtering, identifier and value quoting, joins, grouping, sorting, limits and
representative schema and decoding failures; the DuckDB CLI is not required.
CI also runs the README query example from a separate consuming Lake project.

See the [v0.1.0 release plan](docs/release-plan-0.1.0.md) for the release
scope and remaining checklist. The [design history archive](docs/history/README.md)
records how the implementation evolved from the earlier Dataset experiments.
