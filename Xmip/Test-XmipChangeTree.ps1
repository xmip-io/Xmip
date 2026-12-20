using namespace System.Collections.Generic

function Test-XmipChangeTree {
    <#
        .SYNOPSIS
            Verifies a landing's modules against the estate's working trees,
            its independent parts side by side, and says what failed.

        .DESCRIPTION
            Returns what verified, what could not be verified here, what
            failed (Failed, the first failure's module, or its part: Rust,
            .NET, Pester, PowerShell; empty when nothing failed) and every failure
            (Failure, each crate or project and test with the words that say
            why, its part and the part's log), and, where a landing stopped,
            Stopped, the sentence that says so. Nothing is pushed here.

            The estate is one Cargo workspace (ADR-0016, amendment
            2026-11-20), so every crate already builds against every working
            tree: the root's [workspace.dependencies] names each by path
            (ADR-0005, amendment 2026-11-28), and nothing is written for a
            landing. In order:

            1. What the parts load, built once from the working tree into the
               shared build directory: the runtime's library, its remote
               build where `operate` lands and its Android build where the
               phone host's module does, each also where a module holds that
               one as its own (Get-XmipRemoteBuildRead), the test module's
               library where the runtime does. The .NET and Pester parts read
               a copy of the runtime's library, so the Rust part may build
               over the original while they run. Where the Android NDK is
               absent, the phone host's module is skipped, in one line, and
               Xmip.Operations' Android target where another module holds it.
            2. The parts, side by side (Invoke-XmipLandingPart): Rust, every
               changed crate and the root crate in the workspace, every
               consumer linted against the change (Test-XmipRustChange);
               .NET, every changed or consuming .NET project, and a changed
               crate's extension shell and Event bindings
               (Test-XmipDotnetChange); Pester, the root's `test/` when the
               root changed (Test-XmipPlatform); PowerShell, every PowerShell
               file the landing changed formatted as Format Document formats
               it and analyzed by the estate's settings file
               (Test-XmipPowerShellChange); Format, every file of each
               repository landing, the root's when it changed, as its
               formatter formats it, Rust's among them (Format-XmipSource).
            3. The timing programs of the changed crates and the root's,
               alone, after every part has passed (rust-style.md 5c).

            The first failure stops the run with nothing landed (the owner,
            2026-10-05: *Do dependency tree build and stop when a leaf
            fails*).

            With -Alone it verifies the modules named and nothing else, for
            Xmip.Internal (Start-XmipInternalSuite): not the root crate, the
            timing programs' lints or the timing programs, and nothing of it
            is recorded as a landing's, its time or its failure; every part
            and every step runs to its end, so every failure is named and
            every module no failure names is verified.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $RepositoryRoot,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Ordered,

        [Parameter()]
        [AllowEmptyCollection()]
        [string[]] $Consumer = @(),

        [Parameter()]
        [switch] $Platform,

        [Parameter()]
        [switch] $All,

        [Parameter()]
        [switch] $NoVerify,

        [Parameter()]
        [string] $Message = '',

        [Parameter()]
        [switch] $Alone
    )

    [List[string]] $reasons = [List[string]]::new()
    [List[string]] $skipped = [List[string]]::new()
    [List[string]] $verified = [List[string]]::new()
    [List[string]] $checked = [List[string]]::new()
    [object[]] $failure = @()

    if ($NoVerify) {
        return [pscustomobject]@{
            Verified = @($Ordered); Skipped = @(); Failed = ''; Failure = @()
        }
    }

    # Where cargo builds: the estate's one rule (Get-XmipEstateLayout, Build).
    [string] $sharedTarget = (Get-XmipEstateLayout -Root $RepositoryRoot).Build
    [string] $previousTarget = $env:CARGO_TARGET_DIR
    [string] $previousRuntime = $env:XMIP_RUNTIME_LIBRARY
    [string] $previousModule = $env:XMIP_MODULE_LIBRARY
    $env:CARGO_TARGET_DIR = $sharedTarget

    try {
        # What changed, by kind. A consumer of a change is a Rust crate the
        # workspace lints against it, or a .NET project verified whole.
        [List[string]] $crates = [List[string]]::new()
        [List[string]] $crateFolders = [List[string]]::new()
        [List[string]] $dotnet = [List[string]]::new()
        [bool] $loadsRuntime = $Platform

        foreach ($module in $Ordered) {
            [string] $path = Join-Path -Path $RepositoryRoot -ChildPath $module
            [string] $manifest = Join-Path -Path $path -ChildPath 'Cargo.toml'
            [bool] $cargo = Test-Path -LiteralPath $manifest
            [bool] $projects = @(Find-XmipModuleProject -Path $path).Count -gt 0
            [bool] $consuming = $Consumer -contains $module
            [bool] $other = $projects -or
            (Test-Path -LiteralPath (
                Join-Path -Path $path -ChildPath 'extension/package.json')) -or
            (Test-Path -LiteralPath (Join-Path -Path $path -ChildPath $script:XmipEventBinding))

            # Cannot be verified here and did not fail are different answers:
            # skipped, or landed unverified under -All.
            [string] $why = (-not $cargo -and -not $projects) ?
            "$module has no Cargo.toml and no project to verify." :
            (Get-XmipLandingSkipReason -Module $module)

            if ($why) {
                Write-Host -Object "SKIPPED. $why" -ForegroundColor DarkGray

                if ($All) {
                    $verified.Add($module)
                }
                else {
                    $skipped.Add($module)
                    $reasons.Add($why)
                }

                continue
            }

            if ($cargo -and -not $consuming) {
                $crates.Add($module)
                $crateFolders.Add($path)
                $loadsRuntime = $loadsRuntime -or (Test-XmipRuntimeLibraryReader -Path $path)
            }

            if ((-not $cargo -and $projects) -or ($cargo -and -not $consuming -and $other)) {
                $dotnet.Add($module)
                $loadsRuntime = $true
            }

            $verified.Add($module)
            $checked.Add($module)
        }

        # 1. What the parts load, for the modules verified here.
        [hashtable] $loads = @{
            RepositoryRoot = $RepositoryRoot; Ordered = $checked.ToArray(); Runtime = $loadsRuntime
        }
        [string] $failed = Build-XmipLandingLibrary @loads

        # 2. The parts, side by side.
        if (-not $failed) {
            [string] $landing = (Get-XmipEstateLayout -Root $RepositoryRoot).Landing
            [string] $copy = Join-Path -Path $landing -ChildPath 'runtime'
            [hashtable] $reading = @{ CARGO_TARGET_DIR = $copy }

            if ($env:XMIP_RUNTIME_LIBRARY) {
                [string] $file = Split-Path -Path $env:XMIP_RUNTIME_LIBRARY -Leaf
                $reading.XMIP_RUNTIME_LIBRARY = Join-Path -Path $copy -ChildPath 'debug', $file
            }

            # Every repository that lands, formatted as its formatters format
            # it (ADR-0021, amendment 2026-12-09); a consumer lands nothing.
            [string[]] $formatting = @(
                $verified | Where-Object { $_ -notin $Consumer }
                if ($Platform) { '.' }
            )

            [hashtable[]] $parts = @(
                if (-not $Alone -or $crates.Count -gt 0) {
                    @{
                        Name     = 'Rust'
                        Command  = 'Test-XmipRustChange'
                        Argument = @{
                            RepositoryRoot = $RepositoryRoot
                            Module         = $crates.ToArray()
                            Consumer       = $Consumer.Count -gt 0
                            Alone          = [bool] $Alone
                        }
                    }
                }

                if ($dotnet.Count -gt 0) {
                    @{
                        Name        = '.NET'
                        Command     = 'Test-XmipDotnetChange'
                        Argument    = @{
                            RepositoryRoot = $RepositoryRoot
                            Module         = $dotnet.ToArray()
                            Alone          = [bool] $Alone
                        }
                        Environment = $reading
                    }
                }

                if ($Platform) {
                    @{
                        Name        = 'Pester'
                        Command     = 'Test-XmipPlatform'
                        Argument    = @{ RepositoryRoot = $RepositoryRoot }
                        Environment = $reading
                    }
                }

                # A consumer is checked against the change and holds none.
                @{
                    Name     = 'PowerShell'
                    Command  = 'Test-XmipPowerShellChange'
                    Argument = @{
                        RepositoryRoot = $RepositoryRoot
                        Module         = @($Ordered | Where-Object { $_ -notin $Consumer })
                        Platform       = [bool] $Platform
                    }
                }

                if ($formatting.Count -gt 0) {
                    @{
                        Name     = 'Format'
                        Command  = 'Format-XmipSource'
                        Argument = @{ RepositoryRoot = $RepositoryRoot; Repository = $formatting }
                    }
                }
            )

            # How long the last landing's parts and timing programs took (the
            # owner, 2026-10-13: *A timer, letting one know how long it is
            # going to take*): side by side, the longest part, then the timing.
            [hashtable] $last = Get-XmipVerifyTime -RepositoryRoot $RepositoryRoot
            [timespan[]] $known = @(
                $parts | ForEach-Object { $last[$_.Name] } | Where-Object { $_ }
            )
            [string] $left = if ($Alone) {
                'the modules named alone'
            }
            elseif ($known.Count -eq $parts.Count -and $last['measured']) {
                [timespan] $longest = $known | Sort-Object -Descending | Select-Object -First 1
                [timespan] $whole = $longest + $last['measured']
                'about {0:N0} minutes left, as the last landing took' -f $whole.TotalMinutes
            }
            else {
                'time left unknown: not yet timed'
            }
            [string] $named = $parts | Join-String -Property Name -Separator ', '
            [string] $then = ($Alone) ? '' : ', then the timing programs alone'
            [string] $plan = "$named side by side$then; $left"
            Write-Host -Object $plan -ForegroundColor Cyan

            [object[]] $verdicts = @(
                Invoke-XmipLandingPart -RepositoryRoot $RepositoryRoot -Part $parts -Whole:$Alone
            )

            # Each failure with its part and the part's log; the landing is
            # stopped at the first one's module, else its part.
            $failure = @(
                foreach ($verdict in @($verdicts | Where-Object { -not $_.Passed })) {
                    [hashtable] $part = @{ Name = 'Part'; Expression = { $verdict.Name } }
                    [hashtable] $log = @{ Name = 'Log'; Expression = { $verdict.Log } }
                    $verdict.Failure | Select-Object -Property *, $part, $log
                }
            )
            $failed = $failure | Select-Object -First 1 |
                ForEach-Object { ($_.Module) ? $_.Module : $_.Part } | Join-String

            foreach ($verdict in @($verdicts | Where-Object { $_.Passed -and -not $Alone })) {
                [hashtable] $took = @{ Name = $verdict.Name; Duration = $verdict.Took }
                Set-XmipVerifyTime -RepositoryRoot $RepositoryRoot @took
            }
        }

        # 3. The timing programs, alone, the root's last.
        if (-not $failed -and -not $Alone) {
            [System.Diagnostics.Stopwatch] $clock = [System.Diagnostics.Stopwatch]::StartNew()

            foreach ($folder in @($crateFolders) + $RepositoryRoot) {
                Push-Location -LiteralPath $folder

                try {
                    [string] $manifest = Join-Path -Path $folder -ChildPath 'Cargo.toml'

                    if (-not (Test-XmipMeasuredProgram -ManifestPath $manifest)) {
                        [string] $relative = [IO.Path]::GetRelativePath($RepositoryRoot, $folder)
                        $failed = $relative.Replace('\', '/')
                        break
                    }
                }
                finally {
                    Pop-Location
                }
            }

            if (-not $failed) {
                [hashtable] $timed = @{ Name = 'measured'; Duration = $clock.Elapsed }
                Set-XmipVerifyTime -RepositoryRoot $RepositoryRoot @timed
            }
        }

        # Every part ran to its end: what verified is every module named that
        # no failure names; none where what the parts load did not build.
        if ($failed -and $Alone) {
            if ($failure.Count -eq 0) {
                $verified.Clear()
            }

            [string] $counted = "FAILED. $failed and $($failure.Count) failure(s) in all."
            Write-Host -Object $counted -ForegroundColor Red
            [string[]] $failing = @($failure | ForEach-Object -Process { $_.Module })

            return [pscustomobject]@{
                Verified = @($verified | Where-Object { $_ -notin $failing })
                Skipped = $skipped.ToArray(); Failed = $failed; Failure = $failure
            }
        }

        if ($failed) {
            Write-Host -Object ''
            Write-Host -ForegroundColor Red -Object (
                "FAILED. Stopping at $failed. Nothing landed this run.")
            Write-Host -Object 'Fix it and run again.'
            [string] $stopped =
            "The landing stopped at $failed, which did not verify; nothing landed."
            [hashtable] $stoppedAt = @{
                Action   = 'Publish-XmipChange'
                Phase    = 'Failure'
                Severity = 'Error'
                Message  = $stopped
                Property = @{ Module = $failed; Subject = $Message }
            }
            Write-XmipAudit @stoppedAt

            # Publish-XmipChange, the command that stops, reports Stopped as
            # its error; written here until 2026-12-09, it left $? true.
            return [pscustomobject]@{
                Verified = @(); Skipped = $skipped.ToArray();
                SkipReasons = $reasons.ToArray(); Failed = $failed; Failure = $failure
                Stopped = $stopped
            }
        }
    }
    finally {
        $env:CARGO_TARGET_DIR = $previousTarget
        $env:XMIP_RUNTIME_LIBRARY = $previousRuntime
        $env:XMIP_MODULE_LIBRARY = $previousModule
    }

    [pscustomobject]@{
        Verified = $verified.ToArray(); Skipped = $skipped.ToArray();
        SkipReasons = $reasons.ToArray(); Failed = ''; Failure = @()
    }
}
