<#
.SYNOPSIS
    What a landing refuses once its tree has verified and before anything
    is pushed: what only the verification can show.

.DESCRIPTION
    The counterpart of Get-XmipLandingPlan, which refuses before the
    verification what can be refused then. The landing refused build output
    before its fourteen minutes of verification and then committed with
    `git add -A`, so what the verification wrote, and any edit made while it
    ran, landed unverified; and it refused a new module after verifying and
    reported success (the estate code review, 2026-12-06). Each refusal here
    throws, so the run fails.

    Style: doc/governance/powershell-style.md
#>


function Assert-XmipLandingVerified {
    <#
        .SYNOPSIS
            Refuses, once the tree has verified and before anything is
            pushed, what only the verification can show: a new module, which
            has no repository to commit to; build output it left, or any
            change made while it ran (Compare-XmipEstateState); and a gitlink
            that would move to a commit origin lacks that this landing does
            not push. Each refusal throws, so the run fails.

        .PARAMETER RepositoryRoot
            The Xmip working tree.

        .PARAMETER Plan
            The landing's plan (Get-XmipLandingPlan).

        .PARAMETER Verified
            The modules that verified, or land unverified under -All.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [pscustomobject] $Plan,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Verified
    )

    if (@($Plan.New).Count -gt 0) {
        throw [System.InvalidOperationException]::new((@(
                    'REFUSED. Verified, and nothing landed. No repository yet:'
                ) + @($Plan.New | ForEach-Object { "  $_" }) +
                @('Create and compose each (Sync-XmipEstate), then run again.')) -join "`n")
    }

    [hashtable] $after = Get-XmipEstateState -RepositoryRoot $RepositoryRoot
    Assert-XmipNoBuildOutput -Status @(Get-XmipStateBuildOutput -State $after) -Verified

    [object[]] $changed = @(Compare-XmipEstateState -Before $Plan.State -After $after)

    if ($changed.Count -gt 0) {
        throw [System.InvalidOperationException]::new((@(
                    'REFUSED. Changed while the landing verified, and what is committed has to'
                    'be what was verified; nothing was landed:'
                ) + @($changed | ForEach-Object { "  $($_.Module): $($_.Differ -join ', ')" }) +
                @('Run again once nothing writes to the estate.')) -join "`n")
    }

    [string[]] $pushing = @(
        @($Plan.Changed) + @($Plan.Unpushed) | Where-Object { $Verified -contains $_ }
    )
    [string[]] $lacking = @(
        $Plan.Move | Where-Object { -not $_.OnOrigin -and $pushing -notcontains $_.Module } |
            ForEach-Object { "  $($_.Module), at $($_.Head)" }
    )

    if ($lacking.Count -gt 0) {
        throw [System.InvalidOperationException]::new((@(
                    'REFUSED. These would be pinned at commits their origin lacks, and this'
                    'landing pushes none of them, being unverifiable here; nothing was landed:'
                ) + $lacking + @('Land them with -All, or reset them to their pin.')) -join "`n")
    }
}


function Get-XmipStateBuildOutput {
    <#
        .SYNOPSIS
            Each repository of a state that would commit build output, as
            Assert-XmipNoBuildOutput reads the estate: Module, Suspicious and
            BuildOutput.

        .PARAMETER State
            The estate's state (Get-XmipEstateState).
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $State
    )

    foreach ($at in $State.Keys) {
        [string[]] $built = @(
            Get-XmipChangePath -Line @($State[$at].Change) |
                Where-Object { Test-XmipBuildOutput -At $at -Path $_.Path -State $_.State } |
                ForEach-Object -Process { $_.Path }
        )

        if ($built.Count -gt 0) {
            [pscustomobject] @{
                Module = $State[$at].Module; Suspicious = $true; BuildOutput = $built
            }
        }
    }
}
