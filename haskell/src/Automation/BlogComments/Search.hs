module Automation.BlogComments.Search
  ( Failure (..)
  , Replies (..)
  , describeFailure
  , discussionRepository
  , buildQuery
  , decodeResponse
  , searchDiscussions
  ) where

import qualified Data.ByteString.Lazy as LBS
import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import Network.HTTP.Client
  ( Manager
  , Request (..)
  , RequestBody (..)
  , httpLbs
  , parseRequest
  , responseBody
  , responseStatus
  )
import Network.HTTP.Types.Status (statusCode)

import Automation.BlogComments.GraphQL (GqlDiscussion, GqlResponse)
import qualified Automation.BlogComments.GraphQL as Gql
import Automation.Json ((.=), eitherDecode, encode, object)
import Automation.Secret (Secret (..))

data Failure
  = UnexpectedStatus Int
  | UndecodableResponse Text
  | GraphQlErrors [Text]
  deriving (Show, Eq)

data Replies
  = WithoutReplies
  | WithReplies Int
  deriving (Show, Eq)

describeFailure :: Failure -> Text
describeFailure = \case
  UnexpectedStatus status -> "GitHub GraphQL answered HTTP " <> T.pack (show status)
  UndecodableResponse reason -> "GitHub GraphQL response could not be decoded: " <> reason
  GraphQlErrors messages -> "GitHub GraphQL reported errors: " <> T.intercalate "; " messages

discussionRepository :: Text
discussionRepository = "bagrounds/obsidian-github-publisher-sync"

graphqlEndpoint :: String
graphqlEndpoint = "https://api.github.com/graphql"

commentFields :: Text
commentFields = "body, author { login }, createdAt"

buildQuery :: Int -> Int -> Replies -> Text
buildQuery maxDiscussions maxComments replies =
  "query($searchQuery: String!) { search(type: DISCUSSION, query: $searchQuery, first: "
    <> T.pack (show maxDiscussions)
    <> ") { nodes { ... on Discussion { title, comments(first: "
    <> T.pack (show maxComments)
    <> ") { " <> commentsSelection replies <> " } } } } }"

commentsSelection :: Replies -> Text
commentsSelection = \case
  WithoutReplies -> "nodes { " <> commentFields <> " }"
  WithReplies maxReplies ->
    "totalCount, nodes { " <> commentFields
      <> ", replies(first: " <> T.pack (show maxReplies) <> ") { totalCount, nodes { " <> commentFields <> " } } }"

decodeResponse :: Int -> LBS.ByteString -> Either Failure [GqlDiscussion]
decodeResponse 200 payload =
  case eitherDecode payload of
    Left reason -> Left (UndecodableResponse (T.pack reason))
    Right graphqlResponse ->
      case Gql.errors (graphqlResponse :: GqlResponse) of
        Just reported -> Left (GraphQlErrors (fmap Gql.message reported))
        Nothing -> Right (maybe [] (Gql.searchNodes . Gql.search) (Gql.responseData graphqlResponse))
decodeResponse status _ = Left (UnexpectedStatus status)

searchDiscussions :: Manager -> Secret -> Text -> Int -> Int -> Replies -> IO (Either Failure [GqlDiscussion])
searchDiscussions manager token searchQuery maxDiscussions maxComments replies = do
  initialRequest <- parseRequest graphqlEndpoint
  let payload = encode $ object
        [ "query" .= buildQuery maxDiscussions maxComments replies
        , "variables" .= object [ "searchQuery" .= searchQuery ]
        ]
      httpRequest = initialRequest
        { method = "POST"
        , requestBody = RequestBodyLBS payload
        , requestHeaders =
            [ ("Authorization", "Bearer " <> TE.encodeUtf8 (unSecret token))
            , ("Content-Type", "application/json")
            , ("User-Agent", "obsidian-github-publisher-sync")
            ]
        }
  response <- httpLbs httpRequest manager
  pure (decodeResponse (statusCode (responseStatus response)) (responseBody response))
