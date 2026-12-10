<#
.SYNOPSIS
    What a .NET project's build is built from: the inputs a start holds the
    last build's stamp against (Test-XmipBuildCurrent).

.DESCRIPTION
    Every file of each project in the project's ProjectReference closure, bin
    and obj aside; every build settings file read from each project's folder
    up to the estate root, Directory.Build.props and the rest, which change a
    build without changing a project's own files; and each file the program
    ships that is built elsewhere: the runtime library, xmip_core_operate,
    which Xmip.Operate.csproj copies from where cargo builds and no walk of
    the projects finds. Without it a change to the Rust alone left a start
    running bin's old library (the estate code review of 2026-12-06: the
    demo would have shown the Topology as it was before).

    Style: doc/governance/powershell-style.md
#>

using namespace System.Collections.Generic


# The files MSBuild, the compiler and dotnet read from a project's folder and
# every folder above it, which change a build without changing a project's own
# files. application.globalconfig is the estate root's, which
# Directory.Build.targets hands an application, a user interface and a test.
[string[]] $script:XmipBuildSettingName = @(
    'Directory.Build.props', 'Directory.Build.targets', 'Directory.Packages.props'
    'global.json', 'NuGet.Config', 'nuget.config'
    '.globalconfig', 'application.globalconfig', '.editorconfig'
)


function Get-XmipBuildInput {
    <#
        .SYNOPSIS
            Every input of Project's build, by its full path, each once.

        .PARAMETER Project
            The project's folder, or its .csproj.

        .PARAMETER Root
            The estate's root, where the walk up for build settings stops.

        .PARAMETER Shipped
            The files the program ships that are built elsewhere, the runtime
            library among them; one that is not there is no input.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Project,

        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Shipped = @()
    )

    [HashSet[string]] $found = [HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    [string[]] $folders = @(Get-XmipProjectClosure -Project $Project)

    foreach ($folder in $folders) {
        $found.UnionWith([string[]] @(Get-XmipFolderFile -Folder $folder))
    }

    $found.UnionWith([string[]] @(Get-XmipBuildSetting -Folder $folders -Root $Root))

    foreach ($built in @($Shipped | Where-Object { -not [string]::IsNullOrEmpty($_) })) {
        if (Test-Path -LiteralPath $built -PathType Leaf) {
            $null = $found.Add([System.IO.Path]::GetFullPath($built))
        }
    }

    return [string[]] @($found)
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

    [HashSet[string]] $seen = [HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    [Stack[string]] $pending = [Stack[string]]::new()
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

    if (-not (Test-Path -LiteralPath $Folder -PathType Container)) {
        return [string[]] @()
    }

    return [string[]] @(
        foreach ($file in @(Get-ChildItem -LiteralPath $Folder -Filter '*.csproj' -File)) {
            [xml] $document = Get-Content -LiteralPath $file.FullName -Raw
            $references = $document.SelectNodes('//*[local-name()="ProjectReference"]')

            foreach ($reference in @($references)) {
                [string] $include = $reference.GetAttribute('Include').Replace('\', '/')
                [string] $joined = Join-Path -Path $Folder -ChildPath $include
                Get-XmipProjectFolder -Project ([System.IO.Path]::GetFullPath($joined))
            }
        }
    )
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

    [HashSet[string]] $found = [HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    [string] $top = [System.IO.Path]::GetFullPath($Root).TrimEnd([char[]] @('/', '\'))

    foreach ($start in $Folder) {
        [string] $here = $start

        while (-not [string]::IsNullOrEmpty($here)) {
            # By name, never by listing: a folder above may be a temp folder
            # of thousands. Both spellings of NuGet's, for a case-sensitive
            # file system; one file on Windows, kept once. -Force, for a
            # name that starts with a dot is a hidden file on Linux and macOS.
            foreach ($name in $script:XmipBuildSettingName) {
                [string] $candidate = Join-Path -Path $here -ChildPath $name

                if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                    $null = $found.Add((Get-Item -LiteralPath $candidate -Force).FullName)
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


function Get-XmipFolderFile {
    <#
        .SYNOPSIS
            Every file under Folder, bin and obj folders aside, which the
            build writes; none where the folder is not there.

        .PARAMETER Folder
            A project's folder.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Folder
    )

    if (-not (Test-Path -LiteralPath $Folder -PathType Container)) {
        return [string[]] @()
    }

    # A list, not an assigned loop: AddRange takes each folder's files in one call.
    [List[string]] $found = [List[string]]::new()
    [Stack[string]] $pending = [Stack[string]]::new()
    $pending.Push($Folder)

    while ($pending.Count -gt 0) {
        [string] $here = $pending.Pop()
        $found.AddRange([System.IO.Directory]::EnumerateFiles($here))

        foreach ($child in [System.IO.Directory]::EnumerateDirectories($here)) {
            if ([System.IO.Path]::GetFileName($child) -notin @('bin', 'obj')) {
                $pending.Push($child)
            }
        }
    }

    return [string[]] $found.ToArray()
}
