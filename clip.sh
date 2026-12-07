#!/bin/bash
# herdr-clip for macOS: clip.sh paste | preview | view
# Uses only tools that ship with macOS: osascript, sips, plutil, base64, perl.
set -u
herdr="${HERDR_BIN_PATH:-herdr}"

toast() {
    echo "$1" >&2  # also kept in `herdr plugin log list`
    "$herdr" notification show herdr-clip --body "$1" >/dev/null 2>&1
}

# field NAME: a string field from HERDR_PLUGIN_CONTEXT_JSON (empty when missing or null).
field() {
    local f; f=$(mktemp)
    printf '%s' "${HERDR_PLUGIN_CONTEXT_JSON:-{\}}" > "$f"
    plutil -extract "$1" raw -o - "$f" 2>/dev/null
    rm -f "$f"
}

pane=$(field focused_pane_id)
dir="${HERDR_PLUGIN_STATE_DIR:-}/$(printf '%s' "$pane" | tr -c 'A-Za-z0-9_-' '_')"

chips() {
    "$herdr" pane read "$pane" --source visible 2>/dev/null | grep -oE '\[Image #[0-9]+\]' | grep -oE '[0-9]+' | sort
}

# save_clipboard CLASS PATH: write the clipboard as an AppleScript data class (PNGf, TIFF) to PATH.
save_clipboard() {
    osascript -e 'on run argv' \
        -e 'set f to open for access (POSIX file (item 1 of argv)) with write permission' \
        -e 'try' -e "write (the clipboard as «class $1») to f" \
        -e 'on error e' -e 'close access f' -e 'error e' -e 'end try' \
        -e 'close access f' -e 'end run' "$2" >/dev/null 2>&1 && [ -s "$2" ]
}

cleanup() {
    local cfg="${HERDR_PLUGIN_CONFIG_DIR:-}/config.json" keep=7
    if [ -f "$cfg" ]; then
        if ! plutil -lint "$cfg" >/dev/null 2>&1; then
            toast "Image pasted, but cache cleanup failed: $cfg is not valid JSON."; return
        fi
        keep=$(plutil -extract keep_days raw -o - "$cfg" 2>/dev/null || echo 7)
        case "$keep" in ''|*[!0-9]*) toast "Image pasted, but keep_days in $cfg is not a whole number."; return ;; esac
    fi
    [ "$keep" -gt 0 ] || return
    find "$HERDR_PLUGIN_STATE_DIR" -type f -name '*.png' -mtime +"${keep}d" -delete 2>/dev/null
    # Pane IDs are never reused, so an emptied pane folder is dead.
    find "$HERDR_PLUGIN_STATE_DIR" -mindepth 1 -type d -empty -delete 2>/dev/null
}

paste() {
    [ -n "$pane" ] || { toast 'No focused pane to paste into.'; exit 1; }
    # The herdr key shadows Ctrl+V in every pane, so pass it through unchanged outside Claude Code.
    if [ "$(field focused_pane_agent)" != claude ]; then "$herdr" pane send-keys "$pane" ctrl+v >/dev/null; exit 0; fi

    case "$(osascript -e 'clipboard info' 2>/dev/null)" in
        *PNGf*|*TIFF*) ;;
        *) toast 'Clipboard has no image. Copy an image first.'; exit 1 ;;
    esac

    # Keep our own copy for preview, saved before the key so we never race Claude Code for the clipboard.
    mkdir -p "$dir"
    local ts tmp before num="" i
    ts="$(date +%Y%m%d-%H%M%S)-$$"
    tmp="$dir/$ts.png"
    if ! save_clipboard PNGf "$tmp"; then
        # Some apps only put TIFF on the clipboard.
        save_clipboard TIFF "$tmp.tiff" && sips -s format png "$tmp.tiff" --out "$tmp" >/dev/null 2>&1
        rm -f "$tmp.tiff"
        [ -s "$tmp" ] || { rm -f "$tmp"; toast 'Could not read the clipboard image.'; exit 1; }
    fi

    before=$(chips)
    if ! "$herdr" pane send-keys "$pane" ctrl+v >/dev/null; then
        rm -f "$tmp"; toast "Could not send Ctrl+V to pane $pane."; exit 1
    fi

    # Learn the new chip's number so preview can find "[Image #N]" later. Claude Code restarts
    # numbering per session, so the number has to come from the screen, not from a counter.
    for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
        sleep 0.1
        num=$(comm -13 <(printf '%s\n' "$before") <(chips) | head -1)
        [ -n "$num" ] && break
    done
    [ -n "$num" ] && mv "$tmp" "$dir/$ts-n$num.png"
    cleanup
}

preview() {
    local file num
    if [ -n "${HERDR_PLUGIN_CLICKED_URL:-}" ]; then
        # Ctrl-clicked [Image #N] chip: open Claude Code's own copy of the image.
        file=${HERDR_PLUGIN_CLICKED_URL#file://}
        file=$(printf '%s' "${file#localhost}" | perl -pe 's/%([0-9A-Fa-f]{2})/chr hex $1/ge')
    else
        # A selected "[Image #N]" chip picks that image (newest paste with that number); otherwise the newest image.
        num=$(field selected_text | grep -oE 'Image #[0-9]+' | head -1 | grep -oE '[0-9]+')
        if [ -n "$num" ]; then
            file=$(ls "$dir"/*-n"$num".png 2>/dev/null | sort | tail -1)
            [ -n "$file" ] || { toast "Image #$num was not pasted with herdr-clip in this pane."; exit 1; }
        else
            file=$(ls "$dir"/*.png 2>/dev/null | sort | tail -1)
            [ -n "$file" ] || { toast 'No image pasted in this pane yet. Paste one with Ctrl+V first.'; exit 1; }
        fi
    fi
    [ -f "$file" ] || { toast "Image file not found: $file"; exit 1; }
    "$herdr" plugin pane open --plugin herdr-clip --entrypoint mac-view --env "HERDR_CLIP_FILE=$file" >/dev/null ||
        { toast 'Could not open the preview popup.'; exit 1; }
}

# Popup body: draw the image with the kitty graphics protocol (Ghostty, kitty, WezTerm).
view() {
    local file="$HERDR_CLIP_FILE" cols rows w h c r first=1 prev="" line k
    cols=$(tput cols); rows=$(( $(tput lines) - 2 ))
    w=$(sips -g pixelWidth "$file" | awk '/pixelWidth/ {print $2}')
    h=$(sips -g pixelHeight "$file" | awk '/pixelHeight/ {print $2}')
    # Fit inside the popup; terminal cells are about twice as tall as wide.
    c=$cols; r=$(( c * h / w / 2 ))
    if [ "$r" -gt "$rows" ]; then r=$rows; c=$(( r * 2 * w / h )); fi
    [ "$c" -ge 1 ] || c=1; [ "$r" -ge 1 ] || r=1
    printf '%*s' $(( (cols - c) / 2 )) ''

    emit() {  # emit CHUNK MORE
        if [ $first = 1 ]; then printf '\033_Ga=T,f=100,q=2,c=%d,r=%d,m=%d;%s\033\\' "$c" "$r" "$2" "$1"; first=0
        else printf '\033_Gm=%d;%s\033\\' "$2" "$1"; fi
    }
    while IFS= read -r line; do
        [ -n "$prev" ] && emit "$prev" 1
        prev=$line
    done < <(base64 -b 4096 -i "$file")
    emit "$prev" 0

    printf '\033[%d;1H\033[2m%sx%s  %s   o: open in Preview   any other key: close\033[0m' \
        $(( rows + 2 )) "$w" "$h" "$(basename "$file")"
    IFS= read -rsn1 k
    [ "$k" = o ] && open "$file"
}

case "${1:-}" in
    paste) paste ;;
    preview) preview ;;
    view) view ;;
    *) echo "usage: clip.sh paste|preview|view" >&2; exit 2 ;;
esac
