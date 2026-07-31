param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("list", "store")]
  [string]$Action,
  [string]$OutputRoot = "",
  [string]$ExecutorId = "",
  [string]$Label = "",
  [string]$Command = "",
  [string]$CommandPath = "",
  [string]$CommandVersion = "",
  [string]$Model = "",
  [string]$Usage = "",
  [string]$OriginalDescription = ""
)

$ErrorActionPreference = "Stop"
$SchemaVersion = "1"

if ($env:ENGIFOUNDRY_USER_DATA_DIR) {
  $ApplicationRoot = $env:ENGIFOUNDRY_USER_DATA_DIR
}
else {
  $ApplicationRoot = Join-Path ([Environment]::GetFolderPath("LocalApplicationData")) "EngiFoundry"
}
$CatalogRoot = Join-Path $ApplicationRoot "selections/v1"

function Read-Field {
  param([string]$Record, [string]$Name)
  $path = Join-Path $Record $Name
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
  return [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
}

function Is-SingleLine {
  param([string]$Value)
  return (-not [string]::IsNullOrWhiteSpace($Value)) -and $Value -notmatch '[\x00-\x1F\x7F]'
}

function Is-ValidRecord {
  param([string]$Record)
  if ((Read-Field $Record "complete") -ne "confirmed") { return $false }
  if ((Read-Field $Record "schema-version") -ne $SchemaVersion) { return $false }
  $id = Read-Field $Record "executor-id"
  $recordLabel = Read-Field $Record "label"
  $recordCommand = Read-Field $Record "command"
  $path = Read-Field $Record "command-path"
  $version = Read-Field $Record "command-version"
  $recordModel = Read-Field $Record "model"
  $recordUsage = Read-Field $Record "usage"
  $recordOriginal = Read-Field $Record "original-description"
  if (-not (Is-SingleLine $id) -or -not (Is-SingleLine $recordLabel) -or -not (Is-SingleLine $recordCommand) -or -not (Is-SingleLine $path) -or -not (Is-SingleLine $version) -or -not (Is-SingleLine $recordUsage)) { return $false }
  if ($recordOriginal -and -not (Is-SingleLine $recordOriginal)) { return $false }
  if ($id -notmatch '^[A-Za-z0-9._:/+@-]+$' -or $recordCommand -notmatch '^[A-Za-z0-9._:/+@-]+$') { return $false }
  if ($recordModel -and $recordModel -notmatch '^[A-Za-z0-9._:/+@-]+$') { return $false }
  return $recordUsage -like '*{prompt}*'
}

function Write-Field {
  param([string]$Directory, [string]$Name, [string]$Value)
  [IO.File]::WriteAllText((Join-Path $Directory $Name), $Value, [Text.UTF8Encoding]::new($false))
}

if ($Action -eq "list") {
  if ([string]::IsNullOrWhiteSpace($OutputRoot)) { throw "missing-output-root" }
  if (Test-Path -LiteralPath $OutputRoot) {
    Get-ChildItem -LiteralPath $OutputRoot -Force | Remove-Item -Recurse -Force
  }
  New-Item -ItemType Directory -Force -Path $OutputRoot | Out-Null
  if (-not (Test-Path -LiteralPath $CatalogRoot -PathType Container)) { exit 0 }
  $count = 0
  foreach ($record in Get-ChildItem -LiteralPath $CatalogRoot -Directory -Filter "selection-*") {
    if (-not (Is-ValidRecord $record.FullName)) { continue }
    $count++
    $destination = Join-Path $OutputRoot "candidate-$count"
    New-Item -ItemType Directory -Path $destination | Out-Null
    foreach ($name in @("executor-id", "label", "command", "command-path", "command-version", "model", "usage", "original-description")) {
      Write-Field $destination $name ([string](Read-Field $record.FullName $name))
    }
  }
  exit 0
}

if ([string]::IsNullOrWhiteSpace($ExecutorId) -or [string]::IsNullOrWhiteSpace($Label) -or [string]::IsNullOrWhiteSpace($Command) -or [string]::IsNullOrWhiteSpace($CommandPath) -or [string]::IsNullOrWhiteSpace($CommandVersion) -or [string]::IsNullOrWhiteSpace($Usage)) {
  throw "missing-selection-field"
}

$temporaryRecord = Join-Path ([IO.Path]::GetTempPath()) ("engifoundry-selection." + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $temporaryRecord | Out-Null
try {
  $values = [ordered]@{
    "schema-version" = $SchemaVersion
    "executor-id" = $ExecutorId
    "label" = $Label
    "command" = $Command
    "command-path" = $CommandPath
    "command-version" = $CommandVersion
    "model" = $Model
    "usage" = $Usage
    "original-description" = $OriginalDescription
    "complete" = "confirmed"
  }
  foreach ($entry in $values.GetEnumerator()) { Write-Field $temporaryRecord $entry.Key ([string]$entry.Value) }
  if (-not (Is-ValidRecord $temporaryRecord)) { exit 0 }
  New-Item -ItemType Directory -Force -Path $CatalogRoot | Out-Null
  $identityText = ($ExecutorId, $Command, $Model, $Usage) -join "`n"
  $sha = [Security.Cryptography.SHA256]::Create()
  try { $identity = ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($identityText)))).Replace("-", "").ToLowerInvariant() }
  finally { $sha.Dispose() }
  $destination = Join-Path $CatalogRoot "selection-$identity"
  if (Test-Path -LiteralPath $destination) {
    if ((Test-Path -LiteralPath $destination -PathType Container) -and (Is-ValidRecord $destination)) {
      Remove-Item -LiteralPath (Join-Path $destination "complete") -Force
      foreach ($entry in ($values.GetEnumerator() | Where-Object Key -ne "complete")) {
        $fieldPath = Join-Path $destination $entry.Key
        $temporaryField = "$fieldPath.tmp.$PID"
        [IO.File]::WriteAllText($temporaryField, [string]$entry.Value, [Text.UTF8Encoding]::new($false))
        Move-Item -LiteralPath $temporaryField -Destination $fieldPath -Force
      }
      Write-Field $destination "complete" "confirmed"
      exit 0
    }
    $destination = "$destination-$PID"
  }
  Move-Item -LiteralPath $temporaryRecord -Destination $destination
  $temporaryRecord = $null
}
finally {
  if ($temporaryRecord -and (Test-Path -LiteralPath $temporaryRecord)) {
    Remove-Item -LiteralPath $temporaryRecord -Recurse -Force
  }
}
