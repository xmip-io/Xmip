<#
.SYNOPSIS
    The brand carried to every surface: the Windows icons made from the
    mark, one for each purpose a process of Xmip's has, and each copy a
    repository of its own needs.

.DESCRIPTION
    asset/brand is the one source (asset/brand/README.md). What a surface
    needs that the source does not hold as such is made here from its PNGs,
    the mark never redrawn: xmip-x.ico packs the mark at 16 to 256, each PNG
    as it is; and for each [[badge]] asset/brand/brand.toml names,
    icon/xmip-x-<purpose>.ico packs the mark at each size with that
    purpose's badge in its corner (Add-XmipIconBadge), and
    icon/xmip-x-<purpose>.png is it at 256, for what takes a picture rather
    than an icon. Each Rust executable's build links its purpose's icon with
    its version resource in one resource file (xmip-core-node's
    `executable`; ADR-0053, amendment 2026-12-06), and each .NET executable
    names its own as ApplicationIcon.

    brand.toml names each surface, the file that shows the mark and, where
    the surface is a repository of its own, the copy it keeps;
    Sync-XmipEstate -Brand writes them, and test/Brand.Test.ps1 fails where
    one differs from what this makes. -Preview draws every icon at 16, 32
    and 256 on one sheet, on a light and a dark ground, to judge a badge by.

    Style: doc/governance/powershell-style.md
#>

# The sizes a Windows icon holds; 512 is past what the format says.
[int[]] $script:XmipIconSize = @(16, 32, 48, 64, 128, 256)

function ConvertTo-XmipIcon {
    # An ICO container: its directory, then each PNG whole, as Windows reads
    # PNG images in an icon since Vista; one PNG for each of the sizes.
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)]
        [byte[][]] $Image
    )

    [System.IO.MemoryStream] $stream = [System.IO.MemoryStream]::new()
    [System.IO.BinaryWriter] $writer = [System.IO.BinaryWriter]::new($stream)
    $writer.Write([uint16] 0)
    $writer.Write([uint16] 1)
    $writer.Write([uint16] $Image.Count)
    [uint32] $offset = 6 + 16 * $Image.Count

    for ([int] $at = 0; $at -lt $Image.Count; $at++) {
        [int] $size = $script:XmipIconSize[$at]
        [byte] $side = (256 -le $size) ? 0 : $size
        $writer.Write($side)
        $writer.Write($side)
        $writer.Write([uint16] 0)
        $writer.Write([uint16] 1)
        $writer.Write([uint16] 32)
        $writer.Write([uint32] $Image[$at].Length)
        $writer.Write([uint32] $offset)
        $offset += [uint32] $Image[$at].Length
    }

    foreach ($png in $Image) { $writer.Write($png) }
    $writer.Flush()

    # Whole, one byte[], never its bytes one by one down the pipeline.
    Write-Output -InputObject $stream.ToArray() -NoEnumerate
}

function Get-XmipIconImage {
    # Each size's PNG of the mark, as asset/brand/icon holds it.
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)]
        [string] $Brand
    )

    foreach ($size in $script:XmipIconSize) {
        [string] $png = Join-Path -Path $Brand -ChildPath 'icon', "xmip-x-$size.png"
        Write-Output -InputObject ([System.IO.File]::ReadAllBytes($png)) -NoEnumerate
    }
}

function Get-XmipBrandBadge {
    # Each [[badge]] asset/brand/brand.toml names: its purpose, what it
    # shows, and its glyph's shapes, each a table read alike whatever shape
    # PSToml returns.
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter()]
        [string] $Root = (Get-XmipRepositoryRoot)
    )

    [string] $toml = Join-Path -Path $Root -ChildPath 'asset', 'brand', 'brand.toml'
    $brand = Read-XmipToml -Path $toml
    foreach ($badge in @(Get-TomlValue -Node $brand -Name 'badge' -Default @())) {
        [pscustomobject] @{
            Purpose = [string] (Get-TomlValue -Node $badge -Name 'purpose')
            What    = [string] (Get-TomlValue -Node $badge -Name 'what')
            Shape   = @(@(Get-TomlValue -Node $badge -Name 'shape' -Default @()) |
                    ForEach-Object { ConvertTo-XmipTomlTable -Node $_ })
        }
    }
}

function Get-XmipBrandMade {
    # Everything made from the mark, by its path beneath asset/brand: the
    # plain icon, and each badge's icon and its picture at 256.
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter()]
        [string] $Root = (Get-XmipRepositoryRoot)
    )

    [string] $brand = Join-Path -Path $Root -ChildPath 'asset', 'brand'
    [byte[][]] $plain = @(Get-XmipIconImage -Brand $brand)
    [object[]] $mark = @($plain | ForEach-Object { ConvertFrom-XmipPng -Content $_ })
    [System.Collections.Specialized.OrderedDictionary] $made = [ordered] @{
        'xmip-x.ico' = ConvertTo-XmipIcon -Image $plain
    }

    foreach ($badge in @(Get-XmipBrandBadge -Root $Root)) {
        [byte[][]] $badged = @(foreach ($image in $mark) {
                $drawn = Add-XmipIconBadge -Image $image -Shape $badge.Shape
                , (ConvertTo-XmipPng -Width $drawn.Width -Height $drawn.Height -Pixel $drawn.Pixel)
            })
        $made["icon/xmip-x-$($badge.Purpose).ico"] = ConvertTo-XmipIcon -Image $badged
        $made["icon/xmip-x-$($badge.Purpose).png"] = $badged[-1]
    }

    return $made
}

function Get-XmipBrandSurface {
    # Each surface asset/brand/brand.toml names: what it shows, from where,
    # the copy it keeps, if any, and the file that names it.
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter()]
        [string] $Root = (Get-XmipRepositoryRoot)
    )

    [string] $toml = Join-Path -Path $Root -ChildPath 'asset', 'brand', 'brand.toml'
    $brand = Read-XmipToml -Path $toml

    foreach ($surface in @($brand['surface'])) {
        [pscustomobject] @{
            Name  = [string] $surface['name']
            From  = [string] $surface['from']
            Copy  = ($surface.Contains('copy')) ? [string] $surface['copy'] : ''
            In    = [string] $surface['in']
            Names = [string] $surface['names']
        }
    }
}

function Write-XmipBrand {
    # What is made from the mark written beside it, then each surface's copy,
    # where it differs: safe to run twice. With -Preview, only the sheet of
    # every icon, to that path.
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter()]
        [string] $Root = (Get-XmipRepositoryRoot),

        # Where to write the sheet of every icon at 16, 32 and 256, on a
        # light and a dark ground, rather than writing the brand.
        [Parameter()]
        [string] $Preview = ''
    )

    [string] $brand = Join-Path -Path $Root -ChildPath 'asset', 'brand'
    if ($Preview) {
        [byte[]] $sheet = Get-XmipIconPreview -Brand $brand -Badge @(Get-XmipBrandBadge -Root $Root)
        Write-XmipChangedFile -Path $Preview -Content $sheet -What 'Icon preview'
        return
    }

    [System.Collections.Specialized.OrderedDictionary] $made = Get-XmipBrandMade -Root $Root
    foreach ($name in $made.Keys) {
        Write-XmipChangedFile -Path (
            Join-Path -Path $brand -ChildPath $name) -Content $made[$name] -What 'Brand'
    }

    foreach ($surface in @(Get-XmipBrandSurface -Root $Root | Where-Object Copy)) {
        [byte[]] $content =
        [System.IO.File]::ReadAllBytes((Join-Path -Path $brand -ChildPath $surface.From))
        Write-XmipChangedFile -Path (
            Join-Path -Path $Root -ChildPath $surface.Copy) -Content $content -What 'Brand'
    }
}
