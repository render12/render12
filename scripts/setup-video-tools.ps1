<#
Installs or updates the video tools used by the skills in .claude/skills on Windows 10/11.
Safe to run again: run it later to update everything.

  powershell -ExecutionPolicy Bypass -File scripts\setup-video-tools.ps1
  powershell -ExecutionPolicy Bypass -File scripts\setup-video-tools.ps1 -Only yt-dlp,ffmpeg

Options:
  -Only <names>  ffmpeg, yt-dlp, whisperx, manim, hyperframes (default: all)
  -NoLatex       Skip MiKTeX (Manim then has no MathTex formulas)
  -Cpu           Install the CPU build of WhisperX even if an NVIDIA GPU is present
#>
param(
    [string[]]$Only = @(),
    [switch]$NoLatex,
    [switch]$Cpu
)

$ErrorActionPreference = 'Stop'
$all = 'ffmpeg', 'yt-dlp', 'whisperx', 'manim', 'hyperframes'
# "powershell -File" passes a,b as one string, so split it here.
$tools = @($Only | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
if ($tools.Count -eq 0) { $tools = $all }
$unknown = @($tools | Where-Object { $all -notcontains $_ })
if ($unknown.Count -gt 0) {
    Write-Host "Unknown tool: $($unknown -join ', '). Choose from: $($all -join ', ')" -ForegroundColor Red
    exit 2
}

$results = New-Object System.Collections.ArrayList

function Test-Tool([string]$Name) { [bool](Get-Command $Name -ErrorAction SilentlyContinue) }

function Update-SessionPath {
    # Programs installed a moment ago are on the saved PATH, not on this window's PATH.
    $parts = @(
        $env:Path
        [Environment]::GetEnvironmentVariable('Path', 'Machine')
        [Environment]::GetEnvironmentVariable('Path', 'User')
        (Join-Path $HOME '.local\bin')
    ) | Where-Object { $_ }
    $env:Path = (($parts -join ';') -split ';' | Where-Object { $_ } | Select-Object -Unique) -join ';'
}

function Invoke-Native([string]$Exe, [string[]]$Arguments) {
    Write-Host "> $Exe $($Arguments -join ' ')" -ForegroundColor DarkGray
    # Out-Host keeps the program's output out of this function's return value.
    & $Exe @Arguments | Out-Host
    if ($LASTEXITCODE -ne 0) { throw "$Exe stopped with exit code $LASTEXITCODE" }
}

function Install-Winget([string]$Id, [string]$Command) {
    if (-not (Test-Tool 'winget')) {
        throw 'winget was not found. Install "App Installer" from the Microsoft Store, then run this script again.'
    }
    Write-Host "> winget install $Id" -ForegroundColor DarkGray
    winget install --id $Id --exact --source winget --accept-package-agreements --accept-source-agreements | Out-Host
    # winget also returns an error code when the program is already up to date,
    # so check for the program itself.
    Update-SessionPath
    if (-not (Test-Tool $Command)) { throw "$Id did not install: '$Command' was not found" }
}

function Invoke-Step([string]$Name, [scriptblock]$Action) {
    Write-Host "`n=== $Name ===" -ForegroundColor Cyan
    try {
        & $Action
        [void]$results.Add([pscustomobject]@{ Tool = $Name; Status = 'OK'; Detail = '' })
    } catch {
        Write-Host $_.Exception.Message -ForegroundColor Red
        [void]$results.Add([pscustomobject]@{ Tool = $Name; Status = 'FAILED'; Detail = $_.Exception.Message })
    }
}

function Install-Uv {
    if (-not (Test-Tool 'uv')) { Install-Winget 'astral-sh.uv' 'uv' }
    Invoke-Native 'uv' @('tool', 'update-shell')
    Update-SessionPath
}

function Install-Node {
    if (-not (Test-Tool 'node')) { Install-Winget 'OpenJS.NodeJS.LTS' 'node' }
    $version = [version]((& node --version).TrimStart('v') -replace '-.*$', '')
    if ($version -lt [version]'22.19') { Install-Winget 'OpenJS.NodeJS.LTS' 'node' }
}

function Install-YtDlp {
    Install-Uv
    Install-Node
    Invoke-Native 'uv' @('tool', 'install', '--upgrade', '--python', '3.13', 'yt-dlp[default]')
    # YouTube needs a JavaScript runtime. Add the option once and keep the user's own settings.
    $config = Join-Path $env:APPDATA 'yt-dlp\config'
    New-Item -ItemType Directory -Force -Path (Split-Path $config) | Out-Null
    $current = if (Test-Path $config) { Get-Content $config -Raw } else { '' }
    if ($current -notmatch '--js-runtimes') {
        if ($current -and -not $current.EndsWith("`n")) { Add-Content $config '' -Encoding Ascii }
        Add-Content $config '--js-runtimes node' -Encoding Ascii
    }
}

function Install-WhisperX {
    Install-Uv
    $arguments = @('tool', 'install', '--upgrade', '--python', '3.13')
    if (-not $Cpu -and (Test-Tool 'nvidia-smi')) {
        Write-Host 'NVIDIA GPU found: installing the CUDA build (a download of several GB).'
        # WhisperX pins torch 2.8: RTX 50 cards need its cu128 build, older cards run on cu126.
        $gpu = (& nvidia-smi --query-gpu=name --format=csv,noheader) -join ' '
        $backend = if ($gpu -match 'RTX (PRO|50\d\d)') { 'cu128' } else { 'cu126' }
        $arguments += @('--torch-backend', $backend)
    }
    Invoke-Native 'uv' ($arguments + 'whisperx')
}

function Install-Manim {
    Install-Uv
    Invoke-Native 'uv' @('tool', 'install', '--upgrade', '--python', '3.13', 'manim')
}

function Install-Latex {
    if (-not (Test-Tool 'latex')) {
        $bin = Join-Path $env:LOCALAPPDATA 'Programs\MiKTeX\miktex\bin\x64'
        if (Test-Path $bin) { $env:Path += ";$bin" } else { Install-Winget 'MiKTeX.MiKTeX' 'latex' }
    }
    # Let MiKTeX fetch missing packages without asking, or Manim renders hang.
    if (Test-Tool 'initexmf') { Invoke-Native 'initexmf' @('--set-config-value', '[MPM]AutoInstall=1') }
}

function Install-HyperFrames {
    Install-Node
    # npm.cmd, because the default execution policy blocks npm.ps1.
    Invoke-Native 'npm.cmd' @('install', '-g', 'hyperframes@latest')
}

Update-SessionPath
# Every other tool needs FFmpeg, so install it when it is missing.
if (($tools -contains 'ffmpeg') -or -not (Test-Tool 'ffmpeg')) {
    Invoke-Step 'ffmpeg' { Install-Winget 'Gyan.FFmpeg' 'ffmpeg' }
}
if ($tools -contains 'yt-dlp') { Invoke-Step 'yt-dlp' { Install-YtDlp } }
if ($tools -contains 'whisperx') { Invoke-Step 'whisperx' { Install-WhisperX } }
if ($tools -contains 'manim') {
    Invoke-Step 'manim' { Install-Manim }
    if (-not $NoLatex) { Invoke-Step 'latex (MiKTeX)' { Install-Latex } }
}
if ($tools -contains 'hyperframes') { Invoke-Step 'hyperframes' { Install-HyperFrames } }

Write-Host "`n=== Result ===" -ForegroundColor Cyan
foreach ($r in $results) {
    if ($r.Status -eq 'OK') { Write-Host "OK      $($r.Tool)" -ForegroundColor Green }
    else { Write-Host "FAILED  $($r.Tool): $($r.Detail)" -ForegroundColor Red }
}
if (@($results | Where-Object { $_.Status -eq 'FAILED' }).Count -gt 0) {
    Write-Host 'Some tools failed. Run the script again to retry; finished tools are skipped or updated.' -ForegroundColor Yellow
    exit 1
}
Write-Host 'Done. Close this window and restart Claude Code so that it finds the new programs.' -ForegroundColor Green
