module Automation.SixWordStory.Classic
  ( Classic (..)
  , Identifier (..)
  , Title (..)
  , Author (..)
  , Phrase
  , parseIdentifier
  , isWellFormedIdentifier
  , normalizedWords
  , guessPhrases
  , tellingWords
  , authorSurname
  , wordStem
  ) where

import Data.Char (isAlphaNum, isAsciiLower, isDigit)
import Data.List (nub)
import Data.Maybe (listToMaybe)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as T

newtype Identifier = Identifier { unIdentifier :: Text }
  deriving (Show, Eq, Ord)

newtype Title = Title { unTitle :: Text }
  deriving (Show, Eq, Ord)

newtype Author = Author { unAuthor :: Text }
  deriving (Show, Eq, Ord)

data Classic = Classic
  { identifier      :: Identifier
  , title           :: Title
  , author          :: Author
  , alternateTitles :: [Title]
  } deriving (Show, Eq)

type Phrase = [Text]

isWellFormedIdentifier :: Text -> Bool
isWellFormedIdentifier candidate =
  not (T.null candidate)
    && T.all (\character -> isAsciiLower character || isDigit character || character == '-') candidate
    && not (T.isPrefixOf "-" candidate)
    && not (T.isSuffixOf "-" candidate)
    && not (T.isInfixOf "--" candidate)

parseIdentifier :: Text -> Maybe Identifier
parseIdentifier candidate
  | isWellFormedIdentifier candidate = Just (Identifier candidate)
  | otherwise = Nothing

isApostrophe :: Char -> Bool
isApostrophe character = character == '\'' || character == '\x2019' || character == '\x2018'

foldDiacritic :: Char -> Char
foldDiacritic character
  | character `elem` ("àáâãäå" :: String) = 'a'
  | character == 'ç' = 'c'
  | character `elem` ("èéêë" :: String) = 'e'
  | character `elem` ("ìíîï" :: String) = 'i'
  | character == 'ñ' = 'n'
  | character `elem` ("òóôõöø" :: String) = 'o'
  | character `elem` ("ùúûü" :: String) = 'u'
  | character `elem` ("ýÿ" :: String) = 'y'
  | otherwise = character

wordSeparatorToSpace :: Char -> Char
wordSeparatorToSpace character
  | isAlphaNum character = character
  | otherwise = ' '

normalizedWords :: Text -> Phrase
normalizedWords =
  T.words
    . T.map (wordSeparatorToSpace . foldDiacritic)
    . T.filter (not . isApostrophe)
    . T.replace "&" " and "
    . T.toLower

leadingArticles :: Set Text
leadingArticles = Set.fromList ["the", "a", "an"]

phraseVariants :: Phrase -> [Phrase]
phraseVariants phrase = case phrase of
  (article : remainder@(_ : _ : _))
    | Set.member article leadingArticles -> [phrase, remainder]
  [] -> []
  _ -> [phrase]

allTitles :: Classic -> [Title]
allTitles classic = title classic : alternateTitles classic

guessPhrases :: Classic -> [Phrase]
guessPhrases = nub . concatMap (phraseVariants . normalizedWords . unTitle) . allTitles

fillerWords :: Set Text
fillerWords = Set.fromList
  [ "the", "a", "an", "of", "and", "in", "on", "to", "for", "with", "at", "by", "from"
  , "is", "are", "was", "were", "be", "as", "or", "but", "not", "no", "so", "do", "you"
  , "it", "its", "his", "her", "their", "my", "me", "i", "we", "who", "why", "how"
  , "where", "that", "this", "there", "then", "also", "all", "over", "under", "into"
  , "de", "la", "le", "les", "du", "van", "von"
  ]

wordStem :: Text -> Text
wordStem word
  | T.length word > 3 && T.isSuffixOf "s" word = T.dropEnd 1 word
  | otherwise = word

authorSurname :: Classic -> Maybe Text
authorSurname = listToMaybe . reverse . normalizedWords . unAuthor . author

tellingWords :: Classic -> Set Text
tellingWords classic =
  Set.fromList
    . fmap wordStem
    . filter (not . (`Set.member` fillerWords))
    . concatMap (normalizedWords . unTitle)
    $ allTitles classic
