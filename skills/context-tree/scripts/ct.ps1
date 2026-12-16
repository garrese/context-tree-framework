<#
.SYNOPSIS
    ct.ps1 — Zero-dependency PowerShell CLI helper for ContextTree Framework (Windows PowerShell 5.1+ / pwsh).

.DESCRIPTION
    Subcommands:
      context [Target]      Load full AGENTS.md inheritance chain + target TODO.md + companions + warnings.
      topics [Target]       List subtopics with their AGENTS.md description (-Recursive, -Archived).
      search [Query]        Layered content search and metadata catalog (-Layers, -Include, -Deep, -All, -Tag).
      journal [options]     Unified chronological timeline across JOURNAL.md, __Journal/, and Archived/.
      check                 Scan the whole ContextTree for maintenance thresholds and version mismatches.
      maintain [options]    Rotate oversized JOURNAL.md files and archive oldest *Output files (keep 15).
      init <Path>           Initialize a new ContextTree root and save ~/.context-tree.json.
      -Version              Print CLI version.

.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 context "Framework ContextTree"
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 topics -Recursive
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 search "rclone" -Include outputs
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 journal -Days 14 -Tag hito
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 check
    powershell -NoProfile -ExecutionPolicy Bypass -File ct.ps1 maintain -DryRun
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('context', 'topics', 'search', 'journal', 'check', 'maintain', 'init', 'version')]
    [string]$Command,

    [Parameter(Position = 1)]
    [string]$Target,

    [string]$Root,
    [int]$Days = -1,
    [string]$Since,
    [string]$Until,
    [string[]]$Scope,
    [string[]]$Tag,
    [string]$Query,
    [string[]]$Layers,
    [string[]]$Include,
    [switch]$Deep,
    [switch]$All,
    [switch]$MetaOnly,
    [switch]$NotArchived,
    [switch]$Archived,
    [Alias('r')]
    [switch]$Recursive,
    [Alias('C')]
    [int]$Context = 0,
    [int]$MaxMatches = 3,
    [int]$Limit = -1,
    [ValidateSet('en', 'es')]
    [string]$Lang = 'en',
    [switch]$Force,
    [switch]$DryRun,
    [switch]$Version
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$CLI_VERSION                = '1.3.0'
$RELEASES_URL               = 'https://github.com/garrese/context-tree-framework/tree/main/releases'
$JOURNAL_MAX_BYTES          = 50 * 1024
$JOURNAL_MAX_LINES          = 900
$JOURNAL_KEEP_ENTRIES       = 20
$OUTPUT_MAX_FILES           = 25
$OUTPUT_KEEP_FILES          = 15
$MEMOS_MAX_FILES            = 25
$MEMOS_KEEP_FILES           = 15
$ARCHIVED_MAX_ITEMS         = 300
$SEARCH_DEFAULT_LIMIT       = 20
$SEARCH_MAX_FILE_BYTES      = 5 * 1024 * 1024
$SEARCH_MAX_LINE_LEN        = 200
$SEARCH_LAYERS_ORDER        = @('agents', 'wiki', 'root', 'outputs', 'memos', 'input', 'input-raw', 'journal', 'workspace')
$SEARCH_DEFAULT_LAYERS      = @('agents', 'wiki')
$SEARCH_DEEP_LAYERS         = @('agents', 'wiki', 'root', 'outputs', 'memos', 'input')
$SEARCH_LAYER_ALIASES       = @{
    'agent'    = 'agents'
    'output'   = 'outputs'
    'memo'     = 'memos'
    'inputs'   = 'input'
    'journals' = 'journal'
}
$SEARCH_LAYER_LABELS        = @{
    'agents'    = 'agents'
    'wiki'      = 'wiki'
    'root'      = 'root'
    'outputs'   = 'output'
    'memos'     = 'memo'
    'input'     = 'input'
    'input-raw' = 'input-raw'
    'journal'   = 'journal'
    'workspace' = 'workspace'
}
$TEXT_EXTENSIONS            = @(
    '.md', '.markdown', '.txt', '.html', '.htm', '.json', '.yaml', '.yml',
    '.toml', '.csv', '.tsv', '.xml', '.sql', '.py', '.ps1', '.sh', '.js',
    '.ts', '.css', '.ini', '.cfg', '.conf', '.log', '.rst', '.tex'
)
$FRAMEWORK_DIR_RE           = '^(?:_\d+\s+|_+)?(AI-Workspace|Wiki|Journal|Raw|Input|Output|Topics)$'

if ($Version -or $Command -eq 'version') {
    Write-Output "ContextTree CLI v$CLI_VERSION"
    exit 0
}

if (-not $Command) {
    throw "Please specify a subcommand: context, topics, search, journal, check, maintain, init (or -Version)."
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

    # Fuzzy match non-framework directory under root: prioritize active, fallback to Archived/
    $needle = $Spec.ToLowerInvariant()
    $activeMatches = @()
    $archivedMatches = @()
    Get-ChildItem -LiteralPath $RootPath -Directory -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.Name.StartsWith('.')) { return }
        if ($null -ne (Get-FrameworkBaseName $_.Name)) { return }
        if ($_.Name.Equals('archived', [System.StringComparison]::OrdinalIgnoreCase)) { return }
        $parentLeaf = Split-Path -Path $_.Parent.FullName -Leaf
        if ($_.Name -match '^\d{4}$' -and $parentLeaf.Equals('archived', [System.StringComparison]::OrdinalIgnoreCase)) { return }
        if ($_.Name.ToLowerInvariant().Contains($needle)) {
            if (Test-InArchived $_.FullName $RootPath) {
                $archivedMatches += $_.FullName
            } else {
                $activeMatches += $_.FullName
            }
        }
    }

    $matches = @(if ($activeMatches.Count -gt 0) { $activeMatches } else { $archivedMatches })
    if ($matches.Count -eq 1) { return $matches[0] }
    if ($matches.Count -gt 1) {
        $list = ($matches | Sort-Object | ForEach-Object { "  - " + (Get-RelativePath $RootPath $_) }) -join "`n"
        throw "Ambiguous topic match for '$Spec'. Matches:`n$list"
    }
    throw "Target path or topic not found under ${RootPath}: $Spec"
}

function Split-CsvArgs([string[]]$Values) {
    $out = @()
    if (-not $Values) { return $out }
    foreach ($raw in $Values) {
        if ($null -eq $raw) { continue }
        foreach ($part in ($raw -split ',')) {
            $t = $part.Trim()
            if ($t) { $out += $t }
        }
    }
    return $out
}

function Resolve-ScopeDirs([string]$RootPath, [string[]]$ScopeArgs) {
    $items = @(Split-CsvArgs $ScopeArgs)
    if ($items.Count -eq 0) { return @($RootPath) }
    $resolved = @()
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($it in $items) {
        $d = Resolve-TargetDir $RootPath $it
        if ($seen.Add($d)) { $resolved += $d }
    }
    return $resolved
}

function Find-MemosDir([string]$NodeDir) {
    $aiDirs = Get-ChildItem -LiteralPath $NodeDir -Directory -ErrorAction SilentlyContinue | Sort-Object Name
    foreach ($d in $aiDirs) {
        if ((Get-FrameworkBaseName $d.Name) -eq 'ai-workspace') {
            $sub = Get-ChildItem -LiteralPath $d.FullName -Directory -ErrorAction SilentlyContinue | Where-Object {
                $_.Name.Equals('memos', [System.StringComparison]::OrdinalIgnoreCase)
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
            $memos = Find-MemosDir $NodeDir
            if ($memos) {
                $mcnt = @(Get-ChildItem -LiteralPath $memos -File -ErrorAction SilentlyContinue).Count
                if ($mcnt -gt $MEMOS_MAX_FILES) {
                    $warns += "$(Get-RelativePath $RootPath $memos) has $mcnt active memos (limit $MEMOS_MAX_FILES; archive oldest keeping $MEMOS_KEEP_FILES)."
                }
                $mArch = Join-Path $memos 'Archived'
                if (Test-Path -LiteralPath $mArch -PathType Container) {
                    $flat = @(Get-ChildItem -LiteralPath $mArch -ErrorAction SilentlyContinue | Where-Object {
                        -not ($_.PSIsContainer -and $_.Name -match '^\d{4}$')
                    }).Count
                    if ($flat -gt $ARCHIVED_MAX_ITEMS) {
                        $warns += "$(Get-RelativePath $RootPath $mArch) has $flat flat items (limit $ARCHIVED_MAX_ITEMS; organize into Archived/YYYY/)."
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

    $memosDir = Find-MemosDir $targetDir
    if ($memosDir) {
        $mFiles = @(Get-ChildItem -LiteralPath $memosDir -File -ErrorAction SilentlyContinue | Where-Object { -not $_.Name.StartsWith('.') })
        if ($mFiles.Count -gt 0) {
            $mSorted = @($mFiles | Sort-Object { Get-OutputSortKey $_ } -Descending)
            $dash = [char]0x2014
            Write-Output "=== Memos ($(Get-RelativePath $rootPath $memosDir)) ==="
            foreach ($mf in $mSorted) {
                $desc = Get-MdDescription $mf.FullName
                Write-Output "- $($mf.Name) $dash $desc"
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
    $scopeDirs = @(Resolve-ScopeDirs $rootPath $Scope)
    $includeArchived = -not [bool]$NotArchived

    $sinceDate = $Since
    if ($Days -ge 0) {
        $sinceDate = (Get-Date).AddDays(-$Days).ToString('yyyy-MM-dd')
    }

    $tagItems = @(Split-CsvArgs $Tag)
    $tagFilter = $null
    if ($tagItems.Count -gt 0) {
        $firstTag = $tagItems[0]
        $tagFilter = if ($firstTag.StartsWith('#')) { $firstTag.ToLowerInvariant() } else { '#' + $firstTag.ToLowerInvariant() }
    }
    $queryFilter = if ($Query) { $Query.ToLowerInvariant() } else { $null }

    $seenFiles = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $journalFiles = @()
    foreach ($scopeDir in $scopeDirs) {
        $allFiles = @(Get-ChildItem -LiteralPath $scopeDir -File -Recurse -ErrorAction SilentlyContinue)
        foreach ($f in $allFiles) {
            if (-not $includeArchived -and (Test-InArchived $f.FullName $rootPath)) { continue }
            $parentName = Split-Path -Path $f.DirectoryName -Leaf
            $isMatch = $false
            if ($f.Name -ceq 'JOURNAL.md') {
                $isMatch = $true
            } elseif ($includeArchived -and (Get-FrameworkBaseName $parentName) -eq 'journal' -and $f.Extension -ieq '.md') {
                $isMatch = $true
            }
            if ($isMatch -and $seenFiles.Add($f.FullName)) {
                $journalFiles += $f.FullName
            }
        }
    }

    $allEntries = @()
    foreach ($jf in ($journalFiles | Sort-Object)) {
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

function Normalize-LayerName([string]$Name) {
    $low = $Name.Trim().ToLowerInvariant()
    if ($SEARCH_LAYER_ALIASES.ContainsKey($low)) { $low = $SEARCH_LAYER_ALIASES[$low] }
    if ($SEARCH_LAYERS_ORDER -notcontains $low) {
        $valid = $SEARCH_LAYERS_ORDER -join ', '
        throw "Unknown layer '$Name'. Valid layers: $valid"
    }
    return $low
}

function Resolve-SearchLayers {
    $list = @()
    if ($All) {
        $list = @($SEARCH_LAYERS_ORDER)
    } elseif ($Deep) {
        $list = @($SEARCH_DEEP_LAYERS)
    } elseif ($Layers -and $Layers.Count -gt 0) {
        foreach ($x in (Split-CsvArgs $Layers)) {
            $n = Normalize-LayerName $x
            if ($list -notcontains $n) { $list += $n }
        }
    } else {
        $list = @($SEARCH_DEFAULT_LAYERS)
    }

    if ($Include -and $Include.Count -gt 0) {
        foreach ($x in (Split-CsvArgs $Include)) {
            $n = Normalize-LayerName $x
            if ($list -notcontains $n) { $list += $n }
        }
    }
    return $list
}

function Get-FileLayerInfo([string]$FilePath, [string]$RootPath) {
    $rel = Get-RelativePath $RootPath $FilePath
    $parts = @($rel -split '/')
    $fname = $parts[$parts.Count - 1]
    $fnameLow = $fname.ToLowerInvariant()
    $dirParts = @(if ($parts.Count -gt 1) { $parts[0..($parts.Count - 2)] })

    $inArch = $false
    foreach ($dp in $dirParts) {
        if ($dp.Equals('archived', [System.StringComparison]::OrdinalIgnoreCase)) { $inArch = $true; break }
    }

    $lastTopicsIdx = -1
    for ($i = 0; $i -lt $dirParts.Count; $i++) {
        if ((Get-FrameworkBaseName $dirParts[$i]) -eq 'topics') { $lastTopicsIdx = $i }
    }

    $nodeRelDirs = @()
    if ($lastTopicsIdx -lt 0) {
        $nodeRelDirs = $dirParts
    } elseif ($dirParts.Count -gt ($lastTopicsIdx + 1)) {
        if ($dirParts[$lastTopicsIdx + 1].Equals('archived', [System.StringComparison]::OrdinalIgnoreCase)) {
            $idx = $lastTopicsIdx + 2
            if ($idx -lt $dirParts.Count -and $dirParts[$idx] -match '^\d{4}$') { $idx++ }
            if (($idx + 1) -lt $dirParts.Count) {
                $nodeRelDirs = @($dirParts[($idx + 1)..($dirParts.Count - 1)])
            }
        } elseif (($lastTopicsIdx + 2) -lt $dirParts.Count) {
            $nodeRelDirs = @($dirParts[($lastTopicsIdx + 2)..($dirParts.Count - 1)])
        }
    }

    $topFw = if ($nodeRelDirs.Count -gt 0) { Get-FrameworkBaseName $nodeRelDirs[0] } else { $null }

    if ($fname -ceq 'AGENTS.md' -or $fname -cmatch '^AGENTS_.+\.md$') {
        return [PSCustomObject]@{ Layer = 'agents'; IsArchived = $inArch; Rel = $rel }
    }
    if ($fname -ceq 'JOURNAL.md') {
        return [PSCustomObject]@{ Layer = 'journal'; IsArchived = $inArch; Rel = $rel }
    }
    if ($topFw -eq 'journal') {
        return [PSCustomObject]@{ Layer = 'journal'; IsArchived = $true; Rel = $rel }
    }
    if ($topFw -eq 'wiki') {
        return [PSCustomObject]@{ Layer = 'wiki'; IsArchived = $inArch; Rel = $rel }
    }
    if ($topFw -eq 'output') {
        return [PSCustomObject]@{ Layer = 'outputs'; IsArchived = $inArch; Rel = $rel }
    }
    if ($topFw -in @('input', 'raw')) {
        $l = if ($fnameLow -eq '_index.md') { 'input' } else { 'input-raw' }
        return [PSCustomObject]@{ Layer = $l; IsArchived = $inArch; Rel = $rel }
    }
    if ($topFw -eq 'ai-workspace') {
        $inMemos = $false
        if ($nodeRelDirs.Count -gt 1) {
            for ($k = 1; $k -lt $nodeRelDirs.Count; $k++) {
                if ($nodeRelDirs[$k].Equals('memos', [System.StringComparison]::OrdinalIgnoreCase)) { $inMemos = $true; break }
            }
        }
        $l = if ($inMemos) { 'memos' } else { 'workspace' }
        return [PSCustomObject]@{ Layer = $l; IsArchived = $inArch; Rel = $rel }
    }
    return [PSCustomObject]@{ Layer = 'root'; IsArchived = $inArch; Rel = $rel }
}

function Test-SearchableTextFile([System.IO.FileInfo]$FileInfo) {
    if ($FileInfo.Name.StartsWith('.')) { return $false }
    if ($TEXT_EXTENSIONS -notcontains $FileInfo.Extension.ToLowerInvariant()) { return $false }
    if ($FileInfo.Length -gt $SEARCH_MAX_FILE_BYTES) { return $false }
    try {
        $fs = [System.IO.File]::OpenRead($FileInfo.FullName)
        try {
            $buf = New-Object byte[] 1024
            $read = $fs.Read($buf, 0, $buf.Length)
            for ($i = 0; $i -lt $read; $i++) {
                if ($buf[$i] -eq 0) { return $false }
            }
        } finally {
            $fs.Dispose()
        }
    } catch {
        return $false
    }
    return $true
}

function Parse-YamlFrontmatter([string[]]$Lines) {
    $empty = [PSCustomObject]@{ Description = ''; Tags = @(); BodyIdx = 0 }
    if ($Lines.Count -eq 0 -or $Lines[0].Trim() -ne '---') { return $empty }
    $endIdx = -1
    $maxScan = [Math]::Min($Lines.Count, 60)
    for ($i = 1; $i -lt $maxScan; $i++) {
        if ($Lines[$i].Trim() -eq '---') { $endIdx = $i; break }
    }
    if ($endIdx -lt 0) { return $empty }

    $desc = ''
    $tags = @()
    $i = 1
    while ($i -lt $endIdx) {
        $line = $Lines[$i]
        if ($line -imatch '^\s*description\s*:\s*(.*)$') {
            $val = $Matches[1].Trim()
            if ($val -in @('>', '|', '>-', '|-')) {
                $parts = @()
                $j = $i + 1
                while ($j -lt $endIdx -and $Lines[$j] -match '^[ \t]+') {
                    $parts += $Lines[$j].Trim()
                    $j++
                }
                $desc = ($parts -join ' ').Trim()
                $i = $j
                continue
            }
            if ($val.Length -ge 2 -and (($val.StartsWith('"') -and $val.EndsWith('"')) -or ($val.StartsWith("'") -and $val.EndsWith("'")))) {
                $val = $val.Substring(1, $val.Length - 2).Trim()
            }
            $desc = $val
            $i++
            continue
        }
        if ($line -imatch '^\s*tags\s*:\s*(.*)$') {
            $val = $Matches[1].Trim()
            if ($val.StartsWith('[') -and $val.EndsWith(']')) {
                $inner = $val.Substring(1, $val.Length - 2).Trim()
                if ($inner) {
                    foreach ($item in ($inner -split ',')) {
                        $t = $item.Trim().Trim('"').Trim("'").Trim()
                        if ($t) { $tags += $t }
                    }
                }
                $i++
                continue
            } elseif ($val) {
                foreach ($item in ($val -split ',')) {
                    $t = $item.Trim().Trim('"').Trim("'").Trim()
                    if ($t) { $tags += $t }
                }
                $i++
                continue
            } else {
                $j = $i + 1
                while ($j -lt $endIdx) {
                    if ($Lines[$j] -match '^\s*-\s+(.*)$') {
                        $t = $Matches[1].Trim().Trim('"').Trim("'").Trim()
                        if ($t) { $tags += $t }
                        $j++
                    } elseif (-not $Lines[$j].Trim()) {
                        $j++
                    } else {
                        break
                    }
                }
                $i = $j
                continue
            }
        }
        $i++
    }
    return [PSCustomObject]@{ Description = $desc; Tags = $tags; BodyIdx = ($endIdx + 1) }
}

function Get-HtmlMetadata([string]$Text) {
    $headSlice = if ($Text.Length -gt 8192) { $Text.Substring(0, 8192) } else { $Text }
    $desc = ''
    $tags = @()
    $title = ''

    $mTitle = [regex]::Match($headSlice, '<title[^>]*>(.*?)</title>', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase -bor [System.Text.RegularExpressions.RegexOptions]::Singleline)
    if ($mTitle.Success) {
        $title = ([regex]::Replace([System.Net.WebUtility]::HtmlDecode($mTitle.Groups[1].Value), '\s+', ' ')).Trim()
    }

    $metaMatches = [regex]::Matches($headSlice, '<meta\b[^>]*>', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    foreach ($mm in $metaMatches) {
        $tagStr = $mm.Value
        $mName = [regex]::Match($tagStr, '\bname\s*=\s*(?:"([^"]*)"|''([^'']*)''|([^\s>]+))', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
        $mCont = [regex]::Match($tagStr, '\bcontent\s*=\s*(?:"([^"]*)"|''([^'']*)''|([^\s>]+))', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
        if (-not $mName.Success -or -not $mCont.Success) { continue }
        $name = ($mName.Groups[1].Value + $mName.Groups[2].Value + $mName.Groups[3].Value).Trim().ToLowerInvariant()
        $content = [System.Net.WebUtility]::HtmlDecode(($mCont.Groups[1].Value + $mCont.Groups[2].Value + $mCont.Groups[3].Value)).Trim()
        if ($name -eq 'description' -and -not $desc) {
            $desc = $content
        } elseif ($name -eq 'keywords') {
            foreach ($kw in ($content -split ',')) {
                $k = $kw.Trim()
                if ($k) { $tags += $k }
            }
        }
    }
    return [PSCustomObject]@{ Description = $desc; Tags = $tags; Title = $title }
}

function Get-FileMetadata([System.IO.FileInfo]$FileInfo, [string[]]$Lines, [string]$Text, [string]$Layer) {
    $ext = $FileInfo.Extension.ToLowerInvariant()
    if ($ext -in @('.html', '.htm')) {
        return Get-HtmlMetadata $Text
    }
    $desc = ''
    $tags = @()
    $title = ''
    $bodyIdx = 0
    if ($ext -in @('.md', '.markdown')) {
        $fm = Parse-YamlFrontmatter $Lines
        $desc = $fm.Description
        $tags = @($fm.Tags)
        $bodyIdx = $fm.BodyIdx
        $maxScan = [Math]::Min($Lines.Count, $bodyIdx + 40)
        for ($i = $bodyIdx; $i -lt $maxScan; $i++) {
            if ($Lines[$i].Trim() -match '^#\s+(.+)$') {
                $title = $Matches[1].Trim()
                break
            }
        }
    }
    if ($Layer -eq 'journal') {
        $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        foreach ($t in $tags) { [void]$seen.Add($t.TrimStart('#')) }
        foreach ($ln in $Lines) {
            $tr = $ln.Trim()
            if ($tr -match '^(\d{4})\s*-\s*(.*)$') {
                $rest = $Matches[2].Trim()
                if ($rest -match '^((?:#[^\s#]+\s*)+)-\s*(.*)$') {
                    foreach ($tok in ($Matches[1].Trim() -split '\s+')) {
                        $clean = $tok.TrimStart('#').Trim()
                        if ($clean -and $seen.Add($clean)) { $tags += $clean }
                    }
                }
            }
        }
    }
    return [PSCustomObject]@{ Description = $desc; Tags = $tags; Title = $title }
}

function Format-MatchLine([string]$Line, [string]$Needle, [int]$MaxLen = 200) {
    $clean = $Line.Trim()
    if ($clean.Length -le $MaxLen) { return $clean }
    if (-not $Needle) { return $clean.Substring(0, $MaxLen - 3).TrimEnd() + '...' }
    $pos = $clean.ToLowerInvariant().IndexOf($Needle)
    if ($pos -lt 0) { return $clean.Substring(0, $MaxLen - 3).TrimEnd() + '...' }
    $half = [int]($MaxLen / 2)
    $start = [Math]::Max(0, $pos - $half)
    $end = [Math]::Min($clean.Length, $start + $MaxLen)
    if (($end - $start) -lt $MaxLen) { $start = [Math]::Max(0, $end - $MaxLen) }
    $prefix = if ($start -gt 0) { '...' } else { '' }
    $suffix = if ($end -lt $clean.Length) { '...' } else { '' }
    return "$prefix$($clean.Substring($start, $end - $start).Trim())$suffix"
}

function Find-BodyMatches([string[]]$Lines, [string]$Needle, [bool]$IsHtml) {
    $hits = New-Object System.Collections.ArrayList
    $inSkip = $false
    for ($idx = 0; $idx -lt $Lines.Count; $idx++) {
        $raw = $Lines[$idx]
        $low = $raw.ToLowerInvariant()
        if ($IsHtml) {
            if (-not $inSkip) {
                $hasOpen = $low -match '<(style|script)\b'
                $hasClose = $low -match '</(style|script)>'
                if ($hasOpen -and -not $hasClose) {
                    $inSkip = $true
                    continue
                }
                if ($hasOpen -and $hasClose) {
                    $cleaned = [regex]::Replace($low, '<(style|script)\b.*?</(style|script)>', '')
                    if ($cleaned.Contains($Needle)) { [void]$hits.Add($idx) }
                    continue
                }
            } else {
                if ($low -match '</(style|script)>') { $inSkip = $false }
                continue
            }
        }
        if ($low.Contains($Needle)) { [void]$hits.Add($idx) }
    }
    return @($hits)
}

function Get-RecencySortNum([System.IO.FileInfo]$FileInfo) {
    if ($FileInfo.Name -match '^(\d{6}|\d{8})(?:\s+(\d{4}))?\b') {
        $dpart = $Matches[1]
        $tpart = if ($Matches[2]) { $Matches[2] } else { '0000' }
        if ($dpart.Length -eq 6) { $dpart = '20' + $dpart }
        [long]$val = 0
        if ([long]::TryParse($dpart + $tpart, [ref]$val)) { return -$val }
    }
    return -[long]$FileInfo.LastWriteTime.ToString('yyyyMMddHHmm')
}

function Invoke-SearchCommand {
    $rootPath = Resolve-ContextRoot $Root
    $scopeDirs = @(Resolve-ScopeDirs $rootPath $Scope)
    $selectedLayers = @(Resolve-SearchLayers)
    $requiredTags = @(Split-CsvArgs $Tag | ForEach-Object { $_.ToLowerInvariant().TrimStart('#') })
    $queryRaw = if ($Query) { $Query.Trim() } elseif ($Target) { $Target.Trim() } else { '' }
    $needle = if ($queryRaw) { $queryRaw.ToLowerInvariant() } else { $null }

    $layerRank = @{}
    for ($i = 0; $i -lt $SEARCH_LAYERS_ORDER.Count; $i++) { $layerRank[$SEARCH_LAYERS_ORDER[$i]] = $i }

    $seenFiles = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $results = New-Object System.Collections.ArrayList

    foreach ($scopeDir in $scopeDirs) {
        $files = @(Get-ChildItem -LiteralPath $scopeDir -File -Recurse -ErrorAction SilentlyContinue | Sort-Object FullName)
        foreach ($fi in $files) {
            if (-not $seenFiles.Add($fi.FullName)) { continue }
            # Skip hidden folders
            $relCheck = Get-RelativePath $rootPath $fi.FullName
            if (-not $relCheck) { continue }
            $hasHidden = $false
            foreach ($seg in ($relCheck -split '/')) {
                if ($seg.StartsWith('.')) { $hasHidden = $true; break }
            }
            if ($hasHidden) { continue }

            $info = Get-FileLayerInfo $fi.FullName $rootPath
            if ($selectedLayers -notcontains $info.Layer) { continue }
            if ($NotArchived -and $info.IsArchived) { continue }
            if (-not (Test-SearchableTextFile $fi)) { continue }

            try { $text = Read-Utf8Text $fi.FullName } catch { continue }
            $lines = $text -split "`r?`n"
            $meta = Get-FileMetadata $fi $lines $text $info.Layer

            if ($requiredTags.Count -gt 0) {
                $fileTagsLow = @($meta.Tags | ForEach-Object { $_.ToLowerInvariant().TrimStart('#') })
                $allMatch = $true
                foreach ($rt in $requiredTags) {
                    if ($fileTagsLow -notcontains $rt) { $allMatch = $false; break }
                }
                if (-not $allMatch) { continue }
            }

            $metaHit = $false
            $hitIndices = @()
            if ($null -ne $needle) {
                $metaBlob = ($info.Rel + ' ' + $meta.Title + ' ' + $meta.Description + ' ' + ($meta.Tags -join ' ')).ToLowerInvariant()
                $metaHit = $metaBlob.Contains($needle)
                if (-not $MetaOnly) {
                    $isHtml = $fi.Extension.ToLowerInvariant() -in @('.html', '.htm')
                    $hitIndices = @(Find-BodyMatches $lines $needle $isHtml)
                }
                if (-not $metaHit -and $hitIndices.Count -eq 0) { continue }
            }

            $recency = if ($info.Layer -in @('outputs', 'memos')) { Get-RecencySortNum $fi } else { [long]0 }
            [void]$results.Add([PSCustomObject]@{
                Rel        = $info.Rel
                Layer      = $info.Layer
                Label      = $SEARCH_LAYER_LABELS[$info.Layer]
                IsArchived = $info.IsArchived
                ArchSort   = if ($info.IsArchived) { 1 } else { 0 }
                LayerSort  = $layerRank[$info.Layer]
                MetaSort   = if ($metaHit) { 0 } else { 1 }
                Recency    = $recency
                RelLow     = $info.Rel.ToLowerInvariant()
                Desc       = $meta.Description
                Tags       = @($meta.Tags)
                HitIndices = $hitIndices
                Lines      = $lines
            })
        }
    }

    if ($results.Count -eq 0) {
        Write-Output 'No matching results found.'
        return
    }

    $sorted = @($results | Sort-Object ArchSort, LayerSort, MetaSort, Recency, RelLow)
    $totalFiles = $sorted.Count
    $activeCount = @($sorted | Where-Object { -not $_.IsArchived }).Count
    $archivedCount = $totalFiles - $activeCount
    $totalMatches = 0
    foreach ($r in $sorted) { $totalMatches += $r.HitIndices.Count }

    $effLimit = if ($Limit -lt 0) { $SEARCH_DEFAULT_LIMIT } else { $Limit }
    $shown = @(if ($effLimit -le 0 -or $sorted.Count -le $effLimit) { $sorted } else { $sorted[0..($effLimit - 1)] })
    $ctx = [Math]::Max(0, $Context)

    for ($idxR = 0; $idxR -lt $shown.Count; $idxR++) {
        $r = $shown[$idxR]
        if ($idxR -gt 0) { Write-Output '' }
        Write-Output "[$($r.Label)] $($r.Rel)"
        if ($r.Desc) { Write-Output "  desc: $($r.Desc)" }
        if ($r.Tags.Count -gt 0) { Write-Output "  tags: [$($r.Tags -join ', ')]" }

        $hits = @($r.HitIndices)
        if ($hits.Count -gt 0) {
            $selHits = @(if ($MaxMatches -le 0 -or $hits.Count -le $MaxMatches) { $hits } else { $hits[0..($MaxMatches - 1)] })
            $remaining = $hits.Count - $selHits.Count
            if ($ctx -eq 0) {
                foreach ($hi in $selHits) {
                    $snip = Format-MatchLine $r.Lines[$hi] $needle $SEARCH_MAX_LINE_LEN
                    Write-Output "  L$($hi + 1): $snip"
                }
            } else {
                $selSet = New-Object 'System.Collections.Generic.HashSet[int]'
                foreach ($hi in $selHits) { [void]$selSet.Add($hi) }
                $ranges = New-Object System.Collections.ArrayList
                foreach ($hi in $selHits) {
                    $s = [Math]::Max(0, $hi - $ctx)
                    $e = [Math]::Min($r.Lines.Count - 1, $hi + $ctx)
                    if ($ranges.Count -gt 0 -and $s -le ($ranges[$ranges.Count - 1].E + 1)) {
                        $ranges[$ranges.Count - 1].E = [Math]::Max($ranges[$ranges.Count - 1].E, $e)
                    } else {
                        [void]$ranges.Add([PSCustomObject]@{ S = $s; E = $e })
                    }
                }
                for ($ri = 0; $ri -lt $ranges.Count; $ri++) {
                    if ($ri -gt 0) { Write-Output '  --' }
                    for ($li = $ranges[$ri].S; $li -le $ranges[$ri].E; $li++) {
                        $isHit = $selSet.Contains($li)
                        $mark = if ($isHit) { ':' } else { '|' }
                        $snip = Format-MatchLine $r.Lines[$li] $(if ($isHit) { $needle } else { $null }) $SEARCH_MAX_LINE_LEN
                        Write-Output "  L$($li + 1)$mark $snip"
                    }
                }
            }
            if ($remaining -gt 0) {
                Write-Output "  (+$remaining more matches)"
            }
        }
    }

    if ($totalFiles -gt $shown.Count) {
        Write-Output ''
        if ($null -ne $needle -and -not $MetaOnly) {
            Write-Output "Showing $($shown.Count) of $totalFiles matching files ($activeCount active, $archivedCount archived; $totalMatches total matches). Use -Limit 0, -NotArchived, -Scope, or -Layers to refine."
        } else {
            Write-Output "Showing $($shown.Count) of $totalFiles files ($activeCount active, $archivedCount archived). Use -Limit 0, -NotArchived, -Scope, or -Layers to refine."
        }
    }
}

function Invoke-CheckCommand {
    $rootPath = Resolve-ContextRoot $Root
    $warns = @()
    $journalsChecked = 0
    $outputsChecked  = 0
    $memosChecked    = 0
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
        if ($name.Equals('memos', [System.StringComparison]::OrdinalIgnoreCase) -and (Get-FrameworkBaseName $parentLeaf) -eq 'ai-workspace' -and -not (Test-InArchived $d $rootPath)) {
            $memosChecked++
            $cnt = @(Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue).Count
            if ($cnt -gt $MEMOS_MAX_FILES) {
                $warns += "[MEMOS]   $(Get-RelativePath $rootPath $d): $cnt active memos (archive oldest > $MEMOS_MAX_FILES, keep $MEMOS_KEEP_FILES)."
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
        Write-Output "OK (v$CLI_VERSION): checked $journalsChecked journal(s), $outputsChecked output folder(s), $memosChecked memo folder(s), $archivesChecked archive folder(s). No maintenance needed."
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
    $scopeDirs = @(Resolve-ScopeDirs $rootPath $Scope)
    $actions = @()
    $seenDirs = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

    foreach ($scopeDir in $scopeDirs) {
        $dirs = @($scopeDir) + @(Get-ChildItem -LiteralPath $scopeDir -Directory -Recurse -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
        foreach ($d in $dirs) {
            if (-not $seenDirs.Add($d)) { continue }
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
            if ($name.Equals('memos', [System.StringComparison]::OrdinalIgnoreCase) -and (Get-FrameworkBaseName $parentLeaf) -eq 'ai-workspace') {
                $res = Invoke-ArchiveCappedDir $d $rootPath ([bool]$DryRun) $MEMOS_MAX_FILES $MEMOS_KEEP_FILES 'MEMOS'
                if ($res) { $actions += $res }
            }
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
    'search'   { Invoke-SearchCommand }
    'journal'  { Invoke-JournalCommand }
    'check'    { Invoke-CheckCommand }
    'maintain' { Invoke-MaintainCommand }
    'init'     { Invoke-InitCommand }
}
