module Automation.BlogComments.Search
  ( Failure (..)
  , describeFailure
  , discussionRepository
  , buildQuery
  , decodeEnvelope
  , decodeResponse
  , post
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

import Automation.BlogComments.GraphQL (GqlDiscussion, GqlSearchData)
import qualified Automation.BlogComments.GraphQL as Gql
import Automation.Json (FromValue, Value, (.=), eitherDecode, encode, object)
import Automation.Secret (Secret (..))

data Failure
  = UnexpectedStatus Int
  | UndecodableResponse Text
  | GraphQlErrors [Text]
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

buildQuery :: Int -> Int -> Text
buildQuery maxDiscussions maxComments =
  "query($searchQuery: String!) { search(type: DISCUSSION, query: $searchQuery, first: "
    <> T.pack (show maxDiscussions)
    <> ") { nodes { ... on Discussion { title, comments(first: "
    <> T.pack (show maxComments)
    <> ") { nodes { " <> commentFields <> " } } } } } }"

decodeEnvelope :: FromValue payload => Int -> LBS.ByteString -> Either Failure (Maybe payload)
decodeEnvelope 200 body =
  case eitherDecode body of
    Left reason -> Left (UndecodableResponse (T.pack reason))
    Right graphqlResponse ->
      maybe
        (Right (Gql.responseData graphqlResponse))
        (Left . GraphQlErrors . fmap Gql.message)
        (Gql.errors graphqlResponse)
decodeEnvelope status _ = Left (UnexpectedStatus status)

decodeResponse :: Int -> LBS.ByteString -> Either Failure [GqlDiscussion]
decodeResponse status body =
  maybe [] (Gql.searchNodes . Gql.search) <$> (decodeEnvelope status body :: Either Failure (Maybe GqlSearchData))

post :: Manager -> Secret -> Text -> Value -> IO (Int, LBS.ByteString)
post manager token query variables = do
  initialRequest <- parseRequest graphqlEndpoint
  let payload = encode $ object
        [ "query" .= query
        , "variables" .= variables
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
  pure (statusCode (responseStatus response), responseBody response)

searchDiscussions :: Manager -> Secret -> Text -> Int -> Int -> IO (Either Failure [GqlDiscussion])
searchDiscussions manager token searchQuery maxDiscussions maxComments =
  uncurry decodeResponse
    <$> post manager token (buildQuery maxDiscussions maxComments) (object [ "searchQuery" .= searchQuery ])
