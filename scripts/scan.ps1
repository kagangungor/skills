<#
.SYNOPSIS
    Scans every skill in this repo with NVIDIA SkillSpector and writes public reports.

.DESCRIPTION
    For each folder under skills/ that has a SKILL.md, runs a static SkillSpector scan
    (no LLM), then writes:
      security/<skill-name>.md   one report per skill
      security/README.md         summary table of all skills
    Publishing rule: a skill passes if it is SAFE, or if it is CAUTION and every finding
    is listed, with a reason, in security/accepted-findings.json. A DO_NOT_INSTALL skill
    passes only if it has no executable scripts and every finding is listed the same way;
    its report then tells readers to review the findings and decide for themselves.
    An entry matches a finding by rule id, file and matched text. Accepted findings and
    their reasons are shown in the skill's report.
    Exits with code 1 if any skill fails the rule, or if any scan fails or is incomplete.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\scan.ps1
#>
param(
    [string]$SkillsRoot = (Join-Path $PSScriptRoot '..\skills'),
    [string]$ReportDir  = (Join-Path $PSScriptRoot '..\security'),
    [string]$AcceptedFile = (Join-Path $PSScriptRoot '..\security\accepted-findings.json')
)

$ErrorActionPreference = 'Stop'
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-Utf8File([string]$Path, [string]$Text) {
    [System.IO.File]::WriteAllText($Path, $Text, $Utf8NoBom)
}

function Format-Cell([string]$Text) {
    # Keep table cells on one line and stop '|' from breaking Markdown tables.
    if ($null -eq $Text) { return '' }
    return (($Text -replace '\r?\n', ' ') -replace '\|', '\|').Trim()
}

function Get-ContentHash([string]$Dir) {
    # One SHA-256 over every file's relative path and content hash, so a report
    # can be matched to the exact skill contents that were scanned.
    # Files are ordered by relative path with an ordinal (byte-order) sort, the same order
    # skills/scanning-skills-before-install/scripts/install_skill.py uses, so both print the same hash.
    $root = (Resolve-Path $Dir).Path.TrimEnd('\') + '\'
    [string[]]$rels = @(Get-ChildItem -Path $Dir -Recurse -File | ForEach-Object {
        $_.FullName.Substring($root.Length).Replace('\', '/')
    })
    [Array]::Sort($rels, [StringComparer]::Ordinal)
    $lines = foreach ($rel in $rels) {
        '{0}  {1}' -f (Get-FileHash -LiteralPath (Join-Path $root $rel) -Algorithm SHA256).Hash.ToLower(), $rel
    }
    $bytes = $Utf8NoBom.GetBytes(($lines -join "`n"))
    $sha = [System.Security.Cryptography.SHA256]::Create()
    return (($sha.ComputeHash($bytes) | ForEach-Object { $_.ToString('x2') }) -join '')
}

if (-not (Get-Command skillspector -ErrorAction SilentlyContinue)) {
    Write-Host 'skillspector was not found on PATH. Install NVIDIA SkillSpector first.' -ForegroundColor Red
    exit 1
}
if (-not (Test-Path $SkillsRoot)) {
    Write-Host "Skills folder not found: $SkillsRoot" -ForegroundColor Red
    exit 1
}
New-Item -ItemType Directory -Force -Path $ReportDir | Out-Null

$env:PYTHONUTF8 = '1'
[Console]::OutputEncoding = $Utf8NoBom

$accepted = $null
if (Test-Path $AcceptedFile) {
    try {
        $accepted = Get-Content -Raw -Encoding UTF8 $AcceptedFile | ConvertFrom-Json
    } catch {
        Write-Host "Could not read $AcceptedFile as JSON: $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
}

function Get-AcceptedEntries([string]$Skill) {
    if ($null -eq $accepted -or $null -eq $accepted.$Skill) { return @() }
    return @($accepted.$Skill)
}

function Find-Acceptance($Issue, $Entries) {
    foreach ($e in $Entries) {
        if ($e.rule -eq $Issue.id -and $e.file -eq $Issue.location.file -and $e.match -eq $Issue.finding) { return $e }
    }
    return $null
}

$skillDirs = @(Get-ChildItem -Path $SkillsRoot -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'SKILL.md') } | Sort-Object Name)
$results = @()
$failed = $false

foreach ($dir in $skillDirs) {
    $name = $dir.Name
    Write-Host "Scanning $name ..."

    $raw = & skillspector scan $dir.FullName --no-llm --format json --fail-on-incomplete 2>$null | Out-String
    try {
        $scan = $raw | ConvertFrom-Json
    } catch {
        Write-Host "  Scan failed: SkillSpector did not return JSON." -ForegroundColor Red
        $results += [pscustomobject]@{ Name = $name; Result = 'SCAN FAILED'; Score = '-'; Issues = '-'; Accepted = '-'; Passes = 'no' }
        $failed = $true
        continue
    }

    $complete = $scan.execution_successful -and $scan.analysis_completeness.is_complete
    $rec = if ($complete) { [string]$scan.risk_assessment.recommendation } else { 'INCOMPLETE' }
    $issues = @($scan.issues)
    $entries = Get-AcceptedEntries $name
    $acceptedCount = @($issues | Where-Object { $null -ne (Find-Acceptance $_ $entries) }).Count
    $allAccepted = ($acceptedCount -eq $issues.Count)
    $noScripts = -not $scan.metadata.has_executable_scripts
    $passes = ($rec -eq 'SAFE') -or ($rec -eq 'CAUTION' -and $allAccepted) -or ($rec -eq 'DO_NOT_INSTALL' -and $allAccepted -and $noScripts)
    if (-not $passes) { $failed = $true }

    # Entries that no longer match any finding are reported so the file stays honest.
    foreach ($e in $entries) {
        $hit = @($issues | Where-Object { $_.id -eq $e.rule -and $_.location.file -eq $e.file -and $_.finding -eq $e.match })
        if ($hit.Count -eq 0) {
            Write-Host "  Note: accepted entry no longer matches a finding: $($e.rule) $($e.file) '$($e.match)'" -ForegroundColor Yellow
        }
    }

    $results += [pscustomobject]@{
        Name     = $name
        Result   = $rec
        Score    = $scan.risk_assessment.score
        Issues   = $issues.Count
        Accepted = $acceptedCount
        Passes   = $(if ($passes) { 'yes' } else { 'no' })
    }

    # Per-skill report. Built from selected fields only, so no local paths leak.
    $date = ([datetime]$scan.skill.scanned_at).ToUniversalTime().ToString('yyyy-MM-dd')
    $md = New-Object System.Text.StringBuilder
    [void]$md.AppendLine("# Security scan: $name")
    [void]$md.AppendLine()
    [void]$md.AppendLine('| | |')
    [void]$md.AppendLine('|---|---|')
    [void]$md.AppendLine("| Result | **$rec** |")
    [void]$md.AppendLine("| Risk score | $($scan.risk_assessment.score) / 100 ($($scan.risk_assessment.severity)) |")
    [void]$md.AppendLine("| Scanner | [NVIDIA SkillSpector](https://github.com/NVIDIA/SkillSpector) v$($scan.metadata.skillspector_version), static analysis (``--no-llm``) |")
    [void]$md.AppendLine("| Scanned on | $date |")
    [void]$md.AppendLine("| Coverage | $($scan.analysis_completeness.scanned_components) / $($scan.analysis_completeness.total_components) files ($($scan.analysis_completeness.coverage_percent)%) |")
    [void]$md.AppendLine("| Executable scripts | $(if ($scan.metadata.has_executable_scripts) { 'yes' } else { 'no' }) |")
    [void]$md.AppendLine("| Content SHA-256 | ``$(Get-ContentHash $dir.FullName)`` |")
    [void]$md.AppendLine()
    if ($rec -eq 'DO_NOT_INSTALL' -and $passes) {
        [void]$md.AppendLine('> **Read this before you install.** The scanner rates this skill `DO_NOT_INSTALL`. It has no scripts, and every finding was reviewed: each one is explained below. The decision is yours: read the flagged lines and the reasons, and install only if you agree.')
        [void]$md.AppendLine()
    }
    [void]$md.AppendLine('## Findings')
    [void]$md.AppendLine()
    if ($issues.Count -eq 0) {
        [void]$md.AppendLine('No findings.')
    } else {
        [void]$md.AppendLine('| Severity | Category | Location | Finding | Accepted |')
        [void]$md.AppendLine('|---|---|---|---|---|')
        foreach ($i in $issues) {
            $loc = "$($i.location.file):$($i.location.start_line)"
            $acc = if ($null -ne (Find-Acceptance $i $entries)) { 'yes, see below' } else { 'no' }
            [void]$md.AppendLine("| $($i.severity) | $(Format-Cell "$($i.category): $($i.pattern)") | ``$loc`` | $(Format-Cell $i.finding) | $acc |")
        }
    }
    $usedEntries = @($entries | Where-Object { $e = $_; @($issues | Where-Object { $_.id -eq $e.rule -and $_.location.file -eq $e.file -and $_.finding -eq $e.match }).Count -gt 0 })
    if ($usedEntries.Count -gt 0) {
        [void]$md.AppendLine()
        [void]$md.AppendLine('## Why these findings are accepted')
        [void]$md.AppendLine()
        [void]$md.AppendLine('These findings come from what the skill is built to do. They were reviewed and are kept on purpose; the text was not changed to hide them from the scanner.')
        [void]$md.AppendLine()
        foreach ($e in $usedEntries) {
            [void]$md.AppendLine("- **$($e.rule)** in ``$($e.file)`` (``$(Format-Cell $e.match)``): $($e.reason)")
        }
    }
    [void]$md.AppendLine()
    [void]$md.AppendLine("**Publishing rule:** $(if ($passes) { 'passes' } else { 'does not pass' }). A skill is published only if it is SAFE, CAUTION with every finding accepted above, or DO_NOT_INSTALL with no executable scripts and every finding accepted above.")
    if ($scan.suppressed_count -gt 0) {
        [void]$md.AppendLine()
        [void]$md.AppendLine("Suppressed findings: $($scan.suppressed_count)")
    }
    Write-Utf8File (Join-Path $ReportDir "$name.md") $md.ToString()

    $color = if ($rec -eq 'SAFE') { 'Green' } elseif ($passes) { 'Yellow' } else { 'Red' }
    Write-Host "  $rec (score $($scan.risk_assessment.score), $($issues.Count) findings, $acceptedCount accepted)" -ForegroundColor $color
}

# Summary page
$sum = New-Object System.Text.StringBuilder
[void]$sum.AppendLine('# Security scans')
[void]$sum.AppendLine()
[void]$sum.AppendLine('Every skill in this repo is scanned with [NVIDIA SkillSpector](https://github.com/NVIDIA/SkillSpector) before it is published. These reports are generated by `scripts/scan.ps1`.')
[void]$sum.AppendLine()
[void]$sum.AppendLine('A skill is published only if it is `SAFE`, or `CAUTION` with every finding reviewed and explained in its report (the reasons live in [`accepted-findings.json`](accepted-findings.json)). A `DO_NOT_INSTALL` skill is published only if it has no executable scripts and every finding is explained the same way; read its report and decide for yourself before installing it.')
[void]$sum.AppendLine()
[void]$sum.AppendLine('A clean scan is not a guarantee. Read a skill and run your own checks before you install it.')
[void]$sum.AppendLine()
if ($results.Count -eq 0) {
    [void]$sum.AppendLine('_No skills yet._')
} else {
    [void]$sum.AppendLine('| Skill | Result | Risk score | Findings | Accepted with reason | Publishing rule |')
    [void]$sum.AppendLine('|---|---|---|---|---|---|')
    foreach ($r in $results) {
        $rule = if ($r.Passes -eq 'yes') { 'passes' } else { 'does not pass' }
        [void]$sum.AppendLine("| [$($r.Name)]($($r.Name).md) | $($r.Result) | $($r.Score) | $($r.Issues) | $($r.Accepted) | $rule |")
    }
}
Write-Utf8File (Join-Path $ReportDir 'README.md') $sum.ToString()

Write-Host ''
if ($skillDirs.Count -eq 0) {
    Write-Host 'No skills found under skills/. Nothing to scan.'
    exit 0
}
$results | Format-Table -AutoSize | Out-String | Write-Host
if ($failed) {
    Write-Host 'Not every skill passes the publishing rule. Fix the findings, or review them and add a reason to security/accepted-findings.json.' -ForegroundColor Yellow
    exit 1
}
Write-Host 'All skills pass the publishing rule.' -ForegroundColor Green
exit 0
