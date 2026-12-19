<#
.SYNOPSIS
    PowerShell formatted as the VS Code PowerShell extension's Format
    Document and save leave it: Format-XmipSource's formatter for .ps1, .psm1
    and .psd1.

.DESCRIPTION
    PSScriptAnalyzer's Invoke-Formatter is the engine the extension formats
    with, and it runs in this session rather than as a program, so it is not
    run through Invoke-XmipTool. The extension's own formatting settings
    (.vscode/settings.json, powershell.codeFormatting) make the same rules
    as PSScriptAnalyzerSettings.psd1 at the root, which this reads.

    The formatter leaves a line's trailing whitespace where it moved a brace,
    and writes a line it adds with this system's line end; VS Code trims the
    one on save (files.trimTrailingWhitespace) and the estate's .gitattributes
    end every line LF. So does this, so a file formatted on Windows and one
    formatted on Linux are the same bytes.

    Style: doc/governance/powershell-style.md
#>


function Format-XmipPowerShell {
    <#
        .SYNOPSIS
            Each PowerShell file the formatter would change, as
            Xmip.PartFailure, from its first changed line; with -Write, each
            is written formatted, and only one the formatter could not read
            is returned.

        .PARAMETER Path
            The files, from the root.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.PartFailure')]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [string] $Repository,

        [Parameter()]
        [string] $Formatter = 'PSScriptAnalyzer',

        [Parameter(Mandatory)]
        [string[]] $Path,

        [Parameter(Mandatory)]
        [bool] $Write
    )

    if ($null -eq (Get-Module -Name PSScriptAnalyzer -ListAvailable)) {
        return New-XmipPartFailure -Module $Repository -Test $Formatter -Message (
            "$Formatter is not installed: Install-XmipPrerequisite -Install " +
            'with screened inputs, or add -Online to permit acquisition')
    }

    Import-Module -Name PSScriptAnalyzer
    [string] $settings = (Get-XmipEstateLayout -Root $RepositoryRoot).Analyzer

    foreach ($file in $Path) {
        [string] $full = Join-Path -Path $RepositoryRoot -ChildPath $file
        [string] $text = [IO.File]::ReadAllText($full)

        try {
            [string] $formatted = ConvertTo-XmipFormattedPowerShell -Text $text -Settings $settings
        }
        catch {
            New-XmipPartFailure -Module $Repository -Test $file -Message (
                "$($Formatter): could not format it: $($_.Exception.Message)")
            continue
        }

        if ($formatted -ceq $text) {
            continue
        }

        if ($Write) {
            Write-XmipFormattedText -Path $full -Text $formatted
            continue
        }

        [int] $from = Get-XmipFirstChangedLine -Before $text -After $formatted
        New-XmipPartFailure -Module $Repository -Test $file -Message (
            "$($Formatter): not formatted as Invoke-Formatter formats it, from line $from")
    }
}


function ConvertTo-XmipFormattedPowerShell {
    <#
        .SYNOPSIS
            The text as Invoke-Formatter formats it with the settings, each
            line's trailing whitespace trimmed, every line ended LF, and the
            last line too.

        .PARAMETER Settings
            The settings file, PSScriptAnalyzerSettings.psd1.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Text,

        [Parameter(Mandatory)]
        [string] $Settings
    )

    if ([string]::IsNullOrEmpty($Text)) {
        return $Text
    }

    [string] $formatted = Invoke-Formatter -ScriptDefinition $Text -Settings $Settings
    [string] $ended = $formatted.Replace("`r`n", "`n")
    [string] $trimmed = [regex]::Replace($ended, '[ \t]+(?=\n|$)', '')

    if (-not $trimmed.EndsWith("`n")) {
        $trimmed += "`n"
    }

    return $trimmed
}


function Get-XmipFirstChangedLine {
    <#
        .SYNOPSIS
            The number of the first line two texts differ at, counted from
            one.
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Before,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $After
    )

    [string[]] $was = $Before -split "`n"
    [string[]] $now = $After -split "`n"
    [int] $line = 0

    while ($line -lt $was.Count -and $line -lt $now.Count -and $was[$line] -ceq $now[$line]) {
        $line++
    }

    return $line + 1
}


function Write-XmipFormattedText {
    <#
        .SYNOPSIS
            Writes a formatted file's text over it in UTF-8, with the byte
            order mark it had, if it had one.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [string] $Text
    )

    [byte[]] $head = [IO.File]::ReadAllBytes($Path) | Select-Object -First 3
    [bool] $marked = (
        $head.Count -eq 3 -and $head[0] -eq 0xEF -and $head[1] -eq 0xBB -and $head[2] -eq 0xBF)

    if ($PSCmdlet.ShouldProcess($Path, 'write as its formatter formats it')) {
        [IO.File]::WriteAllText($Path, $Text, [Text.UTF8Encoding]::new($marked))
    }
}
