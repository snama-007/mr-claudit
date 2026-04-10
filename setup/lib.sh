#!/bin/bash
# ─────────────────────────────────────────────────────────────
# Mr. Claudit — shared setup helpers
# ─────────────────────────────────────────────────────────────
# Sourced by check-env.sh, install-javascript.sh, install-python.sh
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
# ─────────────────────────────────────────────────────────────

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
