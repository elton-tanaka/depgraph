-- topo sort + cycle detection
-- kahn's algorithm for ordering, dfs to find the actual cycle if shit's circular
module DepGraph.Analyzer
  ( AnalysisResult(..)
  , analyze
  ) where

import qualified Data.Map as Map
import qualified Data.Set as Set
import           Data.Map (Map)
import           Data.Set (Set)
import           Data.Maybe (fromMaybe)

import DepGraph.Types (Node, DepGraph)

data AnalysisResult
  = BuildOrder [Node]
  | CycleDetected [Node]
  deriving (Show)

analyze :: DepGraph -> AnalysisResult
analyze graph =
  let order = topoSort graph
  in  if length order == Map.size graph
        then BuildOrder order
        else
          -- couldn't sort everything, something's fucked (circular)
          let processed = Set.fromList order
              remaining = Map.filterWithKey (\k _ -> not (Set.member k processed)) graph
              cycle'    = findCycle remaining
          in  CycleDetected cycle'

-- kahn's: start with nodes that have no deps, peel them off one by one
topoSort :: DepGraph -> [Node]
topoSort graph =
  let depCounts  = Map.map length graph
      ready      = Map.keys (Map.filter (== 0) depCounts)
      reverseAdj = buildReverseAdj graph
  in  kahnLoop ready depCounts reverseAdj graph []

-- flip the graph: for each node, who the hell depends on it
buildReverseAdj :: DepGraph -> Map Node [Node]
buildReverseAdj graph =
  let allKeys = Map.keys graph
      empty   = Map.fromList [(k, []) | k <- allKeys]
  in  Map.foldlWithKey' addReverse empty graph
  where
    addReverse acc node deps =
      foldl (\m d -> Map.insertWith (++) d [node] m) acc deps

kahnLoop :: [Node] -> Map Node Int -> Map Node [Node] -> DepGraph -> [Node] -> [Node]
kahnLoop [] _depCounts _revAdj _graph acc = reverse acc
kahnLoop (n:rest) depCounts revAdj graph acc =
  let dependents  = fromMaybe [] (Map.lookup n revAdj)
      depCounts'  = foldl (\m d -> Map.adjust (subtract 1) d m) depCounts dependents
      newReady    = [d | d <- dependents
                       , Map.findWithDefault 1 d depCounts' == 0]
  in  kahnLoop (rest ++ newReady) depCounts' revAdj graph (n : acc)

-- dfs to hunt down an actual cycle path
findCycle :: DepGraph -> [Node]
findCycle graph =
  let nodes = Map.keys graph
  in  case tryFindCycle nodes Set.empty [] graph of
        Just cycle' -> cycle'
        Nothing     -> nodes  -- shouldn't happen but whatever

tryFindCycle :: [Node] -> Set Node -> [Node] -> DepGraph -> Maybe [Node]
tryFindCycle [] _ _ _ = Nothing
tryFindCycle (n:ns) visited path graph
  | Set.member n visited = tryFindCycle ns visited path graph
  | otherwise =
      case dfs n visited (Set.fromList path) [n] graph of
        Just cycle' -> Just cycle'
        Nothing     -> tryFindCycle ns (Set.insert n visited) path graph

-- walk the graph, if we see a node that's already on our current path = cycle
dfs :: Node -> Set Node -> Set Node -> [Node] -> DepGraph -> Maybe [Node]
dfs node visited onPath path graph =
  let deps = fromMaybe [] (Map.lookup node graph)
  in  go deps visited onPath path
  where
    go [] _ _ _ = Nothing
    go (d:ds) vis op p
      | Set.member d op =
          -- gotcha, bastard
          let cyclePath = dropWhile (/= d) p ++ [d]
          in  Just cyclePath
      | Set.member d vis =
          go ds vis op p
      | otherwise =
          case dfs d (Set.insert d vis) (Set.insert d op) (p ++ [d]) graph of
            Just cycle' -> Just cycle'
            Nothing     -> go ds (Set.insert d vis) op p
