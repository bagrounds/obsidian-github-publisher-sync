module Automation.SixWordStory.RunnerTest (tests) where

import Data.IORef (IORef, modifyIORef', newIORef, readIORef)
import Data.List.NonEmpty (NonEmpty ((:|)))
import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Data.Time (Day, UTCTime (..), fromGregorian, secondsToDiffTime)
import System.Directory (doesFileExist)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (assertBool, testCase, (@?=))

import Automation.BlogComments.PageDiscussion (Comment (..), PageDiscussion (..))
import qualified Automation.Gemini as Gemini
import qualified Automation.SixWordStory.AnswerKey as AnswerKey
import Automation.SixWordStory.Catalog (lookupClassic)
import Automation.SixWordStory.Guess (Login (..))
import qualified Automation.SixWordStory.Classic as Classic
import Automation.SixWordStory.Runner
import qualified Automation.SixWordStory.Story as Story

dayOne :: Day
dayOne = fromGregorian 2026 12 3

dayTwo :: Day
dayTwo = fromGregorian 2026 12 4

dayThree :: Day
dayThree = fromGregorian 2026 12 5

usableStory :: Text
usableStory = "Zzyzx qwerty plugh xyzzy frobnicate wibble."

anotherUsableStory :: Text
anotherUsableStory = "Wibble frobnicate xyzzy plugh qwerty zzyzx."

alwaysWrites :: Text -> Gemini.Model -> Story.Prompt -> IO (Either Text Text)
alwaysWrites told _ _ = pure (Right told)

neverWrites :: Gemini.Model -> Story.Prompt -> IO (Either Text Text)
neverWrites _ _ = pure (Left "model unavailable")

noDiscussion :: Day -> IO (Either Text PageDiscussion)
noDiscussion _ = pure (Right NoDiscussionYet)

unreachable :: Day -> IO (Either Text PageDiscussion)
unreachable _ = pure (Left "GitHub could not be reached")

commentAt :: Integer -> Text -> Text -> Comment
commentAt minutes login said = Comment
  { author = Just login
  , body = said
  , createdAt = UTCTime dayOne (secondsToDiffTime (minutes * 60))
  }

answerKeyPath :: FilePath -> FilePath
answerKeyPath vault = vault </> AnswerKey.relativePath

reflectionPath :: FilePath -> Day -> FilePath
reflectionPath vault day = vault </> "reflections" </> show day <> ".md"

readEntries :: FilePath -> IO [AnswerKey.Entry]
readEntries vault =
  either (fail . T.unpack . AnswerKey.describeParseFailure) pure . AnswerKey.parse =<< TIO.readFile (answerKeyPath vault)

titleOfDayOneAnswer :: FilePath -> IO Text
titleOfDayOneAnswer vault = do
  entries <- readEntries vault
  maybe (fail "day one answer is not in the catalog") (pure . Classic.unTitle . Classic.title)
    (AnswerKey.entryFor dayOne entries >>= lookupClassic . AnswerKey.classic)

quietly :: Text -> IO ()
quietly _ = pure ()

recording :: IORef [Text] -> Text -> IO ()
recording logged line = modifyIORef' logged (<> [line])

inVault :: (FilePath -> IO ()) -> IO ()
inVault = withSystemTempDirectory "six-word-story"

tests :: TestTree
tests = testGroup "SixWordStory.Runner"
  [ testCase "day one writes a story and reveals nothing" $ inVault $ \vault -> do
      outcome <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      outcome @?= Completed
      entries <- readEntries vault
      fmap AnswerKey.reveal entries @?= [AnswerKey.Unrevealed]
      page <- TIO.readFile (reflectionPath vault dayOne)
      assertBool "story shown" $ T.isInfixOf ("> " <> usableStory) page
      assertBool "nothing revealed" $ not (T.isInfixOf "Answer" page)

  , testCase "day one never puts the answer on the page" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      answer <- titleOfDayOneAnswer vault
      page <- TIO.readFile (reflectionPath vault dayOne)
      assertBool "answer absent from the page" $ not (T.isInfixOf answer page)

  , testCase "the logs never name the answer" $ inVault $ \vault -> do
      logged <- newIORef []
      _ <- advance (recording logged) noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      _ <- advance (recording logged) noDiscussion (alwaysWrites anotherUsableStory) (pure 1) vault dayTwo
      answer <- titleOfDayOneAnswer vault
      entries <- readEntries vault
      loggedLines <- readIORef logged
      assertBool "title absent from logs" $ not (any (T.isInfixOf answer) loggedLines)
      assertBool "identifiers absent from logs" $
        not (any (\line -> any ((`T.isInfixOf` line) . Classic.unIdentifier . AnswerKey.classic) entries) loggedLines)

  , testCase "day two reveals day one with its winners and writes a new story" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      answer <- titleOfDayOneAnswer vault
      let guesses day
            | day == dayOne = pure (Right (Discussion
                [ commentAt 5 "bob" ("Is it " <> answer <> "?")
                , commentAt 1 "alice" answer
                , commentAt 3 "carol" "No idea, but fun!"
                , commentAt 4 "bagrounds" answer
                ]))
            | otherwise = pure (Right NoDiscussionYet)
      outcome <- advance quietly guesses (alwaysWrites anotherUsableStory) (pure 1) vault dayTwo
      outcome @?= Completed
      page <- TIO.readFile (reflectionPath vault dayTwo)
      assertBool "yesterday's story repeated" $ T.isInfixOf ("> " <> usableStory) page
      assertBool "answer revealed" $ T.isInfixOf ("📚 " <> answer <> " by ") page
      assertBool "winners in guessing order, owner excluded" $ T.isInfixOf "🏆 Winners: 🥇 alice · bob\n" page
      assertBool "new story shown" $ T.isInfixOf ("> " <> anotherUsableStory) page
      entries <- readEntries vault
      fmap AnswerKey.reveal entries
        @?= [AnswerKey.Revealed dayTwo [Login "alice", Login "bob"], AnswerKey.Unrevealed]

  , testCase "day two never repeats day one's classic" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      _ <- advance quietly noDiscussion (alwaysWrites anotherUsableStory) (pure 0) vault dayTwo
      entries <- readEntries vault
      assertBool "two different classics" $
        fmap AnswerKey.classic (take 1 entries) /= fmap AnswerKey.classic (drop 1 entries)

  , testCase "a missing discussion means nobody guessed" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      _ <- advance quietly noDiscussion (alwaysWrites anotherUsableStory) (pure 1) vault dayTwo
      page <- TIO.readFile (reflectionPath vault dayTwo)
      assertBool "nobody line" $ T.isInfixOf "🤷 Nobody guessed this one." page

  , testCase "running again the same day changes nothing" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      _ <- advance quietly noDiscussion (alwaysWrites anotherUsableStory) (pure 1) vault dayTwo
      keyBefore <- TIO.readFile (answerKeyPath vault)
      pageBefore <- TIO.readFile (reflectionPath vault dayTwo)
      outcome <- advance quietly unreachable neverWrites (pure 2) vault dayTwo
      outcome @?= Completed
      keyAfter <- TIO.readFile (answerKeyPath vault)
      pageAfter <- TIO.readFile (reflectionPath vault dayTwo)
      (keyAfter, pageAfter) @?= (keyBefore, pageBefore)

  , testCase "a failed comment fetch postpones the reveal instead of announcing no winners" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      outcome <- advance quietly unreachable (alwaysWrites anotherUsableStory) (pure 1) vault dayTwo
      outcome @?= Incomplete ("reveal for 2026-12-03 postponed: GitHub could not be reached" :| [])
      page <- TIO.readFile (reflectionPath vault dayTwo)
      assertBool "no reveal yet" $ not (T.isInfixOf "Answer" page)
      assertBool "today's story still shown" $ T.isInfixOf ("> " <> anotherUsableStory) page
      entries <- readEntries vault
      fmap AnswerKey.reveal entries @?= [AnswerKey.Unrevealed, AnswerKey.Unrevealed]

  , testCase "a postponed reveal is completed by a later run the same day" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      _ <- advance quietly unreachable (alwaysWrites anotherUsableStory) (pure 1) vault dayTwo
      outcome <- advance quietly noDiscussion neverWrites (pure 2) vault dayTwo
      outcome @?= Completed
      page <- TIO.readFile (reflectionPath vault dayTwo)
      assertBool "reveal added above the story" $
        T.length (fst (T.breakOn "Yesterday's Answer" page)) < T.length (fst (T.breakOn "Today's Story" page))
      T.count "## 📖 Six Word Story" page @?= 1

  , testCase "a reveal missed for a day is labelled with its own date" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      _ <- advance quietly noDiscussion (alwaysWrites anotherUsableStory) (pure 1) vault dayThree
      page <- TIO.readFile (reflectionPath vault dayThree)
      assertBool "dated heading" $ T.isInfixOf "### 🔍 Answer from 2026-12-03" page

  , testCase "when no model writes a usable story the run is incomplete and nothing is recorded" $ inVault $ \vault -> do
      outcome <- advance quietly noDiscussion neverWrites (pure 0) vault dayOne
      outcome @?= Incomplete ("no model produced a usable story for 2026-12-03" :| [])
      keyExists <- doesFileExist (answerKeyPath vault)
      pageExists <- doesFileExist (reflectionPath vault dayOne)
      (keyExists, pageExists) @?= (False, False)

  , testCase "a story that gives the answer away is rejected and another model is asked" $ inVault $ \vault -> do
      asked <- newIORef []
      let givesItAwayFirst model prompt = do
            modifyIORef' asked (<> [model])
            earlier <- readIORef asked
            pure . Right $ if length earlier == 1
              then T.unwords (take 6 (drop 1 (T.words (firstLineOf (Story.user prompt))) <> repeat "filler"))
              else usableStory
      outcome <- advance quietly noDiscussion givesItAwayFirst (pure 0) vault dayOne
      outcome @?= Completed
      models <- readIORef asked
      length models @?= 2
      entries <- readEntries vault
      fmap AnswerKey.writer entries @?= [Gemini.modelToText (models !! 1)]

  , testCase "a flawed answer key stops the run without overwriting it" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      TIO.appendFile (answerKeyPath vault) "- not an entry\n"
      flawed <- TIO.readFile (answerKeyPath vault)
      outcome <- advance quietly noDiscussion (alwaysWrites anotherUsableStory) (pure 1) vault dayTwo
      assertBool "incomplete" $ outcome /= Completed
      unchanged <- TIO.readFile (answerKeyPath vault)
      unchanged @?= flawed

  , testCase "the section lands in an existing reflection without disturbing it" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      let path = reflectionPath vault dayOne
      original <- TIO.readFile path
      TIO.writeFile path (T.replace "## 📖 Six Word Story" "## [[the-noise/index|📰 The Noise]]\n- [[the-noise/post|Post]]\n\n## 📖 Six Word Story" original)
      _ <- advance quietly noDiscussion neverWrites (pure 0) vault dayOne
      page <- TIO.readFile path
      assertBool "neighbouring section kept" $ T.isInfixOf "- [[the-noise/post|Post]]" page

  , testCase "a wikilink that internal linking adds to the revealed title survives later runs" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      _ <- advance quietly noDiscussion (alwaysWrites anotherUsableStory) (pure 1) vault dayTwo
      answer <- titleOfDayOneAnswer vault
      let path = reflectionPath vault dayTwo
          linkedTitle = "[[books/some-note|" <> answer <> "]]"
      original <- TIO.readFile path
      TIO.writeFile path (T.replace ("📚 " <> answer) ("📚 " <> linkedTitle) original)
      outcome <- advance quietly noDiscussion neverWrites (pure 2) vault dayTwo
      outcome @?= Completed
      page <- TIO.readFile path
      assertBool "link kept" $ T.isInfixOf linkedTitle page

  , testCase "a hand-corrected winner list in the answer key reaches today's page" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      _ <- advance quietly noDiscussion (alwaysWrites anotherUsableStory) (pure 1) vault dayTwo
      key <- TIO.readFile (answerKeyPath vault)
      TIO.writeFile (answerKeyPath vault) (T.replace "revealed 2026-12-04 | no winners" "revealed 2026-12-04 | winners: erin" key)
      outcome <- advance quietly noDiscussion neverWrites (pure 2) vault dayTwo
      outcome @?= Completed
      page <- TIO.readFile (reflectionPath vault dayTwo)
      assertBool "corrected winner shown" $ T.isInfixOf "🏆 Winners: 🥇 erin" page
      assertBool "old line gone" $ not (T.isInfixOf "Nobody guessed" page)

  , testCase "an entry naming a classic missing from the catalog is never revealed as having no winners" $ inVault $ \vault -> do
      _ <- advance quietly noDiscussion (alwaysWrites usableStory) (pure 0) vault dayOne
      key <- TIO.readFile (answerKeyPath vault)
      TIO.writeFile (answerKeyPath vault) (T.replace "| cycle 1 | the-great-gatsby |" "| cycle 1 | the-grate-gatsby |" key)
      outcome <- advance quietly noDiscussion (alwaysWrites anotherUsableStory) (pure 1) vault dayTwo
      assertBool "incomplete" $ outcome /= Completed
      entries <- readEntries vault
      fmap AnswerKey.reveal entries @?= [AnswerKey.Unrevealed, AnswerKey.Unrevealed]

  , testCase "guesses are read from the discussion named after the story's reflection" $
      fmap show (discussionPathname dayOne) @?= Right "RelativePath \"reflections/2026-12-03\""

  , testCase "the vault owner is never a winner" $
      ineligibleGuessers @?= [Login "bagrounds"]
  ]
  where
    firstLineOf = T.takeWhile (/= '\n')
