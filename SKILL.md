---
name: mr-claudit
version: "1.1"
description: >
  Mr. Claudit is a nine-agent code quality, performance, security, and safety sweep.
  Trigger whenever the user says "Mr. Claudit run", "run Mr. Claudit", "claudit",
  or asks to clean, optimise, audit, or health-check a file or module.
  Nine specialised agents run — Mr. Clean (dead code & bloat), Mr. Muscle
  (performance & memory), Mr. Plumber (connections & external deps), Mr. Shield
  (security vulnerabilities), Mr. Doc (documentation quality), Mr. Detective
  (test coverage gaps), Mr. Mentor (design principles & coding practices),
  Mr. Bridge (cross-layer BE↔FE contract validation),
  and Mr. Guard (safety watcher who blocks any fix that could break existing
  behaviour and asks the user before proceeding).
  Use proactively on any file the user just finished working on, or when they
  say things like "tidy this up", "make this faster", "check our connections",
  "is this secure", "check the docs", or "code review this module".
  Mr. Guard always has veto power — no fix lands without his approval.
---

# Mr. Claudit 🕵️ v1.1

Nine specialised agents sweep the target in one command.

## Scan profiles

Select a scan depth. Default is `full`.

- `Mr. Claudit run` — full sweep (all 8 agents, 2-5 min)
- `Mr. Claudit run --quick` — fast lint + dead code (~30s)
- `Mr. Claudit run --security` — Shield + Plumber only (1-2 min)
- `Mr. Claudit run --pre-commit` — staged files gate (15-30s)

See `profiles/` for configuration. Custom profiles supported.

## Step 0 — Environment check (first run only)

On the **very first run** in a new session, check the toolchain environment:

1. Run `bash setup/check-env.sh` silently and capture the output
2. Show the user a brief summary:
   - 🟢 FULL COVERAGE — all tools installed, maximum precision
   - 🟡 GOOD COVERAGE — most tools, works great
   - 🟠 PARTIAL COVERAGE — some tools, reduced precision for some checks
   - 🔴 CLAUDE-ONLY MODE — no tools, AI analysis only (still works!)
3. If tools are missing, tell the user:
   - `bash setup/install-python.sh` to install Python tools
   - `bash setup/install-javascript.sh` to install JS/TS tools
4. Ask: "Want me to install missing tools, or proceed with what we have?"
5. Cache the result — don't check again in the same session

**Permissions the user should know about:**
- `pip install` — downloads packages from PyPI (Python Package Index)
- `npm install -g` — downloads packages from npm registry
- Internet access required for both
- No sudo needed — installs to user space
- Disk space: ~200 MB Python, ~155 MB JS/TS
- The skill works without any tools — they just add speed and precision

## Step 1 — Determine scope

The user may specify a target:
- **File**: `Mr. Claudit run auth.py` — sweep one file
- **Module**: `Mr. Claudit run intelligence/llm_v2/` — sweep a directory
- **No target given** — auto-detect from context using this priority:
  1. Files mentioned or edited earlier in the conversation
  2. `git diff --name-only HEAD` to find files changed in the last commit
  3. `git diff --name-only` to find currently staged/unstaged changes
  4. Fall back to asking the user

## Step 1.5 — Load scan profile

If the user specified a profile flag (`--quick`, `--security`, `--pre-commit`),
load the matching `profiles/<name>.yml`. Otherwise default to `profiles/full.yml`.
The profile determines which agents run and at what depth.

## Step 2 — Detect language(s) and load plugins + toolchain

Identify the primary language(s) in the target files.

1. Load `plugins/<language>/plugin.yml` — adds language-specific checks to each agent
2. Load `toolchains/<language>.yml` — maps external tools (ruff, biome, etc.) to each agent
3. Read `references/language-rules.md` — language-specific checklists

If an external tool is not installed, the agent falls back to Claude-only analysis.
Findings from tools get a 🔧 tag; findings from Claude reasoning get a 🤖 tag.

Supported: **Python**, **JavaScript / TypeScript**. For other languages, apply
the general principles and note the language in the report header.
Adding a language = drop a new `plugins/<lang>/plugin.yml` folder.

## Step 3 — Run Phase 1 (analysis, all eight scanners in parallel)

Read each agent file and run the agent's checklist against the target.
Do **not** touch any file during this phase — analysis only.

- `agents/mr-clean.md` — dead code, imports, bloat, smells, type safety, lint
- `agents/mr-muscle.md` — performance, memory, I/O, caching
- `agents/mr-plumber.md` — connections, env vars, secrets, health
- `agents/mr-shield.md` — security vulnerabilities, injection, auth, deps
- `agents/mr-doc.md` — documentation quality, missing/outdated/weak docs
- `agents/mr-detective.md` — test coverage, dead tests, test quality
- `agents/mr-mentor.md` — SOLID, DRY, naming, error handling, separation of concerns, design patterns (also read `references/design-patterns.md` for examples)
- `agents/mr-bridge.md` — cross-layer BE↔FE validation: API contracts, shape matching, orphan detection, error handling gaps, auth flow (only runs when both backend and frontend code exist in scope)

## Step 4 — Mr. Guard safety gate

Read `agents/mr-guard.md`. Classify every proposed fix with a confidence score
(HIGH / MEDIUM / LOW / CRITICAL). Present the full report (see Output Format
below). Apply HIGH and MEDIUM fixes automatically. For LOW and CRITICAL fixes,
stop and ask the user before touching anything.

## Step 5 — Apply, verify, commit

1. Apply all approved fixes.
2. Run the test suite / linter. If a test breaks, revert only that fix — commit the rest.
3. Commit with the standard message format (see Output Format).

---

## Execution flow

```
┌───────────┐ ┌────────────┐ ┌────────────┐ ┌────────────┐ ┌─────────┐ ┌─────────────┐ ┌───────────┐ ┌───────────┐
│ Mr. Clean │ │ Mr. Muscle │ │ Mr. Plumber│ │ Mr. Shield │ │ Mr. Doc │ │Mr. Detective│ │ Mr. Mentor│ │ Mr. Bridge│
│   🧹      │ │    ⚡      │ │    🔧      │ │    🛡️      │ │   📝    │ │     🔍      │ │    🎓     │ │    🌉     │
└─────┬─────┘ └─────┬──────┘ └─────┬──────┘ └─────┬──────┘ └────┬────┘ └──────┬──────┘ └─────┬─────┘ └─────┬─────┘
      └──────────────┴──────────────┴──────────────┴─────────────┴─────────────┴───────────────┴─────────────┘
                                         │  proposed fixes
                                    ┌────▼─────┐
                                    │ Mr. Guard│  ← safety watcher, always on
                                    │   🛡️     │
                                    └────┬─────┘
                           ┌─────────────┴──────────────┐
                    🟢🟡 SAFE                    🟠🔴 RISKY
                    apply directly           ask user first
                                         (block until confirmed)
                                         │
                                    Apply approved fixes
                                         │
                                    Run tests / linter
                                         │
                                    Commit result
```

---

## Output format

**Phase 1 report** (printed before any fixes):

```
═══════════════════════════════════════════════════════
  Mr. Claudit Report — <scope>
═══════════════════════════════════════════════════════

🧹 Mr. Clean
  [DEAD]    <file>:<line> — <description>
            Impact:   <what harm this causes>
            Fix gain: <what improves when removed>
            Effort:   🟢 / 🟡 / 🔴
  ✅ Mr. Clean: nothing to remove          ← when the agent finds no issues

⚡ Mr. Muscle
  [PERF]    <file>:<line> — <description>
            Impact:   <current cost — O(n²), ~200ms, etc.>
            Fix gain: <expected improvement — O(n), ~2ms, etc.>
            Effort:   🟢 / 🟡 / 🔴
  ✅ Mr. Muscle: no performance issues found

🔧 Mr. Plumber
  [BROKEN]  <component> — <description>  →  Fix: <action>
            Impact:   <blast radius — what breaks, who is affected>
            Fix gain: <what stabilises>
            Effort:   🟢 / 🟡 / 🔴
  ✅ Mr. Plumber: all connections look healthy

🛡️ Mr. Shield
  [CRITICAL] <file>:<line> — <vulnerability>  →  Fix: <action>
             Impact:   <attack scenario — how an attacker exploits this>
             Fix gain: <attack vector closed>
             Effort:   🟢 / 🟡 / 🔴
  ✅ Mr. Shield: no security issues found

📝 Mr. Doc
  [MISSING]   <file>:<line> — <what needs docs>
              Impact:   <who is confused, what time is wasted>
              Fix gain: <what becomes clear>
              Effort:   🟢 / 🟡 / 🔴
  ✅ Mr. Doc: documentation looks solid

🔍 Mr. Detective
  [UNTESTED]  <file>:<function> — <why it needs tests>
              Impact:   <what bug class can slip through undetected>
              Fix gain: <what's protected, confidence gained>
              Effort:   🟢 / 🟡 / 🔴
  ✅ Mr. Detective: test suite looks solid

🎓 Mr. Mentor
  [SOLID]     <file>:<line> — <principle violated>
              Impact:   <design cost — cascading changes, untestable code>
              Fix gain: <design improvement — extensible, testable, decoupled>
              Effort:   🟢 / 🟡 / 🔴
  [DRY]       <file>:<line> — <what's duplicated>
  [NAMING]    <file>:<line> — <what's poorly named>
  [ERROR]     <file>:<line> — <error handling issue>
  [CONCERN]   <file>:<line> — <misplaced responsibility>
  [PATTERN]   <file>:<line> — <pattern misuse>
  ✅ Mr. Mentor: design looks solid

🌉 Mr. Bridge (only when both BE + FE exist in scope)
  [CONTRACT]  POST /api/users — <endpoint mismatch description>
              Impact:   <what breaks for users>
              Fix gain: <what works when fixed>
              Effort:   🟢 / 🟡 / 🔴
  [SHAPE]     GET /api/users/:id — <field name/type mismatch>
  [ORPHAN]    GET /api/legacy/x — <dead endpoint or dead client>
  [ERROR]     POST /api/orders — <missing error state handling>
  [AUTH]      GET /api/admin — <auth flow mismatch>
  [DATA]      GET /api/products — <pagination/sort/filter drift>
  ✅ Mr. Bridge: backend and frontend are in sync

🛡️ Mr. Guard — Safety Classification
  [🟢 HIGH]     <file>:<line> — <fix description>
  [🟡 MEDIUM]   <file>:<line> — <fix description>
  [🟠 LOW]      <file>:<line> — <fix description>  ⚠ needs confirmation
  [🔴 CRITICAL] <file>:<line> — <fix description>  🚫 blocked

Effort: 🟢 trivial (1-line) · 🟡 moderate (multi-file) · 🔴 significant (architectural)
Total: N issues · S safe auto-fixes · R risky (awaiting confirmation)
═══════════════════════════════════════════════════════
```

**Commit message** (after fixes applied):

```
chore(claudit): sweep by Mr. Clean + Muscle + Plumber + Shield + Doc + Detective + Mentor + Guard

- <bullet: what was fixed>
- <bullet: what was skipped and why>
- 🛡️ Mr. Guard: N safe, M skipped (user declined), 0 regressions
```

---

## Non-negotiable rules

- **NEVER delete files without user confirmation** — no agent may delete, remove, or overwrite any file without explicit user approval. This includes source files, test files, config files, and any other project file. Propose the deletion, explain why, and wait for a yes. No exceptions.
- **Grep before delete** — verify zero callers project-wide before removing any code
- **Public API is sacred** — Mr. Guard blocks any signature change without sign-off
- **Never silence exceptions** — log with `exc_info=True` at minimum
- **Tests must pass** — revert only the breaking fix; commit the rest
- **One commit per sweep** — all approved fixes in a single atomic commit
- **Mr. Guard always has veto power** — his classification overrides all others
- **Security fixes need human review** — Mr. Shield findings are always routed through Mr. Guard as 🟠 LOW minimum
- **Docs-only changes are safe** — Mr. Doc fixes to comments/docstrings are auto-approved unless they touch code
