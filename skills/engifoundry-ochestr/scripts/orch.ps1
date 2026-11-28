param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("create-phase", "create-ochestr", "check")]
  [string]$Action,
  [string]$ProjectRoot = ".",
  [ValidateSet("mainline", "extension")]
  [string]$Kind = "mainline",
  [string]$BasePhaseId = "",
  [string]$PhaseId = "",
  [string]$PackageId = "",
  [int]$JobCount = 0,
  [string]$Title = "Task goal"
)

$ErrorActionPreference = "Stop"

function Emit($Value) {
  $Value | ConvertTo-Json -Compress -Depth 10
}

function Write-Json([string]$Path, $Value) {
  $temporary = "$Path.tmp.$([guid]::NewGuid().ToString('N'))"
  try {
    $json = $Value | ConvertTo-Json -Depth 12
    [IO.File]::WriteAllText($temporary, "$json$([Environment]::NewLine)", [Text.UTF8Encoding]::new($false))
    Move-Item -LiteralPath $temporary -Destination $Path -Force
  }
  finally {
    Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue
  }
}

if (-not (Test-Path -LiteralPath $ProjectRoot -PathType Container)) {
  Emit ([ordered]@{ status = "error"; reason = "invalid-project-root" })
  exit 2
}
$ProjectRoot = (Resolve-Path -LiteralPath $ProjectRoot).Path
$RootConfigPath = Join-Path $ProjectRoot "engifoundry.config.json"
$TemplateRoot = Join-Path (Split-Path -Parent $PSScriptRoot) "references/templates"
try {
  $RootConfig = Get-Content -LiteralPath $RootConfigPath -Raw | ConvertFrom-Json
  $initializationRelative = [string]$RootConfig.initializationConfig
  if ([string]::IsNullOrWhiteSpace($initializationRelative) -or
      [IO.Path]::IsPathRooted($initializationRelative) -or
      $initializationRelative.Split('/\') -contains "..") {
    throw "invalid initialization path"
  }
  $initializationPath = Join-Path $ProjectRoot $initializationRelative
  $initialization = Get-Content -LiteralPath $initializationPath -Raw | ConvertFrom-Json
  if ($initialization.status -cne "complete") { throw "initialization is incomplete" }
}
catch {
  Emit ([ordered]@{ status = "error"; reason = "init-required" })
  exit 2
}
$PackageRoot = Join-Path $ProjectRoot ".engifoundry/packages"

function Read-Json([string]$Path) {
  try { return Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json }
  catch {
    Emit ([ordered]@{ status = "error"; reason = "invalid-json"; path = $Path })
    exit 2
  }
}

function Next-Number([string]$Parent, [string]$Regex, [int]$Group = 1) {
  $max = 0
  if (Test-Path -LiteralPath $Parent -PathType Container) {
    foreach ($directory in Get-ChildItem -LiteralPath $Parent -Directory) {
      if ($directory.Name -match $Regex) {
        $value = [int]$Matches[$Group]
        if ($value -gt $max) { $max = $value }
      }
    }
  }
  return $max + 1
}

function Package-Directory {
  return Join-Path (Join-Path $PackageRoot $PhaseId) $PackageId
}

function Test-Plan {
  $directory = Package-Directory
  $errors = [Collections.Generic.List[string]]::new()
  $config = Join-Path $directory "package.config.json"
  if (-not (Test-Path -LiteralPath $config -PathType Leaf)) {
    $errors.Add("missing-package-config")
  }
  else {
    $plan = Read-Json $config
    if ($plan.executionMode -cne "OCHESTR") { $errors.Add("invalid-execution-mode") }
    if ($plan.phaseId -cne $PhaseId) { $errors.Add("phase-mismatch") }
    if ($plan.packageId -cne $PackageId) { $errors.Add("package-mismatch") }
    if (-not $plan.acceptanceCriteria) { $errors.Add("missing-plan-acceptance") }
  }

  $summary = Join-Path $directory "summary.md"
  if (-not (Test-Path -LiteralPath $summary -PathType Leaf) -or
      -not (Get-Item -LiteralPath $summary).Length -or
      (Get-Content -LiteralPath $summary) -ccontains "TODO") {
    $errors.Add("incomplete-summary")
  }

  $jobs = @()
  $jobsRoot = Join-Path $directory "jobs"
  if (Test-Path -LiteralPath $jobsRoot -PathType Container) {
    $jobs = @(Get-ChildItem -LiteralPath $jobsRoot -Directory -Filter "JOB-*")
  }
  foreach ($job in $jobs) {
    $narrative = Join-Path $job.FullName "job.md"
    if (-not (Test-Path -LiteralPath $narrative -PathType Leaf) -or
        -not (Get-Item -LiteralPath $narrative).Length -or
        (Get-Content -LiteralPath $narrative) -ccontains "TODO") {
      $errors.Add("incomplete-job-md")
    }
    $jobPath = Join-Path $job.FullName "job.config.json"
    if (-not (Test-Path -LiteralPath $jobPath -PathType Leaf)) {
      $errors.Add("missing-job-config")
      continue
    }
    $jobConfig = Read-Json $jobPath
    if ($jobConfig.jobId -cne $job.Name) { $errors.Add("job-mismatch") }
    if ($jobConfig.phaseId -cne $PhaseId) { $errors.Add("job-phase-mismatch") }
    if ($jobConfig.packageId -cne $PackageId) { $errors.Add("job-package-mismatch") }
    if (-not $jobConfig.allowedAreas) { $errors.Add("missing-job-scope") }
    if (-not $jobConfig.acceptanceCriteria) { $errors.Add("missing-job-acceptance") }
  }
  if ($jobs.Count -eq 0) { $errors.Add("no-jobs") }
  if ($errors.Count -gt 0) {
    return [ordered]@{ status = "invalid"; reason = "plan-check-failed"; details = ($errors -join " ") }
  }
  return [ordered]@{ status = "ok"; phaseId = $PhaseId; packageId = $PackageId; executionMode = "OCHESTR"; jobCount = $jobs.Count }
}

if ($Action -eq "create-phase") {
  if ($Kind -eq "mainline") {
    $number = Next-Number $PackageRoot '^PHASE-(\d{3,})$'
    $PhaseId = "PHASE-$($number.ToString('D3'))"
    $BasePhaseId = ""
  }
  else {
    if ($BasePhaseId -notmatch '^PHASE-\d{3,}$' -or -not (Test-Path -LiteralPath (Join-Path $PackageRoot $BasePhaseId) -PathType Container)) {
      Emit ([ordered]@{ status = "invalid"; reason = "missing-base-phase" })
      exit 1
    }
    $number = Next-Number $PackageRoot ("^" + [regex]::Escape($BasePhaseId) + "-EX(\d{2,})$")
    $PhaseId = "$BasePhaseId-EX$($number.ToString('D2'))"
  }
  New-Item -ItemType Directory -Force -Path $PackageRoot | Out-Null
  $ignoreFile = Join-Path $PackageRoot ".gitignore"
  if (-not (Get-Item -LiteralPath $ignoreFile -Force -ErrorAction SilentlyContinue)) {
    Copy-Item -LiteralPath (Join-Path $TemplateRoot "gitignore") -Destination $ignoreFile
  }
  $directory = Join-Path $PackageRoot $PhaseId
  New-Item -ItemType Directory -Path $directory | Out-Null
  Write-Json (Join-Path $directory "phase.config.json") ([ordered]@{
    schemaVersion = 1
    phaseId = $PhaseId
    kind = $Kind
    basePhaseId = if ($BasePhaseId.Length -gt 0) { $BasePhaseId } else { $null }
    status = "available"
  })
  Emit ([ordered]@{ status = "created"; phaseId = $PhaseId })
  exit 0
}

if ($PhaseId -notmatch '^PHASE-\d{3,}(-EX\d{2,})?$') {
  Emit ([ordered]@{ status = "error"; reason = "invalid-phase-id" })
  exit 2
}
$PhaseDirectory = Join-Path $PackageRoot $PhaseId
if (-not (Test-Path -LiteralPath $PhaseDirectory -PathType Container)) {
  Emit ([ordered]@{ status = "invalid"; reason = "missing-phase" })
  exit 1
}

if ($Action -eq "create-ochestr") {
  if ($JobCount -lt 1 -or $JobCount -gt 999) {
    Emit ([ordered]@{ status = "error"; reason = "invalid-job-count" })
    exit 2
  }
  $phase = Read-Json (Join-Path $PhaseDirectory "phase.config.json")
  if ($phase.status -ne "available") {
    Emit ([ordered]@{ status = "invalid"; reason = "phase-not-available" })
    exit 1
  }
  $number = Next-Number $PhaseDirectory '^PAK-(\d{3,})$'
  $PackageId = "PAK-$($number.ToString('D3'))"
  $directory = Join-Path $PhaseDirectory $PackageId
  $jobsRoot = Join-Path $directory "jobs"
  $summaryTemplate = [IO.File]::ReadAllText((Join-Path $TemplateRoot "summary.md"))
  $jobTemplate = [IO.File]::ReadAllText((Join-Path $TemplateRoot "job.md"))
  $blankLine = [Environment]::NewLine + [Environment]::NewLine
  New-Item -ItemType Directory -Path $directory | Out-Null
  New-Item -ItemType Directory -Path $jobsRoot | Out-Null
  for ($index = 1; $index -le $JobCount; $index++) {
    $jobId = "JOB-$($index.ToString('D3'))"
    $jobDirectory = Join-Path $jobsRoot $jobId
    New-Item -ItemType Directory -Path $jobDirectory | Out-Null
    [IO.File]::WriteAllText((Join-Path $jobDirectory "job.md"), "# $jobId$blankLine$jobTemplate", [Text.UTF8Encoding]::new($false))
    Write-Json (Join-Path $jobDirectory "job.config.json") ([ordered]@{
      schemaVersion = 3
      phaseId = $PhaseId
      packageId = $PackageId
      jobId = $jobId
      status = "planned"
      dependsOn = @()
      allowedAreas = @()
      forbiddenAreas = @()
      stopConditions = @()
      acceptanceCriteria = @()
      requiredOutputs = @()
      evidenceRefs = @()
    })
  }
  [IO.File]::WriteAllText((Join-Path $directory "summary.md"), "# ${PackageId}: $Title$blankLine$summaryTemplate", [Text.UTF8Encoding]::new($false))
  Write-Json (Join-Path $directory "package.config.json") ([ordered]@{
    schemaVersion = 3
    phaseId = $PhaseId
    packageId = $PackageId
    executionMode = "OCHESTR"
    title = $Title
    planning = [ordered]@{ status = "draft" }
    execution = [ordered]@{ status = "not-started" }
    acceptanceCriteria = @()
    requiredArtifacts = @()
  })
  Emit ([ordered]@{ status = "created"; phaseId = $PhaseId; packageId = $PackageId; executionMode = "OCHESTR"; jobCount = $JobCount })
  exit 0
}

if ($PackageId -notmatch '^PAK-\d{3,}$') {
  Emit ([ordered]@{ status = "error"; reason = "invalid-package-id" })
  exit 2
}
$directory = Package-Directory
if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
  Emit ([ordered]@{ status = "invalid"; reason = "missing-package" })
  exit 1
}

$result = Test-Plan
Emit $result
if ($result.status -eq "ok") { exit 0 }
exit 1
