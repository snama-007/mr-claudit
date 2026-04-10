# Toolchains

Toolchain files tell each agent which **external static analysis tools** to run before Claude's AI analysis kicks in.

## How it works

```
Tool runs first (fast, precise, line-level)
         ↓
Claude analyzes tool output + does own reasoning pass (deep, contextual)
         ↓
Merge results → deduplicate → final report
```

- 🔧 = found by external tool (precise line numbers, known rule ID)
- 🤖 = found by Claude reasoning (logic bugs, design smells, context-aware)

## Adding a toolchain

1. Create `toolchains/<language>.yml`
2. Set `detect` patterns so Mr. Claudit auto-selects it
3. Map tools to agents with their CLI commands
4. Include `fallback` — agents always work without tools (Claude-only mode)

## Installed tools

Tools are optional. If a tool isn't installed, the agent falls back to Claude-only analysis. To install:

**Python:**
```bash
pip install ruff mypy bandit vulture semgrep
```

**JavaScript / TypeScript:**
```bash
npm install -g @biomejs/biome knip snyk typescript
```
