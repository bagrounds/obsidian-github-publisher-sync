module Automation.BlogComments.SearchTest (tests) where

import qualified Data.ByteString.Lazy as LBS
import Data.Text (Text)
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (assertBool, testCase, (@?=))

import qualified Automation.BlogComments.GraphQL as Gql
import Automation.BlogComments.Search

payload :: Text -> LBS.ByteString
payload = LBS.fromStrict . TE.encodeUtf8

discussionWithReplies :: Text
discussionWithReplies = T.concat
  [ "{\"data\":{\"search\":{\"nodes\":[{\"title\":\"reflections/2026-12-03\",\"comments\":{\"nodes\":["
  , "{\"body\":\"Moby Dick?\",\"author\":{\"login\":\"alice\"},\"createdAt\":\"2026-12-03T15:00:00Z\","
  , "\"replies\":{\"nodes\":[{\"body\":\"I say Jaws\",\"author\":null,\"createdAt\":\"2026-12-03T16:00:00Z\"}]}}"
  , "]}}]}}}"
  ]

tests :: TestTree
tests = testGroup "BlogComments.Search"
  [ testGroup "buildQuery"
      [ testCase "asks for the requested numbers of discussions and comments" $
          assertBool "limits present" $
            let query = buildQuery 10 100 WithoutReplies
            in T.isInfixOf "first: 10" query && T.isInfixOf "comments(first: 100)" query
      , testCase "leaves replies out unless asked" $
          assertBool "no replies" $ not (T.isInfixOf "replies" (buildQuery 10 100 WithoutReplies))
      , testCase "asks for replies with the same fields as comments" $
          assertBool "replies selection" $
            T.isInfixOf "replies(first: 50) { nodes { body, author { login }, createdAt } }" (buildQuery 10 100 (WithReplies 50))
      , testCase "braces stay balanced with and without replies" $
          fmap (\query -> T.count "{" query - T.count "}" query) [buildQuery 1 1 WithoutReplies, buildQuery 1 1 (WithReplies 1)]
            @?= [0, 0]
      ]

  , testGroup "decodeResponse"
      [ testCase "decodes discussions, comments, and replies" $
          fmap (fmap (\discussion -> (Gql.title discussion, fmap (\comment -> (Gql.body comment, fmap Gql.body (Gql.replies comment))) (Gql.nodes (Gql.comments discussion)))))
            (decodeResponse 200 (payload discussionWithReplies))
            @?= Right [("reflections/2026-12-03", [("Moby Dick?", ["I say Jaws"])])]
      , testCase "a comment without a replies field has no replies" $
          fmap (concatMap (fmap Gql.replies . Gql.nodes . Gql.comments))
            (decodeResponse 200 (payload "{\"data\":{\"search\":{\"nodes\":[{\"title\":\"t\",\"comments\":{\"nodes\":[{\"body\":\"b\",\"author\":{\"login\":\"a\"},\"createdAt\":\"2026-12-03T15:00:00Z\"}]}}]}}}"))
            @?= Right [[]]
      , testCase "an empty search result is not a failure" $
          decodeResponse 200 (payload "{\"data\":{\"search\":{\"nodes\":[]}}}") @?= Right []
      , testCase "a non-200 status is a failure" $
          decodeResponse 502 (payload "Bad Gateway") @?= Left (UnexpectedStatus 502)
      , testCase "GraphQL errors are a failure even with status 200" $
          decodeResponse 200 (payload "{\"errors\":[{\"message\":\"rate limited\"}]}") @?= Left (GraphQlErrors ["rate limited"])
      , testCase "an undecodable body is a failure" $
          either (\case UndecodableResponse _ -> True; _ -> False) (const False) (decodeResponse 200 (payload "<html>")) @?= True
      ]

  , testGroup "describeFailure"
      [ testCase "names the HTTP status" $
          describeFailure (UnexpectedStatus 502) @?= "GitHub GraphQL answered HTTP 502"
      , testCase "lists GraphQL error messages" $
          describeFailure (GraphQlErrors ["one", "two"]) @?= "GitHub GraphQL reported errors: one; two"
      ]
  ]
