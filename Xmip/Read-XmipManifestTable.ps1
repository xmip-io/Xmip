function Read-XmipManifestTable {
    <#
        .SYNOPSIS
            The part of a manifest's lines from -Index to the next table's
            header: Name, the table's, empty before the first; Next, where
            the next begins, after any blank line and comment that open it;
            Estate, whether an entry in it names an estate crate; Kept, its
            lines but those entries, with no blank line at the end.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string[]] $Line,

        [Parameter(Mandatory)]
        [int] $Index,

        [Parameter(Mandatory)]
        [hashtable] $Estate
    )

    [Text.RegularExpressions.Match] $header = $script:XmipCargoHeader.Match($Line[$Index])
    [string] $name = ($header.Success) ? $header.Groups['table'].Value : ''
    [int] $next = $Index + 1
    [int] $last = $Index

    while ($next -lt $Line.Count -and -not $script:XmipCargoHeader.IsMatch($Line[$next])) {
        [string] $bare = $Line[$next].Trim()

        if ($bare.Length -gt 0 -and -not $bare.StartsWith('#', [StringComparison]::Ordinal)) {
            $last = $next
        }

        $next++
    }

    [bool] $estateNamed = $false
    [hashtable] $none = @{}

    # The loop's own output, the lines kept; an estate entry is noted instead.
    [string[]] $kept = @(
        for ([int] $at = $Index + 1; $at -le $last; $at++) {
            [Text.RegularExpressions.Match] $entry = $script:XmipCargoEntry.Match($Line[$at])
            [string] $package = ''

            if ($entry.Success) {
                [hashtable] $pair = @{}

                foreach ($said in $script:XmipCargoPair.Matches($entry.Groups['body'].Value)) {
                    $pair[$said.Groups['key'].Value] = $said.Groups['value'].Value
                }

                [hashtable] $named = @{ Key = $entry.Groups['key'].Value; Pair = $pair }
                $package = Resolve-XmipCargoPackage @named -Workspace $none
            }

            if ($Estate.ContainsKey($package)) {
                $estateNamed = $true
            }
            else {
                $Line[$at]
            }
        }
    )

    return [pscustomobject]@{
        Name = $name; Next = ($header.Success) ? $last + 1 : $next
        Estate = $estateNamed; Kept = $kept
    }
}
