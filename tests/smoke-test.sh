#!/bin/bash
# ─────────────────────────────────────────────────────────────
# Mr. Claudit — smoke test
# ─────────────────────────────────────────────────────────────
# Validates the skill is wired up correctly and, where toolchains
# are installed, that the tools catch the planted issues in the
# fixtures under tests/fixtures/.
#
# Three layers of assertion:
#
#   1. STRUCTURE  (always runs)
#        - SKILL.md, all 8 agents, 4 profiles, toolchain configs,
#          language plugins, setup scripts all exist and parse.
#
#   2. PYTHON FIXTURE  (runs if ruff / bandit / vulture installed)
#        - ruff catches F401, F841, E711
#        - bandit catches B105, B307, B102, B608
#        - vulture flags never_called_anywhere / NeverInstantiated
#
#   3. JS FIXTURE     (runs if biome / knip installed)
#        - biome flags unused vars, eval, debugger, == , let-vs-const
#
# Usage:
#   bash tests/smoke-test.sh           # run from skill root
#   bash tests/smoke-test.sh --verbose # show every assertion
#
# Exit codes:
#   0 = all assertions passed (structure required, tool assertions
#       skipped if tool missing — which is NOT a failure)
#   1 = one or more assertions failed
# ─────────────────────────────────────────────────────────────

set -u  # unset-var = error, but NOT set -e (we want all assertions to run)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$SKILL_ROOT"

# Load shared helpers (run_timed)
# shellcheck source=../setup/lib.sh
. "$SKILL_ROOT/setup/lib.sh"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
DIM='\033[2m'
NC='\033[0m'

VERBOSE=0
[[ "${1:-}" == "--verbose" || "${1:-}" == "-v" ]] && VERBOSE=1

PASS=0
FAIL=0
SKIP=0
FAILURES=()

section() {
    echo ""
    echo -e "${BLUE}── $1${NC}"
}

pass() {
    PASS=$((PASS + 1))
    [ "$VERBOSE" = "1" ] && echo -e "  ${GREEN}✓${NC} $1"
}

fail() {
    FAIL=$((FAIL + 1))
    FAILURES+=("$1")
    echo -e "  ${RED}✗${NC} $1"
    [ -n "${2:-}" ] && echo -e "    ${DIM}$2${NC}"
}

skip() {
    SKIP=$((SKIP + 1))
    [ "$VERBOSE" = "1" ] && echo -e "  ${YELLOW}○${NC} $1 ${DIM}(skipped — $2)${NC}"
}

assert_file() {
    local path=$1
    local desc=$2
    if [ -f "$path" ]; then
        pass "$desc"
    else
        fail "$desc" "file missing: $path"
    fi
}

assert_contains() {
    local haystack=$1
    local needle=$2
    local desc=$3
    if echo "$haystack" | grep -qE "$needle"; then
        pass "$desc"
    else
        fail "$desc" "pattern '$needle' not found in tool output"
    fi
}

# ─────────────────────────────────────────────────────────────
# Banner
# ─────────────────────────────────────────────────────────────
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Mr. Claudit 🕵️ — smoke test${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"

# ─────────────────────────────────────────────────────────────
# LAYER 1: structural checks (always run)
# ─────────────────────────────────────────────────────────────
section "Layer 1 — skill structure"

assert_file "SKILL.md" "SKILL.md exists"
assert_file "README.md" "README.md exists"

# Frontmatter: name + description
if [ -f SKILL.md ]; then
    if head -20 SKILL.md | grep -qE '^name:[[:space:]]*mr-claudit'; then
        pass "SKILL.md frontmatter has name: mr-claudit"
    else
        fail "SKILL.md frontmatter has name: mr-claudit"
    fi
    if head -20 SKILL.md | grep -qE '^description:'; then
        pass "SKILL.md frontmatter has description"
    else
        fail "SKILL.md frontmatter has description"
    fi
fi

# All 8 agents
for agent in mr-clean mr-muscle mr-plumber mr-shield mr-doc mr-detective mr-mentor mr-guard; do
    assert_file "agents/${agent}.md" "agents/${agent}.md exists"
done

# 4 profiles
for profile in full quick security-only pre-commit; do
    assert_file "profiles/${profile}.yml" "profiles/${profile}.yml exists"
done

# Toolchain configs
assert_file "toolchains/python.yml"     "toolchains/python.yml exists"
assert_file "toolchains/javascript.yml" "toolchains/javascript.yml exists"

# Language plugins
assert_file "plugins/python/plugin.yml"     "plugins/python/plugin.yml exists"
assert_file "plugins/javascript/plugin.yml" "plugins/javascript/plugin.yml exists"

# Setup scripts
assert_file "setup/check-env.sh"          "setup/check-env.sh exists"
assert_file "setup/install-python.sh"     "setup/install-python.sh exists"
assert_file "setup/install-javascript.sh" "setup/install-javascript.sh exists"
assert_file "setup/lib.sh"                "setup/lib.sh exists"

# YAML parse check (only if python yaml module available)
if command -v python3 &> /dev/null && python3 -c "import yaml" 2>/dev/null; then
    for yml in profiles/*.yml toolchains/*.yml plugins/python/plugin.yml plugins/javascript/plugin.yml; do
        if python3 -c "import yaml,sys; yaml.safe_load(open('$yml'))" 2>/dev/null; then
            pass "$yml parses as YAML"
        else
            fail "$yml parses as YAML"
        fi
    done
else
    skip "YAML parse checks" "python3 + pyyaml not available"
fi

# Shell scripts syntax-check
for sh in setup/*.sh tests/smoke-test.sh; do
    if bash -n "$sh" 2>/dev/null; then
        pass "$sh syntax-checks"
    else
        fail "$sh syntax-checks"
    fi
done

# Profile → agent referential integrity
if command -v python3 &> /dev/null && python3 -c "import yaml" 2>/dev/null; then
    KNOWN_AGENTS="mr-clean mr-muscle mr-plumber mr-shield mr-doc mr-detective mr-mentor mr-guard mr-bridge"
    for prof in profiles/full.yml profiles/quick.yml profiles/security-only.yml profiles/pre-commit.yml; do
        # Extract any mr-* references in the profile
        refs=$(grep -oE "mr-[a-z]+" "$prof" 2>/dev/null | sort -u)
        all_valid=1
        for ref in $refs; do
            if ! echo " $KNOWN_AGENTS " | grep -q " $ref "; then
                all_valid=0
                break
            fi
        done
        if [ "$all_valid" = "1" ]; then
            pass "$prof references only valid agents"
        else
            fail "$prof references only valid agents" "unknown agent in: $refs"
        fi
    done
fi

# Conditional wiring check — if an agent file exists, it must be wired into
# SKILL.md AND into at least one profile (otherwise the orchestrator has no
# way to invoke it). This catches the class of bug where an agent is added
# but forgotten in every profile.
check_agent_wired() {
    local agent=$1                    # e.g. mr-bridge
    local required_profile=$2         # profile that MUST include it, e.g. profiles/full.yml
    local file="agents/${agent}.md"

    [ -f "$file" ] || return 0        # agent doesn't exist on this branch — nothing to check

    if grep -q "$agent" SKILL.md 2>/dev/null; then
        pass "$agent referenced in SKILL.md"
    else
        fail "$agent referenced in SKILL.md" "agents/${agent}.md exists but SKILL.md does not mention it"
    fi

    if grep -q "$agent" "$required_profile" 2>/dev/null; then
        pass "$agent wired into $required_profile"
    else
        fail "$agent wired into $required_profile" "agent file exists but no profile enables it"
    fi
}

check_agent_wired "mr-bridge" "profiles/full.yml"

# ─────────────────────────────────────────────────────────────
# LAYER 2: Python fixture (ruff, bandit, vulture)
# ─────────────────────────────────────────────────────────────
section "Layer 2 — Python fixture"

PY_FIX="tests/fixtures/python/bad_module.py"
assert_file "$PY_FIX" "Python fixture exists"

if [ -f "$PY_FIX" ]; then
    # --- ruff ---
    if command -v ruff &> /dev/null && run_timed 10 ruff --version &> /dev/null; then
        ruff_out=$(run_timed 15 ruff check --select=ALL --no-fix "$PY_FIX" 2>&1 || true)
        assert_contains "$ruff_out" "F401" "ruff catches F401 (unused import)"
        assert_contains "$ruff_out" "F841" "ruff catches F841 (unused local variable)"
        assert_contains "$ruff_out" "E711" "ruff catches E711 (comparison to None)"
    else
        skip "ruff assertions on Python fixture" "ruff not installed"
    fi

    # --- bandit ---
    if command -v bandit &> /dev/null && run_timed 10 bandit --version &> /dev/null; then
        bandit_out=$(run_timed 20 bandit -q -r "$PY_FIX" 2>&1 || true)
        assert_contains "$bandit_out" "B105|hardcoded_password" "bandit catches B105 (hardcoded password)"
        assert_contains "$bandit_out" "B307|eval"              "bandit catches B307 (eval)"
        assert_contains "$bandit_out" "B102|exec"              "bandit catches B102 (exec)"
        # B608 (hardcoded_sql) only fires with -ll or when query matches patterns
        assert_contains "$bandit_out" "B608|hardcoded_sql|SQL" "bandit flags SQL injection pattern"
    else
        skip "bandit assertions on Python fixture" "bandit not installed"
    fi

    # --- vulture ---
    if command -v vulture &> /dev/null && run_timed 10 vulture --version &> /dev/null; then
        vulture_out=$(run_timed 15 vulture --min-confidence 60 "$PY_FIX" 2>&1 || true)
        assert_contains "$vulture_out" "never_called_anywhere|NeverInstantiated" "vulture flags dead function/class"
    else
        skip "vulture assertions on Python fixture" "vulture not installed"
    fi
fi

# ─────────────────────────────────────────────────────────────
# LAYER 3: JavaScript fixture (biome, knip)
# ─────────────────────────────────────────────────────────────
section "Layer 3 — JavaScript fixture"

JS_FIX="tests/fixtures/javascript/bad_module.js"
assert_file "$JS_FIX" "JavaScript fixture exists"

if [ -f "$JS_FIX" ]; then
    # --- biome ---
    BIOME_BIN=""
    if command -v biome &> /dev/null; then
        BIOME_BIN="biome"
    elif [ -x "node_modules/.bin/biome" ]; then
        BIOME_BIN="node_modules/.bin/biome"
    fi

    if [ -n "$BIOME_BIN" ] && run_timed 10 "$BIOME_BIN" --version &> /dev/null; then
        biome_out=$(run_timed 20 "$BIOME_BIN" lint "$JS_FIX" 2>&1 || true)
        assert_contains "$biome_out" "noUnusedVariables|unused" "biome catches unused variable"
        assert_contains "$biome_out" "noGlobalEval|eval"        "biome catches eval usage"
        assert_contains "$biome_out" "noDebugger|debugger"      "biome catches debugger statement"
        assert_contains "$biome_out" "noDoubleEquals|=="        "biome catches loose equality =="
    else
        skip "biome assertions on JS fixture" "biome not installed"
    fi

    # --- knip ---
    # Knip needs a package.json + tsconfig to be useful — skip unless both exist
    if [ -f package.json ] && command -v knip &> /dev/null && run_timed 10 knip --version &> /dev/null; then
        knip_out=$(run_timed 20 knip --include files,exports 2>&1 || true)
        assert_contains "$knip_out" "bad_module|deadExport" "knip flags dead export in fixture"
    else
        skip "knip assertions on JS fixture" "knip or package.json missing"
    fi
fi

# ─────────────────────────────────────────────────────────────
# Summary
# ─────────────────────────────────────────────────────────────
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  ${GREEN}Passed:${NC}  $PASS"
echo -e "  ${RED}Failed:${NC}  $FAIL"
echo -e "  ${YELLOW}Skipped:${NC} $SKIP ${DIM}(tool not installed — not a failure)${NC}"
echo ""

if [ "$FAIL" -gt 0 ]; then
    echo -e "${RED}✗ smoke test FAILED${NC}"
    echo ""
    echo "  Failed assertions:"
    for f in "${FAILURES[@]}"; do
        echo "    - $f"
    done
    echo ""
    echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
    exit 1
fi

echo -e "${GREEN}✓ smoke test PASSED${NC}"
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
exit 0
