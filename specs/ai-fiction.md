# 🤖🐲 AI Fiction — Automated Fiction in Daily Reflections

## 🎯 Overview

📋 Generates a short, emoji-rich AI fiction passage for each daily reflection note.
🧠 Themes are abstracted from the day's content — frontmatter and embed sections are stripped before prompting.
🤖 Uses a Gemini model chain with retry and fallback for resilience.
🕐 Runs at 10 PM Pacific (hour 22), before the reflection-title task in the same scheduling slot.
🧩 Fully idempotent — skips if `## 🤖🐲 AI Fiction` section already exists.

## 🏗️ Architecture

### 📦 Components

| 🧩 Component | 📂 Path | 📝 Purpose |
|---|---|---|
| 📚 Library | `haskell/src/Automation/AiFiction.hs` | 🔧 Pure functions for prompt building, response parsing, and content application |
| 🧪 Tests | `haskell/test/Automation/AiFictionTest.hs` | ✅ Tests covering all pure functions |
| ⏰ Scheduler entry | `haskell/src/Automation/Scheduler.hs` | 📅 `ai-fiction` task at hour 22 Pacific with `atOrAfter` |
| 🎛️ Orchestrator | `haskell/app/RunScheduled.hs` | 🔄 `runAiFiction` — vault sync, idempotency, Gemini call, write-back |

### 🔄 Data Flow

```
⏰ Scheduler (hour 22+ Pacific)
         ↓
🎛️ runAiFiction()
         ↓
📥 Pull Obsidian vault via syncObsidianVault()
         ↓
📄 Read today's reflection note (reflections/YYYY-MM-DD.md)
         ↓
🛡️ reflectionNeedsFiction(content) → skip if ## 🤖🐲 AI Fiction exists
         ↓
🧹 stripForPrompt(content) → remove frontmatter + embed sections
         ↓
🧠 buildFictionPrompt(strippedContent) → structured Gemini prompt
         ↓
🤖 generateFiction(apiKey, models, prompt) → call Gemini with model chain
         ↓
📋 parseFictionResponse(raw) → clean and validate response
         ↓
📝 applyFiction(content, fiction) → insert section before embeds/updates
         ↓
💾 Write updated reflection + push vault
```

## ⏰ Schedule

- **Hour**: 22 Pacific (10 PM PST / PDT)
- **Semantics**: At-or-after — eligible at hour 22 and all subsequent hours until 11:59 PM Pacific
- **Ordering**: Runs BEFORE `reflection-title` in the same hour 22 slot
- **Idempotency**: Skips if `## 🤖🐲 AI Fiction` section already exists in a reflection

## 📅 Fiction Eligibility and Backfill

🗓️ A reflection note becomes eligible for AI fiction generation at 10 PM Pacific on the day of the reflection. 📋 The cutoff datetime is computed by `fictionEligibilityCutoff`:

```haskell
fictionEligibilityCutoff :: Day -> LocalTime
fictionEligibilityCutoff day = LocalTime day (TimeOfDay 22 0 0)
```

🕐 A reflection on day `D` can receive fiction whenever `currentPacificTime >= fictionEligibilityCutoff D`. 🔄 `runAiFiction` uses the shared `eligibleReflectionDays` function from `Automation.Reflection` to scan the last 5 calendar days, filtering to those whose cutoff has passed, then generates fiction for every eligible reflection that still lacks a fiction section:

```haskell
eligibleReflectionDays :: LocalTime -> (Day -> LocalTime) -> [Day]
```

🧩 `runReflectionTitle` uses the same function with `reflectionTitleCutoff` — all 5-day window and filter logic lives in one place. 🛡️ This handles midnight-crossing naturally: a run at 1 AM on day D+1 will not touch D+1's reflection (cutoff not yet reached) but will still catch D if it was missed. 🔁 If the automation was down for several days, any reflections whose 10 PM cutoff has passed will be backfilled automatically on the next run.

## ✍️ Fiction Rules

📝 The generated fiction passage follows strict formatting and creative rules:

| 📏 Rule | 📝 Detail |
|---|---|
| 🎯 Each sentence starts with an emoji | 🌟 The emoji reflects the sentence's mood or theme |
| 🚫 No quotation marks | ❌ Neither single nor double quotes allowed |
| 📐 Under 100 words | 🧮 The entire fiction passage must be concise |
| 🧵 One distinctive daily thread | 🧠 The story grows out of the single most distinctive thread in the day's topics, so every day feels its own |
| 🎙️ Engaging narrative voice | 👤 Written in first person, or tightly-scoped third person following one character, grounded in a concrete scene |
| 🚫 No stale imagery | 🪐 Avoids interchangeable abstractions (shifting sands, humming networks, woven tapestries, whispering winds) |
| ✍️ Model signature | 📌 `✍️ Written by {model}` appended after the fiction text |

## 🧹 Content Stripping

📄 Before sending the reflection to Gemini, the `stripForPrompt` function removes:
- 📋 YAML frontmatter (between `---` delimiters)
- 🐦 Embed sections: `## 🐦 Tweet`, `## 🦋 Bluesky`, `## 🐘 Mastodon`
- 🔄 Updates section: `## 🔄 Updates`
- 📖 Six word story section: `## 📖 Six Word Story`, so the fiction can never hint at the day's unrevealed answer

🎯 This focuses the model on meaningful content — readings, notes, and links — rather than metadata or social media embeds.

## 📍 Section Placement

📌 The `## 🤖🐲 AI Fiction` section is placed:
- ⬆️ **Before** embed sections (`## 🐦 Tweet`, `## 🦋 Bluesky`, `## 🐘 Mastodon`)
- ⬆️ **Before** the updates section (`## 🔄 Updates`)
- ⬇️ **After** all substantive content sections (books, blog posts, videos, etc.)

🔄 This ensures fiction is visible as authored content, not buried under embeds.

## 🤖 Model Configuration

- **Daily model rotation**: A different primary model is chosen each day from a pool of available text models, so the quality and feel of writing across models can be compared over time. Selection is a deterministic function of the calendar day (`selectFictionModelChain day fictionModelPool`), so re-runs for the same day pick the same primary model — keeping the `✍️ Written by {model}` signature line deterministic.
- **Model pool**: `gemini-2.5-flash`, `gemini-2.5-flash-lite`, `gemini-3.1-flash-lite-preview`, `gemini-3-flash-preview`, `gemini-2.0-flash`, `gemma-4-31b-it`, `gemma-4-26b-a4b-it`, `gemma-3-27b-it`. Authoritative model documentation lives at [the Gemini API model index](https://ai.google.dev/gemini-api/docs/models), [Gemini API deprecations](https://ai.google.dev/gemini-api/docs/deprecations), and [Gemma on the Gemini API](https://ai.google.dev/gemma/docs/core/gemma_on_gemini_api). Each model constructor in `Automation.Gemini` carries an inline doc URL. The `test-fiction-models` executable (and the matching `test-fiction-models.yml` workflow, triggerable from the GitHub mobile web UI) verifies every model in the pool against the live Gemini API on demand.
- **Full fallback chain**: The day's primary model is placed first, then the rest of the pool follows as fallbacks, so a rate-limited or otherwise failing model still yields fiction by falling back across all models until one works.
- **Environment override**: `FICTION_MODEL` prepends a model to the chain when set
- **Retry**: Exponential backoff (2s, 4s, 8s) on 5XX/429 errors, up to 3 retries per model
- **Fallback**: On definitive failure, proceeds to the next model in the chain

## 🔧 Key Functions

### 🧊 Pure Functions (No I/O)

| 🔧 Function | 📝 Purpose |
|---|---|
| `fictionEligibilityCutoff(day)` | 📅 Returns the `LocalTime` at which a reflection becomes eligible for fiction (10 PM Pacific on that day) |
| `fictionModelPool` | 🎲 The pool of available text models rotated through for daily comparison |
| `selectFictionModelChain(day, pool)` | 🔁 Deterministically rotate the pool by calendar day — primary model first, full pool as fallback |
| `stripForPrompt(content)` | 🧹 Remove frontmatter and embed/updates sections from reflection content |
| `reflectionNeedsFiction(content)` | 🛡️ Idempotency check — returns false if `## 🤖🐲 AI Fiction` already exists |
| `buildFictionPrompt(strippedContent)` | 🧠 Construct structured Gemini prompt with fiction rules and themes |
| `parseFictionResponse(raw)` | 📋 Clean raw model response — strip fences, validate constraints |
| `buildFictionSignature(model)` | ✍️ Build `✍️ Written by {model}` attribution line |
| `applyFiction(content, fiction, model?)` | 📝 Insert `## 🤖🐲 AI Fiction` section with optional model signature |

### 💾 I/O Functions

| 🔧 Function | 📝 Purpose |
|---|---|
| `generateFiction(apiKey, models, prompt)` | 🤖 Call Gemini with model chain, retry, and fallback |

### 🎛️ Orchestrator

| 🔧 Function | 📝 Purpose |
|---|---|
| `runAiFiction()` | 🔄 End-to-end: pull vault → check idempotency → generate → apply → push vault |

## 🛡️ Idempotency

✅ All operations are idempotent:
- 📌 `reflectionNeedsFiction` checks for the presence of `## 🤖🐲 AI Fiction` heading
- 🔄 Re-running after fiction is already inserted produces no changes
- 🚫 No duplicate fiction sections are ever created

## 🧪 Testing

🔬 Tests in `haskell/test/Automation/AiFictionTest.hs` covering:
- 📅 `fictionEligibilityCutoff`: cutoff construction, eligibility semantics (10 PM eligible, before 10 PM not eligible, midnight-crossing eligible)
- 🎲 `fictionModelPool` / `selectFictionModelChain`: pool integrity, deterministic per-day selection, daily rotation, full-pool fallback, cycle-back after pool-length days
- 🧹 `stripForPrompt`: frontmatter removal, embed section removal, updates section removal, content preservation
- 🛡️ `reflectionNeedsFiction`: detection of existing fiction section, fresh reflections
- 🧠 `buildFictionPrompt`: prompt structure, fiction rules inclusion, content forwarding
- 📋 `parseFictionResponse`: code fence stripping, whitespace normalization
- 📝 `applyFiction`: section placement before embeds, placement before updates, end-of-file placement, idempotency
