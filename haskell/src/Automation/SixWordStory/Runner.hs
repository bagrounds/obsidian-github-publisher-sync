module Automation.SixWordStory.Runner
  ( Outcome (..)
  , ineligibleGuessers
  , storyModels
  , storyGenerationConfig
  , discussionPathname
  , advance
  , run
  ) where

import Control.Exception (try)
import Control.Monad (foldM, when)
import Data.Bifunctor (first)
import Data.Either (partitionEithers)
import Data.List.NonEmpty (NonEmpty ((:|)))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Maybe (mapMaybe)
import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.IO as TIO
import Data.Time (Day)
import System.Directory (createDirectoryIfMissing, doesFileExist)
import System.FilePath (takeDirectory, (</>))
import System.Random (randomRIO)

import qualified Automation.BlogComments.PageDiscussion as PageDiscussion
import qualified Automation.Context as Context
import Automation.DailyReflection (ensureDailyReflection)
import Automation.Env (lookupEnvText)
import qualified Automation.Gemini as Gemini
import Automation.HttpFailure (describeHttpException)
import Automation.PacificTime (formatDay, todayPacificDay)
import Automation.RelativePath (RelativePath, mkRelativePath)
import Automation.Secret (Secret (..))
import Automation.SixWordStory.AnswerKey (Entry (..))
import qualified Automation.SixWordStory.AnswerKey as AnswerKey
import qualified Automation.SixWordStory.Catalog as Catalog
import Automation.SixWordStory.Classic (Classic)
import qualified Automation.SixWordStory.Classic as Classic
import Automation.SixWordStory.Guess (Login (..))
import qualified Automation.SixWordStory.Guess as Guess
import qualified Automation.SixWordStory.Section as Section
import qualified Automation.SixWordStory.Selection as Selection
import Automation.SixWordStory.Story (Story)
import qualified Automation.SixWordStory.Story as Story
import Automation.TaskRunner (failTask, logMessage)

data Outcome
  = Completed
  | Incomplete (NonEmpty Text)
  deriving (Show, Eq)

-- | The vault owner can read the answer key, so their guesses never win.
ineligibleGuessers :: [Login]
ineligibleGuessers = [Login "bagrounds"]

storyModels :: NonEmpty Gemini.Model
storyModels =
  Gemini.Gemini25Flash :|
    [ Gemini.Gemini3Flash
    , Gemini.Gemini25FlashLite
    , Gemini.Gemini31FlashLite
    , Gemini.Gemma4
    , Gemini.Gemma4MixtureOfExperts
    ]

passesThroughModels :: Int
passesThroughModels = 2

storyGenerationConfig :: Gemini.GenerationConfig
storyGenerationConfig = Gemini.defaultGenerationConfig
  { Gemini.temperature     = 0.9
  , Gemini.maxOutputTokens = Nothing
  }

discussionPathname :: Day -> Either Text RelativePath
discussionPathname day = mkRelativePath ("reflections/" <> formatDay day)

loadAnswerKey :: FilePath -> IO (Either Text [Entry])
loadAnswerKey path = do
  exists <- doesFileExist path
  if exists
    then first AnswerKey.describeParseFailure . AnswerKey.parse <$> TIO.readFile path
    else pure (Right [])

saveAnswerKey :: FilePath -> [Entry] -> [Entry] -> IO ()
saveAnswerKey path before after =
  when (before /= after) $ do
    createDirectoryIfMissing True (takeDirectory path)
    TIO.writeFile path (AnswerKey.render after)

guessesIn :: PageDiscussion.PageDiscussion -> [Guess.Comment]
guessesIn = \case
  PageDiscussion.NoDiscussionYet -> []
  PageDiscussion.Discussion comments -> mapMaybe toGuess comments
  where
    toGuess comment =
      (\login -> Guess.Comment
        { Guess.commenter = Login login
        , Guess.text = PageDiscussion.body comment
        , Guess.postedAt = PageDiscussion.createdAt comment
        })
        <$> PageDiscussion.author comment

revealOne
  :: (Text -> IO ())
  -> (Day -> IO (Either Text PageDiscussion.PageDiscussion))
  -> Day
  -> ([Entry], [Text])
  -> Entry
  -> IO ([Entry], [Text])
revealOne logLine fetchDiscussion today (entries, problems) entry = do
  let storyDate = formatDay (storyDay entry)
      postpone reason = do
        logLine $ "  ⏸️  Reveal for " <> storyDate <> " postponed — " <> reason
        pure (entries, problems <> ["reveal for " <> storyDate <> " postponed: " <> reason])
  fetched <- maybe
    (pure (Left "the answer key names a classic missing from the catalog"))
    (const (fetchDiscussion (storyDay entry)))
    (Catalog.lookupClassic (classic entry))
  case fetched of
    Left failure -> postpone failure
    Right discussion -> do
      let guesses = guessesIn discussion
          champions = Guess.winners Catalog.catalog (classic entry) ineligibleGuessers guesses
      logLine $ "  🔍 Revealed " <> storyDate <> " — " <> T.pack (show (length champions))
        <> " winner(s) among " <> T.pack (show (length guesses)) <> " comment(s)"
      pure (AnswerKey.markRevealed today champions entry entries, problems)

writeStory
  :: (Text -> IO ())
  -> (Gemini.Model -> Story.Prompt -> IO (Either Text Text))
  -> Classic
  -> [Gemini.Model]
  -> IO (Maybe (Story, Gemini.Model))
writeStory _ _ _ [] = pure Nothing
writeStory logLine askModel drawn (model : laterModels) = do
  answered <- askModel model (Story.buildPrompt drawn)
  case answered >>= first Story.describeRejection . Story.accept drawn . Story.candidateFromResponse of
    Right told -> pure (Just (told, model))
    Left reason -> do
      logLine $ "  ↩️  " <> Gemini.modelToText model <> " did not produce a usable story: " <> reason
      writeStory logLine askModel drawn laterModels

ensureTodaysStory
  :: (Text -> IO ())
  -> (Gemini.Model -> Story.Prompt -> IO (Either Text Text))
  -> IO Int
  -> Day
  -> [Entry]
  -> IO ([Entry], [Text])
ensureTodaysStory logLine askModel drawRandomNumber today entries =
  case AnswerKey.entryFor today entries of
    Just _ -> do
      logLine $ "  ⏭️  Story already written for " <> formatDay today
      pure (entries, [])
    Nothing -> do
      drawn <- Selection.draw Catalog.catalog entries <$> drawRandomNumber
      logLine $ "  🎲 Drew a classic for " <> formatDay today <> " (withheld until the reveal) — cycle "
        <> T.pack (show (AnswerKey.unCycle (Selection.storyCycle drawn))) <> ", "
        <> T.pack (show (Selection.remainingInCycle drawn)) <> " classic(s) left in the cycle afterwards"
      written <- writeStory logLine askModel (Selection.classic drawn)
        (concat (replicate passesThroughModels (NonEmpty.toList storyModels)))
      case written of
        Nothing -> do
          logLine "  ❌ No model produced a usable story — the next run draws again"
          pure (entries, ["no model produced a usable story for " <> formatDay today])
        Just (told, model) -> do
          logLine $ "  ✍️  " <> Gemini.modelToText model <> " wrote: " <> Story.unStory told
          pure
            ( AnswerKey.record Entry
                { storyDay = today
                , storyCycle = Selection.storyCycle drawn
                , classic = Classic.identifier (Selection.classic drawn)
                , story = told
                , writer = Gemini.modelToText model
                , reveal = AnswerKey.Unrevealed
                } entries
            , []
            )

toRevelation :: Entry -> Either Text Section.Revelation
toRevelation entry =
  case (Catalog.lookupClassic (classic entry), reveal entry) of
    (Just revealedClassic, AnswerKey.Revealed _ champions) -> Right Section.Revelation
      { Section.storyDay = storyDay entry
      , Section.story = story entry
      , Section.classic = revealedClassic
      , Section.winners = champions
      }
    (Nothing, _) -> Left ("the answer key entry for " <> formatDay (storyDay entry) <> " names a classic missing from the catalog")
    (_, AnswerKey.Unrevealed) -> Left ("the answer key entry for " <> formatDay (storyDay entry) <> " is not revealed")

toPuzzle :: Entry -> Section.Puzzle
toPuzzle entry = Section.Puzzle
  { Section.puzzleStory = story entry
  , Section.writer = writer entry
  }

publishSection :: (Text -> IO ()) -> FilePath -> Day -> [Entry] -> IO [Text]
publishSection logLine vaultDirectory today entries = do
  let (unpublishable, revelations) = partitionEithers (fmap toRevelation (AnswerKey.revealedOn today entries))
      puzzle = toPuzzle <$> AnswerKey.entryFor today entries
      reflectionsDirectory = vaultDirectory </> "reflections"
      reflectionPath = reflectionsDirectory </> T.unpack (formatDay today) <> ".md"
  case Section.render today revelations puzzle of
    Nothing -> logLine "  ⏭️  Nothing to show on today's reflection yet"
    Just section -> do
      _ <- ensureDailyReflection reflectionsDirectory today
      content <- TIO.readFile reflectionPath
      if Section.showsCurrent section content
        then logLine $ "  ⏭️  Reflection " <> formatDay today <> " already shows the current section"
        else do
          TIO.writeFile reflectionPath (Section.upsert section content)
          logLine $ "  📖 Updated reflection " <> formatDay today <> " — "
            <> T.pack (show (length revelations)) <> " reveal(s), "
            <> maybe "no story yet" (const "today's story") puzzle
  pure unpublishable

advance
  :: (Text -> IO ())
  -> (Day -> IO (Either Text PageDiscussion.PageDiscussion))
  -> (Gemini.Model -> Story.Prompt -> IO (Either Text Text))
  -> IO Int
  -> FilePath
  -> Day
  -> IO Outcome
advance logLine fetchDiscussion askModel drawRandomNumber vaultDirectory today = do
  let answerKeyPath = vaultDirectory </> AnswerKey.relativePath
  loaded <- loadAnswerKey answerKeyPath
  case loaded of
    Left failure -> do
      logLine $ "  ❌ " <> failure
      pure (Incomplete (failure :| []))
    Right entries -> do
      (afterReveals, revealProblems) <-
        foldM (revealOne logLine fetchDiscussion today) (entries, []) (AnswerKey.awaitingReveal today entries)
      saveAnswerKey answerKeyPath entries afterReveals
      (afterStory, storyProblems) <- ensureTodaysStory logLine askModel drawRandomNumber today afterReveals
      saveAnswerKey answerKeyPath afterReveals afterStory
      publishProblems <- publishSection logLine vaultDirectory today afterStory
      pure (maybe Completed Incomplete (NonEmpty.nonEmpty (revealProblems <> storyProblems <> publishProblems)))

fetchGuesses :: Context.AppContext -> Maybe Text -> Day -> IO (Either Text PageDiscussion.PageDiscussion)
fetchGuesses context githubToken day =
  case (githubToken, discussionPathname day) of
    (Nothing, _) -> pure (Left "GITHUB_TOKEN is not set")
    (_, Left invalidPathname) -> pure (Left invalidPathname)
    (Just token, Right pathname) ->
      first PageDiscussion.describeFailure
        <$> PageDiscussion.fetch (Context.httpManager context) (Secret token) pathname

askGemini :: Context.AppContext -> Gemini.Model -> Story.Prompt -> IO (Either Text Text)
askGemini context model prompt = do
  answered <- try $ Gemini.generateContentWith Gemini.WithholdPayloads (Context.httpManager context) Gemini.Request
    { Gemini.requestPrompt = Story.user prompt
    , Gemini.requestSystemInstruction = Just (Story.system prompt)
    , Gemini.requestModel = model
    , Gemini.requestApiKey = Context.geminiApiKey context
    , Gemini.requestGenerationConfig = storyGenerationConfig
    }
  pure $ case answered of
    Left transportFailure -> Left (describeHttpException transportFailure)
    Right (Left failure) -> Left (Gemini.describeFailureWithoutPayload failure)
    Right (Right response) -> Right (Gemini.responseText response)

run :: Context.AppContext -> IO ()
run context = do
  logMessage "▶️  six-word-story"
  today <- todayPacificDay
  githubToken <- lookupEnvText "GITHUB_TOKEN"
  outcome <- advance
    logMessage
    (fetchGuesses context githubToken)
    (askGemini context)
    (randomRIO (0, maxBound))
    (Context.vaultDirectory context)
    today
  case outcome of
    Completed -> logMessage "✅ six-word-story"
    Incomplete problems -> failTask ("six-word-story incomplete — " <> T.intercalate "; " (NonEmpty.toList problems))
