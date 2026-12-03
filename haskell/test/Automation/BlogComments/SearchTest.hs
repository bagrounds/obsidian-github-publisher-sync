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

tests :: TestTree
tests = testGroup "BlogComments.Search"
  [ testGroup "buildQuery"
      [ testCase "asks for the requested numbers of discussions and comments" $
          assertBool "limits present" $
            let query = buildQuery 10 100
            in T.isInfixOf "first: 10" query && T.isInfixOf "comments(first: 100)" query
      , testCase "the query is exactly the one the blog series have always sent" $
          buildQuery 50 50
            @?= "query($searchQuery: String!) { search(type: DISCUSSION, query: $searchQuery, first: 50) { nodes { ... on Discussion { title, comments(first: 50) { nodes { body, author { login }, createdAt } } } } } }"
      ]

  , testGroup "decodeResponse"
      [ testCase "decodes discussions and their comments" $
          fmap (fmap (\discussion -> (Gql.title discussion, fmap Gql.body (Gql.nodes (Gql.comments discussion)))))
            (decodeResponse 200 (payload "{\"data\":{\"search\":{\"nodes\":[{\"title\":\"t\",\"comments\":{\"nodes\":[{\"body\":\"b\",\"author\":{\"login\":\"a\"},\"createdAt\":\"2026-12-03T15:00:00Z\"}]}}]}}}"))
            @?= Right [("t", ["b"])]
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
