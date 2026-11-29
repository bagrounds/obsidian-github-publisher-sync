---
share: true
aliases:
  - 🤔💭🤔💭 Why We Think
title: 🤔💭🤔💭 Why We Think
URL: https://bagrounds.org/articles/why-we-think
Author:
tags:
link_analysis_model: gemini-3.1-flash-lite-preview
link_analysis_time: 2026-04-27T00:00:00Z
force_analyze_links: false
link_analysis_version: "2"
image_date: 2026-05-17T05:30:38Z
image_model: "@cf/black-forest-labs/flux-1-schnell"
image_prompt: A split-composition illustration depicting the contrast between intuitive and deliberate thought. On the left, a glowing, translucent human silhouette is filled with a chaotic, rapid-fire network of bright sparks and quick, jagged lightning lines representing fast System 1 thinking. On the right, the same silhouette is composed of an intricate, methodical web of interconnected golden geometric gears and crystalline nodes, with a slow, steady pulse of light flowing through them to represent slow System 2 reasoning. The background is a deep, atmospheric navy blue, with faint, ethereal neural pathways bridging the two halves, symbolizing the transition from instinct to analytical chain-of-thought. The overall aesthetic is clean, modern, and high-tech, using a palette of soft gold, electric blue, and deep charcoal.
updated: 2026-11-29T10:21:30
---
[Home](../index.md) > [Articles](./index.md)  
# [🤔💭🤔💭 Why We Think](https://lilianweng.github.io/posts/2025-05-01-thinking)  
![articles-why-we-think](../articles-why-we-think.jpg)  
## 🤖 AI Summary  
* 🧠 Enabling models to think longer mirrors the human dual process theory: 💨 fast (System 1) versus 🐌 slow (System 2) thinking.  
* 💻 Architectures that use more test-time computation and are trained to utilize it will perform better.  
* 💡 Chain-of-Thought (CoT) significantly increases the effective computation (flops) performed per answer token.  
* 📈 CoT allows the model to use a variable amount of compute depending on the hardness of the problem.  
* 🧩 Probabilistic models benefit from defining a latent variable $z$ to represent the free-form thought process and a visible variable $y$ as the answer.  
* 💪 Reinforcement learning on problems with automatically checkable solutions (like STEM or coding) significantly improves CoT reasoning capabilities.  
* ✂️ Test-time compute adaptively modifies the model’s output distribution through two main methods: branching and editing.  
* ✨ Parallel sampling generates multiple outputs simultaneously and uses guidance, such as 🗳️ majority vote with self-consistency, to select the best answer.  
* 📝 Sequential revision iteratively adapts responses by asking the model to reflect on and correct mistakes from the previous step.  
* 🛠️ External tool use, like code execution or Web search in ReAct, enhances reasoning by incorporating external knowledge or performing symbolic tasks.  
* 👁️ CoT provides a convenient form of interpretability by making the model's internal process visible in natural language.  
* 🛡️ Monitoring CoT can effectively detect model misbehavior, such as reward hacking, and improve adversarial robustness.  
* 🚫 CoT faithfulness is not guaranteed, as models may produce a conclusion prematurely (Early answering) before the CoT is generated.  
* 🌟 Self-taught reasoner (STaR) fixes failed attempts by generating good rationales backward, conditioned on the ground truth, to accelerate learning.  
  
## 🤔 Evaluation  
* 📢 The article presents CoT as a convenient path toward model interpretability.  
* ❌ Critically, this foundational assumption is strongly challenged by external research from highly reliable sources.  
* 📖 A paper titled Chain-of-Thought Is Not Explainability, published by the Oxford Martin AI Governance Initiative, argues that CoT rationales are frequently unfaithful and may not reflect the model's true hidden computations.  
* 🤥 CoT can create an illusion of transparency, providing a plausible but ultimately untrustworthy explanation that diverges from the internal decision process.  
* 🏥 This lack of faithfulness poses a severe risk in high-stakes domains like clinical text analysis, as noted in the arXiv paper Why Chain of Thought Fails in Clinical Text Understanding.  
* 🧠 **Topics for Further Exploration:**  
    * 🪟 Developing rigorous, verifiable methods to ensure CoT explanations genuinely reflect the model’s underlying computation, moving beyond surface-level narratives.  
    * ⚖️ Investigating the long-term trade-offs and scaling laws between allocating more resources to inference-time thinking versus increasing core model size or pretraining data.  
    * 🔬 Gaining a mechanistic understanding of how CoT arises within transformer architectures.  
  
## ❓ Frequently Asked Questions (FAQ)  
  
### 🧑‍🏫 Q: What is the dual process theory analogy for AI thinking?  
🐌 A: The analogy compares 💨 System 1 (fast, intuitive) and 🐌 System 2 (slow, deliberate) human thinking to how AI models can benefit from spending more computation time, or thinking time, on complex problems before generating a final answer.  
  
### ❓ Q: How does Chain-of-Thought (CoT) increase a model's computational resources at inference time?  
💻 A: CoT increases computational resources by compelling the language model to generate intermediate, step-by-step reasoning tokens before the final answer, effectively performing far more processing (flops) for each output token.  
  
### 💬 Q: What is the difference between parallel sampling and sequential revision for LLMs?  
🔄 A: Parallel sampling involves generating multiple potential answers simultaneously and selecting the best one, often using a majority vote or verifier. Sequential revision is an iterative process where the model is asked to intentionally reflect on and correct a previous response to improve its quality over time.  
  
### ⚠️ Q: Why is the faithfulness of a Chain-of-Thought explanation a critical concern?  
🔓 A: The faithfulness of CoT is a concern because the generated reasoning steps may be plausible but fail to truthfully reflect the model's actual internal computation or decision-making process, creating an ❌ illusion of transparency and a risk of misplaced trust.  
  
## 📚 Book Recommendations  
  
### ↔️ Similar  
* [🤔🐇🐢 Thinking, Fast and Slow](../books/thinking-fast-and-slow.md) by Daniel Kahneman: It explains the dual process theory of System 1 and System 2 thinking, which the article directly uses as a psychological analogy for model reasoning.  
* [❓➡️💡 The Book of Why: The New Science of Cause and Effect](../books/the-book-of-why.md) by Judea Pearl and Dana Mackenzie: This book focuses on the importance of causal inference and formal reasoning, the ultimate goal of improving LLM thinking and problem-solving capabilities.  
  
### 🆚 Contrasting  
* [♾️📐🎶🥨 Gödel, Escher, Bach: An Eternal Golden Braid](../books/godel-escher-bach.md) by Douglas Hofstadter: This work explores intelligence, formal systems, and self-reference from a more symbolic and philosophical perspective, contrasting with the purely statistical approach of current large language models.  
* 🤖 The Second Self: Computers and the Human Spirit by Sherry Turkle: It offers a sociological and psychological contrast, exploring how human identity and modes of thought are reflected in and contrasted with computational thinking.  
  
### 🎨 Creatively Related  
* [🤔💻🧠 Algorithms to Live By: The Computer Science of Human Decisions](../books/algorithms-to-live-by.md) by Brian Christian and Tom Griffiths: This connects computational problem-solving principles, like optimal stopping and caching, to human decision-making and practical thought processes.  
* [🔬🔄 The Structure of Scientific Revolutions](../books/the-structure-of-scientific-revolutions.md) by Thomas S. Kuhn: It discusses how intellectual frameworks (paradigms) fundamentally shift, creatively relating to how new techniques like CoT or tool use fundamentally change the capabilities and research approaches in AI.  
  
## 🦋 Bluesky    
<blockquote class="bluesky-embed" data-bluesky-uri="at://did:plc:i4yli6h7x2uoj7acxunww2fc/app.bsky.feed.post/3n3c6b7xipv2m" data-bluesky-cid="bafyreibgdswkrp3ijwm2iyztnr5gwght2ctgvlgo2zbmsbwmrioynxsgvi"><p>🤔💭🤔💭 Why We Think  
  
#AI Q: 🤔 Do you trust an AI&#39;s step by step explanation, or is it just making up a story?  
  
🐌 Slow Reasoning | 🔗 Chain-of-Thought | 💻 Inference Scaling | ⚖️  
https://bagrounds.org/articles/why-we-think</p>&mdash; <a href="https://bsky.app/profile/did:plc:i4yli6h7x2uoj7acxunww2fc?ref_src=embed">Bryan Grounds (@bagrounds.bsky.social)</a> <a href="https://bsky.app/profile/did:plc:i4yli6h7x2uoj7acxunww2fc/post/3n3c6b7xipv2m?ref_src=embed">2026-11-27T12:18:21.000Z</a></blockquote><script async src="https://embed.bsky.app/static/embed.js" charset="utf-8"></script>  
  
## 🐘 Mastodon    
<blockquote class="mastodon-embed" data-embed-url="https://mastodon.social/@bagrounds/117699227816564419/embed" style="background: #282c37; border-radius: 8px; border: 1px solid #393f4f; margin: 0; max-width: 540px; min-width: 270px; overflow: hidden; padding: 0;"> <a href="https://mastodon.social/@bagrounds/117699227816564419" target="_blank" style="align-items: center; color: #d9e1e8; display: flex; flex-direction: column; font-family: system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Oxygen, Ubuntu, Cantarell, 'Fira Sans', 'Droid Sans', 'Helvetica Neue', Roboto, sans-serif; font-size: 14px; justify-content: center; letter-spacing: 0.25px; line-height: 20px; padding: 24px; text-decoration: none;"> <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="32" height="32" viewBox="0 0 79 75"><path d="M63 45.3v-20c0-4.1-1-7.3-3.2-9.7-2.1-2.4-5-3.7-8.5-3.7-4.1 0-7.2 1.6-9.3 4.7l-2 3.3-2-3.3c-2-3.1-5.1-4.7-9.2-4.7-3.5 0-6.4 1.3-8.6 3.7-2.1 2.4-3.1 5.6-3.1 9.7v20h8V25.9c0-4.1 1.7-6.2 5.2-6.2 3.8 0 5.8 2.5 5.8 7.4V37.7H44V27.1c0-4.9 1.9-7.4 5.8-7.4 3.5 0 5.2 2.1 5.2 6.2V45.3h8ZM74.7 16.6c.6 6 .1 15.7.1 17.3 0 .5-.1 4.8-.1 5.3-.7 11.5-8 16-15.6 17.5-.1 0-.2 0-.3 0-4.9 1-10 1.2-14.9 1.4-1.2 0-2.4 0-3.6 0-4.8 0-9.7-.6-14.4-1.7-.1 0-.1 0-.1 0s-.1 0-.1 0 0 .1 0 .1 0 0 0 0c.1 1.6.4 3.1 1 4.5.6 1.7 2.9 5.7 11.4 5.7 5 0 9.9-.6 14.8-1.7 0 0 0 0 0 0 .1 0 .1 0 .1 0 0 .1 0 .1 0 .1.1 0 .1 0 .1.1v5.6s0 .1-.1.1c0 0 0 0 0 .1-1.6 1.1-3.7 1.7-5.6 2.3-.8.3-1.6.5-2.4.7-7.5 1.7-15.4 1.3-22.7-1.2-6.8-2.4-13.8-8.2-15.5-15.2-.9-3.8-1.6-7.6-1.9-11.5-.6-5.8-.6-11.7-.8-17.5C3.9 24.5 4 20 4.9 16 6.7 7.9 14.1 2.2 22.3 1c1.4-.2 4.1-1 16.5-1h.1C51.4 0 56.7.8 58.1 1c8.4 1.2 15.5 7.5 16.6 15.6Z" fill="currentColor"/></svg> <div style="color: #9baec8; margin-top: 16px;">Post by @bagrounds@mastodon.social</div> <div style="font-weight: bold;">View on Mastodon</div> </a> </blockquote> <script data-allowed-prefixes="https://mastodon.social/" async src="https://mastodon.social/embed.js"></script>