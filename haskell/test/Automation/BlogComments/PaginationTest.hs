module Automation.BlogComments.PaginationTest (tests) where

import Data.Bifunctor (first)
import Data.Functor.Identity (runIdentity)
import qualified Data.Text as T
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (testCase, (@?=))
import Test.Tasty.QuickCheck (Positive (..), testProperty, (===))

import Automation.BlogComments.Pagination

chunksOf :: Int -> [item] -> [[item]]
chunksOf size = \case
  [] -> []
  remaining -> take size remaining : chunksOf size (drop size remaining)

cursorFor :: Int -> Cursor
cursorFor index = Cursor ("page-" <> T.pack (show index))

indexOf :: Cursor -> Int
indexOf (Cursor cursor) = read (T.unpack (T.drop (T.length "page-") cursor))

pagesOf :: Int -> [item] -> [Page item]
pagesOf size everything =
  let chunks = case chunksOf size everything of
        [] -> [[]]
        nonEmpty -> nonEmpty
      lastIndex = length chunks - 1
  in zipWith
      (\index chunk -> Page chunk (if index < lastIndex then Just (cursorFor (index + 1)) else Nothing))
      [0 ..]
      chunks

servePages :: [Page item] -> Maybe Cursor -> ([Maybe Cursor], Either String (Page item))
servePages pages cursor = ([cursor], Right (pages !! maybe 0 indexOf cursor))

firstOf :: [Page item] -> Page item
firstOf = foldr const (Page [] Nothing)

tests :: TestTree
tests = testGroup "BlogComments.Pagination"
  [ testProperty "collecting every page returns every item in order" $ \(Positive size) everything ->
      snd (collectPages (servePages (pagesOf size (everything :: [Int])))) === Right everything

  , testProperty "each page is requested exactly once" $ \(Positive size) everything ->
      let pages = pagesOf size (everything :: [Int])
      in length (fst (collectPages (servePages pages))) === length pages

  , testProperty "continuing from a first page in hand fetches only the rest" $ \(Positive size) everything ->
      let pages = pagesOf size (everything :: [Int])
      in first length
          (continuePages (servePages pages . Just) (firstOf pages))
          === (length pages - 1, Right everything)

  , testCase "a failing page fails the whole collection" $
      runIdentity
        (collectPages (pure . maybe (Right (Page [1 :: Int] (Just (Cursor "next")))) (const (Left "rate limited"))))
        @?= Left (PageFailed ("rate limited" :: String))

  , testCase "a cursor that does not advance stops instead of looping forever" $
      runIdentity
        (collectPages (\_ -> pure (Right (Page [1 :: Int] (Just (Cursor "stuck"))) :: Either String (Page Int))))
        @?= Left (CursorDidNotAdvance (Cursor "stuck"))
  ]
