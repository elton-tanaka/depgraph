# DepGraph

A command-line tool that reads a text file containing dependency relationships between components, builds a directed graph, resolves a valid execution/build order, and detects circular dependencies.

## Input Format

The input file contains one dependency per line:

```
A -> B
```

This means **A depends on B**, so B must come before A in the final build order.

### Example input

```
api -> auth
api -> database
auth -> database
frontend -> api
worker -> queue
queue -> database
```

## Project Structure

```
app/
  Main.hs                  -- CLI entry point
  DepGraph/
    Types.hs               -- Shared type aliases (Node, Dependency, DepGraph)
    Parser.hs              -- Parses "A -> B" lines into dependency pairs
    Graph.hs               -- Builds a Map-based directed graph
    Analyzer.hs            -- Topological sort + cycle detection
examples/
  deps.txt                 -- Sample acyclic input
  deps-cycle.txt           -- Sample cyclic input
depgraph.cabal             -- Build config (base + containers)
```

## Module Overview

| Module | Purpose |
|---|---|
| **Types.hs** | Defines `Node` (String), `Dependency` (pair), and `DepGraph` (Map Node [Node]) |
| **Parser.hs** | Splits each line on `->`, trims whitespace, skips blank/malformed lines with warnings |
| **Graph.hs** | Builds the adjacency map ensuring every node (including leaf dependencies) has an entry |
| **Analyzer.hs** | Kahn's algorithm for topological sort; DFS-based cycle finder for leftovers |
| **Main.hs** | Reads the file from CLI args, wires everything together, prints results |

## How to Run

```bash
# Build
cabal build

# Run with a dependency file
cabal run depgraph -- examples/deps.txt

# Test cycle detection
cabal run depgraph -- examples/deps-cycle.txt
```

### Example valid output

```
Build order:
database
queue
auth
worker
api
frontend
```

### Example cycle output

```
Cycle detected:
auth -> payments -> api -> auth
```

## How Topological Sort and Cycle Detection Work

### Topological Sort (Kahn's Algorithm)

Start by counting each node's number of dependencies ("in-degree"). Nodes with zero dependencies are immediately ready. Pick a ready node, add it to the output, then decrement the dependency count of every node that depends on it. When a node's count hits zero, it becomes ready. Repeat until the queue is empty.

### Cycle Detection

If Kahn's algorithm finishes but some nodes remain unprocessed, those nodes are trapped in cycles (each one still has at least one unresolved dependency). A DFS is run on the remaining subgraph, tracking the current path. When the DFS encounters a node already on the current path, the cycle is extracted and reported (e.g. `auth -> payments -> api -> auth`).
