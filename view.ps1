# Popup body for herdr-clip.preview: draws $env:HERDR_CLIP_FILE with half-block cells.
# shortcut: half-blocks are low-res because herdr drops kitty/sixel graphics on Windows Terminal (docs/phase0.md); upgrade if herdr passes graphics through.
$ErrorActionPreference = 'Stop'
$file = $env:HERDR_CLIP_FILE
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type -AssemblyName System.Drawing

$src = [System.Drawing.Image]::FromFile($file)
$cols = [Console]::WindowWidth - 1  # writing the last column can auto-wrap on Windows consoles
$rows = [Console]::WindowHeight - 2  # footer line
# One cell = 1 px wide, 2 px tall; terminal cells are about 1:2, so pixels come out square.
$scale = [Math]::Min($cols / $src.Width, 2 * $rows / $src.Height)
$w = [Math]::Max(1, [int]($src.Width * $scale))
$h = [Math]::Max(2, 2 * [int]($src.Height * $scale / 2))
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.Clear([System.Drawing.Color]::Black)  # flattens transparent PNGs
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.DrawImage($src, 0, 0, $w, $h)
$info = "$($src.Width)x$($src.Height)  $([IO.Path]::GetFileName($file))"
$g.Dispose(); $src.Dispose()

$e = [char]27
$pad = ' ' * [Math]::Max(0, [int](($cols - $w) / 2))
$sb = New-Object Text.StringBuilder
for ($y = 0; $y -lt $h; $y += 2) {
    [void]$sb.Append($pad)
    for ($x = 0; $x -lt $w; $x++) {
        $t = $bmp.GetPixel($x, $y); $b = $bmp.GetPixel($x, $y + 1)
        [void]$sb.Append("$e[38;2;$($t.R);$($t.G);$($t.B);48;2;$($b.R);$($b.G);$($b.B)m$([char]0x2580)")
    }
    [void]$sb.Append("$e[0m`n")
}
$bmp.Dispose()
[Console]::Write($sb.ToString())
[Console]::Write("$e[2m$info   o: open in viewer   any other key: close$e[0m")

if ([Console]::ReadKey($true).KeyChar -eq 'o') { Start-Process $file }
