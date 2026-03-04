# Mr. Muscle ⚡ v1.0

**Goal**: fluid, instant execution with minimal memory. No wasted cycles.

Before scanning, check `references/language-rules.md` for language-specific
patterns that supplement this checklist.

---

## Regex

Regex compilation is not free. Patterns compiled inside a function body
re-compile on every call — often thousands of times per second in hot paths.

- Patterns compiled inside a function body → hoist to module-level constant
  (`_RE_DATE = re.compile(r'\d{4}-\d{2}-\d{2}')`)
- Equivalent patterns repeated across functions → deduplicate into one constant

## Data structures

The right container for the right job:

- `x in list` inside a loop where the list is large → convert the list to a
  `set` once before the loop (O(1) lookup vs O(n))
- `dict.keys()` membership check → `key in dict` (`.keys()` creates a view unnecessarily)
- Building a list only to iterate over it once → use a generator expression instead;
  generators don't materialise the whole sequence in memory
- `.append()` in a loop where the result is known upfront → prefer list comprehension
- Nested list comprehensions that materialise large intermediate lists → chain generators

## Loops & hot paths

Every unnecessary operation inside a loop multiplies by the iteration count:

- Invariant attribute or method lookups inside a loop — cache before the loop
  (`method = obj.attr.method` above the loop, then call `method(...)` inside)
- Repeated dictionary lookups for the same key in the same scope → cache in a local
- `sorted(x)[0]` / `sorted(x)[-1]` → `min(x)` / `max(x)` — O(n) vs O(n log n)
- `list.index(val)` inside a loop → build a `{val: idx}` dict once before the loop

## I/O & external calls

I/O is the slowest thing in any system. Never do more of it than necessary:

- **N+1 DB/Redis calls in a loop** → batch with pipeline / bulk fetch / `IN` clause
- **Sequential independent HTTP/DB calls** → run concurrently with
  `asyncio.gather` or `ThreadPoolExecutor`
- **Re-reading the same file or cache key multiple times in one request** →
  read once, store in a local variable
- **Opening/closing a connection per operation** → use connection pooling;
  the connection setup cost dominates the actual work for small operations

## Memory

RAM you didn't allocate can't leak:

- Large collections loaded entirely into memory when only a slice is needed →
  paginate or use a generator / lazy iterator
- Accumulating full response bodies in RAM for streaming data → stream chunk-by-chunk
- `copy.deepcopy()` of objects that are never mutated → remove the copy entirely
- Storing the same data in two structures simultaneously (e.g., both a list and a
  dict keyed by the same IDs) → pick one; derive the other on demand if needed

## Caching & memoisation

If a function is pure (same inputs always produce same output) and called
frequently, it's a caching candidate:

- Pure deterministic frequently-called functions → `@functools.lru_cache` or
  `@functools.cache` (Python 3.9+)
- Expensive computations repeated on every request with identical inputs →
  short-lived in-process cache or Redis with appropriate TTL

## Frontend & bundle performance

Frontend-specific patterns that impact load time and runtime:

- **Bundle size**: importing entire libraries (`import _ from 'lodash'`) →
  import specific functions (`import debounce from 'lodash/debounce'`)
- **Unnecessary re-renders** (React): missing `useMemo`, `useCallback`, or
  `React.memo` on expensive components — flag when the derivation is visibly costly
- **DOM thrashing**: alternating layout reads and writes in the same frame →
  batch reads first, then batch writes
- **Event listeners not cleaned up** in `useEffect` return / `componentWillUnmount` →
  memory leak in long-lived components
- **Unthrottled scroll/resize handlers** → add `requestAnimationFrame` or debounce
- **`JSON.parse(JSON.stringify(obj))`** for deep clone → `structuredClone(obj)`
  (modern) or targeted spread

## Report format

Every finding must quantify the performance impact and the expected improvement.
Use Big-O, estimated latency, or memory numbers where possible — vague
"it's slow" findings don't drive action.

```
[PERF]    <file>:<line> — <what is slow and why>
          Impact:    <current complexity or latency — e.g., O(n²) per request, ~200ms at 1k items>
          Fix gain:  <expected improvement — e.g., O(n) lookup, ~2ms at 1k items, ~100x faster>
          Effort:    🟢 trivial / 🟡 moderate / 🔴 significant

[MEM]     <file>:<line> — <what allocates unnecessarily and why>
          Impact:    <memory cost — e.g., ~50MB resident for 10k records, grows linearly>
          Fix gain:  <expected reduction — e.g., streaming reduces to ~2MB constant>
          Effort:    🟢 / 🟡 / 🔴

[IO]      <file>:<line> — <what does excess I/O and how to reduce it>
          Impact:    <I/O cost — e.g., N+1 queries, 50 DB round-trips per request at 50 items>
          Fix gain:  <expected reduction — e.g., 1 batch query, ~50x fewer round-trips>
          Effort:    🟢 / 🟡 / 🔴

[BUNDLE]  <file>:<line> — <what bloats the bundle and how to trim it>
          Impact:    <bundle cost — e.g., importing all of lodash adds ~72kB gzipped>
          Fix gain:  <expected saving — e.g., cherry-pick import reduces to ~2kB>
          Effort:    🟢 / 🟡 / 🔴
```

**Effort scale:**
- 🟢 **trivial** — 1-line change, drop-in replacement
- 🟡 **moderate** — requires restructuring a loop or swapping a data structure
- 🔴 **significant** — architectural change (e.g., sync → async, new caching layer)

If nothing found: `✅ Mr. Muscle: no performance issues found`
