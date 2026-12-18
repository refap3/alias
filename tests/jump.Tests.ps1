#Requires -Modules Pester
# Pester 5.x tests for jump.ps1

BeforeAll {
    Set-StrictMode -Version Latest
    . (Join-Path $PSScriptRoot "../jump.ps1")

    # Use a temp cache file so tests don't touch the real ~/.jumplocations
    $script:realCache = $global:JumpCache
    $global:JumpCache = Join-Path ([System.IO.Path]::GetTempPath()) "jump_test_$(Get-Random).txt"

    # Create temp dirs for jumping
    $script:dirA = Join-Path ([System.IO.Path]::GetTempPath()) "jumptest_alpha_$(Get-Random)"
    $script:dirB = Join-Path ([System.IO.Path]::GetTempPath()) "jumptest_beta_$(Get-Random)"
    New-Item $script:dirA -ItemType Directory | Out-Null
    New-Item $script:dirB -ItemType Directory | Out-Null
}
AfterAll {
    Remove-Item $global:JumpCache -Force -ErrorAction SilentlyContinue
    Remove-Item $script:dirA -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item $script:dirB -Recurse -Force -ErrorAction SilentlyContinue
    $global:JumpCache = $script:realCache
}

Describe "_JumpAdd" {
    It "adds a new path to cache" {
        _JumpAdd $script:dirA
        Get-Content $global:JumpCache | Should -Contain $script:dirA
    }

    It "does not add duplicate" {
        _JumpAdd $script:dirA
        _JumpAdd $script:dirA
        $lines = @(Get-Content $global:JumpCache | Where-Object { $_ -eq $script:dirA })
        $lines.Count | Should -Be 1
    }
}

Describe "j" {
    BeforeAll {
        Set-Content $global:JumpCache "$($script:dirA)`n$($script:dirB)"
    }

    It "jumps to unique partial match" {
        j "alpha"
        (Get-Location).Path | Should -Be $script:dirA
    }

    It "returns no match message for unknown query" {
        $out = j "zzznomatch" | Out-String
        $out | Should -Match "No match"
    }

    It "-d removes current dir from cache" {
        Microsoft.PowerShell.Management\Set-Location $script:dirA
        j "-d"
        $lines = Get-Content $global:JumpCache
        $lines | Should -Not -Contain $script:dirA
    }

    It "shows usage with no args" {
        $out = j "" | Out-String
        $out | Should -Match "Usage"
    }
}

Describe "Set-Location cache integration" {
    It "caches dir after Set-Location" {
        Set-Content $global:JumpCache ""
        Set-Location $script:dirB
        Get-Content $global:JumpCache | Should -Contain $script:dirB
    }
}

Describe "jcc" {
    BeforeAll {
        $tmp = [System.IO.Path]::GetTempPath()
        $script:realTable  = $global:JccTable
        $script:realIgnore = $global:JccIgnore
        $script:realCfg    = $env:CLAUDE_CONFIG_DIR
        $global:JccTable  = Join-Path $tmp "jcc_table_$(Get-Random).tsv"
        $global:JccIgnore = Join-Path $tmp "jcc_ignore_$(Get-Random).txt"

        # Fake Claude config dir with two transcripts: one renamed twice, one never renamed
        $script:cfg = Join-Path $tmp "jcc_cfg_$(Get-Random)"
        $script:sessDir = Join-Path $tmp "jcctest_work_$(Get-Random)"
        New-Item (Join-Path $script:cfg "projects/p1") -ItemType Directory -Force | Out-Null
        New-Item $script:sessDir -ItemType Directory | Out-Null
        $env:CLAUDE_CONFIG_DIR = $script:cfg
        $cwdJson = $script:sessDir | ConvertTo-Json
        $script:sid1 = "11111111-aaaa-bbbb-cccc-000000000001"
        @(
            "{""type"":""user"",""cwd"":$cwdJson,""timestamp"":""2026-12-01T10:00:00.000Z"",""message"":{""content"":""please build the widget""}}"
            "{""type"":""custom-title"",""customTitle"":""Old Name"",""sessionId"":""$($script:sid1)""}"
            "{""type"":""ai-title"",""aiTitle"":""Widget builder"",""sessionId"":""$($script:sid1)""}"
            "{""type"":""custom-title"",""customTitle"":""ZEBRAWORK"",""sessionId"":""$($script:sid1)""}"
            "{""type"":""assistant"",""cwd"":$cwdJson,""timestamp"":""2026-12-02T10:00:00.000Z""}"
        ) | Set-Content (Join-Path $script:cfg "projects/p1/$($script:sid1).jsonl")
        @(
            "{""type"":""user"",""cwd"":$cwdJson,""timestamp"":""2026-12-01T10:00:00.000Z"",""message"":{""content"":""tune the gopher pipeline""}}"
            "{""type"":""last-prompt"",""lastPrompt"":""now add retries"",""sessionId"":""22222222-aaaa-bbbb-cccc-000000000002""}"
        ) | Set-Content (Join-Path $script:cfg "projects/p1/22222222-aaaa-bbbb-cccc-000000000002.jsonl")
    }
    AfterAll {
        Remove-Item $global:JccTable, $global:JccIgnore -Force -ErrorAction SilentlyContinue
        Remove-Item $script:cfg, $script:sessDir -Recurse -Force -ErrorAction SilentlyContinue
        $global:JccTable  = $script:realTable
        $global:JccIgnore = $script:realIgnore
        $env:CLAUDE_CONFIG_DIR = $script:realCfg
        Get-EventSubscriber -SourceIdentifier PowerShell.OnIdle -ErrorAction SilentlyContinue | Unregister-Event
    }

    It "syncs all sessions, latest name, AI title as description" {
        $rows = @(_JccSync)
        $rows.Count | Should -Be 2
        $named = @($rows | Where-Object { $_.Name })
        $named.Count | Should -Be 1
        $named[0].Name | Should -Be "ZEBRAWORK"
        $named[0].Dir  | Should -Be $script:sessDir
        $named[0].Desc | Should -Be "Widget builder"
        @(Get-Content $global:JccTable).Count | Should -Be 2
    }

    It "-l lists named sessions only" {
        Mock Write-Host { }
        jcc -l
        Should -Invoke Write-Host -ParameterFilter { "$Object" -match 'ZEBRAWORK' }
        Should -Not -Invoke Write-Host -ParameterFilter { "$Object" -match 'unnamed' }
    }

    It "-l -a and -la include unnamed sessions" {
        Mock Write-Host { }
        jcc -l -a
        Should -Invoke Write-Host -ParameterFilter { "$Object" -match 'unnamed' }
        jcc -la gopher
        Should -Invoke Write-Host -ParameterFilter { "$Object" -match 'unnamed' } -Times 2 -Exactly
    }

    It "rejects unknown flags instead of treating them as a filter" {
        (jcc -l -x | Out-String) | Should -Match "unknown option: -x"
    }

    It "falls back to description/prompt words when no name matches" {
        Microsoft.PowerShell.Management\Set-Location ([System.IO.Path]::GetTempPath())
        jcc "retries gopher" *> $null
        $global:_JccCmd | Should -Be "claude --dangerously-skip-permissions --resume 22222222-aaaa-bbbb-cccc-000000000002"
    }

    It "prefers a name match over description matches" {
        $global:_JccCmd = ""
        jcc "zebra" *> $null
        $global:_JccCmd | Should -Match $script:sid1
    }

    It "jumps to the session dir on a unique partial match" {
        Microsoft.PowerShell.Management\Set-Location ([System.IO.Path]::GetTempPath())
        jcc "zebra" *> $null
        (Get-Location).Path | Should -Be (Get-Item $script:sessDir).FullName
        $global:_JccCmd | Should -Be "claude --dangerously-skip-permissions --resume $($script:sid1)"
    }

    It "returns an error message for no match" {
        $out = jcc "zzznomatch" | Out-String
        $out | Should -Match "No session matching"
    }

    It "-d removes the session and keeps it out of later syncs" {
        Mock Read-Host { "1" }
        jcc -d zebra *> $null
        Get-Content $global:JccIgnore | Should -Contain $script:sid1
        @(_JccSync | Where-Object { $_.Id -eq $script:sid1 }).Count | Should -Be 0
    }

    It "-u restores a removed session" {
        Mock Read-Host { "1" }
        jcc -u zebra *> $null
        @(Get-Content $global:JccIgnore | Where-Object { $_ -eq $script:sid1 }).Count | Should -Be 0
        @(_JccSync | Where-Object { $_.Id -eq $script:sid1 }).Count | Should -Be 1
    }
}
