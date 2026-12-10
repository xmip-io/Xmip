#requires -PSEdition Core
#requires -Version 7.7.0

<#
    doc/governance/rust-style.md states the rules. This file is what makes them
    rules rather than preferences.

    Only one length is gated: how long a file's production code is. Function
    length is gated nowhere, for the reason powershell-style.md section 6
    records — a length gate produced sixteen waivers and caught nothing, four
    times consecutively. What clippy holds with the compiler's view of the
    code (rust-style.md section 4) is not searched for here.

    Findings are objects, so a failure can be grouped and sorted rather than
    read as a wall of text:

        Get-XmipSourceFile -Language Rust |
            Sort-Object Code -Descending | Select-Object -First 10
#>

# At file scope, not in BeforeAll: Pester discovers test names before BeforeAll
# runs, and a name interpolating a variable set there reads as 'over  lines'.
. (Join-Path $PSScriptRoot 'Initialize-XmipStyleLimit.ps1')

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')
    . (Join-Path $PSScriptRoot 'Initialize-XmipStyleLimit.ps1')

    # The counter used to live here, where nothing else could reach it, and
    # the estate map needed the same number. Two counters disagree within a
    # week — ADR-0020 clause 5 — so it moved into the module and this calls
    # it. `Get-XmipSourceFile` reads the root crate's `.src`, `module/`,
    # `test/`, `template/` and `sdk/`, and the template is Rust every new
    # repository is generated from, so a rule it breaks is a rule every new
    # repository starts out breaking.
    $script:Files = @(Get-XmipSourceFile -Root $script:Root -Language Rust)
}

Describe 'Rust style, section 1: a file has one subject' {
    It "gates every file at or under $script:MaximumFileLines lines of code" {
        $over = @($script:Files | Where-Object { $_.Code -gt $script:MaximumFileLines })

        [string] $detail = ($over | ForEach-Object { "$($_.Path) is $($_.Code)" }) -join "`n"

        $over.Count | Should -Be 0 -Because "these are over the gate:`n$detail"
    }
}

Describe 'Rust style, section 5: a file is named for what it defines' {
    BeforeAll {
        # The crate a file belongs to, taken from the path rather than from
        # Cargo.toml: module/<domain>/<crate>/src/... for what starts a node,
        # module/<provider>/<domain>/<crate>/src/... otherwise; the root's .src is
        # the platform repository's crate, xmip. Reading the manifest
        # would be more correct and would also make this test depend on every one of
        # them being parseable, which is a different test's job.
        $script:Named = $script:Files | ForEach-Object {
            $parts = $_.Path -split '/'

            [PSCustomObject]@{
                Path  = $_.Path
                Name  = [IO.Path]::GetFileNameWithoutExtension($_.Path)
                Crate = if ($parts[0] -eq 'sdk') { 'sdk' }
                elseif ($parts[0] -eq '.src') { 'xmip' }
                elseif ($parts[0] -eq 'module' -and
                    $parts[1] -notin 'foundation', 'platform' -and
                    $parts.Count -ge 4) { $parts[3] }
                elseif ($parts.Count -ge 3) { $parts[2] }
                else { $parts[0] }
            }
        }
    }

    It 'has no file whose name repeats its crate' {
        # transport/src/transport.rs inside xmip-core-transport spent its name
        # saying where it already was.
        $stutter = @($script:Named | Where-Object { $_.Name -eq $_.Crate })

        [string] $detail = ($stutter | ForEach-Object { $_.Path }) -join "`n"

        $stutter.Count | Should -Be 0 -Because "these repeat their crate:`n$detail"
    }

    It 'reports every name used by more than one file' {
        # Not an assertion, and deliberately not one. Section 5 permits a repeat
        # when the subject is the same — xmip_core::direction and
        # xmip_transport::direction are both direction — and forbids it when it
        # is not. No test can tell those apart, so this prints them and a person
        # decides.
        #
        # The case that set the rule: three files called identity.rs holding the
        # vocabulary, the outcome of the gates, and a Party's identity.
        $repeated = $script:Named |
            Where-Object { $_.Name -ne 'lib' } |
            Group-Object Name |
            Where-Object Count -gt 1

        foreach ($group in $repeated) {
            Write-Host ("  {0}" -f $group.Name)
            $group.Group | ForEach-Object { Write-Host "      $($_.Path)" }
        }

        $script:Named.Count | Should -BeGreaterThan 0 -Because 'the estate has Rust in it'
    }
}

Describe 'Rust style, section 2: tests are measured separately' {
    It 'reports the shape of the ten largest files' {
        # Not an assertion. The same reporting Xmip.Style.Test.ps1 does for
        # PowerShell functions: the number is more useful printed than gated.
        $script:Files |
            Sort-Object Code -Descending |
            Select-Object -First 10 |
            ForEach-Object {
                Write-Host ("  {0,-52} {1,5} code {2,5} tests" -f $_.Path, $_.Code, $_.Tests)
            }

        $script:Files.Count | Should -BeGreaterThan 0 -Because 'the estate has Rust in it'
    }

    It 'finds tests beside the code they test' {
        # rust-style.md section 2. A crate with no test module anywhere is not
        # necessarily wrong, but the estate as a whole having none would mean
        # the boundary this file measures does not exist.
        @($script:Files | Where-Object { $_.Tests -gt 0 }).Count |
            Should -BeGreaterThan 10 -Because 'tests belong in the file with their subject'
    }
}

Describe 'Rust style, sections 5e and 5f: the wall clock and a test''s folder each in one place' {
    BeforeAll {
        <#
            The wall clock is read by xcore::SystemClock alone (ADR-0068,
            amendment 2026-11-14): until then sixteen files read it each their
            own way. A test's folder is file::temporary::Folder's (ADR-0021,
            amendment 2026-11-19): until then 179 calls to std::env::temp_dir()
            in 143 files built one by hand, left behind when a test failed.

            clippy.toml names std::time::SystemTime::now and std::env::temp_dir
            under disallowed-methods, so clippy refuses every call by its path,
            through any alias, a test's too. These are the files that may lower
            it with #[expect(clippy::disallowed_methods, reason = "...")], and
            why; a file not listed lowers it nowhere.
        #>
        $script:DisallowedAllowed = @(
            # SystemClock, the estate's one wall-clock reading.
            'module/foundation/core/src/clock.rs'
            # The guard: its folder is made there, and its test asserts where.
            'module/core/library/file/src/temporary.rs'
            # A named endpoint's path on Unix, and the test that asserts it.
            'module/core/library/net/src/pipe.rs'
            # The runtime's default folder for declarations, <temp>/xmip/process,
            # which test/XmipProcess.Test.ps1 asserts.
            'module/platform/runtime/src/declared.rs'
            # The language server's copies of the runtime it loads, their sweep,
            # and the test that plants one where the sweep looks.
            'module/core/operation/gui/vscode/.src/runtime.rs'
            # Names the shared place a test must not write its configuration
            # in; it makes nothing there.
            'module/platform/runtime/src/fixture/signed.rs'
            # The far end's address (ADR-0051), as a port is for a network
            # transport.
            'module/core/capability/transport/unix-socket/src/lib.rs'
            # The System Tests roll's own working folder, named for its cluster
            # so a second cluster beside it neither wipes nor shares it: the
            # roll's, not a test's, built without test-support, and read by
            # its program and by --writable alike.
            'test/core/system-test/src/roll.rs'
            # Where a roll publishes when Start-XmipTest names no area: the
            # temp directory, which Start-XmipTest relies on.
            'test/core/system-test/src/environment.rs'
        )

        # The lint lowered, inner or outer, over lines.
        [string] $script:DisallowedLowering =
            '#!?\[\s*(allow|expect)\(\s*clippy::disallowed_methods'
    }

    It 'lowers clippy::disallowed_methods nowhere but where it is allowed' {
        [string[]] $found = @(
            $script:Files | Where-Object {
                (Get-Content -LiteralPath (Join-Path $script:Root $_.Path) -Raw) -match
                    $script:DisallowedLowering
            } | ForEach-Object { $_.Path }
        )
        [string[]] $stranger = @($found | Where-Object { $_ -notin $script:DisallowedAllowed })
        [string[]] $stale = @($script:DisallowedAllowed | Where-Object { $_ -notin $found })

        $stranger | Should -BeNullOrEmpty -Because (
            'the wall clock is xcore::Clock''s, and a test''s folder file::temporary::Folder''s')
        $stale | Should -BeNullOrEmpty -Because 'the list says what is true'
    }
}

Describe 'The style document describes what is enforced' {
    BeforeAll {
        $script:Document = Get-Content (Join-Path $script:Root 'doc/governance/rust-style.md') -Raw
    }

    It 'names this file as the thing that enforces it' {
        $script:Document | Should -Match 'test/Rust\.Style\.Test\.ps1'
    }

    It 'states the same gate this file enforces' {
        $script:Document | Should -Match "over $script:MaximumFileLines lines"
    }
}

Describe 'ADR-0021: one edition, and the manifest knows which' {
    BeforeAll {
        $manifest = Get-XmipManifest -Path (Join-Path $script:Root 'architecture.toml')

        [string] $script:Declared = $manifest.crate.edition

        # Every crate the estate ships: the modules, the template every new
        # repository is generated from, and the platform crate that assembles
        # them. Build output and the working areas are never walked.
        [System.IO.FileInfo[]] $script:Crate = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param($Root)
                Find-XmipFile -Path $Root -Filter 'Cargo.toml'
            }
        )
    }

    It 'declares an edition in the manifest' {
        # The manifest is where the estate says what its crates are. A crate
        # policy that names no edition cannot be checked against anything.
        [string]::IsNullOrWhiteSpace($script:Declared) | Should -BeFalse
    }

    It 'gives every crate the edition the manifest declares' {
        # On 2026-09-03 the manifest said 2021 and thirty-eight of thirty-nine
        # crates were 2024. It had been "corrected" to 2021 that same day, on
        # the grounds that it matched the root Cargo.toml — which it did, and
        # which was the only crate it matched.
        #
        # Open problem 3 was closed twice on that reading. This is what stops
        # it being closed a third time: the manifest is checked against the
        # estate, not against one crate.
        [string[]] $wrong = @()

        foreach ($file in $script:Crate) {
            [string] $text = Get-Content -LiteralPath $file.FullName -Raw

            if ($text -notmatch '(?m)^edition\s*=\s*"([^"]+)"') {
                continue
            }

            if ($Matches[1] -ne $script:Declared) {
                [string] $where = $file.FullName.Replace($script:Root, '').TrimStart('\', '/')

                $wrong += "$where is $($Matches[1])"
            }
        }

        [string] $because = "the manifest declares $($script:Declared):`n$($wrong -join "`n")"

        $wrong.Count | Should -Be 0 -Because $because
    }

    It 'keeps every profile in the root manifest, and no workspace or profile in a member' {
        # One workspace (ADR-0016, amendment 2026-11-20): cargo reads a
        # profile in the workspace root alone and warns of one anywhere else,
        # and a member with a [workspace] of its own is no member.
        [string[]] $stray = @()

        foreach ($file in $script:Crate) {
            # The root's own, and a tool's folder at the root (a dot folder).
            [string] $relative = [IO.Path]::GetRelativePath($script:Root, $file.FullName)

            if ($relative -eq 'Cargo.toml' -or $relative.StartsWith('.')) {
                continue
            }

            [string] $text = Get-Content -LiteralPath $file.FullName -Raw

            if ($text -match '(?m)^\[workspace\]' -or $text -match '(?m)^\[profile') {
                $stray += $file.FullName.Replace($script:Root, '').TrimStart('\', '/')
            }
        }

        $stray.Count | Should -Be 0 -Because ($stray -join "`n")
        Get-Content -LiteralPath (Join-Path $script:Root '.cargo/config.toml') -Raw |
            Should -Not -Match '(?m)^\[profile'
    }

    It 'builds the estate at opt-level 1 with line tables, and measures in the optimized build' {
        # rust-style.md section 5b; ADR-0018, amendment 2026-11-20, amending
        # the owner's rule of 2026-11-01: the millisecond rule is measured on
        # the optimized build, `measured`; every other build compiles the
        # estate's own crates at 1 and every third party at 3.
        [string] $root = Get-Content -LiteralPath (Join-Path $script:Root 'Cargo.toml') -Raw

        $root | Should -Match (
            '(?m)^\[profile\.dev\]\s*\r?\nopt-level = 1\s*\r?\ndebug = "line-tables-only"')
        $root | Should -Match '(?m)^\[profile\.dev\.package\."\*"\]\s*\r?\nopt-level = 3'
        $root | Should -Match '(?m)^\[profile\.measured\]\s*\r?\ninherits = "release"'
        $root | Should -Match '(?ms)^\[profile\.measured\][^\[]*^opt-level = 3'
        $root | Should -Match '(?ms)^\[profile\.measured\][^\[]*^debug-assertions = true'

        [string] $runner = Get-Content -LiteralPath (
            Join-Path $script:Root 'Xmip/Test-XmipMeasuredProgram.ps1') -Raw
        $runner | Should -Match "\`$script:XmipMeasuredProfile = 'measured'"
    }
}

Describe 'ADR-0016: a crate takes what every crate shares from the root' {
    # Amendment 2026-11-27: a package value every crate says alike is said
    # once, in the root's [workspace.package]; a crate writes its own only
    # where it differs, and one equal to the root's is a copy. The lints are
    # the root's [workspace.lints] alone, which every crate takes.
    BeforeAll {
        function Get-XmipTestTableLine {
            # Each value line of the tables a pattern matches, as `table: line`,
            # the table named without the prefix dropped; comments left out.
            param([string] $Path, [string] $Table, [string] $Drop = '')

            [string] $in = ''
            foreach ($line in Get-Content -LiteralPath $Path) {
                [string] $bare = $line.Trim()
                if ($bare -match '^\[\[?([^\]]+)\]') { $in = $Matches[1]; continue }
                if ($in -match $Table -and $bare -and -not $bare.StartsWith('#')) {
                    "$($in.Substring($Drop.Length)): $bare"
                }
            }
        }

        [hashtable] $shared = @{
            Path = Join-Path $script:Root 'Cargo.toml'; Table = '^workspace\.(package|lints)'
            Drop = 'workspace.'
        }
        [string[]] $script:Shared = @(Get-XmipTestTableLine @shared)
        $script:Member = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param($Root)
                Get-XmipWorkspaceMember -Root $Root | ForEach-Object { $_.Folder }
            }
        )
    }

    It 'holds no package value a crate shares with the root' {
        [string[]] $copied = @(
            foreach ($folder in $script:Member) {
                [string] $path = Join-Path (Join-Path $script:Root $folder) 'Cargo.toml'
                [string[]] $own = @(Get-XmipTestTableLine -Path $path -Table '^package')

                foreach ($line in @($own | Where-Object { $_ -in $script:Shared })) {
                    "$folder says $($line.Substring(9)), the root's"
                }
            }
        )

        $copied | Should -BeNullOrEmpty -Because 'a crate takes them with `version.workspace = true`'
    }

    It 'gives every crate the workspace''s lints, and none a table of its own' {
        # Amendment of 2026-12-09 (rust-style.md section 4): a table of a
        # crate's own replaced the workspace's whole, and 37 crates ran
        # without pedantic, unwrap_used and the missing_*_doc lints, 22 of
        # them under an empty [lints] table, which takes none. A crate
        # crossing a C interface lowers unsafe_code in its boundary file
        # (test/Unsafe.Test.ps1), never in its manifest.
        [string[]] $own = @(
            foreach ($folder in @('.') + $script:Member) {
                [string] $path = Join-Path (Join-Path $script:Root $folder) 'Cargo.toml'
                [string[]] $lints = @(Get-XmipTestTableLine -Path $path -Table '^lints')

                if (($lints -join "`n") -ne 'lints: workspace = true') {
                    [string] $said = $lints.Count -gt 0 ? ($lints -join '; ') : 'no lints, so takes none'
                    "$folder says $said"
                }
            }
        )

        $script:Shared | Should -Contain 'lints.rust: unsafe_code = "deny"'
        $own | Should -BeNullOrEmpty -Because 'a crate takes them with `[lints] workspace = true`'
    }
}
