#requires -PSEdition Core

<#
    Every surface shows the Xmip mark, and shows the one asset/brand holds.

    The owner, 2026-11-04: *Why dont we use the brand, the assets, the
    Icons. For the VS Code extension and executables and what not?*
    asset/brand/brand.toml names each surface: what it shows, the copy it
    keeps where it is a repository of its own, and the file that names it.
    Held here: the icons made from the mark, plain and with each purpose's
    badge, are what Write-XmipBrand makes of it now, each purpose has one
    badge a surface carries, each copy is the source byte for byte, and
    each surface's file names what it shows. Sync-XmipEstate -Brand writes
    what differs. The owner, 2026-12-06: *Also the processes started by Xmip
    has to have the Xmip icon. It would be great if the icon could have a
    sub icon. Sub icon for what it does.*
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    [string] $script:Brand = Join-Path -Path $script:Root -ChildPath 'asset/brand'
    [object[]] $script:Surface = @(InModuleScope Xmip { Get-XmipBrandSurface })

    <#
        .SYNOPSIS
        Whether the file at -Path holds -Content byte for byte; a file that is
        not there holds nothing.
    #>
    function Test-XmipSameByte {
        [CmdletBinding()]
        [OutputType([bool])]
        param(
            [Parameter(Mandatory)]
            [string] $Path,

            [Parameter(Mandatory)]
            [AllowEmptyCollection()]
            [byte[]] $Content
        )

        if (-not (Test-Path -LiteralPath $Path)) {
            return $false
        }

        [byte[]] $held = [System.IO.File]::ReadAllBytes($Path)
        return [System.Linq.Enumerable]::SequenceEqual($held, $Content)
    }
}

Describe 'The brand' {
    It 'names surfaces' {
        $script:Surface.Count | Should-BeGreaterThan 0
    }

    It 'holds the icons made from the mark as they are made now' {
        $made = InModuleScope Xmip -Parameters @{ Root = $script:Root } {
            param($Root) Get-XmipBrandMade -Root $Root
        }
        $made.Count | Should-BeGreaterThan 1
        foreach ($name in $made.Keys) {
            Test-XmipSameByte -Path (
                Join-Path -Path $script:Brand -ChildPath $name) -Content $made[$name] |
                Should-BeTrue -Because "Sync-XmipEstate -Brand writes $name"
        }
    }

    It 'gives each purpose one badge, and a surface carries each' {
        [object[]] $badge = @(InModuleScope Xmip { Get-XmipBrandBadge })
        [string[]] $purpose = @($badge.Purpose)
        $purpose.Count | Should-BeGreaterThan 0
        @($purpose | Sort-Object -Unique).Count | Should-Be $purpose.Count
        [string[]] $shown = @($script:Surface.From)
        foreach ($one in $badge) {
            $one.Shape.Count | Should-BeGreaterThan 0 -Because "$($one.Purpose) draws a glyph"
            [string] $file = "icon/xmip-x-$($one.Purpose)"
            [string[]] $carried = @("$file.ico", "$file.png")
            @($shown | Where-Object { $_ -in $carried }).Count |
                Should-BeGreaterThan 0 -Because "a process shows the $($one.Purpose) badge"
        }
    }

    It 'holds every copy byte for byte as asset/brand holds its source' {
        foreach ($surface in @($script:Surface | Where-Object -Property Copy)) {
            [string] $from = Join-Path -Path $script:Brand -ChildPath $surface.From
            [byte[]] $source = [System.IO.File]::ReadAllBytes($from)
            [string] $because = "$($surface.Name) keeps $($surface.Copy); Sync-XmipEstate -Brand"
            Test-XmipSameByte -Path (
                Join-Path -Path $script:Root -ChildPath $surface.Copy) -Content $source |
                Should-BeTrue -Because $because
        }
    }

    It 'carries the extension icon into the VSIX VS Code reads' {
        [string] $extension =
        Join-Path -Path $script:Root -ChildPath 'module/core/operation/gui/vscode/extension'
        $package = Get-Content -Raw -LiteralPath (
            Join-Path -Path $extension -ChildPath 'package.json') |
            ConvertFrom-Json
        [string] $manifest = InModuleScope Xmip -Parameters @{ Package = $package } {
            param($Package) Get-XmipExtensionManifest -Package $Package
        }
        $manifest | Should-MatchString '<Icon>extension/media/xmip-x\.png</Icon>'
        $manifest | Should-MatchString 'Icons\.Default" Path="extension/media/xmip-x\.png"'
    }

    It 'has each surface name what it shows' {
        foreach ($surface in $script:Surface) {
            Test-Path -LiteralPath (Join-Path -Path $script:Brand -ChildPath $surface.From) |
                Should-BeTrue
            [string] $text =
            Get-Content -Raw -LiteralPath (Join-Path -Path $script:Root -ChildPath $surface.In)
            $text.Contains($surface.Names) |
                Should-BeTrue -Because "$($surface.Name): $($surface.In) names $($surface.Names)"
        }
    }
}
