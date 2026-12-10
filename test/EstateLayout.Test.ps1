#requires -PSEdition Core

<#
    The estate's files and its working area's folders are named in one place,
    Get-XmipEstateLayout, so a renamed file or a moved folder is one edit.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    [string] $script:ModuleFolder = Join-Path -Path $script:Root -ChildPath 'Xmip'
}

Describe 'The estate layout' {
    # Where cargo builds follows CARGO_TARGET_DIR, which this run may have
    # inherited from the landing running it (its copy of the runtime
    # library): saved, cleared and given back. Assigning $null removes an
    # environment variable, and asks nothing of one that is not there.
    BeforeAll {
        $script:TargetWas = $env:CARGO_TARGET_DIR
        $env:CARGO_TARGET_DIR = $null
    }

    AfterAll {
        $env:CARGO_TARGET_DIR = $script:TargetWas
    }

    It 'answers cargo''s build directory by cargo''s rule' {
        InModuleScope Xmip -Parameters @{ Estate = (
                Join-Path -Path $TestDrive -ChildPath 'estate')
        } {
            param([string] $Estate)
            [string] $elsewhere = Join-Path -Path $TestDrive -ChildPath 'built'

            try {
                (Get-XmipEstateLayout -Root $Estate).Build |
                    Should-Be (Join-Path -Path $Estate -ChildPath 'target')
                $env:CARGO_TARGET_DIR = $elsewhere
                (Get-XmipEstateLayout -Root $Estate).Build | Should-Be $elsewhere
            }
            finally {
                $env:CARGO_TARGET_DIR = $null
            }
        }
    }

    It 'answers every path under the root it is given' {
        InModuleScope Xmip -Parameters @{ Estate = (
                Join-Path -Path $TestDrive -ChildPath 'estate')
        } {
            param([string] $Estate)

            [pscustomobject] $layout = Get-XmipEstateLayout -Root $Estate

            foreach ($property in $layout.PSObject.Properties) {
                $property.Value | Should-BeLikeString "$Estate*"
            }

            $layout.Manifest |
                Should-Be (Join-Path -Path $Estate -ChildPath $script:XmipManifestName)
            $layout.SystemTest | Should-BeLikeString "$($layout.Work)*"
        }
    }

    It 'is the only module code that names the working area or the estate''s files' {
        # Read as tokens, so a comment or help text may say where something
        # is; a string in code asks the layout.
        [string] $named = '\.local-work|architecture\.toml|prerequisite\.toml|Xmip\.slnx'
        [string[]] $spelled = @(Get-ChildItem -LiteralPath $script:ModuleFolder -Filter '*.ps1' |
                Where-Object { $_.Name -ne 'Get-XmipEstateLayout.ps1' } |
                ForEach-Object {
                    [System.Management.Automation.Language.Token[]] $tokens = $null
                    $null = [System.Management.Automation.Language.Parser]::ParseFile(
                        $_.FullName, [ref] $tokens, [ref] $null)
                    [string] $file = $_.Name
                    $tokens | Where-Object {
                        $_.Kind -in 'StringLiteral', 'StringExpandable', 'HereStringLiteral',
                        'HereStringExpandable' -and $_.Text -match $named
                    } | ForEach-Object { "${file}:$($_.Extent.StartLineNumber)" }
                })

        $spelled | Should-BeCollection -Count 0
    }
}
