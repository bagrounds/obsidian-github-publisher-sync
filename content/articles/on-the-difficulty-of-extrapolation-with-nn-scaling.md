---
share: true
aliases:
  - 📈❓📏🤖 On the Difficulty of Extrapolation with NN Scaling
title: 📈❓📏🤖 On the Difficulty of Extrapolation with NN Scaling
URL: https://bagrounds.org/articles/on-the-difficulty-of-extrapolation-with-nn-scaling
Author:
tags:
link_analysis_model: gemini-3.1-flash-lite-preview
link_analysis_time: 2026-04-27T00:00:00Z
force_analyze_links: false
link_analysis_version: "2"
image_date: 2026-05-16T13:45:20Z
image_model: "@cf/black-forest-labs/flux-1-schnell"
image_prompt: A minimalist, high-contrast illustration featuring a series of glowing, interconnected nodes representing a neural network. The network structure is depicted as a landscape of peaks and valleys, with a bright, clean line graph overlaid on top. The graph begins as a smooth, ascending curve that suddenly diverges into a jagged, chaotic path as it moves toward the right edge of the frame, symbolizing the unpredictability of extrapolation. The color palette uses deep navy and charcoal backgrounds with vibrant neon cyan and amber accents for the lines and nodes. A subtle, misty grid pattern fades into the background to suggest a technical, mathematical environment, while soft light glows from the junction points to convey the complexity of hyperparameter optimization.
updated: 2027-01-02T12:25:37
---
[Home](../index.md) > [Articles](./index.md)  
# [📈❓📏🤖 On the Difficulty of Extrapolation with NN Scaling](https://lukemetz.com/difficulty-of-extrapolation-nn-scaling)  
![articles-on-the-difficulty-of-extrapolation-with-nn-scaling](../articles-on-the-difficulty-of-extrapolation-with-nn-scaling.jpg)  
## 🤖 AI Summary  
* 📉 The article highlights that while scaling laws can predict performance, "this can be misleading in practice if not done carefully."  
* 💡 An example is provided using "an MLP trained on ImageNet, showing how a naive extrapolation of performance based on a fixed learning rate dramatically underperforms predictions for larger models."  
* ⚙️ The core issue identified is "that as model size increases, optimal hyperparameters, such as the learning rate, can change significantly."  
* ⬇️ The article demonstrates "that larger models require smaller learning rates to achieve better performance, and failing to account for this can lead to costly mistakes in real-world scenarios."  
* ❓ It emphasizes that "while some scaling relationships for hyperparameters can be modeled, there are many other factors (e.g., learning rate schedules, optimization parameters, architecture decisions, initialization) that could also change with scale, making a full understanding of how every aspect of a model changes with scale seem impossible."  
* 📈 The author suggests that "scaling laws can be used to predict best-case performance, and deviations from this can signal that something is not tuned properly."  
* ⚠️ The article concludes by stressing "the importance of balancing the use of scaling laws for extrapolation with actual evaluation at larger scales to avoid expensive errors."  
  
## 🤔 Evaluation  
* ⚖️ This perspective emphasizes the practical challenges of scaling deep learning models, particularly the dynamic nature of optimal hyperparameters.  
* 🧐 It contrasts with purely theoretical scaling law discussions by highlighting real-world pitfalls like suboptimal learning rates.  
* 🔬 To better understand this topic, it would be beneficial to explore research on adaptive learning rate optimizers, and comprehensive studies on how various hyperparameters interact with model scale in different architectures and tasks.  
* 💡 Additionally, investigating the economic implications of such "expensive errors" in large-scale AI development could provide further insight.  
  
## 📚 Book Recommendations  
* [🧠💻🤖 Deep Learning](../books/deep-learning.md) by Ian Goodfellow, Yoshua Bengio, and Aaron Courville: A foundational text that covers the theoretical and practical aspects of deep learning, including optimization and hyperparameter tuning.  
* The Hundred-Page Machine Learning Book by Andriy Burkov: A concise introduction to machine learning concepts, providing a good overview of the challenges in model training and deployment.  
* [🤖⚙️🔁 Designing Machine Learning Systems: An Iterative Process for Production-Ready Applications](../books/designing-machine-learning-systems-an-iterative-process-for-production-ready-applications.md) by Chip Huyen: Explores the complexities of building and deploying large-scale machine learning systems, touching on practical issues like resource management and optimization.  
* Neural Networks and Deep Learning by Michael Nielsen: An online book that offers an intuitive introduction to neural networks, which could provide a different perspective on the fundamentals of scaling.  
* [🤔🐇🐢 Thinking, Fast and Slow](../books/thinking-fast-and-slow.md) by Daniel Kahneman: While not directly about AI, this book on cognitive biases can offer an interesting parallel to the "naive extrapolation" discussed in the article, highlighting how humans can also make errors in prediction based on incomplete information.  
  
## 🦋 Bluesky    
<blockquote class="bluesky-embed" data-bluesky-uri="at://did:plc:i4yli6h7x2uoj7acxunww2fc/app.bsky.feed.post/3n5zr3ybvs222" data-bluesky-cid="bafyreihf6e3gp3faftfamsptcy5gaktqvszxdy3oe2ulb2iqhcloa7mxd4"><p>📈❓📏🤖 On the Difficulty of Extrapolation with NN Scaling  
  
#AI Q: 📈 Does bigger always mean better when training AI?  
  
🧠 Deep Learning | ⚙️ Hyperparameter Tuning | 📉 Performance Prediction | 🔬 Optimization Research  
https://bagrounds.org/articles/on-the-difficulty-of-extrapolation-with-nn-scaling</p>&mdash; <a href="https://bsky.app/profile/did:plc:i4yli6h7x2uoj7acxunww2fc?ref_src=embed">Bryan Grounds (@bagrounds.bsky.social)</a> <a href="https://bsky.app/profile/did:plc:i4yli6h7x2uoj7acxunww2fc/post/3n5zr3ybvs222?ref_src=embed">2027-01-01T08:17:03.000Z</a></blockquote><script async src="https://embed.bsky.app/static/embed.js" charset="utf-8"></script>  
  
## 🐘 Mastodon    
<blockquote class="mastodon-embed" data-embed-url="https://mastodon.social/@bagrounds/117892234405189739/embed" style="background: #282c37; border-radius: 8px; border: 1px solid #393f4f; margin: 0; max-width: 540px; min-width: 270px; overflow: hidden; padding: 0;"> <a href="https://mastodon.social/@bagrounds/117892234405189739" target="_blank" style="align-items: center; color: #d9e1e8; display: flex; flex-direction: column; font-family: system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', Oxygen, Ubuntu, Cantarell, 'Fira Sans', 'Droid Sans', 'Helvetica Neue', Roboto, sans-serif; font-size: 14px; justify-content: center; letter-spacing: 0.25px; line-height: 20px; padding: 24px; text-decoration: none;"> <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="32" height="32" viewBox="0 0 79 75"><path d="M63 45.3v-20c0-4.1-1-7.3-3.2-9.7-2.1-2.4-5-3.7-8.5-3.7-4.1 0-7.2 1.6-9.3 4.7l-2 3.3-2-3.3c-2-3.1-5.1-4.7-9.2-4.7-3.5 0-6.4 1.3-8.6 3.7-2.1 2.4-3.1 5.6-3.1 9.7v20h8V25.9c0-4.1 1.7-6.2 5.2-6.2 3.8 0 5.8 2.5 5.8 7.4V37.7H44V27.1c0-4.9 1.9-7.4 5.8-7.4 3.5 0 5.2 2.1 5.2 6.2V45.3h8ZM74.7 16.6c.6 6 .1 15.7.1 17.3 0 .5-.1 4.8-.1 5.3-.7 11.5-8 16-15.6 17.5-.1 0-.2 0-.3 0-4.9 1-10 1.2-14.9 1.4-1.2 0-2.4 0-3.6 0-4.8 0-9.7-.6-14.4-1.7-.1 0-.1 0-.1 0s-.1 0-.1 0 0 .1 0 .1 0 0 0 0c.1 1.6.4 3.1 1 4.5.6 1.7 2.9 5.7 11.4 5.7 5 0 9.9-.6 14.8-1.7 0 0 0 0 0 0 .1 0 .1 0 .1 0 0 .1 0 .1 0 .1.1 0 .1 0 .1.1v5.6s0 .1-.1.1c0 0 0 0 0 .1-1.6 1.1-3.7 1.7-5.6 2.3-.8.3-1.6.5-2.4.7-7.5 1.7-15.4 1.3-22.7-1.2-6.8-2.4-13.8-8.2-15.5-15.2-.9-3.8-1.6-7.6-1.9-11.5-.6-5.8-.6-11.7-.8-17.5C3.9 24.5 4 20 4.9 16 6.7 7.9 14.1 2.2 22.3 1c1.4-.2 4.1-1 16.5-1h.1C51.4 0 56.7.8 58.1 1c8.4 1.2 15.5 7.5 16.6 15.6Z" fill="currentColor"/></svg> <div style="color: #9baec8; margin-top: 16px;">Post by @bagrounds@mastodon.social</div> <div style="font-weight: bold;">View on Mastodon</div> </a> </blockquote> <script data-allowed-prefixes="https://mastodon.social/" async src="https://mastodon.social/embed.js"></script>