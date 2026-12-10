<#
.SYNOPSIS
    Every source file the estate holds, with production and test lines
    counted apart.

.DESCRIPTION
    There was one line counter in the estate and it lived inside
    `test/Rust.Style.Test.ps1`'s `BeforeAll`, where nothing else could reach
    it. The estate map needs the same number, and a second counter would
    disagree with the first within a week — which is the whole of ADR-0020
    clause 5. So the counter moves here and the test calls it.

    Style: doc/governance/powershell-style.md
#>

# What the estate writes, and nothing else, each language by its files'
# extensions: Counted, those whose lines are weighed as code (the estate map,
# the style gates); Formatter, what formats it as Visual Studio's and VS
# Code's Format Document do (Format-XmipSource; ADR-0021, amendment
# 2026-12-09). A language is added here when the estate starts writing it,
# not before. Razor, SQL and the XML of .NET's projects have no formatter yet
# (open problems), so they are not here.
[System.Collections.Specialized.OrderedDictionary] $script:XmipLanguage = [ordered]@{
    Rust       = @{ Extension = @('.rs'); Counted = @('.rs'); Formatter = 'rustfmt' }
    'C#'       = @{ Extension = @('.cs'); Counted = @('.cs'); Formatter = 'dotnet' }
    PowerShell = @{
        Extension = @('.ps1', '.psm1', '.psd1')
        Counted   = @('.ps1')
        Formatter = 'PSScriptAnalyzer'
    }
    TypeScript = @{ Extension = @('.ts'); Counted = @(); Formatter = 'dprint' }
    JSON       = @{ Extension = @('.json'); Counted = @(); Formatter = 'dprint' }
    CSS        = @{ Extension = @('.css'); Counted = @(); Formatter = 'dprint' }
    TOML       = @{ Extension = @('.toml'); Counted = @(); Formatter = 'dprint' }
    YAML       = @{ Extension = @('.yml', '.yaml'); Counted = @(); Formatter = 'dprint' }
    Markdown   = @{ Extension = @('.md'); Counted = @(); Formatter = 'dprint' }
}

# Each extension's language: every one the table names, and those counted.
[hashtable] $script:XmipFormatLanguage = @{}
[hashtable] $script:XmipSourceLanguage = @{}

foreach ($written in $script:XmipLanguage.GetEnumerator()) {
    foreach ($extension in $written.Value.Extension) {
        $script:XmipFormatLanguage[$extension] = $written.Key
    }

    foreach ($extension in $written.Value.Counted) {
        $script:XmipSourceLanguage[$extension] = $written.Key
    }
}

# Build output, fetched packages, git's own directory and the working areas.
# Nobody wrote these and they would dominate every count that included them;
# Find-XmipFile never descends into one. A folder cargo built into is known
# by what it holds, the CACHEDIR.TAG cargo writes in it (Test-XmipBuildOutput),
# never by its name: deploy/profile/target holds a deployment target's
# profiles, which are source, and was skipped by name until 2026-11-23.
[string[]] $script:XmipSourceSkip = @(
    'obj', 'node_modules', '.git', '.ai-interaction', '.ai-work', $script:XmipWorkName
)

# .NET's build output, skipped only beside the project that builds into it.
# Rust keeps a crate's further programs in src/bin, written by hand: skipped by
# name until 2026-11-11, the System Tests' roll and node grew past the 400-line
# gate without its reading a line of either.
[string] $script:XmipDotnetOutput = 'bin'
[string] $script:XmipDotnetProject = '*.csproj'

# A `dotnet new` template's content, known by the folder the template engine
# reads, `.template.config`: what a developer's projects start as, never a
# project of the estate, so a walk for projects does not enter it. Its files
# are still counted and sent (Xmip.Templates; ADR-0075).
[string] $script:XmipTemplateConfig = '.template.config'

# The trees the estate composes into: ADR-0016. `template/` is Rust the estate
# ships and every new repository is generated from, so it is counted like the
# rest rather than treated as an example. `sdk/` is what a provider builds
# against, mounted at the root since 2026-09-24 (ADR-0061); left off this list
# it would be the one crate no style gate reads. `.src` is the root crate's own
# source, xmip-service among it (ADR-0049, amendment 2026-09-11): off this list
# until 2026-11-11, when its run.rs had reached 407 lines unmeasured.
[string[]] $script:XmipSourceRoot = @('.src', 'module', 'test', 'template', 'sdk')


function Measure-XmipSourceCode {
    <#
        .SYNOPSIS
            How many of a file's lines are production rather than test.

        .DESCRIPTION
            Rust marks the boundary inside the file — everything from the
            first attribute that compiles only in a test build down is test
            (Find-XmipRustTestLine), which is rust-style.md section 2.
            PowerShell and C# mark it in the name instead, because the
            estate's rule is that a test sits beside the code it tests in a
            file of its own.

        .PARAMETER Line
            The file's lines.

        .PARAMETER Language
            What `$script:XmipSourceLanguage` called it.

        .PARAMETER Name
            The file's name, for the languages that mark tests there.
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]] $Line,

        [Parameter(Mandatory)]
        [string] $Language,

        [Parameter(Mandatory)]
        [string] $Name
    )

    if ($Language -ne 'Rust') {
        if ($Name -match '\.Test\.(ps1|cs)$') {
            return 0
        }

        return $Line.Count
    }

    return Find-XmipRustTestLine -Line $Line
}


function Find-XmipFile {
    <#
        .SYNOPSIS
            Every file under the given directories whose name matches, never
            looking inside build output or the working areas.

        .DESCRIPTION
            The estate's one walk of its own trees: the source count below,
            the landing's question whether a module holds a .NET project, the
            projects a surface builds and what a repository's build uses, and
            the tests that read every Cargo.toml or project, and what is sent
            to a test computer (Send-XmipTestComputerEstate). A directory
            named in $script:XmipSourceSkip is pruned before it is entered,
            and so is one holding cargo's CACHEDIR.TAG, whatever its name,
            and a bin beside a .NET project, which is that project's build
            output; a Rust crate's src/bin is walked. A walk for .NET projects
            does not enter a `dotnet new` template's content, a folder holding
            .template.config. A built tree is walked
            as fast as a clean one; a link is not followed, as Get-ChildItem
            -Recurse does not. Depth first, each directory's files before its
            subdirectories, both in name order.

        .PARAMETER Path
            The directories to walk. One that does not exist is skipped.

        .PARAMETER Filter
            A file name pattern, as Get-ChildItem -Filter takes it.
    #>
    [CmdletBinding()]
    [OutputType([System.IO.FileInfo])]
    param(
        [Parameter(Mandatory)]
        [string[]] $Path,

        [Parameter(Mandatory)]
        [string] $Filter
    )

    foreach ($start in $Path) {
        [System.IO.DirectoryInfo] $directory = [System.IO.DirectoryInfo]::new($start)

        if ($directory.Exists) {
            Find-XmipFileBelow -Directory $directory -Filter $Filter
        }
    }
}


function Find-XmipFileBelow {
    <#
        .SYNOPSIS
            Find-XmipFile's walk of one directory.
    #>
    [CmdletBinding()]
    [OutputType([System.IO.FileInfo])]
    param(
        [Parameter(Mandatory)]
        [System.IO.DirectoryInfo] $Directory,

        [Parameter(Mandatory)]
        [string] $Filter
    )

    $Directory.GetFiles($Filter) | Sort-Object -Property Name

    # A directory's projects are listed only where it has a child called bin,
    # so a directory without one is read once. One loop over the children, not
    # five pipelines: the walk enters every directory of the estate.
    [System.IO.DirectoryInfo[]] $kept = @(
        foreach ($child in $Directory.GetDirectories()) {
            [string] $full = $child.FullName
            [string] $config = [System.IO.Path]::Join($full, $script:XmipTemplateConfig)
            [bool] $template = $Filter -eq $script:XmipDotnetProject -and
            [System.IO.Directory]::Exists($config)
            [bool] $pruned = $child.Name -in $script:XmipSourceSkip -or
            ($child.Name -eq $script:XmipDotnetOutput -and
            $Directory.GetFiles($script:XmipDotnetProject).Count -gt 0) -or
            $template -or
            $child.Attributes.HasFlag([System.IO.FileAttributes]::ReparsePoint) -or
            [System.IO.File]::Exists([System.IO.Path]::Join($full, $script:XmipCacheTag))

            if (-not $pruned) {
                $child
            }
        }
    )
    [System.IO.DirectoryInfo[]] $children = @($kept | Sort-Object -Property Name)

    foreach ($child in $children) {
        Find-XmipFileBelow -Directory $child -Filter $Filter
    }
}


function Get-XmipSourceFile {
    <#
        .SYNOPSIS
            Every source file under the estate's composed trees and the root
            crate's own `.src`, counted.

        .DESCRIPTION
            One object per file: where it is, what it is written in, and how
            many of its lines are production, test and both. `Path` is
            relative to the estate root and uses forward slashes, so it reads
            the same on every platform and can be compared against a mount.

            Build output is excluded, so a clean tree and a built one count
            the same: a folder cargo built into, obj, and the bin beside a
            .NET project. A Rust
            crate's src/bin holds programs written by hand, and is counted.

            With -Repository, every file of the repositories named instead,
            in every language the estate writes, each with its Repository
            and its Formatter (Format-XmipSource).

        .PARAMETER Root
            The repository root. Defaults to the one this module was imported
            from.

        .PARAMETER Language
            Count only these languages. All of them when omitted: those
            counted as code, or with -Repository every one.

        .PARAMETER Repository
            The repositories, each its folder from the root, `.` the root's
            own: each file as git would hold it, tracked or new and not
            ignored, never a file of a repository it mounts.

        .EXAMPLE
            Get-XmipSourceFile | Sort-Object Code -Descending |
                Select-Object -First 10

        .EXAMPLE
            Get-XmipSourceFile -Language Rust |
                Measure-Object -Property Code -Sum

        .EXAMPLE
            Get-XmipSourceFile -Repository . | Group-Object -Property Formatter
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter()]
        [string] $Root,

        [Parameter()]
        [ValidateSet('Rust', 'C#', 'PowerShell', 'TypeScript', 'JSON', 'CSS', 'TOML', 'YAML',
            'Markdown')]
        [string[]] $Language,

        [Parameter()]
        [string[]] $Repository
    )


    if ([string]::IsNullOrWhiteSpace($Root)) {
        $Root = Get-XmipRepositoryRoot
    }

    [bool] $whole = $PSBoundParameters.ContainsKey('Repository')
    [hashtable] $reading = $whole ? $script:XmipFormatLanguage : $script:XmipSourceLanguage
    [string[]] $wanted = $Language

    if ($null -eq $wanted -or $wanted.Count -eq 0) {
        $wanted = @($reading.Values)
    }

    [hashtable] $said = @{ Root = $Root; Language = $reading; Wanted = $wanted }

    if ($whole) {
        foreach ($folder in $Repository) {
            [System.IO.FileInfo[]] $held = @(Get-XmipRepositoryFile -Root $Root -Repository $folder)
            ConvertTo-XmipSourceFile @said -File $held -Repository $folder
        }

        return
    }

    [string[]] $tree = @(
        $script:XmipSourceRoot |
            ForEach-Object { Join-Path -Path $Root -ChildPath $_ } |
            Where-Object { Test-Path -LiteralPath $_ }
    )

    if ($tree.Count -eq 0) {
        return
    }

    ConvertTo-XmipSourceFile @said -File @(Find-XmipFile -Path $tree -Filter '*')
}


function ConvertTo-XmipSourceFile {
    <#
        .SYNOPSIS
            Each file written in a language wanted, counted, as
            Xmip.SourceFile; with -Repository, its repository and formatter
            beside it.

        .DESCRIPTION
            One loop, and each file read in one .NET call: the walk hands it
            every file of the estate.

        .PARAMETER File
            The files found.

        .PARAMETER Root
            The estate root each path is told from.

        .PARAMETER Language
            Each extension read, to its language.

        .PARAMETER Wanted
            The languages returned.

        .PARAMETER Repository
            The repository the files are of, given beside each with its
            formatter; none where empty.
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [System.IO.FileInfo[]] $File,

        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [hashtable] $Language,

        [Parameter(Mandatory)]
        [string[]] $Wanted,

        [Parameter()]
        [string] $Repository = ''
    )

    foreach ($one in $File) {
        # An extension no language writes looks up nothing, which no language is.
        [string] $written = $Language[$one.Extension]

        if ($written -notin $Wanted) {
            continue
        }

        [string[]] $line = [System.IO.File]::ReadAllLines($one.FullName)
        [int] $code = Measure-XmipSourceCode -Line $line -Language $written -Name $one.Name
        [PSCustomObject] $found = [PSCustomObject]@{
            PSTypeName = 'Xmip.SourceFile'
            Path       = [IO.Path]::GetRelativePath($Root, $one.FullName) -replace '\\', '/'
            Language   = $written
            Code       = $code
            Tests      = $line.Count - $code
            Total      = $line.Count
        }

        if ($Repository) {
            [string] $formatter = $script:XmipLanguage[$written].Formatter
            Add-Member -InputObject $found -NotePropertyName Repository -NotePropertyValue $Repository
            Add-Member -InputObject $found -NotePropertyName Formatter -NotePropertyValue $formatter
        }

        $found
    }
}
