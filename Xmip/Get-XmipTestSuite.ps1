# A test suite carries a provider, exactly as a module does (ADR-0011), and
# the qualified form is the canonical one, what every surface prints, records
# and documents (ADR-0059, amendments 2026-09-20 and 2026-12-08). Xmip's own
# are three, one of each per installation and reserved: a module built into
# Xmip is Xmip's, under the AGPL, so its own tests are Xmip's
# (the owner, 2026-12-08: "there can be only one / installation"). Each is
# named by what it tests (ADR-0059, amendment 2026-12-30): System is the
# Reference Environment run in full: every node, Receive Location, Send Port
# and transport its file declares, and every surface over the run, as local
# processes or on machines as Start-XmipTest's -Process, -VirtualMachine and
# -Container choose (ADR-0028, amendments 2026-11-25 and 2026-12-08). Estate
# is the Pester suite under test/, the rules between modules and the memory of
# past defects, and Module the internal tests of the modules -Test names, as a
# landing verifies them (ADR-0028, amendment 2026-11-23, the second). The
# provider of a module loaded through the C ABI declares its own suites,
# <Provider>.Xmip.<Purpose>, signed (ADR-0061 clause 6;
# Read-XmipTestSuiteDeclaration). A bare name is refused, saying the name
# with its provider. Said once here, so no surface spells a name for itself.
#
# The provider Xmip's own suites are spelled with, and the middle word of a
# third party's: one constant.
[string] $script:XmipSuiteProvider = 'Xmip'
[string] $script:XmipSystemSuite = "$script:XmipSuiteProvider.Test.System"
[string] $script:XmipEstateSuite = "$script:XmipSuiteProvider.Test.Estate"
[string] $script:XmipModuleSuite = "$script:XmipSuiteProvider.Test.Module"

# Where a provider declares a suite of its own: one TOML file per suite in
# this directory, relative to the repository root. Xmip's own source is not
# edited to make room for a third party's suite — a file is dropped here.
[string] $script:XmipTestSuiteArea = 'test/suite'

function Get-XmipTestSuite {
    <#
        .SYNOPSIS
            Every test suite this estate knows, Xmip's own first: the name a
            caller gives -Suite, who provides it, and how it starts.

        .DESCRIPTION
            Xmip's own come first, with nothing declared, so the estate's own
            gate runs on a fresh clone: Xmip.Test.System, Xmip.Test.Estate
            and Xmip.Test.Module. An installation has one of each; a
            third party's tests of a module built in go back into them (the
            owner, 2026-12-08; ADR-0059, amendment 2026-12-08). A
            third party's own suite is <Provider>.Xmip.<Purpose>, declared in a
            signed TOML file under test/suite and read here
            (Read-XmipTestSuiteDeclaration). A declaration that is malformed
            or unsigned is REFUSED by name (ADR-0055) rather than skipped,
            because a suite that silently is not there is a test run nobody
            notices missing.

        .PARAMETER Path
            The directory of declarations. Defaults to test/suite under the
            repository. Nothing there, or no directory at all, means Xmip's
            own suites and no others.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestSuite')]
    param(
        [Parameter()]
        [string] $Path
    )

    [hashtable] $own = @{ Provider = $script:XmipSuiteProvider }
    New-XmipTestSuite @own -Name 'Test.System' -Kind 'roll'
    New-XmipTestSuite @own -Name 'Test.Estate' -Kind 'pester'
    New-XmipTestSuite @own -Name 'Test.Module' -Kind 'module' -ByName

    if ([string]::IsNullOrWhiteSpace($Path)) {
        [string] $root = Get-XmipRepositoryRoot
        $Path = Join-Path -Path $root -ChildPath $script:XmipTestSuiteArea
    }

    if (-not (Test-Path -LiteralPath $Path)) {
        return
    }

    # A provider's bad declaration is loud and is that provider's alone. It
    # was written to throw here, which read every declaration before any suite
    # was chosen — so one third party's typo refused the Pester suite and
    # stopped the estate's own gate. Nothing of another provider's may do
    # that: the broken one is warned about by name and is absent, so asking
    # for it refuses with the same words as a suite nobody declared, and
    # Xmip's own are unaffected (ADR-0055 clause 5; a warning is not silence).
    # The catch takes every failure on purpose: whatever a third party's file
    # does, malformed TOML or an unsigned claim, stays that file's.
    foreach ($file in @(Get-ChildItem -LiteralPath $Path -Filter '*.toml' -File)) {
        try {
            Read-XmipTestSuiteDeclaration -Path $file.FullName
        }
        catch {
            Write-Warning -Message ([string]$_.Exception.Message)
        }
    }
}

function New-XmipTestSuite {
    <#
        .SYNOPSIS
            One suite as the Xmip.TestSuite object every surface reads. The
            canonical spelling is Provider.Name for everyone, Xmip's own
            included — Xmip.Test.System, Xmip.Test.Estate — and a third
            party's Provider.Xmip.Purpose; a caller is matched against it
            without regard to case.

        .PARAMETER Provider
            Who publishes the suite. Xmip is Xmip itself (ADR-0059).

        .PARAMETER Name
            What the provider calls the suite: Test.System, Test.Estate,
            Test.Module; Xmip.<Purpose> for a third party's.

        .PARAMETER Kind
            How it starts: roll is the Reference Environment's detached roll
            and the checks over it (Start-XmipChosenRoll), pester is the
            estate's Pester files, module the landing's verification of its
            named modules (Start-XmipModuleSuite), command is a third
            party's own command.

        .PARAMETER Command
            The command that starts a provider's suite.

        .PARAMETER Source
            The declaration this came from; empty for Xmip's own.

        .PARAMETER ByName
            Started by its name alone, never by a pattern naming a group:
            Xmip.Test.Module, whose whole suite is every module verified as a
            landing verifies it.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Builds an object in memory; changes no state')]
    [CmdletBinding()]
    [OutputType('Xmip.TestSuite')]
    param(
        [Parameter(Mandatory)]
        [string] $Provider,

        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [ValidateSet('roll', 'pester', 'module', 'command')]
        [string] $Kind,

        [Parameter()]
        [string] $Command = '',

        [Parameter()]
        [string] $Source = '',

        [Parameter()]
        [switch] $ByName
    )

    # Every suite is spelled <Provider>.<Name>, Xmip's own included: the slot
    # a third party needs is only obviously there when Xmip fills its own,
    # and Xmip is the reserved provider that fills it here (ADR-0011;
    # ADR-0059, amendments 2026-09-20 and 2026-12-08).
    [string] $canonical = "$Provider.$Name"

    return [PSCustomObject]@{
        PSTypeName = 'Xmip.TestSuite'
        Name       = $canonical
        Provider   = $Provider
        Suite      = $Name
        Kind       = $Kind
        Command    = $Command
        Source     = $Source
        ByName     = [bool] $ByName
    }
}

function Get-XmipNamedTestSuite {
    <#
        .SYNOPSIS
            The suites a caller named, in the order Get-XmipTestSuite returns
            them, and nothing when the name or pattern matches none. The one
            place that decides what a name means, so a refusal and a run can
            never disagree about it.

        .DESCRIPTION
            A name is matched against the canonical <Provider>.<Name> alone:
            a bare name names no suite, Xmip's own included (ADR-0059,
            amendment 2026-12-08), and Get-XmipTestSuiteRefusal says the name
            with its provider. Case never matters, here or anywhere.

            The match is a wildcard, as -Test's is and as Get-XmipTestNode
            -Name's is (the owner, 2026-09-19: "Filter the -Suite as the -Test
            parameter"), so -Suite * is every suite this estate knows but
            those started by name alone and -Suite *System the Reference Environment.
            A literal name holds no wildcard character and selects exactly one
            suite, so nothing an operator typed before this means anything
            else now. A suite started by name alone (ByName, New-XmipTestSuite)
            is never selected by a pattern, so -Suite * means what it meant
            before such a suite came (2026-11-10).

        .PARAMETER Name
            The suite a caller asked for: a name, or a pattern naming a group.

        .PARAMETER Known
            The suites there are, from Get-XmipTestSuite.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestSuite')]
    param(
        [Parameter(Mandatory)]
        [SupportsWildcards()]
        [string] $Name,

        [Parameter()]
        [AllowEmptyCollection()]
        [object[]] $Known = @()
    )

    [bool] $pattern = [System.Management.Automation.WildcardPattern]::ContainsWildcardCharacters(
        $Name)

    return $Known | Where-Object {
        -not ($pattern -and [bool] $_.ByName) -and $_.Name -like $Name
    }
}

function Get-XmipTestSuiteRefusal {
    <#
        .SYNOPSIS
            Why a suite name cannot be run, or the empty string when it can.
            Pure: it starts nothing and reads nothing but the suites it is
            given, so a refusal can be asserted without a run.

        .DESCRIPTION
            One voice for both, because -Suite is a filter now: a name that
            names no suite and a pattern that matches none are the same fault
            and are refused in the same words, naming what was given and the
            suites there are (ADR-0055 clause 2; ADR-0059, amendment
            2026-09-19). Said here and not at the parameter: a
            ValidatePattern refuses correctly and PowerShell wraps it, so the
            operator reads "Cannot validate argument on parameter 'Suite'"
            first and the estate's words second, which reads as the framework
            complaining rather than Xmip refusing (the owner, 2026-09-19).
            Nothing has started either way — this is the first thing the
            cmdlet does.

        .PARAMETER Name
            The suite a caller asked for: a name, or a pattern naming a group.

        .PARAMETER Known
            The suites there are, from Get-XmipTestSuite.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [SupportsWildcards()]
        [string] $Name,

        [Parameter()]
        [AllowEmptyCollection()]
        [object[]] $Known = @()
    )

    if (@(Get-XmipNamedTestSuite -Name $Name -Known $Known).Count -gt 0) {
        return ''
    }

    [string] $there = $Known | Join-String -Property Name -Separator ', '

    [string] $area = $script:XmipTestSuiteArea
    [string] $shape = "<Provider>.$script:XmipSuiteProvider.<Purpose>"

    # A bare name is refused saying the names it could have meant, each with
    # its provider (the owner, 2026-12-08).
    if ($Name -notmatch '\.' -and $Name -notmatch '[*?\[]') {
        [string[]] $meant = @(
            $Known | Where-Object { $_.Name -like "*.$Name" } | ForEach-Object -Process { $_.Name }
        )
        [string] $right = ($meant.Count -gt 0) ?
        "Say $($meant -join ' or ')." : "The suites are $there."

        return ("REFUSED. $Name is a bare name: a suite is named with its provider, " +
            "<Provider>.<Name>, Xmip's own as Xmip.Test.<Name>. $right")
    }

    # A pattern matches and a name is called: an operator who typed Nope*
    # is not told that no suite is called Nope*, which would read as a
    # spelling complaint about something he never spelled.
    [type] $wild = [System.Management.Automation.WildcardPattern]
    [bool] $pattern = $wild::ContainsWildcardCharacters($Name)
    [string] $how = $pattern ? 'matches' : 'is called'

    # A pattern that would have reached a suite started by name alone says
    # so, rather than reading as a misspelling of it.
    [string[]] $alone = @(
        $Known | Where-Object { $pattern -and [bool] $_.ByName -and $_.Name -like $Name } |
            ForEach-Object { $_.Name }
    )
    [string] $named = if ($alone.Count -gt 0) {
        " $($alone -join ', ') is started by its name alone, never by a pattern."
    }

    return ("REFUSED. No test suite $how $Name.$named The suites are $there. " +
        "A third party's own suite is $shape, declared under $area and signed " +
        '— provider, purpose and the command that starts it.')
}

function Test-XmipWholeSuite {
    <#
        .SYNOPSIS
            Whether a run was asked for the whole suite rather than named
            tests. The one place that decides it, for every suite and every
            provider (the owner, 2026-09-19: -Suite with -Test excluded means
            run all tests in the test suite).

        .DESCRIPTION
            The roll and the Pester suite both did this already and did it
            by two unrelated accidents — an unset XMIP_SYSTEM_TEST_SCENARIOS
            that the roll reads as every scenario, and an empty -Test that
            Pester reads as every file. Two behaviors that happen to agree are
            not a rule; this is the rule, and all three branches ask it.

        .PARAMETER Test
            The tests the caller named. Nothing named is the whole suite.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter()]
        [AllowNull()]
        [AllowEmptyCollection()]
        [string[]] $Test = @()
    )

    [string[]] $named = @(
        $Test | Where-Object { -not [string]::IsNullOrWhiteSpace($_) -and $_ -ne '*' }
    )

    return $named.Count -eq 0
}

function Expand-XmipTestName {
    <#
        .SYNOPSIS
            The tests a pattern names, from the tests a suite has.

        .DESCRIPTION
            Wildcards, never regular expressions (ADR-0059). The estate
            already chose them once — Get-XmipTestNode -Name is
            [SupportsWildcards()] and matches with -like — and they are
            PowerShell's own convention, so a parameter that takes them says
            so in its help. The two also disagree about a dot: Rust.Style is a
            real test of Xmip.Test.Estate, and a regular expression would match
            RustXStyle with it, while a wildcard reads the dot as the dot an
            operator typed.

            A pattern that matches nothing is REFUSED, naming the pattern and
            the tests there are (ADR-0055). A run that quietly selected no
            test would finish with nothing failing, which reads as success.

        .PARAMETER Test
            The patterns the caller gave. Order is kept and a test named
            twice is run once.

        .PARAMETER Known
            The tests the suite has.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter()]
        [AllowEmptyCollection()]
        [SupportsWildcards()]
        [string[]] $Test = @(),

        [Parameter(Mandatory)]
        [string[]] $Known
    )

    # The loop's own output, a test named twice kept once where it came first.
    [string[]] $chosen = @(
        @(
            foreach ($pattern in $Test) {
                [string[]] $found = @($Known | Where-Object { $_ -like $pattern })

                if ($found.Count -eq 0) {
                    throw [System.ArgumentException]::new("REFUSED. No test matches $pattern. " +
                        "The tests are $($Known -join ', ').")
                }

                $found
            }
        ) | Select-Object -Unique
    )

    return [string[]] $chosen
}

# What -Suite and -Test complete to is Get-XmipTestChoice.ps1 (2026-11-10).
