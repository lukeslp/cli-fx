#!/usr/bin/env bash
# ============================================================================
# ascii.sh — ASCII Art Rendering
# Purpose: Display and animate multi-line ASCII art
# Depends: core.sh, style.sh, terminal.sh
# ============================================================================

[[ -n "${_CLIFX_ASCII_LOADED:-}" ]] && return 0
_CLIFX_ASCII_LOADED=1

# --- Render ASCII art ---
# Usage: render_art "art_text" [color] [center]
# Or:    render_art < file.txt
render_art() {
    local color="${2:-}"
    local do_center="${3:-false}"

    local -a lines=()
    if [[ $# -ge 1 && -n "$1" ]]; then
        while IFS= read -r line; do
            lines+=("$line")
        done <<< "$1"
    else
        while IFS= read -r line || [[ -n "$line" ]]; do
            lines+=("$line")
        done
    fi

    [[ -n "$color" ]] && printf '%b' "$color"

    for line in "${lines[@]}"; do
        if [[ "$do_center" == "true" ]]; then
            local col
            col=$(center_col "$line")
            printf "%*s%s\n" "$col" "" "$line"
        else
            printf "%s\n" "$line"
        fi
    done

    [[ -n "$color" ]] && printf '%b' "$RESET"
    return 0
}

# --- Render ASCII art with line-by-line reveal ---
# Usage: render_art_animated "art_text" [speed_ms] [color] [center]
render_art_animated() {
    local art="$1"
    local speed=${2:-100}
    local color="${3:-}"
    local do_center="${4:-false}"

    local -a lines=()
    while IFS= read -r line; do
        lines+=("$line")
    done <<< "$art"

    [[ -n "$color" ]] && printf '%b' "$color"

    for line in "${lines[@]}"; do
        if [[ "$do_center" == "true" ]]; then
            local col
            col=$(center_col "$line")
            printf "%*s%s\n" "$col" "" "$line"
        else
            printf "%s\n" "$line"
        fi
        sleep_ms "$speed"
    done

    [[ -n "$color" ]] && printf '%b' "$RESET"
    return 0
}

# --- Assemble fragments ---
# Combine fragment files from a directory into composite output
# Usage: assemble_fragments <dir> [color]
assemble_fragments() {
    local dir="$1"
    local color="${2:-}"

    if [[ ! -d "$dir" ]]; then
        echo "Fragment directory not found: $dir" >&2
        return 1
    fi

    local combined=""
    local f
    for f in "$dir"/*; do
        [[ -f "$f" ]] || continue
        if [[ -n "$combined" ]]; then
            combined+=$'\n'
        fi
        combined+="$(cat "$f")"
    done

    render_art "$combined" "$color"
}

# --- Strip ANSI escape sequences for measurement ---
# The sed script holds a literal ESC, which every sed understands
# (\x1b is a GNU extension).
_CLIFX_SED_STRIP_ANSI=$'s/\033\\[[0-9;]*m//g'
_strip_ansi() {
    printf '%s' "$1" | sed "$_CLIFX_SED_STRIP_ANSI"
}

# --- Crop a frame to fit terminal viewport ---
# Centers content and clips to viewport dimensions.
# Viewport = min(TERM_ROWS, CLIFX_MAX_HEIGHT) x min(TERM_COLS, CLIFX_MAX_WIDTH)
# ANSI color codes (e.g. from gif2term) are preserved when cropping text.
# Usage: _crop_frame "frame_text"
# Output: cropped text via stdout
_crop_frame() {
    _crop_frame_into "$1"
    printf '%s' "$_CLIFX_CROPPED"
}

# Same as _crop_frame, but stores the result in _CLIFX_CROPPED instead of
# printing it (no subshell per frame). An optional second argument is
# appended to every line; play_frames passes "erase to end of line" so a
# frame can be drawn over the previous one without clearing the screen.
_crop_frame_into() {
    local frame="$1"
    local eol="${2:-}"
    local -a lines=()
    local line
    while IFS= read -r line; do
        lines+=("$line")
    done <<< "$frame"

    local frame_h=${#lines[@]}

    # Detect ANSI content — if present, measure visible width only
    # (one sed per frame rather than one per line)
    local max_w=0 len
    if [[ "$frame" == *$'\033['* ]]; then
        while IFS= read -r line; do
            len=${#line}
            (( len > max_w )) && max_w=$len
        done < <(printf '%s\n' "$frame" | sed "$_CLIFX_SED_STRIP_ANSI")
    elif (( frame_h > 0 )); then
        for line in "${lines[@]}"; do
            len=${#line}
            (( len > max_w )) && max_w=$len
        done
    fi

    # Viewport: use explicit max if set, clamped to terminal size
    local vp_cols=$TERM_COLS
    local vp_rows=$TERM_ROWS
    if [[ -n "${CLIFX_MAX_WIDTH:-}" ]] && (( CLIFX_MAX_WIDTH > 0 && CLIFX_MAX_WIDTH < vp_cols )); then
        vp_cols=$CLIFX_MAX_WIDTH
    fi
    if [[ -n "${CLIFX_MAX_HEIGHT:-}" ]] && (( CLIFX_MAX_HEIGHT > 0 && CLIFX_MAX_HEIGHT < vp_rows )); then
        vp_rows=$CLIFX_MAX_HEIGHT
    fi

    # Compute vertical crop range (center the frame in viewport)
    local avail_rows=$((vp_rows - 1))  # leave 1 row for safety
    local y_start=0 y_count=$frame_h
    if (( frame_h > avail_rows )); then
        y_start=$(( (frame_h - avail_rows) / 2 ))
        y_count=$avail_rows
    fi

    # Center wide frames in the viewport. Keep terminal centering for narrow
    # frames as far as the viewport allows.
    local x_start=0 pad=0
    if (( max_w > vp_cols )); then
        x_start=$(( (max_w - vp_cols) / 2 ))
    elif (( max_w < TERM_COLS )); then
        pad=$(( (TERM_COLS - max_w) / 2 ))
        (( pad > vp_cols - max_w )) && pad=$((vp_cols - max_w))
    fi

    local padstr=""
    (( pad > 0 )) && printf -v padstr '%*s' "$pad" ''

    local output="" i
    local sgr=$'\033\\[[0-9;]*m' part esc cropped skip remaining
    for (( i=y_start; i < y_start + y_count && i < frame_h; i++ )); do
        line="${lines[$i]}"
        if (( max_w > vp_cols )); then
            if [[ "$line" == *$'\033['* ]]; then
                # Slice only printable spans, keeping color changes and resets.
                cropped=""
                skip=$x_start
                remaining=$vp_cols
                while [[ "$line" =~ $sgr ]]; do
                    esc=${BASH_REMATCH[0]}
                    part=${line%%"$esc"*}
                    line=${line#*"$esc"}
                    len=${#part}
                    if (( skip >= len )); then
                        skip=$((skip - len))
                    else
                        part=${part:skip:remaining}
                        cropped+="$part"
                        remaining=$((remaining - ${#part}))
                        skip=0
                    fi
                    cropped+="$esc"
                done
                line="$cropped${line:skip:remaining}"
            else
                line="${line:x_start:vp_cols}"
            fi
        fi
        # Separate by position, not by "output is non-empty": blank leading
        # lines used to be dropped, shifting the frame up.
        (( i > y_start )) && output+=$'\n'
        output+="$padstr$line$eol"
    done
    _CLIFX_CROPPED=$output
}

# --- Play frame animation ---
# Play a text file containing frames delimited by "--- Frame N ---"
# Usage: play_frames <file> [fps] [loops] [color]
#   file:  Path to animation file (--- Frame N --- delimited)
#   fps:   Frames per second (default: 12)
#   loops: Number of loops, 0=infinite (default: 1)
#   color: Optional color escape code
play_frames() {
    local file="$1"
    local fps=${2:-12}
    local loops=${3:-1}
    local color="${4:-}"

    if [[ ! -f "$file" ]]; then
        echo "Animation file not found: $file" >&2
        return 1
    fi

    local delay_ms=$((1000 / fps))

    # Parse frames: split on "--- Frame" delimiter lines
    local -a frames=()
    local current_frame=""
    local in_frame=0
    local has_rows=0

    while IFS= read -r line || [[ -n "$line" ]]; do
        if [[ "$line" =~ ^---\ Frame\ [0-9]+\ ---$ ]]; then
            if [[ $in_frame -eq 1 && $has_rows -eq 1 ]]; then
                frames+=("$current_frame")
            fi
            current_frame=""
            has_rows=0
            in_frame=1
            continue
        fi
        if [[ $in_frame -eq 1 ]]; then
            if [[ $has_rows -eq 1 ]]; then
                current_frame+=$'\n'"$line"
            else
                current_frame="$line"
            fi
            has_rows=1
        fi
    done < "$file"
    # Capture last frame
    [[ $in_frame -eq 1 && $has_rows -eq 1 ]] && frames+=("$current_frame")

    local num_frames=${#frames[@]}
    if [[ $num_frames -eq 0 ]]; then
        echo "No frames found in: $file" >&2
        return 1
    fi

    # Refresh terminal size for viewport cropping
    get_terminal_size 2>/dev/null || true

    hide_cursor

    # Clear once, then draw each frame over the last one: home the cursor,
    # erase to end of each line, erase below the frame. Clearing the whole
    # screen before every frame made the animation flicker.
    # Cropped frames are cached, so later loops skip the cropping work.
    local -a rendered=()
    local erase_eol=$'\033[K'
    printf '\033[2J'

    local loop_count=0 f
    while true; do
        for ((f=0; f<num_frames; f++)); do
            if [[ -z "${rendered[f]+set}" ]]; then
                _crop_frame_into "${frames[f]}" "$erase_eol"
                rendered[f]=$_CLIFX_CROPPED
            fi
            printf '\033[H'
            [[ -n "$color" ]] && printf '%b' "$color"
            printf '%s' "${rendered[f]}"
            [[ -n "$color" ]] && printf '%b' "$RESET"
            printf '\033[J'
            sleep_ms "$delay_ms"
        done

        loop_count=$((loop_count + 1))
        if [[ $loops -gt 0 && $loop_count -ge $loops ]]; then
            break
        fi
    done

    show_cursor
}
