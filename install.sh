#!/bin/bash
# Install (or --uninstall) herdr-clip on macOS: links the plugin and adds its keys to herdr's config.toml.
# Usage: bash install.sh [--uninstall] [--key ctrl+v] [--preview-key prefix+i]
# --no-link is for the manifest's [[build]] step, where `herdr plugin install` registers the plugin itself.
set -eu
uninstall=0; nolink=0; key=""; pkey=""
while [ $# -gt 0 ]; do
    case "$1" in
        --uninstall) uninstall=1 ;;
        --no-link) nolink=1 ;;
        --key) key=$2; shift ;;
        --preview-key) pkey=$2; shift ;;
        *) echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

missing=0
if [ "$(uname -s)" != Darwin ]; then
    echo 'MISSING  macOS: install.sh is for macOS. On Windows run install.ps1.'; missing=1
fi
if ! command -v herdr >/dev/null 2>&1; then
    echo 'MISSING  herdr: not on PATH. Install it from https://herdr.dev, then open a new terminal.'; missing=1
else
    ver=$(herdr --version | sed -E 's/^herdr[[:space:]]+([0-9]+\.[0-9]+\.[0-9]+).*/\1/')
    if ! awk -v v="$ver" 'BEGIN { split(v, a, "."); exit !(a[1] > 0 || a[2] >= 8) }'; then
        echo "MISSING  herdr 0.8.0 or newer: you have $ver. Run: herdr update"; missing=1
    fi
fi
[ $missing = 0 ] || exit 1
if [ $uninstall = 0 ] && ! command -v claude >/dev/null 2>&1; then
    echo 'WARNING  Claude Code (claude) is not on PATH. Ctrl+V passes through unchanged until it runs in a pane.'
fi

cfg=${HERDR_CONFIG_PATH:-$(herdr --help | sed -n 's/^Config: *//p')}
cfg=${cfg:-$HOME/.config/herdr/config.toml}
mkdir -p "$(dirname "$cfg")"; touch "$cfg"

# Keep keys chosen at an earlier install, so re-runs (and `herdr plugin update`) don't reset them.
bound_key() { awk -v cmd="command = \"herdr-clip.$1\"" '/^key = /{k=$3} $0 == cmd {gsub(/"/, "", k); print k; exit}' "$cfg"; }
key=${key:-$(bound_key mac-paste)};     key=${key:-ctrl+v}
pkey=${pkey:-$(bound_key mac-preview)}; pkey=${pkey:-prefix+i}

old=$(cat "$cfg")
base=$(awk '/^# >>> herdr-clip >>>$/ {s=1} !s {print} /^# <<< herdr-clip <<<$/ {s=0}' "$cfg")
if [ $uninstall = 1 ]; then
    new=$base
else
    block="# >>> herdr-clip >>>
[[keys.command]]
key = \"$key\"
type = \"plugin_action\"
command = \"herdr-clip.mac-paste\"
description = \"paste clipboard image\"

[[keys.command]]
key = \"$pkey\"
type = \"plugin_action\"
command = \"herdr-clip.mac-preview\"
description = \"preview last pasted image\""
    # Toasts are how the plugin reports failures; turn them on unless the user already configured them.
    if ! printf '%s\n' "$base" | grep -qE '^[[:space:]]*\[ui\.toast\]'; then
        block="$block

[ui.toast]
delivery = \"herdr\""
    fi
    new="$base

$block
# <<< herdr-clip <<<"
fi

if [ "$new" != "$old" ]; then
    bak="$cfg.$(date +%Y%m%d%H%M%S).bak"
    cp "$cfg" "$bak"; echo "Backed up config to $bak"
    printf '%s\n' "$new" > "$cfg"
    if [ $uninstall = 1 ]; then echo "Removed the herdr-clip block from $cfg"
    else echo "Wrote to $cfg:"; printf '%s\n# <<< herdr-clip <<<\n' "$block" | sed 's/^/  /'; fi
else
    echo "No config change needed in $cfg"
fi

plugins=$(herdr plugin list)
here=$(cd "$(dirname "$0")" && pwd)
if [ $uninstall = 1 ]; then
    if printf '%s\n' "$plugins" | grep -qE '^- herdr-clip .*\[local:'; then
        herdr plugin unlink herdr-clip >/dev/null; echo 'Unlinked plugin herdr-clip'
    elif printf '%s\n' "$plugins" | grep -qE '^- herdr-clip '; then
        echo 'Now run: herdr plugin uninstall herdr-clip'
    fi
elif [ $nolink = 0 ] && ! printf '%s\n' "$plugins" | grep -qE '^- herdr-clip '; then
    herdr plugin link "$here" >/dev/null || { echo 'herdr plugin link failed.' >&2; exit 1; }
    echo "Linked plugin herdr-clip from $here"
fi

herdr server reload-config >/dev/null || { echo 'herdr rejected the config. Restore the backup or run with --uninstall.' >&2; exit 1; }
echo 'Reloaded herdr config.'
