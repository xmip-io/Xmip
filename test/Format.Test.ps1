#requires -PSEdition Core

<#
    Every language of the estate formatted as Visual Studio's and VS Code's
    Format Document formats it, the one way: Get-XmipSourceFile names each
    file's formatter, Format-XmipSource runs it over a repository, the
    landing's Format part refuses what it would change, in the formatter's
    own words, and Sync-XmipEstate -Format formats the estate (the owner,
    2026-12-09; ADR-0021, amendment 2026-12-09). The editor is told the same
    rules as the landing: .vscode/settings.json beside the settings files.

    Style: doc/governance/powershell-style.md
#>

[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '',
    Justification = 'Mock bodies read the InModuleScope parameters by dynamic scope')]
param()

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    # The editor's settings, which hold comments, as VS Code reads them.
    [string] $editor = Join-Path -Path $script:Root -ChildPath '.vscode/settings.json'
    [System.Collections.IDictionary] $script:Editor =
    Get-Content -Raw -LiteralPath $editor | ConvertFrom-Json -AsHashtable
}

Describe 'Each language the estate writes has its formatter, in the landing and the editor' {
    It 'names a formatter for every language, and VS Code formats each by the same' {
        # The formatter's VS Code extension, by the formatter's name.
        [hashtable] $extension = @{
            rustfmt          = 'rust-lang.rust-analyzer'
            dotnet           = 'ms-dotnettools.csharp'
            PSScriptAnalyzer = 'ms-vscode.powershell'
            dprint           = 'dprint.dprint'
        }
        # The language's identifier in VS Code, where it is not its name.
        [hashtable] $editorName = @{ 'C#' = 'csharp' }
        [hashtable] $given = @{
            Editor     = $script:Editor
            Extension  = $extension
            EditorName = $editorName
        }

        InModuleScope Xmip -Parameters $given {
            param(
                [System.Collections.IDictionary] $Editor,

                [hashtable] $Extension,

                [hashtable] $EditorName
            )

            foreach ($written in $script:XmipLanguage.GetEnumerator()) {
                [string] $formatter = $written.Value.Formatter
                @($Extension.Keys) | Should-ContainCollection $formatter

                [string] $id = $EditorName[$written.Key] ?? $written.Key.ToLowerInvariant()
                [System.Collections.IDictionary] $scoped = $Editor["[$id]"]

                $scoped | Should-NotBeNull -Because "$id is formatted on save"
                $scoped['editor.defaultFormatter'] | Should-Be $Extension[$formatter]
                $scoped['editor.formatOnSave'] | Should-BeTrue
            }
        }
    }

    It 'recommends each formatter''s extension' {
        [string] $path = Join-Path -Path $script:Root -ChildPath '.vscode/extensions.json'
        [string[]] $recommended =
        (Get-Content -Raw -LiteralPath $path | ConvertFrom-Json).recommendations

        foreach ($formatter in @($script:Editor.Keys | Where-Object { $_ -like '`[*`]' })) {
            $recommended |
                Should-ContainCollection $script:Editor[$formatter]['editor.defaultFormatter']
        }
    }

    It 'gives the PowerShell extension the rules PSScriptAnalyzerSettings.psd1 gives the landing' {
        # The extension formats by its own settings, never by the file
        # (PowerShellEditorServices, GetPSSASettingsHashtable): each pair is
        # one rule's setting, said in both.
        [string] $analyzer = Join-Path -Path $script:Root -ChildPath 'PSScriptAnalyzerSettings.psd1'
        [hashtable] $rules = (Import-PowerShellDataFile -LiteralPath $analyzer).Rules
        [string] $said = 'powershell.codeFormatting'
        [hashtable] $same = @{
            openBraceOnSameLine         = $rules.PSPlaceOpenBrace.OnSameLine
            newLineAfterOpenBrace       = $rules.PSPlaceOpenBrace.NewLineAfter
            newLineAfterCloseBrace      = $rules.PSPlaceCloseBrace.NewLineAfter
            ignoreOneLineBlock          = $rules.PSPlaceOpenBrace.IgnoreOneLineBlock
            pipelineIndentationStyle    = $rules.PSUseConsistentIndentation.PipelineIndentation
            whitespaceBeforeOpenBrace   = $rules.PSUseConsistentWhitespace.CheckOpenBrace
            whitespaceBeforeOpenParen   = $rules.PSUseConsistentWhitespace.CheckOpenParen
            whitespaceAroundOperator    = $rules.PSUseConsistentWhitespace.CheckOperator
            whitespaceAfterSeparator    = $rules.PSUseConsistentWhitespace.CheckSeparator
            whitespaceInsideBrace       = $rules.PSUseConsistentWhitespace.CheckInnerBrace
            whitespaceBetweenParameters = $rules.PSUseConsistentWhitespace.CheckParameter
            addWhitespaceAroundPipe     = $rules.PSUseConsistentWhitespace.CheckPipe
            trimWhitespaceAroundPipe    = (
                $rules.PSUseConsistentWhitespace.CheckPipeForRedundantWhitespace)
            alignPropertyValuePairs     = $rules.PSAlignAssignmentStatement.CheckHashtable
        }

        $rules.PSPlaceCloseBrace.IgnoreOneLineBlock | Should-Be $same.ignoreOneLineBlock
        $rules.PSUseConsistentIndentation.IndentationSize | Should-Be 4

        foreach ($setting in $same.GetEnumerator()) {
            $script:Editor["$said.$($setting.Key)"] | Should-Be $setting.Value -Because (
                "$said.$($setting.Key) is PSScriptAnalyzerSettings.psd1's")
        }
    }
}

Describe 'Get-XmipSourceFile -Repository names each file of a repository and its formatter' {
    BeforeAll {
        [string] $script:Fixture = Join-Path -Path $TestDrive -ChildPath 'held'
        [string[]] $written = @(
            'src/lib.rs', 'Tool.ps1', 'Tool.psd1', 'README.md', 'Cargo.toml', 'data.json',
            'ignored.md', 'inner/Inner.ps1', 'note.txt'
        )

        foreach ($file in $written) {
            [string] $path = Join-Path -Path $script:Fixture -ChildPath $file
            $null = New-Item -ItemType Directory -Force -Path (Split-Path -Path $path -Parent)
            Set-Content -LiteralPath $path -Value 'x'
        }

        [string] $ignore = Join-Path -Path $script:Fixture -ChildPath '.gitignore'
        Set-Content -LiteralPath $ignore -Value 'ignored.md'
        & git -C $script:Fixture init --quiet
        & git -C (Join-Path -Path $script:Fixture -ChildPath 'inner') init --quiet
        & git -C $script:Fixture add 'src/lib.rs' 'Tool.ps1' '.gitignore'
    }

    It 'gives every file git would hold, tracked or new, and none it ignores or mounts' {
        [object[]] $found = @(Get-XmipSourceFile -Root $script:Fixture -Repository '.')

        @($found.Path | Sort-Object) | Should-BeCollection @(
            'Cargo.toml', 'data.json', 'README.md', 'src/lib.rs', 'Tool.ps1', 'Tool.psd1')
        @($found | Where-Object { $_.Repository -ne '.' }) | Should-BeCollection -Count 0
    }

    It 'names each file''s formatter by its language' {
        [hashtable] $formatter = @{}
        Get-XmipSourceFile -Root $script:Fixture -Repository '.' |
            ForEach-Object { $formatter[$_.Path] = $_.Formatter }

        $formatter['src/lib.rs'] | Should-Be 'rustfmt'
        $formatter['Tool.psd1'] | Should-Be 'PSScriptAnalyzer'
        $formatter['README.md'] | Should-Be 'dprint'
        $formatter['Cargo.toml'] | Should-Be 'dprint'
    }
}

Describe 'Each formatter is run as the landing runs it' {
    It 'checks, or with -Write formats, each program''s files' {
        InModuleScope Xmip -Parameters @{ Root = $script:Root } {
            param([string] $Root)
            [hashtable] $asked = @{
                RepositoryRoot = $Root; Repository = 'template/dotnet'; Formatter = 'dprint'
                Path = @('template/dotnet/README.md')
            }

            [pscustomobject] $check = Get-XmipFormatCommand @asked -Write $false
            $check.Tool | Should-Be 'dprint'
            $check.Argument[0] | Should-Be 'check'
            $check.Argument |
                Should-ContainCollection (Join-Path -Path $Root -ChildPath 'dprint.json')
            @($check.Item) | Should-BeCollection @('template/dotnet/README.md')
            (Get-XmipFormatCommand @asked -Write $true).Argument[0] | Should-Be 'fmt'

            $asked.Formatter = 'dotnet'
            $asked.Path = @('template/dotnet/src/A.cs')
            [pscustomobject] $whitespace = Get-XmipFormatCommand @asked -Write $false
            $whitespace.Argument[0..1] | Should-BeCollection @('format', 'whitespace')
            $whitespace.Argument | Should-ContainCollection '--verify-no-changes'
            @($whitespace.Item) | Should-BeCollection @([IO.Path]::Combine('src', 'A.cs'))
            (Get-XmipFormatCommand @asked -Write $true).Argument |
                Should-NotContainCollection '--verify-no-changes'
        }
    }

    It 'checks rustfmt by the crates the files are of, as the Rust part names them' {
        InModuleScope Xmip -Parameters @{ Root = $script:Root } {
            param([string] $Root)
            Mock Get-XmipWorkspaceMember {
                [pscustomobject]@{ Name = 'xmip-a'; Folder = 'module/a' }
                [pscustomobject]@{ Name = 'xmip-a-b'; Folder = 'module/a/b' }
            }
            Mock Read-XmipModuleManifest { [pscustomobject]@{ Package = 'xmip' } }

            [hashtable] $asked = @{
                RepositoryRoot = $Root; Repository = 'module/a'; Formatter = 'rustfmt'
                Path = @('module/a/src/lib.rs', 'module/a/b/src/x/y.rs', '.src/main.rs')
            }
            [pscustomobject] $command = Get-XmipFormatCommand @asked -Write $false

            $command.Tool | Should-Be 'cargo'
            $command.Argument | Should-BeCollection @('fmt', '--check')
            $command.Each | Should-Be '-p'
            $command.Item | Should-BeCollection @('xmip', 'xmip-a', 'xmip-a-b')
        }
    }
}

Describe 'What a formatter said is read back to each file, in its own words' {
    It 'reads each file dprint check would change, and one it could not format' {
        InModuleScope Xmip {
            [string[]] $said = @(
                'Error formatting D:\e\broken.json. Message: Line 1, column 12: Unexpected brace'
                '  { "a": [1, }'
                "`e[1mfrom`e[0m D:\e\README.md:"
                '  1   1| # Title'
                '      2|-Text  '
                '  2    |+Text'
                'from D:\e\a.toml:'
                ' 7    |+x = 1'
            )
            [object[]] $failure = @(Get-XmipToolFailure -Tool dprint -Line $said)

            $failure.Count | Should-Be 3
            $failure[0].Path | Should-Be 'D:\e\broken.json'
            $failure[0].Message |
                Should-BeLikeString 'dprint could not format it: Line 1, column 12*'
            $failure[1].Path | Should-Be 'D:\e\README.md'
            $failure[1].Message | Should-Be 'not formatted as dprint formats it, from line 2'
            $failure[2].Message | Should-BeLikeString '*from line 7'
        }
    }

    It 'names each file once, from the root, and the formatter where it named none' {
        InModuleScope Xmip -Parameters @{ Root = $TestDrive } {
            param([string] $Root)
            [string] $file = Join-Path -Path $Root -ChildPath 'm/src/lib.rs'
            [pscustomobject] $ran = [pscustomobject]@{
                Passed  = $false
                Failure = @(
                    New-XmipToolFailure -Path "\\?\$file" -Message 'first'
                    New-XmipToolFailure -Path $file -Message 'second'
                )
                Telling = @()
            }
            [hashtable] $read = @{ RepositoryRoot = $Root; Repository = 'm'; Formatter = 'rustfmt' }

            [object[]] $named = @(ConvertTo-XmipFormatFailure @read -Ran $ran)
            $named.Count | Should-Be 1
            $named[0].Module | Should-Be 'm'
            $named[0].Test | Should-Be 'm/src/lib.rs'
            $named[0].Message | Should-Be 'rustfmt: first'

            [hashtable] $holder = @{ 'm/src/lib.rs' = 'module/m' }
            (ConvertTo-XmipFormatFailure @read -Ran $ran -Holder $holder).Module |
                Should-Be 'module/m'

            $ran.Failure = @(New-XmipToolFailure -Message 'dprint is not installed')
            [object[]] $bare = @(ConvertTo-XmipFormatFailure @read -Ran $ran)
            $bare[0].Test | Should-Be 'rustfmt'
            $bare[0].Message | Should-BeLikeString 'rustfmt failed: dprint is not installed*'
        }
    }

    It 'fails in words, never as a missing command, where dprint is not installed' {
        InModuleScope Xmip {
            Mock Get-XmipArchiveTool { [pscustomobject]@{ Present = $false; Executable = '' } }

            [pscustomobject] $ran = Invoke-XmipTool -Tool dprint -Argument @('check') -Output None

            $ran.Passed | Should-BeFalse
            $ran.Failure[0].Message | Should-BeLikeString 'dprint is not installed*Install-XmipPre*'
        }
    }
}

Describe 'PowerShell is formatted as the editor saves it' {
    BeforeAll {
        [string] $script:Settings =
        Join-Path -Path $script:Root -ChildPath 'PSScriptAnalyzerSettings.psd1'
    }

    It 'trims each line, ends every line LF, and is the same formatted twice' {
        InModuleScope Xmip -Parameters @{ Settings = $script:Settings } {
            param([string] $Settings)
            [string] $text = "if (`$a) {   `r`n`$b = 1  `r`n}"

            [string] $once = ConvertTo-XmipFormattedPowerShell -Text $text -Settings $Settings
            $once | Should-Be "if (`$a) {`n    `$b = 1`n}`n"
            ConvertTo-XmipFormattedPowerShell -Text $once -Settings $Settings | Should-Be $once
        }
    }

    It 'says the first line a file would change at, and writes nothing without -Write' {
        InModuleScope Xmip -Parameters @{ Root = $TestDrive; Settings = $script:Settings } {
            param(
                [string] $Root,

                [string] $Settings
            )
            Mock Get-XmipEstateLayout { [pscustomobject]@{ Analyzer = $Settings } }
            [string] $path = Join-Path -Path $Root -ChildPath 'Loose.ps1'
            [string] $loose = "`$a = 1`nif (`$a) {`n`$b = 2`n}`n"
            [IO.File]::WriteAllText($path, $loose)
            [hashtable] $asked = @{ RepositoryRoot = $Root; Repository = '.'; Path = 'Loose.ps1' }

            [object[]] $found = @(Format-XmipPowerShell @asked -Write $false)
            $found.Count | Should-Be 1
            $found[0].Message | Should-Be (
                'PSScriptAnalyzer: not formatted as Invoke-Formatter formats it, from line 3')
            [IO.File]::ReadAllText($path) | Should-Be $loose

            @(Format-XmipPowerShell @asked -Write $true) | Should-BeCollection -Count 0
            @(Format-XmipPowerShell @asked -Write $false) | Should-BeCollection -Count 0
        }
    }
}

Describe 'The landing checks the format of what lands, and Sync-XmipEstate -Format formats it' {
    It 'adds the Format part over each repository landing, the root''s when it lands' {
        InModuleScope Xmip -Parameters @{ Root = $TestDrive } {
            param([string] $Root)
            foreach ($crate in 'm', 'c') {
                [string] $folder = Join-Path -Path $Root -ChildPath $crate
                $null = New-Item -ItemType Directory -Force -Path $folder
                Set-Content -LiteralPath (Join-Path -Path $folder -ChildPath 'Cargo.toml') -Value (
                    '[package]')
            }

            Mock Build-XmipLandingLibrary { '' }
            Mock Get-XmipLandingSkipReason { '' }
            Mock Get-XmipVerifyTime { @{} }
            Mock Set-XmipVerifyTime { }
            Mock Test-XmipMeasuredProgram { $true }
            Mock Write-Host { }
            Mock Invoke-XmipLandingPart {
                $script:FormatTestPart = $Part
                [pscustomobject]@{ Name = 'Format'; Passed = $true; Took = [timespan]::Zero }
            }

            [hashtable] $tree = @{ RepositoryRoot = $Root; Ordered = 'm', 'c'; Consumer = @('c') }
            $null = Test-XmipChangeTree @tree -Platform

            [object[]] $format = @($script:FormatTestPart | Where-Object { $_.Name -eq 'Format' })
            $format.Count | Should-Be 1
            $format[0].Command | Should-Be 'Format-XmipSource'
            @($format[0].Argument.Repository) | Should-BeCollection @('m', '.')
        }
    }

    It 'says what -WhatIf would format, and writes nothing' {
        InModuleScope Xmip -Parameters @{ Root = $script:Root } {
            param([string] $Root)
            Mock Get-XmipSubmodule { [pscustomobject]@{ Path = 'module/a' } }
            Mock Write-Host { }
            Mock Format-XmipSource {
                if (-not $Write) {
                    New-XmipPartFailure -Module 'module/a' -Test 'module/a/x.md' -Message 'no'
                }
            }

            [object[]] $found = @(Sync-XmipEstate -Format -WhatIf -PassThru)

            $found.Count | Should-Be 1
            Should-Invoke -CommandName Format-XmipSource -Times 1 -Exactly -ParameterFilter {
                -not $Write -and ($Repository -join ',') -eq '.,module/a'
            }
            Should-Invoke -CommandName Format-XmipSource -Times 0 -Exactly -ParameterFilter {
                $Write
            }
        }
    }

    It 'gives back the environment a tool ran with, under the caller''s -WhatIf too' {
        # 2026-12-09: Sync-XmipEstate -Format -WhatIf handed its -WhatIf down
        # to the check, and every variable cargo and dotnet had been given
        # was left set.
        InModuleScope Xmip {
            [string] $was = $env:CARGO_BUILD_JOBS
            Remove-Item -LiteralPath 'Env:CARGO_BUILD_JOBS' -ErrorAction Ignore

            try {
                $WhatIfPreference = $true
                $null = Invoke-XmipTool -Tool cargo -Argument @('--version') -Output None
                $WhatIfPreference = $false

                [string]::IsNullOrEmpty($env:CARGO_BUILD_JOBS) | Should-BeTrue
            }
            finally {
                $WhatIfPreference = $false

                if ($was) {
                    $env:CARGO_BUILD_JOBS = $was
                }
            }
        }
    }
}
