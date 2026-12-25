<#
.SYNOPSIS
    The Desktop operations app started over the clusters an operator names:
    what Start-XmipOperationWeb -Desktop does, and the Desktop check of
    Xmip.ReferenceEnvironment through it.

.DESCRIPTION
    The app takes nothing on its command line and reads gui.toml beside its
    executable (MauiProgram.Desktop.cs), so the start writes that deployed
    copy, never the source the build deploys it from: every key the
    source's, and in its [Xmip] table the clusters named, one surface each,
    as the web host is told them (Get-XmipOperationCluster); over a System
    Tests roll, Directory = "tester", the fake directory the web host is
    told there too, which allows the user the app runs as every role
    (ADR-0009, amendments 2026-09-14 and 2026-10-06; ADR-0028, amendment
    2026-12-05), and Configure pointed at the roll's own cluster file, never
    the sample the source names (ADR-0028, amendment 2026-12-08). A start
    over nothing writes the source's own. The copy
    stays as written until the next start, and the Desktop check's
    Stop part gives it back as the build deploys it. The app is the Windows
    build alone, as every build is for now (ADR-0014, amendment 2026-11-02).

    Style: doc/governance/powershell-style.md
#>


# The Desktop operations app's one framework while builds are Windows only.
[string] $script:XmipOperationDesktopFramework = 'net11.0-windows10.0.19041.0'


function Start-XmipOperationDesktop {
    <#
        .SYNOPSIS
            Builds the Desktop operations app when anything it is built from
            changed since its last build, writes its deployed gui.toml to
            read the clusters named, starts it in its own folder and returns
            at once, its start audited with its pid (ADR-0062). REFUSED off
            Windows.

        .PARAMETER Local
            The local endpoint of each node to follow, one cluster each.

        .PARAMETER Snapshot
            The full path of each snapshot to read, one cluster each.

        .PARAMETER Roll
            A snapshot or node named is a System Tests roll's: the app is told the System
            Tests' tester directory.

        .PARAMETER PassThru
            Return the Xmip.Desktop object for the app started.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Xmip.Desktop')]
    param(
        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Local = @(),

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Snapshot = @(),

        [Parameter()]
        [switch] $Roll,

        [Parameter()]
        [switch] $PassThru
    )

    if (-not $IsWindows) {
        throw [System.PlatformNotSupportedException]::new(
            'REFUSED. The Desktop operations app is built for Windows alone, as every ' +
            'build is for now; this machine is not Windows.')
    }

    [string[]] $reads = @($Local) + @($Snapshot)
    [string] $over = ($reads.Count -gt 0) ? "over $($reads -join ', ')" : 'over its own gui.toml'

    if (-not $PSCmdlet.ShouldProcess('the Desktop operations app', "Build and start $over")) {
        return
    }

    $layout = Get-XmipSystemTestLayout
    [string] $program = Build-XmipOperationDesktop -Project $layout.Desktop -Root $layout.Root
    [string] $folder = Split-Path -Path $program -Parent
    [hashtable] $document = @{
        Source   = Join-Path -Path $layout.Desktop -ChildPath 'gui.toml'
        Deployed = Join-Path -Path $folder -ChildPath 'gui.toml'
        Local    = $Local
        Snapshot = $Snapshot
        Roll     = $Roll
    }

    # Over a roll Configure edits the roll's own cluster file, the one its
    # record names (ADR-0028, amendment 2026-12-08).
    if ($Roll) {
        $document.Cluster = Get-XmipRollClusterFile -Snapshot $Snapshot -Local $Local
    }

    Set-XmipOperationDesktopDocument @document -Confirm:$false

    Initialize-XmipAudit
    Initialize-XmipRuntimeDirectory
    $process = Start-Process -FilePath $program -WorkingDirectory $folder -PassThru
    Write-XmipAudit -Action 'Start-XmipOperationWeb' -Phase Begin -Property @{
        Id       = $process.Id
        Program  = $program
        Document = $document.Deployed
        Local    = $Local -join ', '
        Snapshot = $Snapshot -join ', '
    }
    Write-Verbose -Message "the Desktop operations app starting as pid $($process.Id), $over"

    if (-not $PassThru) {
        return
    }

    return [PSCustomObject]@{
        PSTypeName = 'Xmip.Desktop'
        Id         = $process.Id
        Program    = $program
        Document   = $document.Deployed
        Source     = $document.Source
        Directory  = $Roll ? 'tester' : ''
        Local      = @($Local)
        Snapshot   = @($Snapshot)
        StartTime  = $process.StartTime
        Process    = $process
    }
}


function Build-XmipOperationDesktop {
    <#
        .SYNOPSIS
            Builds the Desktop operations app when anything it is built from
            changed since its last build, and returns the program; returns
            the last build's program, building nothing, when that build is
            current. Throws with the build's first error.

        .DESCRIPTION
            dotnet build -t:Build -getProperty:TargetPath says where the build
            put the app once it has built, so the start names no output folder
            of its own; the program is that assembly's executable beside it.
            The target is named because -getProperty without one evaluates
            the project and builds nothing (found 2026-12-04: a fresh clone's
            check of the Desktop had no app to start). A build with nothing to do still
            cost 108 seconds at Idle (2026-12-05), so a successful build
            leaves its stamp naming the program, and the next start takes it
            when nothing changed (Test-XmipBuildCurrent). The runtime library
            the app ships is one of its inputs, built first where its Rust
            changed, cargo deciding (Build-XmipRuntimeLibrary -Fresh).

        .PARAMETER Project
            The app's project folder.

        .PARAMETER Root
            The estate's root, where cargo builds the runtime library.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Project,

        [Parameter(Mandatory)]
        [string] $Root
    )

    [string[]] $native = @(Build-XmipRuntimeLibrary -Root $Root -Fresh)
    [hashtable] $asked = @{ Project = $Project; Root = $Root; Shipped = $native }
    [string] $current = Get-XmipCurrentBuild @asked

    if (-not $script:XmipCheckOutput -and -not [string]::IsNullOrEmpty($current)) {
        Write-Verbose -Message "the Desktop operations app is current, not built: $current"
        return $current
    }

    [string] $listing = Get-XmipBuildListing -File @(Get-XmipBuildInput @asked)
    [datetime] $started = [datetime]::UtcNow
    [string[]] $building = @(
        'build', $Project, '-f', $script:XmipOperationDesktopFramework, '--nologo'
        '-t:Build', '-getProperty:TargetPath'
        if ($script:XmipCheckOutput) {
            '--output', (Join-Path $script:XmipCheckOutput 'desktop-check')
        }
    )
    [pscustomobject] $built = Invoke-XmipTool -Tool dotnet -Argument $building -Output Keep
    [string[]] $said = @($built.Said | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })

    if (-not $built.Passed) {
        [string] $first = @($said | Where-Object { $_ -match '\berror\b' }) +
        @($said) | Select-Object -First 1

        throw [System.InvalidOperationException]::new(
            "the Desktop operations app did not build: $first")
    }

    [string] $target = Select-XmipBuiltTarget -Said $said
    [string] $program = ($target -ne '') ? [System.IO.Path]::ChangeExtension($target, '.exe') : ''

    if ($target -eq '' -or -not (Test-Path -LiteralPath $program -PathType Leaf)) {
        throw [System.IO.FileNotFoundException]::new(
            'the Desktop operations app built, and dotnet named no program that is ' +
            "there ('$program'); it said: $($said -join ' | ')", $program)
    }

    if ($script:XmipCheckOutput) {
        return $program
    }
    [hashtable] $stamp = @{ Project = $Project; Program = $program; Started = $started }
    Set-XmipBuildStamp @stamp -Listing $listing -Confirm:$false

    return $program
}


function Select-XmipBuiltTarget {
    <#
        .SYNOPSIS
            The assembly dotnet build -t:Build -getProperty:TargetPath named, from
            every line it said: the last that is a whole, rooted path to a
            .dll that is there; empty where none is.

        .DESCRIPTION
            Invoke-XmipTool keeps standard error in the same lines, so a
            warning or a notice — MSBuild's, or the SDK's about workloads —
            may come before or after the value and is never taken for it.

        .PARAMETER Said
            dotnet's lines.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Said
    )

    [string[]] $paths = @(
        $Said | ForEach-Object { "$_".Trim() } | Where-Object {
            $_.EndsWith('.dll', [System.StringComparison]::OrdinalIgnoreCase) -and
            [System.IO.Path]::IsPathFullyQualified($_) -and
            (Test-Path -LiteralPath $_ -PathType Leaf)
        }
    )

    return ($paths.Count -gt 0) ? $paths[-1] : ''
}


function Set-XmipOperationDesktopDocument {
    <#
        .SYNOPSIS
            Writes the app's deployed gui.toml from the source the build
            deploys it from: every key the source's, and in its [Xmip] table
            the clusters named as Clusters, one surface each, which the app
            opens before the source's Surface, and Directory = "tester" over
            a roll, with Configure on the roll's own cluster file
            (Set-XmipOperationDesktopCluster). Over nothing it is the
            source's own. REFUSED where the two paths are one file.

        .PARAMETER Source
            The gui.toml the build deploys.

        .PARAMETER Deployed
            The copy beside the app's executable, which the app reads.

        .PARAMETER Local
            The local endpoint of each node to follow, one cluster each.

        .PARAMETER Snapshot
            Each snapshot to read, one cluster each; written by its full path.

        .PARAMETER Roll
            A snapshot or node named is a System Tests roll's.

        .PARAMETER Cluster
            Over a roll, the roll's own cluster file, as its record names it
            (Get-XmipRollClusterFile); empty where none does.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Source,

        [Parameter(Mandatory)]
        [string] $Deployed,

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Local = @(),

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Snapshot = @(),

        [Parameter()]
        [switch] $Roll,

        [Parameter()]
        [AllowEmptyString()]
        [string] $Cluster = ''
    )

    if (Test-XmipSamePath -Left $Source -Right $Deployed) {
        throw [System.ArgumentException]::new(
            "REFUSED. $Deployed is the source gui.toml; the start writes the deployed " +
            'copy beside the program, never the source.')
    }

    # Copied key by key, whichever shape PSToml returned (Read-XmipToml).
    $document = ConvertTo-XmipTomlTable -Node (Read-XmipToml -Path $Source)

    if ($document['Xmip'] -isnot [System.Collections.IDictionary]) {
        $document['Xmip'] = [ordered]@{}
    }

    # The key before the list of tables, so no writer can take it for the
    # last table's.
    if ($Roll) {
        $document['Xmip']['Mode'] = 'Test'
        $document['Xmip']['Directory'] = 'tester'
        Set-XmipOperationDesktopCluster -Xmip $document['Xmip'] -Cluster $Cluster
    }

    [string[]] $full = @($Snapshot | ForEach-Object { [System.IO.Path]::GetFullPath($_) })
    [string] $session = $Roll ? $Deployed : ''
    [object[]] $clusters = @(
        Get-XmipOperationCluster -Local $Local -Snapshot $full -SessionFile $session
    )

    if ($clusters.Count -gt 0) {
        $document['Xmip']['Clusters'] = $clusters
    }

    if ($PSCmdlet.ShouldProcess($Deployed, "Write from $Source")) {
        Write-XmipToml -Path $Deployed -Value $document
    }
}
