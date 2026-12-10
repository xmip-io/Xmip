<#
.SYNOPSIS
    The mark with a purpose's badge: what each process Xmip starts shows
    for what it does (ADR-0053, amendment 2026-12-06).

.DESCRIPTION
    The owner, 2026-12-06: *Also the processes started by Xmip has to have
    the Xmip icon. It would be great if the icon could have a sub icon. Sub
    icon for what it does.* The mark stays as drawn, each size's PNG as
    asset/brand/icon holds it. In its lower right corner the mark is
    cleared in a gap, and a disc of fold green sits there with the purpose's
    glyph cut out of it, so the glyph shows whatever lies behind the icon
    and the badge uses no color the brand does not have. The glyph is the
    shapes asset/brand/brand.toml gives each [[badge]], on a disc whose
    center is 0,0 and whose edge is 1 away, y running down: lines (round
    ended, closed or not), rings, dots, ovals and filled convex shapes. A
    line is never drawn thinner than 1.25 pixels, so the glyph holds at 16.

    Every edge is the distance to it, smoothed over one pixel, with nothing
    but sums, products and square roots, so the same .NET draws the same
    bytes on every system. The disc's radius is 0.22 of the icon and a
    pixel, its gap 0.035 and 0.6 of a pixel: a larger share of a small icon,
    and at 256 a cut that leaves the mark's lower right arm a clear wedge
    rather than a sliver along the gap. The loops are written out, since a
    function called a pixel would cost PowerShell more than the drawing.

    Style: doc/governance/powershell-style.md
#>

# Fold green, the folded corner of the mark (asset/brand/README.md): the
# badge's disc.
[byte[]] $script:XmipBadgeColor = @(0x2a, 0x9e, 0x46)

# A line's width where a shape names none, in the disc's radii.
[double] $script:XmipBadgeWidth = 0.22

function ConvertTo-XmipBadgePart {
    # A glyph's shapes as the parts its distance is the least of: a
    # segment (0, from, along, 1 / length², half width), a ring (1, center,
    # radius, half width), a dot (2, center, radius), an oval (3, center,
    # radii, half width), or a filled convex shape (4, its edges' count, and
    # each edge as a segment's from, along and 1 / length²).
    [CmdletBinding()]
    [OutputType([double[]])]
    param(
        [Parameter(Mandatory)]
        [object[]] $Shape,

        # The thinnest a line is drawn, in the disc's radii.
        [Parameter(Mandatory)]
        [double] $Thinnest
    )

    foreach ($said in $Shape) {
        [double] $width = $script:XmipBadgeWidth
        if ($said.Contains('width')) { $width = $said['width'] }
        [double] $half = [Math]::Max($width, $Thinnest) / 2
        if ($said.Contains('line')) {
            [bool] $closed = $said.Contains('closed') -and $said['closed']
            ConvertTo-XmipBadgeSegment -Point @($said['line']) -Closed:$closed -Half $half
        }
        elseif ($said.Contains('ring')) {
            Write-Output -NoEnumerate -InputObject ([double[]] (@(1) + @($said['ring']) + @($half)))
        }
        elseif ($said.Contains('dot')) {
            Write-Output -NoEnumerate -InputObject ([double[]] (@(2) + @($said['dot'])))
        }
        elseif ($said.Contains('oval')) {
            Write-Output -NoEnumerate -InputObject ([double[]] (@(3) + @($said['oval']) + @($half)))
        }
        elseif ($said.Contains('fill')) {
            [object[]] $corner = @($said['fill'])
            [double[][]] $edge = @(ConvertTo-XmipBadgeSegment -Point $corner -Closed -Half 0)
            [double[]] $filled = @(4, $edge.Count) + @($edge | ForEach-Object { $_[1..5] })
            Write-Output -NoEnumerate -InputObject $filled
        }
        else {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED: a badge's shape is a line, ring, dot, oval or fill: $($said.Keys)")
        }
    }
}

function ConvertTo-XmipBadgeSegment {
    # Each segment of a line through $Point, back to its first where
    # $Closed: where it starts, how far it runs, one over its length
    # squared, and half its width.
    [CmdletBinding()]
    [OutputType([double[]])]
    param(
        [Parameter(Mandatory)]
        [object[]] $Point,

        [switch] $Closed,

        [Parameter(Mandatory)]
        [double] $Half
    )

    [int] $ends = $Closed ? $Point.Count : $Point.Count - 1
    for ([int] $at = 0; $at -lt $ends; $at++) {
        [object[]] $from = $Point[$at]
        [object[]] $to = $Point[($at + 1) % $Point.Count]
        [double] $alongX = [double] $to[0] - [double] $from[0]
        [double] $alongY = [double] $to[1] - [double] $from[1]
        [double] $square = [Math]::Max($alongX * $alongX + $alongY * $alongY, 1e-12)
        [double[]] $segment = @(0, $from[0], $from[1], $alongX, $alongY, (1 / $square), $Half)
        Write-Output -NoEnumerate -InputObject $segment
    }
}

function Get-XmipBadgeDistance {
    # How far each of the first $Count points lies from the glyph, in the
    # disc's radii, negative inside it: the least over its parts. A point
    # is inside a filled shape where it lies on the same side of each edge.
    [CmdletBinding()]
    [OutputType([double[]])]
    param(
        [Parameter(Mandatory)]
        [double[][]] $Part,

        [Parameter(Mandatory)]
        [double[]] $U,

        [Parameter(Mandatory)]
        [double[]] $V,

        [Parameter(Mandatory)]
        [int] $Count
    )

    [double[]] $near = [double[]]::new($Count)
    [Array]::Fill($near, 9.0)
    foreach ($shape in $Part) {
        [int] $kind = $shape[0]
        for ([int] $at = 0; $at -lt $Count; $at++) {
            [double] $x = $U[$at] - $shape[1]
            [double] $y = $V[$at] - $shape[2]
            [double] $far = 9.0
            # A switch, not if and elseif: measured on pwsh 7.7, 300,000 rounds
            # take 2.7 s against 4.4 s.
            switch ($kind) {
                0 {
                    [double] $along = ($x * $shape[3] + $y * $shape[4]) * $shape[5]
                    [double] $t = [Math]::Clamp($along, 0.0, 1.0)
                    [double] $offX = $x - $t * $shape[3]
                    [double] $offY = $y - $t * $shape[4]
                    $far = [Math]::Sqrt($offX * $offX + $offY * $offY) - $shape[6]
                    break
                }
                1 {
                    $far = [Math]::Abs([Math]::Sqrt($x * $x + $y * $y) - $shape[3]) - $shape[4]
                    break
                }
                2 {
                    $far = [Math]::Sqrt($x * $x + $y * $y) - $shape[3]
                    break
                }
                3 {
                    [double] $across = $x * $x / ($shape[3] * $shape[3])
                    [double] $scaled = [Math]::Sqrt($across + $y * $y / ($shape[4] * $shape[4]))
                    $far = [Math]::Abs($scaled - 1) * [Math]::Min($shape[3], $shape[4]) - $shape[5]
                    break
                }
                default {
                    [int] $sides = 0
                    for ([int] $edge = 2; $edge -lt $shape.Length; $edge += 5) {
                        [double] $x = $U[$at] - $shape[$edge]
                        [double] $y = $V[$at] - $shape[$edge + 1]
                        [double] $along = $x * $shape[$edge + 2] + $y * $shape[$edge + 3]
                        [double] $t = [Math]::Clamp($along * $shape[$edge + 4], 0.0, 1.0)
                        [double] $offX = $x - $t * $shape[$edge + 2]
                        [double] $offY = $y - $t * $shape[$edge + 3]
                        $far = [Math]::Min($far, [Math]::Sqrt($offX * $offX + $offY * $offY))
                        $sides += [Math]::Sign($shape[$edge + 2] * $y - $shape[$edge + 3] * $x)
                    }
                    if ([Math]::Abs($sides) -eq $shape[1]) { $far = - $far }
                }
            }
            if ($far -lt $near[$at]) { $near[$at] = $far }
        }
    }
    Write-Output -NoEnumerate -InputObject $near
}

function Add-XmipIconBadge {
    # The mark at one size, $Image as ConvertFrom-XmipPng reads it, with the
    # badge whose glyph is $Shape in its lower right corner: each pixel's
    # share of the mark cleared by the gap, then the disc laid over it with
    # the glyph cut out, straight alpha in and out.
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [pscustomobject] $Image,

        [Parameter(Mandatory)]
        [object[]] $Shape
    )

    [int] $size = $Image.Width
    [double] $radius = 0.22 * $size + 1.0
    [double] $outer = $radius + 0.035 * $size + 0.6 + 0.5
    [double] $center = $size - $radius
    [int] $first = [Math]::Max(0, [int] [Math]::Floor($center - $outer))
    [int] $room = ($size - $first) * ($size - $first)
    [double[]] $u = [double[]]::new($room)
    [double[]] $v = [double[]]::new($room)
    [int[]] $index = [int[]]::new($room)
    [int] $count = 0
    for ([int] $y = $first; $y -lt $size; $y++) {
        for ([int] $x = $first; $x -lt $size; $x++) {
            [double] $across = ($x + 0.5 - $center) / $radius
            [double] $down = ($y + 0.5 - $center) / $radius
            if ([Math]::Sqrt($across * $across + $down * $down) * $radius -ge $outer) { continue }
            $u[$count] = $across
            $v[$count] = $down
            $index[$count] = 4 * ($y * $size + $x)
            $count++
        }
    }

    [double[][]] $part = @(ConvertTo-XmipBadgePart -Shape $Shape -Thinnest (1.25 / $radius))
    [double[]] $glyph = Get-XmipBadgeDistance -Part $part -U $u -V $v -Count $count
    [byte[]] $pixel = $Image.Pixel.Clone()
    [byte[]] $color = $script:XmipBadgeColor
    for ([int] $at = 0; $at -lt $count; $at++) {
        [double] $reach = [Math]::Sqrt($u[$at] * $u[$at] + $v[$at] * $v[$at]) * $radius
        [double] $disc = [Math]::Clamp($radius + 0.5 - $reach, 0.0, 1.0)
        [double] $badge = $disc * [Math]::Clamp(0.5 + $glyph[$at] * $radius, 0.0, 1.0)
        [double] $gap = 1 - [Math]::Clamp($outer - $reach, 0.0, 1.0)
        [double] $mark = $pixel[$index[$at] + 3] / 255.0 * $gap
        $mark *= 1 - $badge
        [double] $alpha = $badge + $mark
        for ([int] $channel = 0; $channel -lt 3; $channel++) {
            [int] $place = $index[$at] + $channel
            [double] $mixed = 0
            if ($alpha -gt 0) {
                $mixed = ($color[$channel] * $badge + $pixel[$place] * $mark) / $alpha
            }
            $pixel[$place] = [byte] [Math]::Round($mixed)
        }
        $pixel[$index[$at] + 3] = [byte] [Math]::Round(255 * $alpha)
    }
    [pscustomobject] @{ Width = $size; Height = $size; Pixel = $pixel }
}
