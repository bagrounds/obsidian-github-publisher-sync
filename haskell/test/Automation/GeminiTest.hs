module Automation.GeminiTest (tests) where

import Data.List (isInfixOf)
import Data.List.NonEmpty (NonEmpty ((:|)))
import qualified Data.List.NonEmpty as NE
import qualified Data.Text as T
import qualified Data.Text.Encoding as TE
import qualified Data.ByteString.Lazy as LBS
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (testCase, (@?=), assertBool)
import Test.Tasty.QuickCheck (testProperty)
import qualified Test.QuickCheck as QC

import Automation.Json (Value (Object, Array, String, Number, Bool), encode)
import qualified Automation.Gemini as Gemini
import Automation.Url (mkUrl)

describePayloadTests :: TestTree
describePayloadTests = testGroup "describePayload"
  [ testCase "logged payloads are shown in full" $
      Gemini.describePayload Gemini.LogPayloads "{\"prompt\":\"Book: Moby-Dick\"}" @?= "{\"prompt\":\"Book: Moby-Dick\"}"
  , testCase "withheld payloads show only their size" $
      Gemini.describePayload Gemini.WithholdPayloads "{\"prompt\":\"Book: Moby-Dick\"}" @?= "[withheld — 28 bytes]"
  , testCase "a failure is described without the API's free-text message" $
      fmap Gemini.describeFailureWithoutPayload
        [ Gemini.HttpError 400 Gemini.InvalidArgument "Invalid value: Book: Moby-Dick by Herman Melville"
        , Gemini.HttpError 500 (Gemini.UnknownStatus "raw body quoting Moby-Dick") "raw body quoting Moby-Dick"
        , Gemini.JsonParseError
        , Gemini.ExtractionError "no candidates in response"
        , Gemini.AllModelsFailed Gemini.Gemini25Flash (Gemini.HttpError 429 Gemini.ResourceExhausted "quota for Moby-Dick")
        ]
        @?= [ "HTTP 400 InvalidArgument"
            , "HTTP 500 UnknownStatus"
            , "the response was not JSON"
            , "no text could be extracted: no candidates in response"
            , "gemini-2.5-flash: HTTP 429 ResourceExhausted"
            ]
  , testProperty "a withheld payload never leaks its content" $
      QC.forAll (QC.listOf1 (QC.elements ['A' .. 'Z'])) $ \secret ->
        not (T.isInfixOf (T.pack secret) (Gemini.describePayload Gemini.WithholdPayloads (LBS.fromStrict (TE.encodeUtf8 (T.pack secret)))))
  ]

tests :: TestTree
tests = testGroup "Gemini"
  [ modelTests
  , describePayloadTests
  , apiStatusTests
  , errorConstructorTests
  , showErrorTests
  , isRateLimitErrorTests
  , isQuotaExhaustedErrorTests
  , parseErrorBodyTests
  , parseResponseTextTests
  , extractTextTests
  , extractNonThoughtTextTests
  , overrideModelChainTests
  , supportsSystemInstructionTests
  , buildRequestBodyTests
  , extractGroundingSourcesTests
  , formatGroundingSourcesTests
  , propertyTests
  ]

modelTests :: TestTree
modelTests = testGroup "Model"
  [ testCase "modelToText Gemma3" $
      Gemini.modelToText Gemini.Gemma3 @?= "gemma-3-27b-it"

  , testCase "modelToText Gemma4" $
      Gemini.modelToText Gemini.Gemma4 @?= "gemma-4-31b-it"

  , testCase "modelToText Gemma4MixtureOfExperts" $
      Gemini.modelToText Gemini.Gemma4MixtureOfExperts @?= "gemma-4-26b-a4b-it"

  , testCase "modelToText Gemini31FlashLite" $
      Gemini.modelToText Gemini.Gemini31FlashLite @?= "gemini-3.1-flash-lite-preview"

  , testCase "modelToText Gemini3Flash" $
      Gemini.modelToText Gemini.Gemini3Flash @?= "gemini-3-flash-preview"

  , testCase "modelToText Gemini25Flash" $
      Gemini.modelToText Gemini.Gemini25Flash @?= "gemini-2.5-flash"

  , testCase "modelToText Gemini25FlashLite" $
      Gemini.modelToText Gemini.Gemini25FlashLite @?= "gemini-2.5-flash-lite"

  , testCase "modelToText Gemini20Flash" $
      Gemini.modelToText Gemini.Gemini20Flash @?= "gemini-2.0-flash"

  , testCase "modelToText Gemini31FlashImage" $
      Gemini.modelToText Gemini.Gemini31FlashImage @?= "gemini-3.1-flash-image-preview"

  , testCase "modelToText Custom" $
      Gemini.modelToText (Gemini.Custom "my-custom-model") @?= "my-custom-model"

  , testCase "modelFromText round-trips known models" $
      mapM_ (\model -> Gemini.modelFromText (Gemini.modelToText model) @?= model) Gemini.knownModels

  , testCase "modelFromText unknown text returns Custom" $
      Gemini.modelFromText "totally-new-model" @?= Gemini.Custom "totally-new-model"

  , testCase "all known models are distinct" $
      let texts = fmap Gemini.modelToText Gemini.knownModels
      in assertBool "all model texts should be unique"
           (length texts == length (nub texts))

  , testCase "defaultModel is Gemma3" $
      Gemini.defaultModel @?= Gemini.Gemma3

  , testCase "defaultQuestionModel is Gemini31FlashLite" $
      Gemini.defaultQuestionModel @?= Gemini.Gemini31FlashLite

  , testCase "gemini3Flash is Gemini3Flash" $
      Gemini.gemini3Flash @?= Gemini.Gemini3Flash

  , testCase "flashFallback is Gemini25Flash" $
      Gemini.flashFallback @?= Gemini.Gemini25Flash

  , testCase "modelFallback returns Just for Gemini31FlashLite" $
      Gemini.modelFallback Gemini.Gemini31FlashLite @?= Just Gemini.Gemini25Flash

  , testCase "modelFallback returns Nothing for Gemma3" $
      Gemini.modelFallback Gemini.Gemma3 @?= Nothing
  ]
  where
    nub = foldl (\acc x -> if x `elem` acc then acc else acc <> [x]) []

apiStatusTests :: TestTree
apiStatusTests = testGroup "ApiStatus"
  [ testCase "RESOURCE_EXHAUSTED parses to ResourceExhausted" $
      Gemini.parseApiStatus "RESOURCE_EXHAUSTED" @?= Gemini.ResourceExhausted

  , testCase "INVALID_ARGUMENT parses to InvalidArgument" $
      Gemini.parseApiStatus "INVALID_ARGUMENT" @?= Gemini.InvalidArgument

  , testCase "PERMISSION_DENIED parses to PermissionDenied" $
      Gemini.parseApiStatus "PERMISSION_DENIED" @?= Gemini.PermissionDenied

  , testCase "NOT_FOUND parses to NotFound" $
      Gemini.parseApiStatus "NOT_FOUND" @?= Gemini.NotFound

  , testCase "INTERNAL parses to InternalError" $
      Gemini.parseApiStatus "INTERNAL" @?= Gemini.InternalError

  , testCase "UNAVAILABLE parses to Unavailable" $
      Gemini.parseApiStatus "UNAVAILABLE" @?= Gemini.Unavailable

  , testCase "DEADLINE_EXCEEDED parses to DeadlineExceeded" $
      Gemini.parseApiStatus "DEADLINE_EXCEEDED" @?= Gemini.DeadlineExceeded

  , testCase "UNAUTHENTICATED parses to Unauthenticated" $
      Gemini.parseApiStatus "UNAUTHENTICATED" @?= Gemini.Unauthenticated

  , testCase "FAILED_PRECONDITION parses to FailedPrecondition" $
      Gemini.parseApiStatus "FAILED_PRECONDITION" @?= Gemini.FailedPrecondition

  , testCase "unknown status preserves original text" $
      Gemini.parseApiStatus "SOMETHING_NEW" @?= Gemini.UnknownStatus "SOMETHING_NEW"
  ]

errorConstructorTests :: TestTree
errorConstructorTests = testGroup "Error constructors"
  [ testCase "JsonParseError equality" $
      Gemini.JsonParseError @?= Gemini.JsonParseError

  , testCase "ExtractionError equality" $
      Gemini.ExtractionError "no text" @?= Gemini.ExtractionError "no text"

  , testCase "ExtractionError inequality" $
      assertBool "different details should differ"
        (Gemini.ExtractionError "no text" /= Gemini.ExtractionError "no parts")

  , testCase "HttpError with ApiStatus equality" $
      Gemini.HttpError 429 Gemini.ResourceExhausted "rate limited"
        @?= Gemini.HttpError 429 Gemini.ResourceExhausted "rate limited"

  , testCase "HttpError inequality on status" $
      assertBool "different statuses should differ"
        (Gemini.HttpError 429 Gemini.ResourceExhausted "body"
          /= Gemini.HttpError 500 Gemini.InternalError "body")

  , testCase "HttpError inequality on ApiStatus" $
      assertBool "different API statuses should differ"
        (Gemini.HttpError 429 Gemini.ResourceExhausted "body"
          /= Gemini.HttpError 429 (Gemini.UnknownStatus "OTHER") "body")

  , testCase "AllModelsFailed equality" $
      Gemini.AllModelsFailed Gemini.Gemma3 Gemini.JsonParseError
        @?= Gemini.AllModelsFailed Gemini.Gemma3 Gemini.JsonParseError

  , testCase "AllModelsFailed nested" $
      let inner = Gemini.HttpError 500 Gemini.InternalError "server error"
          outer = Gemini.AllModelsFailed Gemini.Gemini25Flash inner
      in outer @?= Gemini.AllModelsFailed Gemini.Gemini25Flash
           (Gemini.HttpError 500 Gemini.InternalError "server error")
  ]

showErrorTests :: TestTree
showErrorTests = testGroup "Show"
  [ testCase "Show JsonParseError is non-empty" $
      assertBool "Show should produce non-empty string"
        (not (null (show Gemini.JsonParseError)))

  , testCase "Show nested AllModelsFailed contains model constructor" $
      let failure = Gemini.AllModelsFailed Gemini.Gemma3 (Gemini.ExtractionError "detail")
      in assertBool "Show should contain model constructor"
           ("Gemma3" `isInfixOf` show failure)

  , testCase "Show HttpError contains ApiStatus constructor" $
      let failure = Gemini.HttpError 429 Gemini.ResourceExhausted "message"
      in assertBool "Show should contain ResourceExhausted"
           ("ResourceExhausted" `isInfixOf` show failure)

  , testCase "Show HttpError contains status code" $
      let failure = Gemini.HttpError 429 Gemini.ResourceExhausted "message"
      in assertBool "Show should contain status code"
           ("429" `isInfixOf` show failure)

  , testCase "Show HttpError contains message" $
      let failure = Gemini.HttpError 429 Gemini.ResourceExhausted "rate limit exceeded"
      in assertBool "Show should contain message"
           ("rate limit exceeded" `isInfixOf` show failure)
  ]

isRateLimitErrorTests :: TestTree
isRateLimitErrorTests = testGroup "isRateLimitError"
  [ testCase "HttpError with ResourceExhausted is rate limit" $
      Gemini.isRateLimitError (Gemini.HttpError 429 Gemini.ResourceExhausted "Too Many Requests")
        @?= True

  , testCase "HttpError 403 with ResourceExhausted is rate limit" $
      Gemini.isRateLimitError (Gemini.HttpError 403 Gemini.ResourceExhausted "quota exceeded")
        @?= True

  , testCase "HttpError 500 with InternalError is not rate limit" $
      Gemini.isRateLimitError (Gemini.HttpError 500 Gemini.InternalError "Internal Server Error")
        @?= False

  , testCase "HttpError 429 with UnknownStatus is not rate limit" $
      Gemini.isRateLimitError (Gemini.HttpError 429 (Gemini.UnknownStatus "WEIRD") "body")
        @?= False

  , testCase "JsonParseError is not rate limit" $
      Gemini.isRateLimitError Gemini.JsonParseError
        @?= False

  , testCase "ExtractionError is not rate limit" $
      Gemini.isRateLimitError (Gemini.ExtractionError "no text")
        @?= False

  , testCase "AllModelsFailed wrapping ResourceExhausted is rate limit" $
      Gemini.isRateLimitError
        (Gemini.AllModelsFailed Gemini.Gemma3 (Gemini.HttpError 429 Gemini.ResourceExhausted "limit"))
        @?= True

  , testCase "AllModelsFailed wrapping non-rate-limit is not rate limit" $
      Gemini.isRateLimitError (Gemini.AllModelsFailed Gemini.Gemma3 Gemini.JsonParseError)
        @?= False
  ]

isQuotaExhaustedErrorTests :: TestTree
isQuotaExhaustedErrorTests = testGroup "isQuotaExhaustedError"
  [ testCase "ResourceExhausted with daily message is quota exhausted" $
      Gemini.isQuotaExhaustedError
        (Gemini.HttpError 429 Gemini.ResourceExhausted "Quota exceeded: daily limit reached")
        @?= True

  , testCase "ResourceExhausted with per day message is quota exhausted" $
      Gemini.isQuotaExhaustedError
        (Gemini.HttpError 429 Gemini.ResourceExhausted "per day quota exceeded")
        @?= True

  , testCase "ResourceExhausted with PerDay message is quota exhausted" $
      Gemini.isQuotaExhaustedError
        (Gemini.HttpError 429 Gemini.ResourceExhausted "GenerateContent PerDay limit exceeded")
        @?= True

  , testCase "ResourceExhausted without daily indicator is not quota exhausted" $
      Gemini.isQuotaExhaustedError
        (Gemini.HttpError 429 Gemini.ResourceExhausted "rate limit exceeded")
        @?= False

  , testCase "InternalError is not quota exhausted" $
      Gemini.isQuotaExhaustedError (Gemini.HttpError 500 Gemini.InternalError "server error")
        @?= False

  , testCase "JsonParseError is not quota exhausted" $
      Gemini.isQuotaExhaustedError Gemini.JsonParseError
        @?= False

  , testCase "AllModelsFailed wrapping quota exhausted is quota exhausted" $
      Gemini.isQuotaExhaustedError
        (Gemini.AllModelsFailed Gemini.Gemma3
          (Gemini.HttpError 429 Gemini.ResourceExhausted "daily quota exceeded"))
        @?= True
  ]

parseErrorBodyTests :: TestTree
parseErrorBodyTests = testGroup "parseErrorBody"
  [ testCase "parses structured Gemini error JSON" $
      let body = "{\"error\":{\"code\":429,\"status\":\"RESOURCE_EXHAUSTED\",\"message\":\"Rate limit exceeded\"}}"
          (status, message) = Gemini.parseErrorBody body
      in do
        status @?= Gemini.ResourceExhausted
        message @?= "Rate limit exceeded"

  , testCase "parses INVALID_ARGUMENT error" $
      let body = "{\"error\":{\"code\":400,\"status\":\"INVALID_ARGUMENT\",\"message\":\"Bad request\"}}"
          (status, message) = Gemini.parseErrorBody body
      in do
        status @?= Gemini.InvalidArgument
        message @?= "Bad request"

  , testCase "falls back to UnknownStatus for non-JSON" $
      let (status, _) = Gemini.parseErrorBody "not json"
      in case status of
        Gemini.UnknownStatus _ -> pure ()
        other -> assertBool ("expected UnknownStatus, got " <> show other) False

  , testCase "falls back to UnknownStatus for missing error field" $
      let (status, _) = Gemini.parseErrorBody "{\"other\":\"value\"}"
      in case status of
        Gemini.UnknownStatus _ -> pure ()
        other -> assertBool ("expected UnknownStatus, got " <> show other) False

  , testCase "falls back to UnknownStatus for missing status field" $
      let (status, _) = Gemini.parseErrorBody "{\"error\":{\"code\":500,\"message\":\"oops\"}}"
      in case status of
        Gemini.UnknownStatus _ -> pure ()
        other -> assertBool ("expected UnknownStatus, got " <> show other) False

  , testCase "extracts message when status is missing" $
      let (_, message) = Gemini.parseErrorBody "{\"error\":{\"code\":500,\"message\":\"server broke\"}}"
      in message @?= "server broke"
  ]

parseResponseTextTests :: TestTree
parseResponseTextTests = testGroup "parseResponseText"
  [ testCase "invalid JSON returns JsonParseError" $
      Gemini.parseResponseText "not json"
        @?= Left Gemini.JsonParseError

  , testCase "empty string returns JsonParseError" $
      Gemini.parseResponseText ""
        @?= Left Gemini.JsonParseError

  , testCase "valid response extracts text" $
      let json = "{\"candidates\":[{\"content\":{\"parts\":[{\"text\":\"hello world\"}]}}]}"
      in Gemini.parseResponseText json
        @?= Right "hello world"

  , testCase "missing candidates returns ExtractionError" $
      Gemini.parseResponseText "{\"other\":\"value\"}"
        @?= Left (Gemini.ExtractionError "no candidates in response")

  , testCase "empty candidates array returns ExtractionError" $
      Gemini.parseResponseText "{\"candidates\":[]}"
        @?= Left (Gemini.ExtractionError "no candidates in response")
  ]

extractTextTests :: TestTree
extractTextTests = testGroup "extractText"
  [ testCase "non-object returns ExtractionError" $
      Gemini.extractText (String "not an object")
        @?= Left (Gemini.ExtractionError "response is not an object")

  , testCase "number returns ExtractionError" $
      Gemini.extractText (Number 42)
        @?= Left (Gemini.ExtractionError "response is not an object")

  , testCase "object without candidates returns ExtractionError" $
      Gemini.extractText (Object [("other", String "val")])
        @?= Left (Gemini.ExtractionError "no candidates in response")

  , testCase "candidates with non-object content returns ExtractionError" $
      let val = Object [("candidates", Array [Object [("content", String "not obj")]])]
      in Gemini.extractText val
        @?= Left (Gemini.ExtractionError "content is not an object")

  , testCase "content with no parts returns ExtractionError" $
      let val = Object [("candidates", Array [Object [("content", Object [("other", String "x")])]])]
      in Gemini.extractText val
        @?= Left (Gemini.ExtractionError "no parts in content")

  , testCase "parts with no text returns ExtractionError" $
      let val = Object [("candidates", Array [Object [("content", Object [("parts", Array [Object [("image", String "data")]])])]])]
      in Gemini.extractText val
        @?= Left (Gemini.ExtractionError "no text in part")

  , testCase "valid structure extracts text" $
      let val = Object
            [ ("candidates", Array
                [ Object
                    [ ("content", Object
                        [ ("parts", Array
                            [ Object [("text", String "extracted")] ]
                          )
                        ]
                      )
                    ]
                ]
              )
            ]
      in Gemini.extractText val
        @?= Right "extracted"
  ]

extractNonThoughtTextTests :: TestTree
extractNonThoughtTextTests = testGroup "extractNonThoughtText"
  [ testCase "empty parts returns ExtractionError" $
      Gemini.extractNonThoughtText []
        @?= Left (Gemini.ExtractionError "no text in part")

  , testCase "single non-thought text part returns text" $
      Gemini.extractNonThoughtText [Object [("text", String "hello")]]
        @?= Right "hello"

  , testCase "skips thought parts and returns non-thought text" $
      Gemini.extractNonThoughtText
        [ Object [("text", String "thinking out loud..."), ("thought", Bool True)]
        , Object [("text", String "final answer")]
        ]
        @?= Right "final answer"

  , testCase "multiple thought parts followed by output" $
      Gemini.extractNonThoughtText
        [ Object [("text", String "step 1 reasoning"), ("thought", Bool True)]
        , Object [("text", String "step 2 reasoning"), ("thought", Bool True)]
        , Object [("text", String "the actual fiction")]
        ]
        @?= Right "the actual fiction"

  , testCase "returns ExtractionError when all parts are thoughts (no final output)" $
      Gemini.extractNonThoughtText
        [ Object [("text", String "only thinking"), ("thought", Bool True)]
        ]
        @?= Left (Gemini.ExtractionError "no final output — model returned only thinking parts")

  , testCase "returns ExtractionError when multiple thought-only parts (truncated budget)" $
      Gemini.extractNonThoughtText
        [ Object [("text", String "step 1 reasoning"), ("thought", Bool True)]
        , Object [("text", String "step 2 reasoning"), ("thought", Bool True)]
        ]
        @?= Left (Gemini.ExtractionError "no final output — model returned only thinking parts")

  , testCase "non-text parts are ignored" $
      Gemini.extractNonThoughtText
        [ Object [("image", String "data")]
        , Object [("text", String "the text")]
        ]
        @?= Right "the text"

  , testCase "thought false is treated as non-thought" $
      Gemini.extractNonThoughtText
        [ Object [("text", String "thinking"), ("thought", Bool True)]
        , Object [("text", String "output"), ("thought", Bool False)]
        ]
        @?= Right "output"

  , testCase "extractText skips thought parts in full response structure" $
      let val = Object
            [ ("candidates", Array
                [ Object
                    [ ("content", Object
                        [ ("parts", Array
                            [ Object [("text", String "internal reasoning"), ("thought", Bool True)]
                            , Object [("text", String "final output")]
                            ]
                          )
                        ]
                      )
                    ]
                ]
              )
            ]
      in Gemini.extractText val
        @?= Right "final output"
  ]

overrideModelChainTests :: TestTree
overrideModelChainTests = testGroup "overrideModelChain"
  [ testCase "Nothing returns default chain unchanged" $
      let defaultChain = Gemini.Gemini25Flash :| [Gemini.Gemini25FlashLite]
      in Gemini.overrideModelChain Nothing defaultChain @?= defaultChain

  , testCase "empty string returns default chain" $
      let defaultChain = Gemini.Gemini25Flash :| [Gemini.Gemini25FlashLite]
      in Gemini.overrideModelChain (Just "") defaultChain @?= defaultChain

  , testCase "whitespace-only string returns default chain" $
      let defaultChain = Gemini.Gemini25Flash :| [Gemini.Gemini25FlashLite]
      in Gemini.overrideModelChain (Just "   ") defaultChain @?= defaultChain

  , testCase "known model override prepends and deduplicates" $
      let defaultChain = Gemini.Gemini25Flash :| [Gemini.Gemini25FlashLite, Gemini.Gemini20Flash]
          result = Gemini.overrideModelChain (Just "gemini-2.5-flash-lite") defaultChain
      in do
        NE.head result @?= Gemini.Gemini25FlashLite
        NE.toList result @?= [Gemini.Gemini25FlashLite, Gemini.Gemini25Flash, Gemini.Gemini20Flash]

  , testCase "custom model override prepends to chain" $
      let defaultChain = Gemini.Gemini25Flash :| [Gemini.Gemini25FlashLite]
          result = Gemini.overrideModelChain (Just "custom-model-v1") defaultChain
      in do
        NE.head result @?= Gemini.Custom "custom-model-v1"
        NE.length result @?= 3

  , testCase "override with leading/trailing whitespace is trimmed" $
      let defaultChain = Gemini.Gemini25Flash :| [Gemini.Gemini25FlashLite]
          result = Gemini.overrideModelChain (Just "  gemini-2.0-flash  ") defaultChain
      in NE.head result @?= Gemini.Gemini20Flash

  , testCase "override matching first element keeps chain length" $
      let defaultChain = Gemini.Gemini25Flash :| [Gemini.Gemini25FlashLite, Gemini.Gemini20Flash]
          result = Gemini.overrideModelChain (Just "gemini-2.5-flash") defaultChain
      in NE.toList result @?= [Gemini.Gemini25Flash, Gemini.Gemini25FlashLite, Gemini.Gemini20Flash]

  , testCase "override removes all duplicates" $
      let defaultChain = Gemini.Gemini25Flash :| [Gemini.Gemini20Flash, Gemini.Gemini25Flash]
          result = Gemini.overrideModelChain (Just "gemini-2.5-flash") defaultChain
      in NE.toList result @?= [Gemini.Gemini25Flash, Gemini.Gemini20Flash]
  ]

supportsSystemInstructionTests :: TestTree
supportsSystemInstructionTests = testGroup "supportsSystemInstruction"
  [ testCase "Gemma3 does not support system instruction" $
      Gemini.supportsSystemInstruction Gemini.Gemma3 @?= False

  , testCase "Gemma4 does not support system instruction" $
      Gemini.supportsSystemInstruction Gemini.Gemma4 @?= False

  , testCase "Gemma4MixtureOfExperts does not support system instruction" $
      Gemini.supportsSystemInstruction Gemini.Gemma4MixtureOfExperts @?= False

  , testCase "Gemini25Flash supports system instruction" $
      Gemini.supportsSystemInstruction Gemini.Gemini25Flash @?= True

  , testCase "Gemini25FlashLite supports system instruction" $
      Gemini.supportsSystemInstruction Gemini.Gemini25FlashLite @?= True

  , testCase "Gemini31FlashLite supports system instruction" $
      Gemini.supportsSystemInstruction Gemini.Gemini31FlashLite @?= True

  , testCase "Gemini3Flash supports system instruction" $
      Gemini.supportsSystemInstruction Gemini.Gemini3Flash @?= True

  , testCase "Gemini20Flash supports system instruction" $
      Gemini.supportsSystemInstruction Gemini.Gemini20Flash @?= True

  , testCase "Gemini31FlashImage supports system instruction" $
      Gemini.supportsSystemInstruction Gemini.Gemini31FlashImage @?= True

  , testCase "Custom model supports system instruction" $
      Gemini.supportsSystemInstruction (Gemini.Custom "my-model") @?= True
  ]

buildRequestBodyTests :: TestTree
buildRequestBodyTests = testGroup "buildRequestBody"
  [ testCase "without system instruction omits system_instruction field" $
      let body = Gemini.buildRequestBody Nothing "hello" Gemini.defaultGenerationConfig
          encoded = TE.decodeUtf8 (LBS.toStrict (encode body))
      in assertBool "should not contain system_instruction"
           (not (T.isInfixOf "system_instruction" encoded))

  , testCase "with system instruction includes system_instruction field" $
      let body = Gemini.buildRequestBody (Just "You are helpful") "hello" Gemini.defaultGenerationConfig
          encoded = TE.decodeUtf8 (LBS.toStrict (encode body))
      in assertBool "should contain system_instruction"
           (T.isInfixOf "system_instruction" encoded)

  , testCase "prompt text appears in contents" $
      let body = Gemini.buildRequestBody Nothing "test prompt" Gemini.defaultGenerationConfig
          encoded = TE.decodeUtf8 (LBS.toStrict (encode body))
      in assertBool "should contain prompt text"
           (T.isInfixOf "test prompt" encoded)

  , testCase "system instruction text appears in encoded body" $
      let body = Gemini.buildRequestBody (Just "system text here") "user text" Gemini.defaultGenerationConfig
          encoded = TE.decodeUtf8 (LBS.toStrict (encode body))
      in assertBool "should contain system instruction text"
           (T.isInfixOf "system text here" encoded)

  , testCase "without grounding does not include google_search tool" $
      let body = Gemini.buildRequestBody Nothing "hello" Gemini.defaultGenerationConfig
          encoded = TE.decodeUtf8 (LBS.toStrict (encode body))
      in assertBool "should not contain google_search"
           (not (T.isInfixOf "google_search" encoded))

  , testCase "with grounding includes google_search tool" $
      let config = Gemini.defaultGenerationConfig { Gemini.searchGrounding = True }
          body = Gemini.buildRequestBody Nothing "hello" config
          encoded = TE.decodeUtf8 (LBS.toStrict (encode body))
      in assertBool "should contain google_search"
           (T.isInfixOf "google_search" encoded)

  , testCase "with grounding includes tools field" $
      let config = Gemini.defaultGenerationConfig { Gemini.searchGrounding = True }
          body = Gemini.buildRequestBody Nothing "hello" config
          encoded = TE.decodeUtf8 (LBS.toStrict (encode body))
      in assertBool "should contain tools"
           (T.isInfixOf "tools" encoded)

  , testCase "with grounding and system instruction includes both" $
      let config = Gemini.defaultGenerationConfig { Gemini.searchGrounding = True }
          body = Gemini.buildRequestBody (Just "be helpful") "hello" config
          encoded = TE.decodeUtf8 (LBS.toStrict (encode body))
      in do
        assertBool "should contain google_search" (T.isInfixOf "google_search" encoded)
        assertBool "should contain system_instruction" (T.isInfixOf "system_instruction" encoded)
  ]

extractGroundingSourcesTests :: TestTree
extractGroundingSourcesTests = testGroup "extractGroundingSources"
  [ testCase "empty object returns no sources" $
      Gemini.extractGroundingSources (Object []) @?= []

  , testCase "non-object returns no sources" $
      Gemini.extractGroundingSources (String "not an object") @?= []

  , testCase "response without grounding metadata returns no sources" $
      let val = Object
            [ ("candidates", Array
                [ Object
                    [ ("content", Object [("parts", Array [Object [("text", String "hello")]])]) ]
                ]
              )
            ]
      in Gemini.extractGroundingSources val @?= []

  , testCase "response with grounding chunks extracts sources" $
      let val = Object
            [ ("candidates", Array
                [ Object
                    [ ("content", Object [("parts", Array [Object [("text", String "hello")]])])
                    , ("groundingMetadata", Object
                        [ ("groundingChunks", Array
                            [ Object [("web", Object [("uri", String "https://example.com"), ("title", String "Example")])]
                            ]
                          )
                        ]
                      )
                    ]
                ]
              )
            ]
          expectedUrl = either (error . T.unpack) id (mkUrl "https://example.com")
      in Gemini.extractGroundingSources val @?=
           [Gemini.GroundingSource { Gemini.groundingSourceUrl = expectedUrl, Gemini.groundingSourceTitle = "Example" }]

  , testCase "skips chunks with empty URI" $
      let val = Object
            [ ("candidates", Array
                [ Object
                    [ ("groundingMetadata", Object
                        [ ("groundingChunks", Array
                            [ Object [("web", Object [("uri", String ""), ("title", String "Empty")])] ]
                          )
                        ]
                      )
                    ]
                ]
              )
            ]
      in Gemini.extractGroundingSources val @?= []

  , testCase "skips chunks with non-http URI" $
      let val = Object
            [ ("candidates", Array
                [ Object
                    [ ("groundingMetadata", Object
                        [ ("groundingChunks", Array
                            [ Object [("web", Object [("uri", String "ftp://example.com"), ("title", String "FTP")])] ]
                          )
                        ]
                      )
                    ]
                ]
              )
            ]
      in Gemini.extractGroundingSources val @?= []

  , testCase "uses URI as title when title is empty" $
      let val = Object
            [ ("candidates", Array
                [ Object
                    [ ("groundingMetadata", Object
                        [ ("groundingChunks", Array
                            [ Object [("web", Object [("uri", String "https://example.com"), ("title", String "")])] ]
                          )
                        ]
                      )
                    ]
                ]
              )
            ]
          expectedUrl = either (error . T.unpack) id (mkUrl "https://example.com")
      in Gemini.extractGroundingSources val @?=
           [Gemini.GroundingSource { Gemini.groundingSourceUrl = expectedUrl, Gemini.groundingSourceTitle = "https://example.com" }]

  , testCase "extracts multiple sources preserving order" $
      let val = Object
            [ ("candidates", Array
                [ Object
                    [ ("groundingMetadata", Object
                        [ ("groundingChunks", Array
                            [ Object [("web", Object [("uri", String "https://a.com"), ("title", String "A")])]
                            , Object [("web", Object [("uri", String "https://b.com"), ("title", String "B")])]
                            ]
                          )
                        ]
                      )
                    ]
                ]
              )
            ]
          urlA = either (error . T.unpack) id (mkUrl "https://a.com")
          urlB = either (error . T.unpack) id (mkUrl "https://b.com")
          expected =
            [ Gemini.GroundingSource urlA "A"
            , Gemini.GroundingSource urlB "B"
            ]
      in Gemini.extractGroundingSources val @?= expected
  ]

formatGroundingSourcesTests :: TestTree
formatGroundingSourcesTests = testGroup "formatGroundingSources"
  [ testCase "empty list returns Nothing" $
      Gemini.formatGroundingSources [] @?= Nothing

  , testCase "single source produces sources section" $
      let sources = [testUrl "https://example.com" "Example Article"]
          result = Gemini.formatGroundingSources sources
      in case result of
           Nothing -> assertBool "expected Just, got Nothing" False
           Just text -> do
             assertBool "should contain Sources heading" (T.isInfixOf "## 🔍 Sources" text)
             assertBool "should contain link" (T.isInfixOf "[Example Article](https://example.com)" text)
             assertBool "should contain globe emoji" (T.isInfixOf "🌐" text)

  , testCase "multiple sources appear as list items" $
      let sources =
            [ testUrl "https://a.com" "Article A"
            , testUrl "https://b.com" "Article B"
            ]
          result = Gemini.formatGroundingSources sources
      in case result of
           Nothing -> assertBool "expected Just, got Nothing" False
           Just text -> do
             assertBool "should contain Article A" (T.isInfixOf "Article A" text)
             assertBool "should contain Article B" (T.isInfixOf "Article B" text)

  , testCase "deduplicates sources with same URL" $
      let sources =
            [ testUrl "https://same.com" "First Title"
            , testUrl "https://other.com" "Other"
            , testUrl "https://same.com" "Duplicate"
            ]
          result = Gemini.formatGroundingSources sources
      in case result of
           Nothing -> assertBool "expected Just, got Nothing" False
           Just text -> do
             assertBool "should contain First Title" (T.isInfixOf "First Title" text)
             assertBool "should contain Other" (T.isInfixOf "Other" text)
             assertBool "should not contain Duplicate" (not (T.isInfixOf "Duplicate" text))

  , testCase "list items start with dash and emoji" $
      let sources = [testUrl "https://example.com" "Example"]
          result = Gemini.formatGroundingSources sources
      in case result of
           Nothing -> assertBool "expected Just, got Nothing" False
           Just text -> assertBool "list item should start with - 🌐"
                          (T.isInfixOf "- 🌐 [" text)
  ]

propertyTests :: TestTree
propertyTests = testGroup "properties"
  [ testProperty "show always produces non-empty string" $
      QC.forAll genError $ \failure ->
        not (null (show failure))

  , testProperty "HttpError with ResourceExhausted is always rate limited" $
      QC.forAll (T.pack <$> (QC.arbitrary :: QC.Gen String)) $ \message ->
        Gemini.isRateLimitError (Gemini.HttpError 429 Gemini.ResourceExhausted message)

  , testProperty "JsonParseError is never a rate limit error" $
      not (Gemini.isRateLimitError Gemini.JsonParseError)

  , testProperty "all known ApiStatus values round-trip through parseApiStatus" $
      QC.forAll genKnownStatus $ \(statusText, expected) ->
        Gemini.parseApiStatus statusText == expected

  , testProperty "all known models round-trip through modelToText/modelFromText" $
      QC.forAll genKnownModel $ \model ->
        Gemini.modelFromText (Gemini.modelToText model) == model

  , testProperty "Custom models round-trip through modelToText/modelFromText when not matching known" $
      QC.forAll (T.pack <$> QC.listOf1 (QC.elements ['a'..'z'])) $ \customName ->
        let model = Gemini.Custom customName
        in case Gemini.modelFromText customName of
             Gemini.Custom _ -> Gemini.modelToText model == customName
             _known          -> True
  ]

genError :: QC.Gen Gemini.Error
genError = QC.oneof
  [ pure Gemini.JsonParseError
  , Gemini.ExtractionError . T.pack <$> QC.listOf1 QC.arbitraryASCIIChar
  , Gemini.HttpError <$> QC.elements [400, 401, 403, 429, 500, 503] <*> genApiStatus <*> (T.pack <$> QC.arbitrary)
  , Gemini.AllModelsFailed <$> genModel <*> genLeafError
  ]

genLeafError :: QC.Gen Gemini.Error
genLeafError = QC.oneof
  [ pure Gemini.JsonParseError
  , Gemini.ExtractionError . T.pack <$> QC.listOf1 QC.arbitraryASCIIChar
  , Gemini.HttpError <$> QC.elements [400, 401, 403, 429, 500, 503] <*> genApiStatus <*> (T.pack <$> QC.arbitrary)
  ]

genApiStatus :: QC.Gen Gemini.ApiStatus
genApiStatus = QC.oneof
  [ pure Gemini.ResourceExhausted
  , pure Gemini.InvalidArgument
  , pure Gemini.PermissionDenied
  , pure Gemini.NotFound
  , pure Gemini.InternalError
  , pure Gemini.Unavailable
  , pure Gemini.DeadlineExceeded
  , pure Gemini.Unauthenticated
  , pure Gemini.FailedPrecondition
  , Gemini.UnknownStatus . T.pack <$> QC.listOf1 QC.arbitraryASCIIChar
  ]

genKnownStatus :: QC.Gen (T.Text, Gemini.ApiStatus)
genKnownStatus = QC.elements
  [ ("RESOURCE_EXHAUSTED", Gemini.ResourceExhausted)
  , ("INVALID_ARGUMENT", Gemini.InvalidArgument)
  , ("PERMISSION_DENIED", Gemini.PermissionDenied)
  , ("NOT_FOUND", Gemini.NotFound)
  , ("INTERNAL", Gemini.InternalError)
  , ("UNAVAILABLE", Gemini.Unavailable)
  , ("DEADLINE_EXCEEDED", Gemini.DeadlineExceeded)
  , ("UNAUTHENTICATED", Gemini.Unauthenticated)
  , ("FAILED_PRECONDITION", Gemini.FailedPrecondition)
  ]

genModel :: QC.Gen Gemini.Model
genModel = QC.oneof
  [ genKnownModel
  , Gemini.Custom . T.pack <$> QC.listOf1 QC.arbitraryASCIIChar
  ]

genKnownModel :: QC.Gen Gemini.Model
genKnownModel = QC.elements Gemini.knownModels

-- | Build a GroundingSource for use in tests. All URIs passed to this function
-- must be valid http or https URLs. Invalid URIs will cause a test failure with
-- an error message indicating the invalid URL.
testUrl :: T.Text -> T.Text -> Gemini.GroundingSource
testUrl uriText titleText =
  let url = either (error . ("Invalid test URL: " <>) . T.unpack) id (mkUrl uriText)
  in Gemini.GroundingSource url titleText
