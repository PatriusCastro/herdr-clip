# Changelog

## 0.2.0 (2026-12-07)

- **macOS + Ghostty.** Ctrl+V attaches, Ctrl+B then I previews. The preview is drawn with the kitty graphics protocol, so it's sharp. Uses only built-in macOS tools. `install.sh` mirrors `install.ps1`.
- **Ctrl-click a chip to preview it** (herdr 0.9.0+, `FORCE_HYPERLINK=1` for Claude Code). This works for sent chips and for images attached without herdr-clip, because it reads Claude Code's own copy.
- Docs: corrected the Phase 0 note. Claude Code does write pasted images to disk at paste time.

## 0.1.0 (2026-12-07)

First release. Windows only.

- **Alt+V** attaches the clipboard image to the focused Claude Code pane as `[Image #N]`. In other panes the key passes through unchanged.
- **Alt+Shift+V** previews the newest pasted image in a popup, drawn with half-block characters. Select a `[Image #N]` chip first to preview that image instead. **o** opens it in the Windows viewer.
- Toasts for every failure: no image on the clipboard, nothing to preview, a chip number with no saved copy.
- Saved copies older than `keep_days` (default 7) are deleted on the next paste.
- `herdr plugin install` binds the keys itself. `install.ps1 -Uninstall` removes them. Custom keys survive updates.
