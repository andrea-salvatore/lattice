#!/bin/sh
# LATTICE Fedora 45 full verification engine (POSIX shell, no Python).
#
# Executable from any directory and copyable to ~/lattice_test_completo.sh.
# Shared by `lattice test` and `lattice test --full`. Runs the LATTICE Rattle
# core/app proof+test targets and (in full mode) the external upstream Rattle
# `//...` suite, applies systemd user-scope resource limits when available,
# distinguishes cached vs fresh execution, and writes a full sanitized
# Markdown report on the user's Desktop (with honest fallbacks).

set -u

SCRIPT_VERSION="1.0.0"
SELF="$0"
while [ -L "$SELF" ]; do
    link_target=$(readlink "$SELF") || exit 1
    case "$link_target" in
        /*) SELF="$link_target" ;;
        *) SELF="$(dirname -- "$SELF")/$link_target" ;;
    esac
done
SELF_DIR=$(CDPATH= cd -- "$(dirname -- "$SELF")" && pwd -P) || exit 1
SELF="$SELF_DIR/$(basename -- "$SELF")"
SCRIPT_DIR_PATH="$SELF_DIR"

HOME_DIR="${HOME:-}"
[ -n "$HOME_DIR" ] || HOME_DIR="/tmp"

# --- Parse flags (env keeps precedence only where documented) ---------------
SOLO_FLAG=""
LATTICE_ONLY_FLAG=""
FRESH="${FRESH:-0}"
NO_SCOPE="${NO_SCOPE:-0}"
while [ "$#" -gt 0 ]; do
    case "$1" in
        --full)
            SOLO_FLAG="0"
            ;;
        --lattice-only|--solo)
            LATTICE_ONLY_FLAG="1"
            ;;
        --fresh)
            FRESH="1"
            ;;
        --no-scope)
            NO_SCOPE="1"
            ;;
        -h|--help)
            cat <<'EOF'
LATTICE Fedora 45 verification engine (lattice_test_completo.sh)

Usage (from any directory):
  lattice test [--full] [--fresh] [--no-scope]
  SOLO_LATTICE=1 JOBS=2 ./scripts/lattice_test_completo.sh
  cp scripts/lattice_test_completo.sh ~/lattice_test_completo.sh && ~/lattice_test_completo.sh

Options:
  --full            Run LATTICE checks AND the separate upstream Rattle `//...` suite
  --lattice-only    Run LATTICE checks only (default; same as SOLO_LATTICE=1)
  --fresh           Force test results to execute fresh (--nocache_test_results)
  --no-scope        Do not wrap the run in a systemd user scope (limits fallback)
  -h, --help        Show this help

Environment:
  SOLO_LATTICE=1    LATTICE-only mode (skip upstream Rattle //...); 0 enables upstream
  JOBS=2            Bazel job count; default is RAM-proportional (~1 per 4 GiB) capped by CPUs
  FRESH=1           Force fresh test execution (same as --fresh)
  LATTICE_ROOT=DIR  Project root override (also found from script/launcher/CWD)
  LATTICE_BAZEL     Bazel executable override
  LATTICE_RATTLE_MODULE | RATTLE_MODULE | RATTLE_DIR   Rattle checkout path

Statuses: PASSED, FAILED, BLOCKED, SKIPPED, NOT EXECUTED.
Resource limits via systemd user scope when available: CPUQuota=90%,
MemoryHigh=80% of RAM, MemoryMax=90% of RAM, Nice=10, IOWeight=50. Fallback
is reported honestly. Bazel sandbox stays enabled; CCACHE_DISABLE=1 is used.
No sudo, no global package installation, no Python, no `bazel clean --expunge`.
EOF
            exit 0
            ;;
        *)
            printf 'error: unknown option %s (use --help)\n' "$1" >&2
            exit 2
            ;;
    esac
    shift
done

if [ -n "$LATTICE_ONLY_FLAG" ]; then
    SOLO_LATTICE="1"
elif [ -n "$SOLO_FLAG" ]; then
    SOLO_LATTICE="0"
else
    SOLO_LATTICE="${SOLO_LATTICE:-1}"
fi
case "$SOLO_LATTICE" in
    1|true|TRUE|yes|YES|on|ON|0|false|FALSE|no|NO|off|OFF) ;;
    *)
        printf 'error: SOLO_LATTICE must be 1 or 0, got %s\n' "$SOLO_LATTICE" >&2
        exit 2
        ;;
esac
case "$SOLO_LATTICE" in
    1|true|TRUE|yes|YES|on|ON) SOLO_LATTICE="1" ;;
    *) SOLO_LATTICE="0" ;;
esac
case "$FRESH" in
    1|true|TRUE|yes|YES|on|ON) FRESH="1" ;;
    *) FRESH="0" ;;
esac
case "$NO_SCOPE" in
    1|true|TRUE|yes|YES|on|ON) NO_SCOPE="1" ;;
    *) NO_SCOPE="0" ;;
esac

root_is_valid() {
    [ -n "${1:-}" ] && [ -f "$1/MODULE.bazel" ] && [ -f "$1/core/src/lib.rt" ] && [ -f "$1/app/src/lib.rt" ] && [ -f "$1/app/src/main.rt" ]
}

resolve_project_root() {
    candidate=""
    if root_is_valid "${LATTICE_TEST_ROOT:-}"; then
        printf '%s' "$LATTICE_TEST_ROOT"
        return 0
    fi
    if root_is_valid "${LATTICE_ROOT:-}"; then
        printf '%s' "$LATTICE_ROOT"
        return 0
    fi
    if root_is_valid "$SCRIPT_DIR_PATH/.."; then
        (CDPATH= cd -- "$SCRIPT_DIR_PATH/.." && pwd -P)
        return 0
    fi
    if root_is_valid "$SCRIPT_DIR_PATH"; then
        printf '%s' "$SCRIPT_DIR_PATH"
        return 0
    fi
    probe=$(pwd -P 2>/dev/null || pwd)
    count=0
    while [ "$count" -lt 10 ]; do
        if root_is_valid "$probe"; then
            printf '%s' "$probe"
            return 0
        fi
        parent=$(dirname -- "$probe")
        if [ "$parent" = "$probe" ]; then
            break
        fi
        probe="$parent"
        count=$((count + 1))
    done
    if command -v lattice >/dev/null 2>&1; then
        launcher=$(command -v lattice)
        while [ -L "$launcher" ]; do
            lt=$(readlink "$launcher") || break
            case "$lt" in
                /*) launcher="$lt" ;;
                *) launcher="$(dirname -- "$launcher")/$lt" ;;
            esac
        done
        ldir=$(CDPATH= cd -- "$(dirname -- "$launcher")" 2>/dev/null && pwd -P || true)
        if [ -n "$ldir" ] && root_is_valid "$ldir/.."; then
            (CDPATH= cd -- "$ldir/.." && pwd -P)
            return 0
        fi
    fi
    # Bounded fallback search under HOME for a copied script (e.g. ~/lattice_test_completo.sh).
    if [ -d "$HOME_DIR" ]; then
        found_root=$(find "$HOME_DIR" -maxdepth 5 -type f -path '*/app/src/lib.rt' 2>/dev/null \
            -not -path '*/.cache/*' -not -path '*/.local/*' -not -path '*/bazel-*/*' \
            | head -n 5 | while IFS= read -r f; do
                r=$(CDPATH= cd -- "$(dirname -- "$f")/../.." 2>/dev/null && pwd -P || true)
                if root_is_valid "$r"; then
                    printf '%s\n' "$r"
                    break
                fi
            done | head -n 1)
        if [ -n "$found_root" ] && root_is_valid "$found_root"; then
            printf '%s' "$found_root"
            return 0
        fi
    fi
    return 1
}

ROOT_DIR=$(resolve_project_root || true)

resolve_bazel_bin() {
    if [ -n "${LATTICE_TEST_BAZEL:-}" ]; then
        printf '%s' "$LATTICE_TEST_BAZEL"
        return 0
    fi
    if [ -n "${LATTICE_BAZEL:-}" ]; then
        printf '%s' "$LATTICE_BAZEL"
        return 0
    fi
    command -v bazel 2>/dev/null || true
}

resolve_rattle_dir() {
    if [ -n "${LATTICE_TEST_RATTLE:-}" ] && [ -f "${LATTICE_TEST_RATTLE}/MODULE.bazel" ]; then
        printf '%s' "$LATTICE_TEST_RATTLE"
        return 0
    fi
    for r_candidate in "${LATTICE_RATTLE_MODULE:-}" "${RATTLE_MODULE:-}" "${RATTLE_DIR:-}" "$HOME_DIR/rattle/rattle" "$HOME_DIR/rattle"; do
        if [ -n "$r_candidate" ] && [ -f "$r_candidate/MODULE.bazel" ]; then
            printf '%s' "$r_candidate"
            return 0
        fi
    done
    return 0
}

BAZEL_BIN=$(resolve_bazel_bin)
RATTLE_MODULE_PATH=$(resolve_rattle_dir)

# --- Resource limits: JOBS, CPU/memory/nice scope ---------------------------
# getconf reports online logical CPUs; GNU nproc also accounts for a cgroup CPU
# quota (inside a systemd scope with CPUQuota=90% it may report 1), so prefer
# getconf and fall back to nproc.
LOGICAL_CPUS=$(getconf _NPROCESSORS_ONLN 2>/dev/null || nproc 2>/dev/null || printf '1')
case "$LOGICAL_CPUS" in ''|*[!0-9]*) LOGICAL_CPUS=1 ;; esac
[ "$LOGICAL_CPUS" -ge 1 ] || LOGICAL_CPUS=1

MEM_KB=""
if [ -r /proc/meminfo ]; then
    MEM_KB=$(awk '/^MemTotal:/ {print $2; exit}' /proc/meminfo 2>/dev/null || true)
fi
case "$MEM_KB" in ''|*[!0-9]*) MEM_KB=0 ;; esac

RAM_PROPOSED_JOBS=1
if [ "$MEM_KB" -gt 0 ]; then
    RAM_PROPOSED_JOBS=$((MEM_KB / 4194304))
    [ "$RAM_PROPOSED_JOBS" -lt 1 ] && RAM_PROPOSED_JOBS=1
    [ "$RAM_PROPOSED_JOBS" -gt "$LOGICAL_CPUS" ] && RAM_PROPOSED_JOBS="$LOGICAL_CPUS"
fi
if [ -n "${JOBS:-}" ]; then
    case "$JOBS" in
        ''|*[!0-9]*)
            printf 'error: JOBS must be a positive integer, got %s\n' "$JOBS" >&2
            exit 2
            ;;
    esac
    if [ "$JOBS" -lt 1 ]; then
        printf 'error: JOBS must be >= 1\n' >&2
        exit 2
    fi
    JOBS_SOURCE="explicit environment JOBS=$JOBS"
else
    JOBS="$RAM_PROPOSED_JOBS"
    JOBS_SOURCE="computed RAM-proportional (~1 per 4 GiB capped by logical CPUs) = $JOBS"
fi
if [ -n "${LATTICE_TEST_JOBS_SOURCE:-}" ]; then
    JOBS_SOURCE="$LATTICE_TEST_JOBS_SOURCE"
fi

if [ "$MEM_KB" -gt 0 ]; then
    MEM_HIGH_BYTES=$((MEM_KB * 1024 * 80 / 100))
    MEM_MAX_BYTES=$((MEM_KB * 1024 * 90 / 100))
else
    MEM_HIGH_BYTES=0
    MEM_MAX_BYTES=0
fi
MEM_HIGH_PROP="80%"
MEM_MAX_PROP="90%"
if [ "$MEM_HIGH_BYTES" -gt 0 ]; then
    MEM_HIGH_PROP="$MEM_HIGH_BYTES"
    MEM_MAX_PROP="$MEM_MAX_BYTES"
fi

# --- Enter a systemd user scope once, with honest fallback ------------------
if [ "${LATTICE_SCOPE_ACTIVE:-0}" = "1" ]; then
    SCOPE_STATUS="${LATTICE_SCOPE_STATUS:-applied}"
    SCOPE_REASON="${LATTICE_SCOPE_REASON:-systemd user scope active}"
else
    SCOPE_STATUS="fallback"
    SCOPE_REASON="systemd user scope not applied"
    if [ "$NO_SCOPE" = "1" ]; then
        SCOPE_STATUS="disabled-by-request"
        SCOPE_REASON="--no-scope requested; resource limits not enforced by systemd scope"
    elif ! command -v systemd-run >/dev/null 2>&1; then
        SCOPE_REASON="systemd-run not available; resource limits not enforced"
    elif ! command -v systemctl >/dev/null 2>&1 || ! systemctl --user is-system-running >/dev/null 2>&1; then
        SCOPE_REASON="systemd user manager not running/available; resource limits not enforced"
    else
        # Probe the exact scope properties with /bin/true before re-execing.
        if systemd-run --user --scope --quiet --nice=10 \
            -p CPUQuota=90% \
            -p "MemoryHigh=$MEM_HIGH_PROP" \
            -p "MemoryMax=$MEM_MAX_PROP" \
            -p IOWeight=50 \
            /bin/true >/dev/null 2>&1; then
            ENV_BIN=$(command -v env 2>/dev/null || printf '/usr/bin/env')
            scope_desc="systemd user scope applied: CPUQuota=90%, MemoryHigh=$MEM_HIGH_PROP, MemoryMax=$MEM_MAX_PROP, Nice=10, IOWeight=50"
            exec systemd-run --user --scope --quiet --nice=10 \
                -p CPUQuota=90% \
                -p "MemoryHigh=$MEM_HIGH_PROP" \
                -p "MemoryMax=$MEM_MAX_PROP" \
                -p IOWeight=50 \
                "$ENV_BIN" \
                "LATTICE_SCOPE_ACTIVE=1" \
                "LATTICE_SCOPE_STATUS=applied" \
                "LATTICE_SCOPE_REASON=$scope_desc" \
                "JOBS=$JOBS" \
                "LATTICE_TEST_JOBS_SOURCE=$JOBS_SOURCE" \
                "SOLO_LATTICE=$SOLO_LATTICE" \
                "FRESH=$FRESH" \
                "NO_SCOPE=$NO_SCOPE" \
                "LATTICE_TEST_ROOT=$ROOT_DIR" \
                "LATTICE_TEST_BAZEL=$BAZEL_BIN" \
                "LATTICE_TEST_RATTLE=$RATTLE_MODULE_PATH" \
                "$SELF"
        else
            SCOPE_REASON="systemd user scope probe failed (CPUQuota/MemoryHigh/MemoryMax/Nice/IOWeight unsupported or bus unavailable); resource limits not enforced"
        fi
    fi
fi

# --- Working files and report location --------------------------------------
WORK_DIR=$(mktemp -d "${TMPDIR:-/tmp}/lattice-test.XXXXXX") || {
    printf 'error: cannot create temporary work directory\n' >&2
    exit 1
}
chmod 700 "$WORK_DIR" 2>/dev/null || true
cleanup_work() {
    if [ -n "${WORK_DIR:-}" ] && [ -d "$WORK_DIR" ]; then
        rm -rf "$WORK_DIR" 2>/dev/null || true
    fi
}
trap cleanup_work EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

STAMP_ISO=$(date -u +%Y-%m-%dT%H:%M:%SZ)
STAMP_COMPACT=$(date -u +%Y%m%dT%H%M%SZ)

resolve_desktop_dir() {
    d=""
    if command -v xdg-user-dir >/dev/null 2>&1; then
        d=$(xdg-user-dir DESKTOP 2>/dev/null || true)
    fi
    if { [ -z "$d" ] || [ "$d" = "$HOME_DIR" ]; } && [ -r "$HOME_DIR/.config/user-dirs.dirs" ]; then
        d=$(sed -n 's/^XDG_DESKTOP_DIR="\(.*\)"$/\1/p' "$HOME_DIR/.config/user-dirs.dirs" 2>/dev/null | head -n 1 | sed "s|^\$HOME|$HOME_DIR|")
    fi
    if [ -z "$d" ] || [ "$d" = "$HOME_DIR" ]; then
        for cand in "$HOME_DIR/Desktop" "$HOME_DIR/desktop"; do
            if [ -d "$cand" ]; then
                d="$cand"
                break
            fi
        done
    fi
    if [ -z "$d" ]; then
        d="$HOME_DIR/Desktop"
    fi
    if [ -d "$d" ] || mkdir -p "$d" 2>/dev/null; then
        printf '%s' "$d"
        return 0
    fi
    return 1
}

REPORT_LOCATION_NOTE="Desktop via xdg-user-dir/fallback"
if DESKTOP_DIR=$(resolve_desktop_dir); then
    REPORT_FILE="$DESKTOP_DIR/lattice_test_report_$STAMP_COMPACT.md"
else
    FALLBACK_REPORT_DIR="${XDG_STATE_HOME:-$HOME_DIR/.local/state}/lattice/reports"
    mkdir -p "$FALLBACK_REPORT_DIR" 2>/dev/null || {
        printf 'error: cannot create report directory\n' >&2
        exit 1
    }
    DESKTOP_DIR="$FALLBACK_REPORT_DIR"
    REPORT_FILE="$FALLBACK_REPORT_DIR/lattice_test_report_$STAMP_COMPACT.md"
    REPORT_LOCATION_NOTE="Desktop unavailable; report written to XDG state fallback"
fi

SUMMARY_TABLE="$WORK_DIR/summary_table.md"
: > "$SUMMARY_TABLE"

# --- Sanitization helpers ---------------------------------------------------
sanitize_file() {
    sf_file="$1"
    if [ -n "$RATTLE_MODULE_PATH" ] && [ -n "$ROOT_DIR" ]; then
        sed -e "s|$ROOT_DIR|<PROJECT_ROOT>|g" \
            -e "s|$RATTLE_MODULE_PATH|<RATTLE_MODULE>|g" \
            -e "s|$HOME_DIR|<HOME>|g" "$sf_file" 2>/dev/null || cat "$sf_file"
    elif [ -n "$ROOT_DIR" ]; then
        sed -e "s|$ROOT_DIR|<PROJECT_ROOT>|g" \
            -e "s|$HOME_DIR|<HOME>|g" "$sf_file" 2>/dev/null || cat "$sf_file"
    else
        sed -e "s|$HOME_DIR|<HOME>|g" "$sf_file" 2>/dev/null || cat "$sf_file"
    fi
}

sanitize_text() {
    st_text="$1"
    if [ -n "$RATTLE_MODULE_PATH" ] && [ -n "$ROOT_DIR" ]; then
        printf '%s' "$st_text" | sed -e "s|$ROOT_DIR|<PROJECT_ROOT>|g" \
            -e "s|$RATTLE_MODULE_PATH|<RATTLE_MODULE>|g" \
            -e "s|$HOME_DIR|<HOME>|g" 2>/dev/null || printf '%s' "$st_text"
    elif [ -n "$ROOT_DIR" ]; then
        printf '%s' "$st_text" | sed -e "s|$ROOT_DIR|<PROJECT_ROOT>|g" \
            -e "s|$HOME_DIR|<HOME>|g" 2>/dev/null || printf '%s' "$st_text"
    else
        printf '%s' "$st_text" | sed -e "s|$HOME_DIR|<HOME>|g" 2>/dev/null || printf '%s' "$st_text"
    fi
}

# --- Environment facts (sanitized, no hostname/user/MAC/UUID/serials) -------
OS_PRETTY="unknown"
if [ -r /etc/os-release ]; then
    OS_PRETTY=$(sed -n 's/^PRETTY_NAME="\(.*\)"$/\1/p' /etc/os-release 2>/dev/null | head -n 1)
    [ -n "$OS_PRETTY" ] || OS_PRETTY=$(sed -n 's/^NAME="\(.*\)"$/\1/p' /etc/os-release 2>/dev/null | head -n 1)
    [ -n "$OS_PRETTY" ] || OS_PRETTY="unknown"
fi
KERNEL_VER=$(uname -r 2>/dev/null || printf 'unknown')
ARCH=$(uname -m 2>/dev/null || printf 'unknown')
CPU_MODEL=$(awk -F': ' '/^model name/ {print $2; exit}' /proc/cpuinfo 2>/dev/null || true)
[ -n "$CPU_MODEL" ] || CPU_MODEL="unknown"
MEM_GIB="unknown"
if [ "$MEM_KB" -gt 0 ]; then
    MEM_GIB=$(awk -v kb="$MEM_KB" 'BEGIN { printf "%.1f", kb / 1048576 }')
fi
BAZEL_VERSION="not available"
if [ -n "$BAZEL_BIN" ] && [ -x "$BAZEL_BIN" ]; then
    BAZEL_VERSION=$("$BAZEL_BIN" --version 2>/dev/null | head -n 1 || true)
    [ -n "$BAZEL_VERSION" ] || BAZEL_VERSION="available (version query failed)"
fi
RATTLE_COMMIT="unavailable"
if [ -n "$RATTLE_MODULE_PATH" ] && [ -d "$RATTLE_MODULE_PATH" ]; then
    RATTLE_COMMIT=$(git -C "$RATTLE_MODULE_PATH" rev-parse HEAD 2>/dev/null || printf 'unavailable (not a git checkout)')
fi
if [ "$SOLO_LATTICE" = "1" ]; then
    MODE_LABEL="LATTICE-only (SOLO_LATTICE=1); upstream Rattle //... suite skipped"
else
    MODE_LABEL="FULL (SOLO_LATTICE=0 / --full); LATTICE checks plus separate upstream Rattle //... suite"
fi
if [ "$FRESH" = "1" ]; then
    FRESH_LABEL="FRESH tests forced (--nocache_test_results)"
else
    FRESH_LABEL="Bazel caching allowed; cached vs fresh status is reported per check"
fi

# --- Report header ----------------------------------------------------------
{
    printf '%s\n' "# LATTICE Test Report"
    printf '%s\n' ""
    printf '%s\n' "- **Generated (UTC):** $STAMP_ISO"
    printf '%s\n' "- **Engine:** scripts/lattice_test_completo.sh v$SCRIPT_VERSION (POSIX shell, no Python)"
    printf '%s\n' "- **Project root:** <PROJECT_ROOT>"
    printf '%s\n' "- **Report location:** $REPORT_LOCATION_NOTE (<DESKTOP>/$(basename -- "$REPORT_FILE"))"
    printf '%s\n' "- **Mode:** $MODE_LABEL"
    printf '%s\n' "- **Freshness policy:** $FRESH_LABEL"
    printf '%s\n' "- **Scope status:** $SCOPE_STATUS"
    printf '%s\n' "- **Scope detail:** $SCOPE_REASON"
    printf '%s\n' ""
    printf '%s\n' "## Environment (sanitized)"
    printf '%s\n' ""
    printf '%s\n' "| Item | Value |"
    printf '%s\n' "|---|---|"
    printf '%s\n' "| Operating system | $OS_PRETTY |"
    printf '%s\n' "| Kernel | $KERNEL_VER |"
    printf '%s\n' "| Architecture | $ARCH |"
    printf '%s\n' "| CPU model | $CPU_MODEL |"
    printf '%s\n' "| Logical CPUs | $LOGICAL_CPUS |"
    printf '%s\n' "| Total RAM | $MEM_GIB GiB (${MEM_KB} KiB) |"
    printf '%s\n' "| Bazel | $BAZEL_VERSION |"
    printf '%s\n' "| Python | not required and not invoked by LATTICE (system Python not queried) |"
    printf '%s\n' "| Rattle checkout | <RATTLE_MODULE> |"
    printf '%s\n' "| Rattle version | external Rattle/AnTT research preview at commit $RATTLE_COMMIT |"
    printf '%s\n' "| Rattle commit | $RATTLE_COMMIT |"
    printf '%s\n' "| JOBS | $JOBS ($JOBS_SOURCE) |"
    printf '%s\n' "| RAM-proportional proposed JOBS | $RAM_PROPOSED_JOBS |"
    printf '%s\n' ""
    printf '%s\n' "## Resource limits and test policy"
    printf '%s\n' ""
    printf '%s\n' "- **Systemd user scope:** $SCOPE_STATUS — $SCOPE_REASON"
    printf '%s\n' "- **Requested limits:** CPUQuota=90%, MemoryHigh=$MEM_HIGH_PROP (80% RAM), MemoryMax=$MEM_MAX_PROP (90% RAM), Nice=10, IOWeight=50"
    printf '%s\n' "- **JOBS:** $JOBS ($JOBS_SOURCE); RAM-proportional proposal $RAM_PROPOSED_JOBS (~1 per 4 GiB capped by logical CPUs)"
    printf '%s\n' "- **Bazel flags:** --jobs=$JOBS, --action_env=CCACHE_DISABLE=1, --color=no; Bazel sandbox kept enabled (no --spawn_strategy=local, no --no-sandbox)"
    printf '%s\n' "- **No destructive or privileged actions:** no sudo, no global package installs, no system Python changes, no \`bazel clean --expunge\`; tests run only bounded in-process workloads in temporary directories"
    printf '%s\n' ""
    printf '%s\n' "## Check results"
} > "$REPORT_FILE"

# --- Result recording -------------------------------------------------------
COUNT_PASSED=0
COUNT_FAILED=0
COUNT_BLOCKED=0
COUNT_SKIPPED=0
COUNT_NOT_EXECUTED=0
CHECK_SEQ=0

record_result() {
    rr_id="$1"
    rr_category="$2"
    rr_title="$3"
    rr_display="$4"
    rr_status="$5"
    rr_exit="$6"
    rr_duration="$7"
    rr_note="$8"
    rr_out="$9"
    rr_detail="${10:-}"
    case "$rr_status" in
        PASSED) COUNT_PASSED=$((COUNT_PASSED + 1)) ;;
        FAILED) COUNT_FAILED=$((COUNT_FAILED + 1)) ;;
        BLOCKED) COUNT_BLOCKED=$((COUNT_BLOCKED + 1)) ;;
        SKIPPED) COUNT_SKIPPED=$((COUNT_SKIPPED + 1)) ;;
        "NOT EXECUTED") COUNT_NOT_EXECUTED=$((COUNT_NOT_EXECUTED + 1)) ;;
    esac
    printf '| %s | %s | %s | %s | %s | %s |\n' "$rr_id" "$rr_category" "$rr_status" "$rr_exit" "${rr_duration} ms" "$rr_note" >> "$SUMMARY_TABLE"
    {
        printf '\n### %s — %s\n\n' "$rr_status" "$rr_id"
        printf '%s\n' "- **Title:** $rr_title"
        printf '%s\n' "- **Category:** $rr_category"
        printf '%s\n' "- **Command / action:** \`$(sanitize_text "$rr_display")\`"
        printf '%s\n' "- **Exit code:** $rr_exit"
        printf '%s\n' "- **Duration:** $rr_duration ms"
        printf '%s\n' "- **Cache/fresh:** $rr_note"
        if [ -n "$rr_detail" ]; then
            printf '%s\n' "- **Detail:** $(sanitize_text "$rr_detail")"
        fi
        printf '%s\n' ""
        printf '%s\n' "**Output:**"
        printf '\n`````text\n'
        if [ "$rr_out" != "-" ] && [ -f "$rr_out" ]; then
            sanitize_file "$rr_out"
        else
            printf '%s\n' "(no command output)"
        fi
        printf '`````\n'
    } >> "$REPORT_FILE"
}

now_ns() {
    n_val=$(date +%s%N 2>/dev/null || true)
    case "$n_val" in
        ''|*[!0-9]*) printf '%s000000000' "$(date +%s)" ;;
        *) printf '%s' "$n_val" ;;
    esac
}

classify_run() {
    cr_file="$1"
    cr_category="$2"
    cr_display="$3"
    case "$cr_category" in
        "LATTICE test"|"Upstream Rattle //...")
            # Parse Bazel's "Executed N out of M" summary so a large suite that
            # executes some targets while reusing cached results for others is
            # not mislabeled as fully cached just because "(cached)" appears.
            cr_exec=$(sed -n 's/.*Executed \([0-9][0-9]*\) out of \([0-9][0-9]*\).*/\1 \2/p' "$cr_file" 2>/dev/null | tail -n 1)
            if [ -n "$cr_exec" ]; then
                cr_ran=${cr_exec%% *}
                cr_total=${cr_exec##* }
                if [ "$cr_ran" -gt 0 ] 2>/dev/null; then
                    if grep -q '(cached)' "$cr_file" 2>/dev/null; then
                        printf '%s' "MIXED (FRESH + CACHED): Bazel reports Executed $cr_ran out of $cr_total test(s); some results reused from cache"
                    else
                        printf '%s' "FRESH: test executed (Bazel reports Executed $cr_ran out of $cr_total)"
                    fi
                else
                    printf '%s' "CACHED: Bazel reports Executed 0 out of $cr_total test(s); results reused from cache"
                fi
            elif grep -q '(cached)' "$cr_file" 2>/dev/null; then
                printf '%s' "CACHED: Bazel test result reused from cache (not freshly executed)"
            elif printf '%s' "$cr_display" | grep -q ' test '; then
                printf '%s' "FRESH/uncached (no cached marker; see Bazel summary)"
            else
                printf '%s' "not applicable (static source check)"
            fi
            ;;
        "LATTICE build")
            hits=$(sed -n 's/.*process.*:.*\([0-9][0-9]*\) action cache hit.*/\1/p' "$cr_file" 2>/dev/null | head -n 1)
            if [ -n "$hits" ] && [ "$hits" -gt 0 ] 2>/dev/null; then
                printf '%s' "Bazel build reused cache for $hits action(s); other actions executed per Bazel summary"
            else
                printf '%s' "Bazel build executed with no action cache hits reported"
            fi
            ;;
        *)
            if grep -q '(cached)' "$cr_file" 2>/dev/null; then
                printf '%s' "CACHED: result reused from cache (not freshly executed)"
            else
                printf '%s' "not applicable"
            fi
            ;;
    esac
}

run_check() {
    rc_id="$1"
    rc_category="$2"
    rc_title="$3"
    rc_display="$4"
    shift 4
    CHECK_SEQ=$((CHECK_SEQ + 1))
    rc_out="$WORK_DIR/out_${CHECK_SEQ}.txt"
    printf '[%s] %s ... ' "$rc_category" "$rc_title"
    rc_start=$(now_ns)
    "$@" >"$rc_out" 2>&1
    rc_code=$?
    rc_end=$(now_ns)
    rc_duration=$(( (rc_end - rc_start) / 1000000 ))
    if [ "$rc_code" -eq 0 ]; then
        rc_status="PASSED"
    else
        rc_status="FAILED"
    fi
    rc_note=$(classify_run "$rc_out" "$rc_category" "$rc_display")
    printf '%s (exit=%s, %s ms)\n' "$rc_status" "$rc_code" "$rc_duration"
    record_result "$rc_id" "$rc_category" "$rc_title" "$rc_display" "$rc_status" "$rc_code" "$rc_duration" "$rc_note" "$rc_out" ""
    if [ "$rc_status" = "FAILED" ]; then
        printf '  last output lines for %s:\n' "$rc_id"
        tail -n 25 "$rc_out" 2>/dev/null | sanitize_file /dev/stdin 2>/dev/null || tail -n 25 "$rc_out" 2>/dev/null || true
    fi
    return "$rc_code"
}

record_nonrun() {
    nr_id="$1"
    nr_category="$2"
    nr_title="$3"
    nr_display="$4"
    nr_status="$5"
    nr_note="$6"
    nr_detail="$7"
    printf '[%s] %s ... %s\n' "$nr_category" "$nr_title" "$nr_status"
    record_result "$nr_id" "$nr_category" "$nr_title" "$nr_display" "$nr_status" "-" "0" "$nr_note" "-" "$nr_detail"
}

# --- Check implementations --------------------------------------------------
check_project_files() {
    pf_fail=0
    printf 'project root: %s\n' "$ROOT_DIR"
    for rel in MODULE.bazel core/src/lib.rt core/specs/Lib.antt core/proofs/Lib.antt app/src/lib.rt app/src/main.rt bin/lattice scripts/lattice_test_completo.sh packaging/lattice.desktop.in; do
        if [ -e "$ROOT_DIR/$rel" ]; then
            printf 'ok: %s\n' "$rel"
        else
            printf 'missing: %s\n' "$rel"
            pf_fail=1
        fi
    done
    if [ ! -x "$ROOT_DIR/scripts/lattice_test_completo.sh" ]; then
        printf 'not executable: scripts/lattice_test_completo.sh\n'
        pf_fail=1
    fi
    if [ ! -x "$ROOT_DIR/bin/lattice" ]; then
        printf 'not executable: bin/lattice\n'
        pf_fail=1
    fi
    return "$pf_fail"
}

check_bazel_tool() {
    if [ -z "$BAZEL_BIN" ] || [ ! -x "$BAZEL_BIN" ]; then
        printf 'Bazel executable not found (set LATTICE_BAZEL or install Bazel)\n'
        return 1
    fi
    printf 'bazel executable: %s\n' "$BAZEL_BIN"
    "$BAZEL_BIN" --version || return 1
    return 0
}

check_rattle_tool() {
    if [ -z "$RATTLE_MODULE_PATH" ] || [ ! -f "$RATTLE_MODULE_PATH/MODULE.bazel" ]; then
        printf 'Rattle checkout not found (set LATTICE_RATTLE_MODULE/RATTLE_MODULE or use ~/rattle/rattle)\n'
        return 1
    fi
    printf 'rattle module: %s\n' "$RATTLE_MODULE_PATH"
    printf 'module name: '
    sed -n 's/^module(name = "\(.*\)").*/\1/p' "$RATTLE_MODULE_PATH/MODULE.bazel" 2>/dev/null | head -n 1 || true
    if [ -d "$RATTLE_MODULE_PATH/.git" ]; then
        printf 'rattle commit: '
        git -C "$RATTLE_MODULE_PATH" rev-parse HEAD 2>/dev/null || printf 'unavailable\n'
    else
        printf 'rattle commit: unavailable (not a git checkout)\n'
    fi
    return 0
}

bazel_common_args() {
    printf '%s\n' "--override_module=rattle=$RATTLE_MODULE_PATH" "--jobs=$JOBS" "--action_env=CCACHE_DISABLE=1" "--color=no"
}

run_core_build() {
    cd "$ROOT_DIR" || return 1
    "$BAZEL_BIN" build //core:lattice_core \
        --override_module="rattle=$RATTLE_MODULE_PATH" \
        --jobs="$JOBS" \
        --action_env=CCACHE_DISABLE=1 \
        --color=no
}

FRESH_FLAG=""
if [ "$FRESH" = "1" ]; then
    FRESH_FLAG="--nocache_test_results"
fi

run_core_test() {
    cd "$ROOT_DIR" || return 1
    "$BAZEL_BIN" test //core:lattice_core_test \
        $FRESH_FLAG \
        --test_output=errors \
        --override_module="rattle=$RATTLE_MODULE_PATH" \
        --jobs="$JOBS" \
        --action_env=CCACHE_DISABLE=1 \
        --color=no
}

run_app_build() {
    cd "$ROOT_DIR" || return 1
    "$BAZEL_BIN" build //app:lattice_rattle \
        --override_module="rattle=$RATTLE_MODULE_PATH" \
        --jobs="$JOBS" \
        --action_env=CCACHE_DISABLE=1 \
        --color=no
}

run_app_test() {
    cd "$ROOT_DIR" || return 1
    "$BAZEL_BIN" test //app:lattice_app_test \
        $FRESH_FLAG \
        --test_output=errors \
        --override_module="rattle=$RATTLE_MODULE_PATH" \
        --jobs="$JOBS" \
        --action_env=CCACHE_DISABLE=1 \
        --color=no
}

APP_BINARY="$ROOT_DIR/bazel-bin/app/lattice_rattle"

smoke_env_run() {
    LATTICE_ROOT="$ROOT_DIR" \
    LATTICE_BINARY="$APP_BINARY" \
    LATTICE_BAZEL="$BAZEL_BIN" \
    LATTICE_RATTLE_MODULE="$RATTLE_MODULE_PATH" \
    LATTICE_DATA_DIR="$WORK_DIR/smoke_data" \
    LATTICE_CONFIG_FILE="$WORK_DIR/smoke_config.json" \
    "$@"
}

run_smoke_version() {
    [ -x "$APP_BINARY" ] || { printf 'missing binary: %s\n' "$APP_BINARY"; return 1; }
    smoke_env_run "$APP_BINARY" --version
}

run_smoke_doctor() {
    [ -x "$APP_BINARY" ] || { printf 'missing binary: %s\n' "$APP_BINARY"; return 1; }
    smoke_env_run "$APP_BINARY" doctor
}

run_smoke_demo() {
    [ -x "$APP_BINARY" ] || { printf 'missing binary: %s\n' "$APP_BINARY"; return 1; }
    smoke_env_run "$APP_BINARY" demo \
        --out-dir "$WORK_DIR/demo_smoke" \
        --calibration-iterations 50000 \
        --target-iterations 100000 \
        --sample-gap-ms 0 \
        --tolerance-ppm 1000000
    demo_code=$?
    if [ "$demo_code" -ne 0 ]; then
        return "$demo_code"
    fi
    smoke_env_run "$APP_BINARY" security verify "$WORK_DIR/demo_smoke"
}

run_upstream_suite() {
    cd "$RATTLE_MODULE_PATH" || return 1
    "$BAZEL_BIN" test //... \
        $FRESH_FLAG \
        --test_output=errors \
        --jobs="$JOBS" \
        --action_env=CCACHE_DISABLE=1 \
        --color=no
}

# --- Execute checks ---------------------------------------------------------
BAZEL_DISPLAY="bazel"
if [ -n "$BAZEL_BIN" ]; then
    BAZEL_DISPLAY=$(basename -- "$BAZEL_BIN")
fi

if ! root_is_valid "$ROOT_DIR"; then
    record_nonrun "preflight.project" "Preflight" "Project structure and required files" "validate MODULE.bazel, core, app, launcher, test engine" "BLOCKED" "project root could not be resolved or is incomplete" "Set LATTICE_ROOT to the LATTICE project directory (containing MODULE.bazel and app/src/lib.rt), or run from inside the project / install the launcher."
    PROJECT_OK=0
else
    if run_check "preflight.project" "Preflight" "Project structure and required files" "validate MODULE.bazel, core, app, launcher, test engine" check_project_files; then
        PROJECT_OK=1
    else
        PROJECT_OK=0
    fi
fi

if run_check "preflight.bazel" "Preflight" "Bazel availability" "$BAZEL_DISPLAY --version" check_bazel_tool; then
    BAZEL_OK=1
else
    BAZEL_OK=0
fi

if run_check "preflight.rattle" "Preflight" "Rattle toolchain checkout" "inspect Rattle MODULE.bazel and commit" check_rattle_tool; then
    RATTLE_OK=1
else
    RATTLE_OK=0
fi

CORE_BUILD_OK=0
CORE_TEST_OK=0
APP_BUILD_OK=0
APP_TEST_OK=0

if [ "$PROJECT_OK" != "1" ]; then
    record_nonrun "core.build_proof" "LATTICE build" "Core build and AnTT proof check (//core:lattice_core)" "$BAZEL_DISPLAY build //core:lattice_core --override_module=rattle=<RATTLE_MODULE> --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no" "NOT EXECUTED" "prerequisite failed: project structure preflight failed" "No build attempted."
elif [ "$BAZEL_OK" != "1" ] || [ "$RATTLE_OK" != "1" ]; then
    record_nonrun "core.build_proof" "LATTICE build" "Core build and AnTT proof check (//core:lattice_core)" "$BAZEL_DISPLAY build //core:lattice_core --override_module=rattle=<RATTLE_MODULE> --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no" "BLOCKED" "prerequisite unavailable: Bazel and/or Rattle checkout missing" "Install Bazel and provide a Rattle checkout (LATTICE_RATTLE_MODULE or ~/rattle/rattle)."
else
    if run_check "core.build_proof" "LATTICE build" "Core build and AnTT proof check (//core:lattice_core)" "$BAZEL_DISPLAY build //core:lattice_core --override_module=rattle=<RATTLE_MODULE> --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no" run_core_build; then
        CORE_BUILD_OK=1
    fi
fi

if [ "$CORE_BUILD_OK" = "1" ]; then
    if run_check "core.tests" "LATTICE test" "Core Rattle tests (//core:lattice_core_test)" "$BAZEL_DISPLAY test //core:lattice_core_test --test_output=errors --override_module=rattle=<RATTLE_MODULE> --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no$([ "$FRESH" = "1" ] && printf ' --nocache_test_results')" run_core_test; then
        CORE_TEST_OK=1
    fi
else
    record_nonrun "core.tests" "LATTICE test" "Core Rattle tests (//core:lattice_core_test)" "$BAZEL_DISPLAY test //core:lattice_core_test --test_output=errors --override_module=rattle=<RATTLE_MODULE> --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no" "NOT EXECUTED" "core build/proof prerequisite did not pass" "Not attempted."
fi

if [ "$PROJECT_OK" != "1" ]; then
    record_nonrun "app.build" "LATTICE build" "Application binary build (//app:lattice_rattle)" "$BAZEL_DISPLAY build //app:lattice_rattle --override_module=rattle=<RATTLE_MODULE> --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no" "NOT EXECUTED" "prerequisite failed: project structure preflight failed" "No build attempted."
elif [ "$BAZEL_OK" != "1" ] || [ "$RATTLE_OK" != "1" ]; then
    record_nonrun "app.build" "LATTICE build" "Application binary build (//app:lattice_rattle)" "$BAZEL_DISPLAY build //app:lattice_rattle --override_module=rattle=<RATTLE_MODULE> --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no" "BLOCKED" "prerequisite unavailable: Bazel and/or Rattle checkout missing" "Install Bazel and provide a Rattle checkout."
else
    if run_check "app.build" "LATTICE build" "Application binary build (//app:lattice_rattle)" "$BAZEL_DISPLAY build //app:lattice_rattle --override_module=rattle=<RATTLE_MODULE> --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no" run_app_build; then
        APP_BUILD_OK=1
    fi
fi

if [ "$APP_BUILD_OK" = "1" ]; then
    if run_check "app.tests" "LATTICE test" "Rattle application tests (//app:lattice_app_test)" "$BAZEL_DISPLAY test //app:lattice_app_test --test_output=errors --override_module=rattle=<RATTLE_MODULE> --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no$([ "$FRESH" = "1" ] && printf ' --nocache_test_results')" run_app_test; then
        APP_TEST_OK=1
    fi
    run_check "smoke.version" "LATTICE smoke" "Rattle binary version" "<PROJECT_ROOT>/bazel-bin/app/lattice_rattle --version" run_smoke_version || true
    run_check "smoke.doctor" "LATTICE smoke" "Doctor diagnostics (dependencies, storage, certificate)" "<PROJECT_ROOT>/bazel-bin/app/lattice_rattle doctor" run_smoke_doctor || true
    run_check "smoke.demo_verify" "LATTICE smoke" "Bounded demo bundle and manifest verification" "<PROJECT_ROOT>/bazel-bin/app/lattice_rattle demo --out-dir <TMP>/demo_smoke --calibration-iterations 50000 --target-iterations 100000 --sample-gap-ms 0 --tolerance-ppm 1000000 && security verify" run_smoke_demo || true
else
    record_nonrun "app.tests" "LATTICE test" "Rattle application tests (//app:lattice_app_test)" "$BAZEL_DISPLAY test //app:lattice_app_test --test_output=errors --override_module=rattle=<RATTLE_MODULE> --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no" "NOT EXECUTED" "application build prerequisite did not pass" "Not attempted."
    record_nonrun "smoke.version" "LATTICE smoke" "Rattle binary version" "<PROJECT_ROOT>/bazel-bin/app/lattice_rattle --version" "NOT EXECUTED" "application build prerequisite did not pass" "Not attempted."
    record_nonrun "smoke.doctor" "LATTICE smoke" "Doctor diagnostics (dependencies, storage, certificate)" "<PROJECT_ROOT>/bazel-bin/app/lattice_rattle doctor" "NOT EXECUTED" "application build prerequisite did not pass" "Not attempted."
    record_nonrun "smoke.demo_verify" "LATTICE smoke" "Bounded demo bundle and manifest verification" "<PROJECT_ROOT>/bazel-bin/app/lattice_rattle demo ... && security verify" "NOT EXECUTED" "application build prerequisite did not pass" "Not attempted."
fi

if [ "$SOLO_LATTICE" = "1" ]; then
    record_nonrun "upstream.rattle_all" "Upstream Rattle //..." "Full upstream Rattle test suite (//...) in external Rattle checkout" "cd <RATTLE_MODULE> && $BAZEL_DISPLAY test //... --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no --test_output=errors" "SKIPPED" "intentionally skipped: SOLO_LATTICE=1 LATTICE-only mode" "Separate upstream Rattle checkout suite is not part of LATTICE targets; run --full or SOLO_LATTICE=0 to include it."
elif [ "$BAZEL_OK" != "1" ] || [ "$RATTLE_OK" != "1" ]; then
    record_nonrun "upstream.rattle_all" "Upstream Rattle //..." "Full upstream Rattle test suite (//...) in external Rattle checkout" "cd <RATTLE_MODULE> && $BAZEL_DISPLAY test //... --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no --test_output=errors" "BLOCKED" "prerequisite unavailable: Bazel and/or Rattle checkout missing" "Full mode requested but upstream checkout or Bazel is unavailable."
else
    run_check "upstream.rattle_all" "Upstream Rattle //..." "Full upstream Rattle test suite (//...) in external Rattle checkout" "cd <RATTLE_MODULE> && $BAZEL_DISPLAY test //... --jobs=$JOBS --action_env=CCACHE_DISABLE=1 --color=no --test_output=errors$([ "$FRESH" = "1" ] && printf ' --nocache_test_results')" run_upstream_suite || true
fi

# --- Final summary ----------------------------------------------------------
if [ "$COUNT_FAILED" -gt 0 ]; then
    OVERALL_STATUS="FAILED"
    FINAL_EXIT=1
elif [ "$COUNT_BLOCKED" -gt 0 ]; then
    OVERALL_STATUS="BLOCKED"
    FINAL_EXIT=1
elif [ "$COUNT_NOT_EXECUTED" -gt 0 ]; then
    OVERALL_STATUS="BLOCKED"
    FINAL_EXIT=1
else
    OVERALL_STATUS="PASSED"
    FINAL_EXIT=0
fi

{
    printf '\n## Final summary\n\n'
    printf '%s\n' "| Check ID | Category | Status | Exit code | Duration | Cache/fresh / note |"
    printf '%s\n' "|---|---|---|---|---|---|"
    cat "$SUMMARY_TABLE"
    printf '\n'
    printf '%s\n' "- **PASSED:** $COUNT_PASSED"
    printf '%s\n' "- **FAILED:** $COUNT_FAILED"
    printf '%s\n' "- **BLOCKED:** $COUNT_BLOCKED"
    printf '%s\n' "- **SKIPPED:** $COUNT_SKIPPED"
    printf '%s\n' "- **NOT EXECUTED:** $COUNT_NOT_EXECUTED"
    printf '%s\n' "- **Overall status:** $OVERALL_STATUS (exit code $FINAL_EXIT)"
    printf '%s\n' "- **Mode / scope:** $MODE_LABEL; $SCOPE_STATUS"
    printf '%s\n' "- **LATTICE vs upstream distinction:** LATTICE targets (//core:lattice_core, //core:lattice_core_test, //app:lattice_rattle, //app:lattice_app_test, smoke checks) are separate from the upstream Rattle checkout suite (//...), which is only attempted in full mode and reported independently above."
    printf '%s\n' ""
    printf '%s\n' "## Trust notes"
    printf '%s\n' ""
    printf '%s\n' "- PROVED applies only to the enumerated \`lattice_core\` Rattle/AnTT contracts when the verification certificate matches the current core source; no whole-program proof is claimed."
    printf '%s\n' "- Bazel cache may reuse build/test actions unless fresh mode was requested; each check records whether cached/fresh evidence was observed."
    printf '%s\n' "- Paths in this report are sanitized (<PROJECT_ROOT>, <RATTLE_MODULE>, <HOME>); no secrets, tokens, hostnames, MAC addresses, UUIDs or serial numbers are deliberately included."
    printf '%s\n' "- Historical sealed bundles under reports/ are never modified by this test engine."
} >> "$REPORT_FILE"

printf '\n'
printf 'Summary: PASSED=%s FAILED=%s BLOCKED=%s SKIPPED=%s NOT EXECUTED=%s\n' \
    "$COUNT_PASSED" "$COUNT_FAILED" "$COUNT_BLOCKED" "$COUNT_SKIPPED" "$COUNT_NOT_EXECUTED"
printf 'Overall status: %s (exit code %s)\n' "$OVERALL_STATUS" "$FINAL_EXIT"
printf 'Report: %s\n' "$REPORT_FILE"

# Preserve a copy in XDG state logs when the report was written on Desktop, so
# diagnostics survive Desktop cleanups; never delete prior reports/logs.
STATE_REPORT_DIR="${XDG_STATE_HOME:-$HOME_DIR/.local/state}/lattice/logs/test-reports"
if mkdir -p "$STATE_REPORT_DIR" 2>/dev/null; then
    cp -p "$REPORT_FILE" "$STATE_REPORT_DIR/$(basename -- "$REPORT_FILE")" 2>/dev/null || true
fi

exit "$FINAL_EXIT"
