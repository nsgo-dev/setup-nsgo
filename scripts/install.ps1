# Downloads and verifies the resolved nsgo archive unless the install directory already holds it, and puts nsgo on PATH.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

$Repository = 'nsgo-dev/nsgo'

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

$tag = $env:NSGO_TAG
$asset = $env:NSGO_ASSET
$installDir = $env:NSGO_INSTALL_DIR
$localHit = if ($env:NSGO_LOCAL_HIT) { $env:NSGO_LOCAL_HIT } else { 'false' }
$cacheHit = if ($env:NSGO_CACHE_HIT) { $env:NSGO_CACHE_HIT } else { 'false' }
$source = if ($env:NSGO_SOURCE) { $env:NSGO_SOURCE } else { 'release' }
if (-not $tag -or -not $installDir) { Fail 'NSGO_TAG and NSGO_INSTALL_DIR are required' }
if ($source -ne 'module' -and -not $asset) { Fail 'NSGO_ASSET is required' }

$nsgoBin = Join-Path $installDir 'nsgo.exe'

function Download([string]$Url, [string]$Path) {
    $curlExe = Get-Command 'curl.exe' -ErrorAction SilentlyContinue
    if ($curlExe) {
        & $curlExe.Source --proto '=https' --tlsv1.2 -fsSL --retry 5 --retry-delay 2 --retry-connrefused --connect-timeout 15 $Url -o $Path
        if ($LASTEXITCODE -eq 0) { return }
    }
    for ($attempt = 1; $attempt -le 5; $attempt++) {
        try {
            Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $Path
            return
        } catch {
            if ($attempt -eq 5) { Fail "could not download ${Url}: $_" }
            Start-Sleep -Seconds ($attempt * 2)
        }
    }
}

if (-not (Test-Path -Path $nsgoBin -PathType Leaf) -and $source -eq 'module') {
    # The same build go tool nsgo makes in this module, so its version is the pin and it does not delegate.
    $wd = if ($env:NSGO_WORKING_DIRECTORY) { $env:NSGO_WORKING_DIRECTORY } else { '.' }
    Write-Host "Building nsgo $tag from the module in $wd"
    New-Item -ItemType Directory -Path $installDir -Force | Out-Null
    $tmp = "$nsgoBin.tmp.exe"
    Push-Location $wd
    # go reports downloads on stderr, which Windows PowerShell would otherwise turn into a terminating error; the exit code decides.
    $ErrorActionPreference = 'Continue'
    try {
        & go build -o $tmp 'github.com/nsgo-dev/nsgo/cmd/nsgo'
        $code = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = 'Stop'
        Pop-Location
    }
    if ($code -ne 0) { Fail "could not build github.com/nsgo-dev/nsgo/cmd/nsgo in $wd" }
    Move-Item -Force -Path $tmp -Destination $nsgoBin
} elseif (-not (Test-Path -Path $nsgoBin -PathType Leaf)) {
    $base = "https://github.com/$Repository/releases/download/$tag"
    $tempRoot = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [IO.Path]::GetTempPath() }
    $work = Join-Path $tempRoot ('setup-nsgo-' + [IO.Path]::GetRandomFileName())
    New-Item -ItemType Directory -Path $work -Force | Out-Null
    $extract = $null
    try {
        $archive = Join-Path $work $asset
        $sums = Join-Path $work 'checksums.txt'
        Write-Host "Downloading $base/$asset"
        Download "$base/$asset" $archive
        Download "$base/checksums.txt" $sums

        $expected = $null
        foreach ($line in Get-Content -Path $sums) {
            $fields = -split $line
            if ($fields.Count -ge 2 -and ($fields[1] -eq $asset -or $fields[1] -eq "*$asset")) {
                $expected = $fields[0].ToLowerInvariant()
                break
            }
        }
        if (-not $expected) { Fail "checksums.txt of $tag lists no $asset" }
        $actual = (Get-FileHash -Algorithm SHA256 -Path $archive).Hash.ToLowerInvariant()
        if ($actual -ne $expected) { Fail "SHA-256 mismatch for ${asset}: expected $expected, got $actual" }

        # Extracted beside the install directory: RUNNER_TEMP and the tool cache sit on different drives on hosted runners, and Move-Item cannot move a directory across drives.
        $parent = Split-Path -Parent $installDir
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
        $extract = Join-Path $parent ('.extract-' + [IO.Path]::GetRandomFileName())
        New-Item -ItemType Directory -Path $extract -Force | Out-Null
        # Windows' own tar.exe (bsdtar) reads zip archives far faster than Expand-Archive; Git's GNU tar earlier on PATH does not read zip at all.
        $tarExe = Join-Path $env:SystemRoot 'System32\tar.exe'
        if (Test-Path -Path $tarExe -PathType Leaf) {
            & $tarExe -xf $archive -C $extract
            if ($LASTEXITCODE -ne 0) { Fail "could not extract $asset" }
        } else {
            Expand-Archive -Path $archive -DestinationPath $extract -Force
        }
        if (-not (Test-Path -Path (Join-Path $extract 'nsgo.exe') -PathType Leaf)) { Fail "$asset holds no nsgo.exe" }

        if (Test-Path -Path $installDir) { Remove-Item -Recurse -Force -Path $installDir }
        try {
            Move-Item -Path $extract -Destination $installDir
        } catch {
            # Another job on the same self-hosted runner may have installed the same release meanwhile.
            if (-not (Test-Path -Path $nsgoBin -PathType Leaf)) { Fail "could not install nsgo into ${installDir}: $_" }
        }
    } finally {
        Remove-Item -Recurse -Force -Path $work -ErrorAction SilentlyContinue
        if ($extract) { Remove-Item -Recurse -Force -Path $extract -ErrorAction SilentlyContinue }
    }
} else {
    Write-Host "Using cached nsgo at $installDir"
}

if ($env:GITHUB_PATH) {
    [IO.File]::AppendAllText($env:GITHUB_PATH, "$installDir`n", $Utf8NoBom)
}

# NSGO_NO_DELEGATE keeps nsgo version from running a module's own nsgo when the working directory pins another one.
$env:NSGO_NO_DELEGATE = '1'
$fullVersion = (& $nsgoBin version | Out-String).Trim()
if ($LASTEXITCODE -ne 0) { Fail "nsgo version failed with exit code $LASTEXITCODE" }
Remove-Item Env:NSGO_NO_DELEGATE
Write-Host $fullVersion
$shortVersion = ((-split $fullVersion)[1]) -replace '^v', ''

$effectiveHit = if ($localHit -eq 'true' -or $cacheHit -eq 'true') { 'true' } else { 'false' }

Emit-Output 'version' $shortVersion
Emit-Output 'nsgo-version' $fullVersion
Emit-Output 'cache-hit' $effectiveHit
