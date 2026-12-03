module Automation.SixWordStory.Story
  ( Story
  , unStory
  , Rejection (..)
  , Prompt (..)
  , describeRejection
  , wordCount
  , parse
  , accept
  , candidateFromResponse
  , buildPrompt
  ) where

import Data.Char (isAlphaNum, isDigit)
import Data.Maybe (fromMaybe, listToMaybe, maybeToList)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as T

import Automation.SixWordStory.Classic (Classic)
import qualified Automation.SixWordStory.Classic as Classic
import Automation.Text (stripCodeFences)

newtype Story = Story { unStory :: Text }
  deriving (Show, Eq)

data Rejection
  = Blank
  | SpansSeveralLines
  | WrongWordCount Int
  | DisallowedCharacter Char
  | RevealsTitleWord
  | RevealsAuthor
  deriving (Show, Eq)

data Prompt = Prompt
  { system :: Text
  , user   :: Text
  } deriving (Show, Eq)

requiredWordCount :: Int
requiredWordCount = 6

describeRejection :: Rejection -> Text
describeRejection = \case
  Blank -> "the story is blank"
  SpansSeveralLines -> "the story spans several lines"
  WrongWordCount counted ->
    "the story has " <> T.pack (show counted) <> " words instead of " <> T.pack (show requiredWordCount)
  DisallowedCharacter character ->
    "the story contains the disallowed character " <> T.pack (show character)
  RevealsTitleWord -> "the story uses a word from the title"
  RevealsAuthor -> "the story names the author"

allowedPunctuation :: String
allowedPunctuation = " .,;:!?'-\x2019\x2013\x2014\x2026"

isAllowedCharacter :: Char -> Bool
isAllowedCharacter character =
  Classic.isLatinLetter character || isDigit character || character `elem` allowedPunctuation

joinsOneWord :: Char -> Bool
joinsOneWord character =
  isAlphaNum character || character `elem` ("'-\x2019" :: String)

wordCount :: Text -> Int
wordCount =
  length
    . filter (T.any isAlphaNum)
    . T.words
    . T.map (\character -> if joinsOneWord character then character else ' ')

parse :: Text -> Either Rejection Story
parse candidate
  | T.null trimmed = Left Blank
  | T.any (== '\n') trimmed = Left SpansSeveralLines
  | Just character <- T.find (not . isAllowedCharacter) trimmed = Left (DisallowedCharacter character)
  | wordCount trimmed /= requiredWordCount = Left (WrongWordCount (wordCount trimmed))
  | otherwise = Right (Story trimmed)
  where
    trimmed = T.strip candidate

accept :: Classic -> Text -> Either Rejection Story
accept classic candidate = parse candidate >>= keepsTheSecret
  where
    storyWordForms = fmap Classic.wordForms (Classic.normalizedWords candidate)
    formsOf = Set.unions . fmap Classic.wordForms
    tellingForms = formsOf (Set.toList (Classic.tellingWords classic))
    surnameForms = formsOf (maybeToList (Classic.authorSurname classic))
    uses forbiddenForms = not (all (Set.disjoint forbiddenForms) storyWordForms)
    joinedTitles = fmap T.concat (filter ((> 1) . length) (Classic.guessPhrases classic))
    joinedStoryWords = fmap (T.concat . Classic.normalizedWords) (T.words candidate)
    spellsJoinedTitle = any (\joinedWord -> any (`T.isInfixOf` joinedWord) joinedTitles) joinedStoryWords
    keepsTheSecret story
      | uses tellingForms || spellsJoinedTitle = Left RevealsTitleWord
      | uses surnameForms = Left RevealsAuthor
      | otherwise = Right story

isWrapping :: Char -> Bool
isWrapping character =
  character `elem` ("\"*`_ \t\x201c\x201d" :: String)

candidateFromResponse :: Text -> Text
candidateFromResponse =
  T.dropAround isWrapping
    . fromMaybe ""
    . listToMaybe
    . reverse
    . filter (not . T.null . T.strip)
    . T.lines
    . stripCodeFences
    . T.strip

forbiddenWords :: Classic -> [Text]
forbiddenWords classic =
  Set.toAscList (Classic.tellingWords classic)
    <> filter (not . (`Set.member` Classic.tellingWords classic)) (maybeToList (Classic.authorSurname classic))

buildPrompt :: Classic -> Prompt
buildPrompt classic = Prompt
  { system = T.intercalate "\n"
      [ "You write six-word stories: a complete, evocative tale told in exactly six words."
      , ""
      , "Your task: write a six-word story that captures the heart of a well-known book, as a guessing game."
      , "An average well-read American should be able to work out which book it is after a moment of thought, but it must not be a giveaway."
      , ""
      , "RULES:"
      , "- EXACTLY six words. A hyphenated word counts as one word."
      , "- Capture the central plot, conflict, or emotional core, not trivia."
      , "- NEVER use any forbidden word listed below, nor its plural or possessive. They come from the title and the author's name."
      , "- Do NOT name any character or any specific place from the book."
      , "- Plain words and ordinary punctuation only: no emojis, no quotation marks, no hashtags, no markdown."
      , "- Output ONLY the six words on a single line, with no title, no explanation, and no preamble."
      ]
  , user = T.intercalate "\n"
      [ "Book: " <> Classic.unTitle (Classic.title classic) <> " by " <> Classic.unAuthor (Classic.author classic)
      , "Forbidden words: " <> T.intercalate ", " (forbiddenWords classic)
      , ""
      , "Write the six-word story."
      ]
  }
