using namespace System.Collections.Generic

<#
.SYNOPSIS
    What a landing will commit and push, refused where it cannot before
    anything is verified, and held to what was verified once it is.

.DESCRIPTION
    The estate code review of 2026-12-06 found the landing verified one tree
    and committed another, and six ways it did: build output and edits made
    while it verified were committed; a clean module's side branch was pushed
    to origin's main; the pin moved gitlinks backwards and pinned commits
    origin did not have; -Pin committed whatever the root held; a missing
    module was only warned about; and a refusal after verification reported
    success. Get-XmipLandingPlan refuses everything it can before the
    verification starts, so a refusal costs seconds rather than the fourteen
    minutes a landing verifies; Assert-XmipLandingVerified refuses, after it,
    what only the verification can show, and each refusal fails the run.

    Style: doc/governance/powershell-style.md
#>


function Get-XmipLandingPlan {
    <#
        .SYNOPSIS
            Reads the estate for a landing and refuses, before anything is
            verified, what cannot land; returns the plan: Changed and
            Unpushed (module paths), New (modules with no repository yet),
            Platform (whether the root has its own change or commits not on
            origin), State (Get-XmipEstateState), Move (each moved gitlink,
            Get-XmipPinMove) and Rewind (full paths).

        .PARAMETER RepositoryRoot
            The Xmip working tree.

        .PARAMETER Rewind
            The modules, by path from the root, whose gitlink may move to a
            commit not descending from its pin.

        .PARAMETER Pin
            The repair path: it commits gitlinks alone and pushes no module,
            so every moved gitlink must already be on origin.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Rewind,

        [Parameter()]
        [switch] $Pin
    )

    Assert-XmipModulePresent -RepositoryRoot $RepositoryRoot

    [object[]] $estate = @(Get-XmipStatus -RepositoryRoot $RepositoryRoot -Short)

    # Before anything is verified or committed, the repair path's commits too.
    Assert-XmipNoBuildOutput -Status $estate

    [string[]] $named = @(Resolve-XmipRewind -RepositoryRoot $RepositoryRoot -Module $Rewind)
    [hashtable] $state = Get-XmipEstateState -RepositoryRoot $RepositoryRoot
    [object[]] $moves = @(
        Get-XmipPinMove -RepositoryRoot $RepositoryRoot -State $state | Where-Object Moved
    )
    Assert-XmipPinForward -Move $moves -Rewind $named

    [object[]] $modules = @($estate | Where-Object { $_.Module -ne '.' })
    [object] $root = $estate | Where-Object { $_.Module -eq '.' } | Select-Object -First 1
    [string[]] $new = @(
        $modules | Where-Object -Property New | ForEach-Object -Process { $_.Module }
    )
    [string[]] $changed = @()
    [string[]] $unpushed = @()

    # -Pin commits gitlinks alone, and no module.
    if ($Pin) {
        Assert-XmipPinRepair -RepositoryRoot $RepositoryRoot -Move $moves -Root $root
    }
    else {
        $changed = @($modules | Where-Object Changed | ForEach-Object -Process { $_.Module })
        $unpushed = @(
            $modules | Where-Object { $_.Changed -eq 0 -and $_.AheadBy -gt 0 } |
                ForEach-Object -Process { $_.Module }
        )
    }

    [hashtable] $commit = @{
        RepositoryRoot = $RepositoryRoot; Status = $estate; Move = $moves
        Changed = @($changed | Where-Object { $new -notcontains $_ }); Unpushed = $unpushed
    }
    Assert-XmipCommitSet @commit

    return [pscustomobject] @{
        Changed  = $changed
        Unpushed = $unpushed
        New      = $new
        Platform = $null -ne $root -and ($root.Changed -gt 0 -or $root.AheadBy -gt 0)
        State    = $state
        Move     = $moves
        Rewind   = $named
    }
}


function Assert-XmipModulePresent {
    <#
        .SYNOPSIS
            Refuses a landing while a module .gitmodules declares is missing
            from the working tree: its gitlink would be staged as deleted
            while .gitmodules still names it.

        .PARAMETER RepositoryRoot
            The Xmip working tree.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot
    )

    [string[]] $missing = @(
        Get-XmipDeclaredModule -RepositoryRoot $RepositoryRoot | Where-Object {
            -not (Test-Path -LiteralPath (Join-Path -Path $RepositoryRoot -ChildPath $_))
        }
    )

    if ($missing.Count -eq 0) {
        return
    }

    [string[]] $said = @(
        'REFUSED. Declared in .gitmodules and missing from the working tree; nothing was'
        'verified or landed:'
        $missing | ForEach-Object { "  $_" }
        ('Check each out (git submodule update --init --recursive), or unmount it on ' +
        'purpose, then run again.')
    )

    throw [System.InvalidOperationException]::new($said -join "`n")
}


function Resolve-XmipRewind {
    <#
        .SYNOPSIS
            The full path of each module -Rewind names; a name that is no
            declared module is refused.

        .PARAMETER RepositoryRoot
            The Xmip working tree.

        .PARAMETER Module
            The modules, by path from the root.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Module
    )

    if ($Module.Count -eq 0) {
        return
    }

    [string[]] $declared = @(Get-XmipDeclaredModule -RepositoryRoot $RepositoryRoot)

    foreach ($name in $Module) {
        [string] $plain = $name.Replace('\', '/').Trim('/')

        if ($declared -notcontains $plain) {
            throw [System.ArgumentException]::new(
                "REFUSED: -Rewind names $name, which is no module .gitmodules declares; " +
                'nothing was verified or landed.')
        }

        Resolve-XmipEstatePath -RepositoryRoot $RepositoryRoot -Module $plain
    }
}


function Assert-XmipPinRepair {
    <#
        .SYNOPSIS
            Refuses -Pin where it would pin a commit origin does not have,
            since it pushes no module, or push root commits that change more
            than gitlinks, since it lands nothing else.

        .PARAMETER RepositoryRoot
            The Xmip working tree.

        .PARAMETER Move
            Each moved gitlink (Get-XmipPinMove).

        .PARAMETER Root
            The root as Get-XmipStatus -Short reads it; $null when clean.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]] $Move,

        [Parameter(Mandatory)]
        [AllowNull()]
        [object] $Root
    )

    [string] $origin = "refs/remotes/origin/$script:XmipMainBranch"
    [bool] $ahead = $null -ne $Root -and $Root.AheadBy -gt 0
    [string[]] $known = @('rev-parse', '--verify', '--quiet', $origin)
    [string[]] $said = @(
        $Move | Where-Object { -not $_.OnOrigin } | ForEach-Object {
            "  $($_.Module) is at $($_.Head), which is not on its origin's main"
        }

        if ($ahead -and (Invoke-XmipGit -At $RepositoryRoot -Arguments $known -Test)) {
            [string[]] $asked = @('diff', '--name-only', '--ignore-submodules=all', $origin, 'HEAD')

            Invoke-XmipGit -At $RepositoryRoot -Arguments $asked | ForEach-Object {
                "  the platform repository's commits not on origin change $_"
            }
        }
    )

    if ($said.Count -eq 0) {
        return
    }

    throw [System.InvalidOperationException]::new((@(
                'REFUSED. -Pin moves gitlinks to commits origin has and pushes nothing else,'
                'and these are not that; nothing was pinned:'
            ) + $said + @(
                'Land them with Publish-XmipChange -m, which verifies and pushes them.'
            )) -join "`n")
}


function Assert-XmipCommitSet {
    <#
        .SYNOPSIS
            Refuses, before anything is verified, a repository the landing
            would commit or push in that cannot take it: one Assert-XmipLandable
            refuses, or one behind origin, whose push would be refused after
            the verification and after others had landed.

        .DESCRIPTION
            The repositories are the changed and unpushed modules, every
            repository holding a gitlink that moves or that one of them moves
            (Get-XmipModuleHolder), and the root.

        .PARAMETER Status
            The estate as Get-XmipStatus -Short reads it.

        .PARAMETER Changed
            The changed modules that have a repository.

        .PARAMETER Unpushed
            The clean modules ahead of origin.

        .PARAMETER Move
            Each moved gitlink (Get-XmipPinMove).
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]] $Status,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Changed,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Unpushed,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]] $Move
    )

    [string[]] $declared = @(Get-XmipDeclaredModule -RepositoryRoot $RepositoryRoot)
    [HashSet[string]] $commit = [HashSet[string]]::new([string[]] @('.'))

    foreach ($name in @($Changed) + @($Unpushed)) {
        $null = $commit.Add($name)
    }

    [string[]] $moved = @($Move | ForEach-Object -Process { $_.Module })

    foreach ($name in @($Changed) + @($Unpushed) + $moved) {
        $commit.UnionWith([string[]] @(Get-XmipModuleHolder -Module $name -Declared $declared))
    }

    foreach ($name in $commit) {
        [string] $at = Resolve-XmipEstatePath -RepositoryRoot $RepositoryRoot -Module $name
        Assert-XmipLandable -At $at -Unpushed:($Unpushed -contains $name)
    }

    [string[]] $behind = @(
        $Status | Where-Object { $commit.Contains($_.Module) -and $_.BehindBy -gt 0 } |
            ForEach-Object { "  $($_.Module), $($_.BehindBy) commit(s) behind" }
    )

    if ($behind.Count -gt 0) {
        throw [System.InvalidOperationException]::new((@(
                    'REFUSED. Behind origin, where this landing would commit and push; nothing'
                    'was verified or landed:'
                ) + $behind + @('Pull each first, then run again.')) -join "`n")
    }
}


function Get-XmipModuleHolder {
    <#
        .SYNOPSIS
            Every repository holding a module's gitlink, nearest first, up to
            the root, '.'.

        .PARAMETER Module
            The module's path from the root.

        .PARAMETER Declared
            Every declared module's path (Get-XmipDeclaredModule).
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Module,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Declared
    )

    [string] $holder = $Module

    while ($holder -ne '.') {
        $holder = Get-XmipModuleParent -Module $holder -Declared $Declared
        $holder
    }
}
