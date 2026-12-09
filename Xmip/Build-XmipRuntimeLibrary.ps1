<#
.SYNOPSIS
    The runtime library the estate's tooling reads its rules through, found
    where the estate builds it and built there where it is not.

.DESCRIPTION
    Every rule this module reads through Xmip.Surface is the runtime's, in
    xmip-core-operate's library, which Xmip.Operate copies beside the
    operator module when it is built (Import-XmipOperatorModule). A landing
    builds that library before anything is tested; a machine no landing had
    built it on gave the operator module none, and every such rule failed:
    Read-XmipConfiguration, Get-XmipNodeRoleWord, the System Tests' authority
    and the rest, which is how the estate's Pester suite first ran on Linux
    (2026-11-20).

    A Windows clone's first build of it runs at Idle priority with at most
    four jobs, so it leaves the computer to what else runs there, and
    Start-XmipTest has it built before anything is recorded or started, a
    build that fails refusing the start in the compiler's words (ADR-0052,
    amendment 2026-12-09). Until then the audit built it at full speed,
    warned that it was not reached where the build failed, and the start
    went on. A run on a test computer builds nothing here: that computer
    builds its own (ADR-0052, the next amendment that day).

    Style: doc/governance/powershell-style.md
#>


# The most jobs a Windows clone's first build of the runtime library takes,
# at Idle priority, a smaller share already told kept (Get-XmipToolParallel).
[int] $script:XmipFirstLibraryJobs = 4


function Build-XmipRuntimeLibrary {
    <#
        .SYNOPSIS
            The runtime library where cargo builds, by its full path: built
            there first, from the working tree, where it is not there yet.

        .DESCRIPTION
            Where cargo builds is Get-XmipEstateLayout's Build, and
            Xmip.Operate reads the same place, so it copies what was built
            here. One already there is used as it is: a landing builds a
            fresh one before it tests, and this is for a machine that has
            none. On Windows that first build runs at Idle priority with at
            most four jobs (Build-XmipFirstRuntimeLibrary).

        .PARAMETER Root
            The estate's root.

        .PARAMETER Fresh
            Built even where one is there, cargo deciding whether anything
            changed: for a copy whose sources changed since its last build,
            as a test computer's does with every send (open problem 208).
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter()]
        [switch] $Fresh
    )

    $library = Get-XmipPackageProgram | Where-Object -Property Kind -EQ 'Library'
    [string] $target = (Get-XmipEstateLayout -Root $Root).Build
    [string] $path = Join-Path -Path $target -ChildPath "debug/$($library.File)"
    [bool] $there = [System.IO.File]::Exists($path)

    if ($there -and -not $Fresh) {
        return $path
    }

    [hashtable] $building = @{
        Root            = $Root
        Folder          = $library.Folder
        TargetDirectory = $target
        Argument        = @('build', '--lib')
    }

    if ($there -or (Get-XmipOperatingSystem) -ne 'windows') {
        Invoke-XmipCrateBuild @building
    }
    else {
        Build-XmipFirstRuntimeLibrary -Building $building
    }

    return $path
}


function Build-XmipFirstRuntimeLibrary {
    <#
        .SYNOPSIS
            Builds a Windows clone's first runtime library at Idle priority
            (Invoke-XmipAtIdle) with at most four jobs, told to cargo as
            XMIP_TOOL_SHARE, which is given back however the build ends.

        .PARAMETER Building
            What Invoke-XmipCrateBuild is given.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSReviewUnusedParameter', 'Building',
        Justification = 'Splatted in the script block Invoke-XmipAtIdle runs')]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Building
    )

    [string] $was = $env:XMIP_TOOL_SHARE
    [int] $told = $was -as [int]
    [int] $jobs = $script:XmipFirstLibraryJobs

    if ($told -gt 0) {
        $jobs = [Math]::Min($told, $jobs)
    }

    try {
        $env:XMIP_TOOL_SHARE = "$jobs"
        Invoke-XmipAtIdle -Script { Invoke-XmipCrateBuild @Building }
    }
    finally {
        if ($was) {
            $env:XMIP_TOOL_SHARE = $was
        }
        else {
            Remove-Item -LiteralPath 'Env:XMIP_TOOL_SHARE' -ErrorAction Ignore
        }
    }
}


function Initialize-XmipRuntimeLibrary {
    <#
        .SYNOPSIS
            True where the runtime library is there or builds; False where
            it does not build, said as an error: REFUSED, in the compiler's
            words.

        .DESCRIPTION
            What Start-XmipTest does before anything is recorded, sent or
            started. The audit reads through this library, so the refusal is
            said as an error of its own rather than through the audit, which
            would build the library once more to reach it. Under -WhatIf
            nothing is built.

        .PARAMETER Root
            The estate's root.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Root
    )

    if ($WhatIfPreference) {
        return $true
    }

    try {
        $null = Build-XmipRuntimeLibrary -Root $Root
        return $true
    }
    catch {
        # Whatever stops the build refuses the start, said in its own words.
        [string] $refused = 'REFUSED. The runtime library Xmip reads its rules and its audit ' +
        "through did not build: $($_.Exception.Message)"
        Write-Error -Message $refused -ErrorAction Continue
        return $false
    }
}
