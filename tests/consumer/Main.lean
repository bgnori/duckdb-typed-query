import DuckDBTypedQuery.QueryBuilder.Sales

def main : IO Unit := do
  let connection ← LeanWebStudy.ParquetFFI.Connection.openMemory
  let rows ← LeanWebStudy.ParquetFFI.Connection.execute connection "SELECT 1::INTEGER"
  unless rows == #[#[.integer 1]] do
    throw (IO.userError "Unexpected result")
