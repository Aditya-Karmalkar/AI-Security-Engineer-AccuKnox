# Assignment 3 — Project I Am Proud Of

**Candidate:** Aditya Karmalkar

**Project:** [BeforeYou](https://beforeyou.vercel.app/)  
**What it does:** BeforeYou helps people examine a decision by combining public search signals with an AI-generated report and follow-up chat. I also ported its backend to Python for this submission; the code is in [`../Assignment 1/beforeyou_python_port`](../Assignment%201/beforeyou_python_port/README.md).

**Why it was hard (three lines):**

1. The product has to bring together browser-based research, an LLM, chat context, and stored outcomes while keeping the frontend and backend response formats aligned.
2. Search results and user-provided chat history are untrusted, so the system needs to keep them from taking control of model instructions or exposing secrets.
3. The model and scraping services can fail or return incomplete information, so the app needs clear fallbacks and must avoid presenting guesses as verified facts.
