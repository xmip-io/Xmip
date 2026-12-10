<#
.SYNOPSIS
    One act pressed over a roll's node, as the Desktop and Web checks press
    it.

.DESCRIPTION
    The demo shows acts from the Desktop and the Web, so their checks prove
    an act is taken over the surface both follow, the roll's monitoring node
    at its local endpoint (ADR-0028, amendment 2026-12-09): a resume of that
    node asked through Xmip.Surface, the library both apps act through,
    written to Xmip Storage at the node's door and taken by the node
    (ADR-0014, amendments 2026-11-13 and 2026-12-09), must come back Taken
    or Asked. A node that is not paused is resumed without a change to what
    it runs, so the roll goes on as it was.

    Style: doc/governance/powershell-style.md
#>


function Test-XmipRollAct {
    <#
        .SYNOPSIS
            Resumes a roll's node over its local endpoint and returns what
            came of it in words; throws where the node or the surface refused
            it.

        .PARAMETER Node
            The node, as Get-XmipRollNode returns it: its Scope and Endpoint.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [pscustomobject] $Node
    )

    Import-XmipOperatorModule
    # Where the roll's nodes keep their local endpoints on Linux and macOS.
    Initialize-XmipRuntimeDirectory

    # SilentlyContinue, not Ignore: Ignore would leave -ErrorVariable empty,
    # and the refusal is said in the words the error carries.
    [hashtable] $asked = @{
        Local         = $Node.Endpoint
        Scope         = $Node.Scope
        Confirm       = $false
        ErrorAction   = 'SilentlyContinue'
        ErrorVariable = 'failure'
        WarningAction = 'SilentlyContinue'
    }
    $failure = $null
    $operation = @(Resume-XmipScope @asked) | Select-Object -First 1

    if ($null -eq $operation) {
        [string] $why = ($failure) ? $failure[0].Exception.Message : 'no answer'

        throw [System.InvalidOperationException]::new(
            "a resume of $($Node.Scope) pressed over $($Node.Endpoint) was refused: " + $why)
    }

    return ("a resume of $($Node.Scope) pressed over $($Node.Endpoint) came back " +
        "$($operation.Outcome): $($operation.Result)")
}
