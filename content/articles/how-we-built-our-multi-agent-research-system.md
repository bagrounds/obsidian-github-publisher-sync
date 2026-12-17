---
share: true
aliases:
  - 🤖🧠👨‍💻🏗️ How we built our multi Agent research system
title: 🤖🧠👨‍💻🏗️ How we built our multi Agent research system
URL: https://bagrounds.org/articles/how-we-built-our-multi-agent-research-system
Author:
tags:
link_analysis_model: gemini-3.1-flash-lite-preview
link_analysis_time: 2026-04-28T00:00:00Z
force_analyze_links: false
link_analysis_version: "2"
image_date: 2026-05-16T00:42:59Z
image_model: "@cf/black-forest-labs/flux-1-schnell"
image_prompt: A minimalist, isometric illustration featuring a central, glowing lead node connected by thin, luminous data lines to a constellation of smaller, satellite-like AI agents. The agents are arranged in a circular, collaborative formation against a deep navy blue background. Each satellite agent is casting soft, distinct beams of light toward a central, holographic document or research file, representing the synthesis of information. The aesthetic is clean and futuristic, utilizing a palette of electric blue, soft teal, and sharp white. The visual composition emphasizes a hub-and-spoke architecture, suggesting parallel processing and interconnected intelligence, with subtle geometric nodes pulsating to convey dynamic movement and activity.
updated: 2026-12-16T12:18:14
---
[Home](../index.md) > [Articles](./index.md)  
# [🤖🧠👨‍💻🏗️ How we built our multi Agent research system](https://www.anthropic.com/engineering/multi-agent-research-system)  
![articles-how-we-built-our-multi-agent-research-system](../articles-how-we-built-our-multi-agent-research-system.jpg)  
## 🤖 AI Summary  
* 🧠 **The multi-agent research system** is an architecture developed by Anthropic that uses multiple Claude agents to explore complex topics.  
* 💡 **A lead agent** plans a research process based on user queries, then creates parallel subagents to search for information simultaneously.  
* ⚖️ **This system excels at "breadth-first" queries** that require pursuing multiple independent directions at once, a flexible approach that mirrors how humans conduct research.  
* 📈 **The system with Claude Opus 4** as the lead agent and Claude Sonnet 4 subagents outperformed a single-agent Claude Opus 4 by 90.2% on internal evaluations.  
* ⚙️ **Performance variance is primarily explained by token usage**, which accounts for 80% of the performance, with the number of tool calls and model choice making up the rest.  
  
## 🤔 Evaluation  
* 🧐 While the Anthropic system demonstrates impressive performance gains by distributing work across multiple agents, it's worth considering other approaches.  
* 📚 Some research focuses on creating **highly capable single agents** with larger context windows and more sophisticated reasoning abilities, rather than a multi-agent structure.  
* ⚖️ Another perspective is to explore **hybrid models** that combine single-agent depth with multi-agent breadth, allowing for a more nuanced approach.  
* ❓ Further topics to explore for a better understanding include the **cost-benefit analysis** of token usage for different problem types, the **trade-offs between parallel and sequential processing** in AI agents, and the **potential for emergent behaviors** or unintended consequences in complex multi-agent systems.  
  
## 📚 Book Recommendations  
  
#### 🧠 Similar Perspectives: Multi-Agent and Emergent Systems  
  
* 🤖 **Vehicles: Experiments in Synthetic Psychology** by Valentino Braitenberg: This classic book provides simple, elegant thought experiments on how complex, seemingly intelligent behaviors can emerge from the interactions of a few simple rules, offering a foundational perspective on bottom-up system design similar to a multi-agent approach.  
* 🐢 **Turtles, Termites, and Traffic Jams** by Mitchel Resnick: This book explores the power of decentralized systems and emergent phenomena. It shows how simple agents following local rules can collectively produce sophisticated patterns, a core concept behind multi-agent systems.  
  
#### ⚖️ Contrasting Perspectives: Single-Agent and Philosophical Approaches  
  
* **[🧠💻🤖 Deep Learning](../books/deep-learning.md)** by Ian Goodfellow, Yoshua Bengio, and Aaron Courville: This is a foundational textbook on the opposing paradigm of deep neural networks. It focuses on single, large models that learn complex representations from data, representing a contrasting "single-agent" approach to AI.  
* **[🤖⚠️📈 Superintelligence: Paths, Dangers, Strategies](../books/superintelligence-paths-dangers-strategies.md)** by Nick Bostrom: This book contrasts with the multi-agent approach by focusing on the risks and ethical considerations of building a singular, highly intelligent AI, including the potential for complex systems to act in ways that are misaligned with human intentions.  
* 💻 **The Master Algorithm** by Pedro Domingos: This book provides a broad overview of different machine learning paradigms, offering a wider context on the various ways AI systems can be designed to learn and solve problems, beyond just a multi-agent architecture.  
* 🧘 **I Am a Strange Loop** by Douglas Hofstadter: A contrasting perspective that delves into the nature of consciousness and self-awareness, offering a philosophical counterpoint to the purely functional and technical approach of building an AI research system.  
  
#### 💡 Creatively Related: Analogies from Other Fields  
  
* **[👤🧬 The Selfish Gene](../books/the-selfish-gene.md)** by Richard Dawkins: While not about AI, it offers a foundational understanding of how independent agents (genes) interact to produce complex, emergent behaviors in biological systems, which is a great creative analogy for a multi-agent AI system.  
* **[♾️📐🎶🥨 Gödel, Escher, Bach: An Eternal Golden Braid](../books/godel-escher-bach.md)** by Douglas Hofstadter: A deeply creative recommendation, this book explores how complex, hierarchical systems and emergent properties arise from simple, self-referential rules. It is a masterpiece that provides a philosophical and logical framework for understanding complex systems like multi-agent AI.  
* 💰 **The Wealth of Nations** by Adam Smith: This classic economic text introduces the idea of the "invisible hand," where individual agents (people) pursuing their own interests can lead to a coherent, functional system (a market). This concept is a powerful analogy for how decentralized, multi-agent AI systems can achieve a collective goal.  
  
## 🦋 Bluesky    
<blockquote class="bluesky-embed" data-bluesky-uri="at://did:plc:i4yli6h7x2uoj7acxunww2fc/app.bsky.feed.post/3n4jlgk3cuq2h" data-bluesky-cid="bafyreia2hhhrjq6heu5e34yquoojnq5hwarsr734b6dflnr45p27yengzu"><p>🤖🧠👨‍💻🏗️ How we built our multi Agent research system  
  
#AI Q: 🤖 Is it better to have one brilliant AI or a team of specialized agents?  
  
🐢 Decentralized Logic | 🧠 Synthetic Psychology | ⚡ Token Optimization  
https://bagrounds.org/articles/how-we-built-our-multi-agent-research-system</p>&mdash; <a href="https://bsky.app/profile/did:plc:i4yli6h7x2uoj7acxunww2fc?ref_src=embed">Bryan Grounds (@bagrounds.bsky.social)</a> <a href="https://bsky.app/profile/did:plc:i4yli6h7x2uoj7acxunww2fc/post/3n4jlgk3cuq2h?ref_src=embed">2026-12-13T04:27:48.000Z</a></blockquote><script async src="https://embed.bsky.app/static/embed.js" charset="utf-8"></script>  
  
## 🐘 Mastodon    
<blockquote class="mastodon-embed" data-embed-url="https://mastodon.social/@bagrounds/117795946125457446/embed" style="background: #282c37; border-radius: 8px; border: 1px solid #393f4f; margin: 0; max-width: 540px; min-width: 270px; overflow: hidden; padding: 0;"> <a href="https://mastodon.social/@bagrounds/117795946125457446" target="_blank" style="align-items: center; color: #d9e1e8; display: flex; flex-direction: column; font-family: system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Oxygen, Ubuntu, Cantarell, 'Fira Sans', 'Droid Sans', 'Helvetica Neue', Roboto, sans-serif; font-size: 14px; justify-content: center; letter-spacing: 0.25px; line-height: 20px; padding: 24px; text-decoration: none;"> <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="32" height="32" viewBox="0 0 79 75"><path d="M63 45.3v-20c0-4.1-1-7.3-3.2-9.7-2.1-2.4-5-3.7-8.5-3.7-4.1 0-7.2 1.6-9.3 4.7l-2 3.3-2-3.3c-2-3.1-5.1-4.7-9.2-4.7-3.5 0-6.4 1.3-8.6 3.7-2.1 2.4-3.1 5.6-3.1 9.7v20h8V25.9c0-4.1 1.7-6.2 5.2-6.2 3.8 0 5.8 2.5 5.8 7.4V37.7H44V27.1c0-4.9 1.9-7.4 5.8-7.4 3.5 0 5.2 2.1 5.2 6.2V45.3h8ZM74.7 16.6c.6 6 .1 15.7.1 17.3 0 .5-.1 4.8-.1 5.3-.7 11.5-8 16-15.6 17.5-.1 0-.2 0-.3 0-4.9 1-10 1.2-14.9 1.4-1.2 0-2.4 0-3.6 0-4.8 0-9.7-.6-14.4-1.7-.1 0-.1 0-.1 0s-.1 0-.1 0 0 .1 0 .1 0 0 0 0c.1 1.6.4 3.1 1 4.5.6 1.7 2.9 5.7 11.4 5.7 5 0 9.9-.6 14.8-1.7 0 0 0 0 0 0 .1 0 .1 0 .1 0 0 .1 0 .1 0 .1.1 0 .1 0 .1.1v5.6s0 .1-.1.1c0 0 0 0 0 .1-1.6 1.1-3.7 1.7-5.6 2.3-.8.3-1.6.5-2.4.7-7.5 1.7-15.4 1.3-22.7-1.2-6.8-2.4-13.8-8.2-15.5-15.2-.9-3.8-1.6-7.6-1.9-11.5-.6-5.8-.6-11.7-.8-17.5C3.9 24.5 4 20 4.9 16 6.7 7.9 14.1 2.2 22.3 1c1.4-.2 4.1-1 16.5-1h.1C51.4 0 56.7.8 58.1 1c8.4 1.2 15.5 7.5 16.6 15.6Z" fill="currentColor"/></svg> <div style="color: #9baec8; margin-top: 16px;">Post by @bagrounds@mastodon.social</div> <div style="font-weight: bold;">View on Mastodon</div> </a> </blockquote> <script data-allowed-prefixes="https://mastodon.social/" async src="https://mastodon.social/embed.js"></script>