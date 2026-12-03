module Automation.SixWordStory.Guess
  ( Login (..)
  , Comment (..)
  , sameLogin
  , namedClassics
  , winners
  ) where

import Data.List (isPrefixOf, sortOn)
import Data.List.NonEmpty (NonEmpty)
import Data.Maybe (fromMaybe)
import qualified Data.List.NonEmpty as NonEmpty
import Data.Ord (Down (..))
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as T
import Data.Time (UTCTime)

import Automation.SixWordStory.Classic (Classic, Phrase)
import qualified Automation.SixWordStory.Classic as Classic

newtype Login = Login { unLogin :: Text }
  deriving (Show, Eq, Ord)

data Comment = Comment
  { commenter :: Login
  , text      :: Text
  , postedAt  :: UTCTime
  } deriving (Show, Eq)

caseInsensitive :: Login -> Text
caseInsensitive = T.toLower . unLogin

sameLogin :: Login -> Login -> Bool
sameLogin left right = caseInsensitive left == caseInsensitive right

maskedWord :: Text
maskedWord = "|"

maskOccurrences :: Phrase -> [Text] -> Maybe [Text]
maskOccurrences phrase = \case
  [] -> Nothing
  commentWords@(firstWord : remainder)
    | phrase `isPrefixOf` commentWords ->
        let afterPhrase = drop (length phrase) commentWords
        in Just (maskedWord : fromMaybe afterPhrase (maskOccurrences phrase afterPhrase))
    | otherwise -> (firstWord :) <$> maskOccurrences phrase remainder

longestPhrasesFirst :: NonEmpty Classic -> [(Phrase, Classic.Identifier)]
longestPhrasesFirst =
  sortOn (\(phrase, _) -> Down (length phrase, sum (fmap T.length phrase)))
    . concatMap (\classic -> fmap (, Classic.identifier classic) (Classic.guessPhrases classic))
    . NonEmpty.toList

namedClassics :: NonEmpty Classic -> Text -> Set Classic.Identifier
namedClassics catalog comment =
  snd (foldl' notePhrase (Classic.normalizedWords comment, Set.empty) (longestPhrasesFirst catalog))
  where
    notePhrase (remainingWords, named) (phrase, classic) =
      maybe
        (remainingWords, named)
        (, Set.insert classic named)
        (maskOccurrences phrase remainingWords)

data Tally = Tally
  { alreadyGuessed :: Set Text
  , correct        :: [Login]
  }

winners :: NonEmpty Classic -> Classic.Identifier -> [Login] -> [Comment] -> [Login]
winners catalog answer ineligible =
  reverse . correct . foldl' judge (Tally Set.empty []) . sortOn postedAt . filter eligible
  where
    eligible comment = not (any (sameLogin (commenter comment)) ineligible)
    judge tally comment =
      let guesser = caseInsensitive (commenter comment)
          named = namedClassics catalog (text comment)
      in if Set.member guesser (alreadyGuessed tally) || Set.null named
        then tally
        else Tally
          { alreadyGuessed = Set.insert guesser (alreadyGuessed tally)
          , correct = if named == Set.singleton answer
              then commenter comment : correct tally
              else correct tally
          }
