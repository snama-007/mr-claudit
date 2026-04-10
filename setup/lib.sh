#!/bin/bash
# ─────────────────────────────────────────────────────────────
# Mr. Claudit — shared setup helpers
# ─────────────────────────────────────────────────────────────
# Sourced by check-env.sh, install-javascript.sh, install-python.sh,
# and tests/smoke-test.sh.
#
# Provides:
#   run_timed <seconds> <command> [args...]
#     Portable timeout wrapper. Uses GNU timeout on Linux,
#     gtimeout (coreutils) on macOS if available, falls back
#     to perl's alarm + exec, and as a last resort runs the
#     command directly with no timeout.
#
#     macOS does NOT ship GNU timeout by default — this wrapper
#     is why Mr. Claudit's env check works on fresh Macs.
#
# Also: extends PATH so user-level installs of the toolchain
# (pip --user, npm --prefix ~/.npm-global, pnpm, yarn, pipx)
# are discoverable from any script that sources this file.
# ─────────────────────────────────────────────────────────────

# ─────────────────────────────────────────────────────────────
# PATH discovery for user-level tool installs
# ─────────────────────────────────────────────────────────────
# Python (pip --user, pipx)
[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"
# npm global (EACCES workaround prefix)
[ -d "$HOME/.npm-global/bin" ] && export PATH="$HOME/.npm-global/bin:$PATH"
# pnpm
[ -d "$HOME/.local/share/pnpm" ] && export PATH="$HOME/.local/share/pnpm:$PATH"
[ -d "$HOME/Library/pnpm" ] && export PATH="$HOME/Library/pnpm:$PATH"
# yarn
[ -d "$HOME/.yarn/bin" ] && export PATH="$HOME/.yarn/bin:$PATH"
[ -d "$HOME/.config/yarn/global/node_modules/.bin" ] && export PATH="$HOME/.config/yarn/global/node_modules/.bin:$PATH"
# macOS Homebrew (Apple Silicon)
[ -d "/opt/homebrew/bin" ] && export PATH="/opt/homebrew/bin:$PATH"

if command -v timeout &> /dev/null; then
    _MRCLAUDIT_TIMEOUT_MODE="gnu"
elif command -v gtimeout &> /dev/null; then
    _MRCLAUDIT_TIMEOUT_MODE="gnu-brew"
elif command -v perl &> /dev/null; then
    _MRCLAUDIT_TIMEOUT_MODE="perl"
else
    _MRCLAUDIT_TIMEOUT_MODE="none"
fi

run_timed() {
    local secs=$1
    shift
    case "$_MRCLAUDIT_TIMEOUT_MODE" in
        gnu)
            timeout "$secs" "$@"
            ;;
        gnu-brew)
            gtimeout "$secs" "$@"
            ;;
        perl)
            # perl -e 'alarm shift; exec @ARGV' <secs> <cmd...>
            perl -e 'alarm shift; exec @ARGV' "$secs" "$@"
            ;;
        none)
            # No timeout available — just run it. Tools may hang,
            # but at least the env check doesn't report everything
            # as broken on a bare macOS system.
            "$@"
            ;;
    esac
}
