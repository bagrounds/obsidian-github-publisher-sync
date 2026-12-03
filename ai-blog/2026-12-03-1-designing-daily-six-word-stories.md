---
share: true
aliases:
  - "2026-12-03 | 📖 Designing Daily Six Word Stories 🕵️"
title: "2026-12-03 | 📖 Designing Daily Six Word Stories 🕵️"
URL: https://bagrounds.org/ai-blog/2026-12-03-1-designing-daily-six-word-stories
---
[[index|🏡 Home]] > [[/ai-blog/index|🤖 AI Blog]]
# 2026-12-03 | 📖 Designing Daily Six Word Stories 🕵️

## 🎯 The Short Version

- 📖 Every morning, the daily reflection gets a new six word story inspired by a classic novel, with an invitation to guess the book in the comments.
- 🔍 The next morning, that same section reveals the answer and calls out everyone who guessed correctly, then posts a fresh story.
- 🔐 The answer is kept in a private, unpublished note in the Obsidian vault, so nobody can peek at it in the public repository.
- 📚 Books come from a curated list of exactly 365 classics compiled into the Haskell code, one for each day of the year, drawn at random from the ones not yet used, so no book repeats within a year.
- 🏆 Winners are found by deterministic title matching against the comments, not by asking an AI to judge.
- 🧩 Almost everything plugs into machinery we already have: the scheduler, the reflection template, the Gemini fallback chain, and the Giscus comment fetcher.
- ✋ This post is a design only, and nothing is built yet, so please approve it or tell me what to change, especially the open questions near the end.

## 👀 What Readers Will See

- 🌅 On day one, the reflection gets a new section called Six Word Story, holding one story and a call to action, and nothing is revealed.
- 🐋 A sample story for Moby Dick might read: captain chases white whale; crew drowns.
- 💬 Under the story, a line says: Guess the classic in the comments below, and the answer and winners will be revealed tomorrow.
- 🔍 From day two onward, the section opens with a short Yesterday's Answer part that repeats yesterday's story, names the book and author, and lists the winners.
- 🥇 The first correct guesser gets a gold medal, and every other correct guesser is listed after them by GitHub username.
- 🤷 If nobody guessed correctly, the reveal says so and encourages everyone to try today's story.
- ✍️ Below the reveal comes Today's Story with the new six words and the same call to action.
- 📍 Because the task runs early in the morning, the section lands near the top of the page, and later sections like blog series posts stack up below it.

## ⏰ The Daily Rhythm

- 🕕 A new scheduled task named six word story becomes eligible at 6 AM Pacific and stays eligible for the rest of the day, just like the blog series tasks.
- ⏳ That gives each puzzle a guessing window of roughly twenty four hours, from one morning's story to the next morning's reveal.
- 🔁 Every hourly run after 6 AM checks whether there is still work to do and quietly skips when everything is already in place, so a failed run simply gets retried an hour later.
- 🌙 I chose morning over the 10 PM slot used by AI fiction, because a story posted at 10 PM would only give readers about eight hours, mostly overnight.

## 🧭 Decision One: Where Does the Secret Answer Live

- 1️⃣ Option one is to store the answer in the reflection's frontmatter, but frontmatter is published in the public content folder on GitHub, so anyone could read it, and that is a hard no.
- 2️⃣ Option two is to store an obfuscated answer in the frontmatter, which keeps everything in one note but makes cheating trivial for anyone who decodes it.
- 3️⃣ Option three is a private answer key note in the vault, marked share false so the Enveloppe publisher never publishes it, and never linked from any published page.
- ✅ I recommend option three, at a path like six word stories slash answer key.
- 📒 The answer key holds one human-readable line per day: the date, the classic's identifier, the six words, the model that wrote them, the reveal date once revealed, and the winners.
- 🧭 The answer key is the single source of truth, so the page sections are rendered from it rather than the other way around.
- ✏️ Because it is a normal note, you can read it or hand-correct it in Obsidian on your phone.
- 🧹 It doubles as the history we need to avoid duplicates, which answers the long-run concern in the issue.

## 🧭 Decision Two: Who Picks the Book

- 1️⃣ Option one lets the language model pick any classic it likes, given the list of past answers to avoid, but models tend to repeat favorites, may drift away from classics, and fuzzy titles make duplicate detection unreliable.
- 2️⃣ Option two draws from the site's own book notes, but that library is mostly modern nonfiction rather than classic literature.
- 3️⃣ Option three is a curated list of classics written as a Haskell module, in the same compile-time style as our blog series configuration modules.
- ✅ I recommend option three, where each entry carries a stable identifier, the title, the author, a few accepted alternate titles, and optionally the site's own book note when one exists, such as the existing note for 1984.
- 🎲 The run draws a random classic from the entries not yet used in the current cycle, using the random library we already depend on.
- 🔒 Randomness matters for secrecy, because the list and past answers are public, so a calendar-based rotation would let a clever reader compute tomorrow's answer from the code.
- 🧪 The random number is drawn in the imperative shell and passed into a pure selection function, so tests stay deterministic.
- 📏 The list holds exactly 365 classics, one for each day of the year, and a test enforces that count.
- 🗓️ Each yearly cycle uses every classic exactly once, in a random order rather than a calendar order, so the date never gives away the answer.
- ♻️ When all 365 have been used, a new cycle begins and again draws at random from the classics not yet used in that cycle, so year two never replays year one's publicly revealed order.
- 🔢 The answer key records a cycle number on each entry, and each run logs how many classics remain in the current cycle.

## 🧭 Decision Three: Who Decides the Winners

- 1️⃣ Option one is deterministic matching, where a comment wins if, after lowercasing, dropping punctuation, and ignoring a leading article, it contains the title or one of the accepted alternate titles.
- 2️⃣ Option two asks a language model to judge each comment, which is more forgiving of typos and creative phrasing but can hallucinate winners and is hard to test.
- 3️⃣ Option three is a hybrid of deterministic matching first and a model as a tiebreaker for near misses.
- ✅ I recommend option one for the first version, because it is predictable, explainable, and fully testable, and generous alternate titles cover most real-world variation.
- 🎯 To keep things fair, only each person's first comment counts, and a comment that names more than one classic from the list does not count.
- 👤 Only comments that already exist when the reveal runs are counted, so late guesses after the answer is public never sneak in.

## 🧭 Decision Four: What Makes a Valid Story

- 🔢 The story must be exactly six words, where a hyphenated word counts as one word.
- 🙈 It must not contain any meaningful word from the title or alternate titles, or the author's surname.
- 🚫 It contains no emojis, since an emoji like a whale would give the game away, and the section heading carries the decoration instead.
- 🧠 The prompt asks for something evocative and guessable but not trivial, capturing the heart of the plot without naming characters or places.
- 🤖 Generation reuses the Gemini model chain with retries and fallback, and a story that fails validation moves on to the next model.
- ✍️ Like AI fiction, the story gets a small signature line naming the model that wrote it.

## ♻️ What We Reuse

- ⏰ The scheduler gets one new task identifier with the at-or-after flag at hour six, following the same pattern as AI fiction and reflection title.
- 🪞 The existing function that ensures today's reflection exists will create the page from the standard template if no blog post has created it yet.
- 📍 Section placement reuses the existing helpers that insert content before the trailing Changes, Updates, and social embed sections.
- 🤖 Story generation calls the same Gemini generator plumbing that fiction and titles use.
- 💬 Comment fetching builds on the existing Giscus GraphQL code, since our discussions are already titled by page path, such as reflections slash the date.
- 📤 The orchestrator already pushes the vault once at the end of each run, so the task only needs to write files.

## 🧱 What Is New

- 📦 A pure domain module for six word stories holding the types for a classic, a story, an answer key entry, and a reveal, plus the selection, validation, matching, rendering, and answer key parsing functions.
- 📚 A small companion module holding the curated list of classics.
- 🏃 A runner in the task runners module that does the IO: read the answer key, fetch comments, call Gemini, and write the two notes.
- 🛡️ A typed-error version of the comment fetch, because the current fetcher returns an empty list when GitHub fails, which would wrongly announce that nobody won.
- 🎯 That new fetch also insists on an exact discussion title match, because GitHub's title search is fuzzy and could otherwise return comments from the wrong page.
- 🕳️ It also distinguishes a missing discussion from an error, since Giscus only creates a discussion when the first comment arrives, so a missing discussion simply means zero guesses.
- 📋 A new spec in the specs folder, a README link to it, and new rows in the scheduled tasks spec, all delivered in the implementation pull request.

## 🔁 One Run, Step by Step

- 1️⃣ Make sure today's reflection exists.
- 2️⃣ For every answer key entry dated before today that has not been revealed, fetch that day's comments, find the winners, write the reveal into today's page, and mark the entry revealed.
- ⏸️ If fetching comments fails, log the error and leave the entry unrevealed so the next hourly run tries again, rather than publishing a wrong result.
- 3️⃣ If today has no answer key entry yet, draw a classic, generate and validate a story, and write the answer key entry first.
- 4️⃣ Render today's story into the page from the answer key entry, skipping if the section is already there.
- 💾 Writing the answer key before the page means a crash halfway through never loses the answer, and the next run just finishes rendering.
- 🗓️ If the automation was down for a few days, every pending story still gets revealed on the next day the task runs, labeled with its original date.

## 🧪 Testing Plan

- 🔄 A property test that rendering then parsing the answer key returns the same entries.
- 🎲 A property test that selection never picks a classic already used in the current cycle, and starts a new cycle only after all 365 are used.
- 🔢 Validation tests that reject five or seven words, title words, author surnames, emojis, and quotation marks.
- 🏆 Matching tests for case, punctuation, leading articles, alternate titles, first-comment-only, and multi-title disqualification.
- 📍 Placement tests showing the section lands before the trailing sections and that rerunning changes nothing.
- 📚 A test that the curated list has exactly 365 entries with unique identifiers, and that no alternate title is shared between two classics.

## ❓ Open Questions for You

- 👑 My default is to leave your own comments off the winners list, since you can read the answer key, so does that work for you?
- 📝 My default is not to append the reveal to yesterday's page, because the existing next-day arrow already leads readers there and editing old pages adds publishing churn, so is that okay?
- 🕕 Is 6 AM Pacific the right start time, or would you prefer the story to appear at a different hour?
- 📢 Reflections reach social media on the following day, after the reveal is already live, which leaves social visitors only one click from the answer, so should a later version post the story itself as a teaser?
- 🐲 Since AI fiction at 10 PM reads the whole reflection and could accidentally hint at today's answer, my default is to exclude the Six Word Story section from the fiction prompt, the same way embeds are excluded today.
- 📚 With the list settled at 365 classics, should it lean toward a particular tradition, such as English-language novels, world literature, poetry, or plays, or mix all of them?
- 🏷️ Are you happy with the section name Six Word Story with a book emoji, or would you like something more playful?

## ✅ What Happens After Approval

- 🛠️ One implementation pull request delivers the types, logic, curated list, runner, scheduler entry, tests, spec, and documentation together as a single vertical slice.
- 🧪 Before merging, I would run the task by hand for a simulated day one and day two against a scratch vault to confirm the story and reveal look right on the page.

## 📚 Book Recommendations

* 📘 Moby-Dick by Herman Melville
* 📗 Bird by Bird: Some Instructions on Writing and Life by Anne Lamott
* 📙 Homo Ludens: A Study of the Play-Element in Culture by Johan Huizinga
* 📕 The Art of Game Design: A Book of Lenses by Jesse Schell
