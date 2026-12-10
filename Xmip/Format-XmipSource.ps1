using namespace System.Collections.Generic

<#
.SYNOPSIS
    Every language of the estate formatted as Visual Studio's and VS Code's
    Format Document formats it: the one way to format a repository, and the
    landing's one check that it is.

.DESCRIPTION
    The owner, 2026-12-09: *For all code of Xmip, make it nicer, Like VS & VS
    Code, Format Document* (ADR-0021, amendment 2026-12-09). Get-XmipSourceFile
    names each file's language and the formatter an editor's Format Document
    runs for it, and each is run here over the repositories' files, through
    Invoke-XmipTool where it is a program (Get-XmipFormatCommand), its words
    read by Get-XmipToolFailure, as rustfmt's always were, and each failure
    read back to its file and the file's repository:

    - rustfmt, through `cargo fmt`, over every crate the files are of;
    - dotnet format, its whitespace, which is what Format Document changes in
      Visual Studio, as the repository's .editorconfig says, a repository at
      a time;
    - PSScriptAnalyzer's Invoke-Formatter, the VS Code PowerShell
      extension's, as PSScriptAnalyzerSettings.psd1 at the root says, each
      line then trimmed and ended LF, as the editor saves it;
    - dprint, as dprint.json at the root says.

    A module takes the root's settings as it takes everything else every
    crate shares (ADR-0016, amendment 2026-11-27); a C# repository's
    .editorconfig is its template's. Sync-XmipEstate -Format formats every
    repository, or with -WhatIf says what it would change; the landing's
    Format part refuses a repository it lands that is not formatted
    (Test-XmipChangeTree).

    Style: doc/governance/powershell-style.md
#>

# How many files or crates one command is given. Windows refuses a command
# line of more than 32,767 characters, which `cargo fmt --all` over the
# workspace exceeds.
[int] $script:XmipFormatBatch = 25

# The formatters run once over every repository's files together: each run
# costs a start, and cargo's a read of the whole workspace, which a run per
# repository made 43 minutes of the estate's check (2026-12-09). dotnet
# formats one folder at a time, and Invoke-Formatter runs in this session.
[string[]] $script:XmipFormatTogether = @('rustfmt', 'dprint')


function Format-XmipSource {
    <#
        .SYNOPSIS
            Each file of the repositories named that its formatter would
            change, as Xmip.PartFailure: Module, its repository; Test, the
            file from the root; Message, the formatter's words. With -Write,
            every file is formatted, and what still fails is returned.

        .PARAMETER Repository
            The repositories, each its folder from the root, `.` the root's
            own files.

        .PARAMETER Write
            Format the files, rather than say which would change.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.PartFailure')]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Repository,

        [Parameter()]
        [switch] $Write
    )

    [object[]] $files = @(Get-XmipSourceFile -Root $RepositoryRoot -Repository $Repository)
    # Each file's repository, which a failure is read back to.
    [hashtable] $holder = @{}

    foreach ($file in $files) {
        $holder[$file.Path] = $file.Repository
    }

    foreach ($group in @($files | Group-Object -Property Formatter)) {
        [string] $formatter = $group.Name
        [bool] $together = $formatter -in $script:XmipFormatTogether
        [object[]] $runs = @($group.Group | Group-Object -Property {
                $together ? '' : $_.Repository
            })

        foreach ($run in $runs) {
            [hashtable] $asked = @{
                RepositoryRoot = $RepositoryRoot
                Repository     = $run.Name
                Formatter      = $formatter
                Path           = [string[]] @($run.Group | ForEach-Object { $_.Path })
                Write          = [bool] $Write
            }
            [string] $of = $together ? "$($Repository.Count) repositories" : $run.Name
            [string] $saying = "$formatter, $($asked.Path.Count) file(s) of $of"
            Write-Host -Object "   $saying" -ForegroundColor DarkGray

            if ($formatter -eq 'PSScriptAnalyzer') {
                Format-XmipPowerShell @asked
            }
            else {
                Format-XmipToolSource @asked -Holder $holder
            }
        }
    }
}


function Format-XmipEstate {
    <#
        .SYNOPSIS
            Sync-XmipEstate -Format: every repository of the estate checked,
            each file a formatter would change said with the formatter's
            words, and each repository holding one formatted where the caller
            agrees, nothing under -WhatIf. Returns what the check found, as
            Format-XmipSource does.

        .PARAMETER Caller
            Sync-XmipEstate itself, for ShouldProcess.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '',
        Justification = 'Asks the caller''s ShouldProcess (-Caller): one -WhatIf for the run')]
    [CmdletBinding()]
    [OutputType('Xmip.PartFailure')]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [System.Management.Automation.PSCmdlet] $Caller
    )

    [string[]] $every = @('.') + @(
        Get-XmipSubmodule -Root $RepositoryRoot -Recurse | ForEach-Object { $_.Path }
    )
    [object[]] $found = @(Format-XmipSource -RepositoryRoot $RepositoryRoot -Repository $every)
    [List[string]] $agreed = [List[string]]::new()

    foreach ($group in @($found | Group-Object -Property Module)) {
        [string] $heading = "NOT FORMATTED  $($group.Name), $($group.Count) file(s):"
        Write-Host -Object $heading -ForegroundColor Yellow
        $group.Group | ForEach-Object { Write-Host -Object "    $($_.Test): $($_.Message)" }
        [string] $act = "format $($group.Count) file(s) as their formatters format them"

        if ($Caller.ShouldProcess($group.Name, $act)) {
            $agreed.Add($group.Name)
        }
    }

    if ($agreed.Count -gt 0) {
        [hashtable] $writing = @{ RepositoryRoot = $RepositoryRoot; Repository = $agreed.ToArray() }

        foreach ($left in @(Format-XmipSource @writing -Write)) {
            [string] $failed = "$($left.Module) $($left.Test): $($left.Message)"
            Write-Host -Object "FAILED   $failed" -ForegroundColor Red
        }
    }

    [string] $of = "of $($every.Count) repositories"

    if ($found.Count -eq 0) {
        Write-Host -Object "OK       every file $of is formatted" -ForegroundColor Green
    }
    else {
        Write-Host -Object "NOTE     $($found.Count) file(s) $of were not formatted"
    }

    # Each as it was found, as Format-XmipSource gives them.
    foreach ($one in $found) {
        $one
    }
}


function Format-XmipToolSource {
    <#
        .SYNOPSIS
            Format-XmipSource for a formatter that is a program: run over the
            files, or their crates, a batch at a time, what it said of each
            file read back to the file and its repository.

        .PARAMETER Repository
            The repository the files are of; empty where they are of many.

        .PARAMETER Holder
            Each file from the root, to its repository.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.PartFailure')]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Repository,

        [Parameter(Mandatory)]
        [string] $Formatter,

        [Parameter(Mandatory)]
        [string[]] $Path,

        [Parameter(Mandatory)]
        [bool] $Write,

        [Parameter(Mandatory)]
        [hashtable] $Holder
    )

    [hashtable] $asked = @{} + $PSBoundParameters
    $asked.Remove('Holder')
    [pscustomobject] $command = Get-XmipFormatCommand @asked

    [int] $size = $script:XmipFormatBatch

    for ([int] $at = 0; $at -lt $command.Item.Count; $at += $size) {
        [string[]] $batch = @($command.Item | Select-Object -Skip $at -First $size)
        [List[string]] $given = [List[string]]::new([string[]] $command.Argument)

        foreach ($item in $batch) {
            if ($command.Each) {
                $given.Add($command.Each)
            }

            $given.Add($item)
        }

        [hashtable] $tool = @{ Tool = $command.Tool; Argument = $given.ToArray(); Output = 'None' }
        Push-Location -LiteralPath $RepositoryRoot

        try {
            [pscustomobject] $ran = Invoke-XmipTool @tool
        }
        finally {
            Pop-Location
        }

        if (-not $ran.Passed) {
            [hashtable] $read = @{
                RepositoryRoot = $RepositoryRoot
                Repository     = $Repository
                Holder         = $Holder
            }
            ConvertTo-XmipFormatFailure @read -Formatter $Formatter -Ran $ran
        }
    }
}


function ConvertTo-XmipFormatFailure {
    <#
        .SYNOPSIS
            What a formatter said as Xmip.PartFailure: each file it named,
            once, with its first words about it; the formatter itself, with
            the lines that say why, where it named none.

        .PARAMETER Repository
            The repository the run was of, a failure's where no file is
            known; empty where it was of many.

        .PARAMETER Holder
            Each file from the root, to its repository.

        .PARAMETER Ran
            What Invoke-XmipTool returned.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.PartFailure')]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Repository,

        [Parameter()]
        [hashtable] $Holder = @{},

        [Parameter(Mandatory)]
        [string] $Formatter,

        [Parameter(Mandatory)]
        [pscustomobject] $Ran
    )

    [HashSet[string]] $named = [HashSet[string]]::new()
    [string] $root = [IO.Path]::GetFullPath($RepositoryRoot)

    foreach ($one in @($Ran.Failure | Where-Object { $_ -and $_.Path })) {
        # Absolute, as each tool names a file, and on Windows cargo's in the
        # long form, \\?\D:\...: from the root, `/`-separated.
        [string] $file = [IO.Path]::GetRelativePath($root, ($one.Path -replace '^\\\\\?\\', ''))
        $file = $file.Replace('\', '/')

        if ($named.Add($file)) {
            [string] $said = "$($Formatter): $($one.Message)"
            [string] $of = $Holder.ContainsKey($file) ? $Holder[$file] : $Repository
            New-XmipPartFailure -Module $of -Test $file -Message $said
        }
    }

    if ($named.Count -eq 0) {
        [string] $why = @(@($Ran.Failure | ForEach-Object { $_.Message }) + @($Ran.Telling) |
                Where-Object { $_ } | Select-Object -Unique) -join ' | '
        New-XmipPartFailure -Module $Repository -Test $Formatter -Message "$Formatter failed: $why"
    }
}
