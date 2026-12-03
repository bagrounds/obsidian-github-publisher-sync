module Automation.SixWordStory.ClassicTest (tests) where

import qualified Data.Set as Set
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (testCase, (@?=))
import Test.Tasty.QuickCheck (testProperty)
import qualified Test.Tasty.QuickCheck as QC
import qualified Data.Text as T

import Automation.SixWordStory.Classic

sample :: T.Text -> T.Text -> [T.Text] -> Classic
sample bookTitle bookAuthor alternates = Classic
  { identifier = Identifier "sample"
  , title = Title bookTitle
  , author = Author bookAuthor
  , alternateTitles = fmap Title alternates
  }

tests :: TestTree
tests = testGroup "SixWordStory.Classic"
  [ testGroup "parseIdentifier"
      [ testCase "accepts kebab-case" $
          parseIdentifier "catch-22" @?= Just (Identifier "catch-22")
      , testCase "rejects uppercase" $
          parseIdentifier "Moby-Dick" @?= Nothing
      , testCase "rejects spaces" $
          parseIdentifier "moby dick" @?= Nothing
      , testCase "rejects blank" $
          parseIdentifier "" @?= Nothing
      , testCase "rejects leading, trailing, and doubled hyphens" $
          fmap parseIdentifier ["-moby", "moby-", "moby--dick"] @?= [Nothing, Nothing, Nothing]
      ]

  , testGroup "normalizedWords"
      [ testCase "lowercases and splits on punctuation" $
          normalizedWords "Moby-Dick; or, The Whale!" @?= ["moby", "dick", "or", "the", "whale"]
      , testCase "drops straight and curly apostrophes" $
          normalizedWords "The Handmaid's Tale and The Handmaid\x2019s Tale"
            @?= ["the", "handmaids", "tale", "and", "the", "handmaids", "tale"]
      , testCase "folds diacritics" $
          normalizedWords "Les Misérables" @?= ["les", "miserables"]
      , testCase "reads an ampersand as and" $
          normalizedWords "Crime & Punishment" @?= ["crime", "and", "punishment"]
      , testProperty "is idempotent once rejoined" $
          QC.forAll (T.pack <$> QC.listOf (QC.elements "aB é'-,.&7 ")) $ \raw ->
            normalizedWords (T.unwords (normalizedWords raw)) == normalizedWords raw
      ]

  , testGroup "guessPhrases"
      [ testCase "a leading article is optional before two or more words" $
          guessPhrases (sample "The Great Gatsby" "F. Scott Fitzgerald" [])
            @?= [["the", "great", "gatsby"], ["great", "gatsby"]]
      , testCase "a leading article is required before a single word" $
          guessPhrases (sample "The Road" "Cormac McCarthy" []) @?= [["the", "road"]]
      , testCase "alternate titles add phrases" $
          guessPhrases (sample "The Odyssey" "Homer" ["Odyssey"]) @?= [["the", "odyssey"], ["odyssey"]]
      , testCase "duplicate phrases collapse" $
          guessPhrases (sample "Moby-Dick" "Herman Melville" ["Moby Dick"]) @?= [["moby", "dick"]]
      ]

  , testGroup "tellingWords"
      [ testCase "keeps meaningful title words and drops filler" $
          tellingWords (sample "The Old Man and the Sea" "Ernest Hemingway" [])
            @?= Set.fromList ["old", "man", "sea"]
      , testCase "includes words from alternate titles, stemmed" $
          tellingWords (sample "Alice's Adventures in Wonderland" "Lewis Carroll" ["Alice in Wonderland"])
            @?= Set.fromList ["alice", "adventure", "wonderland"]
      ]

  , testGroup "authorSurname"
      [ testCase "is the last word of the author" $
          authorSurname (sample "Dune" "Frank Herbert" []) @?= Just "herbert"
      , testCase "folds diacritics and hyphens" $
          authorSurname (sample "The Little Prince" "Antoine de Saint-Exupéry" []) @?= Just "exupery"
      ]

  , testGroup "wordStem"
      [ testCase "drops a plural s from longer words" $
          fmap wordStem ["whales", "whale", "gas", "is"] @?= ["whale", "whale", "gas", "is"]
      ]
  ]
