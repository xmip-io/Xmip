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
    leaves a stamp in the project's obj folder naming the program it built,
    dated when the build started, so a file changed while it built is newer
    and builds again. The start is current when the program is there and no
    input is newer than the stamp: every file of each project in the
    project's ProjectReference closure, bin and obj aside, and every
    Directory.Build.props, Directory.Build.targets, Directory.Packages.props,
    global.json and NuGet.Config from each project's folder up to the estate
    root.

    Style: doc/governance/powershell-style.md
#>

Set-StrictMode -Version Latest

# The files MSBuild and dotnet read from a project's folder and every folder
# above it, which change a build without changing a project's own files.
[string[]] $script:XmipBuildSettingName = @(
    'Directory.Build.props', 'Directory.Build.targets', 'Directory.Packages.props'
    'global.json', 'NuGet.Config', 'nuget.config'
)

# The stamp's name in a project's obj folder.
[string] $script:XmipBuildStampName = 'xmip.program'


function Test-XmipBuildCurrent {
    <#
        .SYNOPSIS
            True when Output is there and no input of Project is newer than
            it; false otherwise, Write-Verbose naming the first newer input.

        .PARAMETER Project
            The project's folder, or its .csproj.

        .PARAMETER Output
            The file whose time is the build's: the stamp a build left.

        .PARAMETER Root
            The estate's root, where the walk up for build settings stops.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Project,

        [Parameter(Mandatory)]
        [string] $Output,

        [Parameter()]
        [string] $Root = (Get-XmipRepositoryRoot)
    )

    if (-not (Test-Path -LiteralPath $Output -PathType Leaf)) {
        Write-Verbose "not built: $Output is not there"
        return $false
    }

    [datetime] $built = [System.IO.File]::GetLastWriteTimeUtc($Output)
    [string[]] $folders = @(Get-XmipProjectClosure -Project $Project)
    [string[]] $settings = @(Get-XmipBuildSetting -Folder $folders -Root $Root)

    foreach ($setting in $settings) {
        if ([System.IO.File]::GetLastWriteTimeUtc($setting) -gt $built) {
            Write-Verbose "not current: $setting is newer than $Output"
            return $false
        }
    }

    foreach ($folder in $folders) {
        [string] $newer = Find-XmipNewerFile -Folder $folder -Since $built

        if (-not [string]::IsNullOrEmpty($newer)) {
            Write-Verbose "not current: $newer is newer than $Output"
            return $false
        }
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
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Project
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

    if (-not (Test-XmipBuildCurrent -Project $Project -Output $stamp)) {
        return ''
    }

    return $program.Trim()
}


function Set-XmipBuildStamp {
    <#
        .SYNOPSIS
            Leaves the stamp of a successful build in Project's obj folder:
            the program it made, dated when the build started.

        .PARAMETER Project
            The project's folder.

        .PARAMETER Program
            The program the build made.

        .PARAMETER Started
            When the build started, in UTC.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Project,

        [Parameter(Mandatory)]
        [string] $Program,

        [Parameter(Mandatory)]
        [datetime] $Started
    )

    [string] $stamp = Get-XmipBuildStampPath -Project $Project

    if (-not $PSCmdlet.ShouldProcess($stamp, "Stamp the build of $Program")) {
        return
    }

    $null = New-Item -ItemType Directory -Path (Split-Path -Path $stamp -Parent) -Force
    Set-Content -LiteralPath $stamp -Value $Program -NoNewline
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


function Get-XmipProjectFolder {
    <#
        .SYNOPSIS
            A project's folder, full, from the folder or its .csproj.

        .PARAMETER Project
            The project's folder, or its .csproj.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Project
    )

    [string] $full = [System.IO.Path]::GetFullPath($Project)

    if (Test-Path -LiteralPath $full -PathType Leaf) {
        return Split-Path -Path $full -Parent
    }

    return $full.TrimEnd([char[]] @('/', '\'))
}


function Get-XmipProjectClosure {
    <#
        .SYNOPSIS
            The folders of Project and every project it references, directly
            or through another, each once.

        .PARAMETER Project
            The project's folder, or its .csproj.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Project
    )

    $seen = [System.Collections.Generic.HashSet[string]]::new(
        [System.StringComparer]::OrdinalIgnoreCase)
    $pending = [System.Collections.Generic.Stack[string]]::new()
    $pending.Push((Get-XmipProjectFolder -Project $Project))

    while ($pending.Count -gt 0) {
        [string] $folder = $pending.Pop()

        if (-not $seen.Add($folder)) {
            continue
        }

        foreach ($referenced in @(Get-XmipProjectReference -Folder $folder)) {
            $pending.Push($referenced)
        }
    }

    return [string[]] @($seen)
}


function Get-XmipProjectReference {
    <#
        .SYNOPSIS
            The folders of the projects each .csproj in Folder references by
            ProjectReference, full; none where the folder holds no project.

        .PARAMETER Folder
            A project's folder.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Folder
    )

    [string[]] $found = @()

    if (-not (Test-Path -LiteralPath $Folder -PathType Container)) {
        return $found
    }

    foreach ($file in @(Get-ChildItem -LiteralPath $Folder -Filter '*.csproj' -File)) {
        [xml] $document = Get-Content -LiteralPath $file.FullName -Raw
        $references = $document.SelectNodes('//*[local-name()="ProjectReference"]')

        foreach ($reference in @($references)) {
            [string] $include = $reference.GetAttribute('Include').Replace('\', '/')
            [string] $joined = Join-Path -Path $Folder -ChildPath $include
            $found += Get-XmipProjectFolder -Project ([System.IO.Path]::GetFullPath($joined))
        }
    }

    return $found
}


function Get-XmipBuildSetting {
    <#
        .SYNOPSIS
            Every build settings file read by a project in Folder: each one
            named in $script:XmipBuildSettingName in a folder or any folder
            above it, up to Root where the folder is under it.

        .PARAMETER Folder
            The projects' folders.

        .PARAMETER Root
            The estate's root.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Folder,

        [Parameter(Mandatory)]
        [string] $Root
    )

    $found = [System.Collections.Generic.HashSet[string]]::new(
        [System.StringComparer]::OrdinalIgnoreCase)
    [string] $top = [System.IO.Path]::GetFullPath($Root).TrimEnd([char[]] @('/', '\'))

    foreach ($start in $Folder) {
        [string] $here = $start

        while (-not [string]::IsNullOrEmpty($here)) {
            # By name, never by listing: a folder above may be a temp folder
            # of thousands. Both spellings of NuGet's, for a case-sensitive
            # file system; one file on Windows, kept once.
            foreach ($name in $script:XmipBuildSettingName) {
                [string] $candidate = Join-Path -Path $here -ChildPath $name

                if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                    $null = $found.Add((Get-Item -LiteralPath $candidate).FullName)
                }
            }

            if ($here -eq $top) {
                break
            }

            $here = Split-Path -Path $here -Parent
        }
    }

    return [string[]] @($found)
}


function Find-XmipNewerFile {
    <#
        .SYNOPSIS
            The first file under Folder written after Since, bin and obj
            folders aside; empty where there is none.

        .PARAMETER Folder
            A project's folder.

        .PARAMETER Since
            The build's time, in UTC.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Folder,

        [Parameter(Mandatory)]
        [datetime] $Since
    )

    if (-not (Test-Path -LiteralPath $Folder -PathType Container)) {
        return ''
    }

    $pending = [System.Collections.Generic.Stack[string]]::new()
    $pending.Push($Folder)

    while ($pending.Count -gt 0) {
        [string] $here = $pending.Pop()

        foreach ($file in [System.IO.Directory]::EnumerateFiles($here)) {
            if ([System.IO.File]::GetLastWriteTimeUtc($file) -gt $Since) {
                return $file
            }
        }

        foreach ($child in [System.IO.Directory]::EnumerateDirectories($here)) {
            if ([System.IO.Path]::GetFileName($child) -notin @('bin', 'obj')) {
                $pending.Push($child)
            }
        }
    }

    return ''
}
