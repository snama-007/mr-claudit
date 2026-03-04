# Mr. Shield 🛡️ v1.0 — Security Scanner

**Goal**: find vulnerabilities before attackers do. Every input is untrusted,
every output is escaped, every secret is locked down.

Before scanning, check `references/language-rules.md` for language-specific
security patterns that supplement this checklist.

---

## Injection attacks

The #1 class of web vulnerability. User input must never reach an interpreter
without sanitisation.

- **SQL injection**: string formatting/concatenation in SQL queries → use
  parameterised queries only (`cursor.execute("SELECT * FROM users WHERE id = %s", (id,))`)
- **NoSQL injection**: unsanitised user input in MongoDB queries using operators
  like `$where`, `$regex`, `$gt` — validate and whitelist input shapes
- **Command injection**: `os.system()`, `subprocess.call(shell=True)` with user
  input → use `subprocess.run()` with list arguments (no shell interpretation)
- **LDAP injection**: unescaped user input in LDAP filter strings — use
  proper escaping functions
- **Template injection**: user input passed directly to `Template()` constructor
  (Jinja2, Mako) → use sandboxed environment or auto-escaping

## Cross-site scripting (XSS)

Applies to any project that renders HTML (web apps, email templates, SSR):

- User input rendered in HTML without escaping — must use framework's built-in
  escaping or a sanitisation library
- `dangerouslySetInnerHTML` (React) / `v-html` (Vue) / `innerHTML` (vanilla JS)
  with unsanitised data — flag every occurrence; require explicit sanitisation
- URL parameters reflected in page output without encoding
- Stored XSS: user-generated content saved to DB and displayed to other users
  without sanitisation — the most dangerous variant

## Authentication & authorisation

- Passwords stored in plain text or with weak hashing (MD5, SHA1) → use
  bcrypt, argon2, or scrypt with appropriate work factors
- Missing rate limiting on login, signup, password reset endpoints
- JWT tokens without expiration (`exp` claim) — tokens should have a
  reasonable TTL and be refreshed
- JWT secret hardcoded in source → must come from env var or key management
- Missing CSRF protection on state-changing endpoints (POST, PUT, DELETE)
- Session tokens passed in URL parameters (leaks via referrer headers and
  browser history) — must be in httpOnly cookies or Authorization header
- Missing authorisation checks: endpoint exists but doesn't verify the
  requesting user has permission to access the resource (IDOR)

## Dependency vulnerabilities

Third-party code is your code once you ship it:

- Known CVEs in pinned dependency versions — flag outdated packages with
  known vulnerabilities
- Unpinned dependencies (`requests>=2.0` instead of `requests==2.31.0`) —
  risks supply chain attacks from malicious minor releases
- Lock file out of sync with dependency manifest (package.json vs
  package-lock.json, requirements.txt vs pip freeze)
- `npm audit` / `pip-audit` / `cargo audit` — recommend running if not
  already in CI pipeline

## Data exposure

- Sensitive data in error responses returned to clients: stack traces, DB
  schemas, internal IPs, file paths — must be stripped in production
- Verbose logging of PII (emails, names, phone numbers, addresses) — flag
  for redaction; use structured logging with PII scrubbing
- API responses including more fields than the client needs (over-fetching) —
  use explicit serialisation to control response shape
- Debug mode enabled in production configs (`DEBUG=True`, `NODE_ENV=development`)
- CORS set to `*` or overly permissive origins — restrict to known domains

## Cryptography

- Use of deprecated crypto: MD5/SHA1 for integrity hashing, DES/RC4/3DES
  for encryption → use SHA-256+ and AES-256-GCM
- Hardcoded encryption keys, IVs, or salts in source code
- `random` module (Python) or `Math.random()` (JS) used for security-sensitive
  operations (tokens, IDs, nonces) → use `secrets` (Python) or
  `crypto.randomUUID()` / `crypto.getRandomValues()` (JS)
- Missing TLS verification: `verify=False` in HTTP calls, `rejectUnauthorized: false`
  in Node.js — disables certificate validation, enables MITM attacks

## Report format

Every finding must explain the attack scenario and what the fix prevents.
Security findings that say "this is bad" without explaining *how an attacker
exploits it* don't drive urgency.

```
[CRITICAL] <file>:<line> — <vulnerability>  →  Fix: <action>
           Impact:    <attack scenario — e.g., attacker sends crafted input to /search,
                       executes arbitrary SQL, dumps entire users table including passwords>
           Fix gain:  <what's prevented — e.g., parameterised query makes injection impossible,
                       input is treated as data not code>
           Effort:    🟢 trivial / 🟡 moderate / 🔴 significant

[HIGH]     <file>:<line> — <vulnerability>  →  Fix: <action>
           Impact:    <attack scenario and blast radius — who is affected, what data is at risk>
           Fix gain:  <what's neutralised — specific attack vector closed>
           Effort:    🟢 / 🟡 / 🔴

[MEDIUM]   <file>:<line> — <vulnerability>  →  Fix: <action>
           Impact:    <risk scenario — e.g., brute-force attack on /login at 1000 req/s,
                       no rate limit, average account compromised in ~4 hours>
           Fix gain:  <what's mitigated — e.g., rate limit at 10 req/min, brute-force
                       becomes infeasible (would take ~190 years)>
           Effort:    🟢 / 🟡 / 🔴

[LOW]      <file>:<line> — <vulnerability>  →  Fix: <action>
           Impact:    <minor risk — e.g., missing X-Frame-Options header, page could be
                       embedded in attacker's iframe for clickjacking>
           Fix gain:  <defence layer added — e.g., header prevents iframe embedding>
           Effort:    🟢 / 🟡 / 🔴
```

**Severity guidelines:**
- **CRITICAL**: remote code execution, SQL injection, auth bypass, exposed secrets
- **HIGH**: XSS, CSRF, insecure deserialization, known CVE in dependency
- **MEDIUM**: missing rate limiting, overly permissive CORS, PII in logs
- **LOW**: deprecated crypto in non-sensitive context, missing security headers

**Effort scale:**
- 🟢 **trivial** — add a header, switch to parameterised query, update a dependency
- 🟡 **moderate** — implement rate limiting, add CSRF tokens, set up input validation
- 🔴 **significant** — re-architect auth flow, migrate to new crypto, overhaul session management

If nothing found: `✅ Mr. Shield: no security issues found`

**Note**: All Mr. Shield findings are routed through Mr. Guard as 🔴 CRITICAL
minimum — security fixes can change auth/data behaviour and must be human-reviewed.
