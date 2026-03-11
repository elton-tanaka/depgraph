-- turns a list of dependency pairs into an adjacency map
module DepGraph.Graph
  ( buildGraph
  , allNodes
  ) where

import qualified Data.Map as Map
import qualified Data.Set as Set

import DepGraph.Types (Node, Dependency, DepGraph)

-- make sure every node gets an entry, even if it has no deps
buildGraph :: [Dependency] -> DepGraph
buildGraph deps =
  let emptyEntries = Map.fromList [(n, []) | n <- Set.toList (allNodes deps)]
      withDeps = foldl addDep emptyEntries deps
  in  withDeps
  where
    addDep :: DepGraph -> Dependency -> DepGraph
    addDep g (a, b) = Map.insertWith (++) a [b] g

-- every unique node mentioned anywhere
allNodes :: [Dependency] -> Set.Set Node
allNodes deps = Set.fromList (concatMap (\(a, b) -> [a, b]) deps)
