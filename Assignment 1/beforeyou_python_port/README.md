# BeforeYou backend, ported to Python

This folder contains a Python version of the backend I reviewed in `D:\pbl\Apps\BeforeYou\backend`. I left that production folder untouched. The port lives here in the AccuKnox workspace.

The API uses FastAPI. It keeps the existing endpoint paths, calls Mistral for the report and chat, connects to the Lightpanda browser endpoint for public search snippets, and stores short-term memory and submitted outcomes in SQLite.

## Run it locally

Use Python 3.11 or newer. From this folder:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Add your provider keys to `.env`, then start the API:

```powershell
uvicorn app:app --reload --host 127.0.0.1 --port 5001
```

The health check is at `http://127.0.0.1:5001/health`. FastAPI's local API explorer is at `http://127.0.0.1:5001/docs`.

`MISTRAL_API_KEY` enables report generation and chat. `LIGHTPANDA_API_KEY` enables the browser-backed search step. Without either key, the mining route returns a clear setup response. The report request uses Mistral's [chat-completions JSON mode](https://docs.mistral.ai/inference/conversations/structured-output/json-mode).

## Endpoints

| Method | Path | What it does |
|---|---|---|
| `GET` | `/health` | Returns service health. |
| `POST` | `/api/simulate` | Returns the original MVP sample simulation. Its numbers are random demo values. |
| `POST` | `/api/mining/mine` | Collects snippets, adds relevant memory, and asks Mistral for a structured report. |
| `POST` | `/api/mining/chat` | Answers a follow-up using the report context and bounded conversation history. |
| `GET` | `/api/outcomes/stats` | Returns counts from outcomes actually saved by this service. |
| `POST` | `/api/outcomes` | Saves a submitted decision, result, score, and category in SQLite. |

Example mining request:

```json
{"query":"Should I change careers into cybersecurity?"}
```

The landing page and studio can use `VITE_API_BASE=http://localhost:5001/api/mining` for mining and chat. The outcomes routes use the API root, `http://localhost:5001/api`. In the current frontend source, `CapturePortal` and `DecisionGraph` hard-code `http://localhost:5001/api`; they will need a separate frontend configuration change before pointing them at a deployed API.

## What changed in the port

- The Express routes were moved to FastAPI while keeping their paths and response shapes where the existing UI depends on them.
- The original file-based memory store is now SQLite, which handles concurrent requests more safely and keeps the latest 100 distinct query memories.
- Outcome submissions are now stored. The old handler only returned a success message, and its stats endpoint returned fixed demo totals.
- Model and browser keys stay in environment variables. Request bodies are bounded, client chat history cannot add system messages, CORS uses an allowlist, and queries or key status are not written to logs.
- The model is told that query text, scraped snippets, prior memories, and the report are untrusted data. They are passed as user content, not appended to the system instructions.

The scraper uses the same Lightpanda CDP websocket pattern as the TypeScript backend. The remote Lightpanda account must support that endpoint. Scraped search snippets are incomplete evidence; they should not be presented as verified sources.

## Before connecting it to the live frontend

Set `CORS_ORIGINS` to the exact frontend origins that should call the API, then point the frontend at the deployed service. Keep `.env` and the SQLite database out of Git. Because outcome submissions contain personal decision text, add a clear consent and retention policy before collecting real submissions. For a public deployment, add authentication or abuse controls to write endpoints and use persistent storage rather than an ephemeral container filesystem. Chat history is still supplied by the browser; for stronger session integrity, store it server-side and bind it to an authenticated user.

This port is a starting point for integration, not a change to the live BeforeYou deployment. The live URL could not be inspected with the available web reader, so this implementation is based on the local backend and the frontend call sites.
