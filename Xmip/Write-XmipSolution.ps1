#requires -PSEdition Core
#requires -Version 7.7.0

using namespace System.Collections.Generic

<#
.SYNOPSIS
    The estate's one .NET solution, Xmip.slnx at the root: every .NET project
    the estate's walk finds, each in the solution folder of the module that
    holds it.

.DESCRIPTION
    VS Code's C# extension opens a solution by itself where the workspace
    holds exactly one, and the one the estate held was the template's that
    `dotnet new` makes a module from (Xmip.Templates; ADR-0075), whose
    project names Xmip.Module at a placeholder that becomes a version only
    when the template is packed: the extension said the project supported no
    target framework and the placeholder no version, and the estate's own
    projects had no solution.
    The owner, 2026-12-10: *Solve it*. Sync-XmipEstate -Solution writes the
    root's, test/Solution.Test.ps1 holds it to what this writes, and
    .vscode/settings.json names it as the one to open.

    Style: doc/governance/powershell-style.md
#>


function Get-XmipSolutionProject {
    <#
        .SYNOPSIS
            Each .NET project the estate's walk finds (Find-XmipFile), which
            enters no `dotnet new` template's content: Path, from the root and
            `/`-separated, and Module, the path of the deepest module mounted
            around it, '' where the root holds it itself.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot
    )

    # Deepest first, so a technology's project is its own module's, not its
    # capability's.
    [string[]] $mount = @(
        Get-XmipSubmodule -Root $RepositoryRoot -Recurse |
            ForEach-Object { "$($_.Path)/" } |
            Sort-Object -Property Length -Descending
    )

    [IO.FileInfo[]] $found = @(
        Find-XmipFile -Path $RepositoryRoot -Filter $script:XmipDotnetProject
    )

    foreach ($project in $found) {
        [string] $relative = [IO.Path]::GetRelativePath($RepositoryRoot, $project.FullName)
        [string] $path = $relative.Replace([char] '\', [char] '/')
        [string[]] $around = @(
            $mount | Where-Object { $path.StartsWith($_, [StringComparison]::Ordinal) }
        )
        [string] $module = if ($around.Count -gt 0) { $around[0].TrimEnd('/') } else { '' }

        [pscustomobject]@{ Path = $path; Module = $module }
    }
}


function Get-XmipSolutionFolder {
    <#
        .SYNOPSIS
            The solution folders a module's path makes, each as a solution
            names it, `/`-enclosed: module/foundation/abi is /module/,
            /module/foundation/ and /module/foundation/abi/. None for ''.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Module
    )

    [string] $name = '/'

    foreach ($segment in @($Module.Split('/', [StringSplitOptions]::RemoveEmptyEntries))) {
        $name += "$segment/"
        $name
    }
}


function Get-XmipSolutionOrder {
    <#
        .SYNOPSIS
            Paths in the order a file tree shows them, segment by segment, so
            Xmip.Gui comes before Xmip.Gui.Test; ordinal, so no computer's
            culture orders them.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Path
    )

    # A separator below every character a name holds ends a shorter segment
    # first: what ordinal order does to the path itself puts `.` before `/`.
    [string[]] $sorted = [string[]] $Path.Clone()
    [string[]] $key = @($Path | ForEach-Object { $_.Replace([char] '/', [char] 0) })
    [Array]::Sort($key, $sorted, [StringComparer]::Ordinal)

    return $sorted
}


function Get-XmipSolutionText {
    <#
        .SYNOPSIS
            Xmip.slnx as the projects on disk make it: a solution folder for
            each module holding a project and for each folder above it, each
            project in its module's folder and the root's own after the
            folders, all in file-tree order, indented two spaces,
            `\n`-ended, with no XML declaration, as Visual Studio writes a
            solution.

        .PARAMETER RepositoryRoot
            The estate's root.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot
    )

    [string] $root = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($RepositoryRoot)
    [pscustomobject[]] $project = @(Get-XmipSolutionProject -RepositoryRoot $root)
    [HashSet[string]] $named = [HashSet[string]]::new([StringComparer]::Ordinal)

    foreach ($held in $project) {
        Get-XmipSolutionFolder -Module $held.Module | ForEach-Object { $null = $named.Add($_) }
    }

    [Text.StringBuilder] $text = [Text.StringBuilder]::new()
    [Xml.XmlWriter] $writer = [Xml.XmlWriter]::Create($text, (Get-XmipSolutionSetting))
    $writer.WriteStartElement('Solution')

    foreach ($folder in @(Get-XmipSolutionOrder -Path @($named))) {
        [string[]] $inside = @(
            $project | Where-Object { "/$($_.Module)/" -ceq $folder } | ForEach-Object { $_.Path }
        )
        $writer.WriteStartElement('Folder')
        $writer.WriteAttributeString('Name', $folder)
        Write-XmipSolutionProject -Writer $writer -Path $inside
        $writer.WriteEndElement()
    }

    [string[]] $own = @($project | Where-Object { '' -eq $_.Module } | ForEach-Object { $_.Path })
    Write-XmipSolutionProject -Writer $writer -Path $own
    $writer.WriteEndElement()
    $writer.Dispose()

    return $text.ToString() + "`n"
}


function Get-XmipSolutionSetting {
    <#
        .SYNOPSIS
            How the solution's XML is written: two spaces a level, a line
            feed, `\n`, between lines, and no declaration.
    #>
    [CmdletBinding()]
    [OutputType([Xml.XmlWriterSettings])]
    param()

    [Xml.XmlWriterSettings] $setting = [Xml.XmlWriterSettings]::new()
    $setting.Indent = $true
    $setting.IndentChars = '  '
    $setting.NewLineChars = "`n"
    $setting.NewLineHandling = [Xml.NewLineHandling]::Replace
    $setting.OmitXmlDeclaration = $true

    return $setting
}


function Write-XmipSolutionProject {
    <#
        .SYNOPSIS
            A Project element for each path, in file-tree order.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [Xml.XmlWriter] $Writer,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Path
    )

    foreach ($each in @(Get-XmipSolutionOrder -Path $Path)) {
        $Writer.WriteStartElement('Project')
        $Writer.WriteAttributeString('Path', $each)
        $Writer.WriteEndElement()
    }
}


function Write-XmipSolution {
    <#
        .SYNOPSIS
            Xmip.slnx written where it differs from what the projects on disk
            make: safe to run twice; with -WhatIf, said and not written.

        .PARAMETER RepositoryRoot
            The estate's root.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter()]
        [string] $RepositoryRoot = (Get-XmipRepositoryRoot)
    )

    # Resolved here, where .NET reads and writes the file: its current
    # directory is not PowerShell's.
    [string] $root = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($RepositoryRoot)
    [string] $text = Get-XmipSolutionText -RepositoryRoot $root
    [hashtable] $written = @{
        Path    = (Get-XmipEstateLayout -Root $root).Solution
        Content = [Text.UTF8Encoding]::new($false).GetBytes($text)
        What    = 'Solution'
    }

    Write-XmipChangedFile @written
}
