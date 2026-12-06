#requires -PSEdition Core
#requires -Version 7.7.0

<#
.SYNOPSIS
    One sheet of every icon Write-XmipBrand makes, at 16, 32 and 256, each
    named, on a light ground and on a dark one: what a badge is judged by
    before it lands (Write-XmipBrand -Preview).

.DESCRIPTION
    The mark comes first, then each [[badge]] in the order
    asset/brand/brand.toml gives them, seven to a row. Each is drawn at its
    true size, 256 above, 32 and 16 beneath it, its purpose written under
    them in a small font of its own, so the sheet is made alike on every
    system with nothing but ConvertTo-XmipPng.

    Style: doc/governance/powershell-style.md
#>

# A five by seven font for a purpose's words, an eighth row for g, j, p, q
# and y to drop to: each letter's rows, top first, the leftmost of five
# dots the highest bit.
[hashtable] $script:XmipPreviewFont = @{
    'a' = '0 0 14 1 15 17 15'; 'b' = '16 16 22 25 17 17 30'; 'c' = '0 0 14 16 16 17 14'
    'd' = '1 1 13 19 17 17 15'; 'e' = '0 0 14 17 31 16 14'; 'f' = '6 9 8 28 8 8 8'
    'g' = '0 0 15 17 17 15 1 14'; 'h' = '16 16 22 25 17 17 17'; 'i' = '4 0 12 4 4 4 14'
    'j' = '2 0 6 2 2 2 18 12'; 'k' = '16 16 18 20 24 20 18'; 'l' = '12 4 4 4 4 4 14'
    'm' = '0 0 26 21 21 17 17'; 'n' = '0 0 22 25 17 17 17'; 'o' = '0 0 14 17 17 17 14'
    'p' = '0 0 30 17 17 30 16 16'; 'q' = '0 0 15 17 17 15 1 1'; 'r' = '0 0 22 25 16 16 16'
    's' = '0 0 15 16 14 1 30'; 't' = '8 8 28 8 8 9 6'; 'u' = '0 0 17 17 17 19 13'
    'v' = '0 0 17 17 17 10 4'; 'w' = '0 0 17 17 21 21 10'; 'x' = '0 0 17 10 4 10 17'
    'y' = '0 0 17 17 17 15 1 14'; 'z' = '0 0 31 2 4 8 31'; '-' = '0 0 0 31 0 0 0'
}

function Get-XmipIconPreview {
    # The sheet, as a PNG: the mark and each badge, on a light ground and
    # on a dark one.
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory = $true)]
        [string] $Brand,

        [Parameter(Mandatory = $true)]
        [object[]] $Badge
    )

    [int[]] $sizes = @(256, 32, 16)
    $mark = @($sizes | ForEach-Object {
            [string] $file = Join-Path $Brand "icon/xmip-x-$_.png"
            ConvertFrom-XmipPng -Content ([System.IO.File]::ReadAllBytes($file))
        })
    $drawn = [System.Collections.Generic.List[object]]::new()
    $drawn.Add([pscustomobject] @{ Name = 'mark'; Image = $mark })
    foreach ($one in $Badge) {
        $badged = @($mark | ForEach-Object { Add-XmipIconBadge -Image $_ -Shape $one.Shape })
        $drawn.Add([pscustomobject] @{ Name = $one.Purpose; Image = $badged })
    }

    [int] $rows = [Math]::Ceiling($drawn.Count / 7)
    $sheet = [pscustomobject] @{ Width = 16 + 7 * 272; Height = 2 * $rows * 330 }
    [byte[]] $blank = [byte[]]::new(4 * $sheet.Width * $sheet.Height)
    $sheet | Add-Member -NotePropertyName Pixel -NotePropertyValue $blank
    [byte[][]] $grounds = @([byte[]] @(0xF3, 0xF3, 0xF3), [byte[]] @(0x1F, 0x1F, 0x1F))
    for ([int] $ground = 0; $ground -lt 2; $ground++) {
        [int] $top = $ground * $rows * 330
        Set-XmipPreviewGround -Sheet $sheet -Top $top -Height ($rows * 330) -Color $grounds[$ground]
        for ([int] $at = 0; $at -lt $drawn.Count; $at++) {
            [int] $left = 16 + 272 * ($at % 7)
            [int] $cellTop = $top + 16 + 330 * [Math]::Floor($at / 7)
            $cell = @{ Sheet = $sheet; Drawn = $drawn[$at]; Left = $left; Top = $cellTop }
            Add-XmipPreviewCell @cell -Ground $ground
        }
    }
    ConvertTo-XmipPng -Width $sheet.Width -Height $sheet.Height -Pixel $sheet.Pixel
}

function Add-XmipPreviewCell {
    # One icon's cell: 256 above, 32 and 16 beneath, its name under them.
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject] $Sheet,

        [Parameter(Mandatory = $true)]
        [pscustomobject] $Drawn,

        [Parameter(Mandatory = $true)]
        [int] $Left,

        [Parameter(Mandatory = $true)]
        [int] $Top,

        [Parameter(Mandatory = $true)]
        [int] $Ground
    )

    Add-XmipPreviewImage -Sheet $Sheet -Image $Drawn.Image[0] -Left $Left -Top $Top
    Add-XmipPreviewImage -Sheet $Sheet -Image $Drawn.Image[1] -Left $Left -Top ($Top + 264)
    Add-XmipPreviewImage -Sheet $Sheet -Image $Drawn.Image[2] -Left ($Left + 48) -Top ($Top + 272)
    [byte[]] $ink = if ($Ground -eq 0) { @(0x33, 0x33, 0x33) } else { @(0xDD, 0xDD, 0xDD) }
    Add-XmipPreviewText -Sheet $Sheet -Text $Drawn.Name -Left $Left -Top ($Top + 296) -Color $ink
}

function Set-XmipPreviewGround {
    # A band of the sheet, $Height rows from $Top, filled with one opaque
    # color, a row made once and copied.
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject] $Sheet,

        [Parameter(Mandatory = $true)]
        [int] $Top,

        [Parameter(Mandatory = $true)]
        [int] $Height,

        [Parameter(Mandatory = $true)]
        [byte[]] $Color
    )

    [int] $stride = 4 * $Sheet.Width
    [byte[]] $row = [byte[]]::new($stride)
    for ([int] $at = 0; $at -lt $stride; $at += 4) {
        $row[$at] = $Color[0]
        $row[$at + 1] = $Color[1]
        $row[$at + 2] = $Color[2]
        $row[$at + 3] = 255
    }
    for ([int] $line = $Top; $line -lt $Top + $Height; $line++) {
        [Array]::Copy($row, 0, $Sheet.Pixel, $line * $stride, $stride)
    }
}

function Add-XmipPreviewImage {
    # An image laid over the opaque sheet at its true size, by its alpha.
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject] $Sheet,

        [Parameter(Mandatory = $true)]
        [pscustomobject] $Image,

        [Parameter(Mandatory = $true)]
        [int] $Left,

        [Parameter(Mandatory = $true)]
        [int] $Top
    )

    [byte[]] $from = $Image.Pixel
    [byte[]] $to = $Sheet.Pixel
    for ([int] $y = 0; $y -lt $Image.Height; $y++) {
        for ([int] $x = 0; $x -lt $Image.Width; $x++) {
            [int] $source = 4 * ($y * $Image.Width + $x)
            [int] $alpha = $from[$source + 3]
            if ($alpha -eq 0) { continue }
            [int] $target = 4 * (($Top + $y) * $Sheet.Width + $Left + $x)
            for ([int] $channel = 0; $channel -lt 3; $channel++) {
                [int] $under = $to[$target + $channel] * (255 - $alpha)
                [int] $mixed = $from[$source + $channel] * $alpha + $under
                $to[$target + $channel] = [byte] [Math]::Round($mixed / 255.0)
            }
        }
    }
}

function Add-XmipPreviewText {
    # Words in the preview's font, each dot two pixels square.
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [pscustomobject] $Sheet,

        [Parameter(Mandatory = $true)]
        [string] $Text,

        [Parameter(Mandatory = $true)]
        [int] $Left,

        [Parameter(Mandatory = $true)]
        [int] $Top,

        [Parameter(Mandatory = $true)]
        [byte[]] $Color
    )

    for ([int] $letter = 0; $letter -lt $Text.Length; $letter++) {
        [string] $key = [string] $Text[$letter]
        if (-not $script:XmipPreviewFont.ContainsKey($key)) { continue }
        [int[]] $dots = $script:XmipPreviewFont[$key] -split ' '
        for ([int] $row = 0; $row -lt $dots.Count; $row++) {
            for ([int] $column = 0; $column -lt 5; $column++) {
                if (-not ($dots[$row] -band (16 -shr $column))) { continue }
                [int] $across = $Left + 12 * $letter + 2 * $column
                [int] $corner = ($Top + 2 * $row) * $Sheet.Width + $across
                foreach ($pixel in @(0, 1, $Sheet.Width, $Sheet.Width + 1)) {
                    [int] $at = 4 * ($corner + $pixel)
                    $Sheet.Pixel[$at] = $Color[0]
                    $Sheet.Pixel[$at + 1] = $Color[1]
                    $Sheet.Pixel[$at + 2] = $Color[2]
                }
            }
        }
    }
}
