<#
.SYNOPSIS
    ct.ps1 — Zero-dependency PowerShell CLI helper for ContextTree (Windows PowerShell 5.1+ / pwsh).

.DESCRIPTION
    Subcommands:
      context [Target]      Load full AGENTS.md inheritance chain + list companions + check thresholds.
      journal [options]     Unified chronological timeline across JOURNAL.md (and optional rotated archives).
      check                 Scan the whole ContextTree for maintenance thresholds.
      init <Path>           Initialize a new ContextTree root and save ~/.context-tree.json.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 context "Framework ContextTree"
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 journal -Days 14 -Tag hito
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 check
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0, Mandatory = $true)]
    [ValidateSet('context', 'journal', 'check', 'init')]
    [string]$Command,

    [Parameter(Position = 1)]
    [string]$Target,

    [string]$Root,
    [int]$Days = -1,
    [string]$Since,
    [string]$Until,
    [string]$Scope,
    [string]$Tag,
    [string]$Query,
    [switch]$Archived,
    [int]$Limit = 0,
    [ValidateSet('en', 'es')]
    [string]$Lang = 'en',
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$JOURNAL_MAX_BYTES = 50 * 1024
$JOURNAL_MAX_LINES = 900
$OUTPUT_MAX_FILES  = 50
$ARCHIVED_MAX_ITEMS = 300
$FRAMEWORK_DIR_RE  = '^(?:_\d+\s+)?(AI-Workspace|Apps|Wiki|Journal|Raw|Input|Output|Topics)$'

function Get-ConfigPath {
    return Join-Path $env:USERPROFILE '.context-tree.json'
}

function Read-Utf8Text([string]$Path) {
    return [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
}

function Write-Utf8NoBom([string]$Path, [string]$Content) {
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $enc)
}

function Test-FrameworkMarker([string]$AgentsPath) {
    if (-not (Test-Path -LiteralPath $AgentsPath -PathType Leaf)) { return $false }
    $txt = Read-Utf8Text $AgentsPath
    return ($txt -imatch '(?m)^#{1,3}\s+(?:ContextTree Framework|Framework ContextTree)\b')
}

function Find-RootUpwards([string]$StartDir) {
    $cur = [System.IO.Path]::GetFullPath($StartDir)
    $highest = $null
    while ($cur) {
        $leaf = Split-Path -Path $cur -Leaf
        if ($null -eq (Get-FrameworkBaseName $leaf)) {
            if (Test-FrameworkMarker (Join-Path $cur 'AGENTS.md')) { $highest = $cur }
        }
        $parent = Split-Path -Path $cur -Parent
        if (-not $parent -or $parent -eq $cur) { break }
        $cur = $parent
    }
    return $highest
}

function Resolve-ContextRoot([string]$ExplicitRoot) {
    if ($ExplicitRoot) {
        $p = [System.IO.Path]::GetFullPath($ExplicitRoot)
        if (Test-Path -LiteralPath $p -PathType Container) { return $p }
        throw "Specified root directory does not exist: $p"
    }

    # 1. User config pointer (~/.context-tree.json)
    $cfg = Get-ConfigPath
    if (Test-Path -LiteralPath $cfg -PathType Leaf) {
        try {
            $data = (Read-Utf8Text $cfg) | ConvertFrom-Json
            if ($data.root -and (Test-Path -LiteralPath $data.root -PathType Container)) {
                return [System.IO.Path]::GetFullPath($data.root)
            }
        } catch {}
    }

    # 2. Upwards from cwd or script location
    foreach ($probe in @((Get-Location).Path, $PSScriptRoot)) {
        if ($probe) {
            $found = Find-RootUpwards $probe
            if ($found) { return $found }
        }
    }

    # 3. Environment variable
    if ($env:CONTEXT_TREE_ROOT -and (Test-Path -LiteralPath $env:CONTEXT_TREE_ROOT -PathType Container)) {
        return [System.IO.Path]::GetFullPath($env:CONTEXT_TREE_ROOT)
    }

    throw "Could not locate ContextTree root. Pass -Root <path>, create ~/.context-tree.json, or run 'ct.ps1 init <path>'."
}

function Get-FrameworkBaseName([string]$DirName) {
    if ($DirName -imatch $FRAMEWORK_DIR_RE) { return $Matches[1].ToLowerInvariant() }
    return $null
}

function Get-RelativePath([string]$BaseDir, [string]$FullPath) {
    $b = $BaseDir.TrimEnd('\', '/')
    $f = $FullPath.TrimEnd('\', '/')
    if ($f.Equals($b, [System.StringComparison]::OrdinalIgnoreCase)) { return '' }
    if ($f.StartsWith($b + '\', [System.StringComparison]::OrdinalIgnoreCase) -or
        $f.StartsWith($b + '/', [System.StringComparison]::OrdinalIgnoreCase)) {
        return $f.Substring($b.Length + 1).Replace('\', '/')
    }
    return $null
}

function Test-InArchived([string]$FullPath, [string]$RootPath) {
    $rel = Get-RelativePath $RootPath $FullPath
    if (-not $rel) { return $false }
    foreach ($part in ($rel -split '/')) {
        if ($part.Equals('archived', [System.StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

function Resolve-TargetDir([string]$RootPath, [string]$Spec) {
    if (-not $Spec) {
        $cwd = (Get-Location).Path
        $rel = Get-RelativePath $RootPath $cwd
        if ($null -ne $rel) { return [System.IO.Path]::GetFullPath($cwd) }
        return $RootPath
    }

    if ([System.IO.Path]::IsPathRooted($Spec) -and (Test-Path -LiteralPath $Spec -PathType Container)) {
        $full = [System.IO.Path]::GetFullPath($Spec)
        if ($null -eq (Get-RelativePath $RootPath $full)) {
            throw "Target path is outside ContextTree root ($RootPath): $full"
        }
        return $full
    }

    $joined = Join-Path $RootPath $Spec
    if (Test-Path -LiteralPath $joined -PathType Container) {
        return [System.IO.Path]::GetFullPath($joined)
    }

    # Fuzzy match non-framework, non-archived directory under root
    $needle = $Spec.ToLowerInvariant()
    $matches = @()
    Get-ChildItem -LiteralPath $RootPath -Directory -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.Name.StartsWith('.')) { return }
        if (Test-InArchived $_.FullName $RootPath) { return }
        if ($null -ne (Get-FrameworkBaseName $_.Name)) { return }
        if ($_.Name.ToLowerInvariant().Contains($needle)) {
            $matches += $_.FullName
        }
    }

    if ($matches.Count -eq 1) { return $matches[0] }
    if ($matches.Count -gt 1) {
        $list = ($matches | Sort-Object | ForEach-Object { "  - " + (Get-RelativePath $RootPath $_) }) -join "`n"
        throw "Ambiguous topic match for '$Spec'. Matches:`n$list"
    }
    throw "Target path or topic not found under ${RootPath}: $Spec"
}

function Get-NodeWarnings([string]$NodeDir, [string]$RootPath) {
    $warns = @()
    $relNode = Get-RelativePath $RootPath $NodeDir
    if (-not $relNode) { $relNode = '[ROOT]' }

    $jfile = Join-Path $NodeDir 'JOURNAL.md'
    if (Test-Path -LiteralPath $jfile -PathType Leaf) {
        $info = Get-Item -LiteralPath $jfile
        $lines = ((Read-Utf8Text $jfile) -split "`r?`n").Count
        if ($info.Length -gt $JOURNAL_MAX_BYTES -or $lines -gt $JOURNAL_MAX_LINES) {
            $kb = [math]::Round($info.Length / 1024, 1)
            $warns += "$relNode/JOURNAL.md exceeds rotation threshold ($kb KB, $lines lines; limit ~50 KB / 900 lines)."
        }
    }

    Get-ChildItem -LiteralPath $NodeDir -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $base = Get-FrameworkBaseName $_.Name
        if ($base -eq 'output') {
            $cnt = @(Get-ChildItem -LiteralPath $_.FullName -File -ErrorAction SilentlyContinue).Count
            if ($cnt -gt $OUTPUT_MAX_FILES) {
                $warns += "$(Get-RelativePath $RootPath $_.FullName) has $cnt active files (limit $OUTPUT_MAX_FILES)."
            }
        }
        if ($base -in @('raw', 'output', 'topics')) {
            $arch = Join-Path $_.FullName 'Archived'
            if (Test-Path -LiteralPath $arch -PathType Container) {
                $flat = @(Get-ChildItem -LiteralPath $arch -ErrorAction SilentlyContinue | Where-Object {
                    -not ($_.PSIsContainer -and $_.Name -match '^\d{4}$')
                }).Count
                if ($flat -gt $ARCHIVED_MAX_ITEMS) {
                    $warns += "$(Get-RelativePath $RootPath $arch) has $flat flat items (limit $ARCHIVED_MAX_ITEMS; organize into Archived/YYYY/)."
                }
            }
        }
    }
    return $warns
}

function Invoke-ContextCommand {
    $rootPath = Resolve-ContextRoot $Root
    $targetDir = Resolve-TargetDir $rootPath $Target

    $chain = @($rootPath)
    $rel = Get-RelativePath $rootPath $targetDir
    if ($rel) {
        $cur = $rootPath
        foreach ($part in ($rel -split '/')) {
            $cur = Join-Path $cur $part
            $chain += $cur
        }
    }

    $level = 0
    $companions = @()
    foreach ($node in $chain) {
        $agents = Join-Path $node 'AGENTS.md'
        if (Test-Path -LiteralPath $agents -PathType Leaf) {
            $label = if ($node -eq $rootPath) { 'AGENTS.md' } else { Get-RelativePath $rootPath $agents }
            Write-Output "=== [Level $level] $label ==="
            Write-Output ((Read-Utf8Text $agents).TrimEnd())
            Write-Output ''
            $level++
        }

        Get-ChildItem -LiteralPath $node -File -ErrorAction SilentlyContinue | Where-Object {
            $_.Name -cmatch '^AGENTS_.+\.md$'
        } | Sort-Object Name | ForEach-Object {
            $companions += (Get-RelativePath $rootPath $_.FullName)
        }
    }

    if ($level -eq 0) {
        Write-Output "(No AGENTS.md files found along path from $rootPath to $targetDir)"
    }

    if ($companions.Count -gt 0) {
        Write-Output '=== Companion AGENTS_<slug>.md available (on demand) ==='
        foreach ($c in $companions) { Write-Output "- $c" }
        Write-Output ''
    }

    $warns = Get-NodeWarnings $targetDir $rootPath
    if ($warns.Count -gt 0) {
        Write-Output '=== Maintenance Warnings ==='
        foreach ($w in $warns) { Write-Output "- $w" }
    }
}

function Get-LogicalTopicLabel([string]$JournalFile, [string]$RootPath) {
    $parent = Split-Path -Path $JournalFile -Parent
    $parentName = Split-Path -Path $parent -Leaf
    if ((Get-FrameworkBaseName $parentName) -eq 'journal') {
        $parent = Split-Path -Path $parent -Parent
    }
    $rel = Get-RelativePath $RootPath $parent
    if (-not $rel) { return '[ROOT]' }
    $parts = @($rel -split '/' | Where-Object { $null -eq (Get-FrameworkBaseName $_) })
    if ($parts.Count -eq 0) { return '[ROOT]' }
    return ($parts -join ' / ')
}

function Parse-JournalFile([string]$Path, [string]$RootPath) {
    $results = New-Object System.Collections.ArrayList
    $label = Get-LogicalTopicLabel $Path $RootPath
    $currentDate = $null
    $lines = (Read-Utf8Text $Path) -split "`r?`n"

    foreach ($raw in $lines) {
        $line = $raw.Trim()
        if (-not $line) { continue }
        if ($line -match '^#\s*(\d{4}-\d{2}-\d{2})\s*$') {
            $currentDate = $Matches[1]
            continue
        }
        if ($currentDate -and $line -match '^(\d{4})\s*-\s*(.*)$') {
            $hhmm = $Matches[1]
            $rest = $Matches[2].Trim()
            $tags = @()
            $text = $rest
            if ($rest -match '^((?:#[^\s#]+\s*)+)-\s*(.*)$') {
                $tags = @($Matches[1].Trim() -split '\s+' | Where-Object { $_.StartsWith('#') })
                $text = $Matches[2].Trim()
            }
            [void]$results.Add([PSCustomObject]@{
                Date  = $currentDate
                Time  = $hhmm
                Topic = $label
                Tags  = $tags
                Text  = $text
            })
        } elseif ($currentDate -and $results.Count -gt 0) {
            $results[$results.Count - 1].Text = $results[$results.Count - 1].Text + ' ' + $line
        }
    }
    return $results
}

function Invoke-JournalCommand {
    $rootPath = Resolve-ContextRoot $Root
    $scopeDir = if ($Scope) { Resolve-TargetDir $rootPath $Scope } else { $rootPath }

    $sinceDate = $Since
    if ($Days -ge 0) {
        $sinceDate = (Get-Date).AddDays(-$Days).ToString('yyyy-MM-dd')
    }

    $tagFilter = $null
    if ($Tag) {
        $tagFilter = if ($Tag.StartsWith('#')) { $Tag.ToLowerInvariant() } else { '#' + $Tag.ToLowerInvariant() }
    }
    $queryFilter = if ($Query) { $Query.ToLowerInvariant() } else { $null }

    $journalFiles = @()
    $allFiles = @(Get-ChildItem -LiteralPath $scopeDir -File -Recurse -ErrorAction SilentlyContinue)
    foreach ($f in $allFiles) {
        if (-not $Archived -and (Test-InArchived $f.FullName $rootPath)) { continue }
        $parentName = Split-Path -Path $f.DirectoryName -Leaf
        if ($f.Name -ceq 'JOURNAL.md') {
            $journalFiles += $f.FullName
        } elseif ($Archived -and (Get-FrameworkBaseName $parentName) -eq 'journal' -and $f.Extension -ieq '.md') {
            $journalFiles += $f.FullName
        }
    }

    $allEntries = @()
    foreach ($jf in ($journalFiles | Sort-Object -Unique)) {
        $allEntries += Parse-JournalFile $jf $rootPath
    }

    $filtered = @($allEntries | Where-Object {
        if ($sinceDate -and $_.Date -lt $sinceDate) { return $false }
        if ($Until -and $_.Date -gt $Until) { return $false }
        if ($tagFilter) {
            $lowTags = @($_.Tags | ForEach-Object { $_.ToLowerInvariant() })
            if ($lowTags -notcontains $tagFilter) { return $false }
        }
        if ($queryFilter) {
            $blob = ($_.Text + ' ' + ($_.Tags -join ' ') + ' ' + $_.Topic).ToLowerInvariant()
            if (-not $blob.Contains($queryFilter)) { return $false }
        }
        return $true
    } | Sort-Object Date, Time, Topic)

    if ($Limit -gt 0 -and $filtered.Count -gt $Limit) {
        $filtered = $filtered[($filtered.Count - $Limit)..($filtered.Count - 1)]
    }

    if ($filtered.Count -eq 0) {
        Write-Output 'No matching journal entries found.'
        return
    }

    foreach ($e in $filtered) {
        $tagCol = if ($e.Tags.Count -gt 0) { $e.Tags -join ' ' } else { '-' }
        Write-Output "$($e.Date) $($e.Time) | $($e.Topic) | $tagCol | $($e.Text)"
    }
}

function Invoke-CheckCommand {
    $rootPath = Resolve-ContextRoot $Root
    $warns = @()
    $journalsChecked = 0
    $outputsChecked  = 0
    $archivesChecked = 0

    $dirs = @($rootPath) + @(Get-ChildItem -LiteralPath $rootPath -Directory -Recurse -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    foreach ($d in $dirs) {
        $name = Split-Path -Path $d -Leaf
        if ($name.StartsWith('.')) { continue }

        $jfile = Join-Path $d 'JOURNAL.md'
        if ((Test-Path -LiteralPath $jfile -PathType Leaf) -and -not (Test-InArchived $d $rootPath)) {
            $journalsChecked++
            $info = Get-Item -LiteralPath $jfile
            $lines = ((Read-Utf8Text $jfile) -split "`r?`n").Count
            if ($info.Length -gt $JOURNAL_MAX_BYTES -or $lines -gt $JOURNAL_MAX_LINES) {
                $kb = [math]::Round($info.Length / 1024, 1)
                $warns += "[JOURNAL] $(Get-RelativePath $rootPath $jfile): $kb KB, $lines lines (rotate > ~50 KB / 900 lines)."
            }
        }

        $base = Get-FrameworkBaseName $name
        if ($base -eq 'output' -and -not (Test-InArchived $d $rootPath)) {
            $outputsChecked++
            $cnt = @(Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue).Count
            if ($cnt -gt $OUTPUT_MAX_FILES) {
                $warns += "[OUTPUT]  $(Get-RelativePath $rootPath $d): $cnt active files (archive oldest > $OUTPUT_MAX_FILES)."
            }
        }

        if ($name.Equals('archived', [System.StringComparison]::OrdinalIgnoreCase)) {
            $archivesChecked++
            $flat = @(Get-ChildItem -LiteralPath $d -ErrorAction SilentlyContinue | Where-Object {
                -not ($_.PSIsContainer -and $_.Name -match '^\d{4}$')
            }).Count
            if ($flat -gt $ARCHIVED_MAX_ITEMS) {
                $warns += "[ARCHIVE] $(Get-RelativePath $rootPath $d): $flat flat items (subdivide into Archived/YYYY/ > $ARCHIVED_MAX_ITEMS)."
            }
        }
    }

    if ($warns.Count -eq 0) {
        Write-Output "OK: checked $journalsChecked journal(s), $outputsChecked output folder(s), $archivesChecked archive folder(s). No maintenance needed."
    } else {
        Write-Output "Found $($warns.Count) maintenance item(s):"
        foreach ($w in $warns) { Write-Output "- $w" }
    }
}

function Invoke-InitCommand {
    if (-not $Target) { throw "Please provide a target path: ct.ps1 init <Path>" }
    $dest = [System.IO.Path]::GetFullPath($Target)
    New-Item -ItemType Directory -Path $dest -Force | Out-Null

    $tplName = if ($Lang -eq 'es') { 'AGENTS.es.md' } else { 'AGENTS.md' }
    $tplPath = Join-Path (Split-Path -Path $PSScriptRoot -Parent) (Join-Path 'templates' $tplName)
    $destAgents = Join-Path $dest 'AGENTS.md'

    if (-not (Test-Path -LiteralPath $destAgents) -or $Force) {
        if (-not (Test-Path -LiteralPath $tplPath -PathType Leaf)) {
            throw "Template not found at $tplPath"
        }
        Copy-Item -LiteralPath $tplPath -Destination $destAgents -Force
        Write-Output "Created $destAgents from $tplName"
    } else {
        Write-Output "Kept existing $destAgents (use -Force to overwrite)"
    }

    $destJournal = Join-Path $dest 'JOURNAL.md'
    if (-not (Test-Path -LiteralPath $destJournal)) {
        $now = Get-Date
        $msg = if ($Lang -eq 'es') {
            "# $($now.ToString('yyyy-MM-dd'))`n$($now.ToString('HHmm')) - #hito - Inicializada la raíz de ContextTree.`n"
        } else {
            "# $($now.ToString('yyyy-MM-dd'))`n$($now.ToString('HHmm')) - #milestone - Initialized ContextTree root.`n"
        }
        Write-Utf8NoBom $destJournal $msg
        Write-Output "Created $destJournal"
    }

    $aiWs = Join-Path $dest '_00 AI-Workspace'
    New-Item -ItemType Directory -Path $aiWs -Force | Out-Null
    foreach ($scriptName in @('ct.py', 'ct.ps1')) {
        $srcScript = Join-Path $PSScriptRoot $scriptName
        if (Test-Path -LiteralPath $srcScript -PathType Leaf) {
            $dstScript = Join-Path $aiWs $scriptName
            if (-not (Test-Path -LiteralPath $dstScript) -or $Force) {
                Copy-Item -LiteralPath $srcScript -Destination $dstScript -Force
                Write-Output "Installed $dstScript"
            }
        }
    }

    $cfg = Get-ConfigPath
    $json = (@{ root = $dest } | ConvertTo-Json) + "`n"
    Write-Utf8NoBom $cfg $json
    Write-Output "Saved pointer in $cfg"
    Write-Output ''
    Write-Output 'Optional snippet for your global harness instructions (AGENTS.md / CLAUDE.md / GEMINI.md):'
    Write-Output ''
    Write-Output '## ContextTree'
    Write-Output "- My ContextTree root is located at ``$dest``."
    Write-Output "- At the start of every session, load ``$dest/AGENTS.md`` and follow its rules."
    Write-Output "- When working on a specific topic (or an external repo referenced by a topic), load the full ``AGENTS.md`` inheritance chain from ``$dest`` down to that topic."
}

switch ($Command) {
    'context' { Invoke-ContextCommand }
    'journal' { Invoke-JournalCommand }
    'check'   { Invoke-CheckCommand }
    'init'    { Invoke-InitCommand }
}
