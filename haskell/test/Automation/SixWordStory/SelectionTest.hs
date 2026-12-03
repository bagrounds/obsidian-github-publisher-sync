module Automation.SixWordStory.SelectionTest (tests) where

import Data.List.NonEmpty (NonEmpty ((:|)))
import qualified Data.List.NonEmpty as NonEmpty
import qualified Data.Set as Set
import qualified Data.Text as T
import Data.Time (addDays, fromGregorian)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (testCase, (@?=))
import Test.Tasty.QuickCheck (testProperty)
import qualified Test.Tasty.QuickCheck as QC

import Automation.SixWordStory.AnswerKey (Cycle (..), Entry (..), Reveal (..), firstCycle)
import Automation.SixWordStory.Catalog (catalog)
import Automation.SixWordStory.Classic (Classic)
import qualified Automation.SixWordStory.Classic as Classic
import Automation.SixWordStory.Generators (testClassic, testStory)
import Automation.SixWordStory.Selection (draw, remainingInCycle)
import qualified Automation.SixWordStory.Selection as Selection

numbered :: Int -> Classic
numbered number =
  let label = T.pack (show number)
  in testClassic ("classic-" <> label) ("Classic " <> label) "Some Author" []

shelfOf :: Int -> NonEmpty Classic
shelfOf size = numbered 1 :| fmap numbered [2 .. size]

toldOn :: Integer -> Cycle -> Classic -> Entry
toldOn offset inCycle told = Entry
  { storyDay = addDays offset (fromGregorian 2026 12 3)
  , storyCycle = inCycle
  , classic = Classic.identifier told
  , story = testStory "One two three four five six."
  , writer = "model"
  , reveal = Unrevealed
  }

history :: Cycle -> [Classic] -> [Entry]
history inCycle = zipWith (`toldOn` inCycle) [0 ..]

playOut :: NonEmpty Classic -> [Int] -> [Entry]
playOut shelf = foldl tellNext []
  where
    tellNext entries randomNumber =
      let drawn = draw shelf entries randomNumber
      in entries <> [toldOn (fromIntegral (length entries)) (Selection.storyCycle drawn) (Selection.classic drawn)]

tests :: TestTree
tests = testGroup "SixWordStory.Selection"
  [ testCase "the first draw starts cycle one with the rest of the catalog remaining" $
      let drawn = draw catalog [] 0
      in (Selection.storyCycle drawn, remainingInCycle drawn) @?= (firstCycle, 364)

  , testCase "the random number picks among the unused classics" $
      fmap (Classic.identifier . Selection.classic . draw (shelfOf 3) (history firstCycle [numbered 1]))
        [0, 1, 2, -1]
        @?= fmap (Classic.identifier . numbered) [2, 3, 2, 3]

  , testCase "the last unused classic ends the cycle with nothing remaining" $
      let drawn = draw (shelfOf 3) (history firstCycle [numbered 1, numbered 3]) 7
      in (Classic.identifier (Selection.classic drawn), Selection.storyCycle drawn, remainingInCycle drawn)
           @?= (Classic.identifier (numbered 2), firstCycle, 0)

  , testCase "a used-up catalog starts the next cycle" $
      let drawn = draw (shelfOf 40) (history firstCycle (fmap numbered [1 .. 40])) 0
      in (Selection.storyCycle drawn, remainingInCycle drawn) @?= (Cycle 2, 39)

  , testCase "a new cycle avoids the classics told most recently" $
      let entries = history firstCycle (fmap numbered [1 .. 40])
          recent = Set.fromList (fmap (Classic.identifier . numbered) [11 .. 40])
          drawnInNewCycle = fmap (Classic.identifier . Selection.classic . draw (shelfOf 40) entries) [0 .. 99]
      in filter (`Set.member` recent) drawnInNewCycle @?= []

  , testCase "later draws in a new cycle keep avoiding the classics told most recently" $
      let shelf = shelfOf 40
          firstCycleEntries = history firstCycle (fmap numbered [1 .. 40])
          secondCycleEntries = firstCycleEntries <> [toldOn 40 (Cycle 2) (numbered 1)]
          recent = Set.fromList (fmap (Classic.identifier . numbered) (1 : [12 .. 40]))
          drawnNext = fmap (Classic.identifier . Selection.classic . draw shelf secondCycleEntries) [0 .. 99]
      in filter (`Set.member` recent) drawnNext @?= []

  , testCase "a catalog smaller than the recent window still yields a draw" $
      let drawn = draw (shelfOf 2) (history firstCycle [numbered 1, numbered 2]) 5
      in Selection.storyCycle drawn @?= Cycle 2

  , testProperty "no classic repeats within a cycle" $
      QC.forAll (QC.choose (1, 12)) $ \size ->
        QC.forAll (QC.vectorOf (size * 3) QC.arbitrary) $ \randomNumbers ->
          let entries = playOut (shelfOf size) randomNumbers
              toldIn inCycle = fmap (Classic.unIdentifier . entryClassic) (filter ((== inCycle) . entryCycle) entries)
          in all (\inCycle -> Set.size (Set.fromList (toldIn inCycle)) == length (toldIn inCycle)) (fmap Cycle [1 .. 3])

  , testProperty "every cycle tells the whole catalog before the next begins" $
      QC.forAll (QC.choose (1, 12)) $ \size ->
        QC.forAll (QC.vectorOf (size * 3) QC.arbitrary) $ \randomNumbers ->
          let entries = playOut (shelfOf size) randomNumbers
          in fmap entryCycle entries == concatMap (replicate size . Cycle) [1 .. 3]

  , testProperty "remaining counts down to zero across a cycle" $
      QC.forAll (QC.choose (1, 12)) $ \size ->
        QC.forAll (QC.vectorOf size QC.arbitrary) $ \randomNumbers ->
          let shelf = shelfOf size
              remaining = fmap (\told -> remainingInCycle (draw shelf (take told (playOut shelf randomNumbers)) 0)) [0 .. size - 1]
          in remaining == reverse [0 .. size - 1]

  , testProperty "the draw always comes from the catalog" $
      \randomNumber -> Classic.identifier (Selection.classic (draw catalog [] randomNumber)) `elem` fmap Classic.identifier (NonEmpty.toList catalog)
  ]
  where
    entryCycle :: Entry -> Cycle
    entryCycle = storyCycle
    entryClassic :: Entry -> Classic.Identifier
    entryClassic = classic
