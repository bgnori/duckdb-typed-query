import DuckDBTypedQuery.Connection

namespace LeanWebStudy.Dataset.DuckDB

open LeanWebStudy.Dataset

structure ColumnInfo where
  name : String
  type : DataType
  nullable : Bool
  deriving BEq, Repr

structure QueryResult where
  columns : Array ColumnInfo
  rows : Array (Array (Option Value))
  deriving BEq, Repr

@[extern "leanwebstudy_duckdb_dataset_execute"]
private opaque executeNative (connection : @& LeanWebStudy.ParquetFFI.Connection)
    (sql : @& String) (params : @& Array (Option Value)) : IO QueryResult

def executeDataset (connection : LeanWebStudy.ParquetFFI.Connection)
    (sql : String) (params : Array (Option Value) := #[]) : IO QueryResult := do
  for param in params do
    match param with
    | some (.int32 value) =>
      if value < -2147483648 || value > 2147483647 then
        throw (IO.userError "Dataset Int32 parameter is outside its signed range")
    | some (.int64 value) =>
      if value < -9223372036854775808 || value > 9223372036854775807 then
        throw (IO.userError "Dataset Int64 parameter is outside its signed range")
    | _ => pure ()
  executeNative connection sql params

end LeanWebStudy.Dataset.DuckDB
