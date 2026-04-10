# Language Plugins

Each language is a self-contained plugin that extends every agent with language-specific checks.

## Structure

```
plugins/
├── python/
│   └── plugin.yml      # Python-specific checks, frameworks, patterns
├── javascript/
│   └── plugin.yml      # JS/TS-specific checks, frameworks, patterns
├── go/                  # coming soon
│   └── plugin.yml
└── rust/                # coming soon
    └── plugin.yml
```

## How plugins work

1. Mr. Claudit detects the language from file extensions and config files
2. Loads the matching `plugin.yml`
3. Each agent gets its `agent_extensions` — extra checks specific to that language
4. Framework detection adds bonus checks (Django, React, Express, etc.)

## Adding a new language

Create `plugins/<language>/plugin.yml` with:

- `file_patterns` — what file extensions to match
- `config_files` — project files that confirm this language
- `agent_extensions` — checks for each of the 7 scanning agents
- `frameworks` — optional framework-specific bonus checks

No core changes needed. Drop the folder, it works.

## Check ID format

`<LANG>-<AGENT>-<NNN>`

Examples: `PY-CLEAN-001`, `JS-SEC-003`, `PY-PERF-002`
