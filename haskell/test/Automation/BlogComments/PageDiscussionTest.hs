module Automation.BlogComments.PageDiscussionTest (tests) where

import qualified Data.ByteString.Lazy as LBS
import Data.Functor.Identity (Identity, runIdentity)
import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import Data.Time (UTCTime (..), addUTCTime, fromGregorian, secondsToDiffTime)
import Data.Time.Format.ISO8601 (iso8601Show)
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (assertBool, testCase, (@?=))
import Test.Tasty.QuickCheck (Positive (..), testProperty, (===))

import Automation.BlogComments.GraphQL (GqlAuthor (..), GqlCandidate (..), GqlComment (..), GqlThread (..))
import Automation.BlogComments.PageDiscussion
import Automation.BlogComments.Pagination (Cursor (..), Page (..))
import qualified Automation.BlogComments.Search as Search
import Automation.TestGenerators (testRelativePath)

gqlComment :: Maybe Text -> Text -> Text -> GqlComment
gqlComment login said timestamp = GqlComment
  { body = said
  , author = GqlAuthor <$> login
  , createdAt = timestamp
  }

thread :: Text -> GqlComment -> [GqlComment] -> GqlThread
thread identifier opening repliesToIt = GqlThread
  { threadId = identifier
  , openingComment = opening
  , threadReplies = Page repliesToIt Nothing
  }

hour :: Integer -> UTCTime
hour hours = UTCTime (fromGregorian 2026 12 3) (secondsToDiffTime (hours * 3600))

pathname :: Text
pathname = "reflections/2026-12-03"

candidate :: Text -> Text -> GqlCandidate
candidate = GqlCandidate

onePage :: [item] -> Maybe Cursor -> Identity (Either Failure (Page item))
onePage pageItems = const (pure (Right (Page pageItems Nothing)))

noMoreReplies :: Text -> Cursor -> Identity (Either Failure (Page GqlComment))
noMoreReplies commentId cursor = pure (Left (NodeVanished (commentId <> " " <> unCursor cursor)))

gatherFrom :: [GqlCandidate] -> (Text -> Maybe Cursor -> Identity (Either Failure (Page GqlThread))) -> Either Failure PageDiscussion
gatherFrom found commentsPage =
  runIdentity (gather (pure (Right found)) commentsPage noMoreReplies (testRelativePath pathname))

singleDiscussion :: [GqlThread] -> Either Failure PageDiscussion
singleDiscussion threads = gatherFrom [candidate "D1" pathname] (\discussionId -> if discussionId == "D1" then onePage threads else onePage [])

chunksOf :: Int -> [item] -> [[item]]
chunksOf size = \case
  [] -> []
  remaining -> take size remaining : chunksOf size (drop size remaining)

pagedBy :: Int -> [item] -> Maybe Cursor -> Identity (Either Failure (Page item))
pagedBy size everything cursor =
  let chunks = chunksOf size everything
      index = maybe 0 (read . T.unpack . unCursor) cursor
      next = if index + 1 < length chunks then Just (Cursor (T.pack (show (index + 1)))) else Nothing
  in pure (Right (Page (concat (take 1 (drop index chunks))) next))

minuteComment :: Int -> GqlComment
minuteComment minute =
  gqlComment (Just ("reader" <> T.pack (show minute))) "guess"
    (asIso (addUTCTime (fromIntegral (minute * 60)) (hour 12)))

asIso :: UTCTime -> Text
asIso = T.pack . iso8601Show

payload :: Text -> LBS.ByteString
payload = LBS.fromStrict . TE.encodeUtf8

tests :: TestTree
tests = testGroup "BlogComments.PageDiscussion"
  [ testCase "the search query names the repository and the page" $
      searchQueryFor (testRelativePath pathname)
        @?= "repo:bagrounds/obsidian-github-publisher-sync in:title \"reflections/2026-12-03\""

  , testGroup "gather"
      [ testCase "no search results means no discussion yet" $
          gatherFrom [] (const (onePage [])) @?= Right NoDiscussionYet

      , testCase "a discussion for a different page is not this page's discussion" $
          gatherFrom [candidate "D9" "reflections/2026-12-03-extra"] (const (onePage [thread "C1" (gqlComment (Just "alice") "hi" "2026-12-03T15:00:00Z") []]))
            @?= Right NoDiscussionYet

      , testCase "the exact page is chosen even when a fuzzy match comes first" $
          gatherFrom
            [candidate "D9" "chickie-loo/reflections/2026-12-03", candidate "D1" pathname]
            (\discussionId -> onePage [thread "C1" (gqlComment (Just discussionId) "hi" "2026-12-03T15:00:00Z") []])
            @?= Right (Discussion [Comment (Just "D1") "hi" (hour 15)])

      , testCase "surrounding slashes in the discussion title are ignored" $
          gatherFrom [candidate "D1" "/reflections/2026-12-03/"] (const (onePage [])) @?= Right (Discussion [])

      , testCase "replies count as comments, and everything is ordered by time" $
          singleDiscussion
            [ thread "C2" (gqlComment (Just "bob") "second" "2026-12-03T16:00:00Z") [gqlComment (Just "carol") "fourth" "2026-12-03T18:00:00Z"]
            , thread "C1" (gqlComment (Just "alice") "first" "2026-12-03T15:00:00Z") [gqlComment (Just "dave") "third" "2026-12-03T17:00:00Z"]
            ]
            @?= Right (Discussion
                  [ Comment (Just "alice") "first" (hour 15)
                  , Comment (Just "bob") "second" (hour 16)
                  , Comment (Just "dave") "third" (hour 17)
                  , Comment (Just "carol") "fourth" (hour 18)
                  ])

      , testCase "a deleted account leaves the comment without an author" $
          singleDiscussion [thread "C1" (gqlComment Nothing "orphaned" "2026-12-03T15:00:00Z") []]
            @?= Right (Discussion [Comment Nothing "orphaned" (hour 15)])

      , testProperty "every comment on every page is gathered, however many there are" $ \(Positive size) (Positive howMany) ->
          let everyone = fmap minuteComment [1 .. howMany]
              threads = zipWith (\index opening -> thread (T.pack (show (index :: Int))) opening []) [1 ..] everyone
          in fmap (\case Discussion found -> length found; NoDiscussionYet -> 0)
              (runIdentity (gather (pure (Right [candidate "D1" pathname])) (const (pagedBy size threads)) noMoreReplies (testRelativePath pathname)))
              === Right howMany

      , testProperty "replies beyond the first page are fetched from where the first page ended" $ \(Positive size) (Positive howMany) ->
          let everyReply = fmap minuteComment [1 .. howMany]
              firstChunk = take size everyReply
              opening = gqlComment (Just "alice") "Moby Dick?" "2026-12-03T11:00:00Z"
              firstRepliesPage = Page firstChunk (if howMany > size then Just (Cursor "1") else Nothing)
              laterReplies commentId cursor =
                if commentId == "C1" then pagedBy size everyReply (Just cursor) else pure (Left (NodeVanished commentId))
              threads = [GqlThread { threadId = "C1", openingComment = opening, threadReplies = firstRepliesPage }]
          in fmap (\case Discussion found -> fmap (\(Comment commenter _ _) -> commenter) found; NoDiscussionYet -> [])
              (runIdentity (gather (pure (Right [candidate "D1" pathname])) (const (onePage threads)) laterReplies (testRelativePath pathname)))
              === Right (Just "alice" : fmap (Just . ("reader" <>) . T.pack . show) [1 .. howMany])

      , testCase "a failing comments page is a failure, not a partial list" $
          gatherFrom [candidate "D1" pathname]
            (\_ cursor -> pure (maybe (Right (Page [thread "C1" (gqlComment (Just "alice") "hi" "2026-12-03T15:00:00Z") []] (Just (Cursor "2")))) (const (Left (Unreachable "timeout"))) cursor))
            @?= Left (Unreachable "timeout")

      , testCase "a failing replies page is a failure, not a partial list" $
          gatherFrom [candidate "D1" pathname]
            (const (onePage [GqlThread "C1" (gqlComment (Just "alice") "hi" "2026-12-03T15:00:00Z") (Page [] (Just (Cursor "r2")))]))
            @?= Left (NodeVanished "C1 r2")

      , testCase "a search failure is a failure" $
          runIdentity (gather (pure (Left (SearchFailed (Search.UnexpectedStatus 502)))) (const (onePage [])) noMoreReplies (testRelativePath pathname))
            @?= Left (SearchFailed (Search.UnexpectedStatus 502))

      , testCase "a malformed timestamp is a failure, not an empty discussion" $
          singleDiscussion [thread "C1" (gqlComment (Just "alice") "hi" "yesterday") []]
            @?= Left (MalformedTimestamp "yesterday")

      , testCase "a cursor that never advances is a failure, not an endless loop" $
          gatherFrom [candidate "D1" pathname] (\_ _ -> pure (Right (Page [] (Just (Cursor "same")))))
            @?= Left (PagingStalled (Cursor "same"))
      ]

  , testGroup "queries"
      [ testCase "the candidate search asks for ids and titles" $
          assertBool "id and title" (T.isInfixOf "... on Discussion { id, title }" candidatesQuery)
      , testCase "the comments query pages through comments and their first replies" $
          assertBool "comments paging" $
            T.isInfixOf "comments(first: 100, after: $cursor) { pageInfo { hasNextPage, endCursor }, nodes { id, body, author { login }, createdAt, replies(first: 100) { pageInfo { hasNextPage, endCursor }, nodes { body, author { login }, createdAt } } } }" commentsQuery
      , testCase "the replies query pages through one comment's replies" $
          assertBool "replies paging" $
            T.isInfixOf "... on DiscussionComment { replies(first: 100, after: $cursor) { pageInfo { hasNextPage, endCursor }, nodes { body, author { login }, createdAt } } }" repliesQuery
      , testCase "braces stay balanced in every query" $
          fmap (\query -> T.count "{" query - T.count "}" query) [candidatesQuery, commentsQuery, repliesQuery]
            @?= [0, 0, 0]
      ]

  , testGroup "decoding"
      [ testCase "candidates decode with their ids and titles" $
          decodeCandidates 200 (payload "{\"data\":{\"search\":{\"nodes\":[{\"id\":\"D1\",\"title\":\"reflections/2026-12-03\"}]}}}")
            @?= Right [candidate "D1" pathname]
      , testCase "a comments page decodes threads, replies, and the next cursor" $
          decodeCommentsPage "D1" 200 (payload (T.concat
            [ "{\"data\":{\"node\":{\"comments\":{\"pageInfo\":{\"hasNextPage\":true,\"endCursor\":\"abc\"},\"nodes\":["
            , "{\"id\":\"C1\",\"body\":\"Moby Dick?\",\"author\":{\"login\":\"alice\"},\"createdAt\":\"2026-12-03T15:00:00Z\","
            , "\"replies\":{\"pageInfo\":{\"hasNextPage\":false,\"endCursor\":\"r1\"},\"nodes\":[{\"body\":\"Jaws\",\"author\":null,\"createdAt\":\"2026-12-03T16:00:00Z\"}]}}"
            , "]}}}}"
            ]))
            @?= Right (Page
                  [ thread "C1" (gqlComment (Just "alice") "Moby Dick?" "2026-12-03T15:00:00Z") [gqlComment Nothing "Jaws" "2026-12-03T16:00:00Z"] ]
                  (Just (Cursor "abc")))
      , testCase "a replies page decodes its replies" $
          decodeRepliesPage "C1" 200 (payload "{\"data\":{\"node\":{\"replies\":{\"pageInfo\":{\"hasNextPage\":false,\"endCursor\":null},\"nodes\":[]}}}}")
            @?= Right (Page [] Nothing)
      , testCase "a node that no longer exists is a failure" $
          decodeRepliesPage "C1" 200 (payload "{\"data\":{\"node\":null}}") @?= Left (NodeVanished "C1")
      , testCase "GraphQL errors are a failure" $
          decodeCommentsPage "D1" 200 (payload "{\"errors\":[{\"message\":\"rate limited\"}]}")
            @?= Left (SearchFailed (Search.GraphQlErrors ["rate limited"]))
      , testCase "a non-200 status is a failure" $
          decodeCandidates 502 (payload "Bad Gateway") @?= Left (SearchFailed (Search.UnexpectedStatus 502))
      ]

  , testCase "failures are described for the logs" $
      fmap describeFailure
        [ Unreachable "ConnectionTimeout"
        , SearchFailed (Search.UnexpectedStatus 502)
        , MalformedTimestamp "yesterday"
        , NodeVanished "C1"
        , PagingStalled (Cursor "abc")
        ]
        @?= [ "GitHub could not be reached: ConnectionTimeout"
            , "GitHub GraphQL answered HTTP 502"
            , "comment timestamp is not ISO 8601: yesterday"
            , "the discussion or comment C1 disappeared while its comments were being read"
            , "GitHub returned the same page cursor twice (abc)"
            ]
  ]
