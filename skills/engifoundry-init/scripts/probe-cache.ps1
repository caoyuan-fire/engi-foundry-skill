param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("lookup", "store")]
  [string]$Action,
  [Parameter(Mandatory = $true)]
  [ValidateSet("executor", "reviewer")]
  [string]$Role,
  [Parameter(Mandatory = $true)]
  [string]$ExecutorId,
  [Parameter(Mandatory = $true)]
  [string]$CommandPath,
  [Parameter(Mandatory = $true)]
  [string]$CommandVersion,
  [string]$Model = "",
  [Parameter(Mandatory = $true)]
  [string]$ProbeUsage,
  [Parameter(Mandatory = $true)]
  [string]$StateRoot
)

$ErrorActionPreference = "Stop"
$ContractVersion = "1"
$ModelMode = if ($Model) { "pinned" } else { "cli-default" }

if ($env:ENGIFOUNDRY_USER_DATA_DIR) {
  $ApplicationRoot = $env:ENGIFOUNDRY_USER_DATA_DIR
}
else {
  $ApplicationRoot = Join-Path ([Environment]::GetFolderPath("LocalApplicationData")) "EngiFoundry"
}
$CacheRoot = Join-Path $ApplicationRoot "probes/v1"

function Read-Field {
  param([string]$Record, [string]$Name)
  $path = Join-Path $Record $Name
  if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
  return [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
}

function Matches-Record {
  param([string]$Record)
  return (
    (Read-Field $Record "complete") -eq "confirmed" -and
    (Read-Field $Record "contract-version") -eq $ContractVersion -and
    (Read-Field $Record "role") -eq $Role -and
    (Read-Field $Record "executor-id") -eq $ExecutorId -and
    (Read-Field $Record "command-path") -eq $CommandPath -and
    (Read-Field $Record "command-version") -eq $CommandVersion -and
    (Read-Field $Record "model-mode") -eq $ModelMode -and
    (Read-Field $Record "model") -eq $Model -and
    (Read-Field $Record "probe-usage") -eq $ProbeUsage
  )
}

function Is-ValidConclusion {
  param([string]$Record)
  $inputMode = Read-Field $Record "input-mode"
  $inputTransport = Read-Field $Record "input-transport"
  $roleChannel = Read-Field $Record "role-channel"
  $schemaEnforced = Read-Field $Record "schema-enforced"
  $outputMode = Read-Field $Record "output-mode"
  $usage = Read-Field $Record "usage"
  if ($inputMode -notin @("structured-json", "text-envelope")) { return $false }
  if ($inputTransport -notin @("argument", "stdin")) { return $false }
  if ($roleChannel -notin @("system", "prompt")) { return $false }
  if ($schemaEnforced -notin @("true", "false")) { return $false }
  if ($outputMode -notin @("json", "stream-json", "text")) { return $false }
  if ($inputMode -eq "structured-json") { return $usage -like "*{task}*" }
  return $usage -like "*{prompt}*"
}

function Write-StateField {
  param([string]$Name, [string]$Value)
  $path = Join-Path $StateRoot $Name
  $temporary = "$path.tmp.$PID"
  [IO.File]::WriteAllText($temporary, $Value, [Text.UTF8Encoding]::new($false))
  Move-Item -LiteralPath $temporary -Destination $path -Force
}

if ($Action -eq "lookup") {
  if (Test-Path -LiteralPath $CacheRoot -PathType Container) {
    foreach ($record in Get-ChildItem -LiteralPath $CacheRoot -Directory -Filter "record-*") {
      if ((Matches-Record $record.FullName) -and (Is-ValidConclusion $record.FullName)) {
        Write-StateField "$Role-usage" (Read-Field $record.FullName "usage")
        foreach ($field in @("input-mode", "input-transport", "role-channel", "schema-enforced", "output-mode")) {
          Write-StateField "$Role-$field" (Read-Field $record.FullName $field)
        }
        Write-Output "hit"
        exit 0
      }
    }
  }
  Write-Output "miss"
  exit 0
}

$values = [ordered]@{
  "contract-version" = $ContractVersion
  "role" = $Role
  "executor-id" = $ExecutorId
  "command-path" = $CommandPath
  "command-version" = $CommandVersion
  "model-mode" = $ModelMode
  "model" = $Model
  "probe-usage" = $ProbeUsage
  "usage" = [IO.File]::ReadAllText((Join-Path $StateRoot "$Role-usage"))
  "input-mode" = [IO.File]::ReadAllText((Join-Path $StateRoot "$Role-input-mode"))
  "input-transport" = [IO.File]::ReadAllText((Join-Path $StateRoot "$Role-input-transport"))
  "role-channel" = [IO.File]::ReadAllText((Join-Path $StateRoot "$Role-role-channel"))
  "schema-enforced" = [IO.File]::ReadAllText((Join-Path $StateRoot "$Role-schema-enforced"))
  "output-mode" = [IO.File]::ReadAllText((Join-Path $StateRoot "$Role-output-mode"))
  "complete" = "confirmed"
}

$temporaryRecord = Join-Path ([IO.Path]::GetTempPath()) ("engifoundry-probe-cache." + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $temporaryRecord | Out-Null
try {
  foreach ($entry in $values.GetEnumerator()) {
    [IO.File]::WriteAllText((Join-Path $temporaryRecord $entry.Key), [string]$entry.Value, [Text.UTF8Encoding]::new($false))
  }
  if (-not (Is-ValidConclusion $temporaryRecord)) { exit 0 }
  New-Item -ItemType Directory -Force -Path $CacheRoot | Out-Null
  $identityText = ($ContractVersion, $Role, $ExecutorId, $CommandPath, $CommandVersion, $Model, $ProbeUsage) -join "`n"
  $sha = [Security.Cryptography.SHA256]::Create()
  try { $identity = ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($identityText)))).Replace("-", "").ToLowerInvariant() }
  finally { $sha.Dispose() }
  $destination = Join-Path $CacheRoot "record-$identity"
  if (Test-Path -LiteralPath $destination) {
    if ((Matches-Record $destination) -and (Is-ValidConclusion $destination)) { exit 0 }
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
