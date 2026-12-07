# herdr-clip

Paste a clipboard image into a Claude Code pane in [herdr](https://herdr.dev) as a real `[Image #N]` attachment, and preview it without leaving the terminal. Works on Windows (Windows Terminal) and macOS (Ghostty).

| | Windows | macOS |
|---|---|---|
| Attach the clipboard image to the focused Claude Code pane (other panes get the key unchanged) | **Alt+V** | **Ctrl+V** |
| Preview the newest image you pasted in this pane | **Alt+Shift+V** | **Ctrl+B**, then **I** |
| Preview a specific image | Select `[Image #2]`, then the preview key | same |
| Preview by clicking the chip (setup below) | **Ctrl+click** `[Image #N]` | **Ctrl+click** `[Image #N]` |
| In the preview: open the full image in the system viewer | **o** | **o** |
| Close the preview | any other key | any other key |

The Windows preview is drawn with coloured half-block characters: low resolution, and small text is unreadable (press **o**). On macOS the preview uses the kitty graphics protocol, so Ghostty shows the image sharp.

The macOS preview key is two keystrokes because Ghostty sends Option as a symbol by default, so Alt shortcuts don't reach herdr. If you set `macos-option-as-alt = true` in Ghostty, you can use `--preview-key alt+shift+v` instead (see Install).

## Requirements

- **Windows:** Windows 10 or 11, with Windows PowerShell 5.1 (built in)
- **macOS:** any recent macOS. Only built-in tools are used (`osascript`, `sips`, `plutil`). The preview needs a terminal with kitty graphics: Ghostty, kitty or WezTerm.
- herdr 0.8.0 or newer (0.9.0 or newer for Ctrl-click)
- Claude Code running inside a herdr pane

## Install

```sh
herdr plugin install PatriusCastro/herdr-clip
```

herdr shows the build command it is about to run (`install.ps1 -NoLink` on Windows, `install.sh --no-link` on macOS). After you confirm, that script:

1. checks the requirements above and stops with a `MISSING` line for each one that isn't met;
2. backs up herdr's `config.toml` next to itself (`config.toml.<timestamp>.bak`);
3. adds a block marked `# >>> herdr-clip >>>`, which binds the two keys and turns on herdr's in-app toasts (only if you haven't configured toasts yourself), so failures are reported;
4. reloads herdr's config.

To update, run `herdr plugin update herdr-clip` (herdr 0.9+) or the install command again (herdr 0.8). Either way the script runs again and keeps your keys.

**Other keys:** run the script from the plugin folder (`herdr plugin list` shows the path):

```powershell
# Windows
powershell -ExecutionPolicy Bypass -File <plugin folder>\install.ps1 -Key alt+p -PreviewKey prefix+i
```

```sh
# macOS
bash <plugin folder>/install.sh --key ctrl+v --preview-key alt+shift+v
```

**From a clone** (for working on the plugin itself): run the same script in the clone without options. It links the folder instead of installing from GitHub.

### Ctrl-click on the chip (optional)

Claude Code turns `[Image #N]` into a link to its own copy of the image, but only when it believes the terminal supports links. Inside herdr it can't tell, so turn links on yourself. Then Ctrl-click any chip, sent or not, to preview it.

1. Update herdr to 0.9.0 or newer (`herdr update`). Older versions don't pass `file://` clicks to plugins.
2. Add this to `~/.claude/settings.json` (Windows: `%USERPROFILE%\.claude\settings.json`):

   ```json
   { "env": { "FORCE_HYPERLINK": "1" } }
   ```

   Merge `"FORCE_HYPERLINK": "1"` into the existing `env` object if you already have one.
3. Restart Claude Code in its pane.

## Uninstall

```powershell
# Windows
powershell -ExecutionPolicy Bypass -File <plugin folder>\install.ps1 -Uninstall
herdr plugin uninstall herdr-clip
```

```sh
# macOS
bash <plugin folder>/install.sh --uninstall
herdr plugin uninstall herdr-clip
```

The first command removes the marked block and reloads herdr; the second removes the plugin. Backup files stay where they are. If you installed from a clone, the first command also unlinks it, and you can skip the second.

## Configuration

Optional `config.json` in the plugin's config folder (`herdr plugin config-dir herdr-clip` prints it):

```json
{ "keep_days": 7 }
```

herdr-clip keeps its own copy of each image you paste, for the preview. Copies older than `keep_days` are deleted on the next paste; `0` keeps them forever.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Windows: Ctrl+V does nothing for images | On Windows, Claude Code's image-paste key is Alt+V. Ctrl+V is taken by Windows Terminal for pasting text. |
| Toast: "Clipboard has no image" | Copy the image itself, not a link to it. In a browser, right-click the image and choose **Copy image**. |
| No toasts at all | You already had a `[ui.toast]` section, so the installer left it alone. Set `delivery = "herdr"` in it. |
| Toast: "Image #N was not pasted with herdr-clip" | That image was attached some other way (drag-and-drop, or before install). Ctrl-click the chip instead; that reads Claude Code's own copy. |
| Preview shows the wrong image | Selections match by chip number within this pane. If you pasted twice within about a second, both copies can get the same number. Paste one at a time. |
| macOS: the preview popup is blank | Your terminal doesn't support kitty graphics, or herdr isn't passing them through. Press **o** to open the image in Preview. |
| Ctrl-click on a chip does nothing | Check herdr is 0.9.0 or newer, `FORCE_HYPERLINK` is set as above, and Claude Code was restarted. |
| Keys do nothing | Run `herdr config check`, then `herdr plugin log list` to see the last action's error. |

## How it works

On the paste key, herdr-clip checks that the clipboard holds an image, sends Claude Code's own paste key to the pane, reads the new chip number from the screen, and saves a PNG copy named after that number. The keyboard preview reads those copies.

Claude Code also saves each pasted image itself, under `<temp>/claude/<project>/<session>/images/<N>.png`. But herdr can't tell the plugin which session a pane runs, so the keyboard preview can't find that folder. A Ctrl-click hands over the exact file, so the click preview uses Claude Code's copy directly.

Design notes are in [docs/phase0.md](docs/phase0.md).
