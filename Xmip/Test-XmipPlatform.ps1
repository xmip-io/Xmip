<#
.SYNOPSIS
    Running the platform repository's own tests during a landing, and how
    Pester is told to find them.

.DESCRIPTION
    Apart from Test-XmipChangeTree.ps1 since 2026-10-13, when the landing's
    progress line would have taken that file past the 400 lines the estate
    allows a file. Get-XmipPesterConfiguration was in Test-XmipDotnetModule.ps1
    until 2026-12-09, when that file reached the same 400.

    Style: doc/governance/powershell-style.md
#>


function Test-XmipPlatform {
    <#
        .SYNOPSIS
            Runs the platform repository's own tests, every file of test/, in a
            fresh pwsh, and says whether they passed.

        .DESCRIPTION
            A change to the root — the landing scripts and their tests among it —
            went straight to the pin step unverified (an external review,
            2026-10-05).
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot
    )

    Write-Host -Object '== the platform repository (test/)' -ForegroundColor Cyan

    [string] $tests = Join-Path -Path $RepositoryRoot -ChildPath 'test'
    [string] $manifest = Join-Path -Path $PSScriptRoot -ChildPath 'Xmip.psd1'

    # Xmip.Test.Estate's own Pester configuration — its *.Test.ps1 names
    # among it — never a second one written here.
    [scriptblock] $run = {
        param([string] $Manifest, [string] $Path)

        Import-Module -Name $Manifest
        [PesterConfiguration] $configuration = & (Get-Module -Name Xmip) {
            param([string] $Path) Get-XmipPesterConfiguration -Path $Path
        } $Path
        $configuration.Run.Exit = $true
        $configuration.Output.Verbosity = 'Normal'
        Invoke-Pester -Configuration $configuration
    }

    # The exit code is the verdict returned, an answer (powershell-style.md 5a).
    $PSNativeCommandUseErrorActionPreference = $false
    & pwsh -NoProfile -Command $run -args $manifest, $tests 2>&1 |
        ForEach-Object { Write-Host -Object $_ }

    return $LASTEXITCODE -eq 0
}


<#
    .SYNOPSIS
    How Pester is told to find the estate's tests.

    .DESCRIPTION
    A test file is named for what it defines, in the singular, like every
    other file in the estate: `Allocation.Test.ps1` is the allocation test.
    Pester's own discovery pattern is the plural `*.Tests.ps1`, so the estate
    tells Pester its extension here rather than bending its files to the
    tool (the owner's ruling, 2026-09-11). Every run goes through this, so
    nothing discovers a different set.

    Pester 5's `Should -Be` is switched off: every test asserts with Pester
    6's `Should-*` commands, and an old form fails rather than slipping back
    in (powershell-style.md 5a; ADR-0021, amendment 2026-12-09).
#>
function Get-XmipPesterConfiguration {
    [CmdletBinding()]
    [OutputType('PesterConfiguration')]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    $configuration = New-PesterConfiguration

    $configuration.Run.Path = $Path
    $configuration.Run.TestExtension = '.Test.ps1'
    $configuration.Run.PassThru = $true
    $configuration.Output.Verbosity = 'None'
    $configuration.Should.DisableV5 = $true

    return $configuration
}
