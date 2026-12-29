---
share: true
aliases:
  - 🕵️‍♀️💼👥 Agents
title: 🕵️‍♀️💼👥 Agents
URL: https://bagrounds.org/articles/agents
Author:
tags:
link_analysis_model: gemini-3.1-flash-lite-preview
link_analysis_time: 2026-04-28T00:00:00Z
force_analyze_links: false
link_analysis_version: "2"
image_date: 2026-05-15T09:13:40Z
image_model: "@cf/black-forest-labs/flux-1-schnell"
image_prompt: "A conceptual, high-tech illustration featuring a stylized, glowing neural network brain at the center, acting as a central hub. Surrounding the brain are various floating, translucent icons representing digital tools: a calculator, a globe, a magnifying glass, and a code script bracket. Faint, glowing lines of light connect the brain to these tools, illustrating a decision-making process. The background is a clean, dark navy gradient, suggesting a sophisticated digital environment. The composition is balanced and modern, using a palette of electric blue, soft white, and subtle metallic gold to represent intelligence and technical precision. The overall aesthetic is sleek, professional, and abstract, focusing on the synergy between artificial cognition and practical utility."
updated: 2026-12-29T12:23:07
---
[Home](../index.md) > [Articles](./index.md)  
# [🕵️‍♀️💼👥 Agents](https://huyenchip.com//2025/01/07/agents.html)  
![articles-agents](../articles-agents.jpg)  
  
## 🤖 AI Summary  
🤖 **Agents** are 🎯 anything that can **perceive** its environment and **act** upon that environment.  
🧠 **AI** is the **brain** that ⚙️ **processes** the task, 🗺️ **plans** a sequence of actions, and 🕵️‍♀️ **determines** whether the task has been accomplished.  
🔑 The 📈 **success** of an agent depends on the **tools** it has access to and the **strength** of its AI planner.  
  
### 🛠️ Tools  
🔌 **External tools** make an agent 🚀 vastly more capable, allowing it to both 👁️ **perceive** the environment (read-only actions) and ✍️ **act** upon it (write actions).  
📚 **Knowledge augmentation** tools 💡 augment the agent's knowledge, such as 📄 text retrievers, 🖼️ image retrievers, and 📊 SQL executors.  
🌐 **Web Browse** is an umbrella term for tools that 🌍 access the internet, preventing models from becoming ⏳ stale and enabling access to 📰 up-to-date information.  
💪 **Capability extension** tools 📈 address inherent limitations of AI models, such as ➕ calculators for math, 🧑‍💻 code interpreters for execution, and 🗣️ translators for language.  
🎨 Tools can also turn 📝 text-only or 🖼️ image-only models into 🌟 **multimodal** models by leveraging other models (e.g., DALL-E for image generation).  
  
### 🗺️ Planning  
🧠 **Foundation models** are used as **planners** to 💡 process tasks, 📊 plan action sequences, and ✅ determine task completion.  
❓ An **open question** is how well foundation models can plan, with some researchers believing autoregressive LLMs 🚫 cannot plan effectively.  
🔍 **Planning** is fundamentally a **search problem**, involving searching among different paths to a goal and predicting outcomes.  
🔙 While some argue autoregressive models cannot ↩️ backtrack, they can 🔄 revise paths or 🔄 start over if a chosen path is not promising.  
🚧 **Planning failures** can occur due to 😵 hallucinated action sequences or incorrect parameters.  
💡 **Tips for better planning** include ✍️ writing better system prompts, 📚 giving better tool descriptions, ♻️ refactoring complex functions, 🚀 using stronger models, and 🧑‍🏫 finetuning models for plan generation.  
📞 **Function calling** is the process of invoking tools, where tools are described by their execution entry point, parameters, and documentation.  
📏 **Planning granularity** refers to the level of detail in a plan; a detailed plan is harder to generate but easier to execute, while a higher-level plan is easier to generate but harder to execute.  
 hierarchical planning can circumvent this trade-off by generating high-level plans first, then more detailed plans for each sub-section.  
  
### 🚨 Agent Failure Modes and Evaluation  
📉 **Compound mistakes** mean that overall accuracy decreases as the number of steps an agent performs increases.  
💰 **Higher stakes** tasks mean failures could have more severe consequences.  
⏱️ **Efficiency** concerns relate to agents consuming significant API credits or time for multi-step tasks.  
🧐 When working with agents, it's advised to always ask the system to report what parameter values it uses for each function call and inspect these values for correctness.  
  
## 🤔 Evaluation  
The article presents a clear and concise framework for understanding AI agents, focusing on their components, capabilities, and challenges. It effectively defines agents and elaborates on the critical roles of tools and planning. The comparison with Anthropic's blog post highlights conceptual alignment while emphasizing the unique focus on planning, tool selection, and failure modes in this article.  
  
To gain a better understanding, it would be beneficial to explore:  
* ⚖️ **Real-world case studies**: 🌍 Practical examples of successful and unsuccessful agent deployments across various industries could provide deeper insights into their practical implications and limitations.  
* 📊 **Quantitative evaluation metrics**: 📏 While the article discusses failure modes, more specific quantitative metrics and benchmarks for evaluating agent performance beyond anecdotal evidence would be valuable.  
* 🔬 **Advancements in planning for LLMs**: 🧠 Further research or recent breakthroughs addressing the skepticism around LLMs' inherent planning capabilities would be an interesting area to investigate.  
  
## 📚 Book Recommendations  
* 📖 **[🤖🧠 Artificial Intelligence: A Modern Approach](../books/artificial-intelligence-a-modern-approach.md)** by Stuart Russell and Peter Norvig: A classic foundational text in AI, defining the field and intelligent agents, offering a comprehensive overview.  
* 📘 **[🤖🏗️ AI Engineering: Building Applications with Foundation Models](../books/ai-engineering-building-applications-with-foundation-models.md)** by Chip Huyen: The source from which this post is adapted, likely offering a more in-depth exploration of the topics discussed, especially the practical aspects of building AI systems.  
* **[💾⬆️🛡️ Designing Data-Intensive Applications: The Big Ideas Behind Reliable, Scalable, and Maintainable Systems](../books/designing-data-intensive-applications.md)** by Martin Kleppmann: While not directly about AI agents, this book provides essential knowledge on building robust, scalable, and reliable data systems, which are often the backbone for agents requiring extensive data access and processing.  
* **[🤔🐇🐢 Thinking, Fast and Slow](../books/thinking-fast-and-slow.md)** by Daniel Kahneman: Explores the two systems that drive the way we think, offering insights into cognitive processes that could be analogously applied to understanding how AI models "reason" and "plan," and their potential biases or limitations.  
* **[🧬👥💾 Life 3.0: Being Human in the Age of Artificial Intelligence](../books/life-3-0.md)** by Max Tegmark: Provides a broader philosophical perspective on the future of AI and its potential impact on humanity, relevant for considering the long-term implications of advanced autonomous agents.  
  
## 🦋 Bluesky    
<blockquote class="bluesky-embed" data-bluesky-uri="at://did:plc:i4yli6h7x2uoj7acxunww2fc/app.bsky.feed.post/3n5l43nckbm2v" data-bluesky-cid="bafyreiauvrup7a6jdiwbvl5ed2yw3ea7ulpw3krrprf4venfldlxvfa3zi"><p>🕵️‍♀️💼👥 Agents  
  
#AI Q: 🤖 Should autonomous AI agents handle high stakes tasks without human oversight?  
  
🤖 Machine Intelligence | 🗺️ Strategic Planning | 🛠️ Tool Augmentation  
https://bagrounds.org/articles/agents</p>&mdash; <a href="https://bsky.app/profile/did:plc:i4yli6h7x2uoj7acxunww2fc?ref_src=embed">Bryan Grounds (@bagrounds.bsky.social)</a> <a href="https://bsky.app/profile/did:plc:i4yli6h7x2uoj7acxunww2fc/post/3n5l43nckbm2v?ref_src=embed">2026-12-26T12:23:47.000Z</a></blockquote><script async src="https://embed.bsky.app/static/embed.js" charset="utf-8"></script>  
  
## 🐘 Mastodon    
<blockquote class="mastodon-embed" data-embed-url="https://mastodon.social/@bagrounds/117869575337209103/embed" style="background: #282c37; border-radius: 8px; border: 1px solid #393f4f; margin: 0; max-width: 540px; min-width: 270px; overflow: hidden; padding: 0;"> <a href="https://mastodon.social/@bagrounds/117869575337209103" target="_blank" style="align-items: center; color: #d9e1e8; display: flex; flex-direction: column; font-family: system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Oxygen, Ubuntu, Cantarell, 'Fira Sans', 'Droid Sans', 'Helvetica Neue', Roboto, sans-serif; font-size: 14px; justify-content: center; letter-spacing: 0.25px; line-height: 20px; padding: 24px; text-decoration: none;"> <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="32" height="32" viewBox="0 0 79 75"><path d="M63 45.3v-20c0-4.1-1-7.3-3.2-9.7-2.1-2.4-5-3.7-8.5-3.7-4.1 0-7.2 1.6-9.3 4.7l-2 3.3-2-3.3c-2-3.1-5.1-4.7-9.2-4.7-3.5 0-6.4 1.3-8.6 3.7-2.1 2.4-3.1 5.6-3.1 9.7v20h8V25.9c0-4.1 1.7-6.2 5.2-6.2 3.8 0 5.8 2.5 5.8 7.4V37.7H44V27.1c0-4.9 1.9-7.4 5.8-7.4 3.5 0 5.2 2.1 5.2 6.2V45.3h8ZM74.7 16.6c.6 6 .1 15.7.1 17.3 0 .5-.1 4.8-.1 5.3-.7 11.5-8 16-15.6 17.5-.1 0-.2 0-.3 0-4.9 1-10 1.2-14.9 1.4-1.2 0-2.4 0-3.6 0-4.8 0-9.7-.6-14.4-1.7-.1 0-.1 0-.1 0s-.1 0-.1 0 0 .1 0 .1 0 0 0 0c.1 1.6.4 3.1 1 4.5.6 1.7 2.9 5.7 11.4 5.7 5 0 9.9-.6 14.8-1.7 0 0 0 0 0 0 .1 0 .1 0 .1 0 0 .1 0 .1 0 .1.1 0 .1 0 .1.1v5.6s0 .1-.1.1c0 0 0 0 0 .1-1.6 1.1-3.7 1.7-5.6 2.3-.8.3-1.6.5-2.4.7-7.5 1.7-15.4 1.3-22.7-1.2-6.8-2.4-13.8-8.2-15.5-15.2-.9-3.8-1.6-7.6-1.9-11.5-.6-5.8-.6-11.7-.8-17.5C3.9 24.5 4 20 4.9 16 6.7 7.9 14.1 2.2 22.3 1c1.4-.2 4.1-1 16.5-1h.1C51.4 0 56.7.8 58.1 1c8.4 1.2 15.5 7.5 16.6 15.6Z" fill="currentColor"/></svg> <div style="color: #9baec8; margin-top: 16px;">Post by @bagrounds@mastodon.social</div> <div style="font-weight: bold;">View on Mastodon</div> </a> </blockquote> <script data-allowed-prefixes="https://mastodon.social/" async src="https://mastodon.social/embed.js"></script>