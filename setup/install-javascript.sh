#!/bin/bash
# ─────────────────────────────────────────────────────────────
# Mr. Claudit — JavaScript / TypeScript Toolchain Installer v1.1
# ─────────────────────────────────────────────────────────────
# What this script installs and WHY:
#
#   @biomejs/biome  → Mr. Clean, Muscle, Plumber, Mentor
#                     All-in-one linter + formatter (replaces ESLint + Prettier)
#                     13x faster, catches dead code, perf issues, complexity
#
#   knip            → Mr. Clean
#                     Dead code finder — unused files, exports, dependencies
#
#   snyk            → Mr. Shield
#                     Dependency CVE scanner — known vulnerabilities + license issues
#
#   typescript      → Mr. Doc, Mr. Mentor
#                     Type checker — catches type errors, missing annotations
#
#   semgrep         → Mr. Shield
#                     OWASP scanner — XSS, prototype pollution, injection
#                     (installed via pip, not npm — cross-language tool)
#
# ─────────────────────────────────────────────────────────────
# Permissions needed:
#   - npm install -g (global install) OR npx (no global needed)
#   - Internet access to download packages from npm registry
#   - No sudo required on most systems
# ─────────────────────────────────────────────────────────────

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Mr. Claudit — JS/TS Toolchain Installer v1.1${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════${NC}"
echo ""

# ─────────────────────────────────────────────────────────────
# Pre-flight checks
# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}Pre-flight checks...${NC}"
echo ""

# Check Node
if ! command -v node &> /dev/null; then
    echo -e "${RED}✗ Node.js not found. Install Node 18+ first.${NC}"
    echo "  → https://nodejs.org/"
    exit 1
fi

NODE_VERSION=$(node --version 2>&1)
NODE_MAJOR=$(echo "$NODE_VERSION" | sed 's/v//' | cut -d. -f1)

if [ "$NODE_MAJOR" -lt 18 ]; then
    echo -e "${RED}✗ Node $NODE_VERSION found but 18+ required.${NC}"
    exit 1
fi
echo -e "  ${GREEN}✓${NC} Node $NODE_VERSION"

# Check npm
if ! command -v npm &> /dev/null; then
    echo -e "${RED}✗ npm not found.${NC}"
    exit 1
fi
NPM_VERSION=$(npm --version 2>&1)
echo -e "  ${GREEN}✓${NC} npm $NPM_VERSION"

# Check internet
if ! npm ping 2>/dev/null | grep -q "ok" 2>/dev/null; then
    # Fallback check
    if ! node -e "require('https').get('https://registry.npmjs.org', r => { r.statusCode === 200 ? process.exit(0) : process.exit(1) }).on('error', () => process.exit(1))" 2>/dev/null; then
        echo -e "${YELLOW}⚠${NC} npm registry may be unreachable — proceeding anyway"
    else
        echo -e "  ${GREEN}✓${NC} npm registry reachable"
    fi
else
    echo -e "  ${GREEN}✓${NC} npm registry reachable"
fi
echo ""

# ─────────────────────────────────────────────────────────────
# What we're about to do
# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}This script will install the following packages globally:${NC}"
echo ""
echo "  Package          Version    Size (approx)   Used by"
echo "  ──────────────   ────────   ─────────────   ─────────────────────"
echo "  @biomejs/biome   latest     ~35 MB          Clean, Muscle, Plumber, Mentor"
echo "  knip             latest     ~10 MB          Clean"
echo "  snyk             latest     ~50 MB          Shield"
echo "  typescript       latest     ~60 MB          Doc, Mentor"
echo ""
echo "  Total: ~155 MB disk space"
echo ""

# Check if project has package.json (for local install option)
INSTALL_MODE="global"
if [ -f "package.json" ]; then
    echo -e "  ${GREEN}✓${NC} package.json found — will install as devDependencies"
    INSTALL_MODE="local"
else
    echo -e "  ${YELLOW}⚠${NC} No package.json — will install globally"

    # Fix EACCES: set up user-level npm prefix if global dir isn't writable
    NPM_GLOBAL_DIR=$(npm prefix -g 2>/dev/null)/lib/node_modules
    if [ ! -w "$NPM_GLOBAL_DIR" ] 2>/dev/null; then
        USER_NPM_PREFIX="${HOME}/.npm-global"
        echo -e "  ${YELLOW}⚠${NC} Global npm dir not writable — using ${USER_NPM_PREFIX}"
        mkdir -p "$USER_NPM_PREFIX"
        npm config set prefix "$USER_NPM_PREFIX"
        export PATH="$USER_NPM_PREFIX/bin:$PATH"
        echo ""
        echo -e "  ${YELLOW}NOTE:${NC} Add this to your shell profile (~/.bashrc or ~/.zshrc):"
        echo -e "    export PATH=\"$USER_NPM_PREFIX/bin:\$PATH\""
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
TOOLS=("@biomejs/biome" "knip" "snyk" "typescript")
VERIFY_CMDS=("biome --version" "knip --version" "snyk --version" "tsc --version")
FAILED=()

for i in "${!TOOLS[@]}"; do
    tool="${TOOLS[$i]}"
    verify="${VERIFY_CMDS[$i]}"
    echo -n "  Installing $tool... "

    if [ "$INSTALL_MODE" = "local" ]; then
        if npm install --save-dev "$tool" --silent 2>/dev/null; then
            VERSION=$(npx ${verify} 2>/dev/null | head -1 || echo "installed")
            echo -e "${GREEN}✓${NC} $VERSION"
        else
            echo -e "${RED}✗ FAILED${NC}"
            FAILED+=("$tool")
        fi
    else
        if npm install -g "$tool" --silent 2>/dev/null; then
            VERSION=$(${verify%% *} --version 2>/dev/null | head -1 || echo "installed")
            echo -e "${GREEN}✓${NC} $VERSION"
        else
            echo -e "${RED}✗ FAILED${NC}"
            FAILED+=("$tool")
        fi
    fi
done

# Also check if semgrep is needed (cross-language, pip-based)
echo ""
echo -n "  Checking semgrep (pip, cross-language)... "
if command -v semgrep &> /dev/null; then
    SEMGREP_V=$(semgrep --version 2>/dev/null || echo "installed")
    echo -e "${GREEN}✓${NC} $SEMGREP_V (already installed)"
else
    echo -e "${YELLOW}⚠${NC} Not installed — run install-python.sh or: pip install semgrep"
fi

echo ""

# ─────────────────────────────────────────────────────────────
# Summary
# ─────────────────────────────────────────────────────────────
echo -e "${BLUE}═══════════════════════════════════════════════════${NC}"

if [ ${#FAILED[@]} -eq 0 ]; then
    echo -e "${GREEN}  ✓ All JS/TS tools installed successfully!${NC}"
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
