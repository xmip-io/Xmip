#requires -PSEdition Core

<#
    doc/governance/rust-style.md states the rules. This file is what makes them
    rules rather than preferences.

    Only one thing is gated: how long a file's production code is. Function
    length is clippy's job and is a warning there, for the reason
    powershell-style.md section 6 records — a length gate produced sixteen
    waivers and caught nothing, four times consecutively.

    Findings are objects, so a failure can be grouped and sorted rather than
    read as a wall of text:

        Get-XmipSourceFile -Language Rust |
            Sort-Object Code -Descending | Select-Object -First 10
#>

# At file scope, not in BeforeAll: Pester discovers test names before BeforeAll
# runs, and a name interpolating a variable set there reads as 'over  lines'.
. (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipStyleLimit.ps1')

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipStyleLimit.ps1')

    # The counter used to live here, where nothing else could reach it, and
    # the estate map needed the same number. Two counters disagree within a
    # week — ADR-0020 clause 5 — so it moved into the module and this calls
    # it. `Get-XmipSourceFile` reads the root crate's `.src`, `module/`,
    # `test/`, `template/` and `sdk/`, and the template is Rust every new
    # repository is generated from, so a rule it breaks is a rule every new
    # repository starts out breaking.
    [pscustomobject[]] $script:Files = @(Get-XmipSourceFile -Root $script:Root -Language Rust)
}

Describe 'Rust style, section 1: a file has one subject' {
    It "gates every file at or under $script:MaximumFileLines lines of code" {
        [pscustomobject[]] $over = @(
            $script:Files | Where-Object { $_.Code -gt $script:MaximumFileLines })

        [string] $detail =
        $over | Join-String -Separator "`n" -Property { "$($_.Path) is $($_.Code)" }

        $over.Count | Should-Be 0 -Because "these are over the gate:`n$detail"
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
        [pscustomobject[]] $script:Named = @(
            foreach ($file in $script:Files) {
                [string[]] $parts = $file.Path -split '/'

                [pscustomobject]@{
                    Path  = $file.Path
                    Name  = [IO.Path]::GetFileNameWithoutExtension($file.Path)
                    Crate = if ($parts[0] -eq 'sdk') { 'sdk' }
                    elseif ($parts[0] -eq '.src') { 'xmip' }
                    elseif ($parts[0] -eq 'module' -and
                        $parts[1] -notin 'foundation', 'platform' -and
                        $parts.Count -ge 4) { $parts[3] }
                    elseif ($parts.Count -ge 3) { $parts[2] }
                    else { $parts[0] }
                }
            }
        )
    }

    It 'has no file whose name repeats its crate' {
        # transport/src/transport.rs inside xmip-core-transport spent its name
        # saying where it already was.
        [pscustomobject[]] $stutter = @($script:Named | Where-Object { $_.Name -eq $_.Crate })

        [string] $detail = $stutter | Join-String -Property Path -Separator "`n"

        $stutter.Count | Should-Be 0 -Because "these repeat their crate:`n$detail"
    }

    It 'uses no mod.rs' {
        # http.rs beside http/, not http/mod.rs. Five tabs called mod.rs is
        # what the 2018 form exists to stop.
        [pscustomobject[]] $legacy = @(
            $script:Named | Where-Object -Property Name -EQ -Value 'mod')

        [string] $detail = $legacy | Join-String -Property Path -Separator "`n"

        $legacy.Count | Should-Be 0 -Because "these use the pre-2018 form:`n$detail"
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
        [Microsoft.PowerShell.Commands.GroupInfo[]] $repeated = @(
            $script:Named |
                Where-Object -Property Name -NE -Value 'lib' |
                Group-Object -Property Name |
                Where-Object -Property Count -GT -Value 1
        )

        foreach ($group in $repeated) {
            Write-Host -Object "  $($group.Name)"
            foreach ($one in $group.Group) {
                Write-Host -Object "      $($one.Path)"
            }
        }

        $script:Named.Count | Should-BeGreaterThan 0 -Because 'the estate has Rust in it'
    }
}

Describe 'Rust style, section 2: tests are measured separately' {
    It 'reports the shape of the ten largest files' {
        # Not an assertion. The same reporting Xmip.Style.Test.ps1 does for
        # PowerShell functions: the number is more useful printed than gated.
        [pscustomobject[]] $largest = @(
            $script:Files | Sort-Object -Property Code -Descending | Select-Object -First 10
        )
        foreach ($file in $largest) {
            Write-Host -Object (
                '  {0,-52} {1,5} code {2,5} tests' -f $file.Path, $file.Code, $file.Tests)
        }

        $script:Files.Count | Should-BeGreaterThan 0 -Because 'the estate has Rust in it'
    }

    It 'finds tests beside the code they test' {
        # rust-style.md section 2. A crate with no test module anywhere is not
        # necessarily wrong, but the estate as a whole having none would mean
        # the boundary this file measures does not exist.
        @($script:Files | Where-Object -Property Tests -GT -Value 0).Count |
            Should-BeGreaterThan 10 -Because 'tests belong in the file with their subject'
    }
}

Describe 'Rust style, section 5f: a test''s temporary folder is file::temporary::Folder' {
    BeforeAll {
        <#
            2026-11-19: 179 calls to std::env::temp_dir() in 143 files built a
            test's folder by hand, named by the process, left behind when a
            test failed, and nine contract crates never removed theirs (ADR-0021,
            amendment 2026-11-19). A test's folder is file::temporary::Folder's,
            in the Library xmip-core-library-file, as a Foundation crate opens no
            file (ADR-0058 clause 1): named at random, made only where nothing
            is, removed when dropped.

            Each entry is a file's count of calls to temp_dir(), and why it
            makes them. A file not listed makes none, and a listed file makes
            exactly its count.
        #>
        [hashtable] $script:TemporaryDirectoryAllowed = @{
            # The guard: its folder is made there, and its test asserts where.
            'module/core/library/file/src/temporary.rs'               = 2
            # A named endpoint's path on Unix, and the test that asserts it.
            'module/core/library/net/src/pipe.rs'                     = 2
            # The runtime's default folder for declarations, <temp>/xmip/process,
            # which test/XmipProcess.Test.ps1 asserts.
            'module/platform/runtime/src/declared.rs'                 = 1
            # The language server's copies of the runtime it loads, their sweep,
            # and the test that plants one where the sweep looks.
            'module/core/operation/gui/vscode/.src/runtime.rs'        = 3
            # Names the shared place a test must not write its configuration
            # in; it makes nothing there.
            'module/platform/runtime/src/fixture/signed.rs'           = 1
            # The far end's address (ADR-0051), as a port is for a network
            # transport.
            'module/core/capability/transport/unix-socket/src/lib.rs' = 1
            # The System Tests roll's own working folder, named for its cluster
            # so a second cluster beside it neither wipes nor shares it: a
            # program, not a test, built without test-support.
            'test/core/system-test/src/bin/roll.rs'                   = 1
        }

        # A call, not a word in a comment.
        [string] $script:TemporaryDirectory = '\btemp_dir\s*\('
    }

    It 'calls temp_dir() nowhere but where it is allowed' {
        [pscustomobject[]] $calls = @(
            foreach ($file in $script:Files) {
                [string] $full = Join-Path -Path $script:Root -ChildPath $file.Path
                [string[]] $line = [System.IO.File]::ReadAllLines($full)

                for ([int] $index = 0; $index -lt $line.Count; $index++) {
                    [string] $code = $line[$index]

                    if (-not $code.TrimStart().StartsWith('//') -and
                        $code -match $script:TemporaryDirectory) {
                        [pscustomobject]@{ Path = $file.Path; Line = $index + 1 }
                    }
                }
            }
        )

        [string[]] $named = @(
            @($calls.Path) + @($script:TemporaryDirectoryAllowed.Keys) | Sort-Object -Unique
        )
        # Each file's calls by its path, looked up once per name.
        [hashtable] $byPath = ($calls | Group-Object -Property Path -AsHashTable -AsString) ?? @{}

        [string[]] $wrong = @(
            foreach ($name in $named) {
                [pscustomobject[]] $made = @($byPath[$name] ?? @())
                [int] $allowed = $script:TemporaryDirectoryAllowed[$name] ?? 0

                if ($made.Count -ne $allowed) {
                    "$name makes $($made.Count) where $allowed is allowed, at " +
                    ($made.Line -join ', ')
                }
            }
        )

        $wrong.Count | Should-Be 0 -Because (
            "file::temporary::Folder instead, from xmip-core-library-file's test-support:`n" +
            ($wrong -join "`n")
        )
    }
}

Describe 'The style document describes what is enforced' {
    BeforeAll {
        [string] $script:Document = [System.IO.File]::ReadAllText(
            (Join-Path -Path $script:Root -ChildPath 'doc/governance/rust-style.md'))
    }

    It 'names this file as the thing that enforces it' {
        $script:Document | Should-MatchString 'test/Rust\.Style\.Test\.ps1'
    }

    It 'states the same gate this file enforces' {
        $script:Document | Should-MatchString "over $script:MaximumFileLines lines"
    }
}

Describe 'ADR-0021: one edition, and the manifest knows which' {
    BeforeAll {
        $manifest =
        Get-XmipManifest -Path (Join-Path -Path $script:Root -ChildPath 'architecture.toml')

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
        [string]::IsNullOrWhiteSpace($script:Declared) | Should-BeFalse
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
        [string[]] $wrong = @(
            foreach ($file in $script:Crate) {
                [string] $text = [System.IO.File]::ReadAllText($file.FullName)

                if ($text -notmatch '(?m)^edition\s*=\s*"([^"]+)"') {
                    continue
                }

                if ($Matches[1] -ne $script:Declared) {
                    [string] $where = $file.FullName.Replace($script:Root, '').TrimStart('\', '/')

                    "$where is $($Matches[1])"
                }
            }
        )

        [string] $because = "the manifest declares $($script:Declared):`n$($wrong -join "`n")"

        $wrong.Count | Should-Be 0 -Because $because
    }

    It 'keeps every profile in the root manifest, and no workspace or profile in a member' {
        # One workspace (ADR-0016, amendment 2026-11-20): cargo reads a
        # profile in the workspace root alone and warns of one anywhere else,
        # and a member with a [workspace] of its own is no member.
        [string[]] $stray = @(
            foreach ($file in $script:Crate) {
                # The root's own, and a tool's folder at the root (a dot folder).
                [string] $relative = [IO.Path]::GetRelativePath($script:Root, $file.FullName)

                if ($relative -eq 'Cargo.toml' -or $relative.StartsWith('.')) {
                    continue
                }

                [string] $text = [System.IO.File]::ReadAllText($file.FullName)

                if ($text -match '(?m)^\[workspace\]' -or $text -match '(?m)^\[profile') {
                    $file.FullName.Replace($script:Root, '').TrimStart('\', '/')
                }
            }
        )

        $stray.Count | Should-Be 0 -Because ($stray -join "`n")
        [string] $config = Join-Path -Path $script:Root -ChildPath '.cargo/config.toml'
        [System.IO.File]::ReadAllText($config) | Should-NotMatchString '(?m)^\[profile'
    }

    It 'builds the estate at opt-level 1 with line tables, and measures in the optimized build' {
        # rust-style.md section 5b; ADR-0018, amendment 2026-11-20, amending
        # the owner's rule of 2026-11-01: the millisecond rule is measured on
        # the optimized build, `measured`; every other build compiles the
        # estate's own crates at 1 and every third party at 3.
        [string] $root =
        [System.IO.File]::ReadAllText((Join-Path -Path $script:Root -ChildPath 'Cargo.toml'))

        $root | Should-MatchString (
            '(?m)^\[profile\.dev\]\s*\r?\nopt-level = 1\s*\r?\ndebug = "line-tables-only"')
        $root | Should-MatchString '(?m)^\[profile\.dev\.package\."\*"\]\s*\r?\nopt-level = 3'
        $root | Should-MatchString (
            '(?m)^\[profile\.measured\]\s*\r?\ninherits = "release"\s*\r?\nopt-level = 3')
        $root | Should-MatchString '(?ms)^\[profile\.measured\][^\[]*^debug-assertions = true'

        [string] $runner = [System.IO.File]::ReadAllText(
            (Join-Path -Path $script:Root -ChildPath 'Xmip/Test-XmipMeasuredProgram.ps1'))
        $runner | Should-MatchString "\`$script:XmipMeasuredProfile = 'measured'"
    }
}

Describe 'ADR-0016: a crate takes what every crate shares from the root' {
    # Amendment 2026-11-27: a package value or a lint every crate says alike
    # is said once, in the root's [workspace.package] and [workspace.lints];
    # a crate writes its own only where it differs. One equal to the root's
    # is a copy.
    BeforeAll {
        <#
            .SYNOPSIS
            Each value line of the tables a pattern matches, as `table: line`,
            the table named without the prefix dropped; comments left out.

            .PARAMETER Path
            The manifest read.

            .PARAMETER Table
            The pattern a table's name matches.

            .PARAMETER Drop
            The prefix left off the table's name.
        #>
        function Get-XmipTestTableLine {
            [CmdletBinding()]
            [OutputType([string])]
            param(
                [Parameter(Mandatory)]
                [string] $Path,

                [Parameter(Mandatory)]
                [string] $Table,

                [Parameter()]
                [string] $Drop = ''
            )

            [string] $in = ''
            foreach ($line in [System.IO.File]::ReadLines($Path)) {
                [string] $bare = $line.Trim()
                if ($bare -match '^\[\[?([^\]]+)\]') {
                    $in = $Matches[1]
                    continue
                }
                if ($in -match $Table -and $bare -and -not $bare.StartsWith('#')) {
                    "$($in.Substring($Drop.Length)): $bare"
                }
            }
        }

        [hashtable] $shared = @{
            Path  = Join-Path -Path $script:Root -ChildPath 'Cargo.toml'
            Table = '^workspace\.(package|lints)'
            Drop  = 'workspace.'
        }
        [string[]] $script:Shared = @(Get-XmipTestTableLine @shared)
        [string[]] $script:Member = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param($Root)
                Get-XmipWorkspaceMember -Root $Root | ForEach-Object -MemberName Folder
            }
        )
    }

    It 'holds no package value or lint table a crate shares with the root' {
        [string] $lints = ($script:Shared -like 'lints*' | Sort-Object) -join "`n"
        [string[]] $copied = @(
            foreach ($folder in $script:Member) {
                [string] $path = Join-Path -Path $script:Root -ChildPath $folder, 'Cargo.toml'
                [string[]] $own = @(Get-XmipTestTableLine -Path $path -Table '^(package|lints)')

                [string[]] $same = @(
                    $own -like 'package: *' | Where-Object { $_ -in $script:Shared }
                )

                foreach ($line in $same) {
                    "$folder says $($line.Substring(9)), the root's"
                }

                if ((($own -like 'lints*' | Sort-Object) -join "`n") -eq $lints) {
                    "$folder says the root's lints"
                }
            }
        )

        $script:Shared | Should-ContainCollection @('lints.rust: unsafe_code = "forbid"')
        $copied | Should-BeCollection -Count 0 -Because (
            'a crate takes them with `version.workspace = true` and `[lints] workspace = true`')
    }
}
