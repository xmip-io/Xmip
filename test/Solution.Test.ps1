#requires -PSEdition Core

<#
    Xmip.slnx is the estate's one .NET solution: every project the estate's
    walk finds (Find-XmipFile), each in the solution folder of the module
    that holds it, and the one VS Code's C# extension opens, as
    .vscode/settings.json names it. Before it, the extension opened by itself
    the only solution in the workspace, the dotnet new template's, whose
    project names Xmip.Module at a version written only when the template is
    packed, and could load neither (the owner, 2026-12-10: *Solve it*). It is
    generated, Sync-XmipEstate -Solution (Write-XmipSolution), for the reason
    ADR-0020 clause 5 gives: a list kept by hand is a second source of truth.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string] $script:Run = 'Sync-XmipEstate -Solution writes it (Write-XmipSolution); run it'
    [string] $script:Solution = InModuleScope Xmip -Parameters @{ Root = $script:Root } {
        param([string] $Root)
        (Get-XmipEstateLayout -Root $Root).Solution
    }
}

Describe 'The estate''s one .NET solution' {
    It 'is what Sync-XmipEstate -Solution writes' {
        [string] $made = InModuleScope Xmip -Parameters @{ Root = $script:Root } {
            param([string] $Root)
            Get-XmipSolutionText -RepositoryRoot $Root
        }

        Test-Path -LiteralPath $script:Solution -PathType Leaf |
            Should-BeTrue -Because $script:Run
        [IO.File]::ReadAllText($script:Solution) |
            Should-BeString -CaseSensitive $made -Because $script:Run
    }

    It 'names each .NET project the estate''s walk finds, and nothing else' {
        [string[]] $walked = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param([string] $Root)
                Find-XmipFile -Path $Root -Filter $script:XmipDotnetProject | ForEach-Object {
                    [IO.Path]::GetRelativePath($Root, $_.FullName).Replace('\', '/')
                }
            }
        )
        [xml] $held = [IO.File]::ReadAllText($script:Solution)
        [string[]] $named = @(
            $held.SelectNodes('//Project') | ForEach-Object { $_.GetAttribute('Path') }
        )

        Write-Host -Object "  $($named.Count) projects in the solution, each one the walk found."
        $walked.Count | Should-BeGreaterThan 15
        @($named | Sort-Object) | Should-BeCollection @($walked | Sort-Object) -Because $script:Run
    }

    It 'is the solution VS Code''s C# extension opens' {
        [string] $settings = Join-Path -Path $script:Root -ChildPath '.vscode/settings.json'
        [string] $named = [regex]::Escape((Split-Path -Leaf -Path $script:Solution))

        Get-Content -LiteralPath $settings -Raw |
            Should-MatchString ('(?m)^\s*"dotnet\.defaultSolution":\s*"' + $named + '"') -Because (
                'the dotnet new template''s solution is the only other, and not the estate''s')
    }
}

Describe 'Write-XmipSolution' {
    # An estate of its own: a module mounting a technology of its own, a
    # dotnet new template's content in the module, and a project the root
    # holds itself.
    BeforeAll {
        [string] $script:Estate = Join-Path -Path $TestDrive -ChildPath 'estate'
        [string] $url = 'url = https://example.org/'
        [string] $new = 'module/a/dotnet/Pack/content/new'
        [hashtable] $files = @{
            '.gitmodules'                          = @(
                '[submodule "module/a"]', '    path = module/a', "    ${url}xmip-core-a.git"
            )
            'module/a/.gitmodules'                 = @(
                '[submodule "b"]', '    path = b', "    ${url}xmip-core-a-b.git"
            )
            'module/a/dotnet/A/A.csproj'           = '<Project />'
            'module/a/dotnet/A.Test/A.Test.csproj' = '<Project />'
            'module/a/b/dotnet/B/B.csproj'         = '<Project />'
            'module/a/dotnet/Pack/Pack.csproj'     = '<Project />'
            "$new/New.csproj"                      = '<Project />'
            "$new/.template.config/template.json"  = '{}'
            'tool/Tool/Tool.csproj'                = '<Project />'
        }

        foreach ($file in $files.Keys) {
            [string] $path = Join-Path -Path $script:Estate -ChildPath $file
            $null = New-Item -ItemType Directory -Path (Split-Path -Parent $path) -Force
            Set-Content -LiteralPath $path -Value $files[$file]
        }

        [string] $script:Written = InModuleScope Xmip -Parameters @{ Root = $script:Estate } {
            param([string] $Root)
            (Get-XmipEstateLayout -Root $Root).Solution
        }
    }

    It 'writes nothing with -WhatIf' {
        InModuleScope Xmip -Parameters @{ Root = $script:Estate } {
            param([string] $Root)
            Write-XmipSolution -RepositoryRoot $Root -WhatIf
        }

        Test-Path -LiteralPath $script:Written | Should-BeFalse
    }

    It 'puts each project in its module''s folder, each folder above it, the root''s own last' {
        InModuleScope Xmip -Parameters @{ Root = $script:Estate } {
            param([string] $Root)
            Mock Write-XmipStep { }
            Write-XmipSolution -RepositoryRoot $Root
        }
        [string[]] $expected = @(
            '<Solution>'
            '  <Folder Name="/module/" />'
            '  <Folder Name="/module/a/">'
            '    <Project Path="module/a/dotnet/A/A.csproj" />'
            '    <Project Path="module/a/dotnet/A.Test/A.Test.csproj" />'
            '    <Project Path="module/a/dotnet/Pack/Pack.csproj" />'
            '  </Folder>'
            '  <Folder Name="/module/a/b/">'
            '    <Project Path="module/a/b/dotnet/B/B.csproj" />'
            '  </Folder>'
            '  <Project Path="tool/Tool/Tool.csproj" />'
            '</Solution>'
        )

        [IO.File]::ReadAllText($script:Written) |
            Should-BeString -CaseSensitive (($expected -join "`n") + "`n")
    }

    It 'writes nothing on a second run' {
        InModuleScope Xmip -Parameters @{ Root = $script:Estate } {
            param([string] $Root)
            Mock Write-XmipStep { }
            Write-XmipSolution -RepositoryRoot $Root
            Should-Invoke -CommandName Write-XmipStep -Times 0 -Exactly
        }
    }
}
