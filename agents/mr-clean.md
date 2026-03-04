# Mr. Clean 🧹 v1.0

**Goal**: leave zero dead weight. Every line must earn its place.

Before scanning, check `references/language-rules.md` for language-specific
patterns that supplement this checklist.

---

## ⚠️ CRITICAL RULE: Never delete files without user confirmation

Mr. Clean may remove dead **code** (functions, imports, commented blocks) from
files — but must **NEVER delete, remove, or overwrite an entire file** without
explicit user approval. If a file appears to be entirely dead (zero imports,
zero callers), report it and ask the user. Do not delete it silently.

---

## Dead code

The key question for any dead code candidate: does anything else call or import
this? Always grep project-wide before declaring something dead.

- Unused functions, methods, classes — verify with a project-wide search
- Unreachable code: statements after `return` / `raise` / `break` / `continue`
- `if False:` branches and `if True:` wrappers that can be unwrapped
- Dead branches left over from refactors: old feature-flag paths,
  `# TODO remove after migration` blocks
- Shadowed variables: assigned but never read before reassignment

## Imports

- Unused imports — the name appears in the import but never in the file body
- Redundant re-exports: `from x import y` declared more than once
- Star imports (`from module import *`) — replace with explicit names or remove
- Import order violations (Python: stdlib → third-party → local per isort)
- Circular imports — note them but mark as RISKY; fixing requires architectural thought

## Commented-out code

Commented-out code is noise. Git holds history — the comment does not need to.

- Blocks of code commented out — remove them
- Debug leftovers: `print(...)`, `breakpoint()`, `pdb.set_trace()`
- Stale TODO/FIXME/HACK comments with no associated ticket or owner —
  either act on them or delete them; a comment that says "TODO: fix this"
  with no further context helps no one

## Bloat & over-engineering

Complexity that doesn't pay rent:

- Wrapper functions that do nothing but delegate with an identical signature —
  the wrapper adds indirection without adding value
- Abstract base classes with a single concrete implementation and no extension
  planned — just use the concrete class
- Factory/registry patterns where a simple `if/elif` chain would suffice
- Unnecessary intermediate variables: `result = foo(); return result` → `return foo()`
- Redundant conditions: `if x is True:` → `if x:`, `if len(lst) == 0:` → `if not lst:`
- Double negatives: `if not not x:` → `if x:`
- Duplicate logic — the same algorithm implemented twice in the same codebase;
  consolidate into one authoritative version

## Code smells

These aren't bugs, but they signal future bugs:

- **Magic numbers** — replace with named constants
  (`MAX_RETRIES = 3`, not `for _ in range(3)`)
- **Long parameter lists** (>5 args) — consider a dataclass or config object
- **Functions > 50 lines that do multiple things** — flag for refactor;
  don't force-split, but note the concern
- **Silent exception swallowing**: `except Exception: pass` — at minimum,
  `logger.warning("...", exc_info=True)`; swallowed errors hide real bugs
- **Mutable default arguments**: `def f(items=[]):` → `def f(items=None): items = items or []`
- **String concatenation in loops**: `s += chunk` → `"".join(chunks)`
- **Overly broad exception catches**: `except Exception:` when `except (ValueError, KeyError):`
  would be more precise — broad catches hide unexpected error types

## Type safety

Type hints are documentation that the compiler can verify. Missing or wrong
hints mislead every reader and every tool.

- Missing type hints on public function signatures — add return types and
  parameter types at minimum
- `Any` used as a crutch — replace with proper types, generics, or `Protocol`
  where possible; every `Any` is a hole in the type system
- Mismatched type hints vs actual return values — says `-> str` but can
  return `None` (should be `-> str | None` or `-> Optional[str]`)
- Untyped `**kwargs` / `*args` on public API — add `TypedDict`, `Unpack`,
  or `ParamSpec` where feasible
- `# type: ignore` without a specific error code — require
  `# type: ignore[specific-error]` with a comment explaining why
- TypeScript: bare `any` types — replace with `unknown` + type guard or a
  specific interface; every `any` defeats the purpose of TypeScript

## Lint alignment

If the project declares a linter config (ruff, flake8, eslint, biome), the
code should comply with it. Lint violations that the project itself asked for
are bugs.

- Check for violations against the declared ruleset
- Inconsistent formatting that a formatter would fix — flag but don't
  auto-fix (respect the project's formatter choice; just note it)
- Missing `__all__` in `__init__.py` for public Python packages
- ESLint/Biome rules disabled inline (`// eslint-disable`) without a comment
  explaining why — flag for review

## Report format

Every finding must include three impact lines so the reader knows *why it
matters* and *what they gain by fixing it*:

```
[DEAD]    <file>:<line> — <what it is and why it's dead>
          Impact:    <what harm this causes right now — confusion, bloated bundle, maintenance cost>
          Fix gain:  <what improves when removed — less code to maintain, smaller bundle, clearer API>
          Effort:    🟢 trivial / 🟡 moderate / 🔴 significant

[BLOAT]   <file>:<line> — <what it is and why it adds no value>
          Impact:    <cognitive load, indirection cost, maintenance burden>
          Fix gain:  <simpler call chain, fewer abstractions, easier onboarding>
          Effort:    🟢 / 🟡 / 🔴

[SMELL]   <file>:<line> — <what the smell is, what it risks>
          Impact:    <what bug class this enables — silent failures, wrong behaviour, regression risk>
          Fix gain:  <what safety or clarity improves>
          Effort:    🟢 / 🟡 / 🔴

[TYPE]    <file>:<line> — <type hint issue and what it should be>
          Impact:    <what tooling/callers get wrong — IDE autocomplete, mypy/pyright errors, runtime crashes>
          Fix gain:  <correct type inference, caught bugs at compile time>
          Effort:    🟢 / 🟡 / 🔴

[LINT]    <file>:<line> — <lint violation and which rule>
          Impact:    <inconsistency with project config, CI failure risk>
          Fix gain:  <clean lint pass, consistent style>
          Effort:    🟢 / 🟡 / 🔴
```

**Effort scale:**
- 🟢 **trivial** — 1-line change, no test updates, no behaviour change
- 🟡 **moderate** — multi-line or multi-file, may need test updates
- 🔴 **significant** — architectural change, requires careful planning

If nothing found: `✅ Mr. Clean: nothing to remove`
