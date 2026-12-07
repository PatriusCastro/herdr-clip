# Install (or -Uninstall) herdr-clip: links the plugin and adds its key to herdr's config.toml.
# Usage: powershell -ExecutionPolicy Bypass -File install.ps1 [-Uninstall] [-Key alt+v] [-PreviewKey alt+shift+v]
# -NoLink is for the manifest's [[build]] step, where `herdr plugin install` registers the plugin itself.
param([switch]$Uninstall, [string]$Key, [string]$PreviewKey, [switch]$NoLink)
$ErrorActionPreference = 'Stop'

$missing = @()
if ($env:OS -ne 'Windows_NT') { $missing += 'Windows: herdr-clip v1 runs on Windows only.' }
if (-not (Get-Command herdr -ErrorAction SilentlyContinue)) {
    $missing += 'herdr: not on PATH. Install it from https://herdr.dev, then open a new terminal.'
} else {
    $ver = (herdr --version) -replace '^herdr\s+(\d+\.\d+\.\d+).*', '$1'
    if ([version]$ver -lt [version]'0.8.0') { $missing += "herdr 0.8.0 or newer: you have $ver. Run: herdr update" }
}
if ($missing) { $missing | ForEach-Object { "MISSING  $_" }; exit 1 }
if (-not $Uninstall -and -not (Get-Command claude -ErrorAction SilentlyContinue)) {
    'WARNING  Claude Code (claude) is not on PATH. Alt+V passes through unchanged until it runs in a pane.'
}

$cfg = if ($env:HERDR_CONFIG_PATH) { $env:HERDR_CONFIG_PATH } else { Join-Path $env:APPDATA 'herdr\config.toml' }
$begin = '# >>> herdr-clip >>>'
$end = '# <<< herdr-clip <<<'
$text = if (Test-Path $cfg) { [IO.File]::ReadAllText($cfg) } else { '' }
# Keep keys chosen at an earlier install, so re-runs (and `herdr plugin update`) don't reset them.
function Get-BoundKey($action) {
    if ($text -match "key = `"([^`"]+)`"\s+type = `"plugin_action`"\s+command = `"herdr-clip\.$action`"") { $Matches[1] }
}
if (-not $Key) { $Key = Get-BoundKey 'paste' }
if (-not $Key) { $Key = 'alt+v' }
if (-not $PreviewKey) { $PreviewKey = Get-BoundKey 'preview' }
if (-not $PreviewKey) { $PreviewKey = 'alt+shift+v' }
$base = [regex]::Replace($text, "(?s)(\r?\n)*$([regex]::Escape($begin)).*?$([regex]::Escape($end))\r?\n?", '')

if ($Uninstall) {
    $new = $base
} else {
    $block = @($begin, '[[keys.command]]', "key = `"$Key`"", 'type = "plugin_action"',
        'command = "herdr-clip.paste"', 'description = "paste clipboard image"',
        '', '[[keys.command]]', "key = `"$PreviewKey`"", 'type = "plugin_action"',
        'command = "herdr-clip.preview"', 'description = "preview last pasted image"')
    # Toasts are how the plugin reports failures; turn them on unless the user already configured them.
    if ($base -notmatch '(?m)^\s*\[ui\.toast\]') { $block += '', '[ui.toast]', 'delivery = "herdr"' }
    $block += $end
    $new = $base.TrimEnd() + "`n`n" + ($block -join "`n") + "`n"
}

if ($new -ne $text) {
    if (Test-Path $cfg) {
        $bak = "$cfg.$(Get-Date -Format yyyyMMddHHmmss).bak"
        Copy-Item $cfg $bak
        "Backed up config to $bak"
    }
    [IO.File]::WriteAllText($cfg, $new)  # UTF-8 without BOM
    if ($Uninstall) { "Removed the herdr-clip block from $cfg" } else { "Wrote to ${cfg}:"; $block | ForEach-Object { "  $_" } }
} else {
    "No config change needed in $cfg"
}

$plugins = herdr plugin list | Out-String
$linked = $plugins -match '(?m)^- herdr-clip .*\[local:'
if ($Uninstall -and $linked) { herdr plugin unlink herdr-clip | Out-Null; 'Unlinked plugin herdr-clip' }
if ($Uninstall -and -not $linked -and $plugins -match '(?m)^- herdr-clip ') { 'Now run: herdr plugin uninstall herdr-clip' }
if (-not $Uninstall -and -not $NoLink -and $plugins -notmatch '(?m)^- herdr-clip ') {
    herdr plugin link $PSScriptRoot | Out-Null
    if ($LASTEXITCODE) { throw 'herdr plugin link failed.' }
    "Linked plugin herdr-clip from $PSScriptRoot"
}

herdr server reload-config | Out-Null
if ($LASTEXITCODE) { throw "herdr rejected the config. Restore the backup or run with -Uninstall." }
'Reloaded herdr config.'
