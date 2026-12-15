#requires -PSEdition Core

<#
    The landing formats and analyzes each changed PowerShell file
    (Test-XmipPowerShellChange), with the root's PSScriptAnalyzerSettings.psd1;
    and VS Code formats as that file says. Format Document never reads the
    file: PowerShell Editor Services builds its settings from
    powershell.codeFormatting.*, so .vscode/settings.json mirrors it
    (doc/governance/powershell-style.md, section 6).
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    [string] $settings = 'PSScriptAnalyzerSettings.psd1'
    [string] $script:Analyzer = Join-Path -Path $script:Root -ChildPath $settings
    [string] $script:Editor = Join-Path -Path $script:Root -ChildPath '.vscode', 'settings.json'

    function Get-EditorMismatch {
        # Each rule property VS Code's settings, the extension's defaults
        # beneath them, give otherwise than the settings file, one line each;
        # none where they agree. The map is PowerShell Editor Services'
        # LanguageServerSettings.cs; the defaults, the package.json of
        # ms-vscode.powershell 2025.4.0.
        [CmdletBinding()]
        [OutputType([string])]
        param(
            [Parameter(Mandatory)]
            [string] $Editor,

            [Parameter(Mandatory)]
            [string] $Analyzer
        )

        [hashtable] $given = Get-Content -Raw -LiteralPath $Editor | ConvertFrom-Json -AsHashtable
        [hashtable] $rules = (Import-PowerShellDataFile -LiteralPath $Analyzer).Rules
        [hashtable] $language = $given['[powershell]'] ?? @{}

        # Each row: the rule property, the setting it follows (- where the
        # extension always sets it), and the setting's default.
        [string[]] $map = @(
            'PlaceOpenBrace.Enable - True'
            'PlaceOpenBrace.OnSameLine openBraceOnSameLine True'
            'PlaceOpenBrace.NewLineAfter newLineAfterOpenBrace True'
            'PlaceOpenBrace.IgnoreOneLineBlock ignoreOneLineBlock True'
            'PlaceCloseBrace.Enable - True'
            'PlaceCloseBrace.NewLineAfter newLineAfterCloseBrace True'
            'PlaceCloseBrace.IgnoreOneLineBlock ignoreOneLineBlock True'
            'UseConsistentIndentation.Enable - True'
            'UseConsistentIndentation.Kind editor.insertSpaces True'
            'UseConsistentIndentation.IndentationSize editor.tabSize 4'
            'UseConsistentIndentation.PipelineIndentation pipelineIndentationStyle NoIndentation'
            'UseConsistentWhitespace.Enable - True'
            'UseConsistentWhitespace.CheckOpenBrace whitespaceBeforeOpenBrace True'
            'UseConsistentWhitespace.CheckOpenParen whitespaceBeforeOpenParen True'
            'UseConsistentWhitespace.CheckOperator whitespaceAroundOperator True'
            'UseConsistentWhitespace.CheckSeparator whitespaceAfterSeparator True'
            'UseConsistentWhitespace.CheckInnerBrace whitespaceInsideBrace True'
            'UseConsistentWhitespace.CheckParameter whitespaceBetweenParameters False'
            'UseConsistentWhitespace.CheckPipe whitespaceAroundPipe True'
            'UseConsistentWhitespace.CheckPipeForRedundantWhitespace trimWhitespaceAroundPipe False'
            'AlignAssignmentStatement.Enable alignPropertyValuePairs True'
            'AlignAssignmentStatement.CheckHashtable alignPropertyValuePairs True'
            'UseCorrectCasing.Enable useCorrectCasing False'
            'AvoidUsingDoubleQuotesForConstantString.Enable useConstantStrings False'
            'AvoidSemicolonsAsLineTerminators.Enable avoidSemicolonsAsLineTerminators False'
        )

        # A preset other than Custom overrides the three brace settings.
        [hashtable] $override = @{}
        [string] $preset = $given['powershell.codeFormatting.preset'] ?? 'Custom'
        [string[]] $brace = @(
            switch ($preset) {
                'Stroustrup' { 'True', 'True', 'True' }
                'OTBS' { 'True', 'True', 'False' }
                'Allman' { 'False', 'True', 'True' }
            }
        )

        if ($brace.Count -eq 3) {
            $override['openBraceOnSameLine'] = $brace[0]
            $override['newLineAfterOpenBrace'] = $brace[1]
            $override['newLineAfterCloseBrace'] = $brace[2]
        }

        foreach ($row in $map) {
            [string] $key, [string] $setting, [string] $fallback = $row.Split(' ')
            [string] $name, [string] $property = $key.Split('.')
            [string] $rule = "PS$name"
            [string] $wanted = switch -Wildcard ($setting) {
                '-' { $fallback }
                'editor.*' { "$($language[$setting] ?? $fallback)" }
                default {
                    [string] $named = "powershell.codeFormatting.$setting"
                    $override[$setting] ?? "$($given[$named] ?? $fallback)"
                }
            }

            if ($property -eq 'Kind') {
                $wanted = ($wanted -eq 'True') ? 'space' : 'tab'
            }

            [hashtable] $table = $rules[$rule] ?? @{}
            [string] $stated = "$($table[$property])"

            if ($stated -cne $wanted) {
                "PS$key is '$stated' in the settings file; VS Code formats with '$wanted'"
            }
        }

        # autoCorrectAliases adds PSAvoidUsingCmdletAliases to what Format Document runs.
        [bool] $aliases = $given['powershell.codeFormatting.autoCorrectAliases'] ?? $false

        if ($rules.ContainsKey('PSAvoidUsingCmdletAliases') -ne $aliases) {
            'PSAvoidUsingCmdletAliases and powershell.codeFormatting.autoCorrectAliases disagree'
        }

        # What VS Code never passes the analyzer is held by its own settings.
        if ($language['editor.defaultFormatter'] -cne 'ms-vscode.powershell') {
            '[powershell] editor.defaultFormatter is not ms-vscode.powershell'
        }

        if ($language['editor.formatOnSave'] -ne $true) {
            '[powershell] editor.formatOnSave is not true'
        }

        if ($given['files.trimTrailingWhitespace'] -ne $true) {
            'files.trimTrailingWhitespace is not true, so PSAvoidTrailingWhitespace is not mirrored'
        }

        [string] $named = $given['powershell.scriptAnalysis.settingsPath'] ??
        'PSScriptAnalyzerSettings.psd1'

        if ($named -cne 'PSScriptAnalyzerSettings.psd1') {
            "powershell.scriptAnalysis.settingsPath names $named, not the root's settings file"
        }
    }
}

Describe 'VS Code formats PowerShell as the analyzer settings file says' {
    It 'mirrors every rule the extension passes the formatter' {
        [string[]] $mismatch = @(
            Get-EditorMismatch -Editor $script:Editor -Analyzer $script:Analyzer)
        $mismatch.Count | Should-Be 0 -Because ($mismatch -join '; ')
    }

    It 'names a setting that disagrees with the settings file' {
        [string] $copy = Join-Path -Path $TestDrive -ChildPath 'settings.json'
        Set-Content -LiteralPath $copy -Value '{ "powershell.codeFormatting.preset": "OTBS" }'
        [string[]] $mismatch = @(Get-EditorMismatch -Editor $copy -Analyzer $script:Analyzer)
        @($mismatch | Where-Object { $_ -like 'PSPlaceCloseBrace.NewLineAfter *' }).Count |
            Should-Be 1 -Because 'OTBS keeps } else { on one line, which the settings file refuses'
    }
}

Describe 'The landing formats and analyzes each changed PowerShell file' {
    BeforeAll {
        [string] $script:Folder = Join-Path -Path $TestDrive -ChildPath 'checked'
        $null = New-Item -ItemType Directory -Path $script:Folder
        [hashtable] $script:File = @{}
        $script:File['Clean'] = Join-Path -Path $script:Folder -ChildPath 'Clean.ps1'
        $script:File['Unformatted'] = Join-Path -Path $script:Folder -ChildPath 'Unformatted.ps1'
        $script:File['Finding'] = Join-Path -Path $script:Folder -ChildPath 'Finding.ps1'
        [IO.File]::WriteAllText($script:File.Clean,
            "[string] `$name = 'Xmip'`nWrite-Output -InputObject `$name`n")
        [IO.File]::WriteAllText($script:File.Unformatted, "if (`$true)`n{`n    'Xmip'`n}`n")
        [IO.File]::WriteAllText($script:File.Finding, "`$global:XmipChecked = 'Xmip'`n")

        [object[]] $script:Failure = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root; Path = @($script:File.Values) } {
                param([string] $Root, [string[]] $Path)
                Test-XmipPowerShellFile -RepositoryRoot $Root -Path $Path
            }
        )
        [string] $script:Said = $script:Failure | Join-String -Property Message -Separator '; '
    }

    It 'passes a file formatted and clean' {
        @($script:Failure | Where-Object { $_.Message -like '*Clean.ps1:*' }).Count |
            Should-Be 0 -Because $script:Said
    }

    It 'fails a file Format Document would change, at its first changed line' {
        [object[]] $said = @(
            $script:Failure | Where-Object { $_.Message -like '*Unformatted.ps1:*' })
        $said.Count | Should-Be 1 -Because $script:Said
        $said[0].Test | Should-Be 'Format Document'
        $said[0].Message | Should-BeLikeString '*Unformatted.ps1:1 *'
    }

    It 'fails a finding of the settings file, by its rule' {
        [string[]] $rule = @($script:Failure | Where-Object { $_.Message -like '*Finding.ps1:*' } |
                ForEach-Object -MemberName Test)
        $rule | Should-ContainCollection 'PSAvoidGlobalVars'
    }

    It 'runs the five readers apart from the other rules, each alone' {
        Import-Module -Name PSScriptAnalyzer
        InModuleScope Xmip -Parameters @{ Settings = $script:Analyzer; Path = $script:File.Clean } {
            param([string] $Settings, [string] $Path)
            Mock Invoke-ScriptAnalyzer { }
            $null = Get-XmipAnalyzerFinding -Settings $Settings -Path $Path

            # PSUseCorrectCasing, a reader, is the format check's: four alone.
            Should-Invoke Invoke-ScriptAnalyzer -Times 5 -Exactly
            Should-Invoke Invoke-ScriptAnalyzer -Times 4 -Exactly -ParameterFilter {
                $Settings.ContainsKey('IncludeRules') -and $Settings.IncludeRules.Count -eq 1
            }
            Should-Invoke Invoke-ScriptAnalyzer -Times 1 -Exactly -ParameterFilter {
                $Settings.ContainsKey('ExcludeRules') -and
                $Settings.ExcludeRules -contains 'PSUseCmdletCorrectly'
            }
        }
    }

    It 'checks every path when their names exceed Windows command-line capacity' {
        [string] $file = Join-Path -Path $script:Folder -ChildPath "Quoted ' name [1].ps1"
        [IO.File]::WriteAllText($file, "if (`$true)`n{`n    'Xmip'`n}`n")
        [int] $count = [int] [Math]::Ceiling(40000 / $file.Length)
        [string[]] $paths = @($file) * $count
        ($paths -join ' ').Length | Should-BeGreaterThan 32767

        [object[]] $found = @(
            InModuleScope Xmip -Parameters @{ Settings = $script:Analyzer; Path = $paths } {
                param([string] $Settings, [string[]] $Path)
                [hashtable] $asked = @{
                    Analyzer = 'PSScriptAnalyzer'
                    Settings = $Settings
                    Command  = 'Get-XmipFormatDifference'
                    Path     = $Path
                }
                Invoke-XmipAnalyzerProcess @asked
            }
        )

        $found.Count | Should-Be $count
        @($found | Where-Object { $_.File -cne $file }).Count | Should-Be 0
        @($found | Where-Object { $_.Rule -ne 'Format Document' }).Count | Should-Be 0
    }

    It 'fails where the analyzer errs, never passes' {
        Import-Module -Name PSScriptAnalyzer
        InModuleScope Xmip -Parameters @{ Settings = $script:Analyzer; Path = $script:File.Clean } {
            param([string] $Settings, [string] $Path)
            Mock Invoke-ScriptAnalyzer { throw [System.InvalidOperationException]::new('raced') }
            [object[]] $found = @(Get-XmipAnalyzerFinding -Settings $Settings -Path $Path)
            $found.Count | Should-Be 5
            @($found | Where-Object { $_.Rule -ne 'analyzer error' }).Count | Should-Be 0
        }
    }

    It 'lists every tracked PowerShell file of a repository with no upstream' {
        [string] $repository = Join-Path -Path $TestDrive -ChildPath 'repository'
        $null = New-Item -ItemType Directory -Path $repository
        Set-Content -LiteralPath (Join-Path -Path $repository -ChildPath 'One.ps1') -Value "'one'"
        Set-Content -LiteralPath (Join-Path -Path $repository -ChildPath 'Two.psd1') -Value '@{}'
        Set-Content -LiteralPath (Join-Path -Path $repository -ChildPath 'Read.md') -Value '# read'
        # Asked from a folder holding PowerShell files of its own: on Linux a
        # '*.ps1' handed on in an array was expanded against it.
        [string] $elsewhere = Join-Path -Path $TestDrive -ChildPath 'elsewhere'
        $null = New-Item -ItemType Directory -Path $elsewhere
        Set-Content -LiteralPath (Join-Path -Path $elsewhere -ChildPath 'Other.ps1') -Value "'x'"
        Set-Content -LiteralPath (Join-Path -Path $elsewhere -ChildPath 'Other.psd1') -Value '@{}'
        Push-Location -LiteralPath $elsewhere
        try {
            InModuleScope Xmip -Parameters @{ Path = $repository } {
                param([string] $Path)
                $null = Invoke-XmipGit -At $Path -Arguments @('init', '--quiet')
                $null = Invoke-XmipGit -At $Path -Arguments @('add', '--all')
                [string[]] $listed = @(Get-XmipPowerShellChange -Path $Path | Split-Path -Leaf)
                $listed | Should-BeCollection @('One.ps1', 'Two.psd1')
            }
        }
        finally {
            Pop-Location
        }
    }

    It 'lists what a repository changed since its upstream, committed or not, and its new files' {
        [string] $origin = Join-Path -Path $TestDrive -ChildPath 'origin'
        $null = New-Item -ItemType Directory -Path $origin
        foreach ($name in 'Kept.ps1', 'Edited.ps1') {
            Set-Content -LiteralPath (Join-Path -Path $origin -ChildPath $name) -Value "'$name'"
        }

        InModuleScope Xmip -Parameters @{ Origin = $origin; Drive = [string] $TestDrive } {
            param([string] $Origin, [string] $Drive)
            [string[]] $who = @('-c', 'user.name=Xmip test', '-c', 'user.email=test@example.org')
            [string] $clone = Join-Path -Path $Drive -ChildPath 'clone'
            $null = Invoke-XmipGit -At $Origin -Arguments @('init', '--quiet')
            $null = Invoke-XmipGit -At $Origin -Arguments @('add', '--all')
            $null = Invoke-XmipGit -At $Origin -Arguments ($who + @('commit', '--quiet', '-m', 'a'))
            $null = Invoke-XmipGit -At $Drive -Arguments @('clone', '--quiet', $Origin, $clone)

            Set-Content -LiteralPath (Join-Path -Path $clone -ChildPath 'Edited.ps1') -Value "'b'"
            foreach ($name in 'Committed.psd1', 'Read.md') {
                Set-Content -LiteralPath (Join-Path -Path $clone -ChildPath $name) -Value '@{}'
            }
            $null = Invoke-XmipGit -At $clone -Arguments @('add', 'Committed.psd1', 'Read.md')
            $null = Invoke-XmipGit -At $clone -Arguments ($who + @('commit', '--quiet', '-m', 'b'))
            Set-Content -LiteralPath (Join-Path -Path $clone -ChildPath 'New.psm1') -Value "'c'"

            [string[]] $listed = @(Get-XmipPowerShellChange -Path $clone | Split-Path -Leaf)
            $listed | Should-BeCollection @('Committed.psd1', 'Edited.ps1', 'New.psm1')
        }
    }
}

Describe 'The landing runs its PowerShell part beside the others' {
    It 'checks the modules that changed, never a consumer, and the root where it changed' {
        [object[]] $part = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param([string] $Root)
                [System.Collections.Generic.List[hashtable]] $script:XmipTestPart =
                [System.Collections.Generic.List[hashtable]]::new()
                Mock Get-XmipVerifyTime { @{} }
                Mock Set-XmipVerifyTime { }
                Mock Build-XmipLandingLibrary { '' }
                Mock Test-XmipMeasuredProgram { $true }
                Mock Find-XmipAndroidNdk { '' }
                Mock Write-Host { }
                Mock Invoke-XmipLandingPart {
                    foreach ($one in $Part) {
                        $script:XmipTestPart.Add($one)
                        [timespan] $took = [timespan]::Zero
                        [pscustomobject]@{ Name = $one.Name; Passed = $true; Took = $took }
                    }
                }

                [hashtable] $tree = @{
                    RepositoryRoot = $Root
                    Ordered        = @('module/foundation/abi', 'module/core/operation/powershell')
                    Consumer       = @('module/core/operation/powershell')
                    Platform       = $true
                }
                $null = Test-XmipChangeTree @tree
                $script:XmipTestPart.ToArray()
                Remove-Variable -Name XmipTestPart -Scope Script
            }
        )
        [object[]] $shell = @($part | Where-Object { $_.Name -eq 'PowerShell' })

        $shell.Count | Should-Be 1
        $shell[0].Command | Should-Be 'Test-XmipPowerShellChange'
        $shell[0].Argument.Module | Should-BeCollection @('module/foundation/abi')
        $shell[0].Argument.Platform | Should-BeTrue
    }
}

Describe 'Every Pester run of the estate' {
    It 'finds the tests by their singular name and refuses Pester 5''s Should' {
        $configuration = InModuleScope Xmip -Parameters @{ Path = [string] $TestDrive } {
            param([string] $Path)
            Get-XmipPesterConfiguration -Path $Path
        }

        $configuration.Run.TestExtension.Value | Should-Be '.Test.ps1'
        $configuration.Should.DisableV5.Value | Should-BeTrue
    }
}
