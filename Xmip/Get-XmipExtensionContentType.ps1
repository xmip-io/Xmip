function Get-XmipExtensionContentType {
    <#
        .SYNOPSIS
            [Content_Types].xml: the media type of each file extension the
            VSIX holds, as the Open Packaging Conventions ask of a zip.

        .PARAMETER Extension
            The file extensions present, with their dot.

        .PARAMETER Part
            The files that have none, by their path in the zip: each is
            given its type by name.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string[]] $Extension,

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Part = @()
    )

    [hashtable] $type = @{
        '.json' = 'application/json'; '.js' = 'application/javascript'
        '.md' = 'text/markdown'; '.txt' = 'text/plain'; '.css' = 'text/css'
        '.vsixmanifest' = 'text/xml'; '.xml' = 'text/xml'; '.svg' = 'image/svg+xml'
        '.png' = 'image/png'; '.ts' = 'text/plain'
    }
    [string[]] $named = foreach ($bare in $Part) {
        [string] $escaped = [System.Security.SecurityElement]::Escape($bare)
        "  <Override PartName=`"$escaped`" ContentType=`"application/octet-stream`" />"
    }
    [string[]] $lines = foreach ($kind in $Extension) {
        [string] $said = $type[$kind] ?? 'application/octet-stream'
        "  <Default Extension=`"$kind`" ContentType=`"$said`" />"
    }

    return (@(
            '<?xml version="1.0" encoding="utf-8"?>'
            '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        ) + $lines + $named + '</Types>') -join "`n"
}
