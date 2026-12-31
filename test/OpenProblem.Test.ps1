#requires -PSEdition Core
using namespace System.Collections.Generic

<#
    doc/planning/open-problems.md says, directly under each unresolved
    problem's heading, what Xmip's first Linear release needs of it:
    '**At GA:** required.', 'after GA.' or 'not needed.', then why, in the
    terms of a BizTalk or MuleSoft user moving to Xmip (the owner,
    2026-12-03: *For the rest do as you recommend*). A mark nobody keeps is
    believed after it stops being true. These tests fail when an unresolved
    problem has no mark, two, or a value other than the three, when a
    closed problem keeps one, when a closed problem is in the register of
    open ones or an open problem in doc/planning/closed-problems.md, and when
    a problem is in both (the owner, 2026-12-31: *open-problems.md should only
    contain open problems*).

    Style: doc/governance/powershell-style.md
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string] $planning = Join-Path -Path $script:Root -ChildPath 'doc/planning'
    [string] $openPath = Join-Path -Path $planning -ChildPath 'open-problems.md'
    [string] $closedPath = Join-Path -Path $planning -ChildPath 'closed-problems.md'

    # What the heading of a closed problem ends with.
    [string] $script:Closed = '— \*\*Resolved\*\*$'

    # The mark: one of three values, then the sentence that says why.
    [string] $script:Marked = '^\*\*At GA:\*\* (required|after GA|not needed)\. \S'

    <#
        .SYNOPSIS
        Every numbered problem a document holds, with its At GA lines.

        .DESCRIPTION
        A problem is a '## <number>. <title>' heading and the lines after it
        up to the next heading of level one or two. First is the first line
        after the heading that is not blank, where the mark belongs; Mark
        holds every line that starts with the mark's words. A fenced block is
        passed over, so a heading quoted in one is not a problem.
    #>
    function Get-XmipProblem {
        [CmdletBinding()]
        [OutputType([pscustomobject])]
        param(
            [Parameter(Mandatory)]
            [string] $Path
        )

        [bool] $fenced = $false
        [object] $current = $null

        # Each problem is written out as its heading is read; the lines after
        # it fill the same object, First and Mark.
        foreach ($line in [System.IO.File]::ReadLines($Path)) {
            if ($line.StartsWith('```')) {
                $fenced = -not $fenced
                continue
            }

            if ($fenced) {
                continue
            }

            if ($line -match '^# ') {
                $current = $null
                continue
            }

            if ($line -match '^## (\d+)\. (.+)$') {
                $current = [pscustomobject]@{
                    Number = [int] $Matches[1]
                    Title  = [string] $Matches[2]
                    First  = ''
                    Mark   = [List[string]]::new()
                }
                $current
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
    }

    [pscustomobject[]] $script:Unresolved = @(Get-XmipProblem -Path $openPath)
    [pscustomobject[]] $script:Resolved = @(Get-XmipProblem -Path $closedPath)
}

Describe 'OpenProblem: what GA needs of each problem' {
    It 'reads problems in both documents' {
        $script:Unresolved.Count | Should-BeGreaterThan 0 -Because 'some problems are open'
        $script:Resolved.Count | Should-BeGreaterThan 0 -Because 'what has been done is told'
    }

    It 'gives every unresolved problem exactly one At GA line' {
        [string[]] $wrong = @(
            foreach ($problem in $script:Unresolved) {
                if ($problem.Mark.Count -ne 1) {
                    "$($problem.Number). $($problem.Title): $($problem.Mark.Count) At GA lines"
                }
            }
        )

        $wrong | Should-BeCollection -Count 0 -Because (
            'each open problem says once what GA needs of it')
    }

    It 'says required, after GA or not needed directly under the heading' {
        [string[]] $wrong = @(
            foreach ($problem in $script:Unresolved) {
                if ($problem.First -notmatch $script:Marked) {
                    "$($problem.Number). $($problem.Title): $($problem.First)"
                }
            }
        )

        $wrong | Should-BeCollection -Count 0 -Because (
            'the mark is the first line under the heading')
    }

    It 'leaves every closed problem unmarked' {
        [string[]] $wrong = @(
            foreach ($problem in $script:Resolved) {
                if ($problem.Mark.Count -gt 0) {
                    "$($problem.Number). $($problem.Title)"
                }
            }
        )

        $wrong | Should-BeCollection -Count 0 -Because 'a closed problem needs nothing of GA'
    }

    It 'has only open problems in open-problems.md' {
        [string[]] $wrong = @(
            $script:Unresolved |
                Where-Object -Property Title -Match -Value $script:Closed |
                ForEach-Object -Process { "$($_.Number). $($_.Title)" }
        )

        $wrong | Should-BeCollection -Count 0 -Because (
            'a problem moves to closed-problems.md in the change that resolves it')
    }

    It 'has only closed problems in closed-problems.md' {
        [string[]] $wrong = @(
            $script:Resolved |
                Where-Object -Property Title -NotMatch -Value $script:Closed |
                ForEach-Object -Process { "$($_.Number). $($_.Title)" }
        )

        $wrong | Should-BeCollection -Count 0 -Because 'its heading says that it is resolved'
    }

    It 'has each problem once, in one of the two' {
        [string[]] $twice = @(
            $script:Unresolved + $script:Resolved |
                Group-Object -Property Number |
                Where-Object -Property Count -GT -Value 1 |
                ForEach-Object -MemberName Name
        )

        $twice | Should-BeCollection -Count 0 -Because 'a problem is open or it is closed'
    }
}

Describe 'OpenProblem: the roadmap is the queue of what GA requires' {
    # ROADMAP.md lists, phase by phase, every problem the register marks
    # required at GA, and only those: the owner, 2026-12-05, *Not only
    # updated, used*. Problem 84, marked after GA on 2026-12-05, stayed in the
    # register's own order until these tests were written.
    BeforeAll {
        [string] $roadmapPath = Join-Path -Path $script:Root -ChildPath 'ROADMAP.md'
        [bool] $fenced = $false

        [int[]] $script:Listed = @(
            foreach ($line in [System.IO.File]::ReadLines($roadmapPath)) {
                if ($line.StartsWith('```')) {
                    $fenced = -not $fenced
                    continue
                }

                if (-not $fenced -and $line -match '^- \*\*(\d+)\.\*\* \S') {
                    [int] $Matches[1]
                }
            }
        )
        [int[]] $script:Required = @($script:Unresolved |
                Where-Object { $_.First -match '^\*\*At GA:\*\* required\.' } |
                ForEach-Object -MemberName Number)
    }

    It 'lists problems' {
        $script:Listed.Count | Should-BeGreaterThan 0 -Because 'GA still needs work'
    }

    It 'lists each problem once' {
        [string[]] $twice = @(
            $script:Listed |
                Group-Object |
                Where-Object -Property Count -GT -Value 1 |
                ForEach-Object -MemberName Name
        )

        $twice | Should-BeCollection -Count 0 -Because 'a problem has one place in the queue'
    }

    It 'lists only problems the register marks required at GA' {
        [string[]] $wrong = @(
            $script:Listed | Where-Object { $_ -notin $script:Required } | ForEach-Object { "$_" }
        )

        $wrong | Should-BeCollection -Count 0 -Because (
            'a resolved problem, or one after GA, leaves the queue')
    }

    It 'lists every problem the register marks required at GA' {
        [string[]] $missing = @(
            $script:Required | Where-Object { $_ -notin $script:Listed } | ForEach-Object { "$_" }
        )

        $missing | Should-BeCollection -Count 0 -Because (
            'a problem GA requires has its place in a phase')
    }
}
