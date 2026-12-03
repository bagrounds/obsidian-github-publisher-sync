# 💬 Blog Comments — Giscus Discussion Fetching

## 🎯 Overview

📋 Fetches reader comments from GitHub Discussions via the GraphQL API for use in blog post generation.
⭐ Marks comments from priority users (series-specific) as high-priority for preferential treatment in prompts.
📦 Supports batch fetching across multiple discussion pathnames for an entire series.

## 🏗️ Architecture

### 📦 Components

- 📚 Library at haskell/src/Automation/BlogComments.hs provides comment fetching and priority flagging
- 🔎 Search at haskell/src/Automation/BlogComments/Search.hs runs the GitHub GraphQL discussion search and reports failures as a typed value
- 📄 Page discussion at haskell/src/Automation/BlogComments/PageDiscussion.hs finds the discussion for exactly one page and reads every comment and reply on it
- 📑 Pagination at haskell/src/Automation/BlogComments/Pagination.hs follows GitHub's page cursors until the last page, as a pure function over any page fetcher
- 🧪 Tests at haskell/test/Automation/BlogComments/SearchTest.hs, PageDiscussionTest.hs, and PaginationTest.hs cover the queries, response decoding, page selection, and paging

### 🔄 Data Flow

- 🔍 Given a series config and repo info, search GitHub Discussions by pathname
- 📡 GraphQL query fetches up to 50 discussions with their comment threads
- ⭐ Comments from the priority user are flagged as isPriority
- 📅 filterCommentsAfterLastPost in BlogPrompt.hs filters by date cutoff, comparing in Pacific time using toPacificLocalTime to convert external UTC timestamps

## 🔧 Key Functions

### 💾 I/O Functions

- fetchGiscusComments fetches comments for a single discussion pathname
- fetchAllSeriesComments batch fetches comments for a series with up to 50 discussions

### 📦 Types

- BlogComment record with author, body, createdAt, and isPriority fields

## 📄 Exact Page Discussions

🎯 `PageDiscussion.fetch` answers the question of what readers said on one specific page, for features that must not guess.

- 🔎 GitHub's title search is fuzzy, so the result is accepted only when the discussion title equals the page pathname, ignoring surrounding slashes
- 🕳️ `NoDiscussionYet` is a normal answer, because Giscus creates a discussion only when the first comment or reaction arrives
- 🧵 Replies are included alongside top-level comments, and everything is ordered by creation time
- 📑 There is no comment limit. The search asks only for discussion ids and titles, then the comments are read 100 at a time by following `pageInfo.endCursor` until `hasNextPage` is false, each with its first 100 replies, and any comment with more replies has the rest read 100 at a time through its own node id
- 🔁 A page cursor that comes back unchanged is the typed failure `PagingStalled` instead of an endless loop, and a discussion or comment deleted mid-read is `NodeVanished`
- 👻 A comment from a deleted account has no author
- 🛑 Transport failures, non-200 responses, GraphQL errors, undecodable bodies, and malformed timestamps are returned as `Left`, never as an empty comment list
- 🔁 `fetchGiscusComments` and `fetchAllSeriesComments` keep their lenient behavior of logging a failed search and continuing without comments

## 🛡️ Authentication

🔑 Requires GITHUB_TOKEN environment variable for GraphQL API access.

## 🧪 Testing

🔬 Integration tests require live GitHub API access and are typically run manually.
