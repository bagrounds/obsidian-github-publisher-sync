module Automation.SixWordStory.AnswerKey
  ( Entry (..)
  , Reveal (..)
  , Cycle (..)
  , ParseFailure (..)
  , Flaw (..)
  , relativePath
  , firstCycle
  , nextCycle
  , describeParseFailure
  , render
  , parse
  , entryFor
  , awaitingReveal
  , revealedOn
  , markRevealed
  , record
  ) where

import Data.Bifunctor (first)
import Data.Char (isAlphaNum, isAscii)
import Data.List (find, sortOn)
import Data.Maybe (mapMaybe)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as T
import Data.Time (Day)
import Data.Time.Format.ISO8601 (iso8601ParseM)
import Text.Read (readMaybe)

import Automation.PacificTime (formatDay)
import qualified Automation.SixWordStory.Classic as Classic
import Automation.SixWordStory.Guess (Login (..))
import Automation.SixWordStory.Story (Story, unStory)
import qualified Automation.SixWordStory.Story as Story

newtype Cycle = Cycle { unCycle :: Int }
  deriving (Show, Eq, Ord)

data Reveal
  = Unrevealed
  | Revealed Day [Login]
  deriving (Show, Eq)

data Entry = Entry
  { storyDay   :: Day
  , storyCycle :: Cycle
  , classic    :: Classic.Identifier
  , story      :: Story
  , writer     :: Text
  , reveal     :: Reveal
  } deriving (Show, Eq)

data Flaw
  = WrongFieldCount Int
  | MalformedStoryDay
  | MalformedCycle
  | MalformedClassic
  | MalformedStory Story.Rejection
  | MissingWriter
  | MalformedReveal
  | MalformedWinners
  | RepeatedStoryDay
  deriving (Show, Eq)

data ParseFailure = ParseFailure
  { lineNumber :: Int
  , flaw       :: Flaw
  } deriving (Show, Eq)

relativePath :: FilePath
relativePath = "six-word-stories/answer-key.md"

firstCycle :: Cycle
firstCycle = Cycle 1

nextCycle :: Cycle -> Cycle
nextCycle (Cycle number) = Cycle (number + 1)

describeFlaw :: Flaw -> Text
describeFlaw = \case
  WrongFieldCount counted -> "expected 6 or 7 fields separated by |, found " <> T.pack (show counted)
  MalformedStoryDay -> "the story day is not a YYYY-MM-DD date"
  MalformedCycle -> "the cycle is not written as: cycle N"
  MalformedClassic -> "the classic identifier is not kebab-case"
  MalformedStory rejection -> Story.describeRejection rejection
  MissingWriter -> "the writer is blank"
  MalformedReveal -> "the reveal is neither: unrevealed, nor: revealed YYYY-MM-DD"
  MalformedWinners -> "the winners are neither: no winners, nor: winners: name, name"
  RepeatedStoryDay -> "a second entry for the same story day"

describeParseFailure :: ParseFailure -> Text
describeParseFailure failure =
  "answer key line " <> T.pack (show (lineNumber failure)) <> ": " <> describeFlaw (flaw failure)

preamble :: [Text]
preamble =
  [ "---"
  , "share: false"
  , "title: 🔐 Six Word Story Answer Key"
  , "---"
  , "# 🔐 Six Word Story Answer Key"
  , ""
  , "🤖 The six-word-story automation maintains this note."
  , "🔐 It holds answers that have not been revealed yet, so never share it or link to it from a published note."
  , "✏️ Entries may be corrected by hand, and everything outside the entry list is rewritten on every run."
  , ""
  ]

entryMarker :: Text
entryMarker = "- "

fieldSeparator :: Text
fieldSeparator = " | "

cycleLabel :: Text
cycleLabel = "cycle "

unrevealedLabel :: Text
unrevealedLabel = "unrevealed"

revealedLabel :: Text
revealedLabel = "revealed "

noWinnersLabel :: Text
noWinnersLabel = "no winners"

winnersLabel :: Text
winnersLabel = "winners: "

renderReveal :: Reveal -> [Text]
renderReveal = \case
  Unrevealed -> [unrevealedLabel]
  Revealed day [] -> [revealedLabel <> formatDay day, noWinnersLabel]
  Revealed day winners ->
    [revealedLabel <> formatDay day, winnersLabel <> T.intercalate ", " (fmap unLogin winners)]

renderEntry :: Entry -> Text
renderEntry entry =
  entryMarker <> T.intercalate fieldSeparator
    ( [ formatDay (storyDay entry)
      , cycleLabel <> T.pack (show (unCycle (storyCycle entry)))
      , Classic.unIdentifier (classic entry)
      , unStory (story entry)
      , writer entry
      ]
      <> renderReveal (reveal entry)
    )

render :: [Entry] -> Text
render entries = T.unlines (preamble <> fmap renderEntry (sortOn storyDay entries))

orFlaw :: Flaw -> Maybe value -> Either Flaw value
orFlaw reason = maybe (Left reason) Right

parseDay :: Text -> Maybe Day
parseDay = iso8601ParseM . T.unpack

parseCycle :: Text -> Maybe Cycle
parseCycle field =
  T.stripPrefix cycleLabel field >>= readMaybe . T.unpack >>= positiveCycle
  where
    positiveCycle number
      | number >= 1 = Just (Cycle number)
      | otherwise = Nothing

parseWriter :: Text -> Maybe Text
parseWriter field
  | T.null field = Nothing
  | otherwise = Just field

isGitHubLogin :: Text -> Bool
isGitHubLogin candidate =
  not (T.null candidate)
    && T.all (\character -> isAscii character && (isAlphaNum character || character == '-')) candidate

parseLogin :: Text -> Maybe Login
parseLogin candidate
  | isGitHubLogin candidate = Just (Login candidate)
  | otherwise = Nothing

parseWinners :: Text -> Maybe [Login]
parseWinners field
  | field == noWinnersLabel = Just []
  | otherwise =
      T.stripPrefix (T.strip winnersLabel) field
        >>= traverse (parseLogin . T.strip) . T.splitOn ","

parseReveal :: [Text] -> Either Flaw Reveal
parseReveal = \case
  [status]
    | status == unrevealedLabel -> Right Unrevealed
  [status, winners] ->
    Revealed
      <$> orFlaw MalformedReveal (T.stripPrefix revealedLabel status >>= parseDay)
      <*> orFlaw MalformedWinners (parseWinners winners)
  _ -> Left MalformedReveal

parseEntry :: Text -> Either Flaw Entry
parseEntry line =
  case fmap T.strip (T.splitOn "|" line) of
    (day : cycleField : classicField : storyField : writerField : revealFields)
      | length revealFields `elem` [1, 2] ->
          Entry
            <$> orFlaw MalformedStoryDay (parseDay day)
            <*> orFlaw MalformedCycle (parseCycle cycleField)
            <*> orFlaw MalformedClassic (Classic.parseIdentifier classicField)
            <*> first MalformedStory (Story.parse storyField)
            <*> orFlaw MissingWriter (parseWriter writerField)
            <*> parseReveal revealFields
    fields -> Left (WrongFieldCount (length fields))

parseNumberedLine :: (Int, Text) -> Maybe (Either ParseFailure (Int, Entry))
parseNumberedLine (number, line) =
  first (ParseFailure number) . fmap (number,) . parseEntry <$> T.stripPrefix entryMarker line

rejectRepeatedDays :: [(Int, Entry)] -> Either ParseFailure [Entry]
rejectRepeatedDays numbered =
  maybe
    (Right (fmap snd numbered))
    (Left . (`ParseFailure` RepeatedStoryDay) . fst . fst)
    (find isRepeat (zip numbered seenBefore))
  where
    days = fmap (storyDay . snd) numbered
    seenBefore = scanl (flip Set.insert) Set.empty days
    isRepeat ((_, entry), seen) = Set.member (storyDay entry) seen

parse :: Text -> Either ParseFailure [Entry]
parse content =
  sequenceA (mapMaybe parseNumberedLine (zip [1 ..] (T.lines content)))
    >>= rejectRepeatedDays

entryFor :: Day -> [Entry] -> Maybe Entry
entryFor day = find ((== day) . storyDay)

awaitingReveal :: Day -> [Entry] -> [Entry]
awaitingReveal today =
  sortOn storyDay . filter (\entry -> storyDay entry < today && reveal entry == Unrevealed)

revealedOn :: Day -> [Entry] -> [Entry]
revealedOn day = sortOn storyDay . filter (wasRevealedOn . reveal)
  where
    wasRevealedOn = \case
      Revealed revealDay _ -> revealDay == day
      Unrevealed -> False

replaceEntry :: Entry -> [Entry] -> [Entry]
replaceEntry updated = fmap (\entry -> if storyDay entry == storyDay updated then updated else entry)

markRevealed :: Day -> [Login] -> Entry -> [Entry] -> [Entry]
markRevealed revealDay winners entry =
  replaceEntry entry { reveal = Revealed revealDay winners }

record :: Entry -> [Entry] -> [Entry]
record entry entries = sortOn storyDay (entry : entries)
