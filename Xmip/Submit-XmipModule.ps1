#requires -PSEdition Core
#requires -Version 7.7.0

<#
.SYNOPSIS
    Committing and pushing one verified module, under the landing's message.

.DESCRIPTION
    Apart from Publish-XmipChange.ps1 since 2026-09-22, when that file had grown
    to 1,586 lines against the 400 the estate allows a file, and the owner asked
    for the estate to be consolidated. The landing is one command made of several
    subjects; each subject is a file.

    Style: doc/governance/powershell-style.md
#>


function Publish-XmipUnpushed {
    <#
        .SYNOPSIS
            Pushes modules that are committed, verified and not on origin.

        .DESCRIPTION
            A module can be committed without being pushed — an interrupted
            run, or an operator who committed by hand. Nothing is uncommitted,
            so the landing loop passes it by, and the pin would have pinned it
            anyway: a superproject commit naming a module commit origin has
            never seen, which a fresh clone cannot check out. It happened on
            2026-09-03, nine modules at once.

            Such a module is landed like a changed one: verified with the
            rest, and pushed only once the whole tree has verified, only from
            main (Assert-XmipLandable -Unpushed refused anything else before
            verifying). Until 2026-12-06 it was pushed unverified, from
            whatever branch it was on, and -Pin pushed it too; -Pin now pins
            only what origin has (the estate code review, 2026-12-06).

            A module that holds modules is pushed after them, since git
            refuses to push a commit that pins a nested commit origin lacks:
            the first landing with the reviewed tool, 2026-12-06, pushed
            archive before its eight nested modules and stopped.

        .PARAMETER RepositoryRoot
            The Xmip working tree.

        .PARAMETER Module
            The module paths to push, relative to the root.
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Module
    )

    # A nested module's path is longer than the path of the module holding it.
    [string[]] $deepestFirst = @($Module | Sort-Object -Property @{
            Expression = { ($_ -split '/').Count }; Descending = $true
        } -Stable)

    foreach ($name in $deepestFirst) {
        [string] $path = Join-Path -Path $RepositoryRoot -ChildPath $name

        Write-Host "   pushing $name, committed and not on origin..." -ForegroundColor DarkGray

        if (-not $PSCmdlet.ShouldProcess($name, 'push')) {
            continue
        }

        # Throws on failure: the estate must not pin a commit origin does not have.
        Switch-XmipMain -At $path
        Push-XmipMain -At $path

        Write-Output $name
    }
}


function Submit-XmipModule {
    <#
        .SYNOPSIS
            Commits and pushes each module, in the order given: its own
            files, exactly as they were verified; its nested modules'
            gitlinks move at the pin, once they have landed.

        .PARAMETER Verified
            What every repository would commit, read before the landing
            verified (Get-XmipEstateState); a commit staging anything else is
            refused.

        .PARAMETER Rewind
            The full paths of the modules whose gitlink may move to a commit
            not descending from its pin.
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Module,

        [Parameter(Mandatory)]
        [string] $Message,

        [Parameter(Mandatory)]
        [hashtable] $Verified,

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Rewind = @()
    )

    foreach ($name in $Module) {
        $path = Join-Path -Path $RepositoryRoot -ChildPath $name

        # Before ShouldProcess, deliberately. Twice — 2026-08-29 and again the
        # next morning — a run froze between cargo's last line and 'staging',
        # and everything in that gap was silent. Xmip's own rule about arrivals
        # applies to its tooling: every gate says it is being asked. If this
        # prints and 'staging' does not, the stall is ShouldProcess, and the
        # operator's console has the prompt the log cannot show.
        Write-Host "   landing $name..." -ForegroundColor DarkGray

        if (-not $PSCmdlet.ShouldProcess($name, 'commit and push')) {
            continue
        }

        Write-Host "   staging $name..." -ForegroundColor DarkGray
        [hashtable] $commit = @{
            At       = $path
            Message  = $Message
            Stage    = 'Files'
            Verified = $Verified
            Rewind   = $Rewind
        }
        [object[]] $staged = @(Submit-XmipRepositoryChange @commit)

        # A host whose own files are clean is dirty only through its nested
        # modules, which land on their own after it, and it is pinned to them
        # at the end. Until 2026-09-22 this committed anyway: git refused,
        # printed its status, and that status went down the pipeline as the
        # names of modules landed, while the refusal itself was never read.
        if ($staged.Count -eq 0) {
            [string] $note = '   nothing of its own to commit; its nested modules land next'
            Write-Host $note -ForegroundColor DarkGray
            continue
        }

        Write-Host "   OK, landed" -ForegroundColor Green
        $name
    }
}


function Submit-XmipRepositoryChange {
    <#
        .SYNOPSIS
            Stages one repository's change, commits it on main and pushes
            main; returns what was staged, each Path with whether it is a
            Gitlink, and does nothing more when that is nothing.

        .DESCRIPTION
            The estate's one commit-and-push: a module when it lands, a
            parent when it pins its nested modules, and the superproject when
            it pins the modules. What is staged, not what is dirty: `git
            status` reports a submodule as modified when the only change is an
            untracked file inside it, which the parent cannot stage.

            Before it commits, what is staged is held to the rules: besides
            gitlinks, exactly what was verified, the repository's head
            included (Assert-XmipStagedVerified), so a file written or edited
            while the landing verified is refused rather than committed (the
            estate code review, 2026-12-06); and every staged gitlink moves
            forward, to a commit its origin has (Assert-XmipStagedPin). It
            commits on main (Switch-XmipMain) and pushes only main.

            The subject is the caller's message, or "Pin N module(s)" when
            there is none (Resolve-XmipCommitSubject). Each step throws on
            its own, the commit as much as the push: until 2026-09-23 only
            the push was checked, and a failed commit followed by a push with
            nothing new reported the parent pinned. A failed push leaves
            everything before it on origin, so fixing it and running again is
            safe.

            Each step is announced before it runs, not after: the first trace
            of a stalled landing put one line before the push and learned
            nothing, because the stall was in `git add -A`, which walks the
            whole working tree and stats every file under an ignored target/.

        .PARAMETER At
            The repository's working tree.

        .PARAMETER Message
            The commit's subject; empty for a pin outside a landing.

        .PARAMETER Saying
            Said once something is staged, before the commit: what this
            commit is, for the operator.

        .PARAMETER Stage
            What is staged: All, everything (`git add -A`); Files, everything
            but the gitlinks of the modules it mounts; Gitlink, the gitlinks
            -Path names alone, and the commit takes them alone.

        .PARAMETER Path
            With -Stage Gitlink, the gitlinks' paths in this repository.

        .PARAMETER Verified
            What every repository would commit, read before the landing
            verified (Get-XmipEstateState); after the commit, this
            repository's entry is its new head with nothing to commit.

        .PARAMETER Rewind
            The full paths of the modules whose gitlink may move to a commit
            not descending from its pin.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory = $true)]
        [string] $At,

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string] $Message = '',

        [Parameter(Mandatory = $false)]
        [string] $Saying = '',

        [Parameter(Mandatory = $false)]
        [ValidateSet('All', 'Files', 'Gitlink')]
        [string] $Stage = 'All',

        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [string[]] $Path = @(),

        [Parameter(Mandatory = $false)]
        [hashtable] $Verified = $null,

        [Parameter(Mandatory = $false)]
        [AllowEmptyCollection()]
        [string[]] $Rewind = @()
    )

    [string[]] $only = @(Add-XmipStagedChange -At $At -Stage $Stage -Path $Path)

    if ($Stage -eq 'Gitlink' -and $only.Count -eq 0) {
        return
    }

    if ($null -ne $Verified) {
        Assert-XmipStagedVerified -At $At -Verified $Verified
    }

    Assert-XmipStagedPin -At $At -Rewind $Rewind -Path $only

    [string[]] $asked = @('diff', '--cached', '--name-only', '--') + $only
    [string[]] $gitlink = @(Get-XmipStagedGitlink -At $At -Path $only | ForEach-Object { $_.Path })
    [object[]] $staged = @(
        Invoke-XmipGit -At $At -Arguments $asked |
            ForEach-Object { [pscustomobject] @{ Path = $_; Gitlink = $gitlink -contains $_ } }
    )

    if ($staged.Count -eq 0) {
        return
    }

    [string] $subject = Resolve-XmipCommitSubject -Staged $staged -Message $Message

    if ($Saying -ne '') {
        Write-Host $Saying -ForegroundColor DarkGray
    }

    Switch-XmipMain -At $At

    Write-Host '   committing...' -ForegroundColor DarkGray
    [string[]] $commit = @('commit', '-m', $subject, '--quiet')

    if ($only.Count -gt 0) {
        $commit += @('--only', '--') + $only
    }

    Invoke-XmipGit -At $At -Arguments $commit | Out-Null

    if ($null -ne $Verified) {
        Set-XmipVerifiedCommit -At $At -Verified $Verified
    }

    Write-Host '   pushing to origin...' -ForegroundColor DarkGray
    Push-XmipMain -At $At

    return $staged
}


function Add-XmipStagedChange {
    <#
        .SYNOPSIS
            Stages a repository's change as Submit-XmipRepositoryChange's
            -Stage says, and returns the paths a commit is limited to: the
            gitlinks for -Stage Gitlink, nothing otherwise.

        .PARAMETER At
            The repository's working tree.

        .PARAMETER Stage
            All, Files or Gitlink (Submit-XmipRepositoryChange).

        .PARAMETER Path
            With Gitlink, the gitlinks' paths.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory = $true)]
        [string] $At,

        [Parameter(Mandatory = $true)]
        [string] $Stage,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]] $Path
    )

    if ($Stage -eq 'Gitlink') {
        if ($Path.Count -gt 0) {
            Invoke-XmipGit -At $At -Arguments (@('add', '--') + $Path) | Out-Null
        }

        return [string[]] $Path
    }

    [string[]] $asked = @('add', '-A')

    if ($Stage -eq 'Files') {
        # Its nested modules land after it, and their gitlinks move at the pin.
        $asked += @('--', '.') + @(
            Get-XmipSubmodule -Root $At | ForEach-Object { ":(exclude)$($_.Path)" }
        )
    }

    Invoke-XmipGit -At $At -Arguments $asked | Out-Null

    return [string[]] @()
}


function Resolve-XmipCommitSubject {
    <#
        .SYNOPSIS
            The subject line for a superproject commit, from what is staged.

        .DESCRIPTION
            **The caller's message wins whenever there is one.** A land carries
            one message and it belongs on both commits it produces — the module's
            and the superproject's — so the estate's own `git log` reads what
            changed rather than "Pin 1 module".

            The owner's call, 2026-09-05: a superproject log full of "Pin 1
            module" is not correct. The earlier rule (2026-08-29) used the
            message only when the commit also changed a platform-repository file,
            on the reasoning that a pure gitlink move records no author intent.
            But the intent is the message the person typed at the land, and the
            module already committed it — the superproject should say the same
            thing, not a generic count.

            "Pin N module" remains the fallback for a pin with no message at all,
            which is how `Publish-XmipPin` is called outside a land; N counts
            the staged gitlinks, wherever their modules are mounted.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [object[]] $Staged,

        [Parameter()]
        [string] $Message
    )

    if ($Message) {
        return $Message
    }

    $pins = @($Staged | Where-Object { $_.Gitlink })
    $noun = if ($pins.Count -eq 1) { 'module' } else { 'modules' }

    return "Pin $($pins.Count) $noun"
}
