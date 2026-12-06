<#
.SYNOPSIS
    ct.ps1 — Zero-dependency PowerShell CLI helper for ContextTree Framework (Windows PowerShell 5.1+ / pwsh).

.DESCRIPTION
    Subcommands:
      context [Target]      Load full AGENTS.md inheritance chain + target TODO.md + companions + warnings.
      topics [Target]       List subtopics with their AGENTS.md description (-Recursive, -Archived).
      journal [options]     Unified chronological timeline across JOURNAL.md (and optional rotated archives).
      check                 Scan the whole ContextTree for maintenance thresholds and version mismatches.
      maintain [options]    Rotate oversized JOURNAL.md files and archive oldest *Output files (keep 15).
      init <Path>           Initialize a new ContextTree root and save ~/.context-tree.json.
      -Version              Print CLI version.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 context "Framework ContextTree"
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 topics -Recursive
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 journal -Days 14 -Tag hito
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 check
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 maintain -DryRun
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('context', 'topics', 'journal', 'check', 'maintain', 'init', 'version')]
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
    [Alias('r')]
    [switch]$Recursive,
    [int]$Limit = 0,
    [ValidateSet('en', 'es')]
    [string]$Lang = 'en',
    [switch]$Force,
    [switch]$DryRun,
    [switch]$Version
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$CLI_VERSION          = '1.2.0'
$RELEASES_URL         = 'https://github.com/garrese/context-tree-framework/tree/main/releases'
$JOURNAL_MAX_BYTES    = 50 * 1024
$JOURNAL_MAX_LINES    = 900
$JOURNAL_KEEP_ENTRIES = 20
$OUTPUT_MAX_FILES     = 25
$OUTPUT_KEEP_FILES    = 15
$SCRATCH_MAX_FILES    = 25
$SCRATCH_KEEP_FILES   = 15
$ARCHIVED_MAX_ITEMS   = 300
$FRAMEWORK_DIR_RE     = '^(?:_\d+\s+|_+)?(AI-Workspace|Wiki|Journal|Raw|Input|Output|Topics)$'

if ($Version -or $Command -eq 'version') {
    Write-Output "ContextTree CLI v$CLI_VERSION"
    exit 0
}

if (-not $Command) {
    throw "Please specify a subcommand: context, topics, journal, check, maintain, init (or -Version)."
}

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

function Get-FrameworkBaseName([string]$DirName) {
    if ($DirName -imatch $FRAMEWORK_DIR_RE) { return $Matches[1].ToLowerInvariant() }
    return $null
}

function Test-FrameworkMarker([string]$AgentsPath) {
    if (-not (Test-Path -LiteralPath $AgentsPath -PathType Leaf)) { return $false }
    $txt = Read-Utf8Text $AgentsPath
    return ($txt -imatch '(?m)^#{1,3}\s+(?:ContextTree Framework|Framework ContextTree)\b')
}

function Get-AgentsVersion([string]$AgentsPath) {
    if (-not (Test-Path -LiteralPath $AgentsPath -PathType Leaf)) { return $null }
    $txt = Read-Utf8Text $AgentsPath
    if ($txt -imatch '(?m)^>\s*v?(\d+\.\d+\.\d+)\b') { return $Matches[1] }
    return $null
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

    # 1. Upwards from script location (if bundled inside a tree) or cwd (safe for multi-instance setups)
    foreach ($probe in @($PSScriptRoot, (Get-Location).Path)) {
        if ($probe) {
            $found = Find-RootUpwards $probe
            if ($found) { return $found }
        }
    }

    # 2. User config pointer (~/.context-tree.json)
    $cfg = Get-ConfigPath
    if (Test-Path -LiteralPath $cfg -PathType Leaf) {
        try {
            $data = (Read-Utf8Text $cfg) | ConvertFrom-Json
            if ($data.root -and (Test-Path -LiteralPath $data.root -PathType Container)) {
                return [System.IO.Path]::GetFullPath($data.root)
            }
        } catch {}
    }

    # 3. Environment variable
    if ($env:CONTEXT_TREE_ROOT -and (Test-Path -LiteralPath $env:CONTEXT_TREE_ROOT -PathType Container)) {
        return [System.IO.Path]::GetFullPath($env:CONTEXT_TREE_ROOT)
    }

    throw "Could not locate ContextTree root. Pass -Root <path>, create ~/.context-tree.json, or run 'ct.ps1 init <path>'."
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

function Find-ScratchDir([string]$NodeDir) {
    $aiDirs = Get-ChildItem -LiteralPath $NodeDir -Directory -ErrorAction SilentlyContinue | Sort-Object Name
    foreach ($d in $aiDirs) {
        if ((Get-FrameworkBaseName $d.Name) -eq 'ai-workspace') {
            $sub = Get-ChildItem -LiteralPath $d.FullName -Directory -ErrorAction SilentlyContinue | Where-Object {
                $_.Name.Equals('scratch', [System.StringComparison]::OrdinalIgnoreCase)
            } | Select-Object -First 1
            if ($sub) { return $sub.FullName }
        }
    }
    return $null
}

function Get-MdDescription([string]$MdFile) {
    $lines = (Read-Utf8Text $MdFile) -split "`r?`n"
    if ($lines.Count -eq 0 -or $lines[0].Trim() -ne '---') { return '(no description)' }
    $endIdx = -1
    $maxScan = [Math]::Min($lines.Count, 40)
    for ($i = 1; $i -lt $maxScan; $i++) {
        if ($lines[$i].Trim() -eq '---') { $endIdx = $i; break }
    }
    if ($endIdx -lt 0) { return '(no description)' }
    for ($i = 1; $i -lt $endIdx; $i++) {
        if ($lines[$i] -imatch '^\s*description\s*:\s*(.*)$') {
            $val = $Matches[1].Trim()
            if ($val -in @('>', '|', '>-', '|-')) {
                $parts = @()
                for ($j = $i + 1; $j -lt $endIdx; $j++) {
                    if ($lines[$j] -match '^[ \t]+') { $parts += $lines[$j].Trim() }
                    else { break }
                }
                $val = ($parts -join ' ').Trim()
            } elseif ($val.Length -ge 2 -and (($val.StartsWith('"') -and $val.EndsWith('"')) -or ($val.StartsWith("'") -and $val.EndsWith("'")))) {
                $val = $val.Substring(1, $val.Length - 2).Trim()
            }
            if ($val) { return $val }
            return '(no description)'
        }
    }
    return '(no description)'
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
            $warns += "$relNode/JOURNAL.md exceeds rotation threshold ($kb KB, $lines lines; limit ~50 KB / $JOURNAL_MAX_LINES lines)."
        }
    }

    Get-ChildItem -LiteralPath $NodeDir -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $base = Get-FrameworkBaseName $_.Name
        if ($base -eq 'output') {
            $cnt = @(Get-ChildItem -LiteralPath $_.FullName -File -ErrorAction SilentlyContinue).Count
            if ($cnt -gt $OUTPUT_MAX_FILES) {
                $warns += "$(Get-RelativePath $RootPath $_.FullName) has $cnt active files (limit $OUTPUT_MAX_FILES; archive oldest keeping $OUTPUT_KEEP_FILES)."
            }
        }
        if ($base -eq 'ai-workspace') {
            $scratch = Find-ScratchDir $NodeDir
            if ($scratch) {
                $scnt = @(Get-ChildItem -LiteralPath $scratch -File -ErrorAction SilentlyContinue).Count
                if ($scnt -gt $SCRATCH_MAX_FILES) {
                    $warns += "$(Get-RelativePath $RootPath $scratch) has $scnt active scratchpads (limit $SCRATCH_MAX_FILES; archive oldest keeping $SCRATCH_KEEP_FILES)."
                }
                $sArch = Join-Path $scratch 'Archived'
                if (Test-Path -LiteralPath $sArch -PathType Container) {
                    $flat = @(Get-ChildItem -LiteralPath $sArch -ErrorAction SilentlyContinue | Where-Object {
                        -not ($_.PSIsContainer -and $_.Name -match '^\d{4}$')
                    }).Count
                    if ($flat -gt $ARCHIVED_MAX_ITEMS) {
                        $warns += "$(Get-RelativePath $RootPath $sArch) has $flat flat items (limit $ARCHIVED_MAX_ITEMS; organize into Archived/YYYY/)."
                    }
                }
            }
        }
        if ($base -in @('input', 'raw', 'output', 'topics')) {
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

    $todoFile = Join-Path $targetDir 'TODO.md'
    if (Test-Path -LiteralPath $todoFile -PathType Leaf) {
        $todoText = (Read-Utf8Text $todoFile).Trim()
        if ($todoText) {
            $todoLabel = if ($targetDir -eq $rootPath) { 'TODO.md' } else { Get-RelativePath $rootPath $todoFile }
            Write-Output "=== Active TODO ($todoLabel) ==="
            Write-Output $todoText
            Write-Output ''
        }
    }

    if ($companions.Count -gt 0) {
        Write-Output '=== Companion AGENTS_<slug>.md available (on demand) ==='
        foreach ($c in $companions) { Write-Output "- $c" }
        Write-Output ''
    }

    $scratchDir = Find-ScratchDir $targetDir
    if ($scratchDir) {
        $sFiles = @(Get-ChildItem -LiteralPath $scratchDir -File -ErrorAction SilentlyContinue | Where-Object { -not $_.Name.StartsWith('.') })
        if ($sFiles.Count -gt 0) {
            $sSorted = @($sFiles | Sort-Object { Get-OutputSortKey $_ } -Descending)
            $dash = [char]0x2014
            Write-Output "=== Scratchpads ($(Get-RelativePath $rootPath $scratchDir)) ==="
            foreach ($sf in $sSorted) {
                $desc = Get-MdDescription $sf.FullName
                Write-Output "- $($sf.Name) $dash $desc"
            }
            Write-Output ''
        }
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
    $scratchChecked  = 0
    $archivesChecked = 0

    $rootVer = Get-AgentsVersion (Join-Path $rootPath 'AGENTS.md')
    if ($rootVer -and $rootVer -ne $CLI_VERSION) {
        $warns += "[VERSION] CLI is v$CLI_VERSION while root AGENTS.md declares v$rootVer. See migration notes: $RELEASES_URL"
    }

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
                $warns += "[JOURNAL] $(Get-RelativePath $rootPath $jfile): $kb KB, $lines lines (rotate > ~50 KB / $JOURNAL_MAX_LINES lines)."
            }
        }

        $base = Get-FrameworkBaseName $name
        if ($base -eq 'output' -and -not (Test-InArchived $d $rootPath)) {
            $outputsChecked++
            $cnt = @(Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue).Count
            if ($cnt -gt $OUTPUT_MAX_FILES) {
                $warns += "[OUTPUT]  $(Get-RelativePath $rootPath $d): $cnt active files (archive oldest > $OUTPUT_MAX_FILES, keep $OUTPUT_KEEP_FILES)."
            }
        }

        $parentLeaf = Split-Path -Path (Split-Path -Path $d -Parent) -Leaf
        if ($name.Equals('scratch', [System.StringComparison]::OrdinalIgnoreCase) -and (Get-FrameworkBaseName $parentLeaf) -eq 'ai-workspace' -and -not (Test-InArchived $d $rootPath)) {
            $scratchChecked++
            $cnt = @(Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue).Count
            if ($cnt -gt $SCRATCH_MAX_FILES) {
                $warns += "[SCRATCH] $(Get-RelativePath $rootPath $d): $cnt active scratchpads (archive oldest > $SCRATCH_MAX_FILES, keep $SCRATCH_KEEP_FILES)."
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
        Write-Output "OK (v$CLI_VERSION): checked $journalsChecked journal(s), $outputsChecked output folder(s), $scratchChecked scratch folder(s), $archivesChecked archive folder(s). No maintenance needed."
    } else {
        Write-Output "Found $($warns.Count) maintenance item(s):"
        foreach ($w in $warns) { Write-Output "- $w" }
    }
}

function Get-UniqueDestPath([string]$DestPath) {
    if (-not (Test-Path -LiteralPath $DestPath)) { return $DestPath }
    $dir  = Split-Path -Path $DestPath -Parent
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($DestPath)
    $ext  = [System.IO.Path]::GetExtension($DestPath)
    $idx  = 2
    while ($true) {
        $cand = Join-Path $dir "$stem ($idx)$ext"
        if (-not (Test-Path -LiteralPath $cand)) { return $cand }
        $idx++
    }
}

function Find-OrDefaultJournalDir([string]$NodeDir) {
    $existing = Get-ChildItem -LiteralPath $NodeDir -Directory -ErrorAction SilentlyContinue | Where-Object {
        (Get-FrameworkBaseName $_.Name) -eq 'journal'
    } | Select-Object -First 1
    if ($existing) { return $existing.FullName }
    return (Join-Path $NodeDir '__Journal')
}

function Convert-IsoToYyMmDd([string]$IsoDate) {
    return $IsoDate.Substring(2, 2) + $IsoDate.Substring(5, 2) + $IsoDate.Substring(8, 2)
}

function Get-OutputSortKey([System.IO.FileInfo]$FileInfo) {
    if ($FileInfo.Name -match '^(\d{6}|\d{8})(?:\s+(\d{4}))?\b') {
        $dpart = $Matches[1]
        $tpart = if ($Matches[2]) { $Matches[2] } else { '0000' }
        if ($dpart.Length -eq 6) { $dpart = '20' + $dpart }
        return "${dpart}_${tpart}|$($FileInfo.Name.ToLowerInvariant())"
    }
    $mt = $FileInfo.LastWriteTime.ToString('yyyyMMdd_HHmm')
    return "${mt}|$($FileInfo.Name.ToLowerInvariant())"
}

function Invoke-RotateJournalFile([string]$JFile, [string]$RootPath, [bool]$IsDryRun) {
    $info = Get-Item -LiteralPath $JFile
    $text = Read-Utf8Text $JFile
    $lines = $text -split "`r?`n"
    if ($info.Length -le $JOURNAL_MAX_BYTES -and $lines.Count -le $JOURNAL_MAX_LINES) { return $null }

    $preamble = New-Object System.Collections.ArrayList
    $blocks = New-Object System.Collections.ArrayList
    $curDate = $null
    $curLines = $null
    $curEntries = 0

    foreach ($line in $lines) {
        $trimmed = $line.Trim()
        if ($trimmed -match '^#\s*(\d{4}-\d{2}-\d{2})\s*$') {
            if ($null -ne $curDate) {
                [void]$blocks.Add([PSCustomObject]@{ Date = $curDate; Lines = $curLines; Entries = $curEntries })
            }
            $curDate = $Matches[1]
            $curLines = New-Object System.Collections.ArrayList
            [void]$curLines.Add($line)
            $curEntries = 0
        } else {
            if ($null -eq $curDate) {
                [void]$preamble.Add($line)
            } else {
                [void]$curLines.Add($line)
                if ($trimmed -match '^(\d{4})\s*-\s*(.*)$') { $curEntries++ }
            }
        }
    }
    if ($null -ne $curDate) {
        [void]$blocks.Add([PSCustomObject]@{ Date = $curDate; Lines = $curLines; Entries = $curEntries })
    }

    $relJ = Get-RelativePath $RootPath $JFile
    if ($blocks.Count -lt 2) {
        return "[SKIP]    ${relJ}: exceeds threshold but has fewer than 2 date headings; split manually."
    }

    # Sort date blocks oldest -> newest so rotation works for both newest-first and legacy oldest-first journals
    $sortedBlocks = @($blocks | Sort-Object Date)

    $keptEntries = 0
    $splitIdx = $sortedBlocks.Count - 1
    for ($i = $sortedBlocks.Count - 1; $i -ge 1; $i--) {
        $keptEntries += $sortedBlocks[$i].Entries
        $splitIdx = $i
        if ($keptEntries -ge $JOURNAL_KEEP_ENTRIES) { break }
    }

    $oldBlocks  = @($sortedBlocks[0..($splitIdx - 1)])
    $keepBlocks = @($sortedBlocks[$splitIdx..($sortedBlocks.Count - 1)])

    $firstD = Convert-IsoToYyMmDd $oldBlocks[0].Date
    $lastD  = Convert-IsoToYyMmDd $oldBlocks[$oldBlocks.Count - 1].Date
    $journalDir = Find-OrDefaultJournalDir (Split-Path -Path $JFile -Parent)
    $archPath = Get-UniqueDestPath (Join-Path $journalDir "$firstD-$lastD journal.md")
    $relArch = Get-RelativePath $RootPath $archPath

    $oldCount  = ($oldBlocks | Measure-Object -Property Entries -Sum).Sum
    $keepCount = ($keepBlocks | Measure-Object -Property Entries -Sum).Sum

    if ($IsDryRun) {
        return "[DRY-RUN] Rotate ${relJ}: move $oldCount entries ($($oldBlocks.Count) date blocks) -> $relArch, keep $keepCount recent entries."
    }

    New-Item -ItemType Directory -Path $journalDir -Force | Out-Null
    # Write newest date blocks first (reverse chronological order)
    $oldDesc  = @($oldBlocks | Sort-Object Date -Descending)
    $keepDesc = @($keepBlocks | Sort-Object Date -Descending)
    $oldJoined = (@($oldDesc | ForEach-Object { $_.Lines -join "`n" }) -join "`n").Trim() + "`n"
    $keepParts = @()
    $preText = ($preamble -join "`n").Trim()
    if ($preText) { $keepParts += $preText }
    $keepParts += (@($keepDesc | ForEach-Object { $_.Lines -join "`n" }) -join "`n").Trim()
    $keepJoined = ($keepParts -join "`n`n").Trim() + "`n"

    Write-Utf8NoBom $archPath $oldJoined
    Write-Utf8NoBom $JFile $keepJoined
    return "[JOURNAL] Rotated ${relJ}: moved $oldCount entries -> $relArch, kept $keepCount recent entries."
}

function Invoke-ArchiveCappedDir([string]$TargetDir, [string]$RootPath, [bool]$IsDryRun, [int]$MaxFiles, [int]$KeepFiles, [string]$Tag) {
    $activeFiles = @(Get-ChildItem -LiteralPath $TargetDir -File -ErrorAction SilentlyContinue)
    if ($activeFiles.Count -le $MaxFiles) { return $null }

    $sorted = @($activeFiles | Sort-Object { Get-OutputSortKey $_ })
    $moveCount = $sorted.Count - $KeepFiles
    $toArchive = @($sorted[0..($moveCount - 1)])
    $archDir = Join-Path $TargetDir 'Archived'
    $relOut = Get-RelativePath $RootPath $TargetDir

    if ($IsDryRun) {
        return "[DRY-RUN] Archive ${relOut}: move $($toArchive.Count) oldest files -> $relOut/Archived/, keep $KeepFiles active."
    }

    New-Item -ItemType Directory -Path $archDir -Force | Out-Null
    foreach ($f in $toArchive) {
        $dest = Get-UniqueDestPath (Join-Path $archDir $f.Name)
        Move-Item -LiteralPath $f.FullName -Destination $dest
    }
    $padded = $Tag.PadRight(7)
    return "[$padded] Archived $($toArchive.Count) oldest files from $relOut -> $relOut/Archived/ (kept $KeepFiles active)."
}

function Invoke-MaintainCommand {
    $rootPath = Resolve-ContextRoot $Root
    $scopeDir = if ($Scope) { Resolve-TargetDir $rootPath $Scope } else { $rootPath }
    $actions = @()

    $dirs = @($scopeDir) + @(Get-ChildItem -LiteralPath $scopeDir -Directory -Recurse -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    foreach ($d in $dirs) {
        $name = Split-Path -Path $d -Leaf
        if ($name.StartsWith('.')) { continue }
        if (Test-InArchived $d $rootPath) { continue }

        $jfile = Join-Path $d 'JOURNAL.md'
        if (Test-Path -LiteralPath $jfile -PathType Leaf) {
            $res = Invoke-RotateJournalFile $jfile $rootPath ([bool]$DryRun)
            if ($res) { $actions += $res }
        }

        if ((Get-FrameworkBaseName $name) -eq 'output') {
            $res = Invoke-ArchiveCappedDir $d $rootPath ([bool]$DryRun) $OUTPUT_MAX_FILES $OUTPUT_KEEP_FILES 'OUTPUT'
            if ($res) { $actions += $res }
        }

        $parentLeaf = Split-Path -Path (Split-Path -Path $d -Parent) -Leaf
        if ($name.Equals('scratch', [System.StringComparison]::OrdinalIgnoreCase) -and (Get-FrameworkBaseName $parentLeaf) -eq 'ai-workspace') {
            $res = Invoke-ArchiveCappedDir $d $rootPath ([bool]$DryRun) $SCRATCH_MAX_FILES $SCRATCH_KEEP_FILES 'SCRATCH'
            if ($res) { $actions += $res }
        }
    }

    if ($actions.Count -eq 0) {
        Write-Output "OK (v$CLI_VERSION): nothing to maintain."
    } else {
        foreach ($a in $actions) { Write-Output $a }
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
            "# $($now.ToString('yyyy-MM-dd'))`n$($now.ToString('HHmm')) - #hito - Inicializada la raíz de ContextTree (v$CLI_VERSION).`n"
        } else {
            "# $($now.ToString('yyyy-MM-dd'))`n$($now.ToString('HHmm')) - #milestone - Initialized ContextTree root (v$CLI_VERSION).`n"
        }
        Write-Utf8NoBom $destJournal $msg
        Write-Output "Created $destJournal"
    }

    $aiWs = Join-Path $dest '__AI-Workspace'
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

function Get-AgentsDescription([string]$NodeDir) {
    $agents = Join-Path $NodeDir 'AGENTS.md'
    if (-not (Test-Path -LiteralPath $agents -PathType Leaf)) { return '(no AGENTS.md)' }
    return (Get-MdDescription $agents)
}

function Get-SubtopicItems([string]$NodeDir, [bool]$IncludeArchived) {
    $active = @()
    $archList = @()
    $dirs = Get-ChildItem -LiteralPath $NodeDir -Directory -ErrorAction SilentlyContinue | Sort-Object Name
    foreach ($d in $dirs) {
        if ((Get-FrameworkBaseName $d.Name) -ne 'topics') { continue }
        $tDirs = Get-ChildItem -LiteralPath $d.FullName -Directory -ErrorAction SilentlyContinue | Sort-Object Name
        foreach ($item in $tDirs) {
            if ($item.Name.StartsWith('.')) { continue }
            if ($item.Name.Equals('archived', [System.StringComparison]::OrdinalIgnoreCase)) {
                if ($IncludeArchived) {
                    $aDirs = Get-ChildItem -LiteralPath $item.FullName -Directory -ErrorAction SilentlyContinue | Sort-Object Name
                    foreach ($a in $aDirs) {
                        if ($a.Name.StartsWith('.')) { continue }
                        if ($a.Name -match '^\d{4}$') {
                            Get-ChildItem -LiteralPath $a.FullName -Directory -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object {
                                if (-not $_.Name.StartsWith('.')) { $archList += $_ }
                            }
                        } else {
                            $archList += $a
                        }
                    }
                }
                continue
            }
            $active += $item
        }
    }
    $res = @()
    foreach ($p in ($active | Sort-Object Name)) {
        $res += [PSCustomObject]@{ Dir = $p; IsArchived = $false }
    }
    if ($IncludeArchived) {
        foreach ($p in ($archList | Sort-Object Name)) {
            $res += [PSCustomObject]@{ Dir = $p; IsArchived = $true }
        }
    }
    return $res
}

function Write-TopicsTree([string]$NodeDir, [int]$Depth, [bool]$Recurse, [bool]$IncludeArchived, [ref]$CountRef) {
    $items = Get-SubtopicItems $NodeDir $IncludeArchived
    $indent = '  ' * $Depth
    $dash = [char]0x2014
    foreach ($it in $items) {
        $CountRef.Value++
        $desc = Get-AgentsDescription $it.Dir.FullName
        $archTag = if ($it.IsArchived) { ' [archived]' } else { '' }
        Write-Output "${indent}- $($it.Dir.Name)${archTag} $dash ${desc}"
        if ($Recurse) {
            Write-TopicsTree $it.Dir.FullName ($Depth + 1) $Recurse $IncludeArchived $CountRef
        }
    }
}

function Invoke-TopicsCommand {
    $rootPath = Resolve-ContextRoot $Root
    $targetDir = Resolve-TargetDir $rootPath $Target
    $rel = Get-RelativePath $rootPath $targetDir
    $label = if ($rel) { $rel } else { '[ROOT]' }
    Write-Output "=== Topics ($label) ==="
    $count = 0
    Write-TopicsTree $targetDir 0 ([bool]$Recursive) ([bool]$Archived) ([ref]$count)
    if ($count -eq 0) {
        Write-Output '(No subtopics found)'
    }
}

switch ($Command) {
    'context'  { Invoke-ContextCommand }
    'topics'   { Invoke-TopicsCommand }
    'journal'  { Invoke-JournalCommand }
    'check'    { Invoke-CheckCommand }
    'maintain' { Invoke-MaintainCommand }
    'init'     { Invoke-InitCommand }
}
