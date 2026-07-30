param(
  [Parameter(Mandatory = $true)]
  [ValidateSet("create-phase", "create-direct", "create-package", "append-job", "check")]
  [string]$Action,
  [string]$ProjectRoot = ".",
  [ValidateSet("mainline", "extension")]
  [string]$Kind = "mainline",
  [string]$BasePhaseId = "",
  [string]$PhaseId = "",
  [string]$PackageId = "",
  [int]$JobCount = 0,
  [string]$Title = "Task goal",
  [string]$ExtensionRef = "",
  [switch]$UnconfiguredDirect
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
if (Test-Path -LiteralPath $RootConfigPath -PathType Leaf) {
  try { $RootConfig = Get-Content -LiteralPath $RootConfigPath -Raw | ConvertFrom-Json }
  catch {
    Emit ([ordered]@{ status = "error"; reason = "invalid-root-config" })
    exit 2
  }
  $PackageRelative = [string]$RootConfig.packageRoot
}
elseif ($UnconfiguredDirect) {
  if ($Action -notin @("create-phase", "create-direct", "check")) {
    Emit ([ordered]@{ status = "error"; reason = "unconfigured-direct-only" })
    exit 2
  }
  $PackageRelative = ".engifoundry/packages"
}
else {
  Emit ([ordered]@{ status = "error"; reason = "missing-root-config" })
  exit 2
}
if (
  [string]::IsNullOrWhiteSpace($PackageRelative) -or
  [IO.Path]::IsPathRooted($PackageRelative) -or
  $PackageRelative.Split('/\') -contains ".."
) {
  Emit ([ordered]@{ status = "error"; reason = "invalid-package-root" })
  exit 2
}
$PackageRoot = Join-Path $ProjectRoot $PackageRelative
New-Item -ItemType Directory -Force -Path $PackageRoot | Out-Null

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

function Rebuild-PhaseIndex {
  $phases = [ordered]@{}
  $mainline = @()
  $latestAvailable = $null
  $latestClosed = $null
  foreach ($directory in @(Get-ChildItem -LiteralPath $PackageRoot -Directory -Filter "PHASE-*" | Sort-Object Name)) {
    $configPath = Join-Path $directory.FullName "phase.config.json"
    if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) { continue }
    $config = Read-Json $configPath
    $phases[[string]$config.phaseId] = [ordered]@{
      kind = [string]$config.kind
      status = [string]$config.status
      basePhaseId = $config.basePhaseId
    }
    if ($config.kind -eq "mainline") { $mainline += [string]$config.phaseId }
    if ($config.status -eq "available") { $latestAvailable = [string]$config.phaseId }
    if ($config.status -eq "closed") { $latestClosed = [string]$config.phaseId }
  }
  $next = Next-Number $PackageRoot '^PHASE-(\d{3})$'
  Write-Json (Join-Path $PackageRoot "phase.index.json") ([ordered]@{
    schemaVersion = 1
    mainlineOrder = $mainline
    phases = $phases
    latestAvailablePhase = $latestAvailable
    latestClosedPhase = $latestClosed
    nextMainlinePhaseId = "PHASE-$($next.ToString('D3'))"
  })
}

function Rebuild-PhasePackages([string]$PhaseDirectory) {
  $path = Join-Path $PhaseDirectory "phase.config.json"
  $config = Read-Json $path
  $config.packages = @(
    Get-ChildItem -LiteralPath $PhaseDirectory -Directory -Filter "PAK-*" |
      Sort-Object Name |
      ForEach-Object { $_.Name }
  )
  Write-Json $path $config
}

function Package-Directory {
  return Join-Path (Join-Path $PackageRoot $PhaseId) $PackageId
}

function Test-Package {
  $directory = Package-Directory
  $errors = [Collections.Generic.List[string]]::new()
  $packagePath = Join-Path $directory "package.config.json"
  if (-not (Test-Path -LiteralPath $packagePath -PathType Leaf)) {
    return [ordered]@{ status = "invalid"; reason = "package-check-failed"; details = @("missing-package-config") }
  }
  $package = Read-Json $packagePath
  if ($package.executionMode -eq "direct") {
    $jobMd = Join-Path $directory "jobs/JOB-001/job.md"
    if (-not (Test-Path -LiteralPath $jobMd -PathType Leaf)) { $errors.Add("missing-job-md") }
    if (Test-Path -LiteralPath (Join-Path $directory "summary.md")) { $errors.Add("direct-summary-not-allowed") }
    if (Test-Path -LiteralPath (Join-Path $directory "jobs/JOB-001/job.config.json")) { $errors.Add("direct-job-config-not-allowed") }
    if ($package.execution.status -notin @("in-progress", "verifying", "completed", "blocked")) { $errors.Add("invalid-direct-status") }
    if ($null -eq $package.execution.PSObject.Properties["verificationRef"] -and -not ($package.schemaVersion -eq 2 -and $package.execution.status -eq "completed")) { $errors.Add("missing-direct-verification-ref") }
    if ($package.schemaVersion -ne 2 -and $package.execution.status -eq "completed" -and [string]::IsNullOrWhiteSpace([string]$package.execution.verificationRef)) { $errors.Add("completed-direct-without-verification") }
    if ($errors.Count -gt 0) { return [ordered]@{ status = "invalid"; reason = "package-check-failed"; details = @($errors) } }
    return [ordered]@{ status = "ok"; phaseId = $PhaseId; packageId = $PackageId; executionMode = "direct"; jobCount = 1 }
  }
  if ($package.executionMode -eq "migration") {
    return [ordered]@{ status = "ok"; phaseId = $PhaseId; packageId = $PackageId; executionMode = "migration"; preserved = $true }
  }
  if ($package.executionMode -ne "package") { $errors.Add("missing-or-invalid-execution-mode") }
  foreach ($file in @("summary.md")) {
    $path = Join-Path $directory $file
    if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or (Get-Item -LiteralPath $path).Length -eq 0) { $errors.Add("missing-$file") }
  }
  $summaryPath = Join-Path $directory "summary.md"
  if (Test-Path -LiteralPath $summaryPath -PathType Leaf) {
    if ((Get-Content -LiteralPath $summaryPath -Raw) -match 'TODO') { $errors.Add("incomplete-summary") }
  }
  $jobsRoot = Join-Path $directory "jobs"
  if (-not (Test-Path -LiteralPath $jobsRoot -PathType Container)) { $errors.Add("missing-jobs") }
  if (Test-Path -LiteralPath (Join-Path $directory "package.config.json") -PathType Leaf) {
    if ($package.phaseId -ne $PhaseId) { $errors.Add("phase-mismatch") }
    if ($package.packageId -ne $PackageId) { $errors.Add("package-mismatch") }
    foreach ($field in @("acceptanceCriteria", "requiredArtifacts", "closeoutRequirements")) {
      if (@($package.$field).Count -eq 0) { $errors.Add("empty-$field") }
    }
  }
  $jobs = if (Test-Path -LiteralPath $jobsRoot -PathType Container) {
    @(Get-ChildItem -LiteralPath $jobsRoot -Directory -Filter "JOB-*" | Sort-Object Name)
  }
  else { @() }
  if ($jobs.Count -eq 0) { $errors.Add("no-jobs") }
  foreach ($job in $jobs) {
    foreach ($file in @("job.md", "job.config.json")) {
      $path = Join-Path $job.FullName $file
      if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or (Get-Item -LiteralPath $path).Length -eq 0) {
        $errors.Add("missing-$file")
      }
    }
    $jobMdPath = Join-Path $job.FullName "job.md"
    if (Test-Path -LiteralPath $jobMdPath -PathType Leaf) {
      if ((Get-Content -LiteralPath $jobMdPath -Raw) -match 'TODO') { $errors.Add("incomplete-job-md") }
    }
    $jobConfigPath = Join-Path $job.FullName "job.config.json"
    if (Test-Path -LiteralPath $jobConfigPath -PathType Leaf) {
      $jobConfig = Read-Json $jobConfigPath
      if ($jobConfig.jobId -ne $job.Name) { $errors.Add("job-mismatch") }
      foreach ($field in @("allowedAreas", "stopConditions", "acceptanceCriteria", "requiredOutputs")) {
        if (@($jobConfig.$field).Count -eq 0) { $errors.Add("empty-job-$field") }
      }
      if ($null -eq $jobConfig.reviewRequired) { $errors.Add("missing-review-required") }
    }
  }
  if ($errors.Count -gt 0) {
    return [ordered]@{ status = "invalid"; reason = "package-check-failed"; details = @($errors) }
  }
  return [ordered]@{ status = "ok"; phaseId = $PhaseId; packageId = $PackageId; jobCount = $jobs.Count }
}

if ($Action -eq "create-phase") {
  if ($Kind -eq "mainline") {
    $number = Next-Number $PackageRoot '^PHASE-(\d{3})$'
    $PhaseId = "PHASE-$($number.ToString('D3'))"
    $BasePhaseId = ""
  }
  else {
    if ($BasePhaseId -notmatch '^PHASE-\d{3}$' -or -not (Test-Path -LiteralPath (Join-Path $PackageRoot $BasePhaseId) -PathType Container)) {
      Emit ([ordered]@{ status = "invalid"; reason = "missing-base-phase" })
      exit 1
    }
    $number = Next-Number $PackageRoot ("^" + [regex]::Escape($BasePhaseId) + "-EX(\d{2})$")
    $PhaseId = "$BasePhaseId-EX$($number.ToString('D2'))"
  }
  $directory = Join-Path $PackageRoot $PhaseId
  New-Item -ItemType Directory -Path $directory | Out-Null
  Write-Json (Join-Path $directory "phase.config.json") ([ordered]@{
    schemaVersion = 1
    phaseId = $PhaseId
    kind = $Kind
    basePhaseId = if ($BasePhaseId.Length -gt 0) { $BasePhaseId } else { $null }
    status = "available"
    statusReason = $null
    roadmap = $null
    packages = @()
  })
  Rebuild-PhaseIndex
  Emit ([ordered]@{ status = "created"; phaseId = $PhaseId })
  exit 0
}

if ($PhaseId -notmatch '^PHASE-\d{3}(-EX\d{2})?$') {
  Emit ([ordered]@{ status = "error"; reason = "invalid-phase-id" })
  exit 2
}
$PhaseDirectory = Join-Path $PackageRoot $PhaseId
if (-not (Test-Path -LiteralPath $PhaseDirectory -PathType Container)) {
  Emit ([ordered]@{ status = "invalid"; reason = "missing-phase" })
  exit 1
}

if ($Action -eq "create-direct") {
  $phase = Read-Json (Join-Path $PhaseDirectory "phase.config.json")
  if ($phase.status -ne "available") { Emit ([ordered]@{ status = "invalid"; reason = "phase-not-available" }); exit 1 }
  $number = Next-Number $PhaseDirectory '^PAK-(\d{3})$'
  $PackageId = "PAK-$($number.ToString('D3'))"
  $directory = Join-Path $PhaseDirectory $PackageId
  $jobDirectory = Join-Path $directory "jobs/JOB-001"
  New-Item -ItemType Directory -Force -Path $jobDirectory | Out-Null
  $jobText = "# JOB-001$([Environment]::NewLine)$([Environment]::NewLine)## Requirement$([Environment]::NewLine)$([Environment]::NewLine)$Title$([Environment]::NewLine)$([Environment]::NewLine)## Acceptance Boundary$([Environment]::NewLine)$([Environment]::NewLine)Satisfy the stated requirement without unrelated scope changes, using task-appropriate evidence.$([Environment]::NewLine)"
  [IO.File]::WriteAllText((Join-Path $jobDirectory "job.md"), $jobText, [Text.UTF8Encoding]::new($false))
  Write-Json (Join-Path $directory "package.config.json") ([ordered]@{
    schemaVersion = 3
    phaseId = $PhaseId
    packageId = $PackageId
    executionMode = "direct"
    execution = [ordered]@{ status = "in-progress"; verificationRef = $null }
    jobs = @([ordered]@{ jobId = "JOB-001"; status = "in-progress"; goalRef = "jobs/JOB-001/job.md"; evidenceRefs = @() })
  })
  Rebuild-PhasePackages $PhaseDirectory
  Emit ([ordered]@{ status = "created"; phaseId = $PhaseId; packageId = $PackageId; executionMode = "direct"; jobCount = 1 })
  exit 0
}

if ($Action -eq "create-package") {
  if ($JobCount -lt 1 -or $JobCount -gt 999) {
    Emit ([ordered]@{ status = "error"; reason = "invalid-job-count" })
    exit 2
  }
  $phase = Read-Json (Join-Path $PhaseDirectory "phase.config.json")
  if ($phase.status -ne "available") {
    Emit ([ordered]@{ status = "invalid"; reason = "phase-not-available" })
    exit 1
  }
  $number = Next-Number $PhaseDirectory '^PAK-(\d{3})$'
  $PackageId = "PAK-$($number.ToString('D3'))"
  $directory = Join-Path $PhaseDirectory $PackageId
  $jobsRoot = Join-Path $directory "jobs"
  New-Item -ItemType Directory -Force -Path $jobsRoot | Out-Null
  $jobs = @()
  for ($index = 1; $index -le $JobCount; $index++) {
    $jobId = "JOB-$($index.ToString('D3'))"
    $jobDirectory = Join-Path $jobsRoot $jobId
    New-Item -ItemType Directory -Path $jobDirectory | Out-Null
    [IO.File]::WriteAllText((Join-Path $jobDirectory "job.md"), "# $jobId$([Environment]::NewLine)$([Environment]::NewLine)## Step Outcome$([Environment]::NewLine)$([Environment]::NewLine)TODO$([Environment]::NewLine)", [Text.UTF8Encoding]::new($false))
    Write-Json (Join-Path $jobDirectory "job.config.json") ([ordered]@{
      schemaVersion = 2
      phaseId = $PhaseId
      packageId = $PackageId
      jobId = $jobId
      status = "planned"
      reviewRef = $null
      reviewRequired = $false
      reworkFacts = @()
      type = "delegable"
      dependsOn = @()
      extensionRef = $null
      allowedAreas = @()
      forbiddenAreas = @()
      stopConditions = @()
      acceptanceCriteria = @()
      reviewRequirements = @()
      requiredOutputs = @()
    })
    $jobs += [ordered]@{ jobId = $jobId; dependsOn = @() }
  }
  [IO.File]::WriteAllText((Join-Path $directory "summary.md"), "# $PackageId`: $Title$([Environment]::NewLine)$([Environment]::NewLine)## Goal$([Environment]::NewLine)$([Environment]::NewLine)TODO$([Environment]::NewLine)", [Text.UTF8Encoding]::new($false))
  Write-Json (Join-Path $directory "package.config.json") ([ordered]@{
    schemaVersion = 2
    phaseId = $PhaseId
    packageId = $PackageId
    executionMode = "package"
    title = $Title
    planning = [ordered]@{ status = "draft"; reviewRef = $null }
    execution = [ordered]@{ status = "not-started"; verificationRef = $null; deliveryRef = $null; extensionRef = $null; extensionJobId = $null }
    jobs = $jobs
    acceptanceCriteria = @()
    requiredArtifacts = @()
    closeoutRequirements = @()
  })
  Rebuild-PhasePackages $PhaseDirectory
  Emit ([ordered]@{ status = "created"; phaseId = $PhaseId; packageId = $PackageId; jobCount = $JobCount })
  exit 0
}

if ($PackageId -notmatch '^PAK-\d{3}$') {
  Emit ([ordered]@{ status = "error"; reason = "invalid-package-id" })
  exit 2
}
$directory = Package-Directory
if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
  Emit ([ordered]@{ status = "invalid"; reason = "missing-package" })
  exit 1
}

if ($Action -eq "append-job") {
  if ([string]::IsNullOrWhiteSpace($ExtensionRef)) { Emit ([ordered]@{ status = "error"; reason = "missing-extension-ref" }); exit 2 }
  $packagePath = Join-Path $directory "package.config.json"
  $package = Read-Json $packagePath
  if ($package.executionMode -ne "package") { Emit ([ordered]@{ status = "invalid"; reason = "not-package-mode" }); exit 1 }
  if ($null -ne $package.execution.extensionRef) { Emit ([ordered]@{ status = "invalid"; reason = "extension-already-used" }); exit 1 }
  $jobsRoot = Join-Path $directory "jobs"
  $number = Next-Number $jobsRoot '^JOB-(\d{3})$'
  $jobId = "JOB-$($number.ToString('D3'))"
  $jobDirectory = Join-Path $jobsRoot $jobId
  New-Item -ItemType Directory -Path $jobDirectory | Out-Null
  [IO.File]::WriteAllText((Join-Path $jobDirectory "job.md"), "# $jobId$([Environment]::NewLine)$([Environment]::NewLine)## Step Outcome$([Environment]::NewLine)$([Environment]::NewLine)$Title$([Environment]::NewLine)", [Text.UTF8Encoding]::new($false))
  Write-Json (Join-Path $jobDirectory "job.config.json") ([ordered]@{
    schemaVersion = 2; phaseId = $PhaseId; packageId = $PackageId; jobId = $jobId; status = "planned"
    reviewRef = $null; reviewRequired = $true; reworkFacts = @(); type = "delegable"; dependsOn = @()
    extensionRef = $ExtensionRef; allowedAreas = @(); forbiddenAreas = @(); stopConditions = @()
    acceptanceCriteria = @(); reviewRequirements = @(); requiredOutputs = @()
  })
  $package.jobs = @($package.jobs) + @([pscustomobject]@{ jobId = $jobId; dependsOn = @() })
  $package.execution.extensionRef = $ExtensionRef
  $package.execution.extensionJobId = $jobId
  Write-Json $packagePath $package
  Emit ([ordered]@{ status = "created"; phaseId = $PhaseId; packageId = $PackageId; jobId = $jobId; extensionRef = $ExtensionRef })
  exit 0
}

if ($Action -eq "check") {
  $result = Test-Package
  Emit $result
  if ($result.status -eq "ok") { exit 0 } else { exit 1 }
}

Emit ([ordered]@{ status = "error"; reason = "unsupported-action" })
exit 2
