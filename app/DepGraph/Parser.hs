-- parses lines like "A -> B" into dependency pairs
-- skips blank lines and garbage input
module DepGraph.Parser
  ( parseDependencies
  ) where

import DepGraph.Types (Dependency)

parseLine :: String -> Either String Dependency
parseLine line
  | null stripped       = Left ""           -- blank, ignore
  | otherwise           = case breakOnArrow stripped of
      Just (a, b) -> Right (a, b)
      Nothing     -> Left ("Skipping invalid line: " ++ show line)
  where
    stripped = trim line

-- split on "->" and pray the input is sane
breakOnArrow :: String -> Maybe (String, String)
breakOnArrow s =
  case break (== '-') s of
    (_, [])             -> Nothing
    (left, '-':'>':rest) ->
      let a = trim left
          b = trim rest
      in  if null a || null b
            then Nothing
            else Just (a, b)
    (_, _:rest)         -> breakOnArrow' rest leftPart
      where leftPart = takeWhile (/= '-') s ++ "-"
  where
    -- wasn't "->" yet, keep scanning like an idiot
    breakOnArrow' :: String -> String -> Maybe (String, String)
    breakOnArrow' [] _ = Nothing
    breakOnArrow' ('>':rest) prefix =
      let a = trim (init prefix)
          b = trim rest
      in  if null a || null b
            then Nothing
            else Just (a, b)
    breakOnArrow' (c:cs) prefix = breakOnArrow' cs (prefix ++ [c])

-- parse the whole damn file at once
parseDependencies :: String -> ([Dependency], [String])
parseDependencies input =
  let results  = map parseLine (lines input)
      deps     = [d | Right d <- results]
      warnings = [w | Left w <- results, not (null w)]
  in  (deps, warnings)

trim :: String -> String
trim = reverse . dropWhile isSpace' . reverse . dropWhile isSpace'
  where
    isSpace' c = c == ' ' || c == '\t' || c == '\r' || c == '\n'
