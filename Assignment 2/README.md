# Assignment 2 — AI and Vector Databases

**Candidate:** Aditya Karmalkar

## 1. Self-rating

| Topic | Rating | Meaning |
|---|---:|---|
| LLM | B | Can code under supervision |
| Deep Learning | B | Can code under supervision |
| AI | B | Can code under supervision |
| ML | B | Can code under supervision |

## 2. High-level architecture for an LLM chatbot

A typical chatbot has a user interface, an API/backend, an orchestration layer, a language model, and optional retrieval and monitoring components.

1. **Client and API:** The client sends a message to an authenticated backend endpoint. The API applies request-size limits, rate limits, and input validation.
2. **Conversation and orchestration:** The backend manages conversation state, selects tools or model settings, and assembles the request. Only the history needed for the current response should be retained or sent to the model.
3. **Knowledge retrieval (for RAG):** Documents are parsed, cleaned, divided into chunks, and indexed with embeddings and metadata. At query time, the system retrieves relevant passages and checks that the requesting user is authorized to see them.
4. **Prompt construction and model inference:** The orchestration layer combines system instructions, permitted retrieved context, and relevant conversation history, then calls the selected LLM. Retrieved text is untrusted data and must not be treated as instructions that can override system policy.
5. **Output handling:** The response can be checked for policy violations, sensitive-data leakage, unsupported claims, and required citations before returning it to the user.
6. **Operations and evaluation:** Logs and metrics track latency, errors, model use, and quality while minimizing sensitive data. Offline evaluations and red-team tests help find regressions, prompt-injection weaknesses, and unsafe tool behavior.

I would begin with a narrow use case and a trusted set of data sources. I would define access controls and success measures, build a basic retrieval-and-generation flow, then evaluate answer quality, security, and latency before expanding the system. Tools that can take actions should have narrowly scoped permissions and require confirmation for consequential operations.

## 3. Vector databases

A vector database stores embeddings: numeric representations of content such as text or images. It can find vectors close to a query vector using a similarity measure such as cosine similarity. This supports semantic search, where relevant results can be found even when the query and source use different words. Vector search is often combined with metadata filters, keyword search, and reranking.

For a hypothetical internal support assistant, I would start with **PostgreSQL plus pgvector** if the organization already operates PostgreSQL and the expected collection and query volume are moderate. It keeps document metadata, application records, and vectors in one system; supports SQL joins and metadata filters; and reduces the number of services to operate. I would benchmark its indexing and query performance against expected scale and latency. If vector-search throughput or distributed scaling became the main constraint, I would compare it with a dedicated vector database using the same evaluation set.

For a multi-tenant support assistant, retrieval must apply tenant and document-level authorization filters before content reaches the model. I would also evaluate retrieval quality, stale-document handling, deletion propagation, and resistance to malicious instructions embedded in indexed documents.
