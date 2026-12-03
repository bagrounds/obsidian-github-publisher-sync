module Automation.SixWordStory.Section
  ( Revelation (..)
  , Puzzle (..)
  , heading
  , guidePath
  , guideLine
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

guidePath :: Text
guidePath = "ai-blog/2026-12-03-2-how-the-six-word-story-game-works"

guideLine :: Text
guideLine = "❓ New to the game? [[" <> guidePath <> "|📖 How the Six Word Story game works]]"

bookLineMarker :: Text
bookLineMarker = "📚 "

authorSeparator :: Text
authorSeparator = " by "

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
      <> authorSeparator <> Classic.unAuthor (Classic.author (classic revelation))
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
    paragraphs -> Just (T.intercalate "\n\n" (heading : paragraphs <> [guideLine]))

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

writtenLines :: [Text] -> [Text]
writtenLines = filter (not . T.null) . fmap T.stripEnd

attribution :: Text -> Text
attribution bookLine = authorSeparator <> snd (T.breakOnEnd authorSeparator bookLine)

-- | Internal linking may turn the revealed title into a wikilink to the
-- site's own book note, so a book line still counts as current when only
-- its title became a link.
isLinkedBookLine :: Text -> Text -> Bool
isLinkedBookLine rendered existing =
  T.isPrefixOf bookLineMarker rendered
    && T.isPrefixOf (bookLineMarker <> "[[") existing
    && T.isSuffixOf ("]]" <> attribution rendered) existing

showsSameLine :: Text -> Text -> Bool
showsSameLine rendered existing = rendered == existing || isLinkedBookLine rendered existing

showsCurrent :: Text -> Text -> Bool
showsCurrent section content =
  maybe
    False
    (\located ->
      let rendered = writtenLines (T.lines section)
          existing = writtenLines (sectionLines located)
      in length rendered == length existing && and (zipWith showsSameLine rendered existing))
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
