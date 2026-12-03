module Automation.SixWordStory.CatalogTest (tests) where

import Data.List (nub)
import qualified Data.List.NonEmpty as NonEmpty
import qualified Data.Set as Set
import qualified Data.Text as T
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (assertBool, testCase, (@?=))

import Automation.SixWordStory.Catalog (catalog, lookupClassic)
import Automation.SixWordStory.Classic (Classic (..))
import qualified Automation.SixWordStory.Classic as Classic
import qualified Automation.SixWordStory.Guess as Guess

listed :: [Classic]
listed = NonEmpty.toList catalog

titlesOf :: Classic -> [T.Text]
titlesOf entry = fmap Classic.unTitle (title entry : alternateTitles entry)

tests :: TestTree
tests = testGroup "SixWordStory.Catalog"
  [ testCase "holds one classic for each day of the year" $
      length listed @?= 365

  , testCase "identifiers are unique" $
      length (nub (fmap identifier listed)) @?= length listed

  , testCase "identifiers are kebab-case" $
      filter (not . Classic.isWellFormedIdentifier . Classic.unIdentifier . identifier) listed @?= []

  , testCase "every classic has a title and an author" $
      filter (\entry -> T.null (T.strip (Classic.unTitle (title entry))) || T.null (T.strip (Classic.unAuthor (author entry)))) listed @?= []

  , testCase "every identifier resolves to its own classic" $
      filter (\entry -> lookupClassic (identifier entry) /= Just entry) listed @?= []

  , testCase "an unknown identifier resolves to nothing" $
      lookupClassic (Classic.Identifier "not-in-the-catalog") @?= Nothing

  , testCase "naming any title or alternate title names exactly that classic" $
      [ (Classic.unIdentifier (identifier entry), named)
      | entry <- listed
      , named <- titlesOf entry
      , Guess.namedClassics catalog named /= Set.singleton (identifier entry)
      ] @?= []

  , testCase "no guess phrase is shorter than four characters" $
      [ (Classic.unIdentifier (identifier entry), phrase)
      | entry <- listed
      , phrase <- Classic.guessPhrases entry
      , T.length (T.unwords phrase) < 4
      ] @?= []

  , testCase "every classic gives the story writer at least one forbidden word" $
      assertBool "telling words present" $
        not (any (Set.null . Classic.tellingWords) listed)

  , testCase "every classic has an author surname" $
      filter ((== Nothing) . Classic.authorSurname) listed @?= []
  ]
