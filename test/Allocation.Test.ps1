#requires -PSEdition Core

<#
    doc/planning/allocation.toml is the plan for moving every document and
    source file into the repository that owns it. Sync-XmipRepository -Distribute
    executes it.

    It rotted without anyone noticing. Twenty-seven [[move]] entries survived
    the ADR-0020 consolidation: eleven named files that had been deleted, and
    sixteen named files whose content had been folded into the six architecture
    documents. Running it would have scattered sixteen superseded documents
    across sixteen repositories, turning one consolidation into forty-three.

    A hand-maintained [count] block claimed none of that could happen. These
    tests are what that block should have been.
#>

# A ratchet, not a target. doc/architecture holds thirty-one files against
# ADR-0020's six; asserting six today would fail on day one, and a test that is
# always red is a test nobody reads. Lower this as allocation.toml section 3b
# is worked through — it may fall and may not rise, so the consolidation cannot
# go backwards while nobody is looking.
#
# At file scope rather than in BeforeAll: Pester discovers test names before it
# runs BeforeAll, and a name interpolating a BeforeAll variable reads as
# 'no more than  files'.
[int] $script:ExtraCeiling = 0

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    $script:AllocationPath = Join-Path -Path $script:Root -ChildPath 'doc/planning/allocation.toml'
    [int] $script:ExtraCeiling = 0

    $script:Allocation = InModuleScope Xmip -Parameters @{ Path = $script:AllocationPath } {
        param($Path)
        Read-XmipToml -Path $Path
    }

    if ($null -eq $script:Allocation) {
        # Without this, a parse failure surfaces as six tests each saying
        # 'cannot call a method on a null-valued expression' — which is what
        # happened on 2026-08-30, when two orphaned reason keys cost a
        # diagnosis round that one honest message would have saved.
        throw [System.IO.InvalidDataException]::new(
            'allocation.toml did not parse; every test below reads it, ' +
            'so nothing else matters until it does.')
    }

    <#
        .SYNOPSIS
        The entries of one allocation section, always as an array.

        .DESCRIPTION
        ConvertFrom-Toml returns an IDictionary, so a missing section is absent
        rather than empty and PSObject.Properties does not enumerate its keys.
        Both of those have already cost a defect apiece in this repository.
    #>
    function Get-AllocationEntry {
        [CmdletBinding()]
        [OutputType([object[]])]
        param(
            [Parameter(Mandatory)]
            [string] $Section
        )

        if (-not $script:Allocation.Contains($Section)) {
            return @()
        }

        return @($script:Allocation[$Section])
    }

    <#
        .SYNOPSIS
        A path as written in the map, resolved against the repository root.

        .DESCRIPTION
        Returns $null for entries that are not single real paths: comma-joined
        lists and wildcards are both used deliberately in this file and neither
        is a thing Test-Path should be asked about.
    #>
    function Resolve-AllocationPath {
        [CmdletBinding()]
        [OutputType([string])]
        param(
            [Parameter(Mandatory)]
            [AllowEmptyString()]
            [string] $Path
        )

        if ([string]::IsNullOrWhiteSpace($Path)) {
            return $null
        }

        if ($Path.Contains(',') -or $Path.Contains('*')) {
            return $null
        }

        return Join-Path -Path $script:Root -ChildPath $Path
    }
}

Describe 'Every executable entry names a file that exists' {
    It 'has no [[keep]] whose file is gone' {
        # The one section nothing tested, and the one that rotted worst: on
        # 2026-08-30 fourteen [[keep]] entries named files renamed or deleted
        # months earlier — Xmip-Git.ps1, architecture.json, the scripts/ tree.
        # A keep is a promise that the file is wanted; a keep naming nothing
        # is the ledger lying in the one direction nobody checks.
        # A [string] holds no $null: Resolve-AllocationPath's "not a single
        # path" arrives as ''.
        [string[]] $missing = @(
            foreach ($entry in (Get-AllocationEntry -Section 'keep')) {
                [string] $path = [string] $entry.path

                if ($path.Contains('*')) {
                    # Wildcard keeps are deliberate — doc/decision/* keeps a
                    # directory's contents. Test-Path globs them.
                    if (-not (Test-Path -Path (Join-Path -Path $script:Root -ChildPath $path))) {
                        $path
                    }

                    continue
                }

                [string] $resolved = Resolve-AllocationPath -Path $path

                if ($resolved -ne '' -and -not (Test-Path -LiteralPath $resolved)) {
                    $path
                }
            }
        )

        [string] $detail = $missing -join "`n"

        $missing.Count | Should-Be 0 -Because "these keeps name nothing:`n$detail"
    }

    It 'has no [[merge]] whose source is missing' {
        # A merge names two implementations of one thing. If the source is gone
        # the merge already happened, or the entry was never true.
        [string[]] $missing = @(
            foreach ($entry in (Get-AllocationEntry -Section 'merge')) {
                [string] $resolved = Resolve-AllocationPath -Path ([string] $entry.from)

                if ($resolved -ne '' -and -not (Test-Path -LiteralPath $resolved)) {
                    [string] $entry.from
                }
            }
        )

        [string] $detail = $missing -join "`n"

        $missing.Count | Should-Be 0 -Because "these merge sources do not exist:`n$detail"
    }

    It 'has no [[move]] whose source is missing' {
        # The failure this catches by name: eleven entries pointing at
        # Xmip-Audit-Architecture.md, module-loading.md, database-selection.md
        # and eight more, all deleted during consolidation.
        [string[]] $missing = @(
            foreach ($entry in (Get-AllocationEntry -Section 'move')) {
                [string] $resolved = Resolve-AllocationPath -Path ([string] $entry.from)

                if ($resolved -eq '') {
                    continue
                }

                if (-not (Test-Path -LiteralPath $resolved)) {
                    [string] $entry.from
                }
            }
        )

        [string] $detail = $missing -join "`n"

        $missing.Count | Should-Be 0 -Because "these move sources do not exist:`n$detail"
    }

    It 'supersedes nothing with a document that does not exist' {
        <#
            The first version of this test asserted the opposite — that a
            superseded file must still be on disk — and failed on thirty-two
            entries whose files had already been deleted. That is the list
            working, not failing: an entry exists so that someone removes the
            file, and thirty-two of them did.

            This is the invariant that actually holds. A replacement must exist,
            because 'X is superseded by Y' is a promise that Y is somewhere to
            be read. Paths are relative to the repository root; a replacedBy
            that names a repository rather than a file is skipped.
        #>
        # replacedBy is prose, not a path: 'runtime-model.md and
        # repository-model.md' is a legitimate value, and reading the whole
        # string as one filename reported two false failures on the first run.
        # Pull out every document it names and require each of them.
        [regex] $document = [regex]::new('[\w./-]+\.(?:md|toml)')

        [string[]] $broken = @(
            foreach ($entry in (Get-AllocationEntry -Section 'superseded')) {
                [string] $replacement = [string] $entry.replacedBy

                foreach ($named in $document.Matches($replacement)) {
                    [string] $resolved = Resolve-AllocationPath -Path $named.Value

                    if ($resolved -eq '') {
                        continue
                    }

                    if (-not (Test-Path -LiteralPath $resolved)) {
                        "$($entry.path) -> $($named.Value)"
                    }
                }
            }
        )

        [string] $detail = $broken -join "`n"

        $broken.Count | Should-Be 0 -Because "replaced by something absent:`n$detail"
    }
}

Describe 'Every destination is a real repository' {
    It 'moves only to repositories architecture.toml declares' {
        $manifest =
        Get-XmipManifest -Path (Join-Path -Path $script:Root -ChildPath 'architecture.toml')
        [string[]] $declared = @($manifest.repositories | ForEach-Object { [string] $_.name })

        foreach ($entry in (Get-AllocationEntry -Section 'move')) {
            [string] $destination = [string] $entry.to

            if ([string]::IsNullOrWhiteSpace($destination)) {
                continue
            }

            [string] $because = "allocation.toml moves a file to $destination"

            $declared | Should-ContainCollection $destination -Because $because
        }
    }
}

Describe 'No file is claimed twice' {
    It 'names no path in more than one section' {
        # A file that is both moved and superseded is a file whose fate depends
        # on which section the reader happened to open.
        [hashtable] $seen = @{}

        [hashtable] $sections = @{
            move        = 'from'
            merge       = 'from'
            superseded  = 'path'
            remove      = 'path'
            consolidate = 'paths'
        }

        [string[]] $collisions = @(
            foreach ($section in $sections.Keys) {
                foreach ($entry in (Get-AllocationEntry -Section $section)) {
                    [string[]] $paths = @($entry.($sections[$section]))

                    foreach ($path in $paths) {
                        if ([string]::IsNullOrWhiteSpace($path) -or $path.Contains('*')) {
                            continue
                        }

                        if ($seen.ContainsKey($path)) {
                            "$path is in both $($seen[$path]) and $section"
                            continue
                        }

                        $seen[$path] = $section
                    }
                }
            }
        )

        [string] $detail = $collisions -join "`n"

        $collisions.Count | Should-Be 0 -Because "claimed twice:`n$detail"
    }
}

Describe 'ADR-0020: six architecture documents' {
    It "holds no more than $script:ExtraCeiling files beyond the six" {
        [string] $architecture = Join-Path -Path $script:Root -ChildPath 'doc/architecture'

        [string[]] $allowed = @(
            'runtime-model.md'
            'repository-model.md'
            'module-model.md'
            'deployment-model.md'
            'observability-model.md'
            'identity-by-technology.md'

            # The seventh, and not a seventh model. ADR-0060 clause 6 gives
            # the reason ADR-0020 clause 4 requires for a further document:
            # it is generated from architecture.toml rather than written, so
            # it is a rendering of the manifest and not a document that can
            # come to disagree with it. Held by test/EstateMap.Test.ps1.
            'estate-map.md'
        )

        [string[]] $actual = @(
            Get-ChildItem -Path $architecture -File -Filter '*.md' |
                ForEach-Object { $_.Name }
        )

        [string[]] $extra = @($actual | Where-Object { $_ -notin $allowed })

        Write-Host -Object "  doc/architecture holds $($extra.Count) files beyond the six"

        [string] $detail = ($extra | Sort-Object) -join "`n"
        [string] $because = "waiting on allocation.toml section 3b:`n$detail"

        $extra.Count | Should-BeLessThanOrEqual $script:ExtraCeiling -Because $because
    }

    It 'keeps the five documents that stay in Xmip' {
        # The other direction, and the one that matters more: consolidation
        # must not lose a target document while removing its sources.
        #
        # Five, not six. identity-by-technology.md is the sixth and it moves to
        # xmip-core-authenticate per allocation.toml section 3, so requiring it
        # here would fail the moment Distribute succeeds.
        [string] $architecture = Join-Path -Path $script:Root -ChildPath 'doc/architecture'

        [string[]] $required = @(
            'runtime-model.md'
            'repository-model.md'
            'module-model.md'
            'deployment-model.md'
            'observability-model.md'
        )

        foreach ($name in $required) {
            [string] $path = Join-Path -Path $architecture -ChildPath $name

            Test-Path -LiteralPath $path |
                Should-BeTrue -Because "ADR-0020 names $name as one of the six"
        }
    }
}

Describe 'Distribute commits in the repository it added to' {
    BeforeAll {
        # git's settings for these tests alone, given back after.
        [hashtable] $script:GitSetting = @{
            GIT_CONFIG_COUNT   = '2'
            GIT_CONFIG_KEY_0   = 'user.name'
            GIT_CONFIG_VALUE_0 = 'Xmip test'
            GIT_CONFIG_KEY_1   = 'user.email'
            GIT_CONFIG_VALUE_1 = 'test@example.invalid'
        }
        [hashtable] $script:GitBefore = @{}

        foreach ($name in $script:GitSetting.Keys) {
            $script:GitBefore[$name] = [Environment]::GetEnvironmentVariable($name)
            [Environment]::SetEnvironmentVariable($name, $script:GitSetting[$name])
        }
    }

    AfterAll {
        foreach ($name in $script:GitBefore.Keys) {
            [Environment]::SetEnvironmentVariable($name, $script:GitBefore[$name])
        }
    }

    It 'commits a moved file in the module it is mounted at, with or without a path' {
        # The estate code review, 2026-12-06: the file was added in the
        # module's mount and the commit made in <Destination>/<name>, where
        # nothing was added; and a [[move]] naming no path added '', which git
        # refuses.
        [string] $source = Join-Path -Path $TestDrive -ChildPath 'distribute/source'
        [string] $module = Join-Path -Path $source -ChildPath 'module/x'
        [string] $elsewhere = Join-Path -Path $TestDrive -ChildPath 'distribute/elsewhere'
        $null = New-Item -ItemType Directory -Path "$source/doc", $module, $elsewhere -Force

        Set-Content -LiteralPath "$source/doc/a.md" -Value 'a'
        Set-Content -LiteralPath "$source/doc/b.md" -Value 'b'
        Set-Content -LiteralPath "$source/.gitmodules" -Value @(
            '[submodule "module/x"]'
            '    path = module/x'
            '    url = https://example.invalid/xmip-x.git'
        )
        Set-Content -LiteralPath "$module/README.md" -Value 'x'
        [string] $allocation = Join-Path -Path $TestDrive -ChildPath 'distribute/allocation.toml'
        Set-Content -LiteralPath $allocation -Value @(
            '[[move]]'
            'from = "doc/a.md"'
            'to = "xmip-x"'
            'path = "doc/a.md"'
            ''
            '[[move]]'
            'from = "doc/b.md"'
            'to = "xmip-x"'
        )

        foreach ($repository in $source, $module) {
            $null = & git -C $repository init --quiet --initial-branch main
            $null = & git -C $repository add -- ':(exclude)module'
            $null = & git -C $repository commit --quiet -m 'one'
        }

        [hashtable] $given = @{
            Allocation = $allocation; Source = $source; Destination = $elsewhere
        }
        [object[]] $results = @(
            InModuleScope Xmip -Parameters @{ Given = $given } {
                param([hashtable] $Given)

                Invoke-XmipDistribution @Given 6>$null
            }
        )

        @($results | ForEach-Object -MemberName outcome) | Should-BeCollection @('moved', 'moved')
        [string] $adopted = 'Adopt the files this repository owns, per Xmip allocation.toml'
        @(& git -C $module log --format=%s) | Should-BeCollection @($adopted, 'one')
        @(& git -C $module ls-files) | Should-BeCollection @('README.md', 'b.md', 'doc/a.md')
        @(Get-ChildItem -LiteralPath $elsewhere -Force).Count | Should-Be 0
    }
}
