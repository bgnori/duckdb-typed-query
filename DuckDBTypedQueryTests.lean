import DuckDBTypedQuery.QueryBuilder.Sales
import DuckDBTypedQuery.QueryBuilder.TextRecords

open LeanWebStudy
open LeanWebStudy.QueryBuilder

example (query : Query Sales.Input) : True := by
  have _ := query.filterInt32Ge (col Sales.amount) 1000
  fail_if_success
    have _ := query.filterInt32Ge (col Sales.city) 1000
  fail_if_success
    have _ : Column Sales.Input Sales.revenue := col Sales.revenue
  trivial

def expectFailure (action : IO α) (message : String) : IO Unit := do
  let error ← try
    discard action
    pure none
  catch error =>
    pure (some error.toString)
  match error with
  | some error =>
    unless (error.splitOn message).length > 1 do
      throw (IO.userError s!"Expected error containing '{message}', got '{error}'")
  | none => throw (IO.userError s!"Expected failure: {message}")

def main : IO Unit := do
  let connection ← ParquetFFI.Connection.openMemory
  IO.FS.withTempDir fun dir => do
    let file := dir / "sales.parquet"
    let path := file.toString.replace "'" "''"
    discard <| Dataset.DuckDB.executeDataset connection
      s!"COPY (SELECT * FROM (VALUES ('A', 1000::INTEGER), ('A', 2000::INTEGER), ('B', 500::INTEGER), (NULL::VARCHAR, 3000::INTEGER)) AS sales(city, amount)) TO '{path}' (FORMAT PARQUET)"
    let rows ← (Sales.topCities file).execute connection
    unless rows.size == 2 do throw (IO.userError "Unexpected group count")
    let some first := rows[0]? | throw (IO.userError "Missing aggregate result")
    let city : Option String := first.get (col Sales.city)
    let orders : Int := first.get (col Sales.orders)
    let revenue : Option Int := first.get (col Sales.revenue)
    unless city == some "A" && orders == 2 && revenue == some 3000 do
      throw (IO.userError "Unexpected aggregate result")
    let filtered ← (Sales.salesInCity file "A" 1500).execute connection
    unless filtered.size == 1 do throw (IO.userError "Unexpected filtered result")
    expectFailure ((Sales.salesInCity file "A" 2147483648).execute connection)
      "filter value is outside INTEGER range"
    expectFailure ((Sales.topCities (dir / "missing.parquet")).execute connection)
      "Input schema inspection failed"
    let wrongFile := dir / "wrong.parquet"
    let wrongPath := wrongFile.toString.replace "'" "''"
    discard <| Dataset.DuckDB.executeDataset connection
      s!"COPY (SELECT 'A' AS city, 1::BIGINT AS amount) TO '{wrongPath}' (FORMAT PARQUET)"
    expectFailure ((Sales.topCities wrongFile).execute connection) "input column type mismatch"
