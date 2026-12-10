<#
.SYNOPSIS
    One record's line in the decision index, its concepts and its citations.

.DESCRIPTION
    Apart from New-XmipDecisionIndex.ps1 since 2026-09-22, when that file was 618 lines against the
    400 the estate allows a file and the owner asked for the estate to be
    consolidated. One subject per file.

    Style: doc/governance/powershell-style.md
#>


function New-XmipIndexEntry {
    <#
        .SYNOPSIS
            One record's section of the index.

        .DESCRIPTION
            The heading, the summary prose the record declares, and the link
            back to it. A Proposed or superseded record says so on the link,
            derived from its status so the two cannot disagree.

        .PARAMETER Record
            The record to render.

        .PARAMETER All
            Every record, for resolving a superseding link.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Builds text in memory; changes no state')]
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [PSCustomObject] $Record,

        [Parameter(Mandatory)]
        [PSCustomObject[]] $All
    )

    [string] $note = ''
    [PSCustomObject] $superseding = Get-XmipSupersedingRecord -Record $Record -All $All

    if ($Record.Status -match '^Proposed') {
        $note = ' — **still Proposed**'
    }
    elseif ($null -ne $superseding) {
        [string] $target = "[ADR-$($superseding.Number)]($($superseding.File))"
        $note = " — **superseded by $target**"
    }

    return [string[]] @(
        "### $($Record.Subject)"
        ''
        $Record.Prose
        ''
        "→ [$($Record.Name), in full]($($Record.File))$note"
        ''
    )
}


function New-XmipIndexConcept {
    <#
        .SYNOPSIS
            The concept index table.

        .DESCRIPTION
            One row per concept, alphabetical, naming every record that claims
            it. A concept marked `(retired)` by a record renders as retired,
            because a word that no longer means anything still has to be
            findable by whoever reads it in an old comment.

        .PARAMETER Record
            Every record.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Builds text in memory; changes no state')]
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [PSCustomObject[]] $Record
    )

    # Each claim, a concept and the link to the record making it, in the
    # records' order; grouped by concept, ignoring case, as a hashtable's keys.
    [object[]] $claim = @(
        foreach ($entry in $Record) {
            foreach ($word in $entry.Concepts) {
                [bool] $retired = $word -match '\s*\(retired\)$'
                [string] $link = "[$($entry.Name)]($($entry.File))"
                [pscustomobject]@{
                    Key  = $word -replace '\s*\(retired\)$', ''
                    Link = $retired ? "retired — $link" : $link
                }
            }
        }
    )

    [string[]] $row = @(
        '| Concept | Decided by |'
        '| --- | --- |'
        foreach ($concept in @($claim | Group-Object -Property Key | Sort-Object -Property Name)) {
            "| $($concept.Name) | $($concept.Group.Link -join ', ') |"
        }
    )

    return [string[]] $row
}


function New-XmipIndexCitation {
    <#
        .SYNOPSIS
            The table that turns a number back into a subject.

        .DESCRIPTION
            The only place in the index where a number is the thing you look at,
            which is why it is the only place a number appears. The note column
            is the record's status where the status says something, plus
            whatever the record declares that a status cannot imply.

        .PARAMETER Record
            Every record.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Builds text in memory; changes no state')]
    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [PSCustomObject[]] $Record
    )

    [string[]] $row = @(
        '| | Subject | |'
        '| --- | --- | --- |'
        foreach ($entry in $Record) {
            [string] $said = @(
                if ($entry.Status -match '^Proposed') {
                    '**Proposed**'
                }

                if ($entry.Status -match 'Superseded by ADR-(\d{4})') {
                    "superseded by $($Matches[1])"
                }

                if (-not [string]::IsNullOrWhiteSpace($entry.Note)) {
                    $entry.Note
                }
            ) -join '; '
            [string] $link = "[$($entry.Number)]($($entry.File))"

            [string]::IsNullOrWhiteSpace($said) ? "| $link | $($entry.Name) | |" :
            "| $link | $($entry.Name) | $said |"
        }
    )

    return [string[]] $row
}
