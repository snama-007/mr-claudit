#!/bin/bash
# ─────────────────────────────────────────────────────────────
# Mr. Claudit — Environment Diagnostic v1.1
# ─────────────────────────────────────────────────────────────
# Run this to see what's installed and what Mr. Claudit will use.
# This script changes NOTHING — read-only diagnostic.
#
# Usage:
#   bash setup/check-env.sh
#   Mr. Claudit check env          (natural language trigger)
# ─────────────────────────────────────────────────────────────

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
DIM='\033[2m'
NC='\033[0m'

# Ensure user-level installs are discoverable (npm, pnpm, yarn, pipx)
[ -d "$HOME/.npm-global/bin" ] && export PATH="$HOME/.npm-global/bin:$PATH"
[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"
[ -d "$HOME/.local/share/pnpm" ] && export PATH="$HOME/.local/share/pnpm:$PATH"
[ -d "$HOME/Library/pnpm" ] && export PATH="$HOME/Library/pnpm:$PATH"
[ -d "$HOME/.yarn/bin" ] && export PATH="$HOME/.yarn/bin:$PATH"
[ -d "$HOME/.config/yarn/global/node_modules/.bin" ] && export PATH="$HOME/.config/yarn/global/node_modules/.bin:$PATH"

# Load shared helpers (portable run_timed wrapper, etc.)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
. "$SCRIPT_DIR/lib.sh"

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Mr. Claudit 🕵️ — Environment Diagnostic v1.1${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""

# ─────────────────────────────────────────────────────────────
# Runtime
# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}Runtime${NC}"
echo ""

echo -n "  Python       "
if command -v python3 &> /dev/null; then
    echo -e "${GREEN}✓${NC} $(python3 --version 2>&1 | awk '{print $2}')"
else
    echo -e "${RED}✗${NC} not found"
fi

echo -n "  pip          "
if command -v pip3 &> /dev/null || command -v pip &> /dev/null; then
    PIP_CMD=$(command -v pip3 || command -v pip)
    echo -e "${GREEN}✓${NC} $($PIP_CMD --version 2>&1 | awk '{print $2}')"
else
    echo -e "${RED}✗${NC} not found"
fi

echo -n "  Node.js      "
if command -v node &> /dev/null; then
    echo -e "${GREEN}✓${NC} $(node --version 2>&1)"
else
    echo -e "${RED}✗${NC} not found"
fi

echo -n "  npm          "
if command -v npm &> /dev/null; then
    NPM_V=$(run_timed 5 npm --version 2>/dev/null | head -1 || echo "")
    if [ -n "$NPM_V" ]; then
        echo -e "${GREEN}✓${NC} $NPM_V"
    else
        echo -e "${YELLOW}⚠${NC} found but not working"
    fi
else
    echo -e "${RED}✗${NC} not found"
fi

echo -n "  pnpm         "
if command -v pnpm &> /dev/null; then
    PNPM_V=$(run_timed 5 pnpm --version 2>/dev/null | head -1 || echo "")
    if [ -n "$PNPM_V" ]; then
        echo -e "${GREEN}✓${NC} $PNPM_V"
    else
        echo -e "${YELLOW}⚠${NC} found but not working"
    fi
else
    echo -e "${DIM}○${NC} not installed ${DIM}(optional)${NC}"
fi

echo -n "  yarn         "
if command -v yarn &> /dev/null; then
    YARN_V=$(run_timed 5 yarn --version 2>/dev/null | head -1 || echo "")
    if [ -n "$YARN_V" ]; then
        echo -e "${GREEN}✓${NC} $YARN_V"
    else
        echo -e "${YELLOW}⚠${NC} found but not working"
    fi
else
    echo -e "${DIM}○${NC} not installed ${DIM}(optional)${NC}"
fi

# Pick the preferred package manager for JS tool checks later
PREFERRED_PM=""
if command -v pnpm &> /dev/null && run_timed 5 pnpm --version &> /dev/null 2>&1; then
    PREFERRED_PM="pnpm"
elif command -v yarn &> /dev/null && run_timed 5 yarn --version &> /dev/null 2>&1; then
    PREFERRED_PM="yarn"
elif command -v npm &> /dev/null && run_timed 5 npm --version &> /dev/null 2>&1; then
    PREFERRED_PM="npm"
fi

echo ""

# ─────────────────────────────────────────────────────────────
# Python toolchain
# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}Python Toolchain${NC}"
echo ""
echo "  Tool         Status       Used by                        Fallback"
echo "  ──────────   ──────────   ────────────────────────────   ────────────────"

check_tool() {
    local name=$1
    local cmd=$2
    local agents=$3
    local fallback=$4

    printf "  %-12s " "$name"
    if command -v "$cmd" &> /dev/null; then
        # Verify the tool actually runs (5s timeout — catches wrappers that hang)
        VERSION=$(run_timed 5 $cmd --version 2>/dev/null | head -1 | awk '{print $NF}' || echo "")
        if [ -n "$VERSION" ]; then
            printf "${GREEN}✓ %-10s${NC} %-30s %s\n" "$VERSION" "$agents" ""
        else
            printf "${YELLOW}⚠ broken${NC}    %-30s ${DIM}found but not working${NC}\n" "$agents"
        fi
    else
        printf "${RED}✗ missing${NC}    %-30s ${DIM}%s${NC}\n" "$agents" "$fallback"
    fi
}

check_tool "ruff"     "ruff"     "Clean,Muscle,Plumber,Doc,Mentor" "Claude-only analysis"
check_tool "mypy"     "mypy"     "Mentor, Doc"                     "Claude-only type check"
check_tool "bandit"   "bandit"   "Shield, Plumber"                 "Claude-only security scan"
check_tool "vulture"  "vulture"  "Clean"                           "Claude-only dead code scan"
check_tool "semgrep"  "semgrep"  "Shield"                          "Claude-only OWASP scan"
check_tool "pytest"   "pytest"   "Detective"                       "Claude-only test analysis"
check_tool "coverage" "coverage" "Detective"                       "Claude-only coverage check"

echo ""

# ─────────────────────────────────────────────────────────────
# JS/TS toolchain
# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}JavaScript / TypeScript Toolchain${NC}"
echo ""
echo "  Tool         Status       Used by                        Fallback"
echo "  ──────────   ──────────   ────────────────────────────   ────────────────"

check_tool_npm() {
    local name=$1
    local cmd=$2
    local agents=$3
    local fallback=$4

    printf "  %-12s " "$name"

    # 1. Check global/PATH first (5s timeout — catches wrappers like snyk that hang downloading)
    if command -v "$cmd" &> /dev/null; then
        VERSION=$(run_timed 5 "$cmd" --version 2>/dev/null | head -1 || echo "")
        if [ -n "$VERSION" ]; then
            printf "${GREEN}✓ %-10s${NC} %-30s %s\n" "$VERSION" "$agents" ""
            return
        else
            printf "${YELLOW}⚠ broken${NC}    %-30s ${DIM}wrapper exists but binary failed${NC}\n" "$agents"
            return
        fi
    fi

    # 2. Check project-local node_modules/.bin
    if [ -x "node_modules/.bin/$cmd" ]; then
        VERSION=$(run_timed 5 "node_modules/.bin/$cmd" --version 2>/dev/null | head -1 || echo "ok")
        printf "${GREEN}✓ %-10s${NC} %-30s ${DIM}(local)${NC}\n" "$VERSION" "$agents"
        return
    fi

    # 3. Fall back to package-manager runner (pnpm exec / yarn / npx)
    case "$PREFERRED_PM" in
        pnpm)
            if run_timed 10 pnpm exec "$cmd" --version &> /dev/null 2>&1; then
                VERSION=$(run_timed 10 pnpm exec "$cmd" --version 2>/dev/null | head -1 || echo "ok")
                printf "${GREEN}✓ %-10s${NC} %-30s ${DIM}(pnpm exec)${NC}\n" "$VERSION" "$agents"
                return
            fi
            ;;
        yarn)
            if run_timed 10 yarn "$cmd" --version &> /dev/null 2>&1; then
                VERSION=$(run_timed 10 yarn "$cmd" --version 2>/dev/null | head -1 || echo "ok")
                printf "${GREEN}✓ %-10s${NC} %-30s ${DIM}(yarn)${NC}\n" "$VERSION" "$agents"
                return
            fi
            ;;
        npm)
            if run_timed 10 npx --no-install "$cmd" --version &> /dev/null 2>&1; then
                VERSION=$(run_timed 10 npx --no-install "$cmd" --version 2>/dev/null | head -1 || echo "ok")
                printf "${GREEN}✓ %-10s${NC} %-30s ${DIM}(npx)${NC}\n" "$VERSION" "$agents"
                return
            fi
            ;;
    esac

    printf "${RED}✗ missing${NC}    %-30s ${DIM}%s${NC}\n" "$agents" "$fallback"
}

check_tool_npm "biome"      "biome"  "Clean,Muscle,Plumber,Mentor"  "Claude-only lint"
check_tool_npm "knip"       "knip"   "Clean"                        "Claude-only dead code scan"
check_tool_npm "snyk"       "snyk"   "Shield"                       "npm audit fallback"
check_tool_npm "typescript" "tsc"    "Doc, Mentor"                  "Claude-only type check"

echo ""

# ─────────────────────────────────────────────────────────────
# Score
# ─────────────────────────────────────────────────────────────
PY_INSTALLED=0
PY_TOTAL=7
JS_INSTALLED=0
JS_TOTAL=4

for cmd in ruff mypy bandit vulture semgrep pytest coverage; do
    if command -v "$cmd" &> /dev/null && run_timed 5 "$cmd" --version &> /dev/null 2>&1; then
        ((PY_INSTALLED++))
    fi
done

for cmd in biome knip snyk tsc; do
    # Count as installed if available via: global PATH, local node_modules, or pm-runner
    if command -v "$cmd" &> /dev/null && run_timed 5 "$cmd" --version &> /dev/null 2>&1; then
        ((JS_INSTALLED++))
    elif [ -x "node_modules/.bin/$cmd" ] && run_timed 5 "node_modules/.bin/$cmd" --version &> /dev/null 2>&1; then
        ((JS_INSTALLED++))
    elif [ "$PREFERRED_PM" = "pnpm" ] && run_timed 10 pnpm exec "$cmd" --version &> /dev/null 2>&1; then
        ((JS_INSTALLED++))
    elif [ "$PREFERRED_PM" = "yarn" ] && run_timed 10 yarn "$cmd" --version &> /dev/null 2>&1; then
        ((JS_INSTALLED++))
    elif [ "$PREFERRED_PM" = "npm" ] && run_timed 10 npx --no-install "$cmd" --version &> /dev/null 2>&1; then
        ((JS_INSTALLED++))
    fi
done

TOTAL_INSTALLED=$((PY_INSTALLED + JS_INSTALLED))
TOTAL_TOOLS=$((PY_TOTAL + JS_TOTAL))

echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "  Toolchain coverage: ${BLUE}${TOTAL_INSTALLED}/${TOTAL_TOOLS}${NC} tools installed"
echo ""

if [ "$TOTAL_INSTALLED" -eq "$TOTAL_TOOLS" ]; then
    echo -e "  ${GREEN}🟢 FULL COVERAGE${NC} — all tools installed"
    echo "     Mr. Claudit will use external tools + Claude AI reasoning"
    echo "     for maximum precision and speed."
elif [ "$TOTAL_INSTALLED" -ge 6 ]; then
    echo -e "  ${YELLOW}🟡 GOOD COVERAGE${NC} — most tools installed"
    echo "     Mr. Claudit works great. Missing tools fall back to Claude-only."
elif [ "$TOTAL_INSTALLED" -ge 1 ]; then
    echo -e "  ${YELLOW}🟠 PARTIAL COVERAGE${NC} — some tools installed"
    echo "     Mr. Claudit works fine but has reduced precision for some checks."
else
    echo -e "  ${RED}🔴 CLAUDE-ONLY MODE${NC} — no external tools"
    echo "     Mr. Claudit will rely entirely on Claude's AI analysis."
    echo "     Still works! But external tools add speed + precision."
fi

echo ""

if [ "$PY_INSTALLED" -lt "$PY_TOTAL" ]; then
    echo -e "  To install Python tools:  ${DIM}bash setup/install-python.sh${NC}"
fi
if [ "$JS_INSTALLED" -lt "$JS_TOTAL" ]; then
    echo -e "  To install JS/TS tools:   ${DIM}bash setup/install-javascript.sh${NC}"
fi

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════════${NC}"
echo ""
