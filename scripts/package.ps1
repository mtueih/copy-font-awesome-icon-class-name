param(
  [ValidateSet("all", "chromium", "firefox")]
  [string]$Target = "all"
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$manifestPath = Join-Path $root "manifest.json"
$manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json
$version = $manifest.version

$outDir = Join-Path $root "web-ext-artifacts"
New-Item -ItemType Directory -Force $outDir | Out-Null

$stageRoot = Join-Path ([IO.Path]::GetTempPath()) ("fa-ext-package-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force $stageRoot | Out-Null

$sharedDirs = @("background-scripts", "content-scripts", "_locales")
$iconFiles = Get-ChildItem (Join-Path $root "icons") -Filter "icon-*.png"
$targets = if ($Target -eq "all") { @("chromium", "firefox") } else { @($Target) }

function Assert-LocaleDescriptions {
  $localesDir = Join-Path $root "_locales"

  foreach ($localeDir in Get-ChildItem $localesDir -Directory) {
    $messagesPath = Join-Path $localeDir.FullName "messages.json"
    $messages = Get-Content $messagesPath -Raw | ConvertFrom-Json
    $description = $messages.extensionDescription.message

    if (-not $description) {
      throw "Locale $($localeDir.Name) 缺少 extensionDescription"
    }

    if ($description.Length -gt 132) {
      throw "Locale $($localeDir.Name) 的 extensionDescription 长度为 $($description.Length)，超过 132 个字符"
    }
  }
}

function New-Stage {
  param([string]$TargetName)

  $stage = Join-Path $stageRoot $TargetName
  New-Item -ItemType Directory -Force $stage | Out-Null

  foreach ($dir in $sharedDirs) {
    Copy-Item -Path (Join-Path $root $dir) -Destination $stage -Recurse
  }

  $stageIcons = Join-Path $stage "icons"
  New-Item -ItemType Directory -Force $stageIcons | Out-Null
  foreach ($icon in $iconFiles) {
    Copy-Item -Path $icon.FullName -Destination $stageIcons
  }

  $targetManifest = $manifest | ConvertTo-Json -Depth 100 | ConvertFrom-Json

  if ($TargetName -eq "chromium") {
    $targetManifest.PSObject.Properties.Remove("browser_specific_settings")
    $targetManifest.background.PSObject.Properties.Remove("scripts")
  } else {
    $targetManifest.background.PSObject.Properties.Remove("service_worker")
  }

  $json = $targetManifest | ConvertTo-Json -Depth 100
  [IO.File]::WriteAllText(
    (Join-Path $stage "manifest.json"),
    $json,
    [Text.UTF8Encoding]::new($false)
  )

  return $stage
}

function New-Package {
  param(
    [string]$Stage,
    [string]$OutputPath
  )

  if (Test-Path $OutputPath) {
    Remove-Item $OutputPath -Force
  }

  Add-Type -AssemblyName System.IO.Compression.FileSystem
  [IO.Compression.ZipFile]::CreateFromDirectory(
    $Stage,
    $OutputPath,
    [IO.Compression.CompressionLevel]::Optimal,
    $false
  )
}

function Assert-Package {
  param(
    [string]$ZipPath,
    [string]$TargetName
  )

  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $zip = [IO.Compression.ZipFile]::OpenRead($ZipPath)
  try {
    $names = @($zip.Entries.FullName)

    if ($names -notcontains "manifest.json") {
      throw "manifest.json 不在 ZIP 根目录"
    }

    if (@($names | Where-Object { $_ -match "^[^/]+/manifest\.json$" }).Count -gt 0) {
      throw "manifest.json 被多套了一层目录"
    }

    $entry = $zip.GetEntry("manifest.json")
    $reader = [IO.StreamReader]::new($entry.Open())
    try {
      $packedManifest = $reader.ReadToEnd() | ConvertFrom-Json
    } finally {
      $reader.Dispose()
    }

    $backgroundKeys = @($packedManifest.background.PSObject.Properties.Name)

    if ($TargetName -eq "chromium") {
      if ($backgroundKeys -contains "scripts") {
        throw "Chromium 包仍包含 background.scripts"
      }
      if ($backgroundKeys -notcontains "service_worker") {
        throw "Chromium 包缺少 background.service_worker"
      }
      if ($packedManifest.PSObject.Properties.Name -contains "browser_specific_settings") {
        throw "Chromium 包仍包含 browser_specific_settings"
      }
    } else {
      if ($backgroundKeys -contains "service_worker") {
        throw "Firefox 包仍包含 background.service_worker"
      }
      if ($backgroundKeys -notcontains "scripts") {
        throw "Firefox 包缺少 background.scripts"
      }
    }

    foreach ($iconPath in $packedManifest.icons.PSObject.Properties.Value) {
      if ($names -notcontains $iconPath) {
        throw "缺少 manifest 引用的图标：$iconPath"
      }
    }

    Write-Host "OK: $ZipPath"
  } finally {
    $zip.Dispose()
  }
}

try {
  Assert-LocaleDescriptions

  foreach ($targetName in $targets) {
    $stage = New-Stage -TargetName $targetName
    $outputPath = Join-Path $outDir "copy-font-awesome-icon-class-name-$version-$targetName.zip"

    New-Package -Stage $stage -OutputPath $outputPath
    Assert-Package -ZipPath $outputPath -TargetName $targetName

    Write-Host "Created: $outputPath"
  }
} finally {
  if (Test-Path $stageRoot) {
    Remove-Item $stageRoot -Recurse -Force
  }
}
