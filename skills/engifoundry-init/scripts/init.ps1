param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("init", "check")]
  [string]$Command,
  [string]$ProjectRoot = "."
)

$ErrorActionPreference = "Stop"

function Write-Stderr {
  param([string]$Message)
  [Console]::Error.WriteLine($Message)
}

if (-not (Test-Path -LiteralPath $ProjectRoot -PathType Container)) {
  Write-Output "status: blocked"
  Write-Stderr "project root is not a directory: $ProjectRoot"
  exit 1
}

$ProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
$SkillRoot = Split-Path -Parent $PSScriptRoot
$WorkspaceTemplate = Join-Path $SkillRoot "references/workspace.md"
$TemplateRoot = Join-Path $SkillRoot "references/templates"
$RootConfig = Join-Path $ProjectRoot "engifoundry.config.json"
$DataRoot = Join-Path $ProjectRoot ".engifoundry"

$CoreDirectories = @(".engifoundry", ".engifoundry/templates")
$CoreTemplates = [ordered]@{
  ".engifoundry/workspace.md" = $WorkspaceTemplate
  ".engifoundry/initialization.json" = (Join-Path $TemplateRoot "initialization.json")
  ".engifoundry/templates/handoff.md" = (Join-Path $TemplateRoot "handoff.md")
  "engifoundry.config.json" = (Join-Path $TemplateRoot "engifoundry.config.json")
}

function Test-Scaffold {
  $errors = @()
  foreach ($relative in $CoreDirectories) {
    $directory = Join-Path $ProjectRoot $relative
    if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
      $errors += "missing directory: $directory"
    }
  }
  foreach ($relative in $CoreTemplates.Keys) {
    $file = Join-Path $ProjectRoot $relative
    if (-not (Test-Path -LiteralPath $file -PathType Leaf) -or (Get-Item -LiteralPath $file).Length -eq 0) {
      $errors += "missing or empty file: $file"
    }
  }
  $initialization = Join-Path $DataRoot "initialization.json"
  if (Test-Path -LiteralPath $initialization -PathType Leaf) {
    try {
      if ((Get-Content -LiteralPath $initialization -Raw | ConvertFrom-Json).status -ne "complete") {
        $errors += "initialization is not complete: $initialization"
      }
    }
    catch {
      $errors += "invalid initialization record: $initialization"
    }
  }
  return $errors
}

if ($Command -eq "check") {
  $errors = @(Test-Scaffold)
  if ($errors.Count -eq 0) {
    Write-Output "status: ok"
    exit 0
  }
  Write-Output "status: failed"
  $errors | ForEach-Object { Write-Stderr $_ }
  exit 1
}

$Staging = Join-Path $ProjectRoot ".engifoundry-init.lock"
try {
  New-Item -ItemType Directory -Path $Staging | Out-Null
}
catch {
  Write-Output "status: blocked"
  Write-Stderr $_
  exit 1
}

$CreatedDirectories = [Collections.Generic.List[string]]::new()
$InstalledFiles = [Collections.Generic.List[string]]::new()
$Committed = $false
try {
  if ((Test-Path -LiteralPath $RootConfig -PathType Leaf) -and @(Test-Scaffold).Count -eq 0) {
    Write-Output "status: ok"
    exit 0
  }

  foreach ($relative in $CoreDirectories) {
    $path = Join-Path $ProjectRoot $relative
    $item = Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue
    if ($item -and (-not $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint))) {
      Write-Output "status: blocked"
      Write-Stderr "path already exists: $path"
      exit 1
    }
  }
  foreach ($relative in $CoreTemplates.Keys) {
    $path = Join-Path $ProjectRoot $relative
    if (Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue) {
      Write-Output "status: blocked"
      Write-Stderr "path already exists: $path"
      exit 1
    }
    $template = $CoreTemplates[$relative]
    if (-not (Test-Path -LiteralPath $template -PathType Leaf) -or (Get-Item -LiteralPath $template).Length -eq 0) {
      throw "missing or empty template: $template"
    }
  }

  foreach ($relative in $CoreDirectories) {
    New-Item -ItemType Directory -Path (Join-Path $Staging $relative) | Out-Null
    $path = Join-Path $ProjectRoot $relative
    if (-not (Test-Path -LiteralPath $path -PathType Container)) {
      New-Item -ItemType Directory -Path $path | Out-Null
      $CreatedDirectories.Insert(0, $path)
    }
  }
  foreach ($relative in $CoreTemplates.Keys) {
    Copy-Item -LiteralPath $CoreTemplates[$relative] -Destination (Join-Path $Staging $relative)
  }
  foreach ($relative in $CoreTemplates.Keys) {
    $path = Join-Path $ProjectRoot $relative
    Move-Item -LiteralPath (Join-Path $Staging $relative) -Destination $path
    $InstalledFiles.Add($path)
  }

  $errors = @(Test-Scaffold)
  if ($errors.Count -gt 0) {
    throw ($errors -join [Environment]::NewLine)
  }
  $Committed = $true
  Write-Output "status: ok"
  exit 0
}
catch {
  Write-Output "status: failed"
  Write-Stderr $_
  exit 1
}
finally {
  if (-not $Committed) {
    foreach ($file in $InstalledFiles) {
      Remove-Item -LiteralPath $file -Force
    }
    foreach ($directory in $CreatedDirectories) {
      if (-not (Get-ChildItem -LiteralPath $directory -Force)) {
        Remove-Item -LiteralPath $directory
      }
    }
  }
  Remove-Item -LiteralPath $Staging -Recurse -Force
}
