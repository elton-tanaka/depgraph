-- type aliases so the rest of the code isn't just String everywhere
module DepGraph.Types
  ( Node
  , Dependency
  , DepGraph
  ) where

import Data.Map (Map)

type Node = String
type Dependency = (Node, Node)       -- (thing, thing it depends on)
type DepGraph = Map Node [Node]      -- node -> its dependencies
