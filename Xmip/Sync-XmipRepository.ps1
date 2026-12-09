<#
.SYNOPSIS
    Cloning, pulling, branching and pushing the repositories the manifest
    declares, and distributing the estate's files into them.

.DESCRIPTION
    The paths default per call rather than at load: the repository is found by
    looking for architecture.toml, and the module may be loaded from outside it.

    Style: doc/governance/powershell-style.md
#>

<#
    .SYNOPSIS
    Whether a file is untouched scaffolding from the repository template.

    .DESCRIPTION
    The template's src/lib.rs says, in as many words, to replace it once the
    repository's responsibility is accepted. A file saying that is not content
    and must not stop a distribution.

    Deliberately narrow. It matches the template's own sentence rather than
    guessing from length or emptiness, so a real file can never be mistaken for
    a stub and overwritten.
#>
function Test-XmipTemplateStub {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return $false
    }

    [string] $text = Get-Content -LiteralPath $Path -Raw

    return $text -match 'Replace this template documentation'
}

function Sync-XmipRepository {
    <#
        .SYNOPSIS
            Clones, pulls, reports on, branches or pushes every repository the
            manifest declares, beside this one; or distributes the estate's files.

        .DESCRIPTION
            -Clone, the default, clones what is not there and passes by what is;
            -Pull fetches, prunes and fast-forwards; -Status says each one's
            branch, state and place against its upstream; -Branch lists the
            branches, and with -Create makes one at HEAD; -Push pushes the named
            branch to origin. A repository that will not clone or pull is said,
            and never stops the rest. Every change asks ShouldProcess.

        .PARAMETER Push
            The branch to push to origin from every repository that has it.

        .EXAMPLE
            Sync-XmipRepository -Status
    #>
    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Clone')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '',
        Justification = 'Clone, Pull, Status, Branch, Distribute: each names its parameter set.')]
    [OutputType([pscustomobject])]
    param(
        [Parameter(ParameterSetName = 'Clone')]
        [switch] $Clone,

        [Parameter(Mandatory, ParameterSetName = 'Pull')]
        [switch] $Pull,

        [Parameter(Mandatory, ParameterSetName = 'Status')]
        [switch] $Status,

        [Parameter(Mandatory, ParameterSetName = 'Branch')]
        [Parameter(Mandatory, ParameterSetName = 'BranchCreate')]
        [switch] $Branch,

        [Parameter(Mandatory, ParameterSetName = 'BranchCreate')]
        [ValidateNotNullOrEmpty()]
        [string] $Create,

        [Parameter(Mandatory, ParameterSetName = 'Push')]
        [ValidateNotNullOrEmpty()]
        [string] $Push,

        # Executes doc/planning/allocation.toml: puts every document and every
        # source file in the repository that owns it. Local only. It stages and
        # commits in each working copy and pushes nothing, so the whole estate
        # can be read before any of it leaves the machine.
        [Parameter(Mandatory, ParameterSetName = 'Distribute')]
        [switch] $Distribute,

        [Parameter(ParameterSetName = 'Distribute')]
        [string] $AllocationPath = (
            Join-Path -Path (Get-XmipRepositoryRoot) -ChildPath 'doc/planning/allocation.toml'
        ),

        [Parameter(ParameterSetName = 'Distribute')]
        [string] $SourcePath = ((Get-XmipRepositoryRoot)),

        [string] $ManifestPath = (Get-XmipEstateLayout).Manifest,
        # Beside the script's repository, not inside it. The natural place to run
        # this from is the repository that holds it, and cloning thirty siblings
        # into your own working tree is not what anyone means by -Clone.
        [string] $DestinationPath = (
            Join-Path -Path (
                Split-Path -Parent (Get-XmipRepositoryRoot)) -ChildPath 'xmip-repositories'
        ),

        [ValidateSet('Https', 'Ssh')]
        [string] $Transport = 'Https',

        [switch] $ModulesOnly,

        [switch] $PassThru
    )

    # Get-XmipPropertyValue is the module's, from Xmip.psm1 — this script is dot-sourced
    # into that scope, so the local copy that used to shadow it was pure redundancy
    # (removed 2026-09-06).

    if (-not (Get-Command -Name git -ErrorAction Ignore)) {
        throw [System.InvalidOperationException]::new("Required command 'git' was not found.")
    }

    if (-not (Test-Path -LiteralPath $ManifestPath -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new(
            "Manifest not found: $ManifestPath", $ManifestPath)
    }

    if ($PSCmdlet.ParameterSetName -eq 'Distribute') {
        [hashtable] $distribution = @{
            Allocation  = $AllocationPath
            Source      = $SourcePath
            Destination = [IO.Path]::GetFullPath($DestinationPath)
        }

        $distributed = Invoke-XmipDistribution @distribution
        if ($PassThru) { $distributed }
        return
    }

    $manifest = Get-XmipManifest -Path $ManifestPath
    [string] $owner = [string](Get-XmipPropertyValue -Object $manifest -Name 'owner')
    if (-not $owner) { throw [System.IO.InvalidDataException]::new('Manifest owner is missing.') }

    [string[]] $repositoryNames = @(
        Get-XmipRepositoryName -Manifest $manifest -ModulesOnly:$ModulesOnly)
    if ($repositoryNames.Count -eq 0) {
        throw [System.IO.InvalidDataException]::new('Manifest contains no repositories.')
    }

    # The set is the operation: Clone where none was named, by the default.
    [string] $operation = $PSCmdlet.ParameterSetName

    [string] $resolvedDestination = [IO.Path]::GetFullPath($DestinationPath)
    if ($operation -eq 'Clone' -and -not (Test-Path -LiteralPath $resolvedDestination)) {
        if ($PSCmdlet.ShouldProcess($resolvedDestination, 'Create destination directory')) {
            $null = New-Item -ItemType Directory -Path $resolvedDestination -Force
        }
    }
    elseif ($operation -ne 'Clone' -and
        -not (Test-Path -LiteralPath $resolvedDestination -PathType Container)) {
        throw [System.IO.DirectoryNotFoundException]::new(
            "Destination directory does not exist: $resolvedDestination")
    }

    # The loop's own output: one record per repository, all else said on the host.
    [object[]] $results = foreach ($repositoryName in $repositoryNames) {
        [string] $repositoryPath = Join-Path -Path $resolvedDestination -ChildPath $repositoryName
        [string] $gitDirectory = Join-Path -Path $repositoryPath -ChildPath '.git'
        [string] $cloneUrl = ($Transport -eq 'Ssh') ? "git@github.com:$owner/$repositoryName.git" :
        "https://github.com/$owner/$repositoryName.git"

        $statusValue = $null
        $branches = @()
        $branchName = $null
        $repositoryStatus = $null

        if ($operation -eq 'Clone') {
            if (Test-Path -LiteralPath $repositoryPath) {
                if (-not (Test-Path -LiteralPath $gitDirectory -PathType Container)) {
                    throw [System.InvalidOperationException]::new(
                        "Destination path exists but is not a Git repository: $repositoryPath")
                }

                Write-Host -Object "EXISTS: $repositoryName"
                $statusValue = 'existing'
            }
            elseif ($PSCmdlet.ShouldProcess($repositoryPath, "Clone $cloneUrl")) {
                try {
                    Invoke-XmipGit -Arguments @('clone', $cloneUrl, $repositoryPath) | Out-Host
                    Write-Host -Object "CLONED: $repositoryName"
                    $statusValue = 'cloned'
                }
                catch {
                    # A declared repository that has not been created yet is the
                    # normal state of this manifest, not a failure. Most of what
                    # is declared carries maturity "reserved", so one absent
                    # repository must not stop the rest of the clone.
                    if (Test-Path -LiteralPath $repositoryPath) {
                        [hashtable] $partial = @{
                            LiteralPath = $repositoryPath
                            Recurse     = $true
                            Force       = $true
                            ErrorAction = 'Ignore'
                        }

                        Remove-Item @partial
                    }
                    Write-Warning -Message "ABSENT: $repositoryName"
                    $statusValue = 'absent'
                }
            }
            else { $statusValue = 'skipped' }
        }
        elseif (-not (Test-Path -LiteralPath $repositoryPath)) {
            Write-Warning -Message "MISSING: $repositoryName"
            $statusValue = 'missing'
        }
        elseif (-not (Test-Path -LiteralPath $gitDirectory -PathType Container)) {
            throw [System.InvalidOperationException]::new(
                "Destination path exists but is not a Git repository: $repositoryPath")
        }
        elseif ($operation -eq 'Status') {
            $repositoryStatus = Get-XmipRepositoryStatus -At $repositoryPath
            $branchName = $repositoryStatus.Branch
            # No type constraint on $statusValue: it is reset to $null at the
            # top of each iteration, and constraining it to [string] would turn
            # that reset into '' for every later repository.
            $statusValue = ($repositoryStatus.Clean) ? 'clean' : 'dirty'
            [string] $position = ($repositoryStatus.HasUpstream) ?
            ('ahead {0}, behind {1}' -f $repositoryStatus.AheadBy, $repositoryStatus.BehindBy) :
            'no upstream'
            [string] $head = ($repositoryStatus.Detached) ? "detached $branchName" : $branchName
            [string] $counts = 'changed {0}; untracked {1}' -f
            $repositoryStatus.Changed, $repositoryStatus.Untracked

            Write-Host -Object "STATUS: $repositoryName [$head] $statusValue; $position; $counts"
        }
        elseif ($operation -eq 'Pull') {
            if ($PSCmdlet.ShouldProcess($repositoryPath, 'Fetch, prune and fast-forward')) {
                [string[]] $fetch = @('fetch', '--all', '--prune')
                Invoke-XmipGit -At $repositoryPath -Arguments $fetch | Out-Host
                try {
                    Invoke-XmipGit -At $repositoryPath -Arguments @('pull', '--ff-only') | Out-Host
                    Write-Host -Object "PULLED: $repositoryName"
                    $statusValue = 'pulled'
                }
                catch {
                    # A fast-forward that will not fast-forward is a fact about
                    # one repository, not a reason to stop visiting the rest.
                    Write-Warning -Message "PULL FAILED: $repositoryName"
                    $statusValue = 'failed'
                }
            }
            else { $statusValue = 'skipped' }
        }
        elseif ($operation -eq 'Branch') {
            [string[]] $listBranches = @('branch', '--all', '--no-color')
            $branches = @(Invoke-XmipGit -At $repositoryPath -Arguments $listBranches)
            Write-Host -Object "BRANCHES: $repositoryName"
            $branches | ForEach-Object { Write-Host -Object "  $_" }
            $statusValue = 'listed'
        }
        elseif ($operation -eq 'BranchCreate') {
            $branchName = $Create
            [string[]] $verifyCreate = @('show-ref', '--verify', '--quiet', "refs/heads/$Create")

            if (Invoke-XmipGit -At $repositoryPath -Arguments $verifyCreate -Test) {
                Write-Host -Object "BRANCH EXISTS: $repositoryName/$Create"
                $statusValue = 'branch-existing'
            }
            elseif ($PSCmdlet.ShouldProcess($repositoryPath,
                    "Create local branch '$Create' at HEAD")) {
                Invoke-XmipGit -At $repositoryPath -Arguments @('branch', $Create) | Out-Host
                Write-Host -Object "BRANCH CREATED: $repositoryName/$Create"
                $statusValue = 'branch-created'
            }
            else { $statusValue = 'skipped' }
        }
        else {
            $branchName = $Push
            [string[]] $verifyPush = @('show-ref', '--verify', '--quiet', "refs/heads/$Push")

            if (-not (Invoke-XmipGit -At $repositoryPath -Arguments $verifyPush -Test)) {
                Write-Warning -Message "BRANCH MISSING: $repositoryName/$Push"
                $statusValue = 'branch-missing'
            }
            elseif ($PSCmdlet.ShouldProcess($repositoryPath, "Push branch '$Push' to origin")) {
                Invoke-XmipGit -At $repositoryPath -Arguments @('push', 'origin', $Push) | Out-Host
                Write-Host -Object "PUSHED: $repositoryName/$Push"
                $statusValue = 'pushed'
            }
            else { $statusValue = 'skipped' }
        }

        [pscustomobject]@{
            repository  = $repositoryName
            path        = $repositoryPath
            url         = $cloneUrl
            operation   = $operation.ToLowerInvariant()
            branch      = $branchName
            branches    = $branches
            status      = $statusValue
            clean       = ${repositoryStatus}?.Clean
            detached    = ${repositoryStatus}?.Detached
            changed     = ${repositoryStatus}?.Changed
            untracked   = ${repositoryStatus}?.Untracked
            hasUpstream = ${repositoryStatus}?.HasUpstream
            ahead       = ${repositoryStatus}?.AheadBy
            behind      = ${repositoryStatus}?.BehindBy
        }
    }

    $summary = [pscustomobject]@{
        operation       = $operation.ToLowerInvariant()
        owner           = $owner
        manifestPath    = [IO.Path]::GetFullPath($ManifestPath)
        destinationPath = $resolvedDestination
        transport       = $Transport
        branch          = switch ($operation) {
            'Push' { $Push }
            'BranchCreate' { $Create }
            default { $null }
        }
        repositoryCount = $repositoryNames.Count
        clean           = @($results | Where-Object status -EQ 'clean').Count
        dirty           = @($results | Where-Object status -EQ 'dirty').Count
        detached        = @($results | Where-Object detached -EQ $true).Count
        withoutUpstream = @(
            $results | Where-Object { $_.operation -eq 'status' -and $_.hasUpstream -eq $false }
        ).Count
        ahead           = @(
            $results | Where-Object { $_.operation -eq 'status' -and $_.ahead -gt 0 }
        ).Count
        behind          = @(
            $results | Where-Object { $_.operation -eq 'status' -and $_.behind -gt 0 }
        ).Count
        cloned          = @($results | Where-Object status -EQ 'cloned').Count
        pulled          = @($results | Where-Object status -EQ 'pulled').Count
        listed          = @($results | Where-Object status -EQ 'listed').Count
        branchCreated   = @($results | Where-Object status -EQ 'branch-created').Count
        branchExisting  = @($results | Where-Object status -EQ 'branch-existing').Count
        pushed          = @($results | Where-Object status -EQ 'pushed').Count
        existing        = @($results | Where-Object status -EQ 'existing').Count
        missing         = @($results | Where-Object status -EQ 'missing').Count
        branchMissing   = @($results | Where-Object status -EQ 'branch-missing').Count
        skipped         = @($results | Where-Object status -EQ 'skipped').Count
        repositories    = @($results)
    }

    if ($operation -eq 'Status') {
        # One counter per line. A single 285-character interpolation is not a
        # summary, it is a wall that nobody reads to the end of.
        [string[]] $parts = @(
            "Total: $($summary.repositoryCount)"
            "Clean: $($summary.clean)"
            "Dirty: $($summary.dirty)"
            "Detached: $($summary.detached)"
            "Ahead: $($summary.ahead)"
            "Behind: $($summary.behind)"
            "No upstream: $($summary.withoutUpstream)"
            "Missing: $($summary.missing)"
        )

        Write-Host -Object "Status completed. $($parts -join '; ')"
    }
    else {
        [string[]] $parts = @(
            "Total: $($summary.repositoryCount)"
            "Cloned: $($summary.cloned)"
            "Pulled: $($summary.pulled)"
            "Listed: $($summary.listed)"
            "Branch created: $($summary.branchCreated)"
            "Branch existing: $($summary.branchExisting)"
            "Pushed: $($summary.pushed)"
            "Existing: $($summary.existing)"
            "Missing: $($summary.missing)"
            "Branch missing: $($summary.branchMissing)"
            "Skipped: $($summary.skipped)"
        )

        Write-Host -Object "$operation completed. $($parts -join '; ')"
    }

    if ($PassThru) { $summary }
}
