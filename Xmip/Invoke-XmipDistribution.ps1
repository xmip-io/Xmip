<#
.SYNOPSIS
    Git, run once per repository: what each is, where it stands, and handing
    a change to all of them.

.DESCRIPTION
    Nested inside Sync-XmipRepository until 2026-09-22, when that function was
    561 lines and its file 597 against the 400 the estate allows. None of these
    read anything from it, so lifting changed nothing but where they live.

    Style: doc/governance/powershell-style.md
#>

function Get-XmipRepositoryName {
    <#
        The names of the declared repositories, sorted. The manifest is one
        flat list: Expand-XmipEstate has already walked the tree. Role is what
        separates a module from one of its technology implementations, and
        -ModulesOnly stops at the modules, because the implementations are
        mostly declared and not yet created and cloning them is a long walk
        for a lot of ABSENT.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        $Manifest,

        [Parameter()]
        [switch] $ModulesOnly
    )

    $repositories = @(Get-XmipPropertyValue -Object $Manifest -Name 'repositories' -Default @())

    if ($ModulesOnly) {
        $repositories = @($repositories | Where-Object {
                [string] $role = [string](
                    Get-XmipPropertyValue -Object $_ -Name 'repositoryRole'
                )
                $role -ne 'technology-implementation'
            })
    }

    $repositories |
        ForEach-Object { [string](Get-XmipPropertyValue -Object $_ -Name 'name') } |
        Where-Object { $_ } |
        Sort-Object -Unique
}

function Invoke-XmipDistribution {
    <#
        Executes doc/planning/allocation.toml: every [[move]], and every
        [[decision]] that carries a destination, from the source working tree
        into the repository that owns the file. Sync-XmipRepository
        -Distribute.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Allocation,

        [Parameter(Mandatory)]
        [string] $Source,

        [Parameter(Mandatory)]
        [string] $Destination
    )

    if (-not (Test-Path -LiteralPath $Allocation -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new("Allocation map not found: $Allocation",
            $Allocation)
    }
    $map = Read-XmipToml -Path $Allocation

    # A move entry and a decision entry that carries a destination are the
    # same instruction wearing two names. Read both or the eleven answered
    # questions do nothing.
    # Get-TomlValue, not Get-XmipPropertyValue. Read-XmipToml returns an
    # IDictionary, whose keys are not PSObject properties, so
    # Get-XmipPropertyValue returned @() for both sections. Distribute planned
    # nothing and reported "completed" — the same defect that made
    # -IncludeOptional permanently false.
    [object[]] $planned = @(
        foreach ($entry in @(Get-TomlValue -Node $map -Name 'move' -Default @())) {
            [pscustomobject]@{
                From   = [string](Get-TomlValue -Node $entry -Name 'from')
                To     = [string](Get-TomlValue -Node $entry -Name 'to')
                Path   = [string](Get-TomlValue -Node $entry -Name 'path')
                Source = 'move'
            }
        }
        foreach ($entry in @(Get-TomlValue -Node $map -Name 'decision' -Default @())) {
            [string] $to = [string](Get-TomlValue -Node $entry -Name 'to')
            if (-not $to) { continue }
            [pscustomobject]@{
                From   = [string](Get-TomlValue -Node $entry -Name 'path')
                To     = $to
                Path   = [string](Get-TomlValue -Node $entry -Name 'newPath')
                Source = "decision $([string](Get-TomlValue -Node $entry -Name 'question'))"
            }
        }
    )

    # Validate the whole plan before performing any of it. This moves files
    # across repository boundaries and cannot be rolled back, so a bad entry
    # must stop the run at nothing done rather than at eleven done.
    [string[]] $directories = @(
        $planned |
            Where-Object {
                Test-Path -LiteralPath (
                    Join-Path -Path $Source -ChildPath $_.From) -PathType Container
            } |
            ForEach-Object -Process { $_.From }
    )

    if (0 -lt $directories.Count) {
        [string] $detail = $directories -join ', '
        throw [System.IO.InvalidDataException]::new(
            "Distribute moves files, not directories. Name the file: $detail")
    }

    $touched = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)

    # A composed estate keeps its working copies as submodules inside this
    # repository, so a repository name resolves to its mount under module/
    # rather than to a sibling clone. Without this, Distribute writes into
    # ../xmip-repositories and the submodule that owns the file never sees
    # it.
    [hashtable] $mountOf = Get-XmipMountedPath -Root $Source

    # The loop's own output, one answer for each planned move.
    [object[]] $results = @(
        foreach ($item in $planned) {
            $outcome = 'moved'
            $from = Join-Path -Path $Source -ChildPath $item.From
            [string] $mount = [string] $mountOf[$item.To]

            [string] $repository = [string]::IsNullOrEmpty($mount) ?
            (Join-Path -Path $Destination -ChildPath $item.To) :
            (Join-Path -Path $Source -ChildPath $mount)
            [string] $within = $item.Path ? $item.Path : (Split-Path -Path $item.From -Leaf)
            $target = Join-Path -Path $repository -ChildPath $within

            if (-not (Test-Path -LiteralPath $from)) { $outcome = 'source-missing' }
            elseif (-not (Test-Path -LiteralPath $repository -PathType Container)) {
                $outcome = 'repository-absent'
            }
            elseif (Test-Path -LiteralPath $target) {
                # Every module carries a four-line src/lib.rs from the template,
                # so a target existing does not mean a target with content in
                # it. Refusing there made the tool careful about the wrong
                # thing: four real moves would have reported target-exists and
                # been skipped, against a placeholder that says "replace this".
                $outcome = (Test-XmipTemplateStub -Path $target) ? 'moved' : 'target-exists'
            }

            [string] $move = '{0} -> {1}/{2}' -f $item.From, $item.To, $item.Path

            if ($outcome -eq 'moved' -and $PSCmdlet.ShouldProcess($move, 'Distribute')) {
                $directory = Split-Path -Path $target -Parent
                if ($directory) { $null = New-Item -ItemType Directory -Force -Path $directory }

                # A cross-repository move cannot keep history: git mv is
                # in-repository only, and rewriting 51 files through
                # filter-repo would cost more than it returns while Xmip's own
                # history still holds every one of them. Copy, add, and remove
                # from the source. The past stays findable where it happened.
                Copy-Item -LiteralPath $from -Destination $target -Force
                $null = Invoke-XmipGit -At $repository -Arguments @('add', '--', $within)
                # --force because git rm refuses a locally modified file, and
                # the copy into the target is already made by this point.
                [string[]] $remove = @('rm', '--quiet', '--force', '--', $item.From)
                $null = Invoke-XmipGit -At $Source -Arguments $remove
                # The repository the file was added in, committed there: until
                # 2026-12-06 the name was kept and the commit made in
                # <Destination>/<name>, never the mount the add used (the estate
                # code review).
                $null = $touched.Add($repository)
            }

            [pscustomobject]@{
                from = $item.From; to = $item.To; path = $item.Path
                origin = $item.Source; outcome = $outcome
            }
        }
    )

    foreach ($at in $touched) {
        if ($PSCmdlet.ShouldProcess($at, 'Commit adopted files')) {
            $null = Invoke-XmipGit -At $at -Arguments @('commit', '--quiet', '-m',
                'Adopt the files this repository owns, per Xmip allocation.toml')
        }
    }

    [string] $summary = $results | Group-Object -Property outcome |
        Join-String -Separator '; ' -Property { "$($_.Name): $($_.Count)" }

    Write-Host -Object "Distribute completed. Planned: $($results.Count); $summary"
    Write-Host -Object "Repositories committed: $($touched.Count)."
    Write-Host -Object ('Nothing was pushed. Review each repository, ' +
        'then Sync-XmipRepository -Push <branch>.')
    Write-Host -Object 'Xmip itself is left with the removals staged and uncommitted, on purpose:'
    Write-Host -Object 'the source repository is the one worth reading before it changes.'
    Write-Output -InputObject $results
}
