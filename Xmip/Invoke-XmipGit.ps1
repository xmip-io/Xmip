<#
.SYNOPSIS
    The one way the module runs git.

.DESCRIPTION
    Until 2026-09-23 the module ran git five ways: Invoke-Git, Test-GitCommand
    and Get-GitLine in Invoke-XmipDistribution.ps1, Invoke-Native in
    Invoke-XmipGitHubApi.ps1, and `& git` written out forty times. The written-out
    calls checked $LASTEXITCODE where someone remembered to: Publish-XmipPin
    checked it only after a push, so a commit that failed, followed by a push
    with nothing to push, reported the estate pinned (open-problems.md,
    problem 25, row l). A test computer is sent this file with its side
    (Invoke-XmipTestComputerRemote), so it calls nothing else of the module.

    Style: doc/governance/powershell-style.md
#>

<#
    .SYNOPSIS
    Runs git and returns what it wrote to standard output, or throws.

    .DESCRIPTION
    A failure throws with the command, where it ran and everything git said,
    so no caller can go on as if it had worked. Standard error is not returned:
    git writes warnings there (line endings, detached heads) that are not an
    answer, and mixing them into one was how a warning once read as a path.

    -Test asks rather than acts: it returns whether git succeeded and throws
    nothing, for the questions git answers with its exit code alone —
    `diff --quiet`, `rev-parse --verify`.

    .PARAMETER At
    The working tree to run in, as `git -C`. Omitted for a command that makes
    one, such as clone.

    .PARAMETER Arguments
    What follows `git`.

    .PARAMETER Test
    Return success as a boolean instead of output, and never throw.

    .PARAMETER Given
    What git reads on its standard input, for a command given `--stdin`;
    PowerShell ends it with this system's line end, so a caller separating
    paths by NUL (`-z`) ends the last with one too.

    .PARAMETER Answer
    The exit codes that are an answer rather than a failure: 0, and 1 too for
    `check-ignore`, whose 1 says nothing given is ignored.
#>
function Invoke-XmipGit {
    [CmdletBinding()]
    [OutputType([string], [bool])]
    param(
        [Parameter()]
        [string] $At = '',

        [Parameter(Mandatory)]
        [string[]] $Arguments,

        [Parameter()]
        [switch] $Test,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Given,

        [Parameter()]
        [int[]] $Answer = @(0)
    )

    # The exit code is read here, against -Answer, so the failure names the
    # command and what git said (powershell-style.md 5a). This scope alone.
    $PSNativeCommandUseErrorActionPreference = $false
    [string[]] $where = if ('' -ne $At) { @('-C', $At) } else { @() }
    [object[]] $said = @(
        if ($PSBoundParameters.ContainsKey('Given')) { $Given | & git @where @Arguments 2>&1 }
        else { & git @where @Arguments 2>&1 }
    )
    [bool] $succeeded = $LASTEXITCODE -in $Answer

    if ($Test) {
        return $succeeded
    }

    if (-not $succeeded) {
        [string] $place = ('' -ne $At) ? " in $At" : ''
        [string] $detail = $said | Join-String -Separator ([Environment]::NewLine)

        throw [System.InvalidOperationException]::new(
            "git $($Arguments -join ' ')$place failed:$([Environment]::NewLine)$detail")
    }

    # A statement, not a pipeline: git answers in thousands of lines.
    foreach ($line in $said) {
        if ($line -isnot [System.Management.Automation.ErrorRecord]) { [string] $line }
    }
}
