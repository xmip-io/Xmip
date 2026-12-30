<#
.SYNOPSIS
    Where each gitlink would move, and the two rules a move keeps: forward
    only, and to a commit origin has.

.DESCRIPTION
    The pin staged every gitlink whichever way it had moved (the estate code
    review, 2026-12-06): after a root pull with no `git submodule update`,
    each module still at its old commit read as moved, and the pin put the
    estate back to it and pushed, undoing landings. And a module skipped as
    unverifiable, or anything under -Pin, was pinned with commits origin did
    not have, since the root's push did not carry push.recurseSubmodules=check.

    A gitlink moves only to a commit that descends from the one it pins, or
    where the owner names the module in -Rewind; and only to a commit on its
    origin's main. Checked before anything is verified (Get-XmipPinMove,
    Assert-XmipPinForward), and again for every gitlink a commit stages
    (Assert-XmipStagedPin), and the push carries the check git makes itself
    (Push-XmipMain).

    Style: doc/governance/powershell-style.md
#>


# A gitlink a commit stages, as `git diff --cached --raw --no-abbrev` says
# it: either side's mode, the commit pinned (zeros where none was) and the
# commit it moves to, the status and the path.
[string] $script:XmipStagedGitlink = (
    '^:\d+ 160000 (?<pin>[0-9a-f]+) (?<to>[0-9a-f]+) \S+\t(?<path>.+)$'
)


function Get-XmipPinMove {
    <#
        .SYNOPSIS
            Every declared module that is a repository, with where it is
            pinned and where it stands: Module, Parent (the full path of the
            repository holding its gitlink), Path (from that repository), At,
            Pin (empty where its parent's head pins nothing yet), Head,
            Moved, Forward and OnOrigin. Forward and OnOrigin are asked of a
            moved module only, and true of one that did not move.

        .PARAMETER RepositoryRoot
            The Xmip working tree.

        .PARAMETER State
            The estate's state (Get-XmipEstateState), for each module's head.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [hashtable] $State
    )

    [string[]] $declared = @(Get-XmipDeclaredModule -RepositoryRoot $RepositoryRoot)
    [hashtable] $byParent = @{}

    foreach ($module in $declared) {
        [string] $at = Resolve-XmipEstatePath -RepositoryRoot $RepositoryRoot -Module $module

        if (-not $State.ContainsKey($at)) {
            continue
        }

        [string] $parent = Get-XmipModuleParent -Module $module -Declared $declared
        [string] $from = $parent -ne '.' ? $module.Substring($parent.Length + 1) : $module

        # Each parent's modules, gathered so its gitlinks are read in one call.
        $byParent[$parent] ??= [System.Collections.Generic.List[pscustomobject]]::new()
        $byParent[$parent].Add([pscustomobject] @{
                Module = $module; Path = $from; At = $at; Head = $State[$at].Head
            })
    }

    foreach ($parent in $byParent.Keys) {
        [string] $holder = Resolve-XmipEstatePath -RepositoryRoot $RepositoryRoot -Module $parent
        [hashtable] $pinned = Get-XmipPinnedCommit -At $holder -Path @($byParent[$parent].Path)

        foreach ($child in $byParent[$parent]) {
            [string] $pin = [string] $pinned[$child.Path]
            [bool] $moved = $pin -ne $child.Head
            [hashtable] $asked = @{ At = $child.At; Pin = $pin; Commit = $child.Head }

            [pscustomobject] @{
                Module   = $child.Module
                Parent   = $holder
                Path     = $child.Path
                At       = $child.At
                Pin      = $pin
                Head     = $child.Head
                Moved    = $moved
                Forward  = (-not $moved) -or (Test-XmipPinForward @asked)
                OnOrigin = (-not $moved) -or (Test-XmipOnOrigin -At $child.At -Commit $child.Head)
            }
        }
    }
}


function Get-XmipModuleParent {
    <#
        .SYNOPSIS
            The declared module whose repository holds a module's gitlink,
            the nearest one around it; '.' for the root.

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

    [string[]] $around = @(
        $Declared |
            Where-Object { $Module.StartsWith("$_/", [System.StringComparison]::Ordinal) } |
            Sort-Object -Property Length -Descending
    )

    if ($around.Count -eq 0) {
        return '.'
    }

    return $around[0]
}


function Get-XmipPinnedCommit {
    <#
        .SYNOPSIS
            The commit a repository's head pins at each of the given paths,
            by path; a path its head pins nothing at is left out.

        .PARAMETER At
            The repository holding the gitlinks.

        .PARAMETER Path
            The gitlinks' paths, from that repository.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string] $At,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Path
    )

    [hashtable] $pinned = @{}

    if ($Path.Count -eq 0) {
        return $pinned
    }

    [string[]] $asked = @('ls-tree', 'HEAD', '--') + $Path

    foreach ($line in @(Invoke-XmipGit -At $At -Arguments $asked)) {
        if ($line -match '^160000 commit (?<commit>[0-9a-f]+)\t(?<path>.+)$') {
            $pinned[$Matches['path'].Trim('"')] = $Matches['commit']
        }
    }

    return $pinned
}


function Test-XmipPinForward {
    <#
        .SYNOPSIS
            Whether a gitlink moving from one commit to another moves
            forward: the new commit descends from the pinned one, or nothing
            was pinned there yet. False where the pinned commit is not in
            the module's repository, which cannot tell.

        .PARAMETER At
            The module's working tree.

        .PARAMETER Pin
            The commit pinned; empty where nothing is.

        .PARAMETER Commit
            The commit the gitlink would move to.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $At,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Pin,

        [Parameter(Mandatory)]
        [string] $Commit
    )

    if ($Pin -eq '' -or $Pin -eq $Commit) {
        return $true
    }

    return Invoke-XmipGit -At $At -Arguments @('merge-base', '--is-ancestor', $Pin, $Commit) -Test
}


function Test-XmipOnOrigin {
    <#
        .SYNOPSIS
            Whether a commit is on the module's origin's main, as this clone
            last saw it.

        .PARAMETER At
            The module's working tree.

        .PARAMETER Commit
            The commit.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $At,

        [Parameter(Mandatory)]
        [string] $Commit
    )

    [string[]] $asked = @(
        'merge-base', '--is-ancestor', $Commit, "refs/remotes/origin/$script:XmipMainBranch"
    )

    return Invoke-XmipGit -At $At -Arguments $asked -Test
}


function Assert-XmipPinForward {
    <#
        .SYNOPSIS
            Refuses a gitlink that would move to a commit not descending from
            the one it pins, unless the module is named in -Rewind.

        .PARAMETER Move
            The modules' pins (Get-XmipPinMove).

        .PARAMETER Rewind
            The full paths of the modules whose gitlink may move anywhere.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]] $Move,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Rewind
    )

    [object[]] $back = @($Move | Where-Object { -not $_.Forward -and $Rewind -notcontains $_.At })

    if ($back.Count -eq 0) {
        return
    }

    [string[]] $said = @(
        'REFUSED. A pin moves only forward, to a commit that descends from the one pinned,'
        'and these would not; nothing was verified or landed:'
        $back | ForEach-Object { "  $($_.Module): pinned at $($_.Pin), at $($_.Head) now" }
        ('A module behind its pin is updated with git submodule update; a pinned commit ' +
        'this clone lacks is fetched. Name a module in -Rewind to pin it where it is anyway.')
    )

    throw [System.InvalidOperationException]::new($said -join "`n")
}


function Assert-XmipStagedPin {
    <#
        .SYNOPSIS
            Refuses a commit staging a gitlink that moves other than forward,
            unless its module is named in -Rewind, or to a commit not on its
            origin's main; the last check of every commit a landing makes.

        .PARAMETER At
            The repository about to commit.

        .PARAMETER Rewind
            The full paths of the modules whose gitlink may move anywhere.

        .PARAMETER Path
            Only these gitlinks are committed; every staged one when empty.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $At,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Rewind,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Path
    )

    [string[]] $wrong = @(
        foreach ($gitlink in @(Get-XmipStagedGitlink -At $At -Path $Path)) {
            [string] $module = Resolve-XmipEstatePath -RepositoryRoot $At -Module $gitlink.Path
            [string] $pin = $gitlink.Pin
            [string] $to = $gitlink.To
            [hashtable] $moving = @{ At = $module; Pin = $pin; Commit = $to }

            if (-not (Test-XmipPinForward @moving) -and $Rewind -notcontains $module) {
                "  $module would move from $pin to $to, which does not descend from it"
            }

            if (-not (Test-XmipOnOrigin -At $module -Commit $to)) {
                "  $module would be pinned at $to, which is not on its origin's main"
            }
        }
    )

    if ($wrong.Count -gt 0) {
        throw [System.InvalidOperationException]::new(
            (@("REFUSED. Nothing of $At was committed:") + $wrong) -join "`n")
    }
}


function Get-XmipStagedGitlink {
    <#
        .SYNOPSIS
            Every gitlink a repository has staged, known by its mode wherever
            its module is mounted: Path, from that repository; Pin, the
            commit pinned, empty where none was; and To, the commit it moves
            to.

        .DESCRIPTION
            The one reading of what a commit pins, for the check of each move
            (Assert-XmipStagedPin) and for the count the landing says
            (Submit-XmipRepositoryChange). Until 2026-12-08 the count took a
            path under module/ for a pin, and e120873a, which pinned three
            modules and test/core/system-test, said 3 modules pinned.

        .PARAMETER At
            The repository about to commit.

        .PARAMETER Path
            Only these gitlinks are read; every staged one when empty.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $At,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Path
    )

    # A mount that moved is one gone and one added: as a rename, git names both
    # paths on one line.
    [string[]] $asked = @('diff', '--cached', '--raw', '--no-abbrev', '--no-renames', '--') + $Path

    foreach ($line in @(Invoke-XmipGit -At $At -Arguments $asked)) {
        if ($line -match $script:XmipStagedGitlink) {
            [pscustomobject] @{
                Path = $Matches['path']
                Pin  = $Matches['pin'] -replace '^0+$', ''
                To   = $Matches['to']
            }
        }
    }
}
