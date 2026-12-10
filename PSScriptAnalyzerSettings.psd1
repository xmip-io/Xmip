# The rules the estate's PowerShell is held to. Invoke-Formatter formats by
# the formatting ones, the landing's checks and Sync-XmipEstate -Format alike
# (Format-XmipSource and Test-XmipPowerShellChange; ADR-0021, amendment
# 2026-12-09), and Invoke-ScriptAnalyzer checks by the rest. The formatting
# ones are VS Code's PowerShell extension's Format Document, set as
# .vscode/settings.json's powershell.codeFormatting settings set them:
# change one, change the other. The layout they keep is
# doc/governance/powershell-style.md's.
@{
    Severity     = @('Error', 'Warning', 'Information')
    ExcludeRules = @(
        'PSUseBOMForUnicodeEncodedFile'
        'PSAvoidUsingWriteHost'
    )
    Rules        = @{
        PSPlaceOpenBrace                          = @{
            Enable             = $true
            OnSameLine         = $true
            NewLineAfter       = $true
            IgnoreOneLineBlock = $true
        }
        PSPlaceCloseBrace                         = @{
            Enable             = $true
            NewLineAfter       = $true
            IgnoreOneLineBlock = $true
            NoEmptyLineBefore  = $false
        }
        PSUseConsistentIndentation                = @{
            Enable              = $true
            Kind                = 'space'
            IndentationSize     = 4
            PipelineIndentation = 'IncreaseIndentationForFirstPipeline'
        }
        PSUseConsistentWhitespace                 = @{
            Enable                                  = $true
            CheckInnerBrace                         = $true
            CheckOpenBrace                          = $true
            CheckOpenParen                          = $true
            CheckOperator                           = $true
            CheckPipe                               = $true
            CheckPipeForRedundantWhitespace         = $true
            CheckSeparator                          = $true
            CheckParameter                          = $true
            IgnoreAssignmentOperatorInsideHashTable = $true
        }
        PSAlignAssignmentStatement                = @{
            Enable         = $true
            CheckHashtable = $true
            CheckEnums     = $true
        }
        PSUseCorrectCasing                        = @{
            Enable        = $true
            CheckCommands = $true
            CheckKeyword  = $true
            CheckOperator = $true
        }
        PSAvoidUsingCmdletAliases                 = @{
            allowlist = @()
        }
        PSAvoidUsingDoubleQuotesForConstantString = @{
            Enable = $true
        }
        PSAvoidSemicolonsAsLineTerminators        = @{
            Enable = $true
        }
        PSAvoidExclaimOperator                    = @{
            Enable = $true
        }
        PSAvoidLongLines                          = @{
            Enable            = $true
            MaximumLineLength = 120
        }
        PSUseConsistentParametersKind             = @{
            Enable         = $true
            ParametersKind = 'ParamBlock'
        }
        PSUseConsistentParameterSetName           = @{
            Enable = $true
        }
        PSUseSingleValueFromPipelineParameter     = @{
            Enable = $true
        }
        PSUseCompatibleCmdlets                    = @{
            compatibility = @('core-6.1.0-linux', 'core-6.1.0-macos')
        }
    }
}
