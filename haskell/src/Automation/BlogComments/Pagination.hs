module Automation.BlogComments.Pagination
  ( Cursor (..)
  , Page (..)
  , Failure (..)
  , collectPages
  , continuePages
  ) where

import Data.Text (Text)

newtype Cursor = Cursor { unCursor :: Text }
  deriving (Show, Eq)

data Page item = Page
  { items      :: [item]
  , nextCursor :: Maybe Cursor
  } deriving (Show, Eq)

data Failure failure
  = PageFailed failure
  | CursorDidNotAdvance Cursor
  deriving (Show, Eq)

collectPages
  :: Monad m
  => (Maybe Cursor -> m (Either failure (Page item)))
  -> m (Either (Failure failure) [item])
collectPages fetchPage =
  fetchPage Nothing >>= either (pure . Left . PageFailed) (continuePages (fetchPage . Just))

continuePages
  :: Monad m
  => (Cursor -> m (Either failure (Page item)))
  -> Page item
  -> m (Either (Failure failure) [item])
continuePages fetchPageAfter page =
  maybe
    (pure (Right (items page)))
    (fmap (fmap (items page <>)) . followCursor fetchPageAfter)
    (nextCursor page)

followCursor
  :: Monad m
  => (Cursor -> m (Either failure (Page item)))
  -> Cursor
  -> m (Either (Failure failure) [item])
followCursor fetchPageAfter cursor =
  fetchPageAfter cursor >>= either
    (pure . Left . PageFailed)
    (\page ->
      if nextCursor page == Just cursor
        then pure (Left (CursorDidNotAdvance cursor))
        else continuePages fetchPageAfter page)
