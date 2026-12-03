{-# LANGUAGE OverloadedStrings #-}

module Automation.BlogComments.GraphQL
  ( GqlAuthor (..)
  , GqlComment (..)
  , GqlCommentsNode (..)
  , GqlDiscussion (..)
  , GqlSearchNodes (..)
  , GqlSearchData (..)
  , GqlError (..)
  , GqlResponse (..)
  , GqlCandidate (..)
  , GqlThread (..)
  , GqlDiscussionNode (..)
  , GqlCommentNode (..)
  , GqlNodeData (..)
  , GqlCandidateSearch (..)
  , pageFrom
  ) where

import Automation.Json
  ( FromValue (..)
  , Value
  , (.:)
  , (.:?)
  , withObject
  )
import Data.Text (Text)

import Automation.BlogComments.Pagination (Cursor (..), Page (..))

newtype GqlAuthor = GqlAuthor
  { login :: Text
  } deriving (Show, Eq)

instance FromValue GqlAuthor where
  fromValue = withObject "GqlAuthor" $ \value ->
    GqlAuthor <$> value .: "login"

data GqlComment = GqlComment
  { body      :: Text
  , author    :: Maybe GqlAuthor
  , createdAt :: Text
  } deriving (Show, Eq)

instance FromValue GqlComment where
  fromValue = withObject "GqlComment" $ \value ->
    GqlComment
      <$> value .: "body"
      <*> value .:? "author"
      <*> value .: "createdAt"

newtype GqlCommentsNode = GqlCommentsNode
  { nodes :: [GqlComment]
  } deriving (Show, Eq)

instance FromValue GqlCommentsNode where
  fromValue = withObject "GqlCommentsNode" $ \value ->
    GqlCommentsNode <$> value .: "nodes"

data GqlDiscussion = GqlDiscussion
  { title    :: Text
  , comments :: GqlCommentsNode
  } deriving (Show, Eq)

instance FromValue GqlDiscussion where
  fromValue = withObject "GqlDiscussion" $ \value ->
    GqlDiscussion
      <$> value .: "title"
      <*> value .: "comments"

newtype GqlSearchNodes = GqlSearchNodes
  { searchNodes :: [GqlDiscussion]
  } deriving (Show, Eq)

instance FromValue GqlSearchNodes where
  fromValue = withObject "GqlSearchNodes" $ \value ->
    GqlSearchNodes <$> value .: "nodes"

newtype GqlSearchData = GqlSearchData
  { search :: GqlSearchNodes
  } deriving (Show, Eq)

instance FromValue GqlSearchData where
  fromValue = withObject "GqlSearchData" $ \value ->
    GqlSearchData <$> value .: "search"

newtype GqlError = GqlError
  { message :: Text
  } deriving (Show, Eq)

instance FromValue GqlError where
  fromValue = withObject "GqlError" $ \value ->
    GqlError <$> value .: "message"

data GqlResponse payload = GqlResponse
  { responseData :: Maybe payload
  , errors       :: Maybe [GqlError]
  } deriving (Show, Eq)

instance FromValue payload => FromValue (GqlResponse payload) where
  fromValue = withObject "GqlResponse" $ \value ->
    GqlResponse
      <$> value .:? "data"
      <*> value .:? "errors"

pageFrom :: FromValue item => Value -> Either String (Page item)
pageFrom = withObject "Page" $ \value -> do
  pageInfo <- value .: "pageInfo"
  hasNextPage <- withObject "PageInfo" (.: "hasNextPage") pageInfo
  endCursor <- withObject "PageInfo" (.:? "endCursor") pageInfo
  pageItems <- value .: "nodes"
  pure Page
    { items = pageItems
    , nextCursor = if hasNextPage then Cursor <$> endCursor else Nothing
    }

data GqlCandidate = GqlCandidate
  { candidateId    :: Text
  , candidateTitle :: Text
  } deriving (Show, Eq)

instance FromValue GqlCandidate where
  fromValue = withObject "GqlCandidate" $ \value ->
    GqlCandidate
      <$> value .: "id"
      <*> value .: "title"

newtype GqlCandidateSearch = GqlCandidateSearch
  { candidates :: [GqlCandidate]
  } deriving (Show, Eq)

instance FromValue GqlCandidateSearch where
  fromValue = withObject "GqlCandidateSearch" $ \value ->
    value .: "search" >>= withObject "GqlCandidateSearchNodes" (fmap GqlCandidateSearch . (.: "nodes"))

data GqlThread = GqlThread
  { threadId      :: Text
  , openingComment :: GqlComment
  , threadReplies :: Page GqlComment
  } deriving (Show, Eq)

instance FromValue GqlThread where
  fromValue whole = flip (withObject "GqlThread") whole $ \value ->
    GqlThread
      <$> value .: "id"
      <*> fromValue whole
      <*> (value .: "replies" >>= pageFrom)

newtype GqlDiscussionNode = GqlDiscussionNode
  { discussionComments :: Page GqlThread
  } deriving (Show, Eq)

instance FromValue GqlDiscussionNode where
  fromValue = withObject "GqlDiscussionNode" $ \value ->
    GqlDiscussionNode <$> (value .: "comments" >>= pageFrom)

newtype GqlCommentNode = GqlCommentNode
  { commentReplies :: Page GqlComment
  } deriving (Show, Eq)

instance FromValue GqlCommentNode where
  fromValue = withObject "GqlCommentNode" $ \value ->
    GqlCommentNode <$> (value .: "replies" >>= pageFrom)

newtype GqlNodeData node = GqlNodeData
  { node :: Maybe node
  } deriving (Show, Eq)

instance FromValue node => FromValue (GqlNodeData node) where
  fromValue = withObject "GqlNodeData" $ \value ->
    GqlNodeData <$> value .:? "node"
