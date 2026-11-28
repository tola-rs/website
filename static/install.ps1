$ErrorActionPreference = "Stop"

$tlsProtocols = [Net.SecurityProtocolType]::Tls12
if ([Enum]::GetNames([Net.SecurityProtocolType]) -contains "Tls13") {
  $tlsProtocols = $tlsProtocols -bor [Net.SecurityProtocolType]::Tls13
}
[Net.ServicePointManager]::SecurityProtocol = $tlsProtocols

$GitHubReleases = "https://github.com/tola-rs/tola-ssg/releases/download"
$DownloadBase = if ($env:TOLA_DOWNLOAD_BASE_URL) {
  $env:TOLA_DOWNLOAD_BASE_URL.TrimEnd('/')
} else {
  "https://releases.tola.build"
}
$UseGitHub = $DownloadBase -ceq $GitHubReleases
$SkipChecksum = $env:TOLA_SKIP_CHECKSUM -eq "1"

if ($env:TOLA_INSTALL_DIR) {
  $InstallDir = $env:TOLA_INSTALL_DIR
} elseif ($HOME) {
  $InstallDir = Join-Path $HOME ".local\bin"
} elseif ($env:USERPROFILE) {
  $InstallDir = Join-Path $env:USERPROFILE ".local\bin"
} else {
  throw "Neither HOME nor USERPROFILE is set; set TOLA_INSTALL_DIR explicitly."
}

function Receive-ReleaseFile([string]$Uri, [string]$Destination) {
  $options = @{ Uri = $Uri; OutFile = $Destination; UseBasicParsing = $true; TimeoutSec = 30 }
  if ($PSVersionTable.PSVersion -ge [version]'7.4') {
    $options.OperationTimeoutSeconds = 30
  }
  for ($attempt = 1; $attempt -le 3; $attempt++) {
    try {
      Invoke-WebRequest @options
      return
    } catch {
      $status = [int]$_.Exception.Response.StatusCode
      if ($attempt -eq 3 -or ($status -ge 400 -and $status -lt 500 -and $status -notin 408, 429)) {
        $name = [IO.Path]::GetFileName($Destination)
        throw "Failed to download $name. $($_.Exception.Message)"
      }
      Start-Sleep -Seconds 1
    }
  }
}

function Get-TolaVersion([string[]]$Output) {
  if ($Output -and $Output[0] -cmatch '^tola (\S+)$') {
    return $Matches[1]
  }
}

function ConvertTo-SemVer([string]$Value) {
  if ($Value -cnotmatch '\A(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?(\+[0-9A-Za-z-]+(\.[0-9A-Za-z-]+)*)?\z') {
    return
  }

  $withoutMetadata = ($Value -split '\+', 2)[0]
  $core, $suffix = $withoutMetadata -split '-', 2
  $prerelease = @()
  if ($suffix) {
    $prerelease = $suffix.Split('.')
    foreach ($identifier in $prerelease) {
      if ($identifier -cmatch '\A0[0-9]+\z') { return }
    }
  }
  return @{ Core = $core.Split('.'); Prerelease = $prerelease }
}

function Compare-VersionNumber([string]$Left, [string]$Right) {
  $order = $Left.Length.CompareTo($Right.Length)
  if ($order) { return $order }
  return [string]::CompareOrdinal($Left, $Right)
}

function Compare-SemVer([hashtable]$Left, [hashtable]$Right) {
  for ($i = 0; $i -lt 3; $i++) {
    $order = Compare-VersionNumber $Left.Core[$i] $Right.Core[$i]
    if ($order) { return $order }
  }

  $leftCount = $Left.Prerelease.Count
  $rightCount = $Right.Prerelease.Count
  if ($leftCount -eq 0 -or $rightCount -eq 0) { return $rightCount.CompareTo($leftCount) }
  for ($i = 0; $i -lt $leftCount -and $i -lt $rightCount; $i++) {
    $leftId = $Left.Prerelease[$i]
    $rightId = $Right.Prerelease[$i]
    $leftNumber = $leftId -cmatch '\A[0-9]+\z'
    $rightNumber = $rightId -cmatch '\A[0-9]+\z'
    if ($leftNumber -ne $rightNumber) { return [int]$rightNumber - [int]$leftNumber }
    if ($leftNumber) {
      $order = Compare-VersionNumber $leftId $rightId
    } else {
      $order = [string]::CompareOrdinal($leftId, $rightId)
    }
    if ($order) { return $order }
  }
  return $leftCount.CompareTo($rightCount)
}

function Get-InstallTarget([string]$Path) {
  $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
  if ($item -and ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint))) {
    throw "Installation target must be a regular file: $Path"
  }
  return $item
}

function Show-InstallPath {
  $activeTola = Get-Command tola -CommandType Application -ErrorAction SilentlyContinue
  if ($activeTola.Path -eq $Dest) { return }
  if ($activeTola) {
    Write-Warning "PATH currently selects $($activeTola.Path) when you run tola"
  }
  $quotedDir = $InstallDir.Replace("'", "''")
  Write-Host ""
  Write-Host "Put $InstallDir first in PATH to run this installation."
  Write-Host "In the current PowerShell session, run the following command."
  Write-Host "  `$env:Path = '$quotedDir;' + `$env:Path"
}

function Skip-CurrentInstall([hashtable]$ReleaseVersion) {
  if ($env:TOLA_VERSION -or -not [IO.File]::Exists($Dest)) { return $false }
  try {
    $output = & $Dest --version 2>$null
    if ($LASTEXITCODE -ne 0) { return $false }
  } catch {
    return $false
  }

  $installedVersion = Get-TolaVersion $output
  $installed = ConvertTo-SemVer $installedVersion
  if (-not $installed) { return $false }
  $order = Compare-SemVer $installed $ReleaseVersion
  if ($order -lt 0) { return $false }
  if ($order -eq 0) {
    Write-Host "Tola $installedVersion is already installed at $Dest"
  } else {
    Write-Host "Tola $installedVersion at $Dest is newer than $Version"
  }
  Show-InstallPath
  return $true
}

if (-not [Environment]::Is64BitOperatingSystem) {
  throw "Prebuilt Windows binaries require 64-bit Windows (x86_64)."
}

$InstallDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($InstallDir)
$Dest = Join-Path $InstallDir "tola.exe"
Get-InstallTarget $Dest | Out-Null
if ($DownloadBase -cnotmatch '^https://[^/]+') {
  throw "TOLA_DOWNLOAD_BASE_URL must be an HTTPS URL."
}

$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("tola-install-" + [System.Guid]::NewGuid().ToString("N"))
$StageDir = $null
[IO.Directory]::CreateDirectory($TmpDir) | Out-Null

try {
  $Version = $env:TOLA_VERSION
  if (-not $Version) {
    if ($UseGitHub) { throw "Set TOLA_VERSION when downloading from GitHub Releases." }
    $latestPath = Join-Path $TmpDir "latest.txt"
    Receive-ReleaseFile "$DownloadBase/latest.txt" $latestPath
    $Version = [IO.File]::ReadAllText($latestPath).TrimEnd("`r", "`n")
  }
  $Version = $Version -creplace '^v', ''
  $ReleaseVersion = ConvertTo-SemVer $Version
  if (-not $ReleaseVersion) { throw "Invalid Tola version: $Version" }
  if (Skip-CurrentInstall $ReleaseVersion) { return }

  $Tag = "v$Version"
  $Target = "x86_64-pc-windows-msvc"
  Write-Host "Downloading Tola $Tag ($Target)..."
  $ArchiveVersion = $Version -creplace '\+.*$', ''
  $Archive = "tola-$ArchiveVersion-$Target.zip"
  $ArchivePath = Join-Path $TmpDir $Archive
  $ReleaseUrl = "$DownloadBase/$Tag"
  $ArchiveUrl = "$ReleaseUrl/$Archive"
  if (-not $UseGitHub -or -not $SkipChecksum) {
    $ChecksumsPath = Join-Path $TmpDir "checksums.txt"
    Receive-ReleaseFile "$ReleaseUrl/checksums.txt" $ChecksumsPath
    $expected = Get-Content -LiteralPath $ChecksumsPath | ForEach-Object {
      $parts = $_.Trim() -split "\s+"
      if ($parts.Length -ge 2 -and $parts[1].TrimStart("*") -ceq $Archive -and $parts[0] -cmatch '^[0-9a-fA-F]{64}$') {
        $parts[0].ToLowerInvariant()
      }
    } | Select-Object -First 1
    if (-not $expected) { throw "Checksum entry not found for $Archive in checksums.txt." }
    if (-not $UseGitHub) { $ArchiveUrl = "$ReleaseUrl/$expected/$Archive" }
  }

  Receive-ReleaseFile $ArchiveUrl $ArchivePath
  if ($SkipChecksum) {
    Write-Host "Skipping checksum verification (TOLA_SKIP_CHECKSUM=1)"
  } else {
    $actual = (Get-FileHash -LiteralPath $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -cne $expected) {
      throw "Checksum mismatch for $Archive (expected $expected, got $actual)"
    }
  }

  $ExtractDir = Join-Path $TmpDir "extract"
  Expand-Archive -LiteralPath $ArchivePath -DestinationPath $ExtractDir -Force

  $Bin = Get-ChildItem -LiteralPath $ExtractDir -Recurse -File -Filter "tola.exe" | Select-Object -First 1
  if (-not $Bin) {
    throw "tola.exe not found in $Archive"
  }

  $StageDir = Join-Path $InstallDir (".tola-install-" + [Guid]::NewGuid().ToString("N"))
  [IO.Directory]::CreateDirectory($StageDir) | Out-Null
  $stagedBinary = Join-Path $StageDir "tola.exe"
  Copy-Item -LiteralPath $Bin.FullName -Destination $stagedBinary
  try {
    $versionOutput = & $stagedBinary --version
    if ($LASTEXITCODE -ne 0) { throw "Exited with code $LASTEXITCODE" }
  } catch {
    throw "Downloaded Tola $Tag could not run on $Target. $($_.Exception.Message)"
  }
  $actualVersion = Get-TolaVersion $versionOutput
  if ($actualVersion -cne $Version) {
    if (-not $actualVersion) { $actualVersion = "unknown version" }
    throw "Expected Tola $Version, got $actualVersion"
  }

  # Recheck in case another installer finished during the download.
  $existing = Get-InstallTarget $Dest
  if (Skip-CurrentInstall $ReleaseVersion) { return }
  $backup = Join-Path $StageDir "previous-tola.exe"
  try {
    if ($existing) {
      [IO.File]::Replace($stagedBinary, $Dest, $backup)
    } else {
      [IO.File]::Move($stagedBinary, $Dest)
    }
  } catch {
    $failure = $_.Exception.Message
    if ([IO.File]::Exists($backup)) {
      if (-not (Test-Path -LiteralPath $Dest)) {
        try { [IO.File]::Move($backup, $Dest) } catch { $failure += " $($_.Exception.Message)" }
      }
      if ([IO.File]::Exists($backup)) {
        $StageDir = $null
        throw "Could not replace $Dest. The previous executable is at $backup. $failure"
      }
    }
    throw "Could not install to $Dest. $failure"
  }

  Write-Host "Tola installed successfully at $Dest"
  Show-InstallPath
} finally {
  if ($StageDir) { Remove-Item -LiteralPath $StageDir -Recurse -Force -ErrorAction SilentlyContinue }
  Remove-Item -LiteralPath $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
}
