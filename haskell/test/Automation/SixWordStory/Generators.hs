module Automation.SixWordStory.Generators
  ( testStory
  , testClassic
  , genStory
  , genDay
  , genLogin
  , genEntry
  , genEntries
  ) where

import Data.List (nubBy)
import Data.Function (on)
import Data.Text (Text)
import qualified Data.Text as T
import Data.Time (Day, addDays, fromGregorian)
import qualified Test.QuickCheck as QC

import Automation.SixWordStory.AnswerKey (Cycle (..), Entry (..), Reveal (..))
import Automation.SixWordStory.Classic (Author (..), Classic (..), Identifier (..), Title (..))
import Automation.SixWordStory.Guess (Login (..))
import Automation.SixWordStory.Story (Story)
import qualified Automation.SixWordStory.Story as Story

testStory :: Text -> Story
testStory = either (error . T.unpack . Story.describeRejection) id . Story.parse

testClassic :: Text -> Text -> Text -> [Text] -> Classic
testClassic stableIdentifier bookTitle bookAuthor alternates = Classic
  { identifier = Identifier stableIdentifier
  , title = Title bookTitle
  , author = Author bookAuthor
  , alternateTitles = fmap Title alternates
  }

genWord :: QC.Gen Text
genWord = QC.elements
  ["captain", "storm", "orphan", "finds", "love", "loses", "home", "river", "war", "ends", "quietly", "hunger", "well-read", "it's"]

genStory :: QC.Gen Story
genStory = do
  storyWords <- QC.vectorOf 6 genWord
  ending <- QC.elements [".", "!", "?", ""]
  separator <- QC.elements [" ", ", ", "; "]
  pure (testStory (T.intercalate " " (take 3 storyWords) <> separator <> T.intercalate " " (drop 3 storyWords) <> ending))

genDay :: QC.Gen Day
genDay = (`addDays` fromGregorian 2026 12 1) <$> QC.choose (0, 800)

genLogin :: QC.Gen Login
genLogin = Login . T.pack <$> QC.listOf1 (QC.elements (['a' .. 'z'] <> ['0' .. '9']))

genIdentifier :: QC.Gen Identifier
genIdentifier = Identifier . T.intercalate "-" <$> QC.listOf1 (QC.elements ["moby", "dick", "jane", "eyre", "1984", "dune"])

genReveal :: Day -> QC.Gen Reveal
genReveal toldOn = QC.oneof
  [ pure Unrevealed
  , Revealed <$> ((`addDays` toldOn) <$> QC.choose (1, 5)) <*> QC.listOf genLogin
  ]

genEntry :: QC.Gen Entry
genEntry = do
  toldOn <- genDay
  Entry toldOn
    <$> (Cycle <$> QC.choose (1, 9))
    <*> genIdentifier
    <*> genStory
    <*> QC.elements ["gemini-2.5-flash", "gemma-4-31b-it"]
    <*> genReveal toldOn

genEntries :: QC.Gen [Entry]
genEntries = nubBy ((==) `on` storyDay) <$> QC.listOf genEntry
