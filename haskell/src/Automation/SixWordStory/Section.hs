module Automation.SixWordStory.Section
  ( Revelation (..)
  , Puzzle (..)
  , heading
  , render
  , showsCurrent
  , upsert
  , remove
  ) where

import Data.Text (Text)
import qualified Data.Text as T
import Data.Time (Day, addDays)

import Automation.DailyReflection (insertBeforeTrailingSections)
import Automation.PacificTime (formatDay)
import Automation.SixWordStory.Classic (Classic)
import qualified Automation.SixWordStory.Classic as Classic
import Automation.SixWordStory.Guess (Login (..))
import Automation.SixWordStory.Story (Story, unStory)

data Revelation = Revelation
  { storyDay :: Day
  , story    :: Story
  , classic  :: Classic
  , winners  :: [Login]
  } deriving (Show, Eq)

data Puzzle = Puzzle
  { puzzleStory :: Story
  , writer      :: Text
  } deriving (Show, Eq)

heading :: Text
heading = "## 📖 Six Word Story"

bookLineMarker :: Text
bookLineMarker = "📚 "

quoted :: Story -> Text
quoted told = "> " <> unStory told

revelationHeading :: Day -> Day -> Text
revelationHeading pageDay revealedStoryDay
  | addDays 1 revealedStoryDay == pageDay = "### 🔍 Yesterday's Answer"
  | otherwise = "### 🔍 Answer from " <> formatDay revealedStoryDay

renderWinners :: [Login] -> Text
renderWinners = \case
  [] -> "🤷 Nobody guessed this one."
  champions -> "🏆 Winners: 🥇 " <> T.intercalate " · " (fmap unLogin champions)

renderRevelation :: Day -> Revelation -> [Text]
renderRevelation pageDay revelation =
  [ revelationHeading pageDay (storyDay revelation)
  , quoted (story revelation)
  , bookLineMarker <> Classic.unTitle (Classic.title (classic revelation))
      <> " by " <> Classic.unAuthor (Classic.author (classic revelation))
  , renderWinners (winners revelation)
  ]

renderPuzzle :: Puzzle -> [Text]
renderPuzzle puzzle =
  [ "### ✍️ Today's Story"
  , quoted (puzzleStory puzzle)
  , "💬 Which classic is this? Guess in the comments, and tomorrow's reflection will reveal the answer and the winners."
  , "✍️ Written by " <> writer puzzle
  ]

render :: Day -> [Revelation] -> Maybe Puzzle -> Maybe Text
render pageDay revelations puzzle =
  case concatMap (renderRevelation pageDay) revelations <> maybe [] renderPuzzle puzzle of
    [] -> Nothing
    paragraphs -> Just (T.intercalate "\n\n" (heading : paragraphs))

isHeadingLine :: Text -> Bool
isHeadingLine line = T.stripEnd line == heading

startsNextSection :: Text -> Bool
startsNextSection = T.isPrefixOf "## "

data Located = Located
  { linesBefore  :: [Text]
  , sectionLines :: [Text]
  , linesAfter   :: [Text]
  }

locate :: Text -> Maybe Located
locate content =
  case break isHeadingLine (T.splitOn "\n" content) of
    (_, []) -> Nothing
    (before, headingLine : fromSection) ->
      let (body, after) = break startsNextSection fromSection
      in Just (Located before (headingLine : body) after)

-- | Internal linking may turn the revealed title into a wikilink, so the
-- book line is the one line allowed to differ from what was rendered.
linesThatMustMatch :: Text -> [Text]
linesThatMustMatch =
  filter (\line -> not (T.null line) && not (T.isPrefixOf bookLineMarker line)) . fmap T.stripEnd . T.lines

showsCurrent :: Text -> Text -> Bool
showsCurrent section content =
  maybe
    False
    (\located -> all (`elem` fmap T.stripEnd (sectionLines located)) (linesThatMustMatch section))
    (locate content)

upsert :: Text -> Text -> Text
upsert section content =
  maybe
    (insertBeforeTrailingSections content section)
    (\located -> T.intercalate "\n" (linesBefore located <> T.splitOn "\n" section <> [""] <> linesAfter located))
    (locate content)

remove :: Text -> Text
remove content =
  maybe content (\located -> T.intercalate "\n" (linesBefore located <> linesAfter located)) (locate content)
