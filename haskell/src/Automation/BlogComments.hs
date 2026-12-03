{-# LANGUAGE OverloadedStrings #-}

module Automation.BlogComments
  ( BlogComment (..)
  , fetchGiscusComments
  , fetchAllSeriesComments
  ) where

import Automation.BlogComments.GraphQL
  ( GqlComment
  , GqlDiscussion
  )
import qualified Automation.BlogComments.GraphQL as Gql
import qualified Automation.BlogComments.Search as Search
import Automation.Secret (Secret (..))
import Data.List (sortOn)
import Data.Ord (Down (..))
import Data.Text (Text)
import qualified Data.Text as T
import Network.HTTP.Client (Manager)
import System.Environment (lookupEnv)

data BlogComment = BlogComment
  { author     :: Text
  , body       :: Text
  , createdAt  :: Text
  , isPriority :: Bool
  } deriving (Show, Eq)

toComment :: Maybe Text -> GqlComment -> BlogComment
toComment priorityUser graphqlComment = BlogComment
  { author     = maybe "unknown" Gql.login (Gql.author graphqlComment)
  , body       = Gql.body graphqlComment
  , createdAt  = Gql.createdAt graphqlComment
  , isPriority = case priorityUser of
      Just pu -> maybe False (\author -> Gql.login author == pu) (Gql.author graphqlComment)
      Nothing -> False
  }

searchDiscussions :: Manager -> Text -> Text -> Int -> Int -> IO [GqlDiscussion]
searchDiscussions manager token searchQuery maxResults maxComments = do
  searched <- Search.searchDiscussions manager (Secret token) searchQuery maxResults maxComments Search.WithoutReplies
  case searched of
    Right discussions -> pure discussions
    Left failure -> do
      putStrLn $ T.unpack (Search.describeFailure failure)
      pure []

fetchGiscusComments :: Manager -> Text -> Maybe Text -> IO [BlogComment]
fetchGiscusComments manager pathname priorityUser = do
  mToken <- lookupEnv "GITHUB_TOKEN"
  case mToken of
    Nothing -> do
      putStrLn "skip_giscus: no GITHUB_TOKEN"
      pure []
    Just token -> do
      let searchQuery = "repo:" <> Search.discussionRepository <> " in:title \"" <> pathname <> "\""
      discussions <- searchDiscussions manager (T.pack token) searchQuery 1 100
      pure $ case discussions of
        []    -> []
        (d:_) -> fmap (toComment priorityUser) (Gql.nodes $ Gql.comments d)

fetchAllSeriesComments :: Manager -> Text -> Maybe Text -> IO [BlogComment]
fetchAllSeriesComments manager seriesId priorityUser = do
  mToken <- lookupEnv "GITHUB_TOKEN"
  case mToken of
    Nothing -> do
      putStrLn "skip_giscus: no GITHUB_TOKEN"
      pure []
    Just token -> do
      let searchQuery = "repo:" <> Search.discussionRepository <> " in:title \"" <> seriesId <> "/\""
      discussions <- searchDiscussions manager (T.pack token) searchQuery 50 50
      let allComments = concatMap (fmap (toComment priorityUser) . Gql.nodes . Gql.comments) discussions
      pure $ sortOn (Down . createdAt) allComments
