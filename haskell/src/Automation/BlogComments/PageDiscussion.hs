module Automation.BlogComments.PageDiscussion
  ( Comment (..)
  , PageDiscussion (..)
  , Failure (..)
  , describeFailure
  , searchQueryFor
  , candidatesQuery
  , commentsQuery
  , repliesQuery
  , decodeCandidates
  , decodeCommentsPage
  , decodeRepliesPage
  , gather
  , fetch
  ) where

import Control.Exception (try)
import Data.Bifunctor (first)
import qualified Data.ByteString.Lazy as LBS
import Data.List (find, sortOn)
import Data.Text (Text)
import qualified Data.Text as T
import Data.Time (UTCTime)
import Data.Time.Format.ISO8601 (iso8601ParseM)
import Network.HTTP.Client (Manager)

import Automation.BlogComments.GraphQL (GqlCandidate, GqlComment, GqlThread)
import qualified Automation.BlogComments.GraphQL as Gql
import Automation.BlogComments.Pagination (Cursor (..), Page)
import qualified Automation.BlogComments.Pagination as Pagination
import qualified Automation.BlogComments.Search as Search
import Automation.HttpFailure (describeHttpException)
import Automation.Json (FromValue, Value, (.=), object)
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
  | NodeVanished Text
  | PagingStalled Cursor
  deriving (Show, Eq)

describeFailure :: Failure -> Text
describeFailure = \case
  Unreachable reason -> "GitHub could not be reached: " <> reason
  SearchFailed failure -> Search.describeFailure failure
  MalformedTimestamp timestamp -> "comment timestamp is not ISO 8601: " <> timestamp
  NodeVanished nodeId -> "the discussion or comment " <> nodeId <> " disappeared while its comments were being read"
  PagingStalled (Cursor cursor) -> "GitHub returned the same page cursor twice (" <> cursor <> ")"

maxCandidateDiscussions :: Int
maxCandidateDiscussions = 10

pageSize :: Int
pageSize = 100

searchQueryFor :: RelativePath -> Text
searchQueryFor pathname =
  "repo:" <> Search.discussionRepository <> " in:title \"" <> unRelativePath pathname <> "\""

commentFields :: Text
commentFields = "body, author { login }, createdAt"

pageInfoFields :: Text
pageInfoFields = "pageInfo { hasNextPage, endCursor }"

repliesSelection :: Text -> Text
repliesSelection arguments =
  "replies(" <> arguments <> ") { " <> pageInfoFields <> ", nodes { " <> commentFields <> " } }"

firstPage :: Text
firstPage = "first: " <> T.pack (show pageSize)

candidatesQuery :: Text
candidatesQuery =
  "query($searchQuery: String!) { search(type: DISCUSSION, query: $searchQuery, first: "
    <> T.pack (show maxCandidateDiscussions)
    <> ") { nodes { ... on Discussion { id, title } } } }"

commentsQuery :: Text
commentsQuery =
  "query($id: ID!, $cursor: String) { node(id: $id) { ... on Discussion { comments("
    <> firstPage <> ", after: $cursor) { " <> pageInfoFields <> ", nodes { id, " <> commentFields <> ", "
    <> repliesSelection firstPage <> " } } } } }"

repliesQuery :: Text
repliesQuery =
  "query($id: ID!, $cursor: String) { node(id: $id) { ... on DiscussionComment { "
    <> repliesSelection (firstPage <> ", after: $cursor") <> " } } }"

decodeCandidates :: Int -> LBS.ByteString -> Either Failure [GqlCandidate]
decodeCandidates status responseBody =
  maybe [] Gql.candidates <$> first SearchFailed (Search.decodeEnvelope status responseBody)

decodeNode :: FromValue node => Text -> Int -> LBS.ByteString -> Either Failure node
decodeNode nodeId status responseBody =
  first SearchFailed (Search.decodeEnvelope status responseBody)
    >>= maybe (Left (NodeVanished nodeId)) Right . (>>= Gql.node)

decodeCommentsPage :: Text -> Int -> LBS.ByteString -> Either Failure (Page GqlThread)
decodeCommentsPage discussionId status responseBody =
  Gql.discussionComments <$> decodeNode discussionId status responseBody

decodeRepliesPage :: Text -> Int -> LBS.ByteString -> Either Failure (Page GqlComment)
decodeRepliesPage commentId status responseBody =
  Gql.commentReplies <$> decodeNode commentId status responseBody

withoutSurroundingSlashes :: Text -> Text
withoutSurroundingSlashes = T.dropAround (== '/')

isDiscussionFor :: RelativePath -> GqlCandidate -> Bool
isDiscussionFor pathname candidate =
  withoutSurroundingSlashes (Gql.candidateTitle candidate) == withoutSurroundingSlashes (unRelativePath pathname)

fromPaginationFailure :: Pagination.Failure Failure -> Failure
fromPaginationFailure = \case
  Pagination.PageFailed failure -> failure
  Pagination.CursorDidNotAdvance cursor -> PagingStalled cursor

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

threadComments
  :: Monad m
  => (Text -> Cursor -> m (Either Failure (Page GqlComment)))
  -> GqlThread
  -> m (Either Failure [GqlComment])
threadComments repliesPage thread =
  either (Left . fromPaginationFailure) (Right . (Gql.openingComment thread :))
    <$> Pagination.continuePages (repliesPage (Gql.threadId thread)) (Gql.threadReplies thread)

discussionComments
  :: Monad m
  => (Text -> Maybe Cursor -> m (Either Failure (Page GqlThread)))
  -> (Text -> Cursor -> m (Either Failure (Page GqlComment)))
  -> GqlCandidate
  -> m (Either Failure [Comment])
discussionComments commentsPage repliesPage candidate = do
  threads <- first fromPaginationFailure <$> Pagination.collectPages (commentsPage (Gql.candidateId candidate))
  either
    (pure . Left)
    (fmap (\gathered -> fmap (sortOn createdAt) (traverse toComment . concat =<< sequence gathered)) . traverse (threadComments repliesPage))
    threads

gather
  :: Monad m
  => m (Either Failure [GqlCandidate])
  -> (Text -> Maybe Cursor -> m (Either Failure (Page GqlThread)))
  -> (Text -> Cursor -> m (Either Failure (Page GqlComment)))
  -> RelativePath
  -> m (Either Failure PageDiscussion)
gather findCandidates commentsPage repliesPage pathname =
  findCandidates >>= either
    (pure . Left)
    (maybe
      (pure (Right NoDiscussionYet))
      (fmap (fmap Discussion) . discussionComments commentsPage repliesPage)
      . find (isDiscussionFor pathname))

ask :: Manager -> Secret -> Text -> Value -> (Int -> LBS.ByteString -> Either Failure answer) -> IO (Either Failure answer)
ask manager token query variables decode = do
  outcome <- try (Search.post manager token query variables)
  pure $ either (Left . Unreachable . describeHttpException) (uncurry decode) outcome

pageVariables :: Text -> Maybe Cursor -> Value
pageVariables nodeId cursor = object [ "id" .= nodeId, "cursor" .= fmap unCursor cursor ]

fetch :: Manager -> Secret -> RelativePath -> IO (Either Failure PageDiscussion)
fetch manager token pathname =
  gather
    (ask manager token candidatesQuery (object [ "searchQuery" .= searchQueryFor pathname ]) decodeCandidates)
    (\discussionId cursor -> ask manager token commentsQuery (pageVariables discussionId cursor) (decodeCommentsPage discussionId))
    (\commentId cursor -> ask manager token repliesQuery (pageVariables commentId (Just cursor)) (decodeRepliesPage commentId))
    pathname
