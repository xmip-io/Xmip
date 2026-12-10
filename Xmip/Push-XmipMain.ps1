<#
.SYNOPSIS
    What a landing lands on, and the one push that lands it: main, and a
    push that is checked to have reached origin's main.

.DESCRIPTION
    A commit made on another branch is not landed by pushing main, and git
    says "up to date" when the local main already is: a landing has to know
    which branch it commits on and see origin's main move to its commit.

    Only main is ever pushed (the estate code review, 2026-12-06): a module
    on a branch of its own, clean and ahead of origin, had its branch pushed
    to origin's main, and a detached head was put on main with
    `checkout -B main` over a local main holding commits nowhere else.

    Style: doc/governance/powershell-style.md
#>


# The branch every repository of the estate lands on.
[string] $script:XmipMainBranch = 'main'


function Assert-XmipLandable {
    <#
        .SYNOPSIS
            Refuses a repository a landing would commit or push in, before
            anything is verified: on a branch other than main; detached
            where putting main at its head would drop commits of main that
            are nowhere else; or, with -Unpushed, holding commits not on
            origin that are not on its main.

        .PARAMETER At
            The repository's working tree.

        .PARAMETER Unpushed
            The repository is clean and ahead of origin: what it holds is
            pushed as it is, so it must be on main, or on a detached head at
            main's own commit.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $At,

        [Parameter()]
        [switch] $Unpushed
    )

    [string] $branch = Get-XmipCurrentBranch -At $At

    if ($branch -ne '' -and $branch -ne $script:XmipMainBranch) {
        throw [System.InvalidOperationException]::new(
            "REFUSED: $At is on the branch $branch, and a landing commits and pushes " +
            "$script:XmipMainBranch. Switch it to $script:XmipMainBranch, or merge the " +
            'branch first; nothing was verified or landed.')
    }

    if ($branch -ne '') {
        return
    }

    Assert-XmipMainKept -At $At

    if (-not $Unpushed) {
        return
    }

    [string] $head = (@(Invoke-XmipGit -At $At -Arguments @('rev-parse', 'HEAD')) -join '').Trim()

    if ((Get-XmipMainCommit -At $At) -ne $head) {
        throw [System.InvalidOperationException]::new(
            "REFUSED: $At holds commits not on origin on a detached head, " +
            "$($head.Substring(0, 7)), and they are not on its $($script:XmipMainBranch): only " +
            "$script:XmipMainBranch is pushed. If they belong there, git -C $At checkout -B " +
            "$script:XmipMainBranch; nothing was verified or landed.")
    }
}


function Get-XmipCurrentBranch {
    <#
        .SYNOPSIS
            The branch HEAD is on; empty for a detached head.

        .PARAMETER At
            The repository's working tree.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $At
    )

    [string[]] $asked = @('symbolic-ref', '--quiet', '--short', 'HEAD')

    if (-not (Invoke-XmipGit -At $At -Arguments $asked -Test)) {
        return ''
    }

    return (@(Invoke-XmipGit -At $At -Arguments $asked) -join '').Trim()
}


function Get-XmipMainCommit {
    <#
        .SYNOPSIS
            The commit the local main names; empty where there is no local
            main.

        .PARAMETER At
            The repository's working tree.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $At
    )

    [string[]] $asked = @('rev-parse', '--verify', '--quiet', "refs/heads/$script:XmipMainBranch")

    if (-not (Invoke-XmipGit -At $At -Arguments $asked -Test)) {
        return ''
    }

    return (@(Invoke-XmipGit -At $At -Arguments $asked) -join '').Trim()
}


function Assert-XmipMainKept {
    <#
        .SYNOPSIS
            Refuses to put main at a detached head when the local main holds
            commits that are neither at the head nor on origin's main: the
            commits `checkout -B main` would drop.

        .PARAMETER At
            The repository's working tree.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $At
    )

    if ((Get-XmipMainCommit -At $At) -eq '') {
        return
    }

    [string[]] $asked = @('rev-list', "refs/heads/$script:XmipMainBranch", '--not', 'HEAD')
    [string] $origin = "refs/remotes/origin/$script:XmipMainBranch"

    if (Invoke-XmipGit -At $At -Arguments @('rev-parse', '--verify', '--quiet', $origin) -Test) {
        $asked += $origin
    }

    [string[]] $lost = @(Invoke-XmipGit -At $At -Arguments $asked)

    if ($lost.Count -gt 0) {
        throw [System.InvalidOperationException]::new(
            "REFUSED: $At is on a detached head, and its local $script:XmipMainBranch " +
            "holds $($lost.Count) commit(s) neither at the head nor on origin, the newest " +
            "$($lost[0].Substring(0, 7)). Putting $script:XmipMainBranch at the head would " +
            'drop them. Push or move them first; nothing was landed.')
    }
}


function Switch-XmipMain {
    <#
        .SYNOPSIS
            Puts a repository on main before a landing commits in it: main
            as it is, or, on a detached head, main put at the head where
            that drops nothing (Assert-XmipMainKept). Another branch is
            refused.

        .DESCRIPTION
            Main is put *here*, at the commit the superproject pinned:
            `checkout main` went to wherever the stale local main pointed —
            behind origin after a `git submodule update` — refused over the
            changed files, left HEAD detached, and the push of that stale main
            failed (2026-09-12, twice). The head's commit, the index and the
            working tree stay as they are.

        .PARAMETER At
            The repository's working tree.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $At
    )

    Assert-XmipLandable -At $At

    if ((Get-XmipCurrentBranch -At $At) -ne '') {
        return
    }

    Write-Host -ForegroundColor Yellow -Object (
        "   NOTE: detached HEAD, putting $script:XmipMainBranch here")
    $null = Invoke-XmipGit -At $At -Arguments @('checkout', '-B', 'main', '--quiet')
}


function Push-XmipMain {
    <#
        .SYNOPSIS
            Pushes main to origin's main, and fails unless origin's main is
            that commit afterwards. Anything but main is refused.

        .DESCRIPTION
            The push carries push.recurseSubmodules=check itself, whatever
            the clone's configuration says, so git refuses a parent whose
            pushed commits pin a module commit no remote of the module has.

        .PARAMETER At
            The repository's working tree.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $At
    )

    [string] $branch = Get-XmipCurrentBranch -At $At

    if ($branch -ne $script:XmipMainBranch) {
        [string] $on = ($branch -eq '') ? 'a detached head' : "the branch $branch"

        throw [System.InvalidOperationException]::new(
            "REFUSED: $At is on $on, and only $script:XmipMainBranch is pushed to " +
            "origin's $script:XmipMainBranch; nothing was pushed.")
    }

    [string] $ref = "refs/heads/$script:XmipMainBranch"
    [string[]] $push = @(
        '-c', 'push.recurseSubmodules=check', 'push', 'origin', "HEAD:$ref", '--quiet'
    )
    $null = Invoke-XmipGit -At $At -Arguments $push

    [string] $local = (@(Invoke-XmipGit -At $At -Arguments @('rev-parse', 'HEAD')) -join '').Trim()
    [string] $said = (@(Invoke-XmipGit -At $At -Arguments @('ls-remote', 'origin', $ref)) -join '')
    [string] $remote = ($said -split '\s+')[0]

    if ($remote -ne $local) {
        throw [System.InvalidOperationException]::new(
            "FAILED: $At pushed, and origin's $script:XmipMainBranch is " +
            "'$remote', not this commit, $local.")
    }
}
