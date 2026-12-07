# herdr-clip.preview: show the newest image pasted into the focused pane in a popup.
$ErrorActionPreference = 'Stop'
$herdr = $env:HERDR_BIN_PATH

function Show-Toast($msg) {
    [Console]::Error.WriteLine($msg)  # also kept in `herdr plugin log list`
    & $herdr notification show 'herdr-clip' --body $msg | Out-Null
}

try {
    $ctx = $env:HERDR_PLUGIN_CONTEXT_JSON | ConvertFrom-Json
    $dir = Join-Path $env:HERDR_PLUGIN_STATE_DIR ($ctx.focused_pane_id -replace '[^\w-]', '_')
    $files = Get-ChildItem $dir -Filter *.png -ErrorAction SilentlyContinue | Sort-Object Name

    # A selected "[Image #N]" chip picks that image (newest paste with that number); otherwise the newest image.
    if ($ctx.selected_text -match 'Image #(\d+)') {
        $num = $Matches[1]
        $file = $files | Where-Object BaseName -like "*-n$num" | Select-Object -Last 1
        if (-not $file) { Show-Toast "Image #$num was not pasted with herdr-clip in this pane."; exit 1 }
    } else {
        $file = $files | Select-Object -Last 1
        if (-not $file) { Show-Toast 'No image pasted in this pane yet. Paste one with Alt+V first.'; exit 1 }
    }

    & $herdr plugin pane open --plugin herdr-clip --entrypoint view --env "HERDR_CLIP_FILE=$($file.FullName)" | Out-Null
    if ($LASTEXITCODE) { Show-Toast 'Could not open the preview popup.'; exit 1 }
} catch {
    Show-Toast "Preview failed: $($_.Exception.Message)"; exit 1
}
