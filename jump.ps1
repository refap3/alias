# jump.ps1 — PowerShell equivalent of jump.sh
# j: jump to cached directory by partial name
# Set-Location wrapper: auto-caches every directory visit
# Source from $PROFILE via deploy.ps1.

$global:JumpCache = Join-Path $HOME ".jumplocations"

# _JumpAdd <path> — add path to cache if not already present (helper)
function _JumpAdd {
    param([string]$Path)
    if (-not (Test-Path $global:JumpCache)) {
        New-Item $global:JumpCache -ItemType File -Force | Out-Null
    }
    $existing = Get-Content $global:JumpCache -ErrorAction SilentlyContinue
    if ($existing -notcontains $Path) {
        Add-Content $global:JumpCache $Path
    }
}

# Override Set-Location to cache visited dirs (wrap builtin)
# Override Set-Location using module-qualified builtin to avoid recursion
function Set-Location {
    param([Parameter(Position=0, ValueFromPipeline)][string]$Path)
    if ($Path) { Microsoft.PowerShell.Management\Set-Location $Path }
    else       { Microsoft.PowerShell.Management\Set-Location }
    if ($?) { _JumpAdd (Get-Location).Path }
}

# j <partial-name> — jump to cached directory; -d remove current; -dr remove recursive
function j {
    param([string]$Query)

    if (-not $Query) {
        "Usage: j <partial-folder-name>"
        "       j -d   remove current dir from jump cache"
        "       j -dr  remove current dir and all subdirs from cache"
        return
    }

    $cache = $global:JumpCache
    if (-not (Test-Path $cache)) {
        "No cached locations found."
        return
    }

    $pwd = (Get-Location).Path

    if ($Query -eq "-d" -or $Query -eq "--delete-current") {
        $lines = Get-Content $cache | Where-Object { $_ -ne $pwd }
        Set-Content $cache ($lines -join "`n")
        Write-Host "Removed: $pwd"
        return
    }

    if ($Query -eq "-dr" -or $Query -eq "--delete-current-recursive") {
        $lines = Get-Content $cache | Where-Object { $_ -ne $pwd -and -not $_.StartsWith("$pwd$([System.IO.Path]::DirectorySeparatorChar)") }
        $removed = (Get-Content $cache).Count - $lines.Count
        Set-Content $cache ($lines -join "`n")
        Write-Host "Removed $removed director$(if ($removed -eq 1) {'y'} else {'ies'}) under $pwd"
        return
    }

    $queryLower = $Query.ToLower()

    # Read cache, clean non-existent dirs, find matches
    $all     = Get-Content $cache | Where-Object { $_ -ne "" }
    $valid   = $all | Where-Object { Test-Path $_ }
    $matches = $valid | Where-Object { (Split-Path $_ -Leaf).ToLower().Contains($queryLower) }

    # Rewrite cache: valid only, deduplicated
    $deduped = $valid | Select-Object -Unique
    Set-Content $cache ($deduped -join "`n")

    if (-not $matches) {
        "No match found for: $Query"
        return
    }

    $matchList = @($matches)
    if ($matchList.Count -eq 1) {
        Microsoft.PowerShell.Management\Set-Location $matchList[0]
        _JumpAdd $matchList[0]
        Get-Location
        return
    }

    Write-Host "Multiple matches:"
    for ($i = 0; $i -lt $matchList.Count; $i++) {
        Write-Host "  $($i+1)) $($matchList[$i])"
    }
    $sel = Read-Host "Select [1-$($matchList.Count)]"
    if (-not $sel) { return }  # Return alone = cancel, silently
    if ($sel -match '^\d+$' -and [int]$sel -ge 1 -and [int]$sel -le $matchList.Count) {
        Microsoft.PowerShell.Management\Set-Location $matchList[[int]$sel - 1]
        _JumpAdd $matchList[[int]$sel - 1]
        Get-Location
    } else {
        Write-Host "Invalid selection."
    }
}

# ---------------------------------------------------------------------------
# jcc: jump to a named (/rename'd) Claude Code session (PowerShell port of jump.sh jcc)
#
# Table: ~/.jumpsessions (TSV: sid name cwd created modified desc mtime search),
# same format as the zsh/bash version. Synced from ~/.claude/projects/*/*.jsonl
# on every jcc call. Every session is recorded (name empty unless /rename'd);
# search = AI titles + first/last prompt, used when no name matches. Unnamed rows
# are dropped once the transcript is pruned. jcc -d ids go into ~/.jumpsessions.ignore.
# ---------------------------------------------------------------------------

$global:JccTable  = Join-Path $HOME ".jumpsessions"
$global:JccIgnore = Join-Path $HOME ".jumpsessions.ignore"

# _JccClean <text> — collapse whitespace (helper)
function _JccClean {
    param($Text)
    if ($null -eq $Text) { return "" }
    return (([string]$Text) -replace '\s+', ' ').Trim()
}

# _JccTime <timestamp> — ISO/DateTime to local "yyyy-MM-dd HH:mm" (helper)
function _JccTime {
    param($Ts)
    try {
        if ($Ts -is [datetime]) { $dt = $Ts }
        else { $dt = [datetimeoffset]::Parse([string]$Ts, [Globalization.CultureInfo]::InvariantCulture).UtcDateTime }
        if ($dt.Kind -ne [DateTimeKind]::Local) { $dt = $dt.ToLocalTime() }
        return $dt.ToString("yyyy-MM-dd HH:mm")
    } catch { return "" }
}

# _JccParse <path> <sid> <mtime> — read one transcript into a table row, or $null (helper)
function _JccParse {
    param([string]$Path, [string]$Sid, [string]$Mt)
    $name = ""; $cwd = ""; $first = $null; $last = $null; $ai = ""; $prompt = ""; $lastp = ""
    $ais = [Collections.Generic.List[string]]::new()
    foreach ($l in [IO.File]::ReadLines($Path)) {
        $quick = $l.Contains('"custom-title"') -or $l.Contains('"ai-title"') -or $l.Contains('"last-prompt"')
        if (-not $quick -and $cwd -and $prompt -and -not $l.Contains('"timestamp"')) { continue }
        try { $d = $l | ConvertFrom-Json -ErrorAction Stop } catch { continue }
        if ($d -isnot [psobject]) { continue }
        $t = $d.PSObject.Properties['type']; $t = if ($t) { $t.Value } else { "" }
        if ($t -eq 'custom-title') { $name = _JccClean $d.customTitle }
        elseif ($t -eq 'ai-title') {
            $ai = _JccClean $d.aiTitle
            if ($ai -and -not $ais.Contains($ai)) { $ais.Add($ai) }
        }
        elseif ($t -eq 'last-prompt') { $lastp = _JccClean $d.lastPrompt }
        $c = $d.PSObject.Properties['cwd']
        if ($c -and $c.Value -and -not $cwd) { $cwd = [string]$c.Value }
        $ts = $d.PSObject.Properties['timestamp']
        if ($ts -and $ts.Value) { if ($null -eq $first) { $first = $ts.Value }; $last = $ts.Value }
        if ($t -eq 'user' -and -not $prompt -and -not $d.PSObject.Properties['isMeta']) {
            $m = $d.PSObject.Properties['message']
            if ($m -and $m.Value) {
                $content = $m.Value.content
                if ($content -is [array]) {
                    $content = ($content | Where-Object { $_ -is [psobject] -and $_.type -eq 'text' } | ForEach-Object { $_.text }) -join ' '
                }
                $content = _JccClean $content
                if ($content -and -not $content.StartsWith('<')) { $prompt = $content }
            }
        }
    }
    $desc = if ($ai) { $ai } else { $prompt }
    if (-not $cwd -or -not ($name -or $desc)) { return $null }
    if ($desc.Length -gt 70) { $desc = $desc.Substring(0, 67) + "..." }
    $cut = { param($x) if ($x.Length -gt 300) { $x.Substring(0, 300) } else { $x } }
    $search = _JccClean ((@($ais) + @((& $cut $prompt), (& $cut $lastp))) -join ' ')
    return ,@($Sid, $name, $cwd, (_JccTime $first), (_JccTime $last), $desc, $Mt, $search)
}

# _JccSync — refresh the session table from transcripts; returns rows newest first (helper)
function _JccSync {
    # -Ignored: after syncing, return the sessions removed with jcc -d instead
    param([switch]$Ignored)
    $cfg  = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME ".claude" }
    $proj = Join-Path $cfg "projects"

    $rows = [ordered]@{}
    if (Test-Path $global:JccTable) {
        foreach ($l in [IO.File]::ReadAllLines($global:JccTable)) {
            $p = $l.Split("`t")
            if ($p.Count -eq 7) { $p[6] = ""; $p = $p + @("") }  # pre-search format: force a re-parse
            if ($p.Count -eq 8) { $rows[$p[0]] = $p }
        }
    }
    $ignore = @{}
    if (Test-Path $global:JccIgnore) {
        foreach ($l in [IO.File]::ReadAllLines($global:JccIgnore)) { if ($l.Trim()) { $ignore[$l.Trim()] = 1 } }
    }

    $live = @{}
    $files = @()
    if (Test-Path $proj) { $files = Get-ChildItem -Path $proj -Filter *.jsonl -File -Recurse -Depth 1 -ErrorAction SilentlyContinue }
    foreach ($f in $files) {
        $sid = $f.BaseName
        $live[$sid] = $f.FullName
        if ($ignore.ContainsKey($sid)) { continue }
        $mt = [string][DateTimeOffset]::new($f.LastWriteTimeUtc).ToUnixTimeSeconds()
        if ($rows.Contains($sid) -and $rows[$sid][6] -eq $mt) { continue }

        $r = _JccParse $f.FullName $sid $mt
        if ($r) { $rows[$sid] = $r }
    }

    foreach ($sid in @($rows.Keys)) {
        if ($ignore.ContainsKey($sid) -or (-not $rows[$sid][1] -and -not $live.ContainsKey($sid))) { $rows.Remove($sid) }
    }
    $out = @($rows.Values | Sort-Object -Property { $_[4] } -Descending)

    $tmp = "$($global:JccTable).tmp"
    $text = ($out | ForEach-Object { ($_ -join "`t") + "`n" }) -join ''
    [IO.File]::WriteAllText($tmp, $text, [Text.UTF8Encoding]::new($false))
    Move-Item -Force $tmp $global:JccTable

    if ($Ignored) {
        $out = @(foreach ($sid in @($ignore.Keys)) {
            $r = if ($live.ContainsKey($sid)) { _JccParse $live[$sid] $sid "" } else { $null }
            if ($r) { ,$r } else { ,@($sid, "", "", "", "", "(id $sid)", "", "") }
        })
        $out = @($out | Sort-Object -Property { $_[4] } -Descending)
    }

    foreach ($r in $out) {
        [pscustomobject]@{
            Id = $r[0]; Name = $r[1]; Dir = $r[2]; Created = $r[3]; Modified = $r[4]; Desc = $r[5]; Search = $r[7]
            Gone = -not $live.ContainsKey($r[0])
        }
    }
}

# _JccShow <rows> — print numbered session list (helper)
function _JccShow {
    param([object[]]$Rows)
    for ($i = 0; $i -lt $Rows.Count; $i++) {
        $r = $Rows[$i]
        $dir = $r.Dir
        if ($dir.StartsWith($HOME)) { $dir = "~" + $dir.Substring($HOME.Length) }
        $gone = if ($r.Gone) { "  [transcript gone]" } else { "" }
        $nm = if ($r.Name) { $r.Name } else { "(unnamed)" }
        Write-Host ("  {0,2}) {1,-24} {2}{3}" -f ($i + 1), $nm, $dir, $gone)
        if ($r.Created) { Write-Host ("      created {0}   modified {1}" -f $r.Created, $r.Modified) }
        if ($r.Desc) { Write-Host "      $($r.Desc)" }
    }
}

# jcc <partial-name> — jump to a named (/rename) Claude Code session (no name match: search descriptions): cd to its dir, put the resume command on the prompt; -d remove, -u restore, -l list, -a include unnamed
function jcc {
    # $args, not param(): a simple function would treat -l/-d as parameter names
    $del = $false; $list = $false; $allMode = $false; $undel = $false; $query = ""
    foreach ($a in $args) {
        $a = [string]$a
        if ($a -eq '-h' -or $a -eq '--help') {
            "Usage: jcc <partial-session-name>   cd to session dir, put the resume command on the prompt"
            "                                    no name matches: searches descriptions/prompts of all sessions"
            "       jcc -l | --list [name]       list named sessions"
            "       jcc -d | --delete [name]     remove a session from the table"
            "       jcc -u | --undelete [name]   restore a session removed with -d"
            "       -a | --all                   with -l, -d or the menu: include unnamed sessions"
            "                                    (name, or every word in description/prompts)"
            "Flags combine: jcc -la, jcc -l -a docker"
            "Sessions are named with /rename inside Claude Code; table: ~/.jumpsessions"
            return
        }
        switch -Regex ($a) {
            '^--list$'   { $list = $true; break }
            '^--delete$' { $del = $true; break }
            '^--all$'    { $allMode = $true; break }
            '^--undelete$' { $undel = $true; break }
            '^--'        { "jcc: unknown option: $a (try jcc -h)"; return }
            '^-.'        {
                foreach ($c in $a.Substring(1).ToCharArray()) {
                    switch ($c) {
                        'l' { $list = $true } 'd' { $del = $true } 'a' { $allMode = $true } 'u' { $undel = $true }
                        default { "jcc: unknown option: -$c (try jcc -h)"; return }
                    }
                }
                break
            }
            default {
                if ($query) { "jcc: one search term only (quote it: jcc `"$query $a`")"; return }
                $query = $a
            }
        }
    }
    if (@($list, $del, $undel | Where-Object { $_ }).Count -gt 1) { "jcc: -l, -d and -u cannot be combined"; return }

    $q = $query.ToLower()
    $words = @($q -split '\s+' | Where-Object { $_ })
    # every query word appears in the text (helper scriptblock)
    $hasWords = { param($text) $hay = "$text".ToLower(); -not ($words | Where-Object { -not $hay.Contains($_) }) }

    # -u: pick a session removed with -d and take it off ~/.jumpsessions.ignore
    if ($undel) {
        $rows = @(_JccSync -Ignored | Where-Object {
            ($_.Name -and $_.Name.ToLower().Contains($q)) -or (& $hasWords "$($_.Name) $($_.Desc) $($_.Search)")
        })
        if (-not $rows) { if ($query) { "No removed sessions matching: $query." } else { "No removed sessions." }; return }
        Write-Host "Removed sessions:"
        _JccShow $rows
        $sel = Read-Host "Restore [1-$($rows.Count)]"
        if (-not $sel) { return }  # Return alone = cancel, silently
        if (-not ($sel -match '^\d+$' -and [int]$sel -ge 1 -and [int]$sel -le $rows.Count)) {
            Write-Host "Invalid selection."
            return
        }
        $pick = $rows[[int]$sel - 1]
        $keep = @(Get-Content $global:JccIgnore | Where-Object { $_.Trim() -and $_.Trim() -ne $pick.Id })
        [IO.File]::WriteAllText($global:JccIgnore, (($keep | ForEach-Object { "$_`n" }) -join ''), [Text.UTF8Encoding]::new($false))
        _JccSync | Out-Null
        $label = if ($pick.Name) { $pick.Name } else { "(unnamed) $($pick.Desc)" }
        Write-Host "Restored: $label"
        return
    }

    $all = @(_JccSync)

    if ($allMode) {
        # named and unnamed: name contains query, or every word in name/description/prompts
        $rows = @($all | Where-Object {
            ($_.Name -and $_.Name.ToLower().Contains($q)) -or (& $hasWords "$($_.Name) $($_.Desc) $($_.Search)")
        })
    } else {
        $rows = @($all | Where-Object { $_.Name -and $_.Name.ToLower().Contains($q) })
    }

    if ($list) {
        if (-not $rows) {
            $what = if ($allMode) { "No sessions" } else { "No named sessions" }
            if ($query) { "${what} matching: $query." } else { "$what." }
            return
        }
        _JccShow $rows
        return
    }

    if (-not $rows -and $q -and -not $allMode) {
        # No name matches: every word must appear in the description or prompts
        $rows = @($all | Where-Object { & $hasWords "$($_.Desc) $($_.Search)" })
        if ($rows) {
            $s = if ($rows.Count -eq 1) { "" } else { "s" }
            Write-Host "No named session matching: $query — matched description of $($rows.Count) session${s}:"
        }
    }
    if (-not $rows) {
        if ($query) { "No session matching: $query" } else { "No named sessions. Use /rename inside Claude Code." }
        return
    }

    if ($rows.Count -eq 1 -and -not $del -and $query) {
        $pick = $rows[0]
    } else {
        Write-Host $(if ($rows.Count -eq 1) { "Match:" } else { "Multiple matches:" })
        _JccShow $rows
        $verb = if ($del) { "Remove" } else { "Select" }
        $sel = Read-Host "$verb [1-$($rows.Count)]"
        if (-not $sel) { return }  # Return alone = cancel, silently
        if (-not ($sel -match '^\d+$' -and [int]$sel -ge 1 -and [int]$sel -le $rows.Count)) {
            Write-Host "Invalid selection."
            return
        }
        $pick = $rows[[int]$sel - 1]
    }

    if ($del) {
        Add-Content -Path $global:JccIgnore -Value $pick.Id
        _JccSync | Out-Null
        $label = if ($pick.Name) { $pick.Name } else { "(unnamed) $($pick.Desc)" }
        Write-Host "Removed: $label"
        return
    }

    if (-not (Test-Path $pick.Dir -PathType Container)) {
        "jcc: directory not found: $($pick.Dir)"
        return
    }
    Microsoft.PowerShell.Management\Set-Location $pick.Dir
    _JumpAdd $pick.Dir
    Write-Host (Get-Location).Path

    # No cdspr alias in PowerShell: use the full command
    $global:_JccCmd = "claude --dangerously-skip-permissions --resume $($pick.Id)"
    $prefilled = $false
    if (Get-Module PSReadLine) {
        # PSReadLine processes OnIdle events while it waits at the next prompt: insert there
        $null = Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -MaxTriggerCount 1 -Action {
            [Microsoft.PowerShell.PSConsoleReadLine]::Insert($global:_JccCmd)
        }
        $prefilled = $true
    }
    if (-not $prefilled) {
        Write-Host $global:_JccCmd
        try { Set-Clipboard -Value $global:_JccCmd; Write-Host "(copied to clipboard)" } catch { }
    }
}
