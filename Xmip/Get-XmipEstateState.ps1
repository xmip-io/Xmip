using namespace System.Collections.Generic

<#
.SYNOPSIS
    What every repository of the estate would commit, read before a landing
    verifies and again after, so what is committed is what was verified.

.DESCRIPTION
    The landing verified one tree and committed another (the estate code
    review, 2026-12-06): it refused build output before its fourteen minutes
    of verification and then ran `git add -A` at the commit and the pin, so a
    file written while it verified, .NET's bin and obj among them, or an edit
    made meanwhile, landed unverified. It happened on 2026-11-19 too.

    A repository's state is its head and what `git add -A` would stage there
    besides gitlinks, one raw line per path with the object it would hold,
    read in an index of its own so the repository's is never touched. The
    pin moves the gitlinks, under rules of its own (Get-XmipPinMove).

    Style: doc/governance/powershell-style.md
#>


function Get-XmipEstateState {
    <#
        .SYNOPSIS
            Every repository's state, the platform repository's first: a
            hashtable from the repository's full path to its Module (its
            path from the root, '.' for the root), Head and Change.

        .DESCRIPTION
            A declared module that is no repository, a new one or one not
            checked out, has no state; a missing one is refused before this
            is asked (Assert-XmipModulePresent).

        .PARAMETER RepositoryRoot
            The Xmip working tree.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot
    )

    [hashtable] $state = @{}

    foreach ($name in @('.') + @(Get-XmipDeclaredModule -RepositoryRoot $RepositoryRoot)) {
        [string] $at = Resolve-XmipEstatePath -RepositoryRoot $RepositoryRoot -Module $name

        if (-not (Test-Path -LiteralPath (Join-Path -Path $at -ChildPath '.git'))) {
            continue
        }

        [pscustomobject] $read = Read-XmipRepositoryState -At $at
        $state[$at] = [pscustomobject] @{ Module = $name; Head = $read.Head; Change = $read.Change }
    }

    return $state
}


function Resolve-XmipEstatePath {
    <#
        .SYNOPSIS
            A repository's full path, one way for every caller: the key of
            the estate's state and of a module named in -Rewind.

        .PARAMETER RepositoryRoot
            The Xmip working tree, or the repository a path is read from.

        .PARAMETER Module
            The path from there; '.' for that repository itself.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [string] $Module
    )

    [string] $joined = Join-Path -Path $RepositoryRoot -ChildPath $Module

    return [System.IO.Path]::TrimEndingDirectorySeparator([System.IO.Path]::GetFullPath($joined))
}


function Read-XmipRepositoryState {
    <#
        .SYNOPSIS
            One repository's head, and what `git add -A` would stage there
            besides gitlinks (Get-XmipStagedChange); nothing where it is
            clean.

        .PARAMETER At
            The repository's working tree.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $At
    )

    # A gitlink is its module's own business: not asked, so git does not walk
    # into every module of the root to answer.
    [string[]] $asked = @('status', '--porcelain=v2', '--branch', '--ignore-submodules=all')
    [string[]] $said = @(Invoke-XmipGit -At $At -Arguments $asked)
    [string] $head = ''

    foreach ($line in $said) {
        if ($line -match '^# branch\.oid (\S+)$') {
            $head = $Matches[1]
        }
    }

    [bool] $changed = @($said | Where-Object { -not $_.StartsWith('#') }).Count -gt 0
    [string[]] $change = $changed ? @(Get-XmipStagedChange -At $At -Scratch) : @()

    return [pscustomobject] @{ Head = $head; Change = $change }
}


function Get-XmipStagedChange {
    <#
        .SYNOPSIS
            What is staged in a repository against its head, besides
            gitlinks: one raw line per path, its modes, objects, status and
            path, sorted. With -Scratch, what `git add -A` would stage, read
            in a copy of the index.

        .PARAMETER At
            The repository's working tree.

        .PARAMETER Scratch
            Stage everything in a copy of the repository's index, removed
            afterwards, and read that; the repository's own index is not
            touched.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $At,

        [Parameter()]
        [switch] $Scratch
    )

    [string[]] $asked = @(
        'diff-index', '--cached', '--raw', '--no-abbrev', '--ignore-submodules=all', 'HEAD'
    )

    if (-not $Scratch) {
        return Select-XmipFileChange -Line @(Invoke-XmipGit -At $At -Arguments $asked)
    }

    # A read, under a landing's -WhatIf too: the scratch index is made, used
    # and removed for real. Until 2026-12-06 -WhatIf skipped making it, the
    # dry run failed reading it, and GIT_INDEX_FILE's removal was skipped too.
    $WhatIfPreference = $false

    [string] $gitFolder = (@(
            Invoke-XmipGit -At $At -Arguments @('rev-parse', '--absolute-git-dir')
        ) -join '').Trim()
    [string] $folder = (New-TemporaryDirectory -Prefix 'xmip-index-').FullName
    [string] $index = Join-Path -Path $folder -ChildPath 'index'
    [bool] $had = Test-Path -LiteralPath 'Env:GIT_INDEX_FILE'
    [string] $before = $env:GIT_INDEX_FILE

    try {
        [string] $own = Join-Path -Path $gitFolder -ChildPath 'index'

        if (Test-Path -LiteralPath $own) {
            Copy-Item -LiteralPath $own -Destination $index
        }

        $env:GIT_INDEX_FILE = $index
        $null = Invoke-XmipGit -At $At -Arguments @('add', '-A')

        return Select-XmipFileChange -Line @(Invoke-XmipGit -At $At -Arguments $asked)
    }
    finally {
        # Removed when it was not set: an empty GIT_INDEX_FILE is a path git
        # cannot write, and every git command after would fail.
        if ($had) {
            $env:GIT_INDEX_FILE = $before
        }
        else {
            Remove-Item -LiteralPath 'Env:GIT_INDEX_FILE' -ErrorAction Ignore
        }

        Remove-Item -LiteralPath $folder -Recurse -Force -ErrorAction Ignore
    }
}


function Select-XmipFileChange {
    <#
        .SYNOPSIS
            The raw lines of `git diff-index` that change a file, sorted: a
            line whose either side is a gitlink, mode 160000, is left out.

        .PARAMETER Line
            What `git diff-index --raw` said.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Line
    )

    [string[]] $file = @(
        $Line | Where-Object { $_.StartsWith(':') -and $_ -notmatch '^:(160000 |\d+ 160000 )' }
    )

    return [string[]] @($file | Sort-Object -Property { ($_ -split "`t", 2)[-1] })
}


function Get-XmipChangePath {
    <#
        .SYNOPSIS
            The path, and its status letter, each raw line of a state
            names.

        .PARAMETER Line
            Raw lines of `git diff-index`, as Get-XmipStagedChange returns
            them.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Line
    )

    foreach ($each in $Line) {
        [string[]] $part = $each -split "`t", 2
        [string] $status = ($part[0] -split ' ')[-1]

        [pscustomobject] @{ State = $status; Path = $part[-1].Trim('"') }
    }
}


function Assert-XmipStagedVerified {
    <#
        .SYNOPSIS
            Refuses a commit whose repository is not as it was verified: its
            head moved, or what is staged besides gitlinks is not what
            `git add -A` would have staged when the landing read it.

        .PARAMETER At
            The repository about to commit.

        .PARAMETER Verified
            The estate's state as the landing read it (Get-XmipEstateState),
            this repository's entry kept current by Set-XmipVerifiedCommit.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $At,

        [Parameter(Mandatory)]
        [hashtable] $Verified
    )

    [string] $key = Resolve-XmipEstatePath -RepositoryRoot $At -Module '.'
    [object] $was = $Verified[$key]

    if ($null -eq $was) {
        throw [System.InvalidOperationException]::new(
            "REFUSED: $At was not read before the landing verified; nothing of it was committed.")
    }

    [string] $head = (@(Invoke-XmipGit -At $At -Arguments @('rev-parse', 'HEAD')) -join '').Trim()
    [pscustomobject] $now = [pscustomobject] @{
        Module = $was.Module; Head = $head; Change = @(Get-XmipStagedChange -At $At)
    }
    [object[]] $differ = @(Compare-XmipEstateState -Before @{ $key = $was } -After @{ $key = $now })

    if ($differ.Count -gt 0) {
        throw [System.InvalidOperationException]::new(
            "REFUSED: $($was.Module) is not as it was verified, and what is committed " +
            'has to be what was verified; nothing of it was committed. It differs in ' +
            "$($differ[0].Differ -join ', ').")
    }
}


function Set-XmipVerifiedCommit {
    <#
        .SYNOPSIS
            Records in the landing's state that a repository committed what
            was verified: its new head, with nothing left to commit.

        .PARAMETER At
            The repository that committed.

        .PARAMETER Verified
            The estate's state as the landing read it.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Sets a key of the landing''s state in memory; changes no system state')]
    param(
        [Parameter(Mandatory)]
        [string] $At,

        [Parameter(Mandatory)]
        [hashtable] $Verified
    )

    [string] $key = Resolve-XmipEstatePath -RepositoryRoot $At -Module '.'
    [string] $head = (@(Invoke-XmipGit -At $At -Arguments @('rev-parse', 'HEAD')) -join '').Trim()

    $Verified[$key] = [pscustomobject] @{
        Module = $Verified[$key].Module; Head = $head; Change = [string[]] @()
    }
}


function Compare-XmipEstateState {
    <#
        .SYNOPSIS
            Every repository whose state differs between two readings, with
            what differs: its head, or each path staged one way and not the
            other. Nothing where the two are the same.

        .PARAMETER Before
            The state read first (Get-XmipEstateState).

        .PARAMETER After
            The state read since.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Before,

        [Parameter(Mandatory)]
        [hashtable] $After
    )

    [string[]] $every = @(@($Before.Keys) + @($After.Keys) | Sort-Object -Unique)

    foreach ($at in $every) {
        [object] $was = $Before[$at]
        [object] $now = $After[$at]
        [object] $either = $was ?? $now
        [string[]] $differ = @()

        if ($null -eq $was -or $null -eq $now) {
            $differ = @('the repository itself')
        }
        elseif ($was.Head -ne $now.Head) {
            $differ = @("its head, $($was.Head), now $($now.Head)")
        }
        else {
            [HashSet[string]] $first = [HashSet[string]]::new([string[]] @($was.Change))
            [HashSet[string]] $second = [HashSet[string]]::new([string[]] @($now.Change))
            $first.SymmetricExceptWith($second)
            $differ = @(
                Get-XmipChangePath -Line @($first) | ForEach-Object -Process { $_.Path } |
                    Sort-Object -Unique
            )
        }

        if ($differ.Count -gt 0) {
            [pscustomobject] @{ Module = $either.Module; At = $at; Differ = $differ }
        }
    }
}
