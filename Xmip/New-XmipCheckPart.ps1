<#
.SYNOPSIS
    One part of a run of the checks over a roll: made, said in words, tried and
    added to the run.

.DESCRIPTION
    A part is OK, FAILED or SKIPPED, with the reason in words (ADR-0028,
    amendment 2026-11-10; CONTRIBUTING.md: outcomes in words, never color
    alone). The run says each as it ends, its record keeps each, and
    Get-XmipTestResult -Suite Xmip.ReferenceEnvironment returns each in these
    same words.
    Trying a part and adding it to the run were in Test-XmipReferenceCheck.ps1
    until that file passed 400 lines, the same day.

    Style: doc/governance/powershell-style.md
#>


function New-XmipCheckPart {
    <#
        .SYNOPSIS
            One part's verdict: its name, OK, FAILED or SKIPPED, and why.

        .PARAMETER Name
            Coverage, Web, Desktop, Extension or Stop.

        .PARAMETER State
            OK, FAILED or SKIPPED.

        .PARAMETER Reason
            What the part found, in words.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Builds an object in memory; changes no state')]
    [CmdletBinding()]
    [OutputType('Xmip.CheckPart')]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [ValidateSet('OK', 'FAILED', 'SKIPPED')]
        [string] $State,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Reason
    )

    return [pscustomobject]@{
        PSTypeName = 'Xmip.CheckPart'
        Name       = $Name
        State      = $State
        Reason     = $Reason
    }
}


function Format-XmipCheckPart {
    <#
        .SYNOPSIS
            A part in words, its state first: "FAILED Web: <why>".

        .PARAMETER Part
            The part, from New-XmipCheckPart.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [PSObject] $Part
    )

    return "$($Part.State) $($Part.Name): $($Part.Reason)"
}


function Confirm-XmipCheckPart {
    <#
        .SYNOPSIS
            Runs one part's check and adds its verdict to the run: OK with
            what the check returned, FAILED with what it threw.

        .PARAMETER Run
            The run, from New-XmipReferenceCheckState.

        .PARAMETER Name
            The part.

        .PARAMETER Check
            What tries it: returns the reason it is OK, or throws why not.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.CheckPart')]
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Run,

        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [scriptblock] $Check
    )

    $Run['doing'] = $Name
    Write-XmipReferenceCheckRecord -Run $Run
    Write-Host -Object "== $Name"

    # Whatever the check throws is the part's FAILED, in the check's own words.
    $part = try {
        New-XmipCheckPart -Name $Name -State 'OK' -Reason ([string] (& $Check))
    }
    catch {
        New-XmipCheckPart -Name $Name -State 'FAILED' -Reason $_.Exception.Message
    }

    Add-XmipCheckPart -Run $Run -Part $part

    return $part
}


function Add-XmipCheckPart {
    <#
        .SYNOPSIS
            Adds a part's verdict to the run: said in words, audited and
            written into the record.

        .PARAMETER Run
            The run, from New-XmipReferenceCheckState.

        .PARAMETER Part
            The part, from New-XmipCheckPart.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Run,

        [Parameter(Mandatory)]
        [PSObject] $Part
    )

    [hashtable] $severity = @{ OK = 'Information'; SKIPPED = 'Warning'; FAILED = 'Error' }
    [string] $line = Format-XmipCheckPart -Part $Part
    $Run['parts'].Add($Part)
    Write-Host -Object $line

    [hashtable] $audited = @{
        Action   = 'Test-XmipReferenceCheck'
        Severity = $severity[$Part.State]
        Message  = $line
        Property = @{ Part = $Part.Name; State = $Part.State }
    }
    Write-XmipAudit @audited
    Write-XmipReferenceCheckRecord -Run $Run
}
