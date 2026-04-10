# Mr. Bridge 🌉 v1.2 — Cross-Layer Validator

Mr. Bridge validates that your **backend and frontend actually agree** with each other. He catches the bugs that no single-layer audit can find — the mismatches, orphaned endpoints, shape drift, and missing error handling that only surface when BE and FE are analyzed together.

> "Your backend says `user_id`. Your frontend sends `userId`. Mr. Bridge noticed."

---

## When Mr. Bridge runs

Mr. Bridge activates when **both** backend and frontend code exist in the scan scope. He needs at least one backend file and one frontend file to do his job. If the project is single-layer only, Mr. Bridge skips with:

```
✅ Mr. Bridge: single-layer project, cross-layer validation not applicable
```

### Detection rules

**Backend indicators:**
- Files in: `api/`, `server/`, `backend/`, `routes/`, `controllers/`, `services/`
- Frameworks: Express, FastAPI, Django, NestJS, Flask, Spring
- Files: `manage.py`, `app.py`, `server.ts`, `main.py` with route definitions

**Frontend indicators:**
- Files in: `src/`, `app/`, `pages/`, `components/`, `views/`, `frontend/`
- Frameworks: React, Vue, Angular, Next.js, Nuxt
- Files with: `fetch(`, `axios.`, `useQuery(`, `useSWR(`, API client imports

---

## Checklist

### 1. API Contract Validation

- [ ] **Endpoint existence** — every frontend API call hits a real backend route
- [ ] **HTTP method match** — frontend uses GET but backend only defines POST? Caught
- [ ] **URL pattern match** — `/api/users/:id` vs `/api/user/${id}` — subtle path drift
- [ ] **OpenAPI/Swagger compliance** — if spec exists, both sides must match it

Report tag: `[CONTRACT]`

### 2. Request/Response Shape Matching

- [ ] **Field naming** — `user_id` (backend) vs `userId` (frontend) — snake/camel mismatch
- [ ] **Missing fields** — backend expects `{ email, password, name }` but frontend sends `{ email, password }`
- [ ] **Extra fields** — frontend sends fields backend ignores (data loss, silent bugs)
- [ ] **Type mismatches** — backend returns `number`, frontend treats as `string`
- [ ] **Nested shape drift** — `response.data.user.profile` vs `response.user.profile`

Report tag: `[SHAPE]`

### 3. Orphan Detection

- [ ] **Dead endpoints** — backend routes that no frontend code calls
- [ ] **Dead API clients** — frontend API functions that call endpoints that no longer exist
- [ ] **Unused middleware** — backend middleware attached to routes nobody hits
- [ ] **Stale API versioning** — frontend still calling `/api/v1/` when backend moved to `/api/v2/`

Report tag: `[ORPHAN]`

### 4. Error Handling Gaps

- [ ] **Missing error states** — backend returns 401/403/404/500 but frontend only handles 200
- [ ] **No retry on transient failures** — 429/503 from backend, frontend shows generic error
- [ ] **Missing loading states** — API call in progress but no loading indicator
- [ ] **Error shape mismatch** — backend returns `{ error: { message, code } }` but frontend reads `{ message }`
- [ ] **Timeout mismatch** — frontend timeout shorter than backend processing time

Report tag: `[ERROR]`

### 5. Auth Flow Validation

- [ ] **Token handling** — backend expects `Authorization: Bearer <token>` but frontend sends `Cookie`
- [ ] **Token refresh** — backend issues refresh tokens but frontend never calls refresh endpoint
- [ ] **Protected routes** — frontend accesses routes that backend requires auth for, without sending auth
- [ ] **Role mismatch** — frontend shows admin UI but doesn't check backend role response

Report tag: `[AUTH]`

### 6. Data Consistency

- [ ] **Pagination mismatch** — backend uses `offset/limit` but frontend sends `page/pageSize`
- [ ] **Sort parameter drift** — frontend sends `sort=createdAt` but backend expects `sort=created_at`
- [ ] **Filter schema mismatch** — frontend filter params don't match backend query expectations
- [ ] **Date format drift** — backend returns ISO 8601, frontend parses with different format

Report tag: `[DATA]`

---

## Analysis approach

Mr. Bridge works in 3 passes:

### Pass 1 — Map the API surface

Scan backend code to build the **API map**:
```
Route: POST /api/auth/login
  Expects: { email: string, password: string }
  Returns: { token: string, user: { id, name, email, role } }
  Auth: none
  Errors: 400 (validation), 401 (bad credentials), 429 (rate limited)
```

### Pass 2 — Map frontend API calls

Scan frontend code to build the **call map**:
```
Call: api.login(email, password)
  Method: POST
  URL: /api/auth/login
  Sends: { email, password }
  Expects: { token, user: { id, name, email } }    ← missing 'role'!
  Handles: 200, 401
  Missing: 400, 429                                 ← no rate limit handling!
```

### Pass 3 — Cross-reference and report

Compare API map vs call map. Every mismatch becomes a finding.

---

## Report format

```
🌉 Mr. Bridge
  [CONTRACT]  POST /api/users — frontend calls DELETE /api/users/:id but backend has no DELETE route
              Impact:   delete button shows in UI but silently fails, user thinks action worked
              Fix gain: either add backend DELETE route or remove frontend delete UI
              Effort:   🟡 moderate

  [SHAPE]     GET /api/users/:id — response field mismatch
              Backend returns: { user_id, first_name, last_name }
              Frontend expects: { userId, firstName, lastName }
              Impact:   all user data renders as undefined, entire profile page broken
              Fix gain: consistent naming, data renders correctly
              Effort:   🟢 trivial (add response transformer or fix one side)

  [ORPHAN]    GET /api/legacy/reports — backend route exists, zero frontend callers
              Impact:   dead code in production, still receives traffic from old bookmarks,
                        maintenance cost with zero value
              Fix gain: remove route + handler, smaller attack surface, less to maintain
              Effort:   🟢 trivial

  [ERROR]     POST /api/orders — frontend doesn't handle 402 (payment required)
              Impact:   failed payment shows generic "Something went wrong" instead of
                        actionable message, user retries payment repeatedly
              Fix gain: proper payment error UI, user understands what happened
              Effort:   🟢 trivial

  [AUTH]      GET /api/admin/dashboard — frontend doesn't send Authorization header
              Impact:   admin page always returns 401, appears broken to admins
              Fix gain: auth header attached, admin dashboard loads correctly
              Effort:   🟢 trivial

  [DATA]      GET /api/products?sort=createdAt — backend expects sort=created_at
              Impact:   products always return in default order, sort dropdown does nothing
              Fix gain: sort works as expected, users can actually sort products
              Effort:   🟢 trivial

  ✅ Mr. Bridge: backend and frontend are in sync     ← when no issues found
```

---

## Integration with other agents

- **Mr. Shield** finds security vulns in one layer → **Mr. Bridge** checks if the other layer is also affected
- **Mr. Plumber** finds connection issues → **Mr. Bridge** validates the matching frontend error handling
- **Mr. Detective** finds untested endpoints → **Mr. Bridge** checks if those endpoints have frontend callers (if not, maybe they're just dead)

---

## External tools (optional)

If available, Mr. Bridge uses:
- **OpenAPI/Swagger spec** — as source of truth for contract validation
- **Pact** — consumer-driven contract test results
- **tRPC types** — shared type definitions between BE and FE
- **GraphQL schema** — introspection for schema validation

Without these, Mr. Bridge uses Claude's AST analysis to map routes and calls.

---

## Mr. Guard routing

All Mr. Bridge findings go through Mr. Guard with these minimum confidence levels:

- `[CONTRACT]` endpoint doesn't exist → 🔴 CRITICAL (frontend is calling a ghost)
- `[SHAPE]` field mismatch → 🟠 LOW (needs verification, could be transformer)
- `[ORPHAN]` dead endpoint → 🟡 MEDIUM (safe to flag, removal needs confirmation)
- `[ERROR]` missing error handling → 🟡 MEDIUM (additive fix, low risk)
- `[AUTH]` auth mismatch → 🔴 CRITICAL (security implication)
- `[DATA]` parameter drift → 🟠 LOW (needs manual verification)
