#requires -Version 5.1
<#
.SYNOPSIS
  Six verbs around upstream local tools. Not a product. Does not install.
  Lookup order: PATH, this kit's bin/ and models/, MINIBRAIN_TOOLS, AIWF_ROOT (optional).
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Command,

    [Parameter(Position = 1)]
    [string]$Target,

    [string]$Out,
    [string]$Lang = 'auto',
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$OutRoot = Join-Path $Here 'out'
$KitBin = Join-Path $Here 'bin'
$KitModels = Join-Path $Here 'models'

$script:InstallHint = [ordered]@{
    markitdown    = 'py -m pip install "markitdown[all]"'
    whisper       = 'get whisper-cli from https://github.com/ggml-org/whisper.cpp/releases  put on PATH or ./bin'
    whisper_model = 'download ggml-large-v3-turbo.bin into ./models  https://huggingface.co/ggerganov/whisper.cpp'
    ffmpeg        = 'winget install --id Gyan.FFmpeg -e   or https://ffmpeg.org/download.html'
    'yt-dlp'      = 'https://github.com/yt-dlp/yt-dlp/releases  put yt-dlp.exe on PATH or ./bin'
    ytdlp         = 'https://github.com/yt-dlp/yt-dlp/releases  put yt-dlp.exe on PATH or ./bin'
    ollama        = 'https://ollama.com/download'
    ollama_api    = 'start ollama (http://127.0.0.1:11434) after installing it'
    gh            = 'https://cli.github.com   then: gh auth login'
    poppler       = 'https://github.com/osber/poppler-windows/releases  add Library\bin to PATH (needed for PDF)'
    edge          = 'install Microsoft Edge (Windows). shot is Edge headless only'
}

function Find-FirstExisting {
    param([string[]]$Candidates)
    foreach ($c in $Candidates) {
        if ([string]::IsNullOrWhiteSpace($c)) { continue }
        if (Test-Path -LiteralPath $c) {
            return [System.IO.Path]::GetFullPath($c)
        }
    }
    return $null
}

function Get-CommandPath {
    param([string[]]$Names)
    foreach ($n in $Names) {
        $cmd = Get-Command $n -ErrorAction SilentlyContinue
        if ($cmd -and $cmd.Source) { return $cmd.Source }
        if ($cmd -and $cmd.Path) { return $cmd.Path }
    }
    return $null
}

function Get-ExtraRoots {
    $list = New-Object System.Collections.Generic.List[string]
    $add = {
        param($p)
        if ([string]::IsNullOrWhiteSpace($p)) { return }
        if (-not (Test-Path -LiteralPath $p)) { return }
        $full = [IO.Path]::GetFullPath($p)
        if (-not $list.Contains($full)) { [void]$list.Add($full) }
    }
    & $add $KitBin
    & $add $Here
    & $add $KitModels
    & $add $env:MINIBRAIN_TOOLS
    if ($env:MINIBRAIN_TOOLS) {
        & $add (Join-Path $env:MINIBRAIN_TOOLS 'bin')
        & $add (Join-Path $env:MINIBRAIN_TOOLS 'models')
    }
    if ($env:AIWF_ROOT) {
        & $add $env:AIWF_ROOT
        & $add (Join-Path $env:AIWF_ROOT 'tools')
        & $add (Join-Path $env:AIWF_ROOT 'tools\bin')
        & $add (Join-Path $env:AIWF_ROOT 'tools\models')
    }
    return @($list)
}

function Find-InRoots {
    param([string[]]$RelPaths)
    foreach ($root in (Get-ExtraRoots)) {
        foreach ($rel in $RelPaths) {
            $p = Join-Path $root $rel
            if (Test-Path -LiteralPath $p) { return [IO.Path]::GetFullPath($p) }
        }
    }
    return $null
}

function Find-Poppler {
    $fromPath = Get-CommandPath @('pdftoppm')
    if ($fromPath) { return $fromPath }
    $direct = Find-InRoots @(
        'pdftoppm.exe',
        'Library\bin\pdftoppm.exe',
        'poppler\Library\bin\pdftoppm.exe',
        'poppler\poppler-26.02.0\Library\bin\pdftoppm.exe'
    )
    if ($direct) { return $direct }
    foreach ($root in (Get-ExtraRoots)) {
        $pop = Join-Path $root 'poppler'
        if (-not (Test-Path -LiteralPath $pop)) { continue }
        $hit = Get-ChildItem -LiteralPath $pop -Filter 'pdftoppm.exe' -Recurse -ErrorAction SilentlyContinue |
            Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    return $null
}

function Get-ToolMap {
    $edge86 = Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe'
    $edge64 = Join-Path $env:ProgramFiles 'Microsoft\Edge\Application\msedge.exe'
    $modelEnv = $env:WHISPER_MODEL
    [ordered]@{
        markitdown = Find-FirstExisting @(
            (Get-CommandPath @('markitdown')),
            (Join-Path $env:LOCALAPPDATA 'Programs\Python\Python314\Scripts\markitdown.exe'),
            (Join-Path $env:LOCALAPPDATA 'Programs\Python\Python313\Scripts\markitdown.exe'),
            (Join-Path $env:LOCALAPPDATA 'Programs\Python\Python312\Scripts\markitdown.exe')
        )
        whisper = Find-FirstExisting @(
            (Get-CommandPath @('whisper-cli', 'whisper-cli.exe')),
            (Find-InRoots @(
                'whisper-cli.exe',
                'whisper-bin-cuda\Release\whisper-cli.exe',
                'whisper-bin\whisper-cli.exe',
                'Release\whisper-cli.exe'
            ))
        )
        whisper_model = Find-FirstExisting @(
            $modelEnv,
            (Join-Path $KitModels 'ggml-large-v3-turbo.bin'),
            (Find-InRoots @(
                'ggml-large-v3-turbo.bin',
                'models\ggml-large-v3-turbo.bin'
            ))
        )
        ffmpeg = Find-FirstExisting @(
            (Get-CommandPath @('ffmpeg')),
            (Find-InRoots @('ffmpeg.exe', 'bin\ffmpeg.exe'))
        )
        ytdlp = Find-FirstExisting @(
            (Get-CommandPath @('yt-dlp', 'yt-dlp.exe')),
            (Find-InRoots @('yt-dlp.exe', 'bin\yt-dlp.exe'))
        )
        ollama = Find-FirstExisting @(
            (Get-CommandPath @('ollama')),
            (Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'),
            (Join-Path $env:ProgramFiles 'Ollama\ollama.exe')
        )
        gh = Find-FirstExisting @(
            (Get-CommandPath @('gh')),
            (Join-Path $env:ProgramFiles 'GitHub CLI\gh.exe')
        )
        poppler = Find-Poppler
        edge = Find-FirstExisting @($edge86, $edge64)
    }
}

function Test-OllamaApi {
    try {
        $r = Invoke-WebRequest -Uri 'http://127.0.0.1:11434/api/version' -UseBasicParsing -TimeoutSec 2
        if ($r.StatusCode -ge 200 -and $r.StatusCode -lt 300) {
            return ($r.Content -replace '\s+', ' ').Trim()
        }
    } catch { }
    return $null
}

function Get-OllamaModel {
    if ($env:OLLAMA_MODEL) { return $env:OLLAMA_MODEL }
    try {
        $tags = Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/tags' -TimeoutSec 3
        if ($tags.models -and $tags.models.Count -gt 0) {
            return [string]$tags.models[0].name
        }
    } catch { }
    return $null
}

function Ensure-OutDir {
    if (-not (Test-Path -LiteralPath $OutRoot)) {
        New-Item -ItemType Directory -Path $OutRoot -Force | Out-Null
    }
}

function Add-PopplerToPath {
    param($Tools)
    if ($Tools.poppler) {
        $bin = Split-Path -Parent $Tools.poppler
        if ($env:PATH -notlike "*$bin*") {
            $env:PATH = "$bin;$env:PATH"
        }
    }
}

function Write-Usage {
    @"
minibrain — wrap local upstream tools. not a product.
if you are an agent: read AGENTS.md first.

  minibrain doctor
  minibrain md     <file>
  minibrain hear   <audio|video>
  minibrain digest <youtube-url>
  minibrain shot   <html|url>
  minibrain check  <owner/repo>

optional: -Out <path>  -Lang auto|zh|en  -DryRun (digest: skip local summary)
outputs: $OutRoot
lookup: PATH, ./bin, ./models, MINIBRAIN_TOOLS, AIWF_ROOT
"@ | Write-Host
}

function Invoke-Doctor {
    $t = Get-ToolMap
    $api = Test-OllamaApi
    $rows = @(
        @{ name = 'markitdown';    path = $t.markitdown }
        @{ name = 'whisper';       path = $t.whisper }
        @{ name = 'whisper_model'; path = $t.whisper_model }
        @{ name = 'ffmpeg';        path = $t.ffmpeg }
        @{ name = 'yt-dlp';        path = $t.ytdlp }
        @{ name = 'ollama';        path = $t.ollama }
        @{ name = 'gh';            path = $t.gh }
        @{ name = 'poppler';       path = $t.poppler }
        @{ name = 'edge';          path = $t.edge }
    )
    Write-Host 'minibrain doctor'
    Write-Host 'lookup: PATH -> ./bin ./models -> MINIBRAIN_TOOLS -> AIWF_ROOT'
    Write-Host ('=' * 60)
    $missing = @()
    foreach ($r in $rows) {
        $ok = [bool]$r.path
        $flag = if ($ok) { 'OK     ' } else { 'MISSING' }
        $p = if ($r.path) { $r.path } else { '(not found)' }
        Write-Host ("{0,-14} {1}  {2}" -f $r.name, $flag, $p)
        if (-not $ok) { $missing += $r.name }
    }
    if ($api) {
        Write-Host ("{0,-14} {1}  {2}" -f 'ollama_api', 'OK     ', "http://127.0.0.1:11434  $api")
    } else {
        Write-Host ("{0,-14} {1}  {2}" -f 'ollama_api', 'MISSING', 'http://127.0.0.1:11434 not answering')
        $missing += 'ollama_api'
    }
    Write-Host ('=' * 60)
    if ($missing.Count -eq 0) {
        Write-Host 'all listed binaries present. doctor does not install anything.'
    } else {
        Write-Host ("missing: {0}" -f ($missing -join ', '))
        Write-Host 'doctor does not install. for each missing item:'
        foreach ($name in $missing) {
            $hint = $script:InstallHint[$name]
            if ($hint) { Write-Host ("  - {0}: {1}" -f $name, $hint) }
        }
        Write-Host 'full steps: README.md'
    }
    Write-Host 'this CLI wraps upstream tools; it is not whisper / ollama / gh.'
}

function Require-Tool {
    param($Tools, [string]$Key, [string]$Hint)
    if (-not $Tools[$Key]) {
        $install = $script:InstallHint[$Key]
        $msg = "missing $Key. run: minibrain doctor."
        if ($install) { $msg = "$msg install: $install" }
        elseif ($Hint) { $msg = "$msg $Hint" }
        throw $msg
    }
}

function Invoke-Md {
    param($Tools, [string]$File, [string]$OutPath)
    Require-Tool $Tools 'markitdown'
    if (-not (Test-Path -LiteralPath $File)) { throw "file not found: $File" }
    Ensure-OutDir
    Add-PopplerToPath $Tools
    if (-not $OutPath) {
        $OutPath = Join-Path $OutRoot ([IO.Path]::GetFileNameWithoutExtension($File) + '.md')
    }
    & $Tools.markitdown $File -o $OutPath
    if ($LASTEXITCODE -ne 0) { throw "markitdown exit $LASTEXITCODE" }
    if (-not (Test-Path -LiteralPath $OutPath)) { throw "markitdown produced no file: $OutPath" }
    Write-Host $OutPath
}

function Invoke-Hear {
    param($Tools, [string]$File, [string]$OutPath, [string]$Language)
    Require-Tool $Tools 'whisper'
    Require-Tool $Tools 'whisper_model'
    if (-not (Test-Path -LiteralPath $File)) { throw "file not found: $File" }
    Ensure-OutDir
    $full = [IO.Path]::GetFullPath($File)
    $ext = [IO.Path]::GetExtension($full).ToLowerInvariant()
    $audio = $full
    $videoExt = @('.mp4', '.mkv', '.webm', '.mov', '.avi', '.m4v')
    if ($videoExt -contains $ext) {
        Require-Tool $Tools 'ffmpeg'
        $wav = Join-Path $OutRoot ([IO.Path]::GetFileNameWithoutExtension($full) + '.16k.wav')
        & $Tools.ffmpeg -y -loglevel error -i $full -ar 16000 -ac 1 $wav
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $wav)) {
            throw "ffmpeg extract failed for $full"
        }
        $audio = $wav
    }
    $stem = if ($OutPath) {
        if ($OutPath -match '\.txt$') { $OutPath.Substring(0, $OutPath.Length - 4) } else { $OutPath }
    } else {
        Join-Path $OutRoot ([IO.Path]::GetFileNameWithoutExtension($full))
    }
    $stemDir = Split-Path -Parent $stem
    if ($stemDir -and -not (Test-Path -LiteralPath $stemDir)) {
        New-Item -ItemType Directory -Path $stemDir -Force | Out-Null
    }
    & $Tools.whisper -m $Tools.whisper_model -f $audio -l $Language -otxt -of $stem -np -nt
    $txt = "$stem.txt"
    if (-not (Test-Path -LiteralPath $txt)) { throw "whisper produced no transcript: $txt" }
    Write-Host $txt
}

function Get-YouTubeId {
    param([string]$Url)
    if ($Url -match 'youtu\.be/([A-Za-z0-9_-]{11})') { return $Matches[1] }
    if ($Url -match '[?&]v=([A-Za-z0-9_-]{11})') { return $Matches[1] }
    if ($Url -match '^[A-Za-z0-9_-]{11}$') { return $Url }
    return ''
}

function Invoke-Digest {
    param($Tools, [string]$Url, [string]$OutDir, [switch]$Dry)
    Require-Tool $Tools 'ytdlp'
    Require-Tool $Tools 'ffmpeg'
    Require-Tool $Tools 'whisper'
    Require-Tool $Tools 'whisper_model'
    if ([string]::IsNullOrWhiteSpace($Url)) { throw 'digest needs a YouTube URL' }
    Ensure-OutDir
    $vid = Get-YouTubeId -Url $Url
    if (-not $vid) { $vid = Get-Date -Format 'yyyyMMddHHmmss' }
    $work = if ($OutDir) { $OutDir } else { Join-Path $OutRoot ("digest_{0}" -f $vid) }
    if (-not (Test-Path -LiteralPath $work)) {
        New-Item -ItemType Directory -Path $work -Force | Out-Null
    }
    $rawWav = Join-Path $work 'audio.wav'
    $wav16k = Join-Path $work 'audio_16k.wav'
    $dlArgs = @(
        '--no-playlist',
        '--ffmpeg-location', $Tools.ffmpeg,
        '-f', 'bestaudio',
        '--extract-audio', '--audio-format', 'wav', '--audio-quality', '0',
        '-o', (Join-Path $work 'audio.%(ext)s')
    )
    $node = Get-CommandPath @('node')
    if ($node) {
        $dlArgs = @('--js-runtimes', 'node', '--extractor-args', 'youtube:player_client=web,default') + $dlArgs
    }
    $dlArgs += $Url
    Write-Host "yt-dlp -> $work"
    & $Tools.ytdlp @dlArgs
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $rawWav)) {
        throw "yt-dlp failed (exit=$LASTEXITCODE). work dir: $work"
    }
    & $Tools.ffmpeg -y -loglevel error -i $rawWav -ar 16000 -ac 1 $wav16k
    if (-not (Test-Path -LiteralPath $wav16k)) { throw "ffmpeg 16k resample failed: $work" }
    Remove-Item -LiteralPath $rawWav -Force -ErrorAction SilentlyContinue
    $stem = Join-Path $work 'transcript'
    & $Tools.whisper -m $Tools.whisper_model -f $wav16k -l auto -otxt -of $stem -np -nt
    $txt = "$stem.txt"
    if (-not (Test-Path -LiteralPath $txt)) { throw "whisper produced no transcript: $txt" }
    $md = Join-Path $work 'digest.md'
    $body = Get-Content -LiteralPath $txt -Raw -Encoding utf8
    $summary = $null
    if (-not $Dry) {
        $api = Test-OllamaApi
        $model = if ($api) { Get-OllamaModel } else { $null }
        if ($model) {
            $clip = $body
            if ($clip.Length -gt 12000) { $clip = $clip.Substring(0, 12000) }
            $prompt = @"
用繁體中文消化下面逐字稿。不要編造稿裡沒有的數字或工具。
格式：
- 一句話主旨
- 4-6 個重點
- 有出現的工具或數字
- 一句洞見
逐字稿：
$clip
"@
            try {
                $payload = @{ model = $model; prompt = $prompt; stream = $false } | ConvertTo-Json -Compress -Depth 4
                $resp = Invoke-RestMethod -Uri 'http://127.0.0.1:11434/api/generate' -Method Post -Body $payload -ContentType 'application/json; charset=utf-8' -TimeoutSec 180
                $summary = [string]$resp.response
            } catch {
                Write-Host "ollama summary skipped: $($_.Exception.Message)"
            }
        } else {
            Write-Host 'ollama not up; writing transcript only. install ollama or pass -DryRun.'
        }
    }
    $mdText = if ($summary) {
        @"
# digest $vid

- url: $Url
- model: local ollama

## 摘要

$summary

## 逐字稿

$body
"@
    } else {
        @"
# digest $vid

- url: $Url
- summary: skipped (no ollama or -DryRun)

## 逐字稿

$body
"@
    }
    Set-Content -LiteralPath $md -Value $mdText -Encoding utf8
    Write-Host $md
}

function Invoke-Shot {
    param($Tools, [string]$Src, [string]$OutPath)
    Require-Tool $Tools 'edge'
    Ensure-OutDir
    if (-not $OutPath) { $OutPath = Join-Path $OutRoot 'shot.png' }
    $outDir = Split-Path -Parent $OutPath
    if ($outDir -and -not (Test-Path -LiteralPath $outDir)) {
        New-Item -ItemType Directory -Path $outDir -Force | Out-Null
    }
    $uri = $Src
    if (Test-Path -LiteralPath $Src) {
        $resolved = ([IO.Path]::GetFullPath($Src)) -replace '\\', '/'
        $uri = 'file:///' + $resolved
    }
    if (Test-Path -LiteralPath $OutPath) { Remove-Item -LiteralPath $OutPath -Force }
    & $Tools.edge --headless --disable-gpu --hide-scrollbars --window-size=1280,720 "--screenshot=$OutPath" $uri 2>&1 | Out-Null
    Start-Sleep -Milliseconds 400
    if (-not (Test-Path -LiteralPath $OutPath)) { throw "edge produced no screenshot: $OutPath" }
    Write-Host $OutPath
}

function Invoke-Check {
    param($Tools, [string]$Repo)
    Require-Tool $Tools 'gh'
    if ($Repo -notmatch '^[^/\s]+/[^/\s]+$') {
        throw "check expects owner/repo, got: $Repo"
    }
    $raw = & $Tools.gh api "repos/$Repo" --jq '{full_name:.full_name, stars:.stargazers_count, private:.private, html_url:.html_url, description:.description}' 2>&1
    $code = $LASTEXITCODE
    if ($code -ne 0) {
        Write-Host $raw
        throw "gh api failed (exit $code). if not logged in: gh auth login"
    }
    Write-Host $raw
}

if ([string]::IsNullOrWhiteSpace($Command)) {
    Write-Usage
    exit 0
}

try {
    $tools = Get-ToolMap
    switch ($Command.ToLowerInvariant()) {
        'doctor' { Invoke-Doctor }
        'md' {
            if (-not $Target) { throw 'md needs a file path' }
            Invoke-Md -Tools $tools -File $Target -OutPath $Out
        }
        'hear' {
            if (-not $Target) { throw 'hear needs an audio or video path' }
            Invoke-Hear -Tools $tools -File $Target -OutPath $Out -Language $Lang
        }
        'digest' {
            if (-not $Target) { throw 'digest needs a YouTube URL' }
            Invoke-Digest -Tools $tools -Url $Target -OutDir $Out -Dry:$DryRun
        }
        'shot' {
            if (-not $Target) { throw 'shot needs an html path or URL' }
            Invoke-Shot -Tools $tools -Src $Target -OutPath $Out
        }
        'check' {
            if (-not $Target) { throw 'check needs owner/repo' }
            Invoke-Check -Tools $tools -Repo $Target
        }
        default {
            Write-Usage
            throw "unknown verb: $Command"
        }
    }
} catch {
    Write-Error $_.Exception.Message
    exit 1
}
exit 0
