#requires -PSEdition Core

<#
    A third-party backend the estate reads a format through is linked by the
    one crate that owns that reading, and by no other, so a second reader
    cannot come back beside the first.

    The owner, 2026-11-13: *Do we have all code in the modules, repos that we
    should. This is a refactoring statement.* That day XML was read five ways:
    a scanner in `xmip-core-library-codec`, `roxmltree` in four crates,
    `quick-xml` in two, `sxd-document` in two and a walk of its own in the
    XML shape, besides the SAML gates' own. One reader took their place,
    `codec::xml`, over one backend (ADR-0044, amendment 2026-11-13). What
    evaluates XPath, XSLT, XML Schema and Schematron, the XML engine, is named by
    the crate of each and by codec, which alone parses into its model
    (ADR-0044, amendment 2026-12-29).

    Every crate of the estate is read — every mounted repository's
    `Cargo.toml` and the root's — for what it names in its dependencies of
    every kind, its target-specific ones included. A backend listed here is
    named only by the crates listed with it; one listed with none is named by
    no crate. A new backend for a format the estate already reads is added
    here with the one crate that owns it, in the change that brings it.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    # Each backend and the crates that may name it.
    [Collections.Specialized.OrderedDictionary] $script:Backend = [ordered] @{
        # XML: one reader, codec::xml, over one backend.
        'quick-xml'    = @('xmip-core-library-codec')
        # Text in the WHATWG encodings: one decoding, codec::charset, which
        # the XML reader's edge and prepare's Character Encoding call.
        'encoding_rs'  = @('xmip-core-library-codec')
        # What evaluates over an XML document, and codec, which parses it.
        'xml_engine'   = @(
            'xmip-core-library-codec'
            'xmip-core-path-xpath'
            'xmip-core-contract-xml-schema'
            'xmip-core-contract-schematron'
            'xmip-core-transform-xslt'
        )
        # The XML readers the estate does not link.
        'roxmltree'    = @()
        'sxd-document' = @()
        'sxd-xpath'    = @()
        'xmlparser'    = @()
        'xml-rs'       = @()
        'xmltree'      = @()
        'minidom'      = @()
        'xml5ever'     = @()
        'libxml'       = @()
        'serde-xml-rs' = @()
        'yaserde'      = @()
    }

    # Every crate and the packages it names, by package where a key renames
    # one: what a build links.
    [object[]] $script:Crate = @(& (Get-Module -Name Xmip) {
            param([string] $Root)

            [string[]] $tables = @('dependencies', 'dev-dependencies', 'build-dependencies')

            [scriptblock] $named = {
                param($Table)

                foreach ($key in @(Get-TomlKey -Node $Table)) {
                    $entry = Get-TomlValue -Node $Table -Name $key
                    [string] $package = $key

                    if ($entry -isnot [string]) {
                        $package =
                        [string] (Get-TomlValue -Node $entry -Name 'package' -Default $key)
                    }

                    $package
                }
            }

            [string[]] $manifests = @(
                Join-Path -Path $Root -ChildPath 'Cargo.toml'
                Get-XmipEstateRepository -Root $Root -IncludeHosted |
                    Where-Object -Property Mounted |
                    ForEach-Object { Join-Path -Path $Root -ChildPath $_.Mount, 'Cargo.toml' }
            )

            foreach ($manifest in $manifests) {
                if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) {
                    continue
                }

                $toml = Read-XmipToml -Path $manifest
                $package = Get-TomlValue -Node $toml -Name 'package'
                $targets = Get-TomlValue -Node $toml -Name 'target'

                [string[]] $uses = @(
                    foreach ($table in $tables) {
                        & $named (Get-TomlValue -Node $toml -Name $table)

                        foreach ($target in @(Get-TomlKey -Node $targets)) {
                            $specific = Get-TomlValue -Node $targets -Name $target
                            & $named (Get-TomlValue -Node $specific -Name $table)
                        }
                    }
                )

                [pscustomobject]@{
                    Name = [string] (Get-TomlValue -Node $package -Name 'name' -Default $manifest)
                    Uses = [string[]] @($uses | Sort-Object -Unique)
                }
            }
        } $script:Root)
}

Describe 'A third-party backend is linked by the one crate that owns it' {
    It 'reads most of the estate, so the check is not passing on nothing' {
        $script:Crate.Count | Should-BeGreaterThan 100
        @($script:Crate | Where-Object { $_.Name -eq 'xmip-core-library-codec' }).Count |
            Should-Be 1
    }

    It 'finds each backend named only where it is allowed' {
        [string[]] $stray = @(
            foreach ($crate in $script:Crate) {
                foreach ($backend in $script:Backend.Keys) {
                    [string[]] $allowed = @($script:Backend[$backend])

                    if ($backend -in $crate.Uses -and $crate.Name -notin $allowed) {
                        [string] $where = if ($allowed.Count -gt 0) {
                            "only $($allowed -join ', ') may"
                        }
                        else {
                            'no crate of the estate does'
                        }

                        "$($crate.Name) names $backend, which $where"
                    }
                }
            }
        )

        $stray | Should-BeCollection -Count 0 -Because (
            "a second reader beside the estate's one (ADR-0044, amendment 2026-11-13):`n" +
            ($stray -join "`n")
        )
    }

    It 'finds each allowed crate still naming its backend, so the list stays true' {
        # Each crate by its name, looked up in the loop below; the first of a
        # name wins, as the list holds them.
        [hashtable] $byName = @{}
        foreach ($one in $script:Crate) {
            $byName[$one.Name] ??= $one
        }

        [string[]] $gone = @(
            foreach ($backend in $script:Backend.Keys) {
                foreach ($allowed in @($script:Backend[$backend])) {
                    $crate = $byName[$allowed]

                    if ($null -eq $crate -or $backend -notin $crate.Uses) {
                        "$allowed no longer names $backend"
                    }
                }
            }
        )

        $gone | Should-BeCollection -Count 0 -Because ($gone -join "`n")
    }
}
