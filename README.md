# duckdb-typed-query

A Lean 4 typed query builder for local Parquet files executed by DuckDB. Queries
describe their input and output schemas in Lean; execution validates the input
columns, result types and values. The supported operations include filtering,
projection, inner joins, single-key grouping, sorting and limiting. Results are
materialized in memory.

## Requirements and installation

Use the Lean version in `lean-toolchain` and the DuckDB 1.4.4 C library and
header (`/usr/local/lib/libduckdb.so` and `/usr/local/include/duckdb.h`). Ensure
the dynamic loader can find the library, for example by running `ldconfig`
after installation. The included Lake configuration links `/usr/local/lib`.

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
Failures in input inspection, query execution or result validation are
reported as IO errors. This is an experimental API, not a general SQL builder.

## Development

Run `lake build` and `lake test`. The integration tests create temporary
Parquet files using the DuckDB C library; the DuckDB CLI is not required.
