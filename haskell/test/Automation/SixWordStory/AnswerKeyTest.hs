module Automation.SixWordStory.AnswerKeyTest (tests) where

import Data.List (sortOn)
import qualified Data.Text as T
import Data.Time (fromGregorian)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (assertBool, testCase, (@?=))
import Test.Tasty.QuickCheck (testProperty)
import qualified Test.Tasty.QuickCheck as QC

import Automation.SixWordStory.AnswerKey
import Automation.SixWordStory.Classic (Identifier (..))
import Automation.SixWordStory.Generators (genEntries, testStory)
import Automation.SixWordStory.Guess (Login (..))
import qualified Automation.SixWordStory.Story as Story

dayOne :: Entry
dayOne = Entry
  { storyDay = fromGregorian 2026 12 3
  , storyCycle = firstCycle
  , classic = Identifier "moby-dick"
  , story = testStory "Captain chases white whale; crew drowns."
  , writer = "gemini-2.5-flash"
  , reveal = Unrevealed
  }

dayTwo :: Entry
dayTwo = dayOne
  { storyDay = fromGregorian 2026 12 4
  , classic = Identifier "jane-eyre"
  , story = testStory "Orphan governess finds love, secrets, independence."
  }

entryLines :: [Entry] -> [T.Text]
entryLines = filter (T.isPrefixOf "- ") . T.lines . render

flawOf :: T.Text -> Either Flaw ()
flawOf line = either (Left . flaw) (const (Right ())) (parse line)

tests :: TestTree
tests = testGroup "SixWordStory.AnswerKey"
  [ testGroup "render"
      [ testCase "the note is never shared" $
          assertBool "share: false" $ T.isInfixOf "\nshare: false\n" (render [])
      , testCase "an unrevealed entry is one readable line" $
          entryLines [dayOne]
            @?= ["- 2026-12-03 | cycle 1 | moby-dick | Captain chases white whale; crew drowns. | gemini-2.5-flash | unrevealed"]
      , testCase "a revealed entry lists its winners" $
          entryLines [dayOne { reveal = Revealed (fromGregorian 2026 12 4) [Login "alice", Login "bob"] }]
            @?= ["- 2026-12-03 | cycle 1 | moby-dick | Captain chases white whale; crew drowns. | gemini-2.5-flash | revealed 2026-12-04 | winners: alice, bob"]
      , testCase "a revealed entry without winners says so" $
          entryLines [dayOne { reveal = Revealed (fromGregorian 2026 12 4) [] }]
            @?= ["- 2026-12-03 | cycle 1 | moby-dick | Captain chases white whale; crew drowns. | gemini-2.5-flash | revealed 2026-12-04 | no winners"]
      , testCase "entries are written oldest first" $
          fmap (T.take 12) (entryLines [dayTwo, dayOne]) @?= ["- 2026-12-03", "- 2026-12-04"]
      ]

  , testGroup "parse"
      [ testCase "an empty note has no entries" $
          parse "" @?= Right []
      , testCase "text outside the entry list is ignored" $
          parse "# Heading\n\nSome words.\n" @?= Right []
      , testCase "tolerates uneven spacing around separators" $
          parse "- 2026-12-03|cycle 1|moby-dick|Captain chases white whale; crew drowns.|gemini-2.5-flash|unrevealed"
            @?= Right [dayOne]
      , testCase "reports the line number of a flawed entry" $
          fmap lineNumber (either Just (const Nothing) (parse "# Heading\n\n- nonsense\n")) @?= Just 3
      , testCase "rejects a missing field" $
          flawOf "- 2026-12-03 | cycle 1 | moby-dick | unrevealed" @?= Left (WrongFieldCount 4)
      , testCase "rejects a malformed day" $
          flawOf "- yesterday | cycle 1 | moby-dick | One two three four five six. | model | unrevealed" @?= Left MalformedStoryDay
      , testCase "rejects a malformed cycle" $
          flawOf "- 2026-12-03 | cycle zero | moby-dick | One two three four five six. | model | unrevealed" @?= Left MalformedCycle
      , testCase "rejects a cycle below one" $
          flawOf "- 2026-12-03 | cycle 0 | moby-dick | One two three four five six. | model | unrevealed" @?= Left MalformedCycle
      , testCase "rejects a malformed classic identifier" $
          flawOf "- 2026-12-03 | cycle 1 | Moby Dick | One two three four five six. | model | unrevealed" @?= Left MalformedClassic
      , testCase "rejects a story that is not six words" $
          flawOf "- 2026-12-03 | cycle 1 | moby-dick | One two three. | model | unrevealed" @?= Left (MalformedStory (Story.WrongWordCount 3))
      , testCase "rejects a blank writer" $
          flawOf "- 2026-12-03 | cycle 1 | moby-dick | One two three four five six. |  | unrevealed" @?= Left MissingWriter
      , testCase "rejects an unknown reveal status" $
          flawOf "- 2026-12-03 | cycle 1 | moby-dick | One two three four five six. | model | pending" @?= Left MalformedReveal
      , testCase "rejects a malformed reveal day" $
          flawOf "- 2026-12-03 | cycle 1 | moby-dick | One two three four five six. | model | revealed soon | no winners" @?= Left MalformedReveal
      , testCase "rejects malformed winners" $
          flawOf "- 2026-12-03 | cycle 1 | moby-dick | One two three four five six. | model | revealed 2026-12-04 | alice" @?= Left MalformedWinners
      , testCase "rejects an empty name among the winners" $
          flawOf "- 2026-12-03 | cycle 1 | moby-dick | One two three four five six. | model | revealed 2026-12-04 | winners: alice, , bob" @?= Left MalformedWinners
      , testCase "rejects a winner that is not a GitHub login" $
          flawOf "- 2026-12-03 | cycle 1 | moby-dick | One two three four five six. | model | revealed 2026-12-04 | winners: al ice" @?= Left MalformedWinners
      , testCase "rejects a second entry for the same day" $
          flawOf (T.unlines (entryLines [dayOne] <> entryLines [dayOne])) @?= Left RepeatedStoryDay
      , testCase "failure descriptions never echo the entry" $
          fmap describeParseFailure (either Just (const Nothing) (parse "- 2026-12-03 | cycle 1 | Moby Dick | One two three four five six. | model | unrevealed"))
            @?= Just "answer key line 1: the classic identifier is not kebab-case"
      , testProperty "parse undoes render" $
          QC.forAll genEntries $ \entries ->
            parse (render entries) == Right (sortOn storyDay entries)
      ]

  , testGroup "queries"
      [ testCase "entryFor finds the entry for a day" $
          entryFor (fromGregorian 2026 12 4) [dayOne, dayTwo] @?= Just dayTwo
      , testCase "entryFor finds nothing for an unwritten day" $
          entryFor (fromGregorian 2026 12 5) [dayOne, dayTwo] @?= Nothing
      , testCase "awaitingReveal lists unrevealed stories from earlier days, oldest first" $
          awaitingReveal (fromGregorian 2026 12 5) [dayTwo, dayOne] @?= [dayOne, dayTwo]
      , testCase "awaitingReveal never includes today's story" $
          awaitingReveal (fromGregorian 2026 12 4) [dayOne, dayTwo] @?= [dayOne]
      , testCase "awaitingReveal skips stories already revealed" $
          awaitingReveal (fromGregorian 2026 12 5) [dayOne { reveal = Revealed (fromGregorian 2026 12 4) [] }, dayTwo] @?= [dayTwo]
      , testCase "markRevealed records the reveal day and winners on one entry" $
          markRevealed (fromGregorian 2026 12 4) [Login "alice"] dayOne [dayOne, dayTwo]
            @?= [dayOne { reveal = Revealed (fromGregorian 2026 12 4) [Login "alice"] }, dayTwo]
      , testCase "revealedOn lists the stories revealed on a day" $
          let revealed = dayOne { reveal = Revealed (fromGregorian 2026 12 4) [] }
          in revealedOn (fromGregorian 2026 12 4) [revealed, dayTwo] @?= [revealed]
      , testCase "record keeps entries in day order" $
          record dayOne [dayTwo] @?= [dayOne, dayTwo]
      , testCase "cycles count upward from one" $
          nextCycle firstCycle @?= Cycle 2
      ]
  ]
