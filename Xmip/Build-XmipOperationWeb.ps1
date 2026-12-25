function Build-XmipOperationWeb {
    <#
        .SYNOPSIS
            Builds the web host before it is started when anything it is
            built from changed since its last build, so it runs the source as
            it is; builds nothing when the last build is current.

        .DESCRIPTION
            Start-XmipOperationWeb builds the host as Start-XmipTest builds a
            roll. Until 2026-09-29 it ran whatever bin held, and xgit builds
            elsewhere, so a fix landed the day before was not what the owner
            saw. Until 2026-12-05 it built on every start, and a build with
            nothing to do cost 14 to 34 seconds of the demo's start: now the
            last build's stamp says whether anything changed
            (Test-XmipBuildCurrent). The runtime library the host ships is
            one of its inputs, built first where its Rust changed, cargo
            deciding (Build-XmipRuntimeLibrary -Fresh), so a change to the
            Rust alone builds the host again and its bin never keeps the old
            library. A project that is not there, or one that does not build,
            is refused in words.

        .PARAMETER Root
            The estate's root, which holds the web host's project.

        .PARAMETER Program
            The web host's program the build makes, which the start launches.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $Program
    )

    [string] $source = 'module/core/operation/gui/src/Xmip.Gui.Web'
    [string] $project = Join-Path -Path $Root -ChildPath $source

    if (-not (Test-Path -LiteralPath $project)) {
        throw [System.IO.DirectoryNotFoundException]::new("No web project at $project.")
    }

    [string[]] $native = @(Build-XmipRuntimeLibrary -Root $Root -Fresh)
    [hashtable] $asked = @{ Project = $project; Root = $Root; Shipped = $native }
    [string] $current = Get-XmipCurrentBuild @asked

    if (Test-XmipSamePath -Left $current -Right $Program) {
        Write-Verbose -Message "the web host is current, not built: $Program"
        return
    }

    [string] $listing = Get-XmipBuildListing -File @(Get-XmipBuildInput @asked)
    [datetime] $started = [datetime]::UtcNow
    [string[]] $building = @('build', $project, '--verbosity', 'quiet', '--nologo')
    if ($script:XmipCheckOutput) {
        $building += @('--output', (Split-Path $Program -Parent))
    }
    [pscustomobject] $built = Invoke-XmipTool -Tool dotnet -Argument $building -Output Keep

    if (-not $built.Passed) {
        throw [System.InvalidOperationException]::new(
            "REFUSED. The web host did not build:`n$($built.Said -join "`n")")
    }

    # The check's separate output must not replace the operator's build stamp.
    if ($script:XmipCheckOutput) {
        return
    }

    [hashtable] $stamp = @{ Project = $project; Program = $Program; Started = $started }
    Set-XmipBuildStamp @stamp -Listing $listing -Confirm:$false
}
