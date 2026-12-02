import DuckDBTypedQuery.Types

namespace LeanWebStudy.ParquetFFI

inductive Value where
  | text (value : String)
  | integer (value : Int)
  deriving BEq, Repr

private opaque ConnectionImpl : NonemptyType

def Connection : Type := ConnectionImpl.type

instance : Nonempty Connection := ConnectionImpl.property

@[extern "leanwebstudy_duckdb_open_memory"]
opaque Connection.openMemory : IO Connection

@[extern "leanwebstudy_duckdb_execute"]
private opaque Connection.executeNative (connection : @& Connection)
    (sql : @& String) (params : @& Array Value) : IO (Array (Array Value))

def Connection.execute (connection : Connection) (sql : String)
    (params : Array Value := #[]) : IO (Array (Array Value)) := do
  for param in params do
    if let .integer value := param then
      if value < -9223372036854775808 || value > 9223372036854775807 then
        throw (IO.userError "SQL parameter is outside DuckDB's signed 64-bit integer range")
  connection.executeNative sql params

end LeanWebStudy.ParquetFFI
