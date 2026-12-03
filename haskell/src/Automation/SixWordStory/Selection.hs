module Automation.SixWordStory.Selection
  ( Draw (..)
  , recentlyUsedWindow
  , draw
  ) where

import Data.List (sortOn)
import Data.List.NonEmpty (NonEmpty)
import qualified Data.List.NonEmpty as NonEmpty
import Data.Maybe (fromMaybe)
import Data.Ord (Down (..))
import Data.Set (Set)
import qualified Data.Set as Set

import Automation.SixWordStory.AnswerKey (Cycle, Entry)
import qualified Automation.SixWordStory.AnswerKey as AnswerKey
import Automation.SixWordStory.Classic (Classic)
import qualified Automation.SixWordStory.Classic as Classic

data Draw = Draw
  { classic          :: Classic
  , storyCycle       :: Cycle
  , remainingInCycle :: Int
  } deriving (Show, Eq)

recentlyUsedWindow :: Int
recentlyUsedWindow = 30

usedIn :: Cycle -> [Entry] -> Set Classic.Identifier
usedIn targetCycle =
  Set.fromList . fmap AnswerKey.classic . filter ((== targetCycle) . AnswerKey.storyCycle)

recentlyUsed :: [Entry] -> Set Classic.Identifier
recentlyUsed =
  Set.fromList . fmap AnswerKey.classic . take recentlyUsedWindow . sortOn (Down . AnswerKey.storyDay)

without :: Set Classic.Identifier -> NonEmpty Classic -> [Classic]
without excluded = NonEmpty.filter (not . (`Set.member` excluded) . Classic.identifier)

draw :: NonEmpty Classic -> [Entry] -> Int -> Draw
draw catalog entries randomNumber =
  let latestCycle = maximum (AnswerKey.firstCycle : fmap AnswerKey.storyCycle entries)
      unusedInLatestCycle = NonEmpty.nonEmpty (without (usedIn latestCycle entries) catalog)
      freshCycle = fromMaybe catalog (NonEmpty.nonEmpty (without (recentlyUsed entries) catalog))
      (drawCycle, unused, candidates) = maybe
        (AnswerKey.nextCycle latestCycle, catalog, freshCycle)
        (\stillUnused -> (latestCycle, stillUnused, stillUnused))
        unusedInLatestCycle
  in Draw
    { classic = candidates NonEmpty.!! (randomNumber `mod` NonEmpty.length candidates)
    , storyCycle = drawCycle
    , remainingInCycle = NonEmpty.length unused - 1
    }
