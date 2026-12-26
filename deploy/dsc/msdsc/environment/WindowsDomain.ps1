# The remote action shared by DSC and Ansible. Windows PowerShell compatible.
function Set-WindowsDomain {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([bool])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseCompatibleCmdlets', '',
        Justification = 'Runs on the Windows machine that joins the domain, never elsewhere')]
    param(
        [Parameter(Mandatory)]
        [string] $Domain,

        [Parameter(Mandatory)]
        [bool] $Controller,

        [Parameter(Mandatory)]
        [pscredential] $Administrator
    )

    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $system = Get-CimInstance -ClassName Win32_ComputerSystem
    if ($system.PartOfDomain -and $system.Domain -ne $Domain) {
        throw 'REFUSED: this machine belongs to another domain.'
    }
    if ($Controller -and $system.DomainRole -lt 4) {
        if (-not $PSCmdlet.ShouldProcess($Domain, 'Create the forest')) { return $false }
        $null = Install-WindowsFeature -Name AD-Domain-Services, DNS -IncludeManagementTools
        [hashtable] $forest = @{
            DomainName                    = $Domain
            InstallDns                    = $true
            SafeModeAdministratorPassword = $Administrator.Password
            NoRebootOnCompletion          = $true
            Force                         = $true
        }
        $null = Install-ADDSForest @forest
    }
    elseif (-not $Controller -and -not $system.PartOfDomain) {
        if (-not $PSCmdlet.ShouldProcess($Domain, 'Join the domain')) { return $false }
        Add-Computer -DomainName $Domain -Credential $Administrator -Force
    }
    else {
        return $false
    }
    return $true
}
