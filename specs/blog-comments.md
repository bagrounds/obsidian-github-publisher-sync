# 💬 Blog Comments — Giscus Discussion Fetching

## 🎯 Overview

📋 Fetches reader comments from GitHub Discussions via the GraphQL API for use in blog post generation.
⭐ Marks comments from priority users (series-specific) as high-priority for preferential treatment in prompts.
📦 Supports batch fetching across multiple discussion pathnames for an entire series.

## 🏗️ Architecture

### 📦 Components

- 📚 Library at haskell/src/Automation/BlogComments.hs provides comment fetching and priority flagging
- 🔎 Search at haskell/src/Automation/BlogComments/Search.hs runs the GitHub GraphQL discussion search and reports failures as a typed value
- 📄 Page discussion at haskell/src/Automation/BlogComments/PageDiscussion.hs finds the discussion for exactly one page
- 🧪 Tests at haskell/test/Automation/BlogComments/SearchTest.hs and PageDiscussionTest.hs cover the query, response decoding, and page selection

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
- 👻 A comment from a deleted account has no author
- 🛑 Transport failures, non-200 responses, GraphQL errors, undecodable bodies, and malformed timestamps are returned as `Left`, never as an empty comment list
- 🔁 `fetchGiscusComments` and `fetchAllSeriesComments` keep their lenient behavior of logging a failed search and continuing without comments

## 🛡️ Authentication

🔑 Requires GITHUB_TOKEN environment variable for GraphQL API access.

## 🧪 Testing

🔬 Integration tests require live GitHub API access and are typically run manually.
