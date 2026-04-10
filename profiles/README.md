# Scan Profiles

Profiles control which agents run and how deep they go.

## Available profiles

| Profile | Agents | Time | Use case |
|---------|--------|------|----------|
| `full` (default) | All 8 | 2-5 min | Full sweep before PR / release |
| `quick` | Clean + Shield | ~30s | Fast check during development |
| `security-only` | Shield + Plumber | 1-2 min | Focused security audit |
| `pre-commit` | Clean + Plumber + Shield + Mentor | 15-30s | Git pre-commit gate |

## Usage

```
Mr. Claudit run                    # full (default)
Mr. Claudit run --quick            # fast lint pass
Mr. Claudit run --security         # security focused
Mr. Claudit run --pre-commit       # staged files only
```

## Creating custom profiles

1. Create `profiles/<name>.yml`
2. Enable/disable agents and set depth (`shallow` / `deep`)
3. Configure Guard thresholds
4. Set toolchain preferences

Mr. Guard is always enabled — this is non-negotiable.
