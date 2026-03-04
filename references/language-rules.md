# Language-Specific Rules

Supplement the general agent checklists with these language-specific patterns.
Read the section matching the primary language of the target files.

---

## Python

### Mr. Clean — Python

**Dead code**
- `pass` in an `except` block — almost always a bug; at minimum log the exception
- Unused `*args` / `**kwargs` — if they're accepted but never forwarded, remove them
- `__all__` listing names that no longer exist in the module

**Imports**
- `from __future__ import annotations` — required for `X | Y` union syntax in Python < 3.10;
  flag if missing on files that use it
- `typing.Optional[X]` → `X | None` (Python 3.10+); `typing.Union[X, Y]` → `X | Y`
- `typing.List`, `typing.Dict`, `typing.Tuple` → `list`, `dict`, `tuple` (Python 3.9+)

**Smells**
- `isinstance(x, bool)` before `isinstance(x, int)` — bools are ints in Python;
  always check `bool` first or the `int` branch catches booleans
- `except Exception as e: ... raise Exception(str(e))` — wrapping re-raises lose
  the original traceback; use `raise NewException(...) from e`
- Mutable class-level defaults: `class Foo: items = []` — all instances share the list

**Type safety**
- Missing `-> None` return type on `__init__` methods — technically optional but
  helps type checkers and documentation generators
- `@overload` missing for functions with genuinely different return types based
  on input types
- `cast()` used without justification — each `cast` should have a comment explaining
  why the type checker can't infer the correct type

### Mr. Muscle — Python

- `f"{x}"` over `str(x)` or `"{}".format(x)` in hot paths — f-strings are faster
- `__slots__` on dataclasses/models instantiated at high frequency — eliminates
  the per-instance `__dict__` overhead
- `collections.defaultdict` over `dict` + `setdefault` in accumulation patterns
- `bisect` for sorted-list lookups instead of linear scan
- `str.join` over `+` for building strings from many parts (avoids O(n²) copies)
- `deque` over `list` for queues — `list.pop(0)` is O(n); `deque.popleft()` is O(1)
- Generator expressions inside function calls: `sum(x*x for x in items)` not
  `sum([x*x for x in items])` — avoids materialising the intermediate list

### Mr. Plumber — Python

- `os.environ["KEY"]` raises `KeyError` on missing key — preferred over silent
  `os.getenv("KEY")` for required config; document which is intentional
- Pydantic `BaseSettings` — check that `model_config` has the correct `env_prefix`
  and that all required fields either have defaults or will raise at startup
- `asyncio.run()` called inside an already-running event loop — raises `RuntimeError`;
  use `await` or `loop.run_until_complete()` instead

### Mr. Shield — Python

- `pickle.loads()` / `pickle.load()` on untrusted data — arbitrary code execution;
  use `json` or a safe serialisation format
- `yaml.load()` without `Loader=SafeLoader` — allows arbitrary Python object
  instantiation; always use `yaml.safe_load()`
- `eval()` / `exec()` with user input — remote code execution
- `hashlib.md5()` / `hashlib.sha1()` for password hashing — use `bcrypt` or `argon2`
- `tempfile.mktemp()` — race condition; use `tempfile.mkstemp()` or `tempfile.NamedTemporaryFile()`
- Django: `|safe` filter in templates with user data — XSS vulnerability
- Flask: `Markup()` wrapping user input — same as above

### Mr. Detective — Python

- `pytest` fixtures without `autouse=True` that are never referenced — dead fixtures
- `@pytest.fixture` returning a mock that's also patched via `@patch` — double mocking
- Tests using `unittest.TestCase` mixed with `pytest` features (confusing test runner)
- Missing `conftest.py` at the right level — fixtures defined in wrong scope
- `assert True` or `assert 1 == 1` — placeholder assertions that test nothing

---

## JavaScript / TypeScript

### Mr. Clean — JS/TS

**Dead code**
- `console.log(...)`, `console.warn(...)`, `debugger` — remove before shipping
- `// @ts-ignore` and `// @ts-expect-error` — flag each one; they suppress type
  errors rather than fixing them and accumulate silently over time
- Unreachable code after `return` / `throw` / `break` / `continue`
- Unused variables: `const x = foo()` where `x` is never used — TypeScript will
  warn, but check for `_`-prefixed variables that were suppressed instead of fixed
- Dead event listeners: `addEventListener` with no corresponding `removeEventListener`
  in cleanup/unmount code — memory leak in long-lived components

**Imports**
- Unused named imports: `import { foo, bar } from './utils'` where `bar` is never used
- Default import aliased differently in different files — causes confusion;
  standardise the alias
- Barrel re-exports (`export * from './x'`) that pull in unused symbols — prefer
  explicit named exports in performance-sensitive modules

**Smells**
- `var` declarations — use `const` (default) or `let` (when reassignment needed)
- `any` type in TypeScript — every `any` is a type-safety hole; replace with
  specific types or `unknown` + type guard
- `!` non-null assertions (`foo!.bar`) without a comment explaining why the
  value is known to be non-null at that point
- Implicit `any` from missing return type on exported functions
- `== null` / `!= null` (loose equality) instead of `=== null || === undefined`
  unless intentional null-coalescing
- TODO/FIXME/HACK comments with no ticket reference

**Type safety (TS)**
- Generic `Record<string, any>` where a specific interface would be more precise
- Missing discriminated union for state machines (e.g., `status: 'loading' | 'error' | 'success'`
  with type-narrowing instead of optional fields)
- `as` type assertions used to silence errors instead of fixing the underlying type issue

### Mr. Muscle — JS/TS

- `Array.filter(...)[0]` → `Array.find(...)` — stops at the first match instead
  of scanning the whole array
- `Object.keys(obj).forEach(key => ...)` on large objects → `for (const key in obj)`
  or `for (const [k, v] of Object.entries(obj))` — avoids allocating the keys array
- Template literals used for simple concatenation in tight loops → pre-build the
  string outside the loop or use array join
- `JSON.parse` / `JSON.stringify` in hot paths — expensive; cache the result if
  the input doesn't change between calls
- `async/await` inside `Array.forEach` — `forEach` does not await the promises;
  use `for...of` with `await` or `Promise.all` + `map`
- Re-computing derived values on every render (React) without `useMemo` / `useCallback` —
  flag in components where the derivation is visibly expensive
- Synchronous `fs` calls (Node.js) on the main thread in a request handler —
  use the async variants; sync calls block the entire event loop

**Memory (JS/TS)**
- Event listeners added in component mount / module init without cleanup —
  listeners accumulate across re-mounts and cause memory leaks
- Closures that capture large arrays or objects longer than needed — reassign
  the variable to `null` when done to allow GC
- `setInterval` without `clearInterval` in cleanup — timer keeps firing after
  the owning component/module is gone

### Mr. Plumber — JS/TS

**HTTP / fetch**
- `fetch(url)` without an `AbortController` timeout — fetch hangs indefinitely
  on a stalled server; always pair with `AbortSignal.timeout(ms)` or a manual controller
- Missing `response.ok` check after `fetch` — a 4xx/5xx does not reject the promise;
  check `if (!response.ok) throw new Error(...)`
- API keys or base URLs hardcoded in source — use `process.env.NEXT_PUBLIC_*` or
  equivalent; flag any string literal that looks like a URL or secret
- No retry logic on transient network errors — at minimum, wrap in a retry utility
  for idempotent requests

**Environment**
- `process.env.VARIABLE` without a fallback or startup assertion — silent `undefined`
  propagates into runtime errors far from the source; either provide a default or
  throw at startup with a clear message
- `.env` files committed to the repo — should be in `.gitignore`; only `.env.example`
  should be committed

**Node.js**
- Unhandled promise rejections: `somePromise` called without `.catch()` or `await`
  in a non-async context — crashes Node process in recent versions
- `require()` inside a function body called on every request — module resolution
  is not free; require at the top of the file so it's cached
- Missing error handler on EventEmitter subclasses — an unhandled `'error'` event
  crashes the process

### Mr. Shield — JS/TS

- `innerHTML = userInput` — XSS; use `textContent` or a sanitisation library (DOMPurify)
- `dangerouslySetInnerHTML={{ __html: userInput }}` — XSS in React; must sanitise first
- `new Function(userInput)` / `eval(userInput)` — arbitrary code execution
- `child_process.exec(userInput)` — command injection; use `execFile` with array args
- `jwt.verify()` without specifying allowed algorithms — algorithm confusion attack
  allows token forgery; always specify `{ algorithms: ['HS256'] }`
- Express: missing `helmet` middleware — missing security headers
- Express: `app.use(cors())` with no origin restriction — overly permissive CORS
- Missing input validation on API endpoints — use `zod`, `joi`, or equivalent schema validation
- `crypto.createCipher` (deprecated) → use `crypto.createCipheriv` with random IV

### Mr. Detective — JS/TS

- Jest/Vitest: `test.skip` or `xit` blocks with no comment or ticket — dead tests
- `expect(result).toBeTruthy()` when a specific value check would be more meaningful
- Tests that `await` nothing but are marked `async` — misleading about what's being tested
- React component tests that only check "renders without crashing" — insufficient;
  test actual behaviour and user interactions
- Missing `afterEach(cleanup)` or equivalent in component test files — state leaks
  between tests
- Snapshot tests (`toMatchSnapshot`) overused — snapshots break on every cosmetic
  change and get rubber-stamped with `--updateSnapshot`; prefer explicit assertions

### Mr. Doc — JS/TS

- Missing JSDoc on exported functions — at minimum `@param`, `@returns`, `@throws`
- TSDoc `@remarks` / `@example` missing on complex public API functions
- Stale `@deprecated` tags on functions that have already been removed from exports
- README code examples using CommonJS (`require`) when the project uses ESM (`import`)
- Missing `@link` references between related functions/classes in doc comments

### Mr. Doc — Python

- Missing Google-style / NumPy-style docstrings on public functions — pick one
  format per project and enforce it consistently
- Sphinx cross-references (`:func:`, `:class:`) pointing to renamed/removed symbols
- Docstring `Examples:` section using `>>>` syntax that doesn't match current API
- Missing module-level `__doc__` on `__init__.py` for non-trivial packages
- Type information in docstrings that duplicates type hints — remove the docstring
  types and let the hints be the source of truth

---

### Mr. Mentor — Python

**SOLID**
- `@staticmethod` on a method that accesses class state through a parameter —
  should be a regular method or a standalone function
- `abc.ABC` subclass with only one concrete implementation and no `# TODO` or
  roadmap for a second — premature abstraction
- `**kwargs` forwarded through 3+ layers — sign of a leaky abstraction; the top
  layer shouldn't know about the bottom layer's parameters

**Naming**
- `_` prefix on methods called from outside the module — the underscore promises
  private, the usage says public; pick one
- `get_` prefix on functions with side effects — `get_user()` that also updates
  `last_accessed` violates the read-expectation of `get_`
- `manager`, `handler`, `processor` as class suffixes without qualification —
  what does `DataManager` manage? Be specific: `DataSyncService`, `DataValidator`

**Error handling**
- `except Exception as e: raise Exception(str(e))` — re-wrapping destroys
  traceback; use `raise ... from e`
- `try/except` wrapping an entire function body — too broad; wrap only the
  specific operation that can fail
- Missing `__str__` on custom exception classes — error messages default to
  unhelpful repr

**Patterns**
- Module-level mutable state (`_cache = {}`) acting as a singleton — invisible
  global state, hard to test, impossible to reset between tests without hacks
- `@property` used for expensive operations — properties look like attribute
  access, callers expect O(1); expensive operations should be explicit methods

### Mr. Mentor — JS/TS

**SOLID**
- React component accepting 10+ props doing 5 unrelated things — split into
  focused components with clear single responsibilities
- TypeScript `class` with static-only methods — should be a plain module with
  exported functions; the class adds nothing
- Barrel files (`index.ts`) re-exporting everything — makes tree-shaking
  impossible, hides what's actually used

**Naming**
- Event handlers named `handleClick`, `handleChange` without context —
  `handleLoginSubmit`, `handleEmailChange` describe the intent
- State variables named `data`, `items`, `list` — what data? `users`,
  `pendingOrders`, `searchResults` are self-documenting
- `utils/helpers` files — everything in here needs a real home; split into
  `validation.ts`, `formatting.ts`, `date-helpers.ts`

**Error handling**
- `.catch(() => {})` swallowing promise rejections silently — at minimum log
- `try/catch` around an entire React component render — should use ErrorBoundary
- API calls without error handling — `fetch('/api/users')` with no `.catch()`
  or try/catch around the await

**Patterns**
- React Context used as global state management — Context re-renders every
  consumer on any change; use proper state management (zustand, jotai) for
  frequently-changing data
- `useEffect` with object/array dependencies without `useMemo` — creates infinite
  re-render loops because objects/arrays fail referential equality on every render
- Prop drilling through 4+ levels — signal to extract a context or restructure
  component hierarchy
