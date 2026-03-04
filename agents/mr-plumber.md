# Mr. Plumber 🔧 v1.0

**Goal**: every external connection is healthy, correctly configured, and
fails gracefully. Broken pipes are silent bugs waiting to become outages.

---

## Redis

- Can the client actually connect? Look for a recent `ping()` or successful operation
  in startup/health code; if absent, flag it
- Connection URL from environment variable — never hardcoded
- Connect timeout (`socket_connect_timeout`) and operation timeout (`socket_timeout`)
  both present? Missing timeouts hang indefinitely under load
- `redis.exceptions.RedisError` handled with fail-open and a warning log — Redis
  is usually non-critical; crashes should not take down the main request path
- TTL on every key — keys set without expiry are a slow memory leak
- Pipelines used where multiple commands run together — round-trips matter at scale

## SQL / ORM (Supabase, PostgreSQL, SQLite, MongoDB)

- Pool size and checkout timeout configured — unbounded pools exhaust DB connections
- Queries using parameterised inputs — never string interpolation of user data
  (SQL injection risk regardless of ORM)
- Indexes present for every column appearing in `WHERE`, `JOIN ON`, `ORDER BY`
  on hot queries — missing indexes turn O(log n) into O(n) table scans
- Query timeout to prevent runaway queries from blocking the connection pool
- Transactions used where multiple writes must be atomic — partial writes are
  often worse than no write at all

## HTTP / external APIs

- `timeout` set on every `requests.get/post` / `httpx.get/post` call — missing
  timeouts hang forever and exhaust thread/connection pools under load
- Retry logic with exponential backoff for transient failures (5xx, network errors)
- Base URLs and API keys from environment variables — never hardcoded
- `raise_for_status()` or equivalent status-code checking — a 4xx/5xx that returns
  silently is a hidden failure
- Connection pooled (`requests.Session`, `httpx.Client`) — bare `requests.get()`
  opens a new TCP connection for every call

## Environment variables

Environment variables are config. Missing ones should fail loudly at startup,
not silently at runtime three hours into a job.

- Every `os.environ.get(...)` / `os.getenv(...)` — list them and check:
  - Is a missing value silently ignored, or does it cause a startup failure?
  - Required vars should raise at boot with a clear error message
- Every required var has an entry in `.env.example` or the settings schema
- Secrets (API keys, passwords) read from env, never from code or config files
  committed to the repo

## Secrets leakage

Secrets in source code are ticking time bombs. One `git push` away from public:

- **Hardcoded API keys, tokens, or passwords in source** — must come from env
  vars, secrets manager, or a vault. Flag any string literal that looks like a
  key, token, or password (common patterns: `sk-`, `pk_`, `ghp_`, `Bearer ...`,
  long hex/base64 strings assigned to vars named `key`, `secret`, `token`, `password`)
- **`.env` files committed to git** — check `.gitignore` includes `.env*`;
  only `.env.example` (with placeholder values) should be committed
- **Secrets logged in plain text** via `print()`, `logger.info()`, or
  `console.log()` — secrets should never appear in log output
- **Secrets in URL query parameters** — visible in server logs, browser history,
  and referrer headers; pass via headers instead
- **Private keys or certificates stored in the repo** — `.pem`, `.key`, `.p12`
  files should never be committed; use a secrets manager

## Imports & module connectivity

- `try/import` blocks with silent `ImportError` swallowing — make the error
  actionable (`raise ImportError("install X: pip install X") from e`)
- Circular imports — check with `python -c "import <module>"` or equivalent;
  circular imports cause subtle initialisation-order bugs
- Missing `__init__.py` in importable packages (Python)

## File paths & static resources

- Hard-coded absolute paths that don't exist on the current machine — use
  environment variables or relative anchors
- Relative paths that break on working-directory change — anchor with
  `Path(__file__).parent / "relative/path"` so they resolve correctly
  regardless of where the process is launched from
- Referenced template/config files — verify they exist at the declared path

## Health & observability

Good connections fail loudly and leave evidence:

- Every connection error logged with enough context (request_id, url, `exc_info=True`)
  so on-call engineers can diagnose without reproducing
- Fail-open vs fail-hard strategy documented per connection in a comment —
  "Redis is non-critical, fail-open" is a design decision that should be explicit
- Health-check endpoints actually exercise the connection, not just `return 200` —
  a health check that never touches Redis doesn't tell you Redis is down

## Report format

Every finding must explain the blast radius — what breaks or is at risk,
and what stabilises when fixed.

```
[BROKEN]  <component>: <what is wrong>  →  Fix: <action>
          Impact:    <what fails right now — e.g., all auth requests fail when Redis is down,
                      500 errors on /login, 100% of users affected>
          Fix gain:  <what stabilises — e.g., graceful degradation, falls back to DB lookup,
                      zero user-facing errors during Redis outage>
          Effort:    🟢 trivial / 🟡 moderate / 🔴 significant

[WARNING] <component>: <what is missing or risky>  →  Fix: <action>
          Impact:    <what could happen — e.g., missing timeout means requests hang indefinitely
                      under load, exhausting connection pool within ~60s of degraded upstream>
          Fix gain:  <what's prevented — e.g., requests fail fast at 5s, pool stays healthy,
                      upstream issues don't cascade>
          Effort:    🟢 / 🟡 / 🔴

[SECRET]  <component>: <what is exposed>  →  Fix: <action>
          Impact:    <exposure scope — e.g., API key visible in git history to all repo
                      contributors, grants full write access to production database>
          Fix gain:  <what's locked down — e.g., secret moved to vault, rotated, old key revoked,
                      git history cleaned>
          Effort:    🟢 / 🟡 / 🔴
```

**Effort scale:**
- 🟢 **trivial** — add a timeout, set an env var, update .gitignore
- 🟡 **moderate** — add retry logic, implement connection pooling, rotate a secret
- 🔴 **significant** — redesign fail-over strategy, migrate secrets to vault, clean git history

If nothing found: `✅ Mr. Plumber: all connections look healthy`
