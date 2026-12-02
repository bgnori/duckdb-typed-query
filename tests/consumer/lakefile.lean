import Lake
open Lake DSL

package consumer where
  moreLinkArgs := #["-L", "/usr/local/lib", "-lduckdb"]

require «duckdb-typed-query» from "../.."

@[default_target]
lean_exe consumer where
  root := `Main
