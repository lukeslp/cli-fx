#!/usr/bin/env bash
# ============================================================================
# core.sh — Bootstrap & Constants
# Purpose: Foundation for all clifx lib files. Source this first.
# Usage: source "path/to/lib/core.sh"
# ============================================================================

# Guard against double-sourcing
[[ -n "${_CLIFX_CORE_LOADED:-}" ]] && return 0
_CLIFX_CORE_LOADED=1

# --- LIB_DIR detection ---
# Find the lib directory relative to wherever this file is sourced from
if [[ -n "${BASH_SOURCE[0]:-}" ]]; then
    _CLIFX_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
else
    _CLIFX_LIB_DIR="${_CLIFX_LIB_DIR:-$(pwd)/lib}"
fi
readonly CLIFX_LIB_DIR="$_CLIFX_LIB_DIR"
readonly CLIFX_ROOT_DIR="$(dirname "$CLIFX_LIB_DIR")"

# --- Terminal dimensions ---
# Order: exported COLUMNS/LINES, then the controlling terminal, then tput,
# then 80x24. `$(tput cols 2>/dev/null)` alone always gave 80x24: inside a
# command substitution tput finds the terminal through stderr, and the
# redirect took that away, so effects never filled a larger window.
_clifx_refresh_dimensions() {
    local size="" num='^[0-9]+$' pair='^[0-9]+ [0-9]+$'
    if [[ "${COLUMNS:-}" =~ $num && "${LINES:-}" =~ $num ]]; then
        TERM_COLS=$COLUMNS
        TERM_ROWS=$LINES
    elif size=$( { stty size </dev/tty; } 2>/dev/null ) && [[ "$size" =~ $pair && "$size" != "0 0" ]]; then
        TERM_ROWS=${size% *}
        TERM_COLS=${size#* }
    else
        TERM_COLS=$(tput cols 2>/dev/null || echo 80)
        TERM_ROWS=$(tput lines 2>/dev/null || echo 24)
    fi
}
_clifx_refresh_dimensions

# --- Dimension constants ---
readonly MIN_WIDTH=40
readonly MAX_WIDTH=120
readonly STANDARD_WIDTH=80

# CONTENT_WIDTH: dynamically computed as min(TERM_COLS, MAX_WIDTH)
_clifx_compute_content_width() {
    if [ "$TERM_COLS" -le "$MAX_WIDTH" ]; then
        CONTENT_WIDTH=$TERM_COLS
    else
        CONTENT_WIDTH=$MAX_WIDTH
    fi
}
_clifx_compute_content_width

# --- Cross-platform millisecond sleep ---
# Honors CLIFX_SPEED_MULT env var (percentage: 50=2x faster, 200=2x slower)
# GNU, BSD/macOS and busybox `sleep` all accept fractional seconds, and one
# `sleep` process costs far less than starting a Python interpreter per call.
sleep_ms() {
    local ms=$1
    if [[ -n "${CLIFX_SPEED_MULT:-}" ]] && [[ "$CLIFX_SPEED_MULT" -ne 100 ]]; then
        ms=$(( ms * CLIFX_SPEED_MULT / 100 ))
        [[ "$ms" -lt 1 ]] && ms=1
    fi
    [[ "$ms" -lt 0 ]] && ms=0
    local secs
    printf -v secs '%d.%03d' $(( ms / 1000 )) $(( ms % 1000 ))
    sleep "$secs"
}

# --- Case conversion ---
# ${var,,} and ${var^^} need bash 4; macOS still ships bash 3.2.
to_lower() {
    if (( BASH_VERSINFO[0] >= 4 )); then
        printf '%s' "${1,,}"
    else
        printf '%s' "$1" | tr '[:upper:]' '[:lower:]'
    fi
}
to_upper() {
    if (( BASH_VERSINFO[0] >= 4 )); then
        printf '%s' "${1^^}"
    else
        printf '%s' "$1" | tr '[:lower:]' '[:upper:]'
    fi
}

# --- Source other lib files ---
# Usage: source_lib style terminal text
source_lib() {
    local mod
    for mod in "$@"; do
        local path="$CLIFX_LIB_DIR/${mod}.sh"
        if [[ -f "$path" ]]; then
            # shellcheck disable=SC1090
            source "$path"
        else
            echo "clifx: lib module not found: $mod ($path)" >&2
            return 1
        fi
    done
}

# --- Source theme files ---
# Usage: source_theme default
source_theme() {
    local mod
    for mod in "$@"; do
        local path="$CLIFX_ROOT_DIR/theme/${mod}.sh"
        if [[ -f "$path" ]]; then
            # shellcheck disable=SC1090
            source "$path"
        else
            echo "clifx: theme not found: $mod ($path)" >&2
            return 1
        fi
    done
}

# --- Random number utility ---
random_int() {
    local min=$1 max=$2
    echo $(( RANDOM % (max - min + 1) + min ))
}

# --- Random choice from array ---
# Usage: random_choice "${array[@]}"
random_choice() {
    local arr=("$@")
    printf '%s\n' "${arr[$((RANDOM % ${#arr[@]}))]}"
}
