# herdr-clip

Paste a clipboard image into a Claude Code pane in [herdr](https://herdr.dev) as a real `[Image #N]` attachment, and preview it without leaving the terminal.

| Key | What it does |
|---|---|
| **Alt+V** | Attaches the clipboard image to the focused Claude Code pane. In other panes, Alt+V passes through unchanged. |
| **Alt+Shift+V** | Opens a popup preview of the newest image you pasted in this pane. |
| Select `[Image #2]`, then **Alt+Shift+V** | Previews that specific image. |
| In the preview: **o** | Opens the full-resolution image in the Windows image viewer. Any other key closes the popup. |

The preview is drawn with coloured half-block characters, so it is low resolution. Small text stays unreadable; press **o** to see it sharp.

## Requirements

- Windows 10 or 11, with Windows PowerShell 5.1 (built in)
- herdr 0.8.0 or newer
- Claude Code running inside a herdr pane

## Install

```powershell
herdr plugin install PatriusCastro/herdr-clip
```

herdr shows the build command it is about to run (`install.ps1 -NoLink`). After you confirm, that script:

1. checks the requirements above and stops with a `MISSING` line for each one that isn't met;
2. backs up `%APPDATA%\herdr\config.toml` next to itself (`config.toml.<timestamp>.bak`);
3. adds a block marked `# >>> herdr-clip >>>`, which binds the two keys and turns on herdr's in-app toasts (only if you haven't configured toasts yourself), so failures are reported;
4. reloads herdr's config.

Updating with `herdr plugin update herdr-clip` runs the same script again and keeps your keys.

**Other keys:** run the script from the plugin folder (`herdr plugin list` shows the path):

```powershell
powershell -ExecutionPolicy Bypass -File <plugin folder>\install.ps1 -Key alt+p -PreviewKey prefix+i
```

**From a clone** (for working on the plugin itself): run `powershell -ExecutionPolicy Bypass -File install.ps1` in the clone. It links the folder instead of installing from GitHub.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File <plugin folder>\install.ps1 -Uninstall
herdr plugin uninstall herdr-clip
```

The first command removes the marked block and reloads herdr; the second removes the plugin. Backup files stay where they are. If you installed from a clone, the first command also unlinks it, and you can skip the second.

## Configuration

`%APPDATA%\herdr\plugins\config\herdr-clip\config.json` (optional):

```json
{ "keep_days": 7 }
```

Saved copies of pasted images older than `keep_days` are deleted on the next paste. `0` keeps them forever. The copies live in `%LOCALAPPDATA%\herdr\plugins\herdr-clip\<pane>\`.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Ctrl+V does nothing for images | On Windows, Claude Code's image-paste key is Alt+V. Ctrl+V is taken by Windows Terminal for pasting text. |
| Toast: "Clipboard has no image" | Copy the image itself, not a link to it. In a browser, right-click the image and choose **Copy image**. |
| No toasts at all | You already had a `[ui.toast]` section, so the installer left it alone. Set `delivery = "herdr"` in it. |
| Toast: "Image #N was not pasted with herdr-clip" | That image was attached some other way (drag-and-drop, or before install), so there is no saved copy to show. |
| Preview shows the wrong image | Selections match by chip number within this pane. If you pasted twice within about a second, both copies can get the same number. Paste one at a time. |
| Keys do nothing | Run `herdr config check`, then `herdr plugin log list` to see the last action's error. |

## How it works

Claude Code keeps an image you've pasted but not yet sent in memory only, so nothing outside it can show that image. On Alt+V, herdr-clip checks the clipboard, sends Alt+V to the pane, reads the new chip number from the screen, and saves a PNG copy named after that number. The preview reads those copies. Design notes are in [docs/phase0.md](docs/phase0.md).
