# LLM Proxy — LiteLLM Multi-Model Gateway

A production-ready **LiteLLM proxy** that routes requests to multiple LLM providers (OpenRouter, OpenAI, Anthropic, etc.) with automatic fallbacks, per-team API keys, spend controls, and a unified OpenAI-compatible `/v1/chat/completions` endpoint.

---

## 1. Architecture Overview

```
Client (VS Code, Cursor, custom app)
        │
        ▼
┌─────────────────────────────────────┐
│  LiteLLM Proxy (port 4000)          │
│  • Auth: per-team API keys          │
│  • Router: model groups + fallbacks │
│  • Usage dashboard: /ui            │
└─────────────────────────────────────┘
        │                 │
        │                 ▼
        │        PostgreSQL (usage / spend logs, internal only)
        ▼
┌─────────────────────────────────────┐
│  Providers (OpenRouter, etc.)       │
│  • dev-team        → free, qwen     │
│  • ux-ui-team      → gemma-3-27b    │
│  • security-team   → deepseek-r1    │
└─────────────────────────────────────┘
```

---

## 2. Tech Stack

| Layer | Technology |
|-------|------------|
| **Proxy** | LiteLLM (Python, `ghcr.io/berriai/litellm:main-latest`) |
| **Orchestration** | Docker Compose |
| **Usage DB** | PostgreSQL 16 (`postgres:16-alpine`, not exposed to host) |
| **Config** | YAML (`litellm_config.yaml`, `config.yaml`) |
| **Secrets** | `.env` (git-ignored) → injected at runtime |
| **Reverse Proxy (prod)** | Traefik / Caddy / NGINX (TLS, auth, rate-limit) |

---

## 3. Folder Structure

```
llm-proxy/
├── .env                    # ← git-ignored, real secrets
├── .env.example            # ← template for required vars
├── .gitignore              # ← ignores .env, logs, editor/OS files
├── config.yaml             # Client-facing model registry
├── litellm_config.yaml     # LiteLLM internal config (models, router, fallbacks)
├── settings.example.json   # VS Code custom language model endpoints (all teams + lead)
├── docker-compose.yml      # LiteLLM + PostgreSQL services
├── .ai-team/
│   ├── README.md           # Team roles & handoff pipeline
│   └── board.md            # Single Source of Truth task board
├── .github/
│   ├── copilot-instructions.md
│   ├── agents/             # Custom agent definitions
│   └── prompts/            # Role-specific system prompts
└── README.md               # This file
```

---

## 4. Model Groups & Fallbacks

| Group | Primary Model | Fallbacks | Use Case |
|-------|---------------|-----------|----------|
| `dev-team` | `openrouter/openrouter/free` | qwen3-coder, deepseek-r1, llama-3.3-70b | Code, logic, reasoning |
| `ux-ui-team` | `google/gemma-3-27b-it:free` | mistral-small-3.1, qwen3-coder, llama-3.3-70b | UI/UX, frontend, design |
| `security-team` | `deepseek/deepseek-r1:free` | llama-3.3-70b, qwen3-coder | Security audit, code review |
| `db-architect-team` | `deepseek/deepseek-r1:free` | qwen3-coder, llama-3.3-70b | System design, DB schema & queries |
| `qa-test-team` | `qwen/qwen3-coder:free` | llama-3.3-70b, deepseek-r1 | Unit/integration tests, debugging |
| `lead-team` | `qwen/qwen3-coder:free` | llama-3.3-70b, qwen3-coder | Orchestrator (`@lead`) — runs the full agent flow from one prompt |

All models route through **OpenRouter** (single `OPENROUTER_API_KEY`).

---

## 5. Configuration Files

| File | Purpose | Key Settings |
|------|---------|--------------|
| `litellm_config.yaml` | LiteLLM runtime config | `model_list`, `router_settings.fallbacks`, `general_settings` (master_key, budgets, CORS, rate limits) |
| `config.yaml` | Client SDK config | Per-team `apiKey`, `model`, `apiBase` |
| `.env` | Runtime secrets | `OPENROUTER_API_KEY`, `LITELLM_MASTER_KEY`, `TEAM_API_KEY_*` |

---

## 6. Quick Start

### Prerequisites
- Docker & Docker Compose v2+
- OpenRouter API key (get one at https://openrouter.ai/keys)

### 1. Clone & configure
```bash
cd llm-proxy
cp .env.example .env
# Edit .env with your real keys
```

### 2. Start the proxy
```bash
docker compose up -d --build
# Proxy runs at http://localhost:4000
```

### 3. Verify
```bash
curl -X POST http://localhost:4000/v1/chat/completions \
  -H "Authorization: Bearer $LITELLM_MASTER_KEY" \
  -H "Content-Type: application/json" \
  -d '{"model": "dev-team", "messages": [{"role": "user", "content": "Hello"}]}'
```

### 4. Usage Dashboard
Open http://localhost:4000/ui and sign in with `UI_USERNAME` / `UI_PASSWORD` from `.env`.

- **Usage** tab: requests and tokens per model group (`dev-team`, `lead-team`, ...) and per day
- **Logs** tab: each request with model, tokens, latency and status
- Data is stored in the `litellm-db` PostgreSQL container (volume `litellm-db-data`), so it survives restarts

> The dashboard counts what goes through this proxy. OpenRouter's **free-tier daily request quota** (50/day, or 1000/day after buying ≥ \$10 credits) is tracked by OpenRouter itself; check it at https://openrouter.ai/settings/keys or via `GET https://openrouter.ai/api/v1/key`.

---

## 7. Production Hardening Checklist

- [ ] **Rotate all keys** (OpenRouter, master, team keys) — use secret manager
- [ ] **Enable TLS** — terminate at Traefik/Caddy with Let's Encrypt
- [ ] **Restrict network** — bind proxy to `127.0.0.1:4000` only
- [ ] **Set budgets** — `rpm_limit`, `tpm_limit`, `budget_id` in `litellm_config.yaml`
- [ ] **Configure CORS** — `cors_origins: ["https://your-app.com"]`
- [ ] **Restrict admin UI** — keep `/ui` on localhost only, or disable with `DISABLE_ADMIN_UI=True`
- [ ] **Add auth middleware** — basic auth / mTLS / OAuth2 at reverse proxy
- [ ] **Enable logging & alerts** — webhook/email on budget exceed
- [ ] **Run security scans** — `trivy fs .`, `gitleaks detect` in CI

---

## 8. Environment Variables (`.env.example`)

```bash
# Provider
OPENROUTER_API_KEY=sk-or-REPLACE_ME

# LiteLLM admin (protects /key/, /model/, /team/, /spend/)
LITELLM_MASTER_KEY=sk-master-REPLACE_ME_32_BYTES_HEX

# PostgreSQL (usage / spend logs for the dashboard)
POSTGRES_PASSWORD=REPLACE_ME_RANDOM_32_HEX

# Dashboard login (http://localhost:4000/ui)
UI_USERNAME=admin
UI_PASSWORD=REPLACE_ME_RANDOM_32_HEX
```

---

## 9. API Usage (OpenAI-compatible)

```bash
# Chat completion
curl -X POST http://localhost:4000/v1/chat/completions \
  -H "Authorization: Bearer $LITELLM_MASTER_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "model": "dev-team",
    "messages": [{"role": "user", "content": "Write a Python factorial function"}],
    "temperature": 0.2,
    "max_tokens": 2000
  }'

# List models
curl http://localhost:4000/v1/models \
  -H "Authorization: Bearer $LITELLM_MASTER_KEY"
```

---

## 10. Agent Coordination (Multi-Agent Team)

This repo runs a **swarm-style multi-agent team in VS Code** (protocol in `.github/copilot-instructions.md`, full guide in `.ai-team/README.md`):

- **One prompt, parallel phases**: `@lead` runs `dev` ‖ `ux-ui`, then `security` ‖ `qa`, then fix rounds (max 2)
- **No edit conflicts**: `@architect` assigns non-overlapping **File Ownership**; agents edit only their own paths
- **Agent-to-agent messages**: Message Board in `.ai-team/board.md`, delivered by `@lead`
- **Persistent memory**: `.ai-team/memory/<agent>.md`, read at start and updated at end of every run
- **Stall monitor**: `@lead` retries a stuck agent once, then marks the run `Blocked`

Role agents in `.github/agents/`:
- `lead` — **swarm coordinator**: give one prompt, it runs the agents below in parallel phases
- `architect` — system/db design, file ownership, API contracts
- `dev` — implementation, clean code, type safety
- `qa` — tests, debugging, edge cases
- `security` — vulnerability audit, hardening
- `ux-ui` — frontend components, accessibility, Tailwind

---

## 11. License

Internal use — proprietary.

powershell -ExecutionPolicy Bypass -File .\check-limits.ps1