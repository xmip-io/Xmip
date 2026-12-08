#requires -PSEdition Core
#requires -Version 7.7.0

<#
.SYNOPSIS
    Which of Start-XmipTest's switches each of Xmip's own suites takes, and
    the words refusing the rest.

.DESCRIPTION
    One table for all of them since 2026-11-10, when a suite with a switch of
    its own, -Tester, joined the roll and the Pester suite (ADR-0028,
    amendment 2026-11-10); -Tester is the Reference Environment's since
    2026-12-08, its Web check's (amendment 2026-12-08). Until 2026-11-10 a
    list of the roll's switches refused them on the Pester suite and nothing
    refused anything on the roll. Start-XmipTest refuses through
    Get-XmipSuiteSwitchRefusal for the one suite named, and a group drops
    through Get-XmipSuiteSwitchForeign for each suite a pattern chose.

    Style: doc/governance/powershell-style.md
#>


# Which of Start-XmipTest's switches each kind of Xmip's own suites takes
# beside -Suite: roll is Core.ReferenceEnvironment, pester Core.Core,
# internal Core.Internal. -ComputerName is the internal tests' alone,
# Core.Core's and Core.Internal's: they run on another computer
# (Start-XmipTestOnComputer). -Process, -VirtualMachine and -Container are
# the roll's: as local processes, on virtual machines, or as containers
# (ADR-0028, amendment 2026-11-25), and -Tester its Web check's.
# A provider's command is handed everything (Start-XmipProviderSuite). A
# switch belongs to the first kind listed that takes it.
[System.Collections.Specialized.OrderedDictionary] $script:XmipSuiteSwitch = [ordered]@{
    roll     = @(
        'Stress', 'Test', 'Rounds', 'Duration', 'TimeFactor', 'Nodes', 'NodeRole', 'NodeCapability'
        'LoadBytes', 'Path', 'PassThru', 'Tester', 'Process', 'VirtualMachine', 'Container'
    )
    pester   = @('Test', 'Path', 'ComputerName')
    internal = @('Test', 'ComputerName')
}

function Get-XmipSuiteSwitchForeign {
    <#
        .SYNOPSIS
            The switches given that a kind of Xmip's own suites does not take,
            -Suite and PowerShell's common parameters never among them. Pure.

        .PARAMETER Kind
            roll, pester or internal.

        .PARAMETER Bound
            What Start-XmipTest was called with.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('roll', 'pester', 'internal')]
        [string] $Kind,

        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Bound
    )

    [string[]] $common = @(
        [System.Management.Automation.Cmdlet]::CommonParameters
        [System.Management.Automation.Cmdlet]::OptionalCommonParameters
        'Suite'
    )

    return [string[]] @(
        $Bound.Keys | Where-Object {
            $_ -notin $common -and $_ -notin $script:XmipSuiteSwitch[$Kind]
        }
    )
}

function Get-XmipSuiteSwitchRefusal {
    <#
        .SYNOPSIS
            Why a suite of Xmip's own refuses the switches it was given, or
            the empty string when it takes them all. Pure.

        .DESCRIPTION
            Each switch is said with the suite it belongs to: "-Stress belong
            to Core.ReferenceEnvironment, not Core.Core." Refused before anything
            starts, as every refusal of Start-XmipTest is (ADR-0055 clause 2).

        .PARAMETER Kind
            roll, pester or internal.

        .PARAMETER Bound
            What Start-XmipTest was called with.

        .PARAMETER Chosen
            The suite chosen, as the refusal names it; omitted, the kind's.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('roll', 'pester', 'internal')]
        [string] $Kind,

        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Bound,

        [Parameter()]
        [string] $Chosen = ''
    )

    [hashtable] $suite = @{
        roll     = $script:XmipReferenceEnvironmentSuite
        pester   = "$script:XmipCoreSuite and $script:XmipInternalSuite"
        internal = $script:XmipInternalSuite
    }
    [string] $not = if ($Chosen -ne '') { $Chosen } else { $suite[$Kind] }
    [string[]] $foreign = @(Get-XmipSuiteSwitchForeign -Kind $Kind -Bound $Bound)
    [string[]] $said = @(
        foreach ($owner in @($script:XmipSuiteSwitch.Keys)) {
            [string[]] $owned = @(
                $foreign | Where-Object { $_ -in $script:XmipSuiteSwitch[$owner] }
            )
            $foreign = @($foreign | Where-Object { $_ -notin $owned })

            if ($owned.Count -gt 0) {
                "-$($owned -join ', -') belong to $($suite[$owner]), not $not."
            }
        }
    )

    if ($said.Count -eq 0) {
        return ''
    }

    return "REFUSED. $($said -join ' ')"
}
