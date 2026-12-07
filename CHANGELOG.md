# Changelog

## 0.1.0 (2026-12-07)

First release. Windows only.

- **Alt+V** attaches the clipboard image to the focused Claude Code pane as `[Image #N]`. In other panes the key passes through unchanged.
- **Alt+Shift+V** previews the newest pasted image in a popup, drawn with half-block characters. Select a `[Image #N]` chip first to preview that image instead. **o** opens it in the Windows viewer.
- Toasts for every failure: no image on the clipboard, nothing to preview, a chip number with no saved copy.
- Saved copies older than `keep_days` (default 7) are deleted on the next paste.
- `herdr plugin install` binds the keys itself. `install.ps1 -Uninstall` removes them. Custom keys survive updates.
