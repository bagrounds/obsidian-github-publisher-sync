module Automation.SixWordStory.GuessTest (tests) where

import Data.List.NonEmpty (NonEmpty ((:|)))
import qualified Data.Set as Set
import Data.Text (Text)
import Data.Time (UTCTime (..), fromGregorian, secondsToDiffTime)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (testCase, (@?=))
import Test.Tasty.QuickCheck (testProperty)
import qualified Test.Tasty.QuickCheck as QC

import Automation.SixWordStory.Classic (Classic, Identifier (..))
import Automation.SixWordStory.Generators (testClassic)
import Automation.SixWordStory.Guess

shelf :: NonEmpty Classic
shelf =
  testClassic "moby-dick" "Moby-Dick" "Herman Melville" [] :|
    [ testClassic "the-great-gatsby" "The Great Gatsby" "F. Scott Fitzgerald" ["Gatsby"]
    , testClassic "the-road" "The Road" "Cormac McCarthy" []
    , testClassic "on-the-road" "On the Road" "Jack Kerouac" []
    , testClassic "the-odyssey" "The Odyssey" "Homer" ["Odyssey"]
    , testClassic "2001-a-space-odyssey" "2001: A Space Odyssey" "Arthur C. Clarke" []
    , testClassic "the-handmaids-tale" "The Handmaid's Tale" "Margaret Atwood" []
    , testClassic "les-miserables" "Les Misérables" "Victor Hugo" []
    , testClassic "jaws" "Jaws" "Peter Benchley" []
    ]

named :: Text -> [Text]
named = fmap unIdentifier . Set.toAscList . namedClassics shelf

minuteMark :: Integer -> UTCTime
minuteMark minutes = UTCTime (fromGregorian 2026 12 3) (secondsToDiffTime (minutes * 60))

comment :: Text -> Integer -> Text -> Comment
comment login minutes body = Comment { commenter = Login login, text = body, postedAt = minuteMark minutes }

mobyDickWinners :: [Login] -> [Comment] -> [Text]
mobyDickWinners ineligible = fmap unLogin . winners shelf (Identifier "moby-dick") ineligible

tests :: TestTree
tests = testGroup "SixWordStory.Guess"
  [ testGroup "namedClassics"
      [ testCase "finds a title inside a sentence" $
          named "Is it Moby Dick?" @?= ["moby-dick"]
      , testCase "ignores case and punctuation" $
          named "MOBY-DICK!!!" @?= ["moby-dick"]
      , testCase "accepts a missing leading article before several words" $
          named "great gatsby, surely" @?= ["the-great-gatsby"]
      , testCase "accepts an alternate title" $
          named "Gatsby" @?= ["the-great-gatsby"]
      , testCase "matches whole words only" $
          named "my jawsome guess" @?= []
      , testCase "tolerates a curly apostrophe" $
          named "The Handmaid\x2019s Tale" @?= ["the-handmaids-tale"]
      , testCase "tolerates missing accents" $
          named "les miserables" @?= ["les-miserables"]
      , testCase "a longer title shadows a shorter one inside it" $
          named "On the Road" @?= ["on-the-road"]
      , testCase "a shadowed title still counts when named on its own too" $
          named "On the Road, or maybe The Road" @?= ["on-the-road", "the-road"]
      , testCase "a subtitle does not name the shorter classic" $
          named "2001: A Space Odyssey" @?= ["2001-a-space-odyssey"]
      , testCase "a single-word title needs its article" $
          named "a long road home" @?= []
      , testCase "names every classic mentioned" $
          named "Jaws or Moby Dick" @?= ["jaws", "moby-dick"]
      , testCase "names nothing in small talk" $
          named "What a lovely post, thank you!" @?= []
      ]

  , testGroup "winners"
      [ testCase "a correct guess wins" $
          mobyDickWinners [] [comment "alice" 1 "Moby Dick!"] @?= ["alice"]
      , testCase "a wrong guess does not win" $
          mobyDickWinners [] [comment "alice" 1 "Jaws"] @?= []
      , testCase "winners are ordered by when they guessed" $
          mobyDickWinners [] [comment "bob" 9 "Moby Dick", comment "alice" 2 "moby-dick"] @?= ["alice", "bob"]
      , testCase "only the first guess counts" $
          mobyDickWinners [] [comment "alice" 1 "Jaws", comment "alice" 2 "Moby Dick"] @?= []
      , testCase "small talk before a guess does not use up the guess" $
          mobyDickWinners [] [comment "alice" 1 "Fun game!", comment "alice" 2 "Moby Dick"] @?= ["alice"]
      , testCase "a comment naming several classics does not win" $
          mobyDickWinners [] [comment "alice" 1 "Jaws or Moby Dick"] @?= []
      , testCase "a shotgun guess uses up the guess" $
          mobyDickWinners [] [comment "alice" 1 "Jaws or Moby Dick", comment "alice" 2 "Moby Dick"] @?= []
      , testCase "ineligible guessers never win, whatever the letter case" $
          mobyDickWinners [Login "bagrounds"] [comment "Bagrounds" 1 "Moby Dick", comment "alice" 2 "Moby Dick"] @?= ["alice"]
      , testCase "the same person under different letter case is one guesser" $
          mobyDickWinners [] [comment "Alice" 1 "Jaws", comment "alice" 2 "Moby Dick"] @?= []
      , testCase "no comments means no winners" $
          mobyDickWinners [] [] @?= []
      , testProperty "nobody wins twice" $
          QC.forAll genComments $ \comments ->
            let champions = mobyDickWinners [] comments
            in Set.size (Set.fromList champions) == length champions
      , testProperty "every winner made a comment that names the answer" $
          QC.forAll genComments $ \comments ->
            all (\champion -> any (\made -> unLogin (commenter made) == champion && Set.member (Identifier "moby-dick") (namedClassics shelf (text made))) comments)
              (mobyDickWinners [] comments)
      ]
  ]

genComments :: QC.Gen [Comment]
genComments = QC.listOf $
  comment
    <$> QC.elements ["alice", "bob", "carol"]
    <*> QC.choose (0, 500)
    <*> QC.elements ["Moby Dick", "Jaws", "nice one", "The Road or Moby Dick", "moby-dick?"]
