<#
.SYNOPSIS
    A file written whole: the module's one way to put text where a reader
    may be polling for it.

.DESCRIPTION
    Write-XmipToml, the tooling's TOML, and Write-XmipConfiguration, the
    configuration Xmip runs, both write through it.

    Style: doc/governance/powershell-style.md
#>

function Write-XmipWholeFile {
    <#
        .SYNOPSIS
            Writes text to a file whole. -NoClobber refuses a file that is
            already there, and the refusal is an error the caller can catch.

        .DESCRIPTION
            The text is written beside the file and only then moved into
            place, so a reader finds the file whole or not at all: written in
            place, a reader polling for it read it empty for the instant
            between its creation and its text (Xmip.Test.Estate's own test,
            2026-10-22). A move over a file a reader holds open for that
            instant is asked again.

            -WhatIf writes nothing, the text beside the file nor the move:
            until 2026-12-09 Out-File honored it and the .NET move that
            followed did not, and failed on the file never written. Its
            callers ask before they write, so it asks no confirmation of its
            own (ConfirmImpact None) and -Confirm prompts once.

        .PARAMETER Path
            The file.

        .PARAMETER Text
            What it holds, written as UTF-8.

        .PARAMETER NoClobber
            Refuse a file that is already there.
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'None')]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Text,

        [Parameter()]
        [switch] $NoClobber
    )

    [string] $full = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path)

    if (-not $PSCmdlet.ShouldProcess($full, 'Write whole')) {
        return
    }

    [string] $beside = "$full.$([System.Guid]::NewGuid().ToString('n')).new"

    # Asked once, above, for the write and the move together.
    [hashtable] $written = @{
        InputObject = $Text
        LiteralPath = $beside
        Encoding    = 'utf8'
        WhatIf      = $false
        Confirm     = $false
    }

    Out-File @written

    try {
        if ($NoClobber.IsPresent) {
            [System.IO.File]::Move($beside, $full, $false)
            return
        }

        for ([int] $attempt = 1; ; $attempt++) {
            try {
                [System.IO.File]::Move($beside, $full, $true)
                return
            }
            catch [System.IO.IOException] {
                if ($attempt -ge 1000) {
                    throw
                }

                [System.Threading.Thread]::Sleep(1)
            }
        }
    }
    finally {
        # Gone once moved; what a failed move left is removed. File.Delete
        # throws nothing for a file that is not there.
        [System.IO.File]::Delete($beside)
    }
}
