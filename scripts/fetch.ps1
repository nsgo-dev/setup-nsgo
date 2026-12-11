# fetch.ps1 list: asks nsgo fetch which pinned archives the targets need, points NSGO_DOWNLOADS_DIR at a directory of the runner's and names the cache for that list.
# fetch.ps1 download: downloads each listed archive the directory does not already hold with its pinned checksum.
param([string]$Mode)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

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

function Get-Sha256([string]$Path) {
    (Get-FileHash -Algorithm SHA256 -Path $Path).Hash.ToLowerInvariant()
}

$workRoot = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [IO.Path]::GetTempPath() }
$list = Join-Path $workRoot 'setup-nsgo-fetch.tsv'

switch ($Mode) {
    'list' {
        $targets = (($env:NSGO_FETCH -split '[\s,]+') | Where-Object { $_ }) -join ','
        if (-not $targets) { Fail 'fetch names no targets' }
        if ($targets -notmatch '^[A-Za-z0-9_,]+$') { Fail "invalid fetch targets '$($env:NSGO_FETCH)'" }

        $nsgoBin = Join-Path $env:NSGO_INSTALL_DIR 'nsgo.exe'
        $dir = if ($env:NSGO_WORKING_DIRECTORY) { $env:NSGO_WORKING_DIRECTORY } else { '.' }
        Push-Location $dir
        try {
            $lines = & $nsgoBin fetch -target $targets
            if ($LASTEXITCODE -ne 0) { Fail "nsgo fetch -target $targets failed" }
        } finally {
            Pop-Location
        }
        $lines = @($lines | Where-Object { $_ })
        [IO.File]::WriteAllText($list, (($lines -join "`n") + "`n"), $Utf8NoBom)

        $toolCache = if ($env:RUNNER_TOOL_CACHE) { $env:RUNNER_TOOL_CACHE } else { $workRoot }
        $downloads = Join-Path $toolCache 'nsgo-downloads'
        New-Item -ItemType Directory -Path $downloads -Force | Out-Null
        if ($env:GITHUB_ENV) {
            [IO.File]::AppendAllText($env:GITHUB_ENV, "NSGO_DOWNLOADS_DIR=$downloads`n", $Utf8NoBom)
        }

        Write-Host "nsgo fetch -target ${targets}: $($lines.Count) archives"
        Emit-Output 'downloads-dir' $downloads
        Emit-Output 'count' ([string]$lines.Count)
        Emit-Output 'cache-key' ('setup-nsgo-downloads-Windows-' + (Get-Sha256 $list).Substring(0, 16))
        Emit-Output 'cache-restore-key' 'setup-nsgo-downloads-Windows-'
    }
    'download' {
        $downloads = $env:NSGO_DOWNLOADS_DIR
        if (-not $downloads) { Fail 'NSGO_DOWNLOADS_DIR is required' }
        if (-not (Test-Path -Path $list -PathType Leaf)) { Fail "no fetch list at $list" }
        $curlExe = Get-Command 'curl.exe' -ErrorAction SilentlyContinue
        foreach ($line in Get-Content -Path $list) {
            if (-not $line) { continue }
            $name, $url, $sum = $line -split "`t"
            if ($name -match '[\\/]' -or $name.StartsWith('.')) { Fail "nsgo fetch listed an unsafe file name '$name'" }
            $file = Join-Path $downloads $name
            if ((Test-Path -Path $file -PathType Leaf) -and (Get-Sha256 $file) -eq $sum) { continue }
            Write-Host "Downloading $url"
            $part = "$file.part"
            if ($curlExe) {
                & $curlExe.Source --proto '=https' --tlsv1.2 -fsSL --retry 5 --retry-delay 2 --retry-connrefused --connect-timeout 15 $url -o $part
                if ($LASTEXITCODE -ne 0) { Fail "could not download $url" }
            } else {
                Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $part
            }
            $actual = Get-Sha256 $part
            if ($actual -ne $sum) {
                Remove-Item -Force -Path $part
                Fail "SHA-256 mismatch for ${name}: expected $sum, got $actual"
            }
            Move-Item -Force -Path $part -Destination $file
        }
    }
    default { Fail 'usage: fetch.ps1 list|download' }
}
