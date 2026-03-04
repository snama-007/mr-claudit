# Mr. Detective 🔍 v1.0 — Test Coverage & Quality

**Goal**: untested code is untrustworthy code. Every public path should have a
test; every test should be meaningful. Mr. Detective finds what's missing,
what's dead, and what's lying.

---

## Missing test coverage

The first question: what *should* be tested but isn't?

- **Public functions/methods with zero test coverage** — flag with priority
  based on complexity (a 50-line function with branching logic is more urgent
  than a 3-line getter)
- **Error handling paths** (`except`/`catch` blocks) without tests — these are
  where bugs hide because developers rarely test the sad path
- **Edge cases**: empty inputs, `None`/`null`/`undefined` values, boundary
  values (0, -1, MAX_INT), maximum lengths, unicode/special characters
- **Integration points**: API endpoints, database operations, external service
  calls without integration tests — unit tests that mock everything don't
  catch serialisation or protocol issues
- **Recently modified code without corresponding test updates** — check
  `git log` for files changed in recent commits that have no matching test changes
- **Conditional branches**: `if/else` paths where only one branch has coverage —
  both outcomes should be tested

## Dead & flaky tests

Tests that don't test are worse than no tests — they give false confidence:

- **Skipped tests** (`@pytest.mark.skip`, `xit`, `xdescribe`, `.skip()`) with
  no explanation or ticket — either fix them or remove them
- **Tests that always pass** regardless of implementation — these test nothing;
  verify by temporarily breaking the implementation mentally
- **Tests with no assertions** — just calling the function without checking
  results proves it doesn't crash, not that it works
- **Tests that depend on execution order** — pass when run alone, fail in suite
  (or vice versa); caused by shared state between tests
- **Tests with hardcoded timestamps** — will fail eventually or already silently
  pass for the wrong reason
- **Tests calling external services** without mocking — network-dependent tests
  are flaky by nature; mock the HTTP layer
- **Tests that sleep** (`time.sleep`, `setTimeout`) instead of using proper
  async waiting / test clock utilities

## Test quality

Meaningful tests catch bugs; bad tests catch refactors:

- **Testing implementation details** instead of behaviour — tests that break on
  every refactor but pass when actual bugs are introduced are net negative
- **Missing negative tests**: only testing the happy path, never error conditions —
  if a function should raise `ValueError` on bad input, test that it does
- **Overly broad assertions**: `assert result is not None` when you should
  check the actual value — weak assertions miss real bugs
- **Test names that don't describe the scenario**: `test_1`, `test_function`,
  `test_it_works` → `test_returns_none_for_empty_input`, `test_raises_on_invalid_token`
- **Giant monolith tests** doing 10 things with 10 assertions → split into
  focused tests; when a test fails, you should know *what* failed from the name alone
- **Mock overuse**: mocking the thing you're testing instead of its dependencies —
  if you mock the function under test, you're testing the mock
- **Insufficient mock verification**: setting up mocks but not asserting they
  were called with the correct arguments

## Test infrastructure

The foundation tests run on matters:

- **Missing test configuration** (`pytest.ini`, `pyproject.toml [tool.pytest]`,
  `jest.config.js`, `vitest.config.ts`) — tests without config may be running
  with unexpected defaults
- **No CI pipeline running tests on PR** — flag as a critical process gap;
  tests that don't run automatically will be ignored
- **Test fixtures duplicated across files** → suggest shared fixtures
  (`conftest.py`, test utils module, `beforeAll` shared setup)
- **Missing test database/service setup** — integration tests that need a
  database but don't document how to set it up

## Coverage analysis

If a coverage tool is available in the project, run it and report:

```
Overall:   XX% line coverage
Untested:  <list of files with 0% coverage>
Low:       <list of files below 50% coverage>
Critical:  <list of files with complex logic but low coverage>
```

If no coverage tool is configured, recommend one:
- Python: `pytest-cov` → `pytest --cov=src --cov-report=term-missing`
- JavaScript: `c8`, `istanbul/nyc`, or the built-in coverage in `vitest`
- TypeScript: same as JS, ensure source maps are enabled

## Report format

Every finding must explain the risk of the testing gap — what bug class
can slip through, and what confidence is gained by fixing it.

```
[UNTESTED]  <file>:<function> — <why it needs tests, complexity note>
            Impact:    <what can break silently — e.g., check_admin() has 4 branches,
                        a permissions regression here grants admin access to regular users>
            Fix gain:  <what's protected — e.g., all 4 permission paths verified, regressions
                        caught before deploy, confidence to refactor safely>
            Effort:    🟢 trivial / 🟡 moderate / 🔴 significant

[DEAD]      <test_file>:<test> — <why the test is dead or useless>
            Impact:    <false confidence — e.g., test_permissions appears to cover auth but
                        has no assertions, giving illusion of coverage while testing nothing>
            Fix gain:  <honest signal — e.g., remove dead test, coverage report reflects
                        the real gap, team knows auth needs real tests>
            Effort:    🟢 / 🟡 / 🔴

[QUALITY]   <test_file>:<test> — <what's weak>  →  Fix: <improvement>
            Impact:    <what slips through — e.g., test only checks happy path, null input
                        causes unhandled TypeError in production but test says ✅>
            Fix gain:  <what's caught — e.g., edge cases covered, null/empty/boundary values
                        tested, real bugs caught before merge>
            Effort:    🟢 / 🟡 / 🔴

[FLAKY]     <test_file>:<test> — <why it's flaky>  →  Fix: <stabilisation>
            Impact:    <team cost — e.g., test fails ~1 in 5 CI runs, team re-runs pipeline
                        3x/day, ~15min wasted/day, erodes trust in entire test suite>
            Fix gain:  <reliable signal — e.g., deterministic test, CI goes green/red for
                        real reasons, team trusts the suite again>
            Effort:    🟢 / 🟡 / 🔴

[INFRA]     <description> — <what's missing from test setup>
            Impact:    <what's blocked — e.g., no test database config means integration
                        tests can't run locally, developers skip them entirely>
            Fix gain:  <what's unblocked — e.g., docker-compose for test DB, developers
                        run full suite locally, catch integration bugs before PR>
            Effort:    🟢 / 🟡 / 🔴
```

**Effort scale:**
- 🟢 **trivial** — add an assertion, remove a dead test, fix a test name
- 🟡 **moderate** — write a new test with setup/teardown, mock external services
- 🔴 **significant** — set up test infrastructure, add integration test pipeline

If nothing found: `✅ Mr. Detective: test suite looks solid`
