<#
.SYNOPSIS
    The size of a site's program, held to what its site says it is (problem
    740): what a change adds is seen in the change that adds it.

.DESCRIPTION
    Style: doc/governance/powershell-style.md
#>


function Test-XmipSiteSize {
    <#
        .SYNOPSIS
            Builds xmip-service as it ships, for each site that says how large
            it is on this platform, and holds it to that: each site it does
            not hold as Xmip.PartFailure, and nothing where all do.

        .DESCRIPTION
            A site says the size under `[size]`, by platform, in megabytes of
            a million bytes: `linux-x64 = 41.2`. Larger, the change says why
            by raising the number beside the technologies that make it;
            smaller, by lowering it, so the next growth is measured from
            there.

        .PARAMETER RepositoryRoot
            The estate's root.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.PartFailure')]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot
    )

    [string[]] $release = @('--release')
    $binary = Get-XmipPackageBinary -Root $RepositoryRoot -CargoArgument $release
    [string] $system = if ($IsWindows) { 'windows' } elseif ($IsMacOS) { 'macos' } else { 'linux' }
    [string] $platform = "$system-$($binary.Architecture)"
    [string] $file = (
        Get-XmipPackageProgram | Where-Object -Property Kind -EQ -Value 'Service').File
    [string] $program = Join-Path -Path $binary.Target -ChildPath "$($binary.Folder)/$file"
    $manifest = Get-XmipManifest -Path (Get-XmipEstateLayout -Root $RepositoryRoot).Manifest
    [string] $sites = Join-Path -Path $RepositoryRoot -ChildPath $script:XmipSiteDirectory

    foreach ($site in @(Get-ChildItem -LiteralPath $sites -Filter '*.xmip' -File)) {
        $size = Get-TomlValue -Node (Read-XmipToml -Path $site.FullName) -Name 'size' -Default @{}
        [double] $said = Get-TomlValue -Node $size -Name $platform -Default 0

        if ($said -eq 0) {
            continue
        }

        Write-Host -Object "   the size of $($site.BaseName)..." -ForegroundColor DarkGray
        [hashtable] $asked = @{
            Root = $RepositoryRoot; Site = $site.FullName; Manifest = $manifest
            CargoArgument = $release
        }
        $ran = Invoke-XmipTool -Tool cargo -Argument (Resolve-XmipSite @asked).Argument
        [string] $wrong = if ($ran.Passed) {
            [System.IO.FileInfo] $built = [System.IO.FileInfo]::new($program)
            Get-XmipSiteSizeWrong -Said $said -Built ($built.Length / 1e6)
        }
        else {
            "it did not build: $(@($ran.Telling) -join ' | ')"
        }

        if ($wrong) {
            [hashtable] $failure = @{
                Module  = '.'
                Test    = "the size of site $($site.BaseName)"
                Message = "$wrong ($($site.Name), [size] $platform)"
            }
            New-XmipPartFailure @failure
        }
    }
}


function Get-XmipSiteSizeWrong {
    <#
        .SYNOPSIS
            Why a program of Built megabytes is not the Said a site says, or
            nothing where it is within a quarter of a megabyte of it.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [double] $Said,

        [Parameter(Mandatory)]
        [double] $Built
    )

    [string] $now = $Built.ToString('0.0', [cultureinfo]::InvariantCulture)
    [string] $was = $Said.ToString('0.0', [cultureinfo]::InvariantCulture)

    if ($Built - $Said -gt 0.25) {
        return "xmip-service is $now MB, and its site says $was. Find what made it larger; " +
        'where it is worth it, say the new size there'
    }

    if ($Said - $Built -gt 0.25) {
        return "xmip-service is $now MB, smaller than the $was its site says: say so there"
    }

    return ''
}
