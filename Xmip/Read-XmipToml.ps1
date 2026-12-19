<#
.SYNOPSIS
    The module's one reader and writer of the estate's own TOML — its
    manifests (architecture.toml, allocation.toml, prerequisite.toml), its
    run and build records, its profiles, sites and environments — and the
    pair every document read is read with.

.DESCRIPTION
    About twenty-five copies of `Import-Module PSToml; Get-Content -Raw |
    ConvertFrom-Toml` and a regular expression reading one key stood where
    Read-XmipToml does now (2026-09-27). PSToml is loaded when a file is read
    or written, never at import, so a machine without it still imports the
    module and asks Install-XmipPrerequisite what it lacks.

    These are the tooling's files, and the tool that builds the runtime reads
    them, so it cannot need the runtime to read them (open problem 25, row
    u). The configuration Xmip runs — a cluster's cluster.xmip, a node's
    document — is read and written by the runtime's own reader through the
    operator module instead (Read-XmipConfiguration; ADR-0031, amendment
    2026-11-17).

    Style: doc/governance/powershell-style.md
#>


function Get-TomlKey {
    <#
        Lists the keys of a TOML node. ConvertFrom-Toml has returned a dictionary
        in one version of PSToml and a PSObject in the next, so nothing here asks
        which it is.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        $Node
    )

    if ($null -eq $Node) {
        return
    }

    # Copied, never the live collection: a caller may change the node.
    if ($Node -is [System.Collections.IDictionary]) {
        return [string[]] $Node.Keys
    }

    return [string[]] $Node.PSObject.Properties.Name
}


function Get-TomlValue {
    <#
        Reads one key from a TOML node, dictionary-shaped or object-shaped,
        returning $Default when absent or null.
    #>
    [CmdletBinding()]
    [OutputType([object])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        $Node,

        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter()]
        $Default = $null
    )

    if ($null -eq $Node) {
        return $Default
    }

    if ($Node -is [System.Collections.IDictionary]) {
        if ($Node.Contains($Name) -and $null -ne $Node[$Name]) {
            return $Node[$Name]
        }

        return $Default
    }

    return (Get-XmipPropertyValue -Object $Node -Name $Name -Default $Default)
}


function Get-TomlTime {
    <#
        Reads one key from a TOML node, or a record's dictionary, as the time
        it was written in round-trip form ('o'), its offset or UTC kept;
        $null when absent or empty. One reading for every record's started.
    #>
    [CmdletBinding()]
    [OutputType([datetime])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        $Node,

        [Parameter(Mandatory)]
        [string] $Name
    )

    [string] $text = [string](Get-TomlValue -Node $Node -Name $Name -Default '')

    if ($text -eq '') {
        return $null
    }

    return [datetime]::Parse($text, [cultureinfo]::InvariantCulture,
        [System.Globalization.DateTimeStyles]::RoundtripKind)
}


function ConvertTo-XmipTomlTable {
    <#
        A TOML node, dictionary-shaped or object-shaped, as an ordered
        dictionary Write-XmipToml writes back: read key by key through
        Get-TomlKey and Get-TomlValue, a table inside it copied the same way,
        so a document can be changed and written whichever shape PSToml
        returned (2026-11-10). Nothing gives an empty one.
    #>
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        $Node
    )

    [System.Collections.Specialized.OrderedDictionary] $table = [ordered]@{}

    foreach ($key in @(Get-TomlKey -Node $Node)) {
        $value = Get-TomlValue -Node $Node -Name $key
        [bool] $nested = $value -is [System.Collections.IDictionary] -or
        $value -is [System.Management.Automation.PSCustomObject]

        # Assigned in each branch: an if's output would unroll a list of one.
        if ($nested) {
            $table[$key] = ConvertTo-XmipTomlTable -Node $value
        }
        else {
            $table[$key] = $value
        }
    }

    return $table
}


function Import-XmipToml {
    <#
        Loads PSToml, or says how to get it. The module imports without it
        (Install-XmipPrerequisite runs on a machine that lacks it), so the
        TOML reader and writer below load it when they are called.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param()

    # Loaded is the usual answer, asked first: Import-Module of a module
    # already loaded took 10 ms a call, Get-Module 0.1 (2026-12-09). Absent is
    # the one failure caught, by its type, and said how to mend.
    if ($null -ne (Get-Module -Name PSToml)) {
        return
    }

    try {
        Import-Module -Name PSToml
    }
    catch [System.IO.FileNotFoundException] {
        throw [System.InvalidOperationException]::new(
            'Reading or writing TOML needs PSToml. ' +
            'Supply screened PSToml, or Install-XmipPrerequisite -Install -Online.')
    }
}


function Read-XmipToml {
    <#
        The module's one reader of the estate's own TOML: every tooling
        document comes through here and is then read with Get-TomlKey and
        Get-TomlValue, whichever shape PSToml returned. Throws when the file
        does not parse.
    #>
    [CmdletBinding()]
    [OutputType([object])]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    Import-XmipToml
    [string] $text = Get-Content -LiteralPath $Path -Raw -Encoding utf8 -ErrorAction Stop

    return (ConvertFrom-Toml -InputObject $text -ErrorAction Stop)
}


function Write-XmipToml {
    <#
        The module's one TOML file writer, written whole
        (Write-XmipWholeFile). -NoClobber refuses a file that is already
        there, and the refusal is an error the caller can catch.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Value,

        [Parameter()]
        [switch] $NoClobber
    )

    Import-XmipToml
    # Deep enough for a cluster's file, whose [environment.machines.<name>]
    # holds an inline table: PSToml truncates past the depth, with a warning.
    [string] $text = ConvertTo-Toml -InputObject $Value -Depth 16
    Write-XmipWholeFile -Path $Path -Text $text -NoClobber:$NoClobber
}
