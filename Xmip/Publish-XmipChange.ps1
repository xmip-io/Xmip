<#
.SYNOPSIS
    What the estate's repositories need instead of `git status` and `git push`.

.DESCRIPTION
    Three commands, named and parameterised to read like the git underneath
    them.

        Get-XmipStatus                  git status, across the estate
        Publish-XmipChange -m '...'     git add, commit and push, in dependency
                                        order, having tested first
        Publish-XmipPin                 move the superproject's gitlinks

    This file holds the second; since 2026-09-22 the parts it is made of are
    files of their own, each named for what it defines — Get-XmipStatus,
    Get-XmipDeclaredModule (what lands, in what order), Get-XmipLandingPlan
    (what a landing commits and pushes, and every refusal),
    Get-XmipEstateState (what each repository would commit), Get-XmipPinMove
    (where each gitlink moves), Test-XmipChangeTree (verifying the tree:
    Test-XmipRustChange, Test-XmipDotnetChange and the root's test/, side by
    side), Submit-XmipModule (landing one) and Publish-XmipPin.

    `xmip-git` and `xgit` are aliases for the second; the foot of this file
    says why.

    Neither asks the caller to know anything git would not have asked. The
    dependency order is read out of the manifests, because it is already written
    there and making a person supply it is how the estate grows gray hairs.

    Color is decoration, never the message. Every line that reports an outcome
    says it in words first — OK, FAILED, REFUSED, NOTE — because a reader who
    does not separate red from green is otherwise reading an unlabeled result,
    and so is anyone piping this to a file. -ForegroundColor stays as a second
    channel for those it helps.

    Style: doc/governance/powershell-style.md
#>


function Publish-XmipChange {
    <#
        .SYNOPSIS
            `git add`, `commit` and `push` across every changed module, in
            dependency order, having tested first.

        .DESCRIPTION
            **Order is read, not asked for.** Every manifest already declares
            its dependencies, so the order modules land in, dependencies first,
            comes from there.

            **The whole tree verifies before anything lands.** The estate is one
            Cargo workspace whose crates depend on each other by path, each its
            working tree (ADR-0016, amendment 2026-11-20; ADR-0005, amendment
            2026-11-28), so every
            module verifies against its siblings as they are on disk, pushed or
            not. Test-XmipChangeTree runs its parts side by side, Rust
            (Test-XmipRustChange), .NET (Test-XmipDotnetChange), the root's
            test/ and Format, every landing repository's files as Format
            Document lays them out (Format-XmipSource; ADR-0021, amendment
            2026-12-09), then the timing programs alone; the first failure stops the
            run with nothing pushed, and only then is each module landed,
            dependencies first, the root last.

            **What is committed is what was verified** (ADR-0060, amendment
            2026-12-06). What every repository would commit is read before the
            verification and again after it, and a change made meanwhile,
            build output among it, is refused in words with nothing landed;
            each commit then stages exactly what was read
            (Get-XmipEstateState). A clean module with commits origin lacks is
            verified with the rest and pushed only from main. Every refusal
            that can come first comes before the verification
            (Get-XmipLandingPlan); one after it fails the run.

            **Build output is refused rather than committed.** On 2026-08-27 a
            hand-run loop pushed 105 files of `target/` to xmip-core: it checked
            whether a module was dirty and never what was dirty. On 2026-11-19
            a landing committed 483 files of .NET build output below a
            module's root, which the check did not see. Every repository is
            asked, file by file, before anything is verified and again after;
            a deletion lands, as build output leaves (Test-XmipBuildOutput).

            **A pin moves forward, to what origin has** (ADR-0016, amendment
            2026-12-06). A gitlink moves only to a commit that descends from
            the one pinned, unless -Rewind names its module, and only to a
            commit on its origin's main; every push carries
            push.recurseSubmodules=check (Get-XmipPinMove, Push-XmipMain).

            **Generated documents first.** The estate map, the decision index
            and, where the landing verifies, the workspace's Cargo.lock at the
            latest releases (`cargo update`) are regenerated before anything
            is read or verified, so every check holds them as landed and the
            pin commits them with it (ADR-0016, amendment 2026-12-02).

            **Progress as it goes.** Before its parts it says how long the last
            landing's parts and timing programs took, such as `Rust, .NET,
            Pester, Format side by side, then the timing programs alone; about 14
            minutes left, as the last landing took`, and each minute while they
            run, which are still running. The durations are kept on this
            machine in .local-work/verify-time.json.

            Redirect to capture, per the style document:

                Publish-XmipChange -m 'what changed' *>&1 |
                    Tee-Object -FilePath D:\Repos\land.log

        .PARAMETER Message
            The commit message. Positional and aliased `-m`, like git. Short and
            precise — the reasoning belongs in the decision record.

        .PARAMETER All
            Include modules with no tests of their own. Without it, a module
            that cannot be verified here is reported and left alone.

        .PARAMETER NoVerify
            Land without testing, like `git commit --no-verify`. For a change no
            compiler can check.

        .PARAMETER Pin
            Move the superproject's gitlinks and push, and do nothing else:
            only gitlinks are staged, nothing is regenerated, no module is
            pushed, and a gitlink is moved only to a commit its origin has.

            The repair path. A run that stopped halfway leaves modules on origin
            and the superproject still pointing at where they were, which reads
            as a dirty working tree that `git add` cannot explain. This is
            `git submodule update` in the other direction. A module committed
            and not pushed is landed with -m, which verifies it first.

            There is deliberately no `-Commit` without `-Push`. A module that
            is committed and not pushed is a pin no other clone of the estate
            can check out, the root's CI among them, which checks out every
            submodule at its pin; a module builds only inside the estate
            (ADR-0016, amendment 2026-11-27) — so it fails for a reason that
            is not in the working tree. git can
            separate the two because git has no such rule; here the pair is one
            operation.

        .PARAMETER Rewind
            The modules, by path from the root, whose gitlink may move to a
            commit that does not descend from the one pinned: back, or to
            another line. Every other such move is refused.

        .PARAMETER RepositoryRoot
            The Xmip working tree.

        .EXAMPLE
            Publish-XmipChange -m 'Operate is the fourth purpose' -WhatIf

        .EXAMPLE
            Publish-XmipChange -Message 'Identities are configured per purpose'

        .EXAMPLE
            Publish-XmipChange -m 'Fix a typo in the README' -NoVerify

        .EXAMPLE
            xmip-git -m 'Arrivals and departures'

        .EXAMPLE
            xgit -Pin

        .EXAMPLE
            xgit -Pin -Rewind module/foundation/core
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Low')]
    [OutputType('Xmip.Change')]
    param(
        [Parameter(Position = 0)]
        [Alias('m')]
        [string] $Message = 'Pin the estate',

        [Parameter()]
        [switch] $All,

        [Parameter()]
        [switch] $NoVerify,

        [Parameter()]
        [switch] $Pin,

        [Parameter()]
        [string[]] $Rewind = @(),

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string] $RepositoryRoot = (Get-XmipRepositoryRoot)
    )


    # A landing that failed is audited, whatever failed in it (ADR-0062): a
    # throw ends the call here, is recorded, and goes on to the caller
    # unchanged. A landing that stopped at a module says so below.
    trap {
        Write-XmipAudit -Action 'Publish-XmipChange' -ErrorRecord $_
        break
    }

    # On main before anything is generated or verified.
    Assert-XmipLandable -At $RepositoryRoot

    # The estate map and the decision index first, before the estate is read
    # and before anything is verified, so test/ compares them with the tree
    # being landed and the pin commits them with it. A source change used to
    # fail EstateMap.Test.ps1 on every landing until someone saved the map;
    # four landings did on 2026-10-13. The lock where the landing verifies.
    # -Pin moves gitlinks and nothing else, so it regenerates nothing.
    if (-not $Pin) {
        Update-XmipGeneratedDocument -RepositoryRoot $RepositoryRoot -Lock:(-not $NoVerify)
    }

    # Every refusal that can come before the verification, the repair path's
    # too: a missing module, build output, a gitlink moving back, a branch
    # other than main, a repository behind origin (Get-XmipLandingPlan).
    [hashtable] $planned = @{ RepositoryRoot = $RepositoryRoot; Rewind = $Rewind; Pin = $Pin }
    [pscustomobject] $plan = Get-XmipLandingPlan @planned

    if ($Pin) {
        Publish-XmipPin -RepositoryRoot $RepositoryRoot -Message $Message -Rewind $plan.Rewind

        return
    }

    # A clean module with commits origin lacks lands like a changed one:
    # verified with the rest, then pushed. The platform repository is landed
    # by the pin step rather than as a module, because its commit has to be
    # last: it records where the modules ended up.
    [string[]] $changed = @($plan.Changed)
    [string[]] $landing = @($changed + @($plan.Unpushed))

    if ($landing.Count -eq 0 -and -not $plan.Platform) {
        Write-Host -Object 'Nothing to land.' -ForegroundColor DarkGray
        return
    }

    [string[]] $consumers = @()
    [object[]] $hosted = @()
    [string[]] $groups = @()
    [string[]] $ordered = @()

    if ($landing.Count -eq 0) {
        # The same verification as any landing, with no module in it: the root
        # crate built and tested, and test/ against the runtime built from the
        # working tree, never a stale one.
        Write-Host -Object 'Only the platform repository has changes.' -ForegroundColor Cyan
    }
    else {
        # What changed lands; what consumes it, unchanged, is compiled and
        # linted against it so a broken API shows before anything is pushed. A
        # module whose change is comments and prose alone cannot break a
        # consumer, so its consumers are not checked for it (Test-XmipCodeChange).
        [string[]] $coded = @(
            $landing | Where-Object {
                Test-XmipCodeChange -RepositoryRoot $RepositoryRoot -Module $_
            }
        )
        # Test all crates in a changed repository. Only Git owners may land.
        $hosted = @(Get-XmipHostedCrate -RepositoryRoot $RepositoryRoot |
                Where-Object { $_.Owner -in $landing })
        $coded += @($hosted | Where-Object { $_.Owner -in $coded } | ForEach-Object { $_.Path })
        # A group owns Git history only. Its peers are the build targets.
        $groups = @($hosted | Where-Object Peer | ForEach-Object { $_.Owner } | Sort-Object -Unique)
        $build = @($landing | Where-Object { $_ -notin $groups }) +
        @($hosted | ForEach-Object { $_.Path })
        $consumers = @(
            Get-XmipModuleConsumer -RepositoryRoot $RepositoryRoot -Module $coded |
                Where-Object { $build -notcontains $_ }
        )
        $ordered = @(
            Get-XmipModuleOrder -RepositoryRoot $RepositoryRoot -Module (
                $build + $consumers)
        )

        Write-Host -ForegroundColor Cyan -Object (
            "Landing $($landing.Count) module(s), dependencies first:")
        $ordered | Where-Object { $_ -in $landing } | ForEach-Object {
            Write-Host -Object "  $_"
        }
        [string] $against = "Checking $($consumers.Count) unchanged consumer(s) against them."
        Write-Host -Object $against -ForegroundColor Cyan
    }

    # The dependency tree is verified whole, then landed whole (the owner,
    # 2026-10-05: *Do dependency tree build and stop when a leaf fails*).
    [hashtable] $tree = @{
        RepositoryRoot = $RepositoryRoot
        Ordered        = $ordered
        Consumer       = $consumers
        Platform       = $plan.Platform
        All            = $All
        NoVerify       = $NoVerify
        Message        = $Message
    }
    [pscustomobject] $checked = Test-XmipChangeTree @tree
    [string[]] $skipped = @($checked.Skipped)
    [string[]] $verified = @($checked.Verified)

    if ($checked.Failed) {
        # An error the command goes on after, to return what it did: through
        # $PSCmdlet, so $? is false, and under 'Continue' unless the caller
        # asked -ErrorAction Stop (powershell-style.md 5a).
        $ErrorActionPreference = 'Continue'
        $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                [System.InvalidOperationException]::new($checked.Stopped), 'XmipLandingStopped',
                [System.Management.Automation.ErrorCategory]::InvalidResult, $checked.Failed))

        return [PSCustomObject]@{
            PSTypeName = 'Xmip.Change'
            Landed     = @()
            Skipped    = $skipped
            Platform   = $false
            Verified   = $false
        }
    }

    # Verified, and nothing pushed yet: a new module, build output or a change
    # made while the tree verified, or a pin origin would lack, is refused
    # here, and the refusal fails the run (Assert-XmipLandingVerified). Until
    # 2026-12-06 a new module's refusal returned as a success.
    foreach ($crate in @($hosted)) {
        if ($crate.Path -notin $verified -or $crate.Path -in $skipped) {
            throw "Cannot land $($crate.Owner) without verifying $($crate.Path)"
        }
    }
    # The pin step commits the parent alongside its nested gitlinks.
    # Refuse before pushing anything if its own edits were skipped.
    foreach ($parent in @(Get-XmipNestedParent -RepositoryRoot $RepositoryRoot)) {
        if ($parent -in $changed -and $parent -in $skipped) {
            throw "Cannot pin skipped parent with unverified changes: $parent"
        }
    }

    $verified += $groups
    Assert-XmipLandingVerified -RepositoryRoot $RepositoryRoot -Plan $plan -Verified $verified

    # The whole tree verified: push what is committed and not on origin, then
    # land what changed, dependencies first, without building again.
    [string[]] $unpushed = @($plan.Unpushed | Where-Object { $verified -contains $_ })
    $null = Publish-XmipUnpushed -RepositoryRoot $RepositoryRoot -Module $unpushed

    [hashtable] $submit = @{
        RepositoryRoot = $RepositoryRoot
        Module         = @($verified | Where-Object { $changed -contains $_ })
        Message        = $Message
        Verified       = $plan.State
        Rewind         = $plan.Rewind
    }
    [string[]] $landed = @(Submit-XmipModule @submit) + $unpushed

    # Every repository commits what was verified, and each gitlink moves
    # forward to what origin has.
    [hashtable] $pinning = @{ Rewind = $plan.Rewind; Verified = $plan.State }
    Publish-XmipPin -RepositoryRoot $RepositoryRoot -Message $Message @pinning

    if ($skipped.Count -gt 0) {
        Write-Host -ForegroundColor DarkGray -Object (
            "SKIPPED, unverifiable here: $($skipped -join ', ')")
    }

    Write-XmipAudit -Action 'Publish-XmipChange' -Phase Finished -Property @{
        Landed   = $landed
        Skipped  = $skipped
        Verified = -not $NoVerify
        Subject  = $Message
    }

    return [PSCustomObject]@{
        PSTypeName = 'Xmip.Change'
        Landed     = $landed
        Skipped    = $skipped
        Platform   = $true
        Verified   = -not $NoVerify
    }
}


# The estate talks about `xmip-git`; PowerShell talks about
# `Publish-XmipChange`. An alias is how both are true at
# once: Xmip is not an approved verb, so a *function* by that name warns on
# import and disappears from `Get-Command -Verb`, while an alias is exempt and
# costs nothing.
Set-Alias -Name xmip-git -Value Publish-XmipChange
Set-Alias -Name xgit -Value Publish-XmipChange
