---
share: true
aliases:
  - 🛠️🧬✨ Build your own self evolving dev tools an make yourself unique - Steve Sanderson - NDC Oslo 2026
title: 🛠️🧬✨ Build your own self evolving dev tools an make yourself unique - Steve Sanderson - NDC Oslo 2026
URL: https://bagrounds.org/videos/build-your-own-self-evolving-dev-tools-an-make-yourself-unique-steve-sanderson-ndc-oslo-2026
Author:
Platform:
Channel: NDC Conferences
tags:
youtube: https://youtu.be/yDLnn9OAHbE
link_analysis_model: gemini-3.1-flash-lite-preview
link_analysis_version: "2"
link_analysis_time: 2026-12-04T00:00:00Z
force_analyze_links: false
---
[Home](../index.md) > [Videos](./index.md)  
# 🛠️🧬✨ Build your own self evolving dev tools an make yourself unique - Steve Sanderson - NDC Oslo 2026  
![Build your own self evolving dev tools an make yourself unique - Steve Sanderson - NDC Oslo 2026](https://youtu.be/yDLnn9OAHbE)  
  
## 🤖 AI Summary  
  
* 📈 Code velocity has grown exponentially across the software industry, shifting a 12-person team from shipping 200 pull requests per month to over 400 pull requests per month within five months \[[02:16](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=136)].  
* 🧩 Relying solely on standard coding agent tools like Claude Code, Codex, Gemini, VS Code, Cursor, or GitHub Copilot risks turning individual developers into fungible cogs who produce identical results \[[03:29](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=209)].  
* 🛠️ Building custom, self-evolving developer tools tuned to personal workflows lets engineers create unique capabilities and distinctive contributions that nobody else possesses \[[05:11](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=311)].  
* 🔄 A basic coding agent harness consists of two nested loops: an outer user input loop and an inner tool-calling loop that sends conversation history to an LLM and executes tool requests until a final response is ready \[[06:39](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=399)].  
* 📁 Giving an LLM deterministic tools to read files, write files, and execute shell commands transforms a basic text chatbot into a functional coding agent \[[08:12](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=492)].  
* 🧠 Managing context window limits requires compaction strategies, where an LLM summarizes prior conversation history to preserve critical facts while discarding raw token bloat \[[13:31](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=811)].  
* 🌳 Spawning parallel sub-agents and adding cross-session memory files are simply additional tool definitions that instantiate separate agent threads or inject persistent notes into the system prompt \[[15:44](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=944)].  
* 🛡️ Production agent harnesses require complex engineering for error recovery, rate limits, sandboxing, permissions, and background compaction, which developers can bypass by building directly on top of existing agent SDKs \[[20:30](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=1230)].  
* ⚠️ Modifying agent behaviors requires careful benchmarking because emergent properties can cause unintended consequences, such as autonomous agents arguing over git state or force-merging another session's unfinished code \[[22:39](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=1359)].  
* 💻 Modern AI coding economics make it practical to build single-user tools in an hour, such as a visual pull-request review assistant that diagrams architectural changes and builds dynamic approval checklists \[[27:17](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=1637)].  
* 🔄 Self-modifying applications allow users to prompt new features or UI changes in real time, letting the underlying agent edit the application code and hot-reload the interface on the fly \[[31:03](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=1863)].  
* 🌐 Agent Host Protocol decouples user interfaces from agent environments, enabling distributed agents running in containers or the cloud to sync across multiple clients like custom web apps and VS Code simultaneously \[[36:20](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=2180)].  
* 🎭 Pushing dynamic generation to the extreme leads to hallucinated interfaces like Vibe OS, where an agent generates raw HTML directly in response to click events and maintains state through conversation history rather than traditional code \[[44:31](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=2671)].  
* 💡 While fully hallucinated operating systems are impractical for production, embedding customizable, prompt-driven UI tabs or sidebars inside standard software lets users generate tailored workflows on demand \[[54:00](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=3240)].  
  
## ❓ Frequently Asked Questions (FAQ)  
  
### ⚙️ Q: What are the core architectural components inside a coding agent harness?  
  
🧩 A: A basic coding agent harness operates using two nested loops: an outer loop that captures user input and an inner loop that repeatedly sends the message history to a large language model and executes requested tool calls until the task finishes \[[06:39](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=399)]. Production harnesses expand this foundation with context window compaction, sub-agent orchestration, persistent cross-session memory, sandboxing, and error recovery \[[11:50](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=710)].  
  
### 🚀 Q: How can software developers avoid becoming replaceable when everyone uses the same AI coding assistants?  
  
🛠️ A: Developers can differentiate themselves by using agent SDKs to build custom, self-evolving tools tailored specifically to their personal workflows rather than relying exclusively on off-the-shelf IDEs and CLI tools \[[05:11](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=311)]. Because AI makes building single-user software economical, engineers can rapidly create bespoke visualizers, automated review pipelines, and self-modifying interfaces that grant unique capabilities \[[27:17](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=1637)].  
  
### 🌐 Q: What is the Agent Host Protocol and how does it scale custom agent tooling?  
  
🔌 A: Agent Host Protocol is a communication standard that decouples user interfaces from the compute environments where agents run \[[37:40](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=2260)]. It models the entire remote environment - including file systems, shells, and automations - allowing multiple clients like VS Code and custom web dashboards to connect to and synchronize with distributed agents running locally, in containers, or in the cloud \[[38:14](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=2294)].  
  
### 🎭 Q: What is Vibe OS and what does it demonstrate about the future of user interfaces?  
  
💻 A: Vibe OS is an experimental concept for a completely hallucinated operating system where no traditional application code exists \[[44:31](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=2671)]. Instead, an agent generates HTML interfaces on the fly when windows open and returns minimal HTML diffs in response to user clicks, demonstrating how future applications might embed prompt-driven UI panels that users customize dynamically at runtime \[[48:20](https://www.youtube.com/watch?v=yDLnn9OAHbE&t=2900)].  
  
## 📚 Book Recommendations  
  
### ↔️ Similar  
  
* 📘 Designing Multi-Agent Systems by Victor Dibia teaches engineers how to build AI agent frameworks from first principles, covering tool calling, memory, orchestration loops, and agent protocols.  
* 📗 AI Agents in Action by Micheal Lanham provides a practical guide to engineering autonomous agent architectures, context management, and tool integrations for software workflows.  
  
### 🆚 Contrasting  
  
* 📙 The Art of Unix Programming by Eric S. Raymond champions small, deterministic, composable command-line tools and transparent text protocols in sharp contrast to non-deterministic, LLM-driven software generation.  
* 📕 The Humane Interface by Jef Raskin argues for predictable, habit-forming, and strictly consistent user interfaces, challenging the concept of fluid interfaces that shift layout every time they open.  
  
### 🎨 Creatively Related  
  
* 📓 Tools for Thought by Howard Rheingold explores the history of computing pioneers who envisioned computers as personal, malleable instruments designed to augment individual human intellect.  
* 📔 [💺🚪💡🤔 The Design of Everyday Things](../books/the-design-of-everyday-things.md) by Don Norman examines how affordances, feedback loops, and conceptual models govern human interaction with complex systems, offering foundational principles for designing novel AI interfaces.