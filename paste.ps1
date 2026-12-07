# herdr-clip.paste: attach the clipboard image to the focused Claude Code pane.
$ErrorActionPreference = 'Stop'
$herdr = $env:HERDR_BIN_PATH

function Show-Toast($msg) {
    [Console]::Error.WriteLine($msg)  # also kept in `herdr plugin log list`
    & $herdr notification show 'herdr-clip' --body $msg | Out-Null
}

function Get-ChipNumbers {
    $text = & $herdr pane read $pane --source visible | Out-String
    [regex]::Matches($text, '\[Image #(\d+)\]') | ForEach-Object { $_.Groups[1].Value }
}

try {
    $ctx = $env:HERDR_PLUGIN_CONTEXT_JSON | ConvertFrom-Json
    $pane = $ctx.focused_pane_id
    if (-not $pane) { Show-Toast 'No focused pane to paste into.'; exit 1 }

    # The herdr key shadows Alt+V in every pane, so pass it through unchanged outside Claude Code.
    if ($ctx.focused_pane_agent -ne 'claude') { & $herdr pane send-keys $pane alt+v | Out-Null; exit 0 }

    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    if (-not [System.Windows.Forms.Clipboard]::ContainsImage()) {
        Show-Toast 'Clipboard has no image. Copy an image first.'; exit 1
    }
    # Read before sending the key so we never hold the clipboard while Claude Code reads it.
    $img = [System.Windows.Forms.Clipboard]::GetImage()

    $before = @(Get-ChipNumbers)
    & $herdr pane send-keys $pane alt+v | Out-Null
    if ($LASTEXITCODE) { Show-Toast "Could not send Alt+V to pane $pane."; exit 1 }

    # Learn the new chip's number so preview can find "[Image #N]" later. Claude Code restarts
    # numbering per session, so the number has to come from the screen, not from a counter.
    $num = $null
    for ($i = 0; $i -lt 20 -and -not $num; $i++) {
        Start-Sleep -Milliseconds 100
        $after = [Collections.Generic.List[string]]@(Get-ChipNumbers)
        foreach ($n in $before) { [void]$after.Remove($n) }  # what's left appeared with this paste
        $num = $after | Select-Object -First 1
    }

    # Keep our own copy for preview: Claude Code holds unsent pastes in memory only (docs/phase0.md).
    $dir = Join-Path $env:HERDR_PLUGIN_STATE_DIR ($pane -replace '[^\w-]', '_')
    New-Item -ItemType Directory -Force $dir | Out-Null
    $name = (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + $(if ($num) { "-n$num" }) + '.png'
    $img.Save((Join-Path $dir $name), [System.Drawing.Imaging.ImageFormat]::Png)
} catch {
    Show-Toast "Paste failed: $($_.Exception.Message)"; exit 1
}

# Drop copies older than keep_days (config.json in the plugin config dir; default 7, 0 keeps forever).
$cfg = Join-Path $env:HERDR_PLUGIN_CONFIG_DIR 'config.json'
try {
    $keep = 7
    if (Test-Path $cfg) { $c = Get-Content $cfg -Raw | ConvertFrom-Json; if ($null -ne $c.keep_days) { $keep = [int]$c.keep_days } }
    if ($keep -gt 0) {
        $cutoff = (Get-Date).AddDays(-$keep)
        Get-ChildItem $env:HERDR_PLUGIN_STATE_DIR -Recurse -File -Filter *.png | Where-Object LastWriteTime -lt $cutoff | Remove-Item
        # Pane IDs are never reused, so an emptied pane folder is dead.
        Get-ChildItem $env:HERDR_PLUGIN_STATE_DIR -Directory | Where-Object { -not (Get-ChildItem $_.FullName) } | Remove-Item
    }
} catch {
    Show-Toast "Image pasted, but cache cleanup failed (check $cfg): $($_.Exception.Message)"
}
