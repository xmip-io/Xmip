#requires -Version 7.7.0

<#
.SYNOPSIS
    Build once, start many: whether a .NET project's last build is still
    current, so a start runs what is built and builds only when something it
    is built from changed.

.DESCRIPTION
    The web operations tool and the Desktop operations app built on every
    start, and a build with nothing to do still cost 14 to 34 seconds for the
    web host and 108 for the Desktop app at Idle (measured 2026-12-05, the
    owner's demo run: *That will not cut it on demo time*). A successful build
    leaves a stamp in the project's obj folder, dated when the build started,
    naming the program it built and listing what it was built from. The start
    is current when the program is there, no input is newer than the stamp, so
    a file changed while it built builds again, and the inputs are the ones the
    stamp lists, so a file removed or added since builds again too, whatever
    its time says. The inputs are Get-XmipBuildInput's: the files of the
    project's ProjectReference closure, the build settings above them, and
    what the program ships that is built elsewhere, the runtime library first,
    which a start has cargo bring up to date before it asks
    (Build-XmipRuntimeLibrary -Fresh).

    Style: doc/governance/powershell-style.md
#>

Set-StrictMode -Version Latest

# The stamp's name in a project's obj folder.
[string] $script:XmipBuildStampName = 'xmip.program'


function Test-XmipBuildCurrent {
    <#
        .SYNOPSIS
            True when Output is there, no input of Project is newer than it
            and the inputs are the ones it lists; false otherwise,
            Write-Verbose saying why.

        .PARAMETER Project
            The project's folder, or its .csproj.

        .PARAMETER Output
            The stamp a build left: its time is the build's, and its second
            line lists what the build was built from (Get-XmipBuildListing).

        .PARAMETER Root
            The estate's root, where the walk up for build settings stops.

        .PARAMETER Shipped
            The files the program ships that are built elsewhere, the runtime
            library among them.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Project,

        [Parameter(Mandatory)]
        [string] $Output,

        [Parameter()]
        [string] $Root = (Get-XmipRepositoryRoot),

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Shipped = @()
    )

    if (-not (Test-Path -LiteralPath $Output -PathType Leaf)) {
        Write-Verbose "not built: $Output is not there"
        return $false
    }

    [datetime] $built = [System.IO.File]::GetLastWriteTimeUtc($Output)
    [string[]] $inputs = @(Get-XmipBuildInput -Project $Project -Root $Root -Shipped $Shipped)

    foreach ($path in $inputs) {
        if ([System.IO.File]::GetLastWriteTimeUtc($path) -gt $built) {
            Write-Verbose "not current: $path is newer than $Output"
            return $false
        }
    }

    [string[]] $stamped = @(Get-Content -LiteralPath $Output -TotalCount 2)

    if ($stamped.Count -lt 2 -or $stamped[1] -ne (Get-XmipBuildListing -File $inputs)) {
        Write-Verbose "not current: a file was removed or added since $Output was written"
        return $false
    }

    return $true
}


function Get-XmipCurrentBuild {
    <#
        .SYNOPSIS
            The program Project's last build made, when that build is current
            and the program is there; empty otherwise.

        .PARAMETER Project
            The project's folder.

        .PARAMETER Root
            The estate's root, where the walk up for build settings stops.

        .PARAMETER Shipped
            The files the program ships that are built elsewhere, the runtime
            library among them.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Project,

        [Parameter()]
        [string] $Root = (Get-XmipRepositoryRoot),

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Shipped = @()
    )

    [string] $stamp = Get-XmipBuildStampPath -Project $Project

    if (-not (Test-Path -LiteralPath $stamp -PathType Leaf)) {
        Write-Verbose "not built: no stamp at $stamp"
        return ''
    }

    [string] $program = (Get-Content -LiteralPath $stamp -TotalCount 1) -as [string]

    if ([string]::IsNullOrWhiteSpace($program) -or
        -not (Test-Path -LiteralPath $program.Trim() -PathType Leaf)) {
        Write-Verbose "not built: the stamp names no program that is there ('$program')"
        return ''
    }

    [hashtable] $asked = @{ Project = $Project; Output = $stamp; Root = $Root; Shipped = $Shipped }

    if (-not (Test-XmipBuildCurrent @asked)) {
        return ''
    }

    return $program.Trim()
}


function Get-XmipBuildListing {
    <#
        .SYNOPSIS
            What a build was built from, as the one line its stamp keeps: the
            SHA-256 of its inputs' full paths, sorted, so a file removed or
            added changes it.

        .PARAMETER File
            The build's inputs, Get-XmipBuildInput's.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $File
    )

    [string[]] $sorted = [string[]]::new($File.Count)
    $File.CopyTo($sorted, 0)
    [System.Array]::Sort($sorted, [System.StringComparer]::Ordinal)
    [byte[]] $text = [System.Text.Encoding]::UTF8.GetBytes(($sorted -join "`n"))

    return [System.Convert]::ToHexString([System.Security.Cryptography.SHA256]::HashData($text))
}


function Set-XmipBuildStamp {
    <#
        .SYNOPSIS
            Leaves the stamp of a successful build in Project's obj folder:
            the program it made and the listing of what it was built from,
            dated when the build started.

        .PARAMETER Project
            The project's folder.

        .PARAMETER Program
            The program the build made.

        .PARAMETER Started
            When the build started, in UTC.

        .PARAMETER Listing
            What the build was built from, taken before it started
            (Get-XmipBuildListing), so a file removed while it built is seen
            at the next start.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Project,

        [Parameter(Mandatory)]
        [string] $Program,

        [Parameter(Mandatory)]
        [datetime] $Started,

        [Parameter(Mandatory)]
        [string] $Listing
    )

    [string] $stamp = Get-XmipBuildStampPath -Project $Project

    if (-not $PSCmdlet.ShouldProcess($stamp, "Stamp the build of $Program")) {
        return
    }

    $null = New-Item -ItemType Directory -Path (Split-Path -Path $stamp -Parent) -Force
    Set-Content -LiteralPath $stamp -Value "$Program`n$Listing" -NoNewline
    [System.IO.File]::SetLastWriteTimeUtc($stamp, $Started)
}


function Get-XmipBuildStampPath {
    <#
        .SYNOPSIS
            Where a project's build stamp is: its obj folder, which a build
            owns and no input walk reads.

        .PARAMETER Project
            The project's folder, or its .csproj.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Project
    )

    [string] $folder = Get-XmipProjectFolder -Project $Project

    return Join-Path -Path $folder -ChildPath "obj/$script:XmipBuildStampName"
}
