#!/bin/bash
# ─────────────────────────────────────────────────────────────
# Mr. Claudit — Python Toolchain Installer v1.1
# ─────────────────────────────────────────────────────────────
# What this script installs and WHY:
#
#   ruff        → Mr. Clean, Muscle, Plumber, Doc, Mentor
#                 All-in-one linter + formatter (replaces flake8, black, isort)
#                 150x faster than flake8, catches dead code, perf issues, secrets
#
#   mypy        → Mr. Mentor, Mr. Doc
#                 Static type checker — finds type mismatches before runtime
#
#   bandit      → Mr. Shield, Mr. Plumber
#                 Security scanner — injection, hardcoded passwords, weak crypto
#
#   vulture     → Mr. Clean
#                 Dead code finder — unused functions, classes, variables
#
#   semgrep     → Mr. Shield
#                 OWASP scanner — tainted data flows, framework-specific vulns
#
#   pytest      → Mr. Detective
#                 Test runner — discovers tests, runs coverage analysis
#
#   coverage    → Mr. Detective
#                 Line + branch coverage — finds untested code paths
#
# ─────────────────────────────────────────────────────────────
# Permissions needed:
#   - pip install (--user or --break-system-packages for system Python)
#   - Internet access to download packages from PyPI
#   - No sudo required (installs to user space)
# ─────────────────────────────────────────────────────────────

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Mr. Claudit — Python Toolchain Installer v1.1${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════${NC}"
echo ""

# ─────────────────────────────────────────────────────────────
# Pre-flight checks
# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}Pre-flight checks...${NC}"
echo ""

# Check Python
if ! command -v python3 &> /dev/null; then
    echo -e "${RED}✗ Python 3 not found. Install Python 3.8+ first.${NC}"
    echo "  → https://www.python.org/downloads/"
    exit 1
fi

PYTHON_VERSION=$(python3 --version 2>&1 | awk '{print $2}')
PYTHON_MAJOR=$(echo "$PYTHON_VERSION" | cut -d. -f1)
PYTHON_MINOR=$(echo "$PYTHON_VERSION" | cut -d. -f2)

if [ "$PYTHON_MAJOR" -lt 3 ] || ([ "$PYTHON_MAJOR" -eq 3 ] && [ "$PYTHON_MINOR" -lt 8 ]); then
    echo -e "${RED}✗ Python $PYTHON_VERSION found but 3.8+ required.${NC}"
    exit 1
fi
echo -e "  ${GREEN}✓${NC} Python $PYTHON_VERSION"

# Check pip
if ! command -v pip &> /dev/null && ! command -v pip3 &> /dev/null; then
    echo -e "${RED}✗ pip not found. Install pip first:${NC}"
    echo "  → python3 -m ensurepip --upgrade"
    exit 1
fi
PIP_CMD=$(command -v pip3 || command -v pip)
PIP_VERSION=$($PIP_CMD --version 2>&1 | awk '{print $2}')
echo -e "  ${GREEN}✓${NC} pip $PIP_VERSION"

# Check internet
if ! python3 -c "import urllib.request; urllib.request.urlopen('https://pypi.org', timeout=5)" 2>/dev/null; then
    echo -e "${RED}✗ Cannot reach PyPI. Check your internet connection.${NC}"
    exit 1
fi
echo -e "  ${GREEN}✓${NC} Internet connection (PyPI reachable)"
echo ""

# ─────────────────────────────────────────────────────────────
# What we're about to do
# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}This script will install the following packages via pip:${NC}"
echo ""
echo "  Package      Version    Size (approx)   Used by"
echo "  ─────────    ────────   ─────────────   ───────────────────────"
echo "  ruff         latest     ~25 MB          Clean, Muscle, Plumber, Doc, Mentor"
echo "  mypy         latest     ~15 MB          Mentor, Doc"
echo "  bandit       latest     ~5 MB           Shield, Plumber"
echo "  vulture      latest     ~1 MB           Clean"
echo "  semgrep      latest     ~150 MB         Shield"
echo "  pytest       latest     ~5 MB           Detective"
echo "  coverage     latest     ~2 MB           Detective"
echo ""
echo "  Total: ~200 MB disk space"
echo ""

# Detect if we need --break-system-packages
PIP_EXTRA_FLAGS=""
if python3 -c "import sys; sys.exit(0 if hasattr(sys, 'real_prefix') or (hasattr(sys, 'base_prefix') and sys.base_prefix != sys.prefix) else 1)" 2>/dev/null; then
    echo -e "  ${GREEN}✓${NC} Virtual environment detected — installing normally"
else
    # Check if externally managed
    if $PIP_CMD install --dry-run ruff 2>&1 | grep -q "externally-managed" 2>/dev/null; then
        PIP_EXTRA_FLAGS="--break-system-packages"
        echo -e "  ${YELLOW}⚠${NC} System Python detected — will use --break-system-packages"
    else
        PIP_EXTRA_FLAGS="--user"
        echo -e "  ${YELLOW}⚠${NC} System Python detected — will install to user space (--user)"
    fi
fi
echo ""

# ─────────────────────────────────────────────────────────────
# Confirm
# ─────────────────────────────────────────────────────────────
if [ "${1}" != "--yes" ] && [ "${1}" != "-y" ]; then
    read -p "Proceed with installation? [Y/n] " -n 1 -r
    echo ""
    if [[ $REPLY =~ ^[Nn]$ ]]; then
        echo "Cancelled."
        exit 0
    fi
fi

echo ""
echo -e "${YELLOW}Installing...${NC}"
echo ""

# ─────────────────────────────────────────────────────────────
# Install
# ─────────────────────────────────────────────────────────────
TOOLS=("ruff" "mypy" "bandit" "vulture" "semgrep" "pytest" "coverage")
FAILED=()

for tool in "${TOOLS[@]}"; do
    echo -n "  Installing $tool... "
    if $PIP_CMD install $PIP_EXTRA_FLAGS "$tool" -q 2>/dev/null; then
        VERSION=$($tool --version 2>/dev/null | head -1 || echo "installed")
        echo -e "${GREEN}✓${NC} $VERSION"
    else
        echo -e "${RED}✗ FAILED${NC}"
        FAILED+=("$tool")
    fi
done

echo ""

# ─────────────────────────────────────────────────────────────
# Summary
# ─────────────────────────────────────────────────────────────
echo -e "${BLUE}═══════════════════════════════════════════════════${NC}"

if [ ${#FAILED[@]} -eq 0 ]; then
    echo -e "${GREEN}  ✓ All Python tools installed successfully!${NC}"
    echo ""
    echo "  Mr. Claudit will now use these tools for faster,"
    echo "  more precise analysis alongside Claude's AI reasoning."
    echo ""
    echo "  Findings tagged:"
    echo "    🔧 = found by external tool (precise, fast)"
    echo "    🤖 = found by Claude reasoning (deep, contextual)"
else
    echo -e "${YELLOW}  ⚠ Some tools failed to install:${NC}"
    for f in "${FAILED[@]}"; do
        echo -e "    ${RED}✗${NC} $f"
    done
    echo ""
    echo "  Mr. Claudit will still work — failed tools fall back"
    echo "  to Claude-only analysis for those checks."
fi

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════${NC}"
echo ""
