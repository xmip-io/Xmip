<#
.SYNOPSIS
    The files every module repository keeps from its template, its workflow
    `.github/workflows/verify.yml` among them, each written from the
    template the repository's language is made from.

.DESCRIPTION
    A module builds only inside the estate and takes everything else every
    crate shares from the root (ADR-0016, amendment 2026-11-27). What git
    and GitHub read from the repository's own folder stays there: the
    workflow, which GitHub runs only from there, the .gitignore and
    .gitattributes git reads per repository, the .editorconfig an editor
    reads beside the files, and the LICENSE that goes wherever the
    repository goes. Each is written from `template/<language>` by
    Sync-XmipEstate -Workflow, and held identical to it by
    test/Workflow.Test.ps1. A repository takes the template of the language
    its own entry in architecture.toml declares (ADR-0058, amendment
    2026-11-17); one whose language no template is made for, an example in
    C, Go, Java or Python, is written none (ADR-0016, amendment 2026-11-28),
    and a file a repository does not hold is not given to it.

    Style: doc/governance/powershell-style.md
#>

# What a module repository keeps from its template, each from the
# repository's root and `/`-separated.
[string[]] $script:XmipTemplateFile = @(
    '.github/workflows/verify.yml'
    '.gitignore'
    '.gitattributes'
    '.editorconfig'
    'LICENSE'
)

# Where a repository keeps its workflow, a template too.
[string] $script:XmipWorkflowPath = '.github/workflows/verify.yml'

# The files a repository keeps as its own. Four build a second language
# beside the crate, so each ignores and lays out that language's files too:
# the module boundary's .NET binding and surface, the GUI's, the VS Code
# extension's TypeScript shell and operate's .NET surface tests; the
# boundary and the extension verify that language in a workflow of their own
# (ADR-0052 clause 6). The boundary is Apache-2.0, the rest of Xmip
# AGPL-3.0-or-later (ADR-0075).
[hashtable] $script:XmipTemplateOwn = @{
    'xmip-core-abi'        = @($script:XmipWorkflowPath, '.gitignore', '.editorconfig', 'LICENSE')
    'xmip-core-gui'        = @('.gitignore', '.editorconfig')
    'xmip-core-gui-vscode' = @($script:XmipWorkflowPath, '.gitignore', '.editorconfig')
    'xmip-core-operate'    = @('.gitignore', '.editorconfig')
}

function Get-XmipWorkflowPlan {
    <#
        .SYNOPSIS
            Each file a module repository holds and keeps from its template,
            but in the templates, the repositories whose language no template
            is made for and the files a repository keeps as its own: Path,
            the repository's file, and Template, the template's it is written
            from, each from the root and `/`-separated.

        .PARAMETER RepositoryRoot
            The estate's root.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot
    )

    # Each declared repository's language as the manifest's reader resolves
    # it, and the languages a template is made for. A template is no
    # repository of the estate's tree, so it has no language here.
    $manifest = Get-XmipManifest -Path (Get-XmipEstateLayout -Root $RepositoryRoot).Manifest
    [hashtable] $languageOf = @{}

    foreach ($entry in @($manifest.repositories)) {
        $languageOf[[string] $entry.name] = [string] $entry.primaryCrate.language
    }

    $templates = Get-TomlValue -Node $manifest.crate -Name 'template' -Default @{}
    [string[]] $made = @(Get-TomlKey -Node $templates)

    foreach ($mounted in @(Get-XmipSubmodule -Root $RepositoryRoot -Recurse)) {
        [string] $language = $languageOf[$mounted.Repository]

        if ($language -notin $made) {
            continue
        }

        [string[]] $own = $script:XmipTemplateOwn[$mounted.Repository] ?? @()

        foreach ($file in $script:XmipTemplateFile) {
            [string] $template = "template/$language/$file"
            [string] $path = "$($mounted.Path)/$file"
            [string] $held = Join-Path -Path $RepositoryRoot -ChildPath $path

            # What is kept, or is the template itself, is skipped before the
            # storage is asked.
            if ($file -in $own -or $path -eq $template -or
                -not (Test-Path -LiteralPath $held -PathType Leaf)) {
                continue
            }

            [pscustomobject]@{ Path = $path; Template = $template }
        }
    }
}

function Write-XmipWorkflow {
    <#
        .SYNOPSIS
            Each file a module keeps from its template written where the two
            differ: safe to run twice. Write-XmipChangedFile asks for each
            file it writes, so -WhatIf reaches every one.

        .PARAMETER RepositoryRoot
            The estate's root.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSShouldProcess', '',
        Justification = 'Write-XmipChangedFile asks for each file; -WhatIf reaches it.')]
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter()]
        [string] $RepositoryRoot = (Get-XmipRepositoryRoot)
    )

    foreach ($planned in @(Get-XmipWorkflowPlan -RepositoryRoot $RepositoryRoot)) {
        [string] $template = Join-Path -Path $RepositoryRoot -ChildPath $planned.Template
        [hashtable] $written = @{
            Path    = Join-Path -Path $RepositoryRoot -ChildPath $planned.Path
            Content = [System.IO.File]::ReadAllBytes($template)
            What    = 'Template file'
        }
        Write-XmipChangedFile @written
    }
}
