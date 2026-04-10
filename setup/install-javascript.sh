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
#   - Package manager global install (pnpm / yarn / npm) OR project devDependencies
#   - Internet access to download packages from npm registry
#   - No sudo required on most systems
#
# Package manager preference order:
#   1. pnpm  (fastest, disk-efficient, default for Vite projects)
#   2. yarn  (widely used, reliable)
#   3. npm   (fallback, ships with Node)
# ─────────────────────────────────────────────────────────────

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
DIM='\033[2m'
NC='\033[0m'

# Load shared helpers (portable run_timed wrapper for macOS compatibility)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./lib.sh
. "$SCRIPT_DIR/lib.sh"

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

# ─────────────────────────────────────────────────────────────
# Detect package manager (prefer pnpm > yarn > npm)
# ─────────────────────────────────────────────────────────────
PKG_MANAGER=""
PKG_MANAGER_VERSION=""

detect_pm() {
    local pm=$1
    if command -v "$pm" &> /dev/null; then
        # Verify it actually runs (catches broken installs)
        local ver
        ver=$(run_timed 5 "$pm" --version 2>/dev/null | head -1 || echo "")
        if [ -n "$ver" ]; then
            PKG_MANAGER="$pm"
            PKG_MANAGER_VERSION="$ver"
            return 0
        fi
    fi
    return 1
}

# Respect lockfile-based detection first (project-specific)
LOCKFILE_PM=""
if [ -f "pnpm-lock.yaml" ]; then
    LOCKFILE_PM="pnpm"
elif [ -f "yarn.lock" ]; then
    LOCKFILE_PM="yarn"
elif [ -f "package-lock.json" ]; then
    LOCKFILE_PM="npm"
fi

# If a lockfile indicates a manager AND that manager is installed, prefer it
if [ -n "$LOCKFILE_PM" ] && detect_pm "$LOCKFILE_PM"; then
    echo -e "  ${GREEN}✓${NC} $PKG_MANAGER $PKG_MANAGER_VERSION ${DIM}(matches ${LOCKFILE_PM}-lock in project)${NC}"
else
    # Fall back to preference order
    if detect_pm "pnpm"; then
        echo -e "  ${GREEN}✓${NC} pnpm $PKG_MANAGER_VERSION ${DIM}(preferred)${NC}"
    elif detect_pm "yarn"; then
        echo -e "  ${GREEN}✓${NC} yarn $PKG_MANAGER_VERSION"
    elif detect_pm "npm"; then
        echo -e "  ${GREEN}✓${NC} npm $PKG_MANAGER_VERSION"
    else
        echo -e "${RED}✗ No working package manager found.${NC}"
        echo "  Install one of: pnpm, yarn, or npm"
        echo "  → https://pnpm.io/installation"
        exit 1
    fi
fi

# ─────────────────────────────────────────────────────────────
# Package-manager-specific commands
# ─────────────────────────────────────────────────────────────
# PM_INSTALL_LOCAL   — install as devDependency into current project
# PM_INSTALL_GLOBAL  — install globally for the user
# PM_RUN             — run an installed binary (equivalent of npx)
case "$PKG_MANAGER" in
    pnpm)
        PM_INSTALL_LOCAL="pnpm add -D"
        PM_INSTALL_GLOBAL="pnpm add -g"
        PM_RUN="pnpm exec"
        ;;
    yarn)
        PM_INSTALL_LOCAL="yarn add --dev"
        PM_INSTALL_GLOBAL="yarn global add"
        PM_RUN="yarn"
        ;;
    npm)
        PM_INSTALL_LOCAL="npm install --save-dev --silent"
        PM_INSTALL_GLOBAL="npm install -g --silent"
        PM_RUN="npx"
        ;;
esac

# Check registry reachability (works with any of the three)
if ! node -e "require('https').get('https://registry.npmjs.org', r => { r.statusCode === 200 ? process.exit(0) : process.exit(1) }).on('error', () => process.exit(1))" 2>/dev/null; then
    echo -e "  ${YELLOW}⚠${NC} npm registry may be unreachable — proceeding anyway"
else
    echo -e "  ${GREEN}✓${NC} npm registry reachable"
fi
echo ""

# ─────────────────────────────────────────────────────────────
# What we're about to do
# ─────────────────────────────────────────────────────────────
echo -e "${YELLOW}This script will install the following packages using ${PKG_MANAGER}:${NC}"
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
    echo -e "  ${GREEN}✓${NC} package.json found — will install as devDependencies with ${PKG_MANAGER}"
    INSTALL_MODE="local"
else
    echo -e "  ${YELLOW}⚠${NC} No package.json — will install globally with ${PKG_MANAGER}"

    # For npm only: fix EACCES by setting up user-level prefix
    if [ "$PKG_MANAGER" = "npm" ]; then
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
    # pnpm and yarn handle global installs in user space by default — no EACCES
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
echo -e "${YELLOW}Installing with ${PKG_MANAGER}...${NC}"
echo ""

# ─────────────────────────────────────────────────────────────
# Install
# ─────────────────────────────────────────────────────────────
TOOLS=("@biomejs/biome" "knip" "snyk" "typescript")
VERIFY_BINS=("biome" "knip" "snyk" "tsc")
FAILED=()

for i in "${!TOOLS[@]}"; do
    tool="${TOOLS[$i]}"
    bin="${VERIFY_BINS[$i]}"
    echo -n "  Installing $tool... "

    if [ "$INSTALL_MODE" = "local" ]; then
        INSTALL_CMD="$PM_INSTALL_LOCAL"
    else
        INSTALL_CMD="$PM_INSTALL_GLOBAL"
    fi

    if $INSTALL_CMD "$tool" >/dev/null 2>&1; then
        # Verify — use PM_RUN for local, direct binary for global
        if [ "$INSTALL_MODE" = "local" ]; then
            VERSION=$(run_timed 5 $PM_RUN "$bin" --version 2>/dev/null | head -1 || echo "installed")
        else
            VERSION=$(run_timed 5 "$bin" --version 2>/dev/null | head -1 || echo "installed")
        fi
        echo -e "${GREEN}✓${NC} $VERSION"
    else
        echo -e "${RED}✗ FAILED${NC}"
        FAILED+=("$tool")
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
    echo -e "${GREEN}  ✓ All JS/TS tools installed successfully via ${PKG_MANAGER}!${NC}"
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
    echo ""
    echo -e "  ${DIM}Tip: if $PKG_MANAGER is misbehaving, try another manager:${NC}"
    echo -e "  ${DIM}  pnpm add -D @biomejs/biome knip snyk typescript${NC}"
    echo -e "  ${DIM}  yarn add --dev @biomejs/biome knip snyk typescript${NC}"
fi

echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════${NC}"
echo ""
