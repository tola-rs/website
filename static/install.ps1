$ErrorActionPreference = "Stop"

$tlsProtocols = [Net.SecurityProtocolType]::Tls12
if ([Enum]::GetNames([Net.SecurityProtocolType]) -contains "Tls13") {
  $tlsProtocols = $tlsProtocols -bor [Net.SecurityProtocolType]::Tls13
}
[Net.ServicePointManager]::SecurityProtocol = $tlsProtocols

$Repo = "tola-rs/tola-ssg"
$RequestedVersion = $env:TOLA_VERSION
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

function Resolve-LatestTag {
  $url = "https://github.com/$Repo/releases/latest"
  $req = [System.Net.HttpWebRequest]::Create($url)
  $req.AllowAutoRedirect = $false
  $req.UserAgent = "tola-installer"
  try {
    $resp = $req.GetResponse()
  } catch [System.Net.WebException] {
    $resp = $_.Exception.Response
  }
  if (-not $resp) {
    throw "Failed to resolve latest release tag from $url"
  }
  $location = $resp.Headers["Location"]
  $resp.Close()
  if (-not $location) {
    throw "No redirect location returned from $url"
  }
  $tag = ($location.TrimEnd("/") -split "/")[-1]
  if (-not $tag -or $tag -eq "latest") {
    throw "Failed to resolve latest release tag from $url"
  }
  return $tag
}

if (-not [Environment]::Is64BitOperatingSystem) {
  throw "Prebuilt Windows binaries require 64-bit Windows (x86_64)."
}

if ($RequestedVersion) {
  $Tag = if ($RequestedVersion.StartsWith("v")) { $RequestedVersion } else { "v$RequestedVersion" }
} else {
  $Tag = Resolve-LatestTag
}

$Version = $Tag.TrimStart("v")
$Target = "x86_64-pc-windows-msvc"
$Archive = "tola-$Version-$Target.zip"
$BaseUrl = "https://github.com/$Repo/releases/download/$Tag"

$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("tola-install-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TmpDir -Force | Out-Null

try {
  $ArchivePath = Join-Path $TmpDir $Archive
  $ChecksumsPath = Join-Path $TmpDir "checksums.txt"

  Write-Host "Downloading Tola $Tag ($Target)..."
  Invoke-WebRequest -Uri "$BaseUrl/$Archive" -OutFile $ArchivePath -UseBasicParsing

  if ($SkipChecksum) {
    Write-Host "Skipping checksum verification (TOLA_SKIP_CHECKSUM=1)"
  } else {
    try {
      Invoke-WebRequest -Uri "$BaseUrl/checksums.txt" -OutFile $ChecksumsPath -UseBasicParsing
    } catch {
      throw "Failed to download checksums.txt (set TOLA_SKIP_CHECKSUM=1 to bypass): $($_.Exception.Message)"
    }

    $expected = Get-Content $ChecksumsPath | ForEach-Object {
      $parts = $_.Trim() -split "\s+"
      if ($parts.Length -ge 2 -and $parts[1].TrimStart("*") -eq $Archive) { $parts[0] }
    } | Select-Object -First 1

    if (-not $expected) {
      throw "Checksum entry not found for $Archive in checksums.txt"
    }

    $actual = (Get-FileHash -Path $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actual -ne $expected.ToLowerInvariant()) {
      throw "Checksum mismatch for $Archive (expected $expected, got $actual)"
    }
  }

  $ExtractDir = Join-Path $TmpDir "extract"
  Expand-Archive -Path $ArchivePath -DestinationPath $ExtractDir -Force

  $Bin = Get-ChildItem -Path $ExtractDir -Recurse -Filter "tola.exe" | Select-Object -First 1
  if (-not $Bin) {
    throw "tola.exe not found in $Archive"
  }

  New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
  $Dest = Join-Path $InstallDir "tola.exe"
  Copy-Item -Path $Bin.FullName -Destination $Dest -Force

  Write-Host "Installed to $Dest"
  & $Dest --version

  $PathEntries = @()
  if ($env:PATH) {
    $PathEntries = ($env:PATH -split ";") | ForEach-Object { $_.TrimEnd("\") }
  }
  if ($PathEntries -notcontains $InstallDir.TrimEnd("\")) {
    Write-Host ""
    Write-Host "Add $InstallDir to your PATH to run ``tola`` directly:"
    Write-Host "  `$u = [Environment]::GetEnvironmentVariable('Path', 'User'); [Environment]::SetEnvironmentVariable('Path', (`"$InstallDir`", `$u | Where-Object { `$_ }) -join ';', 'User')"
  }
} finally {
  Remove-Item -Path $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
}
