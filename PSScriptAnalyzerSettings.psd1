# The rules Invoke-Formatter formats the estate's PowerShell by, the landing's
# check and Sync-XmipEstate -Format alike (Format-XmipSource; ADR-0021,
# amendment 2026-12-09). They are VS Code's PowerShell extension's
# Format Document, set as .vscode/settings.json's powershell.codeFormatting
# settings set them: change one, change the other. The layout they keep is
# doc/governance/powershell-style.md's.
@{
    IncludeRules = @(
        'PSPlaceOpenBrace'
        'PSPlaceCloseBrace'
        'PSUseConsistentIndentation'
        'PSUseConsistentWhitespace'
        'PSAlignAssignmentStatement'
    )

    Rules        = @{
        PSPlaceOpenBrace           = @{
            Enable             = $true
            OnSameLine         = $true
            NewLineAfter       = $true
            IgnoreOneLineBlock = $true
        }

        PSPlaceCloseBrace          = @{
            Enable             = $true
            NewLineAfter       = $true
            IgnoreOneLineBlock = $true
        }

        PSUseConsistentIndentation = @{
            Enable              = $true
            IndentationSize     = 4
            PipelineIndentation = 'IncreaseIndentationForFirstPipeline'
            Kind                = 'space'
        }

        PSUseConsistentWhitespace  = @{
            Enable                          = $true
            CheckOpenBrace                  = $true
            CheckOpenParen                  = $true
            CheckOperator                   = $true
            CheckSeparator                  = $true
            CheckInnerBrace                 = $true
            CheckParameter                  = $false
            CheckPipe                       = $true
            CheckPipeForRedundantWhitespace = $false
        }

        PSAlignAssignmentStatement = @{
            Enable         = $true
            CheckHashtable = $true
            CheckEnums     = $false
        }
    }
}
