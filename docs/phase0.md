# Phase 0: Diagnosis (2026-12-07)

## Setup
| | |
|---|---|
| OS | Windows 11 Pro 10.0.26300 |
| Terminal | Windows Terminal (herdr client is a WT tab) |
| herdr | 0.8.0-preview.2026-08-04 (docs online describe 0.9.5) |
| Claude Code | 2.1.332 |
| Local or remote | local, so the v1 scope stands |

## What blocks the paste key
- **Nothing in herdr.** `herdr pane send-keys <pane> alt+v` into a Claude Code pane produced `[Image #1]`, and Claude read the test image correctly ("HERDR CLIP 42").
- On Windows, Claude Code's image paste key is **Alt+V**. Ctrl+V sent to the pane does nothing.
- If you press Ctrl+V in Windows Terminal, the terminal treats it as its own text paste. With only an image on the clipboard, nothing happens. That is the "paste doesn't work" symptom.
- Earlier transcripts on the test machine already contain `[Image #N]` pastes from herdr worktrees, so Alt+V has worked inside herdr before.
- `remote_image_paste` (default ctrl+v) is only active under `herdr --remote`, so it does not interfere locally.

**Decision: Path B.** The action checks that the clipboard holds an image, saves a copy, then runs `herdr pane send-keys <focused_pane_id> alt+v`.

## Where pasted images live
> **Correction (Phase 5):** the first version of this note said pasted images were not on disk. That was wrong: the Phase 0 search covered only `~/.claude`, and the search of the temp folder timed out.

- **At paste time**, Claude Code writes `<temp>/claude/<project-hash>/<session-id>/images/<N>.png`, where `N` is the chip number. On Windows, `<temp>` is `%LOCALAPPDATA%\Temp`.
- **On submit**, the image is also written inline as base64 in `~/.claude/projects/<cwd-slug>/<session>.jsonl` (`imagePasteIds:[n]`).
- When Claude Code thinks the terminal supports hyperlinks, the chip is an OSC 8 `file://` link to that PNG. Inside herdr, `TERM_PROGRAM` is empty, so this needs `FORCE_HYPERLINK=1`.
- herdr exposes no Claude session id per pane, so a key press can't locate `<session-id>`. A Ctrl-click hands over the path directly.
- Known upstream caveat: anthropics/claude-code#113297. Two processes on one session can overwrite `<N>.png`.

**Decision (unchanged):** the paste action keeps its own PNG copy at `$HERDR_PLUGIN_STATE_DIR/<pane>/<timestamp>-n<N>.png` for the keyboard preview. The Ctrl-click preview reads Claude Code's file.

## What the plugin API allows (checked against 0.8.0, not just the docs)
- The manifest `herdr-plugin.toml` takes `id, name, version, min_herdr_version, platforms`, plus `[[actions]]` and `[[panes]]`. `herdr plugin link <dir>` works.
- Actions run as an argv list (no shell) with the plugin directory as cwd. Their environment includes `HERDR_BIN_PATH`, `HERDR_PLUGIN_STATE_DIR`, `HERDR_PLUGIN_CONFIG_DIR`, `HERDR_PANE_ID` and `HERDR_PLUGIN_CONTEXT_JSON`. The context JSON contains `focused_pane_id`, `focused_pane_agent` (e.g. `"claude"`) and `focused_pane_cwd`.
- Sending keys: `herdr pane send-keys` and `send-text` work, as tested above.
- Popups: `[[panes]] placement="popup"` with width/height. Opened with `herdr plugin pane open --plugin <id> --entrypoint <id>`. Works.
- Keybinding: `[[keys.command]] type="plugin_action" command="<plugin.id>.<action>"` in `%APPDATA%\herdr\config.toml`. The binary recognises `plugin_action`; the key itself is not yet tested.
- Toasts: `herdr notification show <title> --body ...`. **Your config has toasts off**: it returned `shown:false, reason:"disabled"`. `install` must add `[ui.toast] delivery = "herdr"`, or the plugin needs a fallback.
- Ctrl-click link handlers (`[[link_handlers]]`) exist in the docs. Possible v2 path for clicking the chip.

## Still open (needs a human at the keyboard)
1. Physical **Alt+V** in a herdr Claude pane: does herdr's client pass it through? send-keys skips the client's key handling.
2. Ctrl/Shift+Click on `[Image #N]`, inside and outside herdr.
3. ~~Phase 2 rendering~~ Resolved in Phase 2: herdr takes kitty graphics output but draws nothing in Windows Terminal. The herdr binary has no sixel support, and chafa isn't installed. 24-bit colour does get through, so the preview uses half-block cells, and `o` opens the full image in the Windows viewer.
4. Alt+V (resolved): works when pressed in herdr.
