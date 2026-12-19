<#
.SYNOPSIS
    Prepares the prerequisite reader without silently bootstrapping from the internet.
#>
function Initialize-XmipPrerequisiteReader {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '',
        Justification = 'The public command supplies its ShouldProcess through Caller')]
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [switch] $Install,

        [switch] $Online,

        [Parameter(Mandatory)]
        [System.Management.Automation.PSCmdlet] $Caller
    )

    if (-not (Get-Module -ListAvailable -Name PSToml)) {
        if (-not $Online) {
            throw [System.InvalidOperationException]::new(
                'REFUSED: PSToml is missing. Supply the screened module on PSModulePath, ' +
                'or explicitly permit acquisition with -Install -Online.')
        }
        if (-not $Install) {
            Write-Warning -Message 'MISSING: PSToml. Re-run with -Install -Online.'
            return $false
        }
        if (-not $Caller.ShouldProcess('PSToml', 'Install from the PowerShell Gallery')) {
            return $false
        }
        [hashtable] $resource = @{
            Name            = 'PSToml'
            Repository      = 'PSGallery'
            Scope           = 'CurrentUser'
            TrustRepository = $true
            AcceptLicense   = $true
        }
        Install-PSResource @resource
    }
    Import-XmipToml
    return $true
}
