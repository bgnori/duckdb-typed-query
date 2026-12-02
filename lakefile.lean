import Lake
open Lake DSL

package «duckdb-typed-query» where
  version := v!"0.1.0"
  moreLinkArgs := #["-L", "/usr/local/lib", "-lduckdb"]

@[default_target]
lean_lib DuckDBTypedQuery

target duckdbbridge.o pkg : System.FilePath := do
  let src <- inputFile (pkg.dir / "native" / "duckdb.c") true
  buildO (pkg.buildDir / "native" / "duckdbbridge.o") src
    #["-I", (← getLeanIncludeDir).toString] #["-fPIC", "-Wall", "-Wextra", "-Werror"]

extern_lib duckdbbridge pkg := do
  let obj <- duckdbbridge.o.fetch
  buildStaticLib (pkg.staticLibDir / nameToStaticLib "duckdbbridge") #[obj]

@[test_driver]
lean_exe DuckDBTypedQueryTests where
  root := `DuckDBTypedQueryTests
