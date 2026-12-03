# 📖 Six Word Story — A Daily Guess-the-Book Game in Reflections

## 🎯 Overview

📖 Every day, the daily reflection gets a six word story inspired by a well-known book, with an invitation to guess the book in the comments.
🔍 The next day's reflection reveals the answer, names the winners, and poses a new story.
🔐 The answer stays in a private, unshared note in the Obsidian vault until it is revealed, and it never appears in the public logs.
📚 Books come from a catalog of exactly 365 classics, drawn at random without repeats within a cycle.
🏆 Winners are decided by deterministic title matching against the page's Giscus comments, not by a language model.
🕕 The task becomes eligible at 6 AM Pacific and stays eligible for the rest of the day, so a failed run is retried every hour.

## 👀 What Readers See

🌅 On the first day the section holds only the story:

```
## 📖 Six Word Story

### ✍️ Today's Story

> Orphan governess finds love, secrets, independence.

💬 Which classic is this? Guess in the comments, and tomorrow's reflection will reveal the answer and the winners.

✍️ Written by gemini-2.5-flash
```

🔍 On every following day the section opens with the reveal for the previous story:

```
## 📖 Six Word Story

### 🔍 Yesterday's Answer

> Captain chases white whale; crew drowns.

📚 Moby-Dick by Herman Melville

🏆 Winners: 🥇 alice · bob

### ✍️ Today's Story

> Orphan governess finds love, secrets, independence.
```

📘 Every rendering ends with a link to the player's guide, `ai-blog/2026-12-03-2-how-the-six-word-story-game-works`, which explains the game, the rules, and the known quirks for readers who know nothing about the site:

```
❓ New to the game? [[ai-blog/2026-12-03-2-how-the-six-word-story-game-works|📖 How the Six Word Story game works]]
```

🤷 A reveal without winners reads `🤷 Nobody guessed this one.`
🗓️ A reveal that ran late is headed `### 🔍 Answer from YYYY-MM-DD` instead of `Yesterday's Answer`.
📍 The section is inserted before the trailing Changes, Updates, and social embed sections, so it sits near the top of a morning page and later series sections stack below it.
🪞 The `📖` heading emoji joins the emoji trail of the reflection title, like every other section heading.

## 🏗️ Architecture

### 📦 Components

| 🧩 Component | 📂 Path | 📝 Purpose |
|---|---|---|
| 📚 Classic | `haskell/src/Automation/SixWordStory/Classic.hs` | 🏷️ `Classic`, `Identifier`, `Title`, `Author`; text normalization; guess phrases; words a story must not use |
| 🗂️ Catalog | `haskell/src/Automation/SixWordStory/Catalog.hs` | 📚 The 365 classics and lookup by identifier |
| ✍️ Story | `haskell/src/Automation/SixWordStory/Story.hs` | 🔢 `Story` smart constructors, rejection reasons, response parsing, prompt |
| 🎲 Selection | `haskell/src/Automation/SixWordStory/Selection.hs` | 🔁 Pure draw of the next classic, with cycles |
| 🔐 Answer key | `haskell/src/Automation/SixWordStory/AnswerKey.hs` | 📒 Entry type, render and parse of the private note, queries |
| 🏆 Guess | `haskell/src/Automation/SixWordStory/Guess.hs` | 🔎 Which classics a comment names, and who wins |
| 📄 Section | `haskell/src/Automation/SixWordStory/Section.hs` | 🖋️ Rendering, upsert, and removal of the reflection section |
| 🏃 Runner | `haskell/src/Automation/SixWordStory/Runner.hs` | 🔄 The imperative shell: read, reveal, write, publish |
| 💬 Page discussion | `haskell/src/Automation/BlogComments/PageDiscussion.hs` | 📡 Exact-page Giscus lookup that reads every comment and reply, with typed failures |
| 📑 Pagination | `haskell/src/Automation/BlogComments/Pagination.hs` | 🔁 Pure cursor-following over any page fetcher, with a guard against a stuck cursor |
| 🔎 Discussion search | `haskell/src/Automation/BlogComments/Search.hs` | 📡 GitHub GraphQL discussion search with typed failures |
| 🤫 Payload logging | `haskell/src/Automation/Gemini.hs` | 🙈 `generateContentWith WithholdPayloads` keeps prompts and responses out of the logs |
| ⏰ Scheduler entry | `haskell/src/Automation/Scheduler.hs` | 📅 `six-word-story` at hour 6 Pacific with `atOrAfter` |
| 🧪 Tests | `haskell/test/Automation/SixWordStory/` | ✅ Unit, property, and end-to-end tests |

### 🔄 One Run

```
⏰ Scheduler (hour 6+ Pacific)
         ↓
🔐 Read six-word-stories/answer-key.md (missing file = no entries; a flawed file stops the run)
         ↓
🔍 For every unrevealed story from an earlier day, oldest first:
   ├── 📡 Fetch the comments of reflections/<story day>
   ├── ⏸️ Fetch failed → leave unrevealed, report the run incomplete, retry next hour
   └── 🏆 Decide winners → mark revealed today
         ↓
💾 Save the answer key
         ↓
✍️ If today has no story:
   ├── 🎲 Draw a classic not yet used in the current cycle
   ├── 🤖 Ask each model in turn until one story passes validation
   └── 📒 Record the entry (or report the run incomplete)
         ↓
💾 Save the answer key
         ↓
📄 Render today's section from the answer key and upsert it into today's reflection
```

🧅 `Runner.advance` receives its effects as function arguments: a logger, a comment fetcher, a story writer, and a random number source.
🧪 Tests pass fakes for all four and run the whole flow against a temporary vault.
💾 The answer key is always saved before the page, so an interrupted run never loses an answer, and the next run finishes the page from the key.
❌ A run that leaves work undone ends as a failed task in the run summary, after saving whatever it finished.

## 🔐 Keeping the Answer Secret

🌍 The repository, the published `content/` directory, and the GitHub Actions logs are all public, so each needs its own protection.

- 📒 The answer lives only in `six-word-stories/answer-key.md` in the vault, with `share: false`, and no published note links to it.
- 🙈 Story generation calls `Gemini.generateContentWith WithholdPayloads`, which logs only the byte size of the request and response, because the prompt names the book and a thinking model's response may too. API error messages are withheld the same way, and failures are described by status only.
- 🤐 Log lines never include the classic's title or identifier, not even after the reveal.
- 🧾 Rejection reasons and answer key parse failures describe the problem without echoing the text.
- 🎲 The draw is random rather than calendar-based, because the catalog and all past answers are public.
- 🐲 `AiFiction.stripForPrompt` removes the section, so the evening fiction cannot hint at the answer.

⚠️ Near the end of a cycle the unused classics become few, so a reader who tracked every reveal can narrow the answer by elimination. This is accepted.
⚠️ The `share: false` protection relies on the vault's publishing plugin only publishing notes marked `share: true`.

## 📒 Answer Key

📝 The note holds one line per story, oldest first:

```
- 2026-12-03 | cycle 1 | moby-dick | Captain chases white whale; crew drowns. | gemini-2.5-flash | revealed 2026-12-04 | winners: alice, bob
- 2026-12-04 | cycle 1 | jane-eyre | Orphan governess finds love, secrets, independence. | gemini-2.5-flash | unrevealed
```

- 📅 Fields are the story day, the cycle, the classic's identifier, the story, the model that wrote it, and the reveal.
- 🔍 The reveal is `unrevealed`, or `revealed YYYY-MM-DD` followed by `no winners` or `winners: name, name`.
- ✏️ Entries may be corrected by hand in Obsidian. Text outside the entry list is rewritten on every run.
- 🔄 A corrected winner list reaches the page on the next run of the day the story was revealed.
- 🛑 A line that starts with `- ` but does not parse stops the run with its line number, and the note is left untouched. Winner names must be GitHub logins.
- 🚧 An entry whose identifier is not in the catalog is never revealed. The run reports it and waits for a correction.
- 🧭 The key is the single source of truth, and the page section is always rendered from it.

## 📚 Catalog and Selection

- 📏 The catalog holds exactly 365 classics, one for each day of the year, and a test enforces the count.
- 🎯 The books are chosen so an average educated American can plausibly guess them: school-canon novels, famous plays and poems, well-known short stories, beloved children's books, fairy tales, and a few iconic genre novels and nonfiction works.
- 🏷️ Each classic has a stable kebab-case identifier, a title, an author, and alternate titles that readers might type.
- 🚫 Identifiers must never change once a classic has been used, because the answer key refers to them.
- 🎲 `Selection.draw` picks at random among the classics not yet used in the current cycle.
- ♻️ When every classic has been used, the next cycle begins. Every draw also avoids the 30 most recently told classics, so the end of one cycle and the start of the next never repeat a book within a month.
- 🧪 The random number is drawn in the runner and passed in, so the selection is a pure function.

## ✍️ Story Rules

| 📏 Rule | 📝 Detail |
|---|---|
| 🔢 Exactly six words | 🧮 A hyphenated word counts once, words joined only by a comma or dash count separately, and a free-standing dash does not count |
| 📏 One line | 🚫 No line breaks |
| 🔤 Plain characters | 🚫 Latin letters, digits, and ordinary punctuation only, so no emojis, quotation marks, look-alike letters from other alphabets, or the `\|` field separator |
| 🙈 No title words | 🚫 No meaningful word from the title or alternate titles, including plurals, irregular plurals, and possessives, and no title written as one joined word |
| 👤 No author | 🚫 Not the author's surname |

- 🤖 The model chain is gemini-2.5-flash, gemini-3-flash-preview, gemini-2.5-flash-lite, gemini-3.1-flash-lite-preview, gemma-4-31b-it, gemma-4-26b-a4b-it, tried twice through.
- ↩️ A model whose answer fails validation, or which fails outright, is skipped with a logged reason.
- 📋 The last non-empty line of a response is taken as the story, with wrapping quotes and emphasis removed, so a stray preamble does not spoil a good answer.
- 🧠 The prompt asks for a story an average well-read American could work out after a moment of thought, and lists the forbidden words.

## 🏆 Deciding Winners

- 📡 Comments come from the Giscus discussion whose title is exactly `reflections/<story day>`, including replies.
- 🕳️ A missing discussion means nobody commented, which is not a failure.
- 📑 Every comment and every reply is read, however many there are, by following GitHub's page cursors 100 at a time. A failed page is a typed failure that postpones the reveal, never a partial list.
- 🔎 A comment names a classic when it contains the title or an alternate title as whole words, ignoring case, punctuation, apostrophes, and accents.
- 📰 A leading article is optional when at least two words follow it, so `Great Gatsby` matches but `Road` alone does not match The Road.
- 📏 Longer titles are matched first and masked, so `On the Road` does not also name The Road.
- 1️⃣ A person's first comment that names any classic is their guess. Earlier small talk does not use it up.
- 🚫 A guess that names more than one classic does not win, and it still uses up the guess.
- 🥇 Winners are listed in the order they guessed.
- 👑 The vault owner can read the answer key and is never listed as a winner.
- 👻 Comments from deleted accounts are ignored.
- ⏱️ Only comments that exist when the reveal runs are counted.

⚠️ A few titles are ordinary words, such as Beloved, Roots, Holes, and Foundation. A correct guess that also uses one of those words in passing counts as naming two classics and does not win. The answer key can be corrected by hand.

## 🤝 Working With Other Automations

- 🪞 `ensureDailyReflection` creates today's reflection when no blog series has done so yet.
- 🔗 Internal linking may turn a revealed title into a wikilink to the site's own book note. `Section.showsCurrent` compares the section line by line and accepts a book line whose title became a wikilink while its author stayed the same, so that link survives later runs.
- 🏷️ The section contains no list items, so the reflection title generator does not mistake anything in it for a linked title.
- 📤 The orchestrator pushes the vault once at the end of the run, so the runner only writes files.

## ⏰ Schedule

- **Hour**: 6 Pacific
- **Semantics**: At-or-after — eligible from 6 AM until the end of the day
- **Idempotency**: A day that already has its story and whose earlier stories are all revealed is left untouched
- **Backfill**: Every unrevealed story from any earlier day is revealed on the next successful run

⚠️ The guessing window runs from the moment the story's page is published until the next morning's run. Pages are published from the vault separately, so a page published late in the day leaves readers less time.

## 🧪 Testing

- 📚 Catalog: exactly 365 entries, unique kebab-case identifiers, every title and alternate title names only its own classic, no guess phrase shorter than four characters
- 🏷️ Classic: normalization, guess phrases, forbidden words, surnames
- ✍️ Story: word counting, each rejection reason, secrecy checks, response parsing, prompt contents
- 🏆 Guess: matching rules, shadowing, first-guess and multi-title rules, eligibility, properties that nobody wins twice and every winner named the answer
- 🔐 Answer key: rendering, every parse flaw, property that parse undoes render
- 🎲 Selection: properties that no classic repeats within a cycle and every cycle tells the whole catalog
- 📄 Section: exact rendering, the guide link on every rendering, placement, replacement in place, property that writing twice changes nothing
- 🏃 Runner: day one, day two with winners, reruns, postponed and recovered reveals, late reveals, failed generation, rejected stories, flawed answer key, logs that never name the answer
- 💬 Comments: query shapes, response decoding of pages and replies, exact-page selection, typed failures, and properties that every comment and reply on every page is gathered
- 📑 Pagination: properties that every item is collected in order with each page requested once, plus failure and stuck-cursor cases
