module Main where

import System.Environment (getArgs)
import System.Exit        (exitFailure)
import System.IO          (hPutStrLn, stderr)

import DepGraph.Parser   (parseDependencies)
import DepGraph.Graph    (buildGraph)
import DepGraph.Analyzer (AnalysisResult(..), analyze)

main :: IO ()
main = do
  args <- getArgs
  case args of
    [filePath] -> processFile filePath
    _          -> do
      hPutStrLn stderr "Usage: depgraph <input-file>"
      exitFailure

processFile :: FilePath -> IO ()
processFile filePath = do
  contents <- readFile filePath

  let (deps, warnings) = parseDependencies contents

  mapM_ (hPutStrLn stderr) warnings

  if null deps
    then putStrLn "No dependencies found in the input file."
    else do
      let graph  = buildGraph deps
          result = analyze graph

      case result of
        BuildOrder order -> do
          putStrLn "Build order:"
          mapM_ putStrLn order

        CycleDetected cycle' -> do
          hPutStrLn stderr "Cycle detected:"
          hPutStrLn stderr (formatCycle cycle')
          exitFailure

formatCycle :: [String] -> String
formatCycle nodes = concatWithArrow nodes
  where
    concatWithArrow []     = ""
    concatWithArrow [x]    = x
    concatWithArrow (x:xs) = x ++ " -> " ++ concatWithArrow xs
