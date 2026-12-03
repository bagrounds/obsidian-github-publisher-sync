module Automation.BlogComments.PageDiscussionTest (tests) where

import Data.Text (Text)
import Data.Time (UTCTime (..), fromGregorian, secondsToDiffTime)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (testCase, (@?=))

import Automation.BlogComments.GraphQL (GqlAuthor (..), GqlComment (..), GqlCommentsNode (..), GqlDiscussion (..))
import Automation.BlogComments.PageDiscussion
import qualified Automation.BlogComments.Search as Search
import Automation.TestGenerators (testRelativePath)

fullyFetched :: [GqlComment] -> GqlCommentsNode
fullyFetched fetched = GqlCommentsNode { nodes = fetched, totalCount = Just (length fetched) }

gqlComment :: Maybe Text -> Text -> Text -> [GqlComment] -> GqlComment
gqlComment login said timestamp repliesToIt = GqlComment
  { body = said
  , author = GqlAuthor <$> login
  , createdAt = timestamp
  , replies = Just (fullyFetched repliesToIt)
  }

discussion :: Text -> [GqlComment] -> GqlDiscussion
discussion titled topLevel = GqlDiscussion { title = titled, comments = fullyFetched topLevel }

hour :: Integer -> UTCTime
hour hours = UTCTime (fromGregorian 2026 12 3) (secondsToDiffTime (hours * 3600))

select :: [GqlDiscussion] -> Either Failure PageDiscussion
select = selectPageDiscussion (testRelativePath "reflections/2026-12-03")

tests :: TestTree
tests = testGroup "BlogComments.PageDiscussion"
  [ testCase "the search query names the repository and the page" $
      searchQueryFor (testRelativePath "reflections/2026-12-03")
        @?= "repo:bagrounds/obsidian-github-publisher-sync in:title \"reflections/2026-12-03\""

  , testCase "no search results means no discussion yet" $
      select [] @?= Right NoDiscussionYet

  , testCase "a discussion for a different page is not this page's discussion" $
      select [discussion "reflections/2026-12-03-extra" [gqlComment (Just "alice") "hi" "2026-12-03T15:00:00Z" []]]
        @?= Right NoDiscussionYet

  , testCase "the exact page is chosen even when a fuzzy match comes first" $
      select
        [ discussion "chickie-loo/reflections/2026-12-03" [gqlComment (Just "mallory") "wrong page" "2026-12-03T15:00:00Z" []]
        , discussion "reflections/2026-12-03" [gqlComment (Just "alice") "right page" "2026-12-03T15:00:00Z" []]
        ]
        @?= Right (Discussion [Comment (Just "alice") "right page" (hour 15)])

  , testCase "surrounding slashes in the discussion title are ignored" $
      select [discussion "/reflections/2026-12-03/" []] @?= Right (Discussion [])

  , testCase "a discussion without comments is found and empty" $
      select [discussion "reflections/2026-12-03" []] @?= Right (Discussion [])

  , testCase "replies count as comments, and everything is ordered by time" $
      select
        [ discussion "reflections/2026-12-03"
            [ gqlComment (Just "bob") "second" "2026-12-03T16:00:00Z" [gqlComment (Just "carol") "fourth" "2026-12-03T18:00:00Z" []]
            , gqlComment (Just "alice") "first" "2026-12-03T15:00:00Z" [gqlComment (Just "dave") "third" "2026-12-03T17:00:00Z" []]
            ]
        ]
        @?= Right (Discussion
              [ Comment (Just "alice") "first" (hour 15)
              , Comment (Just "bob") "second" (hour 16)
              , Comment (Just "dave") "third" (hour 17)
              , Comment (Just "carol") "fourth" (hour 18)
              ])

  , testCase "a deleted account leaves the comment without an author" $
      select [discussion "reflections/2026-12-03" [gqlComment Nothing "orphaned" "2026-12-03T15:00:00Z" []]]
        @?= Right (Discussion [Comment Nothing "orphaned" (hour 15)])

  , testCase "more comments than were fetched is a failure, not a partial list" $
      select
        [ GqlDiscussion
            { title = "reflections/2026-12-03"
            , comments = GqlCommentsNode { nodes = [gqlComment (Just "alice") "hi" "2026-12-03T15:00:00Z" []], totalCount = Just 150 }
            }
        ]
        @?= Left MoreCommentsThanFetched

  , testCase "more replies than were fetched is a failure, not a partial list" $
      select
        [ discussion "reflections/2026-12-03"
            [ (gqlComment (Just "alice") "hi" "2026-12-03T15:00:00Z" [])
                { replies = Just GqlCommentsNode { nodes = [], totalCount = Just 60 } }
            ]
        ]
        @?= Left MoreCommentsThanFetched

  , testCase "comments without counts or replies are taken as complete" $
      select
        [ GqlDiscussion
            { title = "reflections/2026-12-03"
            , comments = GqlCommentsNode
                { nodes = [(gqlComment (Just "alice") "hi" "2026-12-03T15:00:00Z" []) { replies = Nothing }]
                , totalCount = Nothing
                }
            }
        ]
        @?= Right (Discussion [Comment (Just "alice") "hi" (hour 15)])

  , testCase "a malformed timestamp is a failure, not an empty discussion" $
      select [discussion "reflections/2026-12-03" [gqlComment (Just "alice") "hi" "yesterday" []]]
        @?= Left (MalformedTimestamp "yesterday")

  , testCase "failures are described for the logs" $
      fmap describeFailure [Unreachable "ConnectionTimeout", SearchFailed (Search.UnexpectedStatus 502), MalformedTimestamp "yesterday"]
        @?= [ "GitHub could not be reached: ConnectionTimeout"
            , "GitHub GraphQL answered HTTP 502"
            , "comment timestamp is not ISO 8601: yesterday"
            ]
  ]
