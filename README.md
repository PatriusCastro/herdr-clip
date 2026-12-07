# herdr-clip

**Paste images into Claude Code from inside [herdr](https://herdr.dev), and see what you attached before you hit Enter.**

![version](https://img.shields.io/badge/version-0.2.0-blue) ![platforms](https://img.shields.io/badge/platforms-Windows%20%7C%20macOS-lightgrey) ![license](https://img.shields.io/badge/license-MIT-green)

You copy a screenshot, paste it into Claude Code, and get `[Image #1]`. Then you wonder: was that the right screenshot? herdr-clip makes both steps one key each:

- **Paste:** copy any image, press one key, and it lands in the focused Claude Code pane as a real `[Image #N]` attachment.
- **Preview:** press another key, or Ctrl-click the chip, and the image pops up over your panes. Close it and you're back where you were.

Failures always tell you why. Copied a link instead of the image? You get a toast saying so, not silence.

## Quick start

```sh
herdr plugin install PatriusCastro/herdr-clip
```

Confirm the prompt and you're done: the keys are bound for you. To try it:

1. Right-click any image in your browser and choose **Copy image**.
2. In a herdr pane running Claude Code, press **Alt+V** (Windows) or **Ctrl+V** (macOS). `[Image #1]` appears.
3. Press **Alt+Shift+V** (Windows) or **Ctrl+B, then I** (macOS) to see it.

## Keys

| What | Windows | macOS |
|---|---|---|
| Paste the clipboard image | **Alt+V** | **Ctrl+V** |
| Preview the latest image | **Alt+Shift+V** | **Ctrl+B**, then **I** |
| Preview a specific image | select `[Image #2]`, then the preview key | same |
| Preview by clicking | **Ctrl+click** `[Image #N]` ([setup](#ctrl-click-a-chip)) | same |
| Open full size in the system viewer | **o** in the preview | **o** in the preview |
| Close the preview | any other key | any other key |

In panes that aren't running Claude Code, the paste key passes through unchanged, so nothing else breaks.

**What the preview looks like:**
- **macOS (Ghostty, kitty, WezTerm):** a sharp image, drawn with the kitty graphics protocol.
- **Windows Terminal:** coloured block characters. Good enough to tell screenshots apart, too coarse to read small text. Press **o** for full size.

> [!TIP]
> **On macOS, why two keys for preview?** Ghostty types Option+key as a symbol (√, ∫, …) by default, so Alt shortcuts never reach herdr. If you set `macos-option-as-alt = true` in Ghostty, you can switch to Alt+Shift+V. See **Custom keys** under [More](#more).

## Ctrl-click a chip

Want to click `[Image #N]` instead of pressing a key? This also works for images you've already sent, and for images attached without herdr-clip.

1. **Update herdr** to 0.9.0 or newer: `herdr update`.
2. **Turn on links in Claude Code** by adding this to `~/.claude/settings.json` (Windows: `%USERPROFILE%\.claude\settings.json`). If you already have an `env` block, add the line to it:

   ```json
   { "env": { "FORCE_HYPERLINK": "1" } }
   ```

3. **Restart Claude Code** in its pane, then Ctrl-click any chip.

<details>
<summary><b>Why is this needed?</b></summary>

Claude Code makes each chip a link to its own copy of the image, but only when it thinks the terminal supports links. Inside herdr it can't tell, so `FORCE_HYPERLINK` tells it. herdr versions before 0.9.0 don't pass `file://` clicks to plugins.
</details>

## Requirements

| | |
|---|---|
| **Windows** | Windows 10 or 11 with Windows PowerShell 5.1 (built in) |
| **macOS** | Built-in tools only (`osascript`, `sips`, `plutil`). The sharp preview needs Ghostty, kitty or WezTerm. |
| **herdr** | 0.8.0 or newer (0.9.0+ for Ctrl-click) |
| **Claude Code** | Running inside a herdr pane |

## Troubleshooting

| Symptom | Fix |
|---|---|
| **Windows:** Ctrl+V doesn't paste images | Use **Alt+V**. On Windows that's Claude Code's image-paste key; Windows Terminal takes Ctrl+V for pasting text. |
| "Clipboard has no image" | You copied a link, not the image. Right-click the image and choose **Copy image**. |
| No toasts at all | You already had a `[ui.toast]` section in herdr's config, so the installer left it alone. Set `delivery = "herdr"` in it. |
| "Image #N was not pasted with herdr-clip" | That image was attached another way (for example drag-and-drop). Ctrl-click the chip instead. |
| Preview shows the wrong image | Two pastes within about a second can end up with the same number. Paste one at a time. |
| **macOS:** preview popup is blank | Your terminal doesn't support kitty graphics. Press **o** to open the image in Preview. |
| Ctrl-click does nothing | Check herdr is 0.9.0+, `FORCE_HYPERLINK` is set, and Claude Code was restarted. |
| Keys do nothing at all | Run `herdr config check`, then `herdr plugin log list` to see the last error. |

## More

<details>
<summary><b>Custom keys</b></summary>

Run the install script from the plugin folder (`herdr plugin list` shows where it is):

```powershell
# Windows
powershell -ExecutionPolicy Bypass -File <plugin folder>\install.ps1 -Key alt+p -PreviewKey prefix+i
```

```sh
# macOS
bash <plugin folder>/install.sh --key ctrl+v --preview-key alt+shift+v
```

Your keys are kept when you update.
</details>

<details>
<summary><b>What the installer changes</b></summary>

During `herdr plugin install`, herdr shows you the build command (`install.ps1 -NoLink` on Windows, `install.sh --no-link` on macOS) and runs it once you confirm. The script:

1. checks the requirements, and stops with a `MISSING` line for each one that isn't met;
2. backs up herdr's `config.toml` to `config.toml.<timestamp>.bak`;
3. adds one block marked `# >>> herdr-clip >>>` that binds the two keys, and turns on herdr's in-app toasts if you haven't configured toasts yourself;
4. reloads herdr's config.

Nothing outside that marked block is touched.
</details>

<details>
<summary><b>Update</b></summary>

Run `herdr plugin update herdr-clip` (herdr 0.9+), or run the install command again (herdr 0.8). Either way the install script runs again and keeps your keys.
</details>

<details>
<summary><b>Uninstall</b></summary>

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

The first command removes the marked block from herdr's config; the second removes the plugin. Your backups stay. If you installed from a clone, the first command also unlinks it, and you can skip the second.
</details>

<details>
<summary><b>Configuration</b></summary>

herdr-clip keeps its own copy of each image you paste, so the preview works before you send. Old copies are cleaned up on the next paste. To change how long they're kept, create `config.json` in the plugin's config folder (`herdr plugin config-dir herdr-clip` prints the path):

```json
{ "keep_days": 7 }
```

`0` keeps them forever.
</details>

<details>
<summary><b>Working on the plugin</b></summary>

Clone the repo and run `install.ps1` (Windows) or `bash install.sh` (macOS) inside it, with no options. That links your clone instead of installing from GitHub, so your edits take effect immediately.
</details>

## How it works

```mermaid
sequenceDiagram
    participant You
    participant P as herdr-clip
    participant C as Claude Code pane
    You->>P: paste key
    P->>P: clipboard has an image?
    P->>C: Claude Code's own paste key
    C-->>P: chip N appears on screen
    P->>P: save a copy named N
    You->>P: preview key (or select chip N)
    P-->>You: popup with copy N
```

herdr-clip doesn't paste the image itself: it presses Claude Code's own paste key for you, so the attachment is exactly what Claude Code would make. It then reads the new chip number off the screen and keeps a copy under that number for the keyboard preview.

A Ctrl-click doesn't need that copy. The chip link points at the file Claude Code saved itself, so the preview opens that file directly.

Design notes are in [docs/phase0.md](docs/phase0.md). Requests to herdr and Claude Code that would make the plugin simpler are drafted in [docs/upstream-requests.md](docs/upstream-requests.md).

## License

[MIT](LICENSE)
