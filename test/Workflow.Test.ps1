#requires -PSEdition Core

<#
    ADR-0016, amendment 2026-11-27: a module builds only inside the estate
    and takes what every crate shares from the root, so what a module
    repository keeps of the estate's own is what git and GitHub read from
    its folder: its workflow, .github/workflows/verify.yml, its .gitignore,
    .gitattributes, .editorconfig and LICENSE. Each is its template's, byte
    for byte, as Sync-XmipEstate -Workflow writes it (Write-XmipWorkflow);
    the files a repository keeps as its own are named in
    $script:XmipTemplateOwn, and the two workflows of their own call the
    template's shared workflow for the crate as it does. A repository takes
    the template of the language its manifest entry declares, and one whose
    language has none, an example, keeps no workflow (amendment 2026-11-28).
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [object[]] $script:Plan = @(
        InModuleScope Xmip -Parameters @{ Root = $script:Root } {
            param($Root)
            Get-XmipWorkflowPlan -RepositoryRoot $Root
        }
    )
}

Describe 'What a module keeps from its template is its template''s' {
    It 'holds every file a module keeps from its template identical to it' {
        [string[]] $differing = @(
            $script:Plan |
                Where-Object {
                    [byte[]] $held =
                    [IO.File]::ReadAllBytes((Join-Path -Path $script:Root -ChildPath $_.Path))
                    [byte[]] $made = [IO.File]::ReadAllBytes((
                            Join-Path -Path $script:Root -ChildPath $_.Template))
                    -not [System.Linq.Enumerable]::SequenceEqual($held, $made)
                } |
                ForEach-Object -MemberName Path
        )
        # Each file a module keeps, by its path in the module, to how many keep it.
        [hashtable] $count = @{}
        foreach ($file in $script:Plan) {
            [string] $kept = $file.Template -replace '^template/[^/]+/'
            $count[$kept] = 1 + ($count[$kept] ?? 0)
        }

        Write-Host -Object "  $($script:Plan.Count) files modules keep, each its template's."
        [string[]] $every = @(
            '.github/workflows/verify.yml'
            '.gitignore'
            '.gitattributes'
            '.editorconfig'
            'LICENSE'
        )
        foreach ($kept in $every) {
            $count[$kept] | Should-BeGreaterThan 200 -Because "every module keeps its $kept"
        }
        $differing | Should-BeCollection -Count 0 -Because (
            'Sync-XmipEstate -Workflow writes each from its template; run it')
    }

    It 'leaves out every file a repository keeps as its own' {
        [string[]] $own = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param($Root)
                [hashtable] $named = $script:XmipTemplateOwn
                Get-XmipSubmodule -Root $Root -Recurse |
                    Where-Object { $named.ContainsKey($_.Repository) } |
                    ForEach-Object {
                        [string] $at = $_.Path
                        foreach ($file in $named[$_.Repository]) {
                            "$at/$file"
                        }
                    }
            }
        )

        $own.Count | Should-Be 11 -Because 'four repositories keep 11 files of their own'
        foreach ($path in $own) {
            $script:Plan.Path | Should-NotContainCollection $path
        }
    }

    It 'verifies the crate and any .NET project of its own through the templates'' workflows' {
        [string] $template =
        Join-Path -Path $script:Root -ChildPath 'template/rust/.github/workflows/verify.yml'
        # The first uses: line, the file read whole so it is closed at once.
        [string] $shared = [IO.File]::ReadAllLines($template).Where(
            { $_ -match '^\s*uses:' }, 'First')[0].Trim()
        # A repository holding .NET projects verifies them as the .NET
        # template does, through its shared workflow, never steps of its own.
        [string] $dotnetTemplate =
        Join-Path -Path $script:Root -ChildPath 'template/dotnet/.github/workflows/verify.yml'
        [string] $dotnetShared = [IO.File]::ReadAllLines($dotnetTemplate).Where(
            { $_ -match '^\s*uses:' }, 'First')[0].Trim()
        [string[]] $own = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param($Root)
                [hashtable] $named = $script:XmipTemplateOwn
                Get-XmipSubmodule -Root $Root -Recurse |
                    Where-Object {
                        $named.ContainsKey($_.Repository) -and
                        $script:XmipWorkflowPath -in $named[$_.Repository]
                    } |
                    ForEach-Object { "$($_.Path)/$script:XmipWorkflowPath" }
            }
        )

        $own.Count | Should-Be 2
        foreach ($path in $own) {
            $script:Plan.Path | Should-NotContainCollection $path
            [string] $workflow =
            Get-Content -LiteralPath (Join-Path -Path $script:Root -ChildPath $path) -Raw
            $workflow | Should-MatchString ([regex]::Escape($shared)) -Because $path

            [string] $mount = $path -replace '/\.github/workflows/verify\.yml$'
            [string] $at = Join-Path -Path $script:Root -ChildPath $mount
            [string[]] $project = @(& git -C $at ls-files -- '*.csproj')

            if ($project.Count -gt 0) {
                $workflow | Should-MatchString ([regex]::Escape($dotnetShared)) -Because $path
                $workflow | Should-NotMatchString 'global-json-file' -Because (
                    "$path installs no SDK")
            }
        }
    }

    It 'calls the shared workflows of the .github repository architecture.toml''s owner keeps' {
        # ADR-0016, amendment 2026-12-04: a workflow's uses: cannot read the
        # manifest, so each template's names the owner and this holds it.
        [string] $manifest = Join-Path -Path $script:Root -ChildPath 'architecture.toml'
        [string] $owner = [string] (Get-XmipManifest -Path $manifest).owner
        [string] $shared = '(?m)^\s*uses:\s*' + [regex]::Escape($owner) + '/\.github/'
        [string[]] $template = @(
            Get-ChildItem -LiteralPath (
                Join-Path -Path $script:Root -ChildPath 'template') -Directory |
                ForEach-Object {
                    Join-Path -Path $_.FullName -ChildPath '.github/workflows/verify.yml'
                } |
                Where-Object { Test-Path -LiteralPath $_ -PathType Leaf }
        )

        $template.Count | Should-BeGreaterThan 1
        foreach ($path in $template) {
            Get-Content -LiteralPath $path -Raw | Should-MatchString $shared -Because $path
        }
    }

    It 'gives no workflow to a repository whose declared language no template is made for' {
        # ADR-0016, amendment 2026-11-28: an example in C, Go, Java or Python
        # is no Rust crate, and the Rust template's workflow there would fail
        # at its first cargo step; the language is the manifest entry's.
        [string[]] $bare = @(
            InModuleScope Xmip -Parameters @{ Root = $script:Root } {
                param($Root)
                $manifest = Get-XmipManifest -Path (Get-XmipEstateLayout -Root $Root).Manifest
                [string[]] $made = @(Get-TomlKey -Node $manifest.crate.template)
                [string[]] $other = @($manifest.repositories |
                        Where-Object { $_.primaryCrate.language -notin $made } |
                        ForEach-Object -MemberName name)
                Get-XmipSubmodule -Root $Root -Recurse |
                    Where-Object -Property Repository -In -Value $other |
                    ForEach-Object { "$($_.Path)/$script:XmipWorkflowPath" }
            }
        )

        $bare.Count | Should-BeGreaterThan 0 -Because 'the examples are mounted'
        foreach ($path in $bare) {
            $script:Plan.Path | Should-NotContainCollection $path
            [string] $full = Join-Path -Path $script:Root -ChildPath $path
            Test-Path -LiteralPath $full | Should-BeFalse -Because (
                "$path would run a template made for another language")
        }
    }

    It 'writes a workflow that differs from its template, and leaves an equal one' {
        # A template and two modules: a's changed by hand, b's its template's.
        [string] $estate = Join-Path -Path $TestDrive -ChildPath 'estate'
        [string] $from =
        Join-Path -Path $estate -ChildPath 'template/rust/.github/workflows/verify.yml'
        [string] $a = Join-Path -Path $estate -ChildPath 'module/a/.github/workflows/verify.yml'
        [string] $b = Join-Path -Path $estate -ChildPath 'module/b/.github/workflows/verify.yml'

        foreach ($path in $from, $a, $b) {
            $null = New-Item -ItemType Directory -Force -Path (Split-Path -Path $path -Parent)
        }

        Set-Content -LiteralPath $from -Value 'name: Verify' -NoNewline
        Set-Content -LiteralPath $a -Value 'name: Mine' -NoNewline
        Copy-Item -LiteralPath $from -Destination $b

        InModuleScope Xmip -Parameters @{ Root = $estate } {
            param($Root)
            Mock Write-XmipStep { }
            Mock Get-XmipWorkflowPlan {
                foreach ($one in 'a', 'b') {
                    [pscustomobject]@{
                        Path     = "module/$one/.github/workflows/verify.yml"
                        Template = 'template/rust/.github/workflows/verify.yml'
                    }
                }
            }

            Write-XmipWorkflow -RepositoryRoot $Root

            # One written, a's; b already was its template's.
            Should-Invoke -CommandName Write-XmipStep -Times 1 -Exactly
        }

        foreach ($path in $a, $b) {
            Get-Content -LiteralPath $path -Raw | Should-Be 'name: Verify'
        }
    }
}
