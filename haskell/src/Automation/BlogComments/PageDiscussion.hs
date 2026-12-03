module Automation.BlogComments.PageDiscussion
  ( Comment (..)
  , PageDiscussion (..)
  , Failure (..)
  , describeFailure
  , searchQueryFor
  , selectPageDiscussion
  , fetch
  ) where

import Control.Exception (try)
import Data.Bifunctor (first)
import Data.List (find, sortOn)
import Data.Text (Text)
import qualified Data.Text as T
import Data.Time (UTCTime)
import Data.Time.Format.ISO8601 (iso8601ParseM)
import Network.HTTP.Client (Manager)

import Automation.BlogComments.GraphQL (GqlComment, GqlCommentsNode, GqlDiscussion)
import Automation.HttpFailure (describeHttpException)
import qualified Automation.BlogComments.GraphQL as Gql
import qualified Automation.BlogComments.Search as Search
import Automation.RelativePath (RelativePath, unRelativePath)
import Automation.Secret (Secret)

data Comment = Comment
  { author    :: Maybe Text
  , body      :: Text
  , createdAt :: UTCTime
  } deriving (Show, Eq)

data PageDiscussion
  = NoDiscussionYet
  | Discussion [Comment]
  deriving (Show, Eq)

data Failure
  = Unreachable Text
  | SearchFailed Search.Failure
  | MalformedTimestamp Text
  | MoreCommentsThanFetched
  deriving (Show, Eq)

describeFailure :: Failure -> Text
describeFailure = \case
  Unreachable reason -> "GitHub could not be reached: " <> reason
  SearchFailed failure -> Search.describeFailure failure
  MalformedTimestamp timestamp -> "comment timestamp is not ISO 8601: " <> timestamp
  MoreCommentsThanFetched ->
    "the discussion holds more comments or replies than one request fetches ("
      <> T.pack (show maxComments) <> " comments, " <> T.pack (show maxRepliesPerComment) <> " replies each)"

maxCandidateDiscussions :: Int
maxCandidateDiscussions = 10

maxComments :: Int
maxComments = 100

maxRepliesPerComment :: Int
maxRepliesPerComment = 50

searchQueryFor :: RelativePath -> Text
searchQueryFor pathname =
  "repo:" <> Search.discussionRepository <> " in:title \"" <> unRelativePath pathname <> "\""

withoutSurroundingSlashes :: Text -> Text
withoutSurroundingSlashes = T.dropAround (== '/')

isDiscussionFor :: RelativePath -> GqlDiscussion -> Bool
isDiscussionFor pathname discussion =
  withoutSurroundingSlashes (Gql.title discussion) == withoutSurroundingSlashes (unRelativePath pathname)

repliesTo :: GqlComment -> [GqlComment]
repliesTo = maybe [] Gql.nodes . Gql.replies

withReplies :: GqlComment -> [GqlComment]
withReplies comment = comment : repliesTo comment

holdsMoreThanFetched :: GqlCommentsNode -> Bool
holdsMoreThanFetched connection =
  maybe False (> length (Gql.nodes connection)) (Gql.totalCount connection)

isCutShort :: GqlCommentsNode -> Bool
isCutShort topLevel =
  holdsMoreThanFetched topLevel
    || any (maybe False holdsMoreThanFetched . Gql.replies) (Gql.nodes topLevel)

commentsOf :: GqlDiscussion -> Either Failure [Comment]
commentsOf discussion
  | isCutShort (Gql.comments discussion) = Left MoreCommentsThanFetched
  | otherwise =
      fmap (sortOn createdAt) . traverse toComment . concatMap withReplies . Gql.nodes $ Gql.comments discussion

toComment :: GqlComment -> Either Failure Comment
toComment comment =
  maybe
    (Left (MalformedTimestamp (Gql.createdAt comment)))
    (\postedAt -> Right Comment
      { author = Gql.login <$> Gql.author comment
      , body = Gql.body comment
      , createdAt = postedAt
      })
    (iso8601ParseM (T.unpack (Gql.createdAt comment)))

selectPageDiscussion :: RelativePath -> [GqlDiscussion] -> Either Failure PageDiscussion
selectPageDiscussion pathname discussions =
  maybe
    (Right NoDiscussionYet)
    (fmap Discussion . commentsOf)
    (find (isDiscussionFor pathname) discussions)

fetch :: Manager -> Secret -> RelativePath -> IO (Either Failure PageDiscussion)
fetch manager token pathname = do
  outcome <- try (Search.searchDiscussions manager token (searchQueryFor pathname) maxCandidateDiscussions maxComments (Search.WithReplies maxRepliesPerComment))
  pure $ case outcome of
    Left transportFailure -> Left (Unreachable (describeHttpException transportFailure))
    Right searched -> first SearchFailed searched >>= selectPageDiscussion pathname
