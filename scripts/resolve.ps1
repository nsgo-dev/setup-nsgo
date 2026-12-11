# Resolves the requested NSGo release to a tag, the asset for this runner and the install directory and cache keys, without downloading anything.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Repository = 'nsgo-dev/nsgo'
$Module = 'github.com/nsgo-dev/nsgo'

function Fail([string]$Message) {
    Write-Output "::error::setup-nsgo: $Message"
    exit 1
}

$Utf8NoBom = New-Object Text.UTF8Encoding($false)

function Emit-Output([string]$Key, [string]$Value) {
    if ($env:GITHUB_OUTPUT) {
        [IO.File]::AppendAllText($env:GITHUB_OUTPUT, "$Key=$Value`n", $Utf8NoBom)
    }
}

# ---- 1. Host platform, as the release archives name it ----
$arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
switch ($arch) {
    'AMD64' { $platform = 'windows_amd64' }
    'ARM64' { $platform = 'windows_arm64' }
    default { Fail "no prebuilt nsgo for Windows $arch" }
}

# ---- 2. Requested version ----
$rawVersion = if ($env:NSGO_INPUT_VERSION) { $env:NSGO_INPUT_VERSION.Trim() } else { '' }
if (-not $rawVersion) {
    $rawVersion = if ($env:NSGO_ACTION_REF -eq 'nightly') { 'nightly' } else { 'stable' }
}

# Get-ReleasePage returns one page of published releases, newest first.
function Get-ReleasePage([int]$Page) {
    $headers = @{
        'Accept'               = 'application/vnd.github+json'
        'X-GitHub-Api-Version' = '2022-11-28'
        'User-Agent'           = 'nsgo-dev/setup-nsgo'
    }
    if ($env:NSGO_GITHUB_TOKEN) {
        $headers['Authorization'] = "Bearer $($env:NSGO_GITHUB_TOKEN)"
    }
    $uri = "https://api.github.com/repos/$Repository/releases?per_page=100&page=$Page"
    for ($attempt = 1; $attempt -le 5; $attempt++) {
        try {
            return @(Invoke-RestMethod -Uri $uri -Headers $headers -TimeoutSec 15 | ForEach-Object { $_ } | Where-Object { -not $_.draft })
        } catch {
            if ($attempt -eq 5) { Fail "could not list the releases of $Repository while resolving '$rawVersion': $_" }
            Start-Sleep -Seconds $attempt
        }
    }
}

function Resolve-LatestStable {
    for ($attempt = 1; $attempt -le 5; $attempt++) {
        $location = $null
        try {
            $request = [Net.HttpWebRequest]::Create("https://github.com/$Repository/releases/latest")
            $request.Method = 'HEAD'
            $request.AllowAutoRedirect = $false
            $request.Timeout = 15000
            $response = $request.GetResponse()
            try { $location = $response.Headers['Location'] } finally { $response.Close() }
        } catch {
            if ($_.Exception.Response) { $location = $_.Exception.Response.Headers['Location'] }
        }
        if ($location -match '/releases/tag/([^/?#]+)$') { return $Matches[1] }
        if ($attempt -lt 5) { Start-Sleep -Seconds $attempt }
    }
    Fail "could not resolve the latest NSGo release from https://github.com/$Repository/releases/latest"
}

# Nightly builds are prereleases tagged vX.Y.Z-nightly.YYYYMMDD; the API lists the newest first.
function Resolve-Nightly {
    for ($page = 1; $page -le 3; $page++) {
        $releases = Get-ReleasePage $page
        if ($releases.Count -eq 0) { break }
        foreach ($r in $releases) {
            if ($r.prerelease -and $r.tag_name -match '-nightly\.') { return [string]$r.tag_name }
        }
    }
    Fail 'no nightly NSGo release found'
}

# Resolve-Partial returns the highest release X.Y.Z under the prefix X or X.Y; every page is read, since a patch release of an older line can be listed after newer ones.
function Resolve-Partial([string]$Prefix) {
    $rest = if ($Prefix.Contains('.')) { '\.\d+$' } else { '\.\d+\.\d+$' }
    $pattern = '^v' + [Regex]::Escape($Prefix) + $rest
    $matched = @()
    for ($page = 1; $page -le 5; $page++) {
        $releases = Get-ReleasePage $page
        $matched += @($releases | Where-Object { -not $_.prerelease -and $_.tag_name -match $pattern })
        if ($releases.Count -lt 100) { break }
    }
    $best = $matched | Sort-Object -Descending -Property @{ Expression = { [version]($_.tag_name -replace '^v', '') } } | Select-Object -First 1
    if ($best) { return [string]$best.tag_name }
    Fail "no NSGo release found matching '$rawVersion'"
}

# Get-GoModPin returns what nsgo's own delegation (cmd/nsgo/delegate.go) reads from the module in the working directory: the required version, and the module path and version of the replacement for the required one or for every version, empty where there is none; a replacement by a directory has a path but no version.
function Get-GoModPin {
    $dir = if ($env:NSGO_WORKING_DIRECTORY) { $env:NSGO_WORKING_DIRECTORY } else { '.' }
    $gomod = Join-Path $dir 'go.mod'
    if (-not (Test-Path -Path $gomod -PathType Leaf)) { Fail "version 'go.mod' needs $gomod" }
    $block = ''
    $required = ''
    $replaces = @()
    foreach ($raw in Get-Content -Path $gomod) {
        $line = ($raw -replace '//.*$', '').Trim()
        if ($line -match '^(require|replace)\s*\($') { $block = $Matches[1]; continue }
        if ($block -and $line -eq ')') { $block = ''; continue }
        $kind = $block
        if ($line -match '^(require|replace)\s+(.*)$') { $kind = $Matches[1]; $line = $Matches[2] }
        $fields = @(-split $line)
        if ($fields.Count -lt 2 -or $fields[0] -ne $Module) { continue }
        if ($kind -eq 'require' -and $fields[1] -like 'v*') { $required = $fields[1] }
        if ($kind -eq 'replace') {
            $arrow = if ($fields[1] -eq '=>') { 1 } else { 2 }
            $old = if ($arrow -eq 1) { '' } else { $fields[1] }
            $newPath = if ($fields.Count -gt $arrow + 1) { $fields[$arrow + 1] } else { '' }
            $newVersion = if ($fields.Count -gt $arrow + 2) { $fields[$arrow + 2] } else { '' }
            $replaces += , @($old, $newPath, $newVersion)
        }
    }
    foreach ($r in $replaces) {
        if ($r[0] -eq '' -or $r[0] -eq $required) {
            return @{ Required = $required; Path = $r[1]; Version = $r[2] }
        }
    }
    return @{ Required = $required; Path = ''; Version = '' }
}

function Get-Channel([string]$Tag) {
    if ($Tag -match '-nightly\.') { 'nightly' } else { 'stable' }
}

$exactPattern = '^v?\d+\.\d+\.\d+(-[0-9A-Za-z.-]+)?$'
# A pseudo-version names a commit, which has no prebuilt release.
$pseudoPattern = '\d{14}-[0-9a-f]{12}$'

$source = 'release'
$moduleCacheable = $false

switch -Regex ($rawVersion) {
    '^(stable|latest)$' {
        $channel = 'stable'
        $tag = Resolve-LatestStable
        break
    }
    '^nightly$' {
        $channel = 'nightly'
        $tag = Resolve-Nightly
        break
    }
    '^go\.mod$' {
        $pin = Get-GoModPin
        if (-not $pin.Required -and -not $pin.Path) { Fail "go.mod does not require $Module" }
        $pinned = if ($pin.Path) { $pin.Version } else { $pin.Required }
        if (($pin.Path -and $pin.Path -ne $Module) -or -not $pinned -or $pinned -match $pseudoPattern -or $pinned -notmatch $exactPattern) {
            # No prebuilt release: a commit, a fork or a directory. The module's own nsgo is built, as go tool nsgo would build it, so nsgo runs without delegating.
            $source = 'module'
            $channel = 'module'
            if ($pinned) { $tag = $pinned; $moduleCacheable = $true } else { $tag = 'directory' }
        } else {
            $tag = $pinned
            $channel = Get-Channel $tag
        }
        break
    }
    default {
        if ($rawVersion -match $exactPattern) {
            # Exact version: resolved without a network call.
            $tag = 'v' + ($rawVersion -replace '^v', '')
            $channel = Get-Channel $tag
        } elseif ($rawVersion -match '^v?\d+(\.\d+)?$') {
            $channel = 'stable'
            $tag = Resolve-Partial ($rawVersion -replace '^v', '')
        } else {
            Fail "invalid version '$rawVersion': expected 'stable', 'nightly', 'go.mod', a partial version such as '0.6', or a release such as 'v0.6.0'"
        }
    }
}

# ---- 3. Install directory and cache key ----
$toolCache = if ($env:RUNNER_TOOL_CACHE) { $env:RUNNER_TOOL_CACHE } elseif ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [IO.Path]::GetTempPath() }
$asset = ''
if ($source -eq 'module') {
    if (-not (Get-Command 'go' -ErrorAction SilentlyContinue)) {
        Fail "go.mod pins nsgo at $tag, which has no prebuilt release, so setup-nsgo builds it with Go: set up Go first (actions/setup-go)"
    }
    if ($moduleCacheable) {
        # The binary depends on the pin, the versions go.sum resolves and the Go that compiles it.
        $wd = if ($env:NSGO_WORKING_DIRECTORY) { $env:NSGO_WORKING_DIRECTORY } else { '.' }
        Push-Location $wd
        try { $goVersion = (& go env GOVERSION | Out-String).Trim() } finally { Pop-Location }
        $text = $goVersion + "`n"
        foreach ($f in 'go.mod', 'go.sum') {
            $path = Join-Path $wd $f
            if (Test-Path -Path $path -PathType Leaf) { $text += [IO.File]::ReadAllText($path) }
        }
        $sha = [Security.Cryptography.SHA256]::Create()
        $fingerprint = (-join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($text)) | ForEach-Object { $_.ToString('x2') })).Substring(0, 16)
        $installDir = Join-Path (Join-Path (Join-Path $toolCache 'nsgo') "module-$fingerprint") $platform
        $cacheKey = "setup-nsgo-$platform@$tag@$fingerprint"
    } else {
        # A directory's contents change without the version changing, so its build is not cached; Go's own build cache still serves it.
        $tempRoot = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [IO.Path]::GetTempPath() }
        $installDir = Join-Path (Join-Path $tempRoot 'setup-nsgo-module') $platform
        if (Test-Path -Path $installDir) { Remove-Item -Recurse -Force -Path $installDir }
        $cacheKey = ''
    }
    Write-Host "Resolved NSGo $tag, built from the module ($platform)"
} else {
    $version = $tag -replace '^v', ''
    $asset = "nsgo_${version}_${platform}.zip"
    $installDir = Join-Path (Join-Path (Join-Path $toolCache 'nsgo') $tag) $platform
    $cacheKey = "setup-nsgo-$platform@$tag"
    Write-Host "Resolved NSGo $tag ($channel, $platform)"
}
$localHit = if (Test-Path -Path (Join-Path $installDir 'nsgo.exe') -PathType Leaf) { 'true' } else { 'false' }

Emit-Output 'tag' $tag
Emit-Output 'channel' $channel
Emit-Output 'platform' $platform
Emit-Output 'asset' $asset
Emit-Output 'install-dir' $installDir
Emit-Output 'cache-key' $cacheKey
Emit-Output 'local-hit' $localHit
Emit-Output 'source' $source
