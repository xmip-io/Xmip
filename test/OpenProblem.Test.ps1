#requires -PSEdition Core
#requires -Version 7.7.0

<#
    doc/planning/open-problems.md says, directly under each unresolved
    problem's heading, what Xmip's first Linear release needs of it:
    '**At GA:** required.', 'after GA.' or 'not needed.', then why, in the
    terms of a BizTalk or MuleSoft user moving to Xmip (the owner,
    2026-12-03: *For the rest do as you recommend*). A mark nobody keeps is
    believed after it stops being true. These tests fail when an unresolved
    problem has no mark, two, or a value other than the three, when a
    resolved problem keeps one, and when a heading says Resolved somewhere
    other than under '# Resolved', which is where the register keeps its
    answers and so what these tests read as resolved.

    Style: doc/governance/powershell-style.md
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string] $planning = Join-Path -Path $script:Root -ChildPath 'doc/planning'
    [string] $script:RegisterPath = Join-Path -Path $planning -ChildPath 'open-problems.md'

    # The mark: one of three values, then the sentence that says why.
    [string] $script:Marked = '^\*\*At GA:\*\* (required|after GA|not needed)\. \S'

    <#
        .SYNOPSIS
        Every numbered problem the register holds, with its At GA lines.

        .DESCRIPTION
        A problem is a '## <number>. <title>' heading and the lines after it
        up to the next heading of level one or two. It is resolved when it
        sits under '# Resolved'. First is the first line after the heading
        that is not blank, where the mark belongs; Mark holds every line
        that starts with the mark's words. A fenced block is passed over, so
        a heading quoted in one is not a problem.
    #>
    function Get-XmipOpenProblem {
        [CmdletBinding()]
        [OutputType([pscustomobject[]])]
        param(
            [Parameter(Mandatory = $true)]
            [string] $Path
        )

        [string[]] $lines = Get-Content -LiteralPath $Path
        [System.Collections.Generic.List[object]] $found = @()
        [bool] $resolved = $false
        [bool] $fenced = $false
        [object] $current = $null

        foreach ($line in $lines) {
            if ($line.StartsWith('```')) {
                $fenced = -not $fenced
                continue
            }

            if ($fenced) {
                continue
            }

            if ($line -match '^# ') {
                $resolved = $line -eq '# Resolved'
                $current = $null
                continue
            }

            if ($line -match '^## (\d+)\. (.+)$') {
                $current = [pscustomobject] @{
                    Number   = [int] $Matches[1]
                    Title    = [string] $Matches[2]
                    Resolved = $resolved
                    First    = ''
                    Mark     = [System.Collections.Generic.List[string]]::new()
                }
                $found.Add($current)
                continue
            }

            if ($line -match '^## ') {
                $current = $null
                continue
            }

            if ($null -eq $current) {
                continue
            }

            [bool] $first = [string]::IsNullOrEmpty($current.First)

            if ($first -and -not [string]::IsNullOrWhiteSpace($line)) {
                $current.First = $line
            }

            if ($line.StartsWith('**At GA:**')) {
                $current.Mark.Add($line)
            }
        }

        return [pscustomobject[]] $found.ToArray()
    }

    [pscustomobject[]] $script:Problems = @(Get-XmipOpenProblem -Path $script:RegisterPath)
    [pscustomobject[]] $script:Unresolved = @($script:Problems | Where-Object { -not $_.Resolved })
    [pscustomobject[]] $script:Resolved = @($script:Problems | Where-Object { $_.Resolved })
}

Describe 'OpenProblem: what GA needs of each problem' {
    It 'reads problems on both sides of Resolved' {
        $script:Unresolved.Count | Should -BeGreaterThan 0 -Because 'some problems are open'
        $script:Resolved.Count | Should -BeGreaterThan 0 -Because 'the register keeps its answers'
    }

    It 'gives every unresolved problem exactly one At GA line' {
        [string[]] $wrong = foreach ($problem in $script:Unresolved) {
            if ($problem.Mark.Count -ne 1) {
                "$($problem.Number). $($problem.Title): $($problem.Mark.Count) At GA lines"
            }
        }

        $wrong | Should -BeNullOrEmpty -Because 'each open problem says once what GA needs of it'
    }

    It 'says required, after GA or not needed directly under the heading' {
        [string[]] $wrong = foreach ($problem in $script:Unresolved) {
            if ($problem.First -notmatch $script:Marked) {
                "$($problem.Number). $($problem.Title): $($problem.First)"
            }
        }

        $wrong | Should -BeNullOrEmpty -Because 'the mark is the first line under the heading'
    }

    It 'leaves every resolved problem unmarked' {
        [string[]] $wrong = foreach ($problem in $script:Resolved) {
            if ($problem.Mark.Count -gt 0) {
                "$($problem.Number). $($problem.Title)"
            }
        }

        $wrong | Should -BeNullOrEmpty -Because 'a resolved problem needs nothing of GA'
    }

    It 'says Resolved in a heading exactly where the problem sits under Resolved' {
        [string[]] $wrong = foreach ($problem in $script:Problems) {
            [bool] $says = $problem.Title -match '— \*\*Resolved\*\*$'

            if ($says -ne $problem.Resolved) {
                "$($problem.Number). $($problem.Title)"
            }
        }

        $wrong | Should -BeNullOrEmpty -Because 'resolved problems stay at the end, under Resolved'
    }
}

Describe 'OpenProblem: the roadmap is the queue of what GA requires' {
    # ROADMAP.md lists, phase by phase, every problem the register marks
    # required at GA, and only those: the owner, 2026-12-05, *Not only
    # updated, used*. Problem 84, marked after GA on 2026-12-05, stayed in the
    # register's own order until these tests were written.
    BeforeAll {
        [string] $roadmapPath = Join-Path -Path $script:Root -ChildPath 'ROADMAP.md'
        [System.Collections.Generic.List[int]] $listed = @()
        [bool] $fenced = $false

        foreach ($line in (Get-Content -LiteralPath $roadmapPath)) {
            if ($line.StartsWith('```')) {
                $fenced = -not $fenced
                continue
            }

            if (-not $fenced -and $line -match '^- \*\*(\d+)\.\*\* \S') {
                $listed.Add([int] $Matches[1])
            }
        }

        [int[]] $script:Listed = $listed.ToArray()
        [int[]] $script:Required = @($script:Unresolved |
                Where-Object { $_.First -match '^\*\*At GA:\*\* required\.' } |
                ForEach-Object { $_.Number })
    }

    It 'lists problems' {
        $script:Listed.Count | Should -BeGreaterThan 0 -Because 'GA still needs work'
    }

    It 'lists each problem once' {
        [string[]] $twice = $script:Listed | Group-Object | Where-Object { $_.Count -gt 1 } |
            ForEach-Object { $_.Name }

        $twice | Should -BeNullOrEmpty -Because 'a problem has one place in the queue'
    }

    It 'lists only problems the register marks required at GA' {
        [string[]] $wrong = $script:Listed | Where-Object { $_ -notin $script:Required } |
            ForEach-Object { "$_" }

        $wrong | Should -BeNullOrEmpty -Because (
            'a resolved problem, or one after GA, leaves the queue')
    }

    It 'lists every problem the register marks required at GA' {
        [string[]] $missing = $script:Required | Where-Object { $_ -notin $script:Listed } |
            ForEach-Object { "$_" }

        $missing | Should -BeNullOrEmpty -Because 'a problem GA requires has its place in a phase'
    }
}
