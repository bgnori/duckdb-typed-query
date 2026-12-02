import DuckDBTypedQuery.QueryBuilder.Sales

def main : IO Unit := do
  let connection ← LeanWebStudy.ParquetFFI.Connection.openMemory
  IO.FS.withTempDir fun dir => do
    let file := dir / "sales.parquet"
    let path := file.toString.replace "'" "''"
    discard <| LeanWebStudy.Dataset.DuckDB.executeDataset connection
      s!"COPY (SELECT * FROM (VALUES ('A', 1000::INTEGER), ('B', 500::INTEGER)) AS sales(city, amount)) TO '{path}' (FORMAT PARQUET)"
    let rows ← LeanWebStudy.QueryBuilder.Sales.fetchCitiesByMinimumRevenue
      connection file 500
    unless rows.size == 2 do
      throw (IO.userError "Unexpected downstream query result size")
    unless rows.any (fun row => row.city == some "A" && row.revenue == some 1000) do
      throw (IO.userError "Unexpected downstream query result")
