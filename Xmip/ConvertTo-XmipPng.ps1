<#
.SYNOPSIS
    A PNG's pixels read, and pixels written as a PNG: what Write-XmipBrand
    draws each purpose's badge with, on every system.

.DESCRIPTION
    Eight-bit RGBA, not interlaced: what every PNG in asset/brand is, and
    all the brand needs. Anything else is refused by name rather than read
    wrongly. Written here, not taken from System.Drawing, which .NET keeps
    on Windows alone, so the brand is made and checked alike on every
    system (ADR-0053, amendment 2026-12-06). Rows are written unfiltered
    and compressed by .NET's own zlib, so what is written is the same byte
    for byte wherever the same .NET writes it.

    Reading undoes each row's filter a byte at a time, written out rather
    than calling a function a byte, which would cost PowerShell some forty
    times the arithmetic.

    Style: doc/governance/powershell-style.md
#>

# What every PNG starts with.
[byte[]] $script:XmipPngSignature = @(137, 80, 78, 71, 13, 10, 26, 10)

# The CRC-32 table every chunk is checked with, made once.
[uint32[]] $script:XmipPngCrc = & {
    [uint32[]] $table = [uint32[]]::new(256)
    for ([int] $at = 0; $at -lt 256; $at++) {
        [uint32] $value = $at
        for ([int] $bit = 0; $bit -lt 8; $bit++) {
            [uint32] $odd = $value -band 1
            $value = $value -shr 1
            if ($odd) { $value = 0xEDB88320u -bxor $value }
        }
        $table[$at] = $value
    }
    Write-Output -NoEnumerate -InputObject $table
}

function Get-XmipPngCrc {
    # The CRC-32 of a chunk's type and data.
    [CmdletBinding()]
    [OutputType([uint32])]
    param(
        [Parameter(Mandatory)]
        [byte[]] $Content
    )

    [uint32[]] $table = $script:XmipPngCrc
    [uint32] $crc = 0xFFFFFFFFu
    foreach ($byte in $Content) {
        $crc = $table[($crc -bxor $byte) -band 0xFF] -bxor ($crc -shr 8)
    }
    $crc -bxor 0xFFFFFFFFu
}

function ConvertTo-XmipBigEndian {
    # A 32-bit number's four bytes, most significant first.
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)]
        [uint32] $Number
    )

    [byte[]] $bytes = @(($Number -shr 24), (($Number -shr 16) -band 0xFF),
        (($Number -shr 8) -band 0xFF), ($Number -band 0xFF))
    Write-Output -NoEnumerate -InputObject $bytes
}

function ConvertFrom-XmipBigEndian {
    # The 32-bit number at $At, most significant byte first.
    [CmdletBinding()]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)]
        [byte[]] $Content,

        [Parameter(Mandatory)]
        [int] $At
    )

    ([int] $Content[$At] -shl 24) -bor ([int] $Content[$At + 1] -shl 16) -bor
    ([int] $Content[$At + 2] -shl 8) -bor [int] $Content[$At + 3]
}

function ConvertFrom-XmipPng {
    # The PNG's width, height and pixels, RGBA a row at a time; a PNG of
    # another kind refused by name.
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [byte[]] $Content
    )

    for ([int] $at = 0; $at -lt 8; $at++) {
        if ($Content[$at] -ne $script:XmipPngSignature[$at]) {
            throw [System.IO.InvalidDataException]::new('REFUSED: not a PNG')
        }
    }
    if ($Content[24] -ne 8 -or $Content[25] -ne 6 -or $Content[28] -ne 0) {
        throw [System.NotSupportedException]::new(
            'REFUSED: the brand reads eight-bit RGBA PNGs, not interlaced')
    }

    $packed = [System.IO.MemoryStream]::new()
    [int] $chunk = 8
    while ($chunk -lt $Content.Length) {
        [int] $length = ConvertFrom-XmipBigEndian -Content $Content -At $chunk
        if ([System.Text.Encoding]::ASCII.GetString($Content, $chunk + 4, 4) -eq 'IDAT') {
            $packed.Write($Content, $chunk + 8, $length)
        }
        $chunk += 12 + $length
    }

    $packed.Position = 0
    $raw = [System.IO.MemoryStream]::new()
    $mode = [System.IO.Compression.CompressionMode]::Decompress
    $inflating = [System.IO.Compression.ZLibStream]::new($packed, $mode)
    try {
        $inflating.CopyTo($raw)
    }
    finally {
        $inflating.Dispose()
    }
    [int] $width = ConvertFrom-XmipBigEndian -Content $Content -At 16
    [int] $height = ConvertFrom-XmipBigEndian -Content $Content -At 20
    [pscustomobject] @{
        Width  = $width
        Height = $height
        Pixel  = ConvertFrom-XmipPngRow -Raw $raw.ToArray() -Width $width -Height $height
    }
}

function ConvertFrom-XmipPngRow {
    # Each row's filter undone and its filter byte dropped (PNG section 9):
    # none, the byte to the left, above, their mean, or Paeth's nearest.
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)]
        [byte[]] $Raw,

        [Parameter(Mandatory)]
        [int] $Width,

        [Parameter(Mandatory)]
        [int] $Height
    )

    [int] $stride = 4 * $Width
    [byte[]] $pixel = [byte[]]::new($stride * $Height)
    for ([int] $row = 0; $row -lt $Height; $row++) {
        [int] $from = $row * ($stride + 1) + 1
        [int] $to = $row * $stride
        [int] $filter = $Raw[$from - 1]
        if ($filter -gt 4) {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED: no PNG filter is numbered $filter")
        }
        if ($filter -eq 0) {
            [Array]::Copy($Raw, $from, $pixel, $to, $stride)
            continue
        }
        [int] $above = $to - $stride
        for ([int] $at = 0; $at -lt $stride; $at++) {
            [int] $a = $at -ge 4 ? $pixel[$to + $at - 4] : 0
            [int] $b = $row -gt 0 ? $pixel[$above + $at] : 0
            [int] $c = $row -gt 0 -and $at -ge 4 ? $pixel[$above + $at - 4] : 0
            [int] $guess = $a
            # A switch, as Add-XmipIconBadge's loop measured it: faster than elseif.
            switch ($filter) {
                2 { $guess = $b; break }
                3 { $guess = ($a + $b) -shr 1; break }
                4 {
                    [int] $pa = [Math]::Abs($b - $c)
                    [int] $pb = [Math]::Abs($a - $c)
                    [int] $pc = [Math]::Abs($a + $b - 2 * $c)
                    if ($pa -gt $pb -or $pa -gt $pc) { $guess = $pb -le $pc ? $b : $c }
                }
            }
            $pixel[$to + $at] = ($Raw[$from + $at] + $guess) -band 0xFF
        }
    }
    Write-Output -NoEnumerate -InputObject $pixel
}

function ConvertTo-XmipPng {
    # Pixels, RGBA a row at a time, as a PNG: its header, sRGB said as the
    # brand's PNGs say it, the rows filtered and compressed, its end.
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)]
        [int] $Width,

        [Parameter(Mandatory)]
        [int] $Height,

        [Parameter(Mandatory)]
        [byte[]] $Pixel
    )

    $stream = [System.IO.MemoryStream]::new()
    $stream.Write($script:XmipPngSignature, 0, 8)
    [byte[]] $header = @(
        (ConvertTo-XmipBigEndian -Number $Width)
        (ConvertTo-XmipBigEndian -Number $Height)
        8, 6, 0, 0, 0
    )
    Write-XmipPngChunk -Stream $stream -Type 'IHDR' -Data $header
    Write-XmipPngChunk -Stream $stream -Type 'sRGB' -Data ([byte[]] @(0))
    [byte[]] $rows = ConvertTo-XmipPngRow -Pixel $Pixel -Width $Width -Height $Height
    $packed = [System.IO.MemoryStream]::new()
    $level = [System.IO.Compression.CompressionLevel]::SmallestSize
    $deflating = [System.IO.Compression.ZLibStream]::new($packed, $level)
    $deflating.Write($rows, 0, $rows.Length)
    $deflating.Dispose()
    Write-XmipPngChunk -Stream $stream -Type 'IDAT' -Data $packed.ToArray()
    Write-XmipPngChunk -Stream $stream -Type 'IEND' -Data ([byte[]]::new(0))
    Write-Output -NoEnumerate -InputObject $stream.ToArray()
}

function ConvertTo-XmipPngRow {
    # Each row behind its filter byte, none: the mark's flat color and
    # clear ground compress smaller unfiltered than with Paeth, 6,874
    # bytes against 10,509 at 256 (2026-12-06), and a row is one copy.
    [CmdletBinding()]
    [OutputType([byte[]])]
    param(
        [Parameter(Mandatory)]
        [byte[]] $Pixel,

        [Parameter(Mandatory)]
        [int] $Width,

        [Parameter(Mandatory)]
        [int] $Height
    )

    [int] $stride = 4 * $Width
    [byte[]] $rows = [byte[]]::new(($stride + 1) * $Height)
    for ([int] $row = 0; $row -lt $Height; $row++) {
        [Array]::Copy($Pixel, $row * $stride, $rows, $row * ($stride + 1) + 1, $stride)
    }
    Write-Output -NoEnumerate -InputObject $rows
}

function Write-XmipPngChunk {
    # One chunk: its length, its type, its data and their CRC.
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [System.IO.Stream] $Stream,

        [Parameter(Mandatory)]
        [string] $Type,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [byte[]] $Data
    )

    [byte[]] $typed = [byte[]]::new(4 + $Data.Length)
    [System.Text.Encoding]::ASCII.GetBytes($Type).CopyTo($typed, 0)
    $Data.CopyTo($typed, 4)
    $Stream.Write((ConvertTo-XmipBigEndian -Number $Data.Length), 0, 4)
    $Stream.Write($typed, 0, $typed.Length)
    $Stream.Write((ConvertTo-XmipBigEndian -Number (Get-XmipPngCrc -Content $typed)), 0, 4)
}
