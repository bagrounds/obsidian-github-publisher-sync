module Automation.SixWordStory.StoryTest (tests) where

import qualified Data.Text as T
import Test.Tasty (TestTree, testGroup)
import Test.Tasty.HUnit (assertBool, testCase, (@?=))
import Test.Tasty.QuickCheck (testProperty)
import qualified Test.Tasty.QuickCheck as QC

import Automation.SixWordStory.Classic (Classic)
import Automation.SixWordStory.Generators (genStory, testClassic)
import Automation.SixWordStory.Story

mobyDick :: Classic
mobyDick = testClassic "moby-dick" "Moby-Dick" "Herman Melville" []

littleWomen :: Classic
littleWomen = testClassic "little-women" "Little Women" "Louisa May Alcott" []

oldManAndTheSea :: Classic
oldManAndTheSea = testClassic "the-old-man-and-the-sea" "The Old Man and the Sea" "Ernest Hemingway" []

rejection :: Either Rejection Story -> Maybe Rejection
rejection = either Just (const Nothing)

tests :: TestTree
tests = testGroup "SixWordStory.Story"
  [ testGroup "parse"
      [ testCase "accepts exactly six words" $
          unStory <$> parse "Captain chases white whale; crew drowns." @?= Right "Captain chases white whale; crew drowns."
      , testCase "trims surrounding whitespace" $
          unStory <$> parse "  One two three four five six.\n" @?= Right "One two three four five six."
      , testCase "counts a hyphenated word once" $
          rejection (parse "Well-read orphan finds love, loses home.") @?= Nothing
      , testCase "ignores a free-standing dash when counting" $
          rejection (parse "Boy survives island \x2014 innocence does not.") @?= Nothing
      , testCase "rejects five words" $
          rejection (parse "One two three four five.") @?= Just (WrongWordCount 5)
      , testCase "rejects seven words" $
          rejection (parse "One two three four five six seven.") @?= Just (WrongWordCount 7)
      , testCase "rejects blank text" $
          rejection (parse "   ") @?= Just Blank
      , testCase "rejects several lines" $
          rejection (parse "One two three\nfour five six") @?= Just SpansSeveralLines
      , testCase "rejects emojis" $
          rejection (parse "🐋 One two three four five six") @?= Just (DisallowedCharacter '🐋')
      , testCase "rejects quotation marks" $
          rejection (parse "One \"two\" three four five six") @?= Just (DisallowedCharacter '"')
      , testCase "counts words joined by punctuation separately" $
          rejection (parse "One,two three four five six seven.") @?= Just (WrongWordCount 7)
      , testCase "counts words on either side of an unspaced dash separately" $
          rejection (parse "Boy survives island\x2014innocence does not.") @?= Nothing
      , testCase "rejects look-alike letters from other alphabets" $
          rejection (parse "\x0421\x0430ptain chases white whale; crew drowns.") @?= Just (DisallowedCharacter '\x0421')
      , testCase "accepts accented Latin letters" $
          rejection (parse "Fianc\xe9 flees; na\xefve bride waits forever.") @?= Nothing
      , testCase "rejects the answer key field separator" $
          rejection (parse "One two three | four five six") @?= Just (DisallowedCharacter '|')
      , testProperty "every generated story parses back to itself" $
          QC.forAll genStory $ \told -> parse (unStory told) == Right told
      ]

  , testGroup "accept"
      [ testCase "accepts a story that keeps the secret" $
          rejection (accept mobyDick "Obsessed captain hunts leviathan; ship lost.") @?= Nothing
      , testCase "rejects a title word" $
          rejection (accept mobyDick "Captain hunts Moby; everyone drowns, almost.") @?= Just RevealsTitleWord
      , testCase "rejects a title word regardless of case and plural" $
          rejection (accept oldManAndTheSea "Fisherman battles marlin across endless SEAS.") @?= Just RevealsTitleWord
      , testCase "rejects a possessive title word" $
          rejection (accept oldManAndTheSea "Fisherman's luck: the sea's cruel joke.") @?= Just RevealsTitleWord
      , testCase "rejects the author's surname" $
          rejection (accept mobyDick "Melville sends captain after pale leviathan.") @?= Just RevealsAuthor
      , testCase "rejects the title written as one joined word" $
          rejection (accept mobyDick "MobyDick dooms obsessed captain, vessel, crew.") @?= Just RevealsTitleWord
      , testCase "rejects an irregular plural of a title word" $
          rejection (accept oldManAndTheSea "Men against marlin; sharks take everything.") @?= Just RevealsTitleWord
      , testCase "rejects an irregular singular of a title word" $
          rejection (accept littleWomen "Woman raises four daughters through wartime.") @?= Just RevealsTitleWord
      , testCase "rejects a plural ending in ies" $
          rejection (accept (testClassic "a-tale-of-two-cities" "A Tale of Two Cities" "Charles Dickens" []) "Lookalike dies so rival's city rejoices.")
            @?= Just RevealsTitleWord
      , testCase "structure is checked before secrecy" $
          rejection (accept mobyDick "Moby wins.") @?= Just (WrongWordCount 2)
      , testCase "filler words from the title are allowed" $
          rejection (accept oldManAndTheSea "Fisherman and the marlin; sharks feast.") @?= Nothing
      ]

  , testGroup "candidateFromResponse"
      [ testCase "keeps a plain answer" $
          candidateFromResponse "One two three four five six." @?= "One two three four five six."
      , testCase "takes the last non-empty line" $
          candidateFromResponse "Let me think about this.\n\nOne two three four five six.\n" @?= "One two three four five six."
      , testCase "strips wrapping quotes and emphasis" $
          candidateFromResponse "**\"One two three four five six.\"**" @?= "One two three four five six."
      , testCase "strips code fences" $
          candidateFromResponse "```\nOne two three four five six.\n```" @?= "One two three four five six."
      , testCase "an empty response yields an empty candidate" $
          candidateFromResponse "" @?= ""
      ]

  , testGroup "buildPrompt"
      [ testCase "names the book and author for the model" $
          assertBool "book line" $ T.isInfixOf "Book: Moby-Dick by Herman Melville" (user (buildPrompt mobyDick))
      , testCase "lists the forbidden words, including the surname" $
          assertBool "forbidden words" $ T.isInfixOf "Forbidden words: dick, moby, melville" (user (buildPrompt mobyDick))
      , testCase "demands exactly six words" $
          assertBool "six words rule" $ T.isInfixOf "EXACTLY six words" (system (buildPrompt mobyDick))
      , testCase "the system prompt never names the book" $
          assertBool "no title in system prompt" $ not (T.isInfixOf "Moby" (system (buildPrompt mobyDick)))
      ]

  , testGroup "describeRejection"
      [ testCase "never echoes the story or the title" $
          fmap describeRejection [RevealsTitleWord, RevealsAuthor]
            @?= ["the story uses a word from the title", "the story names the author"]
      ]
  ]
