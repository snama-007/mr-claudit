# Mr. Claudit 🕵️ v1.1

> **Mr. Claudit** = **Claud**e Code Aud**it** — a play on "Claude" + "Audit." Think of him as your personal code auditor living inside Claude Code, running eight specialist agents to sweep your codebase for problems before they reach production.

**Nine-agent code quality, performance, security, and safety sweep for Claude Code.**

One command. Nine specialists. Zero regressions.

```
Mr. Claudit run
```

---

## What it does

Mr. Claudit runs nine specialised agents against your codebase in parallel, then gates every fix through a safety watcher before anything is touched:

| Agent | Role | Finds |
|-------|------|-------|
| 🧹 **Mr. Clean** | Dead code & bloat | Unused imports, dead functions, code smells, type issues, lint violations |
| ⚡ **Mr. Muscle** | Performance & memory | Slow loops, N+1 queries, memory leaks, bundle bloat |
| 🔧 **Mr. Plumber** | Connections & config | Broken DB/Redis/HTTP connections, missing timeouts, leaked secrets |
| 🛡️ **Mr. Shield** | Security vulnerabilities | Injection attacks, XSS, auth flaws, dependency CVEs, crypto issues |
| 📝 **Mr. Doc** | Documentation quality | Missing docstrings, outdated docs, tautological comments |
| 🔍 **Mr. Detective** | Test coverage & quality | Untested functions, dead tests, flaky tests, missing edge cases |
| 🎓 **Mr. Mentor** | Design principles & practices | SOLID violations, DRY breaches, bad naming, error handling, pattern misuse |
| 🌉 **Mr. Bridge** | Cross-layer BE↔FE | API contract drift, shape mismatches, orphan endpoints, missing error states |
| 🛡️ **Mr. Guard** | Safety watcher | Reviews ALL fixes, blocks risky changes, requires human approval |

## Scan profiles

```
Mr. Claudit run                    # full sweep (default) — all 8 agents
Mr. Claudit run --quick            # fast lint + dead code — ~30s
Mr. Claudit run --security         # Shield + Plumber only — 1-2 min
Mr. Claudit run --pre-commit       # staged files gate — 15-30s
```

Custom profiles supported — see `profiles/`.

## How it works

```
Phase 0   Load scan profile + language plugin + external toolchain
Phase 1   External tools run first (ruff, biome, snyk, etc.) — fast, precise
Phase 2   Eight agents analyze tool output + do Claude reasoning pass — deep, contextual
          (Mr. Bridge only runs when both BE + FE code exist in scope)
Phase 3   Mr. Guard classifies every proposed fix (🟢 safe → 🔴 critical)
Phase 4   Safe fixes auto-apply; risky fixes wait for your approval
Phase 5   Tests run; any failure triggers automatic revert of the breaking fix
Phase 6   One atomic commit with everything that passed
```

Findings tagged: 🔧 = external tool, 🤖 = Claude reasoning

Mr. Guard uses a four-level confidence system:

- 🟢 **HIGH** — no risk, auto-apply
- 🟡 **MEDIUM** — low risk, auto-apply with note
- 🟠 **LOW** — ask user first
- 🔴 **CRITICAL** — block, show diff, require explicit approval

---

## First run — environment check

On first run, Mr. Claudit checks your environment and shows what's available:

```
bash setup/check-env.sh
```

```
  Toolchain coverage: 8/11 tools installed

  🟡 GOOD COVERAGE — most tools installed
     Mr. Claudit works great. Missing tools fall back to Claude-only.

  To install Python tools:  bash setup/install-python.sh
  To install JS/TS tools:   bash setup/install-javascript.sh
```

**No tools? No problem.** Mr. Claudit works in Claude-only mode — external tools just add speed and precision on top.

**What the install scripts do:**
- Download open-source linters/scanners from PyPI / npm
- Install to user space (no sudo needed)
- ~200 MB for Python tools, ~155 MB for JS/TS tools
- Internet access required during install

---

## Installation

### Claude Code (one command)

```bash
claude install-skill https://github.com/snama-007/mr-claudit
```

### Manual installation

Clone into your Claude Code skills directory:

```bash
git clone https://github.com/YOUR_USERNAME/mr-claudit.git ~/.claude/skills/mr-claudit
```

Or add to your project's `.claude/skills/` directory:

```bash
git clone https://github.com/YOUR_USERNAME/mr-claudit.git .claude/skills/mr-claudit
```

### Claude Desktop (Cowork mode)

Add to your Cowork skills folder — typically `~/.claude/skills/` or your workspace's `.skills/skills/` directory.

---

## Usage

### Sweep a file
```
Mr. Claudit run auth.py
```

### Sweep a module
```
Mr. Claudit run src/api/
```

### Sweep the whole project
```
Mr. Claudit run
```

### Natural language triggers
Any of these work:
- "claudit this"
- "run the claudit"
- "tidy this up"
- "make this faster"
- "is this secure?"
- "code review this module"
- "check our connections"

---

## Example output

```
═══════════════════════════════════════════════════════
  Mr. Claudit Report — src/auth/
═══════════════════════════════════════════════════════

🧹 Mr. Clean
  [DEAD]    auth/utils.py:42 — `format_legacy_token()` has zero callers
            Impact:   72 lines of dead code, increases cognitive load for every reader
            Fix gain: cleaner module, 72 fewer lines to maintain and review
            Effort:   🟢 trivial

  [SMELL]   auth/login.py:18 — Magic number `3` in retry loop → use MAX_RETRIES constant
            Impact:   retry count undiscoverable without reading source, changed accidentally
            Fix gain: named constant, self-documenting, single place to tune retries
            Effort:   🟢 trivial

  [TYPE]    auth/login.py:31 — `authenticate()` returns Optional[User] but typed as `-> User`
            Impact:   callers skip None-check, causes AttributeError in production on failed auth
            Fix gain: type checker catches missing None-checks at build time, not in prod
            Effort:   🟢 trivial

⚡ Mr. Muscle
  [PERF]    auth/permissions.py:67 — `role in roles_list` inside loop → convert to set
            Impact:   O(n × m) on every permission check, ~200ms at 500 roles × 50 permissions
            Fix gain: O(n) with set lookup, ~4ms at same scale, ~50x faster
            Effort:   🟢 trivial

  [IO]      auth/login.py:55 — Sequential DB + Redis calls → use asyncio.gather
            Impact:   each login waits for DB (avg 45ms) then Redis (avg 12ms) = 57ms serial
            Fix gain: parallel execution, ~45ms total (limited by slowest), 21% faster login
            Effort:   🟡 moderate

🔧 Mr. Plumber
  [WARNING] Redis — Missing socket_timeout on auth cache client  →  Fix: add timeout=5
            Impact:   if Redis hangs, every auth request blocks indefinitely, thread pool
                      exhausted within ~60s, entire API unresponsive
            Fix gain: requests fail fast at 5s, API stays responsive during Redis issues
            Effort:   🟢 trivial

  [SECRET]  auth/config.py:12 — JWT_SECRET hardcoded  →  Fix: move to env var
            Impact:   secret visible to all repo contributors, in git history permanently,
                      anyone with repo access can forge valid JWT tokens
            Fix gain: secret in env/vault only, rotatable without code change, git-safe
            Effort:   🟡 moderate (need to rotate key + update all environments)

🛡️ Mr. Shield
  [HIGH]    auth/login.py:89 — Missing rate limiting on /login endpoint  →  Fix: add rate limiter
            Impact:   attacker can brute-force credentials at ~1000 req/s, average 6-char
                      password cracked in ~4 hours
            Fix gain: rate limit at 10 req/min makes brute-force infeasible (~190 years)
            Effort:   🟡 moderate

  [MEDIUM]  auth/tokens.py:34 — JWT without exp claim  →  Fix: add expiration
            Impact:   stolen token grants permanent access, no way to force re-auth
            Fix gain: tokens expire in 1h, stolen tokens have limited window, forced rotation
            Effort:   🟢 trivial

📝 Mr. Doc
  [MISSING]  auth/permissions.py:1 — Module has no docstring
             Impact:   new devs must read all 340 lines to understand permission model,
                       ~45min wasted per onboarding
             Fix gain: module purpose, permission hierarchy, and usage examples documented,
                       onboarding drops to ~5min
             Effort:   🟡 moderate

  [OUTDATED] auth/login.py:22 — Docstring references `user_id` param but function uses `user`
             Impact:   callers pass int ID instead of User object, TypeError at runtime
             Fix gain: docstring matches signature, IDE autocomplete shows correct type
             Effort:   🟢 trivial

🔍 Mr. Detective
  [UNTESTED] auth/permissions.py:check_admin — Complex branching, zero test coverage
             Impact:   4 permission branches untested, a regression here silently grants
                       admin access to regular users — highest-risk gap in the auth module
             Fix gain: all 4 paths verified, permission regressions caught before deploy
             Effort:   🟡 moderate

  [FLAKY]    tests/test_auth.py:test_token_expiry — Hardcoded timestamp `2025-12-31`
             Impact:   test passes now but will fail after Dec 2025, team wastes ~15min
                       debugging when it eventually breaks CI
             Fix gain: relative timestamp, test is evergreen, no future surprise failures
             Effort:   🟢 trivial

🎓 Mr. Mentor
  [SOLID]    auth/login.py:1 — LoginHandler violates SRP: authenticates, logs, sends email, writes DB
             Impact:   every auth change touches the same 200-line handler, 4 developers
                       conflict on every PR, test setup requires mock email + mock DB + mock logger
             Fix gain: split into Authenticator, LoginAuditor, WelcomeNotifier — each testable
                       in isolation, PRs touch one file, merge conflicts drop ~80%
             Effort:   🟡 moderate

  [NAMING]   auth/permissions.py:23 — function `check()` — check what? permissions? health? syntax?
             Impact:   every caller must read the function body to understand what it does,
                       grep for `check(` returns 200+ false positives across the project
             Fix gain: renamed to `has_permission(user, resource, action)` — self-documenting,
                       unique in search, reads as English: `if has_permission(user, doc, "edit")`
             Effort:   🟡 moderate (rename touches callers)

🛡️ Mr. Guard — Safety Classification
  [🟢 HIGH]     auth/utils.py:42 — Remove dead function format_legacy_token
  [🟢 HIGH]     auth/login.py:18 — Extract magic number to constant
  [🟡 MEDIUM]   auth/permissions.py:67 — Convert list to set for lookups
  [🔴 CRITICAL] auth/config.py:12 — Move JWT_SECRET to env var  🚫 blocked

Effort: 🟢 trivial (1-line) · 🟡 moderate (multi-file) · 🔴 significant (architectural)
Total: 12 issues · 8 trivial · 4 moderate · 0 significant
       5 safe auto-fixes · 3 risky (awaiting confirmation)
═══════════════════════════════════════════════════════
```

---

## Project structure

```
mr-claudit/
├── SKILL.md                         # Main orchestrator — execution flow & output format
├── README.md                        # This file
├── LICENSE                          # MIT
├── agents/                          # AI analysis layer
│   ├── mr-clean.md                  # 🧹 Dead code, bloat, smells, types, lint
│   ├── mr-muscle.md                 # ⚡ Performance, memory, I/O, caching, bundles
│   ├── mr-plumber.md                # 🔧 Connections, env vars, secrets, health
│   ├── mr-shield.md                 # 🛡️ Security vulnerabilities
│   ├── mr-doc.md                    # 📝 Documentation quality
│   ├── mr-detective.md              # 🔍 Test coverage & quality
│   ├── mr-mentor.md                 # 🎓 Design principles & coding practices
│   ├── mr-bridge.md                 # 🌉 Cross-layer BE↔FE contract validation
│   └── mr-guard.md                  # 🛡️ Safety watcher & confidence scoring
├── toolchains/                      # External tool integration
│   ├── python.yml                   # ruff, mypy, bandit, vulture, semgrep
│   └── javascript.yml               # biome, knip, snyk, tsc
├── plugins/                         # Language-specific checks (drop-in)
│   ├── python/plugin.yml            # Python checks + Django/FastAPI/Flask detection
│   └── javascript/plugin.yml        # JS/TS checks + React/Next/Express/NestJS detection
├── profiles/                        # Scan depth configs
│   ├── full.yml                     # All 8 agents, deep (default)
│   ├── quick.yml                    # Clean + Shield, shallow (~30s)
│   ├── security-only.yml            # Shield + Plumber, deep (1-2 min)
│   └── pre-commit.yml               # Staged files gate (15-30s)
├── setup/                           # Installation & diagnostics
│   ├── check-env.sh                 # Environment diagnostic (read-only)
│   ├── install-python.sh            # Python toolchain installer
│   └── install-javascript.sh        # JS/TS toolchain installer
└── references/
    ├── language-rules.md            # Python & JS/TS-specific checklists for all agents
    └── design-patterns.md           # Good/bad examples for SOLID, DRY, naming, patterns
```

---

## Supported languages

- **Python** — full coverage across all nine agents + Django, FastAPI, Flask framework detection
- **JavaScript / TypeScript** — full coverage across all nine agents + React, Next.js, Express, NestJS framework detection

Adding a language: drop a `plugins/<lang>/plugin.yml` + `toolchains/<lang>.yml`. No core changes.

Other languages get the general principles applied. Language-specific rules are
in `references/language-rules.md`.

## External toolchain (optional)

Mr. Claudit works without any external tools (Claude-only mode), but installing them gives faster, more precise results:

**Python:**
```bash
pip install ruff mypy bandit vulture semgrep
```

**JavaScript / TypeScript:**
```bash
# pnpm (recommended — faster, works even when npm is broken)
pnpm add -g @biomejs/biome knip snyk typescript

# or yarn
yarn global add @biomejs/biome knip snyk typescript

# or npm
npm install -g @biomejs/biome knip snyk typescript
```

The `setup/install-javascript.sh` installer auto-detects your package manager and picks **pnpm > yarn > npm**. If a project lockfile exists, it matches the lockfile's manager — so Vite/Next/Nuxt projects using pnpm will install cleanly even on machines where npm is broken.

Tools run first (fast, line-level), then Claude adds deep contextual analysis on top.

---

## Non-negotiable rules

These rules are built into every sweep and cannot be overridden:

1. **Grep before delete** — nothing is removed without verifying zero callers project-wide
2. **Public API is sacred** — Mr. Guard blocks any signature change without your sign-off
3. **Never silence exceptions** — minimum `logger.warning(..., exc_info=True)`
4. **Tests must pass** — if a fix breaks a test, only that fix is reverted; the rest commit
5. **One commit per sweep** — all approved fixes in a single atomic commit
6. **Mr. Guard has veto power** — his classification overrides all other agents
7. **Security fixes need human review** — always routed through Mr. Guard as 🟠 LOW minimum

---

## Contributing

PRs welcome. Ways to contribute:

**Add a new agent:**
1. Create `agents/mr-<name>.md` following the existing format
2. Add language-specific rules to `references/language-rules.md`
3. Register the agent in `SKILL.md` (Step 3 list + output format + flow diagram)
4. Update this README

**Add a language:**
1. Create `plugins/<lang>/plugin.yml` with agent extensions
2. Create `toolchains/<lang>.yml` with tool mappings
3. Update `references/language-rules.md`

**Add a scan profile:**
1. Create `profiles/<name>.yml` — enable/disable agents, set depth

---

## License

[MIT](LICENSE)
