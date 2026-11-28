# Free AI Router for Cline

## How it works

```
VS Code + Cline
   │  "OpenAI Compatible" provider, model "gemini"
   ▼
LiteLLM router  (Docker container "free-ai-router", http://127.0.0.1:4000)
   │  picks a provider, and falls back to the next one on errors / rate limits
   ▼
1. gemini          pool of 4 Gemini Flash models (3.6, 3.7, 3.8, 3-flash-preview)
2. gemini-lite     Gemini 3.5 Flash-Lite (weaker, own quota)
3. deepseek-flash  DeepSeek V4.1 Flash (paid, needs credit)
4. deepseek-pro    DeepSeek V4 Pro (paid, needs credit)
5. openrouter-pool 4 free OpenRouter models: Nemotron 3 Ultra, Nemotron 3.5 Super VL,
                   Cohere North Mini Code, Gemma 4 31B (needs OpenRouter privacy setting, see below)
6. openrouter-free OpenRouter picks any free model (last resort, quality varies)
```

`groq` is also defined but is not in the fallback chain (its free tier is too small for Cline).

Cline sends **one request per step** (read a file, run a command, edit...), so a
single task can easily use 20-50 requests. Free tiers are counted per request,
which is why the router spreads load across several models.

## Files

| File | Purpose |
|---|---|
| `config.yaml` | Models, fallback order, retries. Read by LiteLLM **only at startup**. |
| `.env` | API keys + `LITELLM_MASTER_KEY` (the password Cline uses). Never share it. |
| `docker-compose.yml` | Runs the LiteLLM container on 127.0.0.1:4000. |
| `start.bat` | Pulls the newest LiteLLM image and recreates the container. |
| `stop.bat` | Stops the container. |
| `config.yaml.bak` | Older config (single Gemini model). |
| `config.yaml.bak-before-deepseek` | Config just before DeepSeek + the OpenRouter pool were wired in. |

## Cline settings

| Setting | Value |
|---|---|
| API Provider | OpenAI Compatible |
| Base URL | `http://127.0.0.1:4000/v1` (no trailing space; use 127.0.0.1, not localhost) |
| API Key | value of `LITELLM_MASTER_KEY` in `.env` |
| Model ID | `gemini` |
| Use different models for Plan and Act | unticked |
| Model Configuration → Context Window Size | `128000` |
| Model Configuration → Max Output Tokens | `32000` |
| Model Configuration → Temperature | blank (default) |
| Reasoning Effort | Medium (High for hard problems) |

## Free-tier limits (checked 2026-11-03)

| Provider | Limit | Notes |
|---|---|---|
| Gemini (AI Studio free) | ~20 requests/day **per model** | `gemini-3.5-flash` shares the quota of `gemini-3.6-flash`. Models sometimes return 503 "high demand" for a while. |
| DeepSeek | Paid per token, no free tier | Returns `402 Insufficient Balance` until you add credit at https://platform.deepseek.com. |
| OpenRouter free models | 50 requests/day **in total** across all free models (1,000/day after buying ≥ $10 credit) | With "zero data retention" on in your account privacy settings, most free models are blocked. `thinkingmachines/inkling:free` is restricted to approved agent apps and can't be used through this router. |
| Groq free | 8,000 tokens/minute | Too small for Cline (30k-80k tokens per request), so it is **not** in the fallback chain. |

## Everyday commands

Run in **Command Prompt or Git Bash** inside `D:\Ai-router`.
(In PowerShell, `docker` fails because of an empty file at `C:\Windows\System32\docker`;
delete that file to fix it.)

| Task | Command |
|---|---|
| Docker Desktop must be running first | open Docker Desktop |
| Is the router up? | `curl http://127.0.0.1:4000/health/liveliness` → `"I'm alive!"` |
| Container status | `docker ps -a --filter name=free-ai-router` |
| Recent router logs | `docker logs --tail 80 free-ai-router` |
| After editing `config.yaml` | `docker compose restart` |
| After editing `.env` | `docker compose up -d` |
| Update LiteLLM | double-click `start.bat` |
| Stop | double-click `stop.bat` |

Restart while Cline is idle; if a request gets cut off, click **Retry** in Cline.

## Troubleshooting

| What you see in Cline | Cause | Fix |
|---|---|---|
| Stuck on "Thinking", nothing happens | Docker Desktop / router not running, or Cline not pointed at the router | Start Docker Desktop, check the health URL, check Cline settings above |
| `[openai] Connection error.` | Router not reachable (stopped, restarting, Docker closed) | Start Docker / wait for restart, then Retry |
| `404 status code (no body)` | Wrong Base URL (e.g. trailing space → `/v1%20/...`) | Retype Base URL exactly: `http://127.0.0.1:4000/v1` |
| `401` / `Authentication Error` | Cline API key ≠ `LITELLM_MASTER_KEY` | Paste the master key again in Cline |
| `429 ... exceeded your current quota ... per day` | Gemini daily free quota used up | Wait for the reset, or add more models / providers to the pool |
| `429 ... All deployments ... in cooldown` | Every provider failed in the last minute; router parked them | Wait 60 s and Retry; check logs for each provider's real error |
| `503 ... high demand` | Google overloaded that model | Temporary; the pool moves to another model |
| `402 ... Insufficient Balance` (DeepSeek) in logs | No DeepSeek credit | Top up at https://platform.deepseek.com; the router skips to OpenRouter meanwhile |
| `ZDR violation (account settings)` in logs | OpenRouter privacy setting blocks free models | Allow free-model providers at https://openrouter.ai/settings/privacy |
| `Request too large ... tokens per minute` (Groq) | Groq free tier is 8k TPM | Don't use Groq for Cline |
| `API key not valid` | Wrong/expired key in `.env` | Create a new key, update `.env`, run `docker compose up -d` |
| `model not found` | Provider renamed/retired a model | Update the `model:` line in `config.yaml`, then restart |
| "Checkpoints are taking longer than expected" | Project folder is not a git repo | Run `git init` in the project, or disable Checkpoints in Cline |

## Asking another AI for help

Copy the prompt below into any AI chat, then fill in the three sections at the end.
**Never paste your `.env` file or any API key.**

```text
I run a local AI router so the VS Code "Cline" extension can use free AI models. Please help me fix a problem with it.

SETUP
- Windows 11, Docker Desktop. LiteLLM proxy runs in a Docker container named "free-ai-router"
  (image ghcr.io/berriai/litellm:main-stable), started with docker compose from D:\Ai-router,
  listening on 127.0.0.1:4000. config.yaml is mounted read-only at /app/config.yaml; API keys
  come from a .env file via env_file. LITELLM_MASTER_KEY in .env is the key Cline uses.
- Cline settings: API Provider "OpenAI Compatible", Base URL http://127.0.0.1:4000/v1,
  API key = LiteLLM master key, Model ID "gemini", context window 128000.
- config.yaml model groups:
  - "gemini": 4 deployments (gemini/gemini-3.6-flash, gemini/gemini-3.7-flash,
    gemini/gemini-3.8-flash, gemini/gemini-3-flash-preview), Google AI Studio free key
  - "gemini-lite": gemini/gemini-3.5-flash-lite
  - "deepseek-flash": deepseek/deepseek-flash (paid DeepSeek API)
  - "deepseek-pro": deepseek/deepseek-v4-pro (paid DeepSeek API)
  - "openrouter-pool": 4 deployments (openrouter/nvidia/nemotron-3-ultra-550b-a55b:free,
    openrouter/nvidia/nemotron-3.5-super-vl:free, openrouter/cohere/north-mini-code:free,
    openrouter/google/gemma-4-31b-it:free)
  - "groq": groq/openai/gpt-oss-120b (not in fallbacks; free tier is 8k tokens/min, too small for Cline)
  - "openrouter-free": openrouter/openrouter/free
- router_settings: fallbacks gemini -> gemini-lite -> deepseek-flash -> deepseek-pro ->
  openrouter-pool -> openrouter-free; num_retries 3, allowed_fails 1, cooldown_time 60,
  timeout 120. litellm_settings: drop_params true.
- Known limits: Gemini free tier ~20 requests/day per model; DeepSeek is pay-as-you-go
  (402 Insufficient Balance when credit is 0); OpenRouter free 50 requests/day in total;
  my OpenRouter account has zero-data-retention on, which blocks most free models.
- Restart after config.yaml changes: docker compose restart. After .env changes: docker compose up -d.
- Note: in PowerShell "docker" is shadowed by an empty file C:\Windows\System32\docker,
  so I run docker from Command Prompt or Git Bash.

WHAT I DID / WHAT HAPPENED
<describe what you asked Cline to do and what happened>

ERROR SHOWN IN CLINE
<paste the full error text from Cline>

ROUTER LOGS (output of: docker logs --tail 80 free-ai-router)
<paste logs here, with any API keys removed>

Please tell me the most likely cause, the exact fix (file edits or commands), and how to confirm
it worked. If you need more information, tell me exactly which command to run.
```

Before sending, also run and include these if relevant:

```
docker ps -a --filter name=free-ai-router
curl http://127.0.0.1:4000/health/liveliness
```
