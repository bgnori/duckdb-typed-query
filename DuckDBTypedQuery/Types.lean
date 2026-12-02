import Lean

namespace LeanWebStudy.Dataset

inductive DataType where
  | bool
  | int32
  | int64
  | string
  deriving BEq, DecidableEq, Repr, Inhabited

inductive Value where
  | bool (value : Bool)
  | int32 (value : Int)
  | int64 (value : Int)
  | string (value : String)
  deriving BEq, Repr

end LeanWebStudy.Dataset
