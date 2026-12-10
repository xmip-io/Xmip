<#
.SYNOPSIS
    One line of what Install-XmipPrerequisite found.

.DESCRIPTION
    Style: doc/governance/powershell-style.md
#>


function New-XmipPrerequisiteResult {
    <#
        One line of what Install-XmipPrerequisite found: the prerequisite,
        its status in words, and what was found or what to run.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Builds an object in memory; changes no state')]
    [CmdletBinding()]
    [OutputType('Xmip.Prerequisite')]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [string] $Status,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Detail = ''
    )

    return [pscustomobject]@{
        PSTypeName = 'Xmip.Prerequisite'
        name       = $Name
        status     = $Status
        detail     = $Detail
    }
}
