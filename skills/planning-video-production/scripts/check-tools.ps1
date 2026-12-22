# Checks whether the video tools are installed. Installs nothing.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File check-tools.ps1 [-Project <folder>]
param([string]$Project = (Get-Location).Path)

function Get-ToolVersion($command, $arg) {
    $c = Get-Command $command -ErrorAction SilentlyContinue
    if (-not $c) { return $null }
    try { $out = @(& $command $arg 2>&1) } catch { $out = @() }
    # Without Python, Windows has a 'python' shortcut to the Store that only prints an error.
    if ($LASTEXITCODE -ne 0) { return $null }
    $v = if ($out.Count) { [string]$out[0] } else { '' }
    if (-not $v) { $v = 'installed' }
    return $v.Trim()
}

Write-Output "== Command-line tools"
$tools = @(
    @('node', '--version', 'Remotion, HyperFrames, ShotCraft, Lemo Opuscar'),
    @('npm', '--version', 'Remotion, ShotCraft'),
    @('ffmpeg', '-version', 'editing, render checks (Lemo Opuscar needs 7+)'),
    @('ffprobe', '-version', 'video info, frame checks'),
    @('python', '--version', 'earshot (3.10+), Lemo Opuscar (3.11+), librosa, Manim'),
    @('uv', '--version', 'Blender MCP, Lemo Opuscar'),
    @('earshot', '--version', 'sound effect generation'),
    @('manim', '--version', 'math animation'),
    @('blender', '--version', 'Blender MCP (may be installed but not on PATH)')
)
foreach ($t in $tools) {
    $v = Get-ToolVersion $t[0] $t[1]
    if ($v) { Write-Output ("[ok]      {0,-8} {1}" -f $t[0], $v) }
    else    { Write-Output ("[MISSING] {0,-8} needed for: {1}" -f $t[0], $t[2]) }
}

Write-Output ""
Write-Output "== Python libraries"
if (Get-Command python -ErrorAction SilentlyContinue) {
    & python -c "import librosa" 2>$null
    if ($LASTEXITCODE -eq 0) { Write-Output "[ok]      librosa" } else { Write-Output "[MISSING] librosa  needed for: cutting to music" }
} else { Write-Output "[MISSING] python, libraries not checked" }

Write-Output ""
Write-Output "== Project: $Project"
$pkg = Join-Path $Project 'package.json'
if ((Test-Path $pkg) -and (Select-String -Path $pkg -Pattern '"remotion"' -Quiet)) {
    Write-Output "[found]   This project uses Remotion (tell the user when choosing the engine)"
}
if ((Test-Path $pkg) -and (Select-String -Path $pkg -Pattern '"hyperframes|"@hyperframes' -Quiet)) {
    Write-Output "[found]   This project uses HyperFrames (tell the user when choosing the engine)"
}
$skillDir = Join-Path $Project '.claude\skills'
if (Test-Path $skillDir) {
    $skills = (Get-ChildItem $skillDir -Directory | Select-Object -ExpandProperty Name) -join ', '
    Write-Output "[found]   Project's own skills (they come first): $skills"
} else {
    Write-Output "[none]    No .claude\skills in this project"
}
$mcp = Join-Path $Project '.mcp.json'
if ((Test-Path $mcp) -and (Select-String -Path $mcp -Pattern 'blender' -Quiet)) {
    Write-Output "[found]   Blender MCP is in this project's .mcp.json"
}
