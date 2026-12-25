<#
.SYNOPSIS
    Every cargo, dotnet and dprint the module runs, and the one place what
    they share is decided: how much of the machine they take, how their lines
    are shown, whether they passed, and that a test running a minute fails.

.DESCRIPTION
    Nothing else in the module calls cargo, dotnet or dprint. The ceiling on
    how much of the machine a run takes is set here and nowhere else. dprint
    is run from where Install-XmipPrerequisite unpacked it, never from PATH
    (Install-XmipArchive).

    A test that runs a minute is a defect by the millisecond rule
    (rust-style.md 5d): the first time libtest says one has, the run is ended
    with every process beneath it and the test is named.

    Style: doc/governance/powershell-style.md
#>


# How much of the machine one build or test takes: twelve, the 75 percent
# ceiling (the owner, 2026-11-02). cargo's jobs, libtest's threads and
# MSBuild's nodes all read it. A landing part beside others takes its share
# of the twelve (Get-XmipToolShare), told by XMIP_TOOL_SHARE
# (Get-XmipToolParallel).
[int] $script:XmipCeiling = 12

# The landing's parts side by side (Invoke-XmipLandingPart): the Rust part
# compiles and takes most; .NET and Pester build little and mostly wait;
# PowerShell's analyzer runs on one thread, and Format reads files.
[hashtable] $script:XmipShare = @{
    Rust = 6; '.NET' = 2; Pester = 2; PowerShell = 1; Format = 1
}

# No .NET build server outlives the build that started it: MSBuild's nodes
# are not kept for reuse, MSBuild's own server is not started, and the
# compiler runs in the build rather than in VBCSCompiler. Left, they are the
# rows Windows lists as ".NET Host" and Linux as MSBuild and VBCSCompiler,
# minutes after any Xmip build ended, and a test computer's slot is held by
# them (2026-11-20). Set for each dotnet this runs and only for it, never
# by `dotnet build-server shutdown` after it, which stops every build server
# of the account, a build running beside this one's among them (the owner,
# 2026-12-06: *Now I see names like .NET, what is that?*; ADR-0053,
# amendment 2026-12-06).
[hashtable] $script:XmipBuildServer = @{
    MSBUILDDISABLENODEREUSE       = '1'
    DOTNET_CLI_USE_MSBUILD_SERVER = '0'
    UseSharedCompilation          = 'false'
}

# What libtest prints, once, of a test that has run for a minute.
[string] $script:XmipHungTest = '^test (\S+) has been running for over 60 seconds'


function Invoke-XmipTool {
    <#
        .SYNOPSIS
            Runs cargo, dotnet or dprint with the arguments given and says whether it
            passed, and what it said where -Output Keep asks for it; where it
            failed, what failed (Failure, Get-XmipToolFailure) and the last
            lines that say why (Telling).

        .PARAMETER Tool
            `cargo`, `dotnet` or `dprint`.

        .PARAMETER Argument
            Everything after the tool's name: its subcommand first.

        .PARAMETER Output
            `Show` writes each line as it comes, after -Prefix; `Keep` writes
            nothing and returns the lines; `None` writes and keeps nothing.

        .PARAMETER Prefix
            What each shown line starts with, such as `     cargo| `.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('cargo', 'dotnet', 'dprint')]
        [string] $Tool,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Argument,

        [ValidateSet('Show', 'Keep', 'None')]
        [string] $Output = 'Show',

        [string] $Prefix = ''
    )

    [string] $subcommand = ($Argument.Count -gt 0) ? $Argument[0] : ''
    [string] $program = Resolve-XmipToolProgram -Tool $Tool

    # A tool that is not installed fails the call in words, never as a
    # command PowerShell cannot find.
    if (-not $program) {
        [string] $missing = "$Tool is not installed: Install-XmipPrerequisite -Install " +
        'with screened inputs, or add -Online to permit acquisition'
        return [pscustomobject]@{
            Passed  = $false
            Said    = [string[]] @()
            Failure = @(New-XmipToolFailure -Message $missing)
            Telling = [string[]] @($missing)
        }
    }

    [string[]] $parallel = @('build', 'test', 'publish', 'pack', 'restore')
    [int] $jobs = Get-XmipToolParallel
    # MSBuild's nodes, for a dotnet that builds and was not told how many; a
    # test as many test modules at once, for under Microsoft.Testing.Platform
    # (global.json's test runner) dotnet test hands an option it does not
    # know, -m among them, to the test application, which refuses it.
    [bool] $testing = $subcommand -eq 'test'
    [string] $told = $testing ? '--max-parallel-test-modules*' : '-m:*'
    [bool] $nodes = $Tool -eq 'dotnet' -and $subcommand -in $parallel -and
    @($Argument -like $told).Count -eq 0
    [string[]] $given = @(
        $Argument
        if ($nodes -and $testing) { '--max-parallel-test-modules', "$jobs" }
        elseif ($nodes) { "-m:$jobs" }
    )

    [hashtable] $before = @{}
    [string[]] $kept = @('CARGO_BUILD_JOBS', 'RUST_TEST_THREADS') + @($script:XmipBuildServer.Keys)
    if ($subcommand -eq 'test' -and $Tool -in 'cargo', 'dotnet') {
        $kept += 'XMIP_INSTALLATION_MODE'
    }
    foreach ($name in $kept) {
        $before[$name] = [Environment]::GetEnvironmentVariable($name)
    }

    if ($Tool -eq 'cargo') {
        $env:CARGO_BUILD_JOBS = "$jobs"
        $env:RUST_TEST_THREADS = "$jobs"
    }
    elseif ($Tool -eq 'dotnet') {
        foreach ($server in $script:XmipBuildServer.GetEnumerator()) {
            [Environment]::SetEnvironmentVariable($server.Key, $server.Value)
        }
    }

    # A test serves and reaches nodes' local endpoints, outside any service
    # manager (ADR-0014, amendment 2026-11-15).
    Initialize-XmipRuntimeDirectory

    # Every line is kept whatever is shown, so a failure is read from them,
    # and the exit code is the verdict returned: an answer, not an error
    # (powershell-style.md 5a). This scope alone.
    $PSNativeCommandUseErrorActionPreference = $false
    [System.Collections.Generic.List[string]] $said = @()
    [string] $hung = ''
    [datetime] $started = Get-Date

    try {
        # Give isolated test listeners their explicit mode. Never override an
        # installed host or its directory. Restore the caller's settings below.
        if ($before.ContainsKey('XMIP_INSTALLATION_MODE') -and
            $null -eq $env:XMIP_INSTALLATION_MODE) {
            $env:XMIP_INSTALLATION_MODE = 'Test'
        }
        # ForEach-Object runs its block in this scope, so $hung and $said are
        # this function's.
        & $program @given 2>&1 | ForEach-Object {
            [string] $line = "$_"
            $said.Add($line)

            if ($Output -eq 'Show') {
                Write-Host -Object "$Prefix$line"
            }

            if ($Tool -eq 'cargo' -and -not $hung -and $line -match $script:XmipHungTest) {
                $hung = $Matches[1]
                Stop-XmipToolRun -Since $started
            }
        }
        [bool] $passed = $LASTEXITCODE -eq 0
    }
    finally {
        # One that was absent is removed: PowerShell hands a .NET method an
        # empty string for $null, which Linux keeps as a variable set empty
        # (a Linux test computer, 2026-12-06). Under a caller's -WhatIf too,
        # which a check run under it hands down (Sync-XmipEstate -Format
        # -WhatIf), and which left the variables set (2026-12-09).
        foreach ($name in $before.Keys) {
            if ($null -eq $before[$name]) {
                Remove-Item -LiteralPath "Env:$name" -ErrorAction Ignore -WhatIf:$false
            }
            else {
                [Environment]::SetEnvironmentVariable($name, $before[$name])
            }
        }
    }

    if ($hung) {
        [string] $stopped = "   FAILED. $hung ran a minute and was stopped, with the run."
        Write-Host -Object $stopped -ForegroundColor Red
        $passed = $false
    }

    [string[]] $lines = $said.ToArray()

    # What failed, read from what the tool said (Get-XmipToolFailure), and the
    # last of its lines that say why, for a failure nothing more names.
    [pscustomobject]@{
        Passed  = $passed
        Said    = [string[]] @(if ($Output -eq 'Keep') { $lines })
        Failure = @(if (-not $passed) { Get-XmipToolFailure -Tool $Tool -Line $lines })
        Telling = [string[]] @(
            if (-not $passed) {
                $lines | Where-Object { $_ -match $script:XmipToolTelling } |
                    Select-Object -Last $script:XmipToolTold
            }
        )
    }
}


function Resolve-XmipToolProgram {
    <#
        .SYNOPSIS
            What Invoke-XmipTool runs for -Tool: cargo and dotnet by name,
            from PATH; dprint where Install-XmipPrerequisite unpacked it,
            prerequisite.toml's [archive.dprint]; empty where it is not.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Tool
    )

    if ($Tool -ne 'dprint') {
        return $Tool
    }

    [pscustomobject] $kept = Get-XmipArchiveTool -Root (Get-XmipRepositoryRoot) -Name $Tool

    return $kept.Present ? $kept.Executable : ''
}


function Stop-XmipToolRun {
    <#
        .SYNOPSIS
            Ends every process this PowerShell started since the run began,
            and every process beneath each: cargo, its test binaries and
            whatever they started.

        .DESCRIPTION
            Found by when and by whom it was started, not by name: what this
            PowerShell starts as `cargo` is rustup's proxy, a process called
            rustup, and the cargo beneath it.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [datetime] $Since
    )

    foreach ($process in @(Get-Process)) {
        # Another user's process, or one that has already ended, has no
        # parent or start this session reads: PowerShell answers such a
        # property with $null, tested here, never an error caught.
        $parent = $process.Parent
        $started = $process.StartTime

        if ($null -eq $parent -or $null -eq $started -or $parent.Id -ne $PID -or
            $started -lt $Since) {
            continue
        }

        if ($PSCmdlet.ShouldProcess("$($process.Name) $($process.Id)", 'Stop with its tree')) {
            $process.Kill($true)
        }
    }
}


function Get-XmipToolParallel {
    <#
        .SYNOPSIS
            How much of the machine this call takes: the share a landing
            part was given in XMIP_TOOL_SHARE, read when asked, at most the
            ceiling; the ceiling where none was given.
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param()

    [int] $share = $env:XMIP_TOOL_SHARE -as [int]

    if ($share -gt 0) {
        return [Math]::Min($script:XmipCeiling, $share)
    }

    $script:XmipCeiling
}


function Get-XmipToolShare {
    <#
        .SYNOPSIS
            Each part's share of the twelve: the whole ceiling for a part
            alone; beside others, its share, and what an absent part would
            have had goes to Rust.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param(
        [Parameter(Mandatory)]
        [string[]] $Part
    )

    [hashtable] $share = @{}

    if ($Part.Count -eq 1) {
        $share[$Part[0]] = $script:XmipCeiling
        return $share
    }

    [int] $given = 0

    foreach ($name in @($Part | Where-Object { $_ -ne 'Rust' })) {
        $share[$name] = $script:XmipShare[$name]
        $given += $share[$name]
    }

    if ($Part -contains 'Rust') {
        $share['Rust'] = $script:XmipCeiling - $given
    }

    $share
}
