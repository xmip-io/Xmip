# Every System Process Xmip owns, with what it says of itself (ADR-0053).

function Get-XmipProcess {
    <#
        .SYNOPSIS
            Lists every System Process Xmip owns, with the name, the location
            and the purpose each declared.

        .DESCRIPTION
            Every System Process Xmip owns is named xmip or xmip-<what>
            (ADR-0053, amendment 2026-10-22), so the operating system's list
            is the list:

                Get-Process xmip, xmip-* | Stop-Process -Force

            stops them all. This says what each one is for before you do. A
            process declares three things where it starts — its name, its
            location, and its purpose, test or runtime — to one file named for
            it and its pid, and takes the file away where it ends. A process
            that was killed leaves its file behind; this drops it.

            The declarations are read by the runtime (xmip-core-runtime), through
            its library, as the processes write them: this module reads no
            declaration file itself.

            A process that declared nothing is still listed, by its name, with
            Declared false: the name is the rule, the declaration the courtesy.

            Description is what the process says it is, in words: its
            declaration's description, such as "Xmip test node <node>,
            cluster <cluster>", else, on Windows, its executable's own, as
            Task Manager shows it (ADR-0053, amendment 2026-12-06). The
            owner, 2026-12-06:
            *The processes that Xmip starts needs a name and a relevant
            description.* Linux and macOS keep no description of a process,
            so there the declaration is the only one.

            A process that publishes a snapshot says where, and Snapshot is
            it: a xmip-service node publishes to snapshot.xmip in its data
            directory (ADR-0018, amendment 2026-09-30), so the listing pipes
            into Start-XmipOperationWeb, which binds Snapshot by name.

        .PARAMETER Name
            Only the processes whose name matches, wildcards allowed:
            -Name 'xmip-system-test-*' is every roll, cluster and node on this
            machine, and -Name 'xmip-system-test-CL1-*' is the tree of a
            cluster whose file names it CL1, since a System Tests process carries
            its cluster and what it is (ADR-0053, amendment 2026-09-20). Every
            Xmip process unless said.

        .PARAMETER Purpose
            Only the processes that declared this purpose: Test or Runtime.
            Two values and both are offered, so this is a set rather than a
            pattern (ADR-0055 clause 4).

        .PARAMETER Path
            Limit discovery to this directory. Without a path, XMIP_PROCESS_DIRECTORY
            takes precedence. Otherwise read xmip/process under the temporary
            directory and the per-service process directories under /run/xmip on Linux.

        .EXAMPLE
            Get-XmipProcess

        .EXAMPLE
            Get-XmipProcess -Purpose Test | Stop-Process -Force

        .EXAMPLE
            Get-XmipProcess -Name 'xmip-system-test-CL1-*'

        .EXAMPLE
            Get-XmipProcess -Name 'xmip-service*' | Start-XmipOperationWeb
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter()]
        [SupportsWildcards()]
        [string] $Name = '*',

        [Parameter()]
        [ValidateSet('Test', 'Runtime')]
        [string] $Purpose,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string] $Path
    )


    [hashtable] $declared = Read-XmipProcessDeclaration -Path $Path

    # None running is an answer, not a failure.
    [object[]] $running = @(Get-Process -Name $script:XmipProcessName -ErrorAction Ignore)

    foreach ($process in $running) {
        if ($process.ProcessName -notlike $Name) {
            continue
        }

        $said = $declared[$process.Id]
        [string] $stated = [string](Get-TomlValue -Node $said -Name 'purpose' -Default '')

        if ($PSBoundParameters.ContainsKey('Purpose') -and $stated -ne $Purpose) {
            continue
        }

        # An elevated process shows no start time to a session that is not:
        # its getter gives $null, tested by whoever reads Started.
        $started = $process.StartTime

        [PSCustomObject]@{
            PSTypeName  = 'Xmip.Process'
            Name        = $process.ProcessName
            Id          = $process.Id
            Purpose     = $stated ? (Get-Culture).TextInfo.ToTitleCase($stated) : ''
            Description = Get-XmipProcessDescription -Process $process -Said $said
            Location    = [string](Get-TomlValue -Node $said -Name 'location' -Default '')
            Snapshot    = [string](Get-TomlValue -Node $said -Name 'snapshot' -Default '')
            Started     = $started
            Declared    = $null -ne $said
        }
    }
}

function Get-XmipProcessDescription {
    <#
        .SYNOPSIS
            What a process says it is, in words: its declaration's
            description, else its executable's, where the system keeps one
            (Windows), else nothing.

        .PARAMETER Process
            The process.

        .PARAMETER Said
            What it declared, as Read-XmipProcessDeclaration reads it; null
            where it declared nothing.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [System.Diagnostics.Process] $Process,

        [Parameter()]
        [AllowNull()]
        $Said
    )

    [string] $described = [string](Get-TomlValue -Node $Said -Name 'description' -Default '')
    if ($described) {
        return $described
    }

    # A process another user runs, or an elevated one seen from a session
    # that is not, shows no module, its getter $null: it says nothing.
    $module = $Process.MainModule
    return [string] ${module}?.FileVersionInfo?.FileDescription
}

function Read-XmipProcessDeclaration {
    <#
        .SYNOPSIS
            The declarations standing in a directory, by pid, dropping those
            whose process is gone: a killed process cannot take its own away.

        .DESCRIPTION
            The runtime reads the files (xmip-core-runtime, through its
            library: [Xmip.Surface.ProcessDeclaration]::Standing); this judges
            which processes still run, which only a reader that sees the
            operating system's processes can, and has the runtime take away
            the declarations of the ones that do not
            ([Xmip.Surface.ProcessDeclaration]::TryUndeclare): this module
            removes no file itself. Each declaration is a dictionary of what the
            file says — name, location, purpose, pid, started_unix, path, and
            whatever else the process said of itself, such as a System Tests
            node's flags — and file, where it stands.

        .PARAMETER Path
            The directory. Omitted or empty, the one the node names.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter()]
        [AllowEmptyString()]
        [AllowNull()]
        [string] $Path
    )

    Import-XmipOperatorModule

    [hashtable] $byId = @{}

    foreach ($standing in [Xmip.Surface.ProcessDeclaration]::Standing($Path).Processes) {
        # A process that is gone is an answer, not a failure.
        $alive = Get-Process -Id $standing.Pid -ErrorAction Ignore

        if ($null -eq $alive -or -not (Test-XmipProcessName -Name $alive.ProcessName)) {
            # One the runtime could not remove is dropped by the next listing.
            [string] $refusal = $null
            $null = [Xmip.Surface.ProcessDeclaration]::TryUndeclare($standing.File, [ref] $refusal)
            continue
        }

        $said = [ordered]@{
            name         = $standing.Name
            location     = $standing.Location
            purpose      = $standing.Purpose
            pid          = $standing.Pid
            started_unix = $standing.StartedUnix
            path         = $standing.Path
            file         = $standing.File
        }

        foreach ($entry in $standing.Said.GetEnumerator()) {
            $said[$entry.Key] = $entry.Value
        }

        $byId[$standing.Pid] = $said
    }

    return $byId
}

function Test-XmipProcessName {
    <#
        .SYNOPSIS
            Whether a process name is one Xmip owns: xmip, the command a
            person types, or xmip-<what> (ADR-0053, amendment 2026-10-22).

        .DESCRIPTION
            The one rule, beside the names Get-XmipProcess asks the
            operating system for ($script:XmipProcessName). The owner,
            2026-09-18: "xmip-cli, not xmip: every System Process Xmip owns
            matches xmip-*"; and 2026-10-22: "Xmip CLI should be named just
            xmip". So a forgotten xmip --follow is found and stopped with the
            rest.

        .PARAMETER Name
            The process name, without an extension.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Name
    )

    foreach ($pattern in $script:XmipProcessName) {
        if ($Name -like $pattern) {
            return $true
        }
    }

    $false
}
