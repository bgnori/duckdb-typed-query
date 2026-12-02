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

def expectDecodeFailure (schema : Schema) (result : Dataset.DuckDB.QueryResult)
    (message : String) : IO Unit := do
  match decodeResult schema result with
  | .error error =>
    unless (error.splitOn message).length > 1 do
      throw (IO.userError s!"Expected decode error containing '{message}', got '{error}'")
  | .ok _ => throw (IO.userError s!"Expected decode failure: {message}")

def quotedNameField : Field :=
  { name := "select\"quoted", type := .string, nullable := true }

abbrev QuotedNameSchema : Schema := [quotedNameField]

def main : IO Unit := do
  let connection ← ParquetFFI.Connection.openMemory
  IO.FS.withTempDir fun dir => do
    let file := dir / "sales' data.parquet"
    let path := file.toString.replace "'" "''"
    discard <| Dataset.DuckDB.executeDataset connection
      s!"COPY (SELECT * FROM (VALUES ('A', 1000::INTEGER, 'unused'), ('A', 2000::INTEGER, 'unused'), ('B', 500::INTEGER, 'unused'), (NULL::VARCHAR, 3000::INTEGER, 'unused'), ('C', NULL::INTEGER, 'unused')) AS sales(city, amount, extra)) TO '{path}' (FORMAT PARQUET)"
    let rows ← (Sales.topCities file).execute connection
    unless rows.size == 2 do throw (IO.userError "Unexpected group count")
    let some first := rows[0]? | throw (IO.userError "Missing aggregate result")
    let some second := rows[1]? | throw (IO.userError "Missing NULL-key aggregate result")
    let city : Option String := first.get (col Sales.city)
    let orders : Int := first.get (col Sales.orders)
    let revenue : Option Int := first.get (col Sales.revenue)
    let secondCity : Option String := second.get (col Sales.city)
    unless city == some "A" && orders == 2 && revenue == some 3000 &&
        secondCity.isNone do
      throw (IO.userError "Unexpected aggregate result")

    let grouped : Query Sales.Output :=
      ((Query.parquet Sales.Input file).groupBy (col Sales.city)).aggregate [
        countRows.as Sales.orders,
        (sum (col Sales.amount)).castInt64.as Sales.revenue]
    let allGroups ← grouped.execute connection
    unless allGroups.size == 4 do throw (IO.userError "Unexpected NULL grouping result")
    let mut sawNullKey := false
    let mut sawAllNullSum := false
    for row in allGroups do
      let groupCity : Option String := row.get (col Sales.city)
      let groupOrders : Int := row.get (col Sales.orders)
      let groupRevenue : Option Int := row.get (col Sales.revenue)
      if groupCity.isNone then
        sawNullKey := groupOrders == 1 && groupRevenue == some 3000
      if groupCity == some "C" then
        sawAllNullSum := groupOrders == 1 && groupRevenue.isNone
    unless sawNullKey && sawAllNullSum do
      throw (IO.userError "Unexpected NULL aggregate values")

    let filtered ← (Sales.salesInCity file "A" 1500).execute connection
    unless filtered.size == 1 do throw (IO.userError "Unexpected filtered result")
    let nullFiltered ← (Sales.salesInCity file "C" 0).execute connection
    unless nullFiltered.isEmpty do
      throw (IO.userError "A NULL predicate value should not pass WHERE")
    let noMatches ← (Sales.salesInCity file "Missing" 0).execute connection
    unless noMatches.isEmpty do throw (IO.userError "Expected an empty result")
    let injected ← (Sales.salesInCity file "A' OR TRUE --" 0).execute connection
    unless injected.isEmpty do
      throw (IO.userError "A filter value was not treated as a bound parameter")

    let sorted := ((Query.parquet Sales.Input file).orderBy [
      SortKey.ascColumn (col Sales.city),
      SortKey.descColumn (col Sales.amount)]).limit 2
    let sortedRows ← sorted.execute connection
    unless sortedRows.size == 2 do throw (IO.userError "Unexpected sorted limit size")
    let some sortedFirst := sortedRows[0]? | throw (IO.userError "Missing sorted row")
    let some sortedSecond := sortedRows[1]? | throw (IO.userError "Missing second sorted row")
    let firstSortedCity : Option String := sortedFirst.get (col Sales.city)
    let firstSortedAmount : Option Int := sortedFirst.get (col Sales.amount)
    let secondSortedAmount : Option Int := sortedSecond.get (col Sales.amount)
    unless firstSortedCity == some "A" && firstSortedAmount == some 2000 &&
        secondSortedAmount == some 1000 do
      throw (IO.userError "Unexpected sort order or limit")

    let descendingAmounts := (Query.parquet Sales.Input file).orderBy [
      SortKey.descColumn (col Sales.amount)]
    let descendingRows ← descendingAmounts.execute connection
    unless descendingRows.size == 5 do
      throw (IO.userError "Unexpected descending sort size")
    let some lastDescending := descendingRows[4]? |
      throw (IO.userError "Missing final descending row")
    let lastAmount : Option Int := lastDescending.get (col Sales.amount)
    unless lastAmount.isNone do
      throw (IO.userError "NULL values should sort last in descending order")

    let citiesFile := dir / "cities.parquet"
    let citiesPath := citiesFile.toString.replace "'" "''"
    discard <| Dataset.DuckDB.executeDataset connection
      s!"COPY (SELECT * FROM (VALUES ('A', 'North'), ('B', 'South'), (NULL::VARCHAR, 'Unknown')) AS cities(city, region)) TO '{citiesPath}' (FORMAT PARQUET)"
    let joined ← (Sales.salesWithRegion file citiesFile).execute connection
    unless joined.size == 3 do throw (IO.userError "Unexpected inner join result")
    for row in joined do
      let joinedCity : Option String := row.get (col Sales.city)
      let joinedRegion : Option String := row.get (col Sales.region)
      unless (joinedCity == some "A" && joinedRegion == some "North") ||
          (joinedCity == some "B" && joinedRegion == some "South") do
        throw (IO.userError "Unexpected projected join result")

    expectFailure ((Sales.salesInCity file "A" 2147483648).execute connection)
      "filter value is outside INTEGER range"
    expectFailure ((Sales.topCities (dir / "missing.parquet")).execute connection)
      "Input schema inspection failed"
    expectFailure ((Query.parquet Sales.Input (System.FilePath.mk "bad\x00path")).execute connection)
      "file path must not contain NUL"
    let wrongFile := dir / "wrong.parquet"
    let wrongPath := wrongFile.toString.replace "'" "''"
    discard <| Dataset.DuckDB.executeDataset connection
      s!"COPY (SELECT 'A' AS city, 1::BIGINT AS amount) TO '{wrongPath}' (FORMAT PARQUET)"
    expectFailure ((Sales.topCities wrongFile).execute connection) "input column type mismatch"

    let missingColumnFile := dir / "missing-column.parquet"
    let missingColumnPath := missingColumnFile.toString.replace "'" "''"
    discard <| Dataset.DuckDB.executeDataset connection
      s!"COPY (SELECT 'A'::VARCHAR AS city) TO '{missingColumnPath}' (FORMAT PARQUET)"
    expectFailure ((Sales.topCities missingColumnFile).execute connection)
      "missing input column: amount"

    let quotedNameFile := dir / "quoted-name.parquet"
    let quotedNamePath := quotedNameFile.toString.replace "'" "''"
    discard <| Dataset.DuckDB.executeDataset connection
      s!"COPY (SELECT 'value'::VARCHAR AS \"select\"\"quoted\") TO '{quotedNamePath}' (FORMAT PARQUET)"
    let quotedNameQuery : Query QuotedNameSchema :=
      .parquet QuotedNameSchema quotedNameFile
    let quotedNameRows ← quotedNameQuery.execute connection
    let some quotedNameRow := quotedNameRows[0]? |
      throw (IO.userError "Missing quoted-identifier result")
    let quotedNameValue : Option String := quotedNameRow.get (col quotedNameField)
    unless quotedNameValue == some "value" do
      throw (IO.userError "Quoted identifier was not handled correctly")

    let emptyFile := dir / "empty.parquet"
    let emptyPath := emptyFile.toString.replace "'" "''"
    discard <| Dataset.DuckDB.executeDataset connection
      s!"COPY (SELECT 'A'::VARCHAR AS city, 1::INTEGER AS amount WHERE FALSE) TO '{emptyPath}' (FORMAT PARQUET)"
    let emptyGroups ← (Sales.citiesByMinimumRevenue emptyFile 0).execute connection
    unless emptyGroups.isEmpty do
      throw (IO.userError "An empty grouped input should produce no groups")

    let badMetadata : Dataset.DuckDB.QueryResult := {
      columns := #[
        { name := "city", type := .string, nullable := true },
        { name := "amount", type := .int64, nullable := true }]
      rows := #[] }
    expectDecodeFailure Sales.Input badMetadata "result column mismatch: amount"

    let outOfRange : Dataset.DuckDB.QueryResult := {
      columns := #[
        { name := "city", type := .string, nullable := true },
        { name := "amount", type := .int32, nullable := true }]
      rows := #[#[
        some (.string "A"),
        some (.int32 2147483648)]] }
    expectDecodeFailure Sales.Input outOfRange "INTEGER result out of range"

    let invalidNonNull : Dataset.DuckDB.QueryResult := {
      columns := #[
        { name := "city", type := .string, nullable := true },
        { name := "orders", type := .int64, nullable := false },
        { name := "revenue", type := .int64, nullable := true }]
      rows := #[#[
        some (.string "A"),
        none,
        some (.int64 1)]] }
    expectDecodeFailure Sales.Output invalidNonNull "invalid non-null BIGINT result"
