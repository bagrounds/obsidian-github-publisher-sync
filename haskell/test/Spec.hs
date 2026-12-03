module Main (main) where

import Test.Tasty (defaultMain, testGroup)

import qualified Automation.SchedulerTest
import qualified Automation.TextTest
import qualified Automation.HtmlTest
import qualified Automation.FrontmatterTest
import qualified Automation.RetryTest
import qualified Automation.EnvTest
import qualified Automation.BlogSeriesConfigTest
import qualified Automation.EmbedSectionTest
import qualified Automation.BlogPromptTest
import qualified Automation.BlogSeriesTest
import qualified Automation.BlogImageTest
import qualified Automation.InternalLinkingTest
import qualified Automation.BlueskyTest
import qualified Automation.MastodonTest
import qualified Automation.TwitterTest
import qualified Automation.SocialPostingTest
import qualified Automation.SocialPosting.LinkExtractionTest
import qualified Automation.SocialPosting.ContentDiscoveryTest
import qualified Automation.SocialPosting.FrontmatterUpdateTest
import qualified Automation.DailyUpdatesTest
import qualified Automation.StaticGiscusTest
import qualified Automation.AiBlogLinksTest
import qualified Automation.AiFictionTest
import qualified Automation.DailyReflectionTest
import qualified Automation.ReflectionTest
import qualified Automation.PromptsTest
import qualified Automation.JsonTest
import qualified Automation.OgMetadataTest
import qualified Automation.ReflectionTitleTest
import qualified Automation.ObsidianSyncTest
import qualified Automation.ObsidianSync.RetryTest
import qualified Automation.ObsidianSync.ReportTest
import qualified Automation.GitHubStepSummaryTest
import qualified Automation.TypesTest
import qualified Automation.PlatformTest
import qualified Automation.CredentialsTest
import qualified Automation.EmbedTest
import qualified Automation.ContextTest
import qualified Automation.ContextQueryTest
import qualified Automation.GeminiTest
import qualified Automation.CliArgsTest
import qualified Automation.VaultSyncTest
import qualified Automation.TaskRunnerTest
import qualified Automation.TaskRunnersTest
import qualified Automation.PacificTimeTest
import qualified Automation.BlogSeriesDiscoveryTest
import qualified Automation.WikilinkTest
import qualified Automation.BlogImage.ContentDirectoryTest
import qualified Automation.BlogImage.TitleExtractionTest
import qualified Automation.BlogImage.EligibilityTest
import qualified Automation.BlogImage.MarkdownTest
import qualified Automation.BlogImage.ProviderTest

import qualified Automation.GoogleAnalyticsTest
import qualified Automation.GcpAuthTest

import qualified Automation.SixWordStory.CatalogTest
import qualified Automation.SixWordStory.ClassicTest
import qualified Automation.SixWordStory.StoryTest
import qualified Automation.SixWordStory.GuessTest
import qualified Automation.SixWordStory.AnswerKeyTest
import qualified Automation.SixWordStory.SelectionTest
import qualified Automation.SixWordStory.SectionTest
import qualified Automation.SixWordStory.RunnerTest
import qualified Automation.BlogComments.SearchTest
import qualified Automation.BlogComments.PageDiscussionTest
import qualified Automation.BlogComments.PaginationTest

import qualified Automation.InternalLinking.MaskingTest
import qualified Automation.InternalLinking.LinkExtractionTest
import qualified Automation.InternalLinking.CandidateDiscoveryTest
import qualified Automation.InternalLinking.GeminiTest

main :: IO ()
main = defaultMain $ testGroup "Automation"
  [ Automation.SchedulerTest.tests
  , Automation.TextTest.tests
  , Automation.HtmlTest.tests
  , Automation.FrontmatterTest.tests
  , Automation.RetryTest.tests
  , Automation.EnvTest.tests
  , Automation.BlogSeriesConfigTest.tests
  , Automation.EmbedSectionTest.tests
  , Automation.BlogPromptTest.tests
  , Automation.BlogSeriesTest.tests
  , Automation.BlogImageTest.tests
  , Automation.InternalLinkingTest.tests
  , Automation.BlueskyTest.tests
  , Automation.MastodonTest.tests
  , Automation.TwitterTest.tests
  , Automation.SocialPostingTest.tests
  , Automation.SocialPosting.LinkExtractionTest.tests
  , Automation.SocialPosting.ContentDiscoveryTest.tests
  , Automation.SocialPosting.FrontmatterUpdateTest.tests
  , Automation.DailyUpdatesTest.tests
  , Automation.StaticGiscusTest.tests
  , Automation.AiBlogLinksTest.tests
  , Automation.AiFictionTest.tests
  , Automation.DailyReflectionTest.tests
  , Automation.ReflectionTest.tests
  , Automation.PromptsTest.tests
  , Automation.JsonTest.tests
  , Automation.ReflectionTitleTest.tests
  , Automation.OgMetadataTest.tests
  , Automation.ObsidianSyncTest.tests
  , Automation.ObsidianSync.RetryTest.tests
  , Automation.ObsidianSync.ReportTest.tests
  , Automation.GitHubStepSummaryTest.tests
  , Automation.TypesTest.tests
  , Automation.PlatformTest.tests
  , Automation.CredentialsTest.tests
  , Automation.EmbedTest.tests
  , Automation.ContextTest.tests
  , Automation.ContextQueryTest.tests
  , Automation.GeminiTest.tests
  , Automation.CliArgsTest.tests
  , Automation.VaultSyncTest.tests
  , Automation.TaskRunnerTest.tests
  , Automation.TaskRunnersTest.tests
  , Automation.PacificTimeTest.tests
  , Automation.BlogSeriesDiscoveryTest.tests
  , Automation.WikilinkTest.tests
  , Automation.BlogImage.ContentDirectoryTest.tests
  , Automation.BlogImage.TitleExtractionTest.tests
  , Automation.BlogImage.EligibilityTest.tests
  , Automation.BlogImage.MarkdownTest.tests
  , Automation.BlogImage.ProviderTest.tests
  , Automation.GoogleAnalyticsTest.tests
  , Automation.GcpAuthTest.tests
  , Automation.InternalLinking.MaskingTest.tests
  , Automation.InternalLinking.LinkExtractionTest.tests
  , Automation.InternalLinking.CandidateDiscoveryTest.tests
  , Automation.InternalLinking.GeminiTest.tests
  , Automation.SixWordStory.CatalogTest.tests
  , Automation.SixWordStory.ClassicTest.tests
  , Automation.SixWordStory.StoryTest.tests
  , Automation.SixWordStory.GuessTest.tests
  , Automation.SixWordStory.AnswerKeyTest.tests
  , Automation.SixWordStory.SelectionTest.tests
  , Automation.SixWordStory.SectionTest.tests
  , Automation.SixWordStory.RunnerTest.tests
  , Automation.BlogComments.SearchTest.tests
  , Automation.BlogComments.PageDiscussionTest.tests
  , Automation.BlogComments.PaginationTest.tests
  ]
