<#
.SYNOPSIS
    The landing's PowerShell part: every changed PowerShell file formatted as
    VS Code formats it, and analyzed with the estate's
    PSScriptAnalyzerSettings.psd1, before anything lands.

.DESCRIPTION
    Two checks, each in a pwsh of its own, as two builds of the analyzer never
    load into one process (ADR-0021, amendment 2026-12-09): Invoke-Formatter
    from the analyzer the GA VS Code PowerShell extension bundles, where a file
    the formatter would change is unformatted (a save in VS Code is the form);
    and Invoke-ScriptAnalyzer, the latest installed, with the settings file
    less the formatter's rules. A finding, an unformatted file and an analyzer
    error each fail the part; an analyzer error is never a pass.

    Style: doc/governance/powershell-style.md, section 6
#>


# The rules Invoke-Formatter applies (PSScriptAnalyzer Formatter.cs, 1.25.0):
# the format check holds them, so the finding check leaves them out.
[string[]] $script:XmipFormattingRule = @(
    'PSPlaceCloseBrace', 'PSPlaceOpenBrace', 'PSUseConsistentWhitespace'
    'PSUseConsistentIndentation', 'PSAlignAssignmentStatement', 'PSUseCorrectCasing'
    'PSAvoidUsingCmdletAliases', 'PSAvoidUsingDoubleQuotesForConstantString'
    'PSAvoidSemicolonsAsLineTerminators', 'PSAvoidExclaimOperator', 'PSAvoidTrailingWhitespace'
)

# The five rules that read command metadata on their own threads, and race
# when one call runs them beside the rest (PowerShell/PSScriptAnalyzer#2229).
# Each runs alone.
[string[]] $script:XmipAnalyzerReader = @(
    'PSUseCorrectCasing', 'PSUseCmdletCorrectly', 'PSAvoidReservedCharInCmdlet'
    'PSProvideCommentHelp', 'PSUseShouldProcessCorrectly'
)

# The analyzer the GA VS Code PowerShell extension bundles (2025.4.0), for a
# computer without VS Code: where the extension is installed, its own copy is
# read. Raise it when a GA extension bundles a newer one.
[version] $script:XmipEditorAnalyzer = '1.24.0'


function Test-XmipPowerShellChange {
    <#
        .SYNOPSIS
            The landing's PowerShell part: the PowerShell files the landing's
            modules, and the root where it changed, hold changed, checked by
            Test-XmipPowerShellFile. Returns nothing when every one holds,
            else each failure (Xmip.PartFailure).

        .PARAMETER Module
            The landing's modules, by folder, the consumers it checks
            against them left out: they hold no change.

        .PARAMETER Platform
            The root changed: its own files are checked too.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.PartFailure')]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Module = @(),

        [Parameter()]
        [switch] $Platform
    )

    [string[]] $repository = @(
        foreach ($one in $Module) { Join-Path -Path $RepositoryRoot -ChildPath $one }
        if ($Platform) { $RepositoryRoot }
    )
    [string[]] $changed = @(
        foreach ($path in $repository) { Get-XmipPowerShellChange -Path $path }
    )

    if ($changed.Count -eq 0) {
        Write-Host -Object 'No PowerShell file changed.'
        return
    }

    Write-Host -Object "$($changed.Count) PowerShell file(s) changed; formatting and analyzing."
    Test-XmipPowerShellFile -RepositoryRoot $RepositoryRoot -Path $changed
}


function Get-XmipPowerShellChange {
    <#
        .SYNOPSIS
            The PowerShell files (*.ps1, *.psm1, *.psd1) one repository
            changed, by full path: against where its branch left its upstream,
            committed or not, and the new ones; every tracked one where it has
            no upstream.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    # Every file git names, sorted here: on Linux and macOS PowerShell expands
    # a '*.ps1' in an array against the current folder before git sees it.
    [string[]] $upstream = @('rev-parse', '--verify', '--quiet', '@{u}')
    [string[]] $diff = @('diff', '--name-only', '--diff-filter=d', '--ignore-submodules=all')
    [string[]] $listed = @(
        if (Invoke-XmipGit -At $Path -Arguments $upstream -Test) {
            # Against where the branch left its upstream, committed or not.
            Invoke-XmipGit -At $Path -Arguments ($diff + '--merge-base' + '@{u}')
            Invoke-XmipGit -At $Path -Arguments @('ls-files', '--others', '--exclude-standard')
        }
        else {
            Invoke-XmipGit -At $Path -Arguments @('ls-files')
        }
    )

    foreach ($file in @($listed | Where-Object { $_ -match '\.ps[md]?1$' } | Sort-Object -Unique)) {
        Join-Path -Path $Path -ChildPath $file
    }
}


function Test-XmipPowerShellFile {
    <#
        .SYNOPSIS
            The format check and the finding check over the files given, each
            in a pwsh of its own. Returns nothing when every file holds, else
            one Xmip.PartFailure for each finding, unformatted file and
            analyzer error: Test, the rule (Format Document for the format
            check); Message, the file from the root, its line and the words.

        .PARAMETER Path
            The files, by full path.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.PartFailure')]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Path
    )

    if ($Path.Count -eq 0) {
        return
    }

    [string] $settings = Join-Path -Path $RepositoryRoot -ChildPath 'PSScriptAnalyzerSettings.psd1'
    [string] $editor = Find-XmipEditorAnalyzer

    if (-not $editor) {
        [string] $install = 'Install-PSResource -Name PSScriptAnalyzer -Repository PSGallery ' +
        "-Version $script:XmipEditorAnalyzer -Scope CurrentUser -TrustRepository"
        return New-XmipPartFailure -Test 'Format Document' -Message (
            "No analyzer of the VS Code extension's build here: $install")
    }

    [hashtable] $asked = @{ Settings = $settings; Path = $Path }
    [string] $latest = 'PSScriptAnalyzer'
    [object[]] $said = @(
        Invoke-XmipAnalyzerProcess @asked -Analyzer $editor -Command 'Get-XmipFormatDifference'
        Invoke-XmipAnalyzerProcess @asked -Analyzer $latest -Command 'Get-XmipAnalyzerFinding'
    )

    foreach ($one in $said) {
        [string] $file = [IO.Path]::GetRelativePath($RepositoryRoot, $one.File).Replace('\', '/')
        New-XmipPartFailure -Test $one.Rule -Message "${file}:$($one.Line) $($one.Message)"
    }
}


function Invoke-XmipAnalyzerProcess {
    <#
        .SYNOPSIS
            Runs one check of this module in a fresh pwsh with one build of
            the analyzer loaded, and returns what it found, each with File,
            Line, Rule and Message; a pwsh that could not check says so as
            one of them.

        .PARAMETER Analyzer
            The analyzer to load: a module name, or a manifest's path.

        .PARAMETER Command
            Get-XmipFormatDifference or Get-XmipAnalyzerFinding.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Analyzer,

        [Parameter(Mandatory)]
        [ValidateSet('Get-XmipFormatDifference', 'Get-XmipAnalyzerFinding')]
        [string] $Command,

        [Parameter(Mandatory)]
        [string] $Settings,

        [Parameter(Mandatory)]
        [string[]] $Path
    )

    [string] $manifest = Join-Path -Path $PSScriptRoot -ChildPath 'Xmip.psd1'
    [scriptblock] $run = {
        param([string] $Analyzer, [string] $Manifest, [string] $Command, [string] $Settings)

        $ErrorActionPreference = 'Stop'
        [string[]] $paths = @($input)
        Import-Module -Name $Analyzer
        Import-Module -Name $Manifest
        & (Get-Module -Name Xmip) {
            param([string] $Command, [string] $Settings, [string[]] $Path)
            & $Command -Settings $Settings -Path $Path
        } $Command $Settings $paths
    }

    # Paths cross as CLIXML on stdin, beyond Windows' command-line limit.
    # The child's exit code is an answer (powershell-style.md 5a).
    $PSNativeCommandUseErrorActionPreference = $false
    [object[]] $given = @($Analyzer, $manifest, $Command, $Settings)
    [object[]] $said = @(
        $Path | & pwsh -NoProfile -NonInteractive -InputFormat xml -Command $run -args $given 2>&1)
    [object[]] $stopped = @($said | Where-Object { $_ -is [Management.Automation.ErrorRecord] })

    foreach ($one in @($said | Where-Object { $_.PSObject.Properties['Rule'] })) {
        $one
    }

    if ($stopped.Count -gt 0 -or $LASTEXITCODE -ne 0) {
        [pscustomobject]@{
            File    = $Settings
            Line    = 0
            Rule    = 'analyzer error'
            Message = "$Command could not check (exit $LASTEXITCODE): $($stopped -join ' | ')"
        }
    }
}

function Find-XmipEditorAnalyzer {
    <#
        .SYNOPSIS
            The manifest of the analyzer VS Code's Format Document runs: the
            one the newest installed GA PowerShell extension bundles, else
            the installed build of the same version; empty where neither is.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param()

    [string] $extensions = Join-Path -Path $HOME -ChildPath '.vscode', 'extensions'
    [string] $prefix = 'ms-vscode.powershell-'
    [System.IO.DirectoryInfo[]] $bundled = @(
        if (Test-Path -LiteralPath $extensions) {
            Get-ChildItem -LiteralPath $extensions -Directory -Filter "$prefix*" |
                Where-Object { $_.Name -match '^ms-vscode\.powershell-\d+\.\d+\.\d+$' }
        }
    )
    # -ExpandProperty: ForEach-Object's -MemberName form asks ShouldProcess.
    [string] $newest = $bundled |
        Sort-Object -Property { [version] $_.Name.Substring($prefix.Length) } |
        Select-Object -Last 1 -ExpandProperty FullName
    [string] $modules = $newest ? (Join-Path -Path $newest -ChildPath 'modules') : ''
    [string] $manifest = 'PSScriptAnalyzer.psd1'
    if ($modules -and (Test-Path -LiteralPath $modules)) {
        [string] $found = Get-ChildItem -LiteralPath $modules -Recurse -Filter $manifest |
            Select-Object -First 1 -ExpandProperty FullName
        if ($found) {
            return $found
        }
    }

    return Get-Module -ListAvailable -Name PSScriptAnalyzer |
        Where-Object -Property Version -EQ -Value $script:XmipEditorAnalyzer |
        Select-Object -First 1 -ExpandProperty Path
}

function Get-XmipFormatDifference {
    <#
        .SYNOPSIS
            Each file Invoke-Formatter would change with the settings file,
            with the first line it would change; run where the editor's
            analyzer is loaded (Invoke-XmipAnalyzerProcess).
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Settings,

        [Parameter(Mandatory)]
        [string[]] $Path
    )

    [hashtable] $table = Import-PowerShellDataFile -LiteralPath $Settings

    foreach ($file in $Path) {
        [string] $text = [IO.File]::ReadAllText($file)
        [string] $formatted = ''

        # Any error of the formatter fails the check; none is a pass.
        try {
            $formatted = Invoke-Formatter -ScriptDefinition $text -Settings $table
        }
        catch {
            [pscustomobject]@{ File = $file; Line = 0; Rule = 'analyzer error'; Message = "$_" }
            continue
        }

        if ($formatted -ceq $text) {
            continue
        }

        [string[]] $was = $text.Split("`n")
        [string[]] $is = $formatted.Split("`n")
        [int] $line = 0

        while ($line -lt $was.Count -and $line -lt $is.Count -and $was[$line] -ceq $is[$line]) {
            $line++
        }

        [string] $wanted = $is[[Math]::Min($line, $is.Count - 1)].Trim()
        [pscustomobject]@{
            File    = $file
            Line    = $line + 1
            Rule    = 'Format Document'
            Message = "differs from what Format Document writes: $wanted"
        }
    }
}


function Get-XmipAnalyzerFinding {
    <#
        .SYNOPSIS
            Each finding of the settings file, less the formatter's rules,
            in each file, with File, Line, Rule and Message; run where the
            latest analyzer is loaded (Invoke-XmipAnalyzerProcess).

        .DESCRIPTION
            One call with every rule but the five readers, then one call for
            each reader alone, in this one process: one call with them all
            fails at random (PowerShell/PSScriptAnalyzer#2229; 0 failures in
            100 runs split this way against 7 in 100 in one call, 2026-12-09).
            An analyzer error is a row of its own, never a pass.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Settings,

        [Parameter(Mandatory)]
        [string[]] $Path
    )

    [hashtable] $table = Import-PowerShellDataFile -LiteralPath $Settings
    [hashtable] $rules = @{}

    foreach ($name in $table.Rules.Keys | Where-Object { $_ -notin $script:XmipFormattingRule }) {
        $rules[$name] = $table.Rules[$name]
    }

    # The analyzer takes a rule list as string[] only, never object[].
    [string[]] $excluded = @($table.ExcludeRules) + $script:XmipFormattingRule | Where-Object { $_ }

    # The split: drop it, and run one call, when a PSScriptAnalyzer release
    # carries PowerShell/PSScriptAnalyzer#2206.
    [hashtable[]] $call = @(
        @{ Severity = $table.Severity; Rules = $rules
            ExcludeRules = [string[]] @($excluded + $script:XmipAnalyzerReader)
        }
        foreach ($reader in $script:XmipAnalyzerReader | Where-Object { $_ -notin $excluded }) {
            @{ Severity = $table.Severity; Rules = $rules; IncludeRules = [string[]] @($reader) }
        }
    )

    foreach ($file in $Path) {
        foreach ($one in $call) {
            # Any error of the analyzer fails the check; none is a pass.
            try {
                foreach ($found in @(Invoke-ScriptAnalyzer -Path $file -Settings $one)) {
                    [pscustomobject]@{
                        File    = $file
                        Line    = $found.Line
                        Rule    = $found.RuleName
                        Message = $found.Message -replace '\s+', ' '
                    }
                }
            }
            catch {
                [pscustomobject]@{ File = $file; Line = 0; Rule = 'analyzer error'; Message = "$_" }
            }
        }
    }
}
