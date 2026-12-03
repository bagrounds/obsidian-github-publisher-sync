module Automation.SixWordStory.SectionTest (tests) where

import Data.Maybe (fromMaybe)
import Data.Text (Text)
import qualified Data.Text as T
import Data.Time (Day, fromGregorian)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (assertBool, testCase, (@?=))
import Test.Tasty.QuickCheck (testProperty)
import qualified Test.Tasty.QuickCheck as QC

import Automation.SixWordStory.Generators (testClassic, testStory)
import Automation.SixWordStory.Guess (Login (..))
import Automation.SixWordStory.Section

pageDay :: Day
pageDay = fromGregorian 2026 12 4

yesterdaysRevelation :: [Login] -> Revelation
yesterdaysRevelation champions = Revelation
  { storyDay = fromGregorian 2026 12 3
  , story = testStory "Captain chases white whale; crew drowns."
  , classic = testClassic "moby-dick" "Moby-Dick" "Herman Melville" []
  , winners = champions
  }

todaysPuzzle :: Puzzle
todaysPuzzle = Puzzle
  { puzzleStory = testStory "Orphan governess finds love, secrets, independence."
  , writer = "gemini-2.5-flash"
  }

rendered :: [Revelation] -> Maybe Puzzle -> Text
rendered revelations puzzle = fromMaybe "" (render pageDay revelations puzzle)

freshReflection :: Text
freshReflection = T.intercalate "\n"
  [ "---"
  , "title: 2026-12-04"
  , "---"
  , "[[index|Home]] > [[reflections/index|Reflections]]"
  , "# 2026-12-04"
  , ""
  , "## [[vital-signals/index|⚡ Vital Signals]]"
  , "- [[vital-signals/2026-12-04-post|A Post]]"
  , ""
  , "## [[changes/index|🔄 Changes]]"
  , "[[changes/2026-12-04|2026-12-04]] | 📊 1 page"
  , ""
  ]

tests :: TestTree
tests = testGroup "SixWordStory.Section"
  [ testGroup "render"
      [ testCase "nothing to show renders nothing" $
          render pageDay [] Nothing @?= Nothing
      , testCase "day one shows only the puzzle" $
          rendered [] (Just todaysPuzzle) @?= T.intercalate "\n\n"
            [ "## 📖 Six Word Story"
            , "### ✍️ Today's Story"
            , "> Orphan governess finds love, secrets, independence."
            , "💬 Which classic is this? Guess in the comments, and tomorrow's reflection will reveal the answer and the winners."
            , "✍️ Written by gemini-2.5-flash"
            , "❓ New to the game? [[ai-blog/2026-12-03-2-how-the-six-word-story-game-works|📖 How the Six Word Story game works]]"
            ]
      , testCase "later days show the reveal before the puzzle" $
          rendered [yesterdaysRevelation [Login "alice", Login "bob"]] (Just todaysPuzzle) @?= T.intercalate "\n\n"
            [ "## 📖 Six Word Story"
            , "### 🔍 Yesterday's Answer"
            , "> Captain chases white whale; crew drowns."
            , "📚 Moby-Dick by Herman Melville"
            , "🏆 Winners: 🥇 alice · bob"
            , "### ✍️ Today's Story"
            , "> Orphan governess finds love, secrets, independence."
            , "💬 Which classic is this? Guess in the comments, and tomorrow's reflection will reveal the answer and the winners."
            , "✍️ Written by gemini-2.5-flash"
            , "❓ New to the game? [[ai-blog/2026-12-03-2-how-the-six-word-story-game-works|📖 How the Six Word Story game works]]"
            ]
      , testCase "every rendering ends with the link to the guide that explains the game" $
          fmap (T.isSuffixOf ("\n\n" <> guideLine))
            [ rendered [] (Just todaysPuzzle)
            , rendered [yesterdaysRevelation []] Nothing
            , rendered [yesterdaysRevelation [Login "alice"]] (Just todaysPuzzle)
            ]
            @?= [True, True, True]
      , testCase "a reveal without winners says nobody guessed it" $
          assertBool "nobody line" $ T.isInfixOf "🤷 Nobody guessed this one." (rendered [yesterdaysRevelation []] Nothing)
      , testCase "a reveal can stand alone while the story is still unwritten" $
          assertBool "no puzzle heading" $ not (T.isInfixOf "Today's Story" (rendered [yesterdaysRevelation []] Nothing))
      , testCase "an older story is labelled with its date" $
          assertBool "dated heading" $
            T.isInfixOf "### 🔍 Answer from 2026-12-01" (rendered [(yesterdaysRevelation []) { storyDay = fromGregorian 2026 12 1 }] Nothing)
      , testCase "the puzzle never names the classic" $
          assertBool "no title" $ not (T.isInfixOf "Moby" (rendered [] (Just todaysPuzzle)))
      , testCase "the section has no list items for the title generator to mistake for links" $
          filter (T.isPrefixOf "- ") (T.lines (rendered [yesterdaysRevelation [Login "alice"]] (Just todaysPuzzle))) @?= []
      ]

  , testGroup "upsert"
      [ testCase "a new section lands before the trailing changes section" $
          let updated = upsert (rendered [] (Just todaysPuzzle)) freshReflection
              positionOf marker = T.length (fst (T.breakOn marker updated))
          in assertBool "between the series section and changes" $
               positionOf "⚡ Vital Signals" < positionOf heading && positionOf heading < positionOf "🔄 Changes"
      , testCase "content around the section is preserved" $
          assertBool "changes line kept" $
            T.isInfixOf "[[changes/2026-12-04|2026-12-04]] | 📊 1 page" (upsert (rendered [] (Just todaysPuzzle)) freshReflection)
      , testCase "a section is appended when the page has no trailing sections" $
          upsert "## 📖 Six Word Story\n\nbody" "# 2026-12-04\n" @?= "# 2026-12-04\n\n## 📖 Six Word Story\n\nbody\n"
      , testCase "an existing section is replaced in place" $
          let withPuzzle = upsert (rendered [] (Just todaysPuzzle)) freshReflection
              withReveal = upsert (rendered [yesterdaysRevelation []] (Just todaysPuzzle)) withPuzzle
          in (T.count heading withReveal, T.isInfixOf "Yesterday's Answer" withReveal, T.count "🔄 Changes" withReveal)
               @?= (1, True, 1)
      , testCase "sections added later below it survive a replacement" $
          let withPuzzle = upsert (rendered [] (Just todaysPuzzle)) freshReflection
              withLaterSeries = T.replace "## [[changes/index" "## [[the-noise/index|📰 The Noise]]\n- [[the-noise/post|Post]]\n\n## [[changes/index" withPuzzle
              replaced = upsert (rendered [yesterdaysRevelation []] (Just todaysPuzzle)) withLaterSeries
          in assertBool "later series kept" $ T.isInfixOf "- [[the-noise/post|Post]]" replaced
      , testProperty "writing the same section twice changes nothing" $
          QC.forAll genSectionAndPage $ \(section, page) ->
            upsert section (upsert section page) == upsert section page
      ]

  , testGroup "showsCurrent"
      [ testCase "a page without the section does not show it" $
          showsCurrent (rendered [] (Just todaysPuzzle)) freshReflection @?= False
      , testCase "a freshly written section is current" $
          let section = rendered [yesterdaysRevelation [Login "alice"]] (Just todaysPuzzle)
          in showsCurrent section (upsert section freshReflection) @?= True
      , testCase "a section missing today's story is not current" $
          showsCurrent
            (rendered [yesterdaysRevelation []] (Just todaysPuzzle))
            (upsert (rendered [yesterdaysRevelation []] Nothing) freshReflection)
            @?= False
      , testCase "a section missing a reveal is not current" $
          showsCurrent
            (rendered [yesterdaysRevelation []] (Just todaysPuzzle))
            (upsert (rendered [] (Just todaysPuzzle)) freshReflection)
            @?= False
      , testCase "corrected winners make the section stale" $
          showsCurrent
            (rendered [yesterdaysRevelation [Login "alice", Login "bob"]] (Just todaysPuzzle))
            (upsert (rendered [yesterdaysRevelation [Login "alice"]] (Just todaysPuzzle)) freshReflection)
            @?= False
      , testCase "a corrected classic makes the section stale" $
          let janeEyre = (yesterdaysRevelation []) { classic = testClassic "jane-eyre" "Jane Eyre" "Charlotte Brontë" [] }
          in showsCurrent
               (rendered [janeEyre] (Just todaysPuzzle))
               (upsert (rendered [yesterdaysRevelation []] (Just todaysPuzzle)) freshReflection)
               @?= False
      , testCase "a leftover line from an earlier rendering makes the section stale" $
          let section = rendered [] (Just todaysPuzzle)
              withLeftover = T.replace "### ✍️ Today's Story" "🤷 Nobody guessed this one.\n\n### ✍️ Today's Story" (upsert section freshReflection)
          in showsCurrent section withLeftover @?= False
      , testCase "lines in the wrong order make the section stale" $
          let section = rendered [] (Just todaysPuzzle)
              storyLine = "> Orphan governess finds love, secrets, independence."
              signatureLine = "✍️ Written by gemini-2.5-flash"
              reordered = T.replace "\0" signatureLine (T.replace signatureLine storyLine (T.replace storyLine "\0" (upsert section freshReflection)))
          in (T.count storyLine reordered, showsCurrent section reordered) @?= (1, False)
      , testCase "a corrected author is noticed even after the title became a wikilink" $
          let linked = T.replace "📚 Moby-Dick by" "📚 [[books/moby-dick|🐋 Moby-Dick]] by" (upsert (rendered [yesterdaysRevelation []] (Just todaysPuzzle)) freshReflection)
              corrected = (yesterdaysRevelation []) { classic = testClassic "jane-eyre" "Jane Eyre" "Charlotte Brontë" [] }
          in showsCurrent (rendered [corrected] (Just todaysPuzzle)) linked @?= False
      , testCase "a wikilink added to the revealed title by internal linking keeps the section current" $
          let section = rendered [yesterdaysRevelation []] (Just todaysPuzzle)
              linked = T.replace "📚 Moby-Dick by" "📚 [[books/moby-dick|🐋 Moby-Dick]] by" (upsert section freshReflection)
          in (T.isInfixOf "[[books/moby-dick|" linked, showsCurrent section linked) @?= (True, True)
      , testCase "the same story text elsewhere on the page does not count" $
          showsCurrent
            (rendered [] (Just todaysPuzzle))
            (freshReflection <> "\n> Orphan governess finds love, secrets, independence.\n")
            @?= False
      , testProperty "whatever upsert writes is current" $
          QC.forAll genSectionAndPage $ \(section, page) -> showsCurrent section (upsert section page)
      ]

  , testGroup "remove"
      [ testCase "removes the section and keeps its neighbours" $
          let removed = remove (upsert (rendered [yesterdaysRevelation []] (Just todaysPuzzle)) freshReflection)
          in (T.isInfixOf heading removed, T.isInfixOf "Captain chases" removed, T.isInfixOf "⚡ Vital Signals" removed, T.isInfixOf "🔄 Changes" removed)
               @?= (False, False, True, True)
      , testCase "a page without the section is unchanged" $
          remove freshReflection @?= freshReflection
      ]
  ]

genSectionAndPage :: QC.Gen (Text, Text)
genSectionAndPage = do
  revelations <- QC.elements [[], [yesterdaysRevelation []], [yesterdaysRevelation [Login "alice"]]]
  page <- QC.elements
    [ freshReflection
    , "# 2026-12-04\n"
    , "# 2026-12-04"
    , freshReflection <> "\n## 🤖🐲 AI Fiction\n\nA tale.\n"
    , upsert "## 📖 Six Word Story\n\nstale body" freshReflection
    ]
  pure (rendered revelations (Just todaysPuzzle), page)
