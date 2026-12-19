<#
.SYNOPSIS
    The Rust toolchain's channel and components, for Install-XmipPrerequisite:
    whether the toolchain the channel names is its current release, and the
    components rustup adds.

.DESCRIPTION
    Inside Install-XmipPrerequisite until 2026-12-09, and the reading of
    `rustup check` in Test-XmipFloor.ps1; one home now, as the event source,
    the native library and the archived tools each have one. In that function
    the channel's label took the name of the TOML node it came from, so a
    toolchain behind its channel added no component (open-problems.md).

    Style: doc/governance/powershell-style.md
#>


function Install-XmipRustToolchain {
    <#
        .SYNOPSIS
            Reports, and with -Install updates, the toolchain the channel
            names, and adds each component; returns an Xmip.Prerequisite line
            for a toolchain behind its channel and for each rustup that
            failed, nothing where the roles take no Rust or rustup is absent.

        .PARAMETER Rust
            prerequisite.toml's [prerequisite.rust], as Read-XmipToml read it.

        .PARAMETER Role
            The roles the run is for.

        .PARAMETER Install
            Update and add, rather than say how.

        .PARAMETER Caller
            Install-XmipPrerequisite itself, for ShouldProcess.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '',
        Justification = 'Asks the caller''s ShouldProcess (-Caller): one -WhatIf for the run')]
    [CmdletBinding()]
    [OutputType('Xmip.Prerequisite')]
    param(
        [Parameter(Mandatory)]
        [AllowNull()]
        $Rust,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Role,

        [Parameter()]
        [switch] $Install,

        [switch] $Online,

        [Parameter(Mandatory)]
        [System.Management.Automation.PSCmdlet] $Caller
    )

    if ($null -eq $Rust -or $Role -notcontains [string](Get-TomlValue -Node $Rust -Name 'role') -or
        -not (Get-Command -Name 'rustup' -ErrorAction Ignore)) {
        return
    }

    # Each rustup's exit code is read, so one that failed is a line that
    # blocks, never a toolchain taken as updated (powershell-style.md 5a).
    $PSNativeCommandUseErrorActionPreference = $false

    # The channel, current. The estate's rust-toolchain.toml names the
    # stable channel, and rustup resolves that to whatever stable it last
    # installed: on 2026-09-22 this machine built on March's 1.94.1 while
    # stable was 1.98.1, and nothing said so. ADR-0021 is latest stable,
    # so an old one is outdated exactly as a version below a floor is.
    [string] $channel = [string](Get-TomlValue -Node $Rust -Name 'channel' -Default '')

    if ($channel -and $Online) {
        $state = Get-XmipRustChannel -Channel $channel

        if ($state.Unverifiable) {
            Write-Warning -Message ('UNVERIFIABLE: rustup could not say whether ' +
                "$($state.Toolchain) is current.")
        }
        elseif ($state.Latest) {
            Write-Warning -Message ("OUTDATED: $($state.Toolchain) is $($state.Current); " +
                "$channel is $($state.Latest). ADR-0021.")
            [string] $label = "rust ($channel)"
            [string] $behind = "$($state.Current) < $($state.Latest)"
            New-XmipPrerequisiteResult -Name $label -Status 'outdated' -Detail $behind

            if ($Install -and $Caller.ShouldProcess($state.Toolchain, 'rustup update')) {
                Write-Host -Object "INSTALL: $($state.Toolchain) $($state.Latest)"
                rustup update $channel | Out-Host

                if ($LASTEXITCODE -ne 0) {
                    [string] $failed = "rustup update $channel exited $LASTEXITCODE"
                    Write-Warning -Message "FAILED: $label, $failed"
                    New-XmipPrerequisiteResult -Name $label -Status 'failed' -Detail $failed
                }
            }
        }
        else {
            Write-Host -Object "PRESENT: rust ($channel)  ($($state.Current))"
        }
    }

    [string[]] $installed = @()
    if ($Install -and -not $Online) {
        $installed = @(rustup component list --installed 2>$null)
    }
    foreach ($component in @(Get-TomlValue -Node $Rust -Name 'component' -Default @())) {
        if ($installed -contains $component -or $installed -like "$component-*") {
            Write-Host -Object "PRESENT: rust component $component"
            continue
        }
        if (-not $Install -or -not $Online) {
            Write-Host -Object "COMPONENT: $component (rustup component add $component)"
            if ($Install -and -not $Online) {
                [string] $why = 'REFUSED: rustup acquisition requires -Online. ' +
                'Provide the screened toolchain and components before building offline.'
                New-XmipPrerequisiteResult -Name $component -Status 'unavailable' -Detail $why
            }
            continue
        }

        if ($Caller.ShouldProcess("rustup component $component", 'rustup component add')) {
            Write-Host -Object "COMPONENT: $component"
            rustup component add $component | Out-Host

            if ($LASTEXITCODE -ne 0) {
                [string] $failed = "rustup component add $component exited $LASTEXITCODE"
                Write-Warning -Message "FAILED: $component, $failed"
                New-XmipPrerequisiteResult -Name $component -Status 'failed' -Detail $failed
            }
        }
    }
}


function Get-XmipRustChannel {
    <#
        .SYNOPSIS
            Whether the toolchain a channel names is the channel's current
            release.

        .DESCRIPTION
            ADR-0021 says Rust is latest stable, and rust-toolchain.toml says
            `channel = "stable"`, but rustup resolves that to whatever stable
            it last installed: on 2026-09-22 this machine's stable was 1.94.1
            of March while stable was 1.98.1, and nothing said so.

            Asks `rustup check`, which asks the network.

        .PARAMETER Channel
            The channel rust-toolchain.toml names.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [string] $Channel
    )

    # Neither exit code is a verdict; what rustup says is. `rustup check` exits
    # 100 where an update is available (powershell-style.md 5a).
    $PSNativeCommandUseErrorActionPreference = $false
    # `rustup default` names the host's toolchain: stable-x86_64-pc-windows-msvc.
    [string] $default = ((@(rustup default 2>$null) -join ' ') -split '\s+')[0]
    [string] $toolchain = ($default -like "$Channel-*") ? $default : $Channel
    [string[]] $said = @(rustup check 2>&1 | ForEach-Object { [string] $_ })

    Read-XmipRustCheck -Said $said -Toolchain $toolchain
}


function Read-XmipRustCheck {
    <#
        .SYNOPSIS
            What `rustup check` said about one toolchain: what it is and what
            is current.

        .DESCRIPTION
            Its lines, rather than the command, so the reading is testable
            without a network.

                stable-x86_64-pc-windows-msvc - update available: 1.94.1 (…) -> 1.98.1 (…)
                stable-x86_64-pc-windows-msvc - up to date: 1.98.1 (…)

            Latest is empty where the toolchain is current, and Unverifiable
            is true where rustup said nothing about it.

        .PARAMETER Said
            What `rustup check` wrote, a line each.

        .PARAMETER Toolchain
            The toolchain whose line is read.
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Said,

        [Parameter(Mandatory)]
        [string] $Toolchain
    )

    # Select-Object, not [0]: indexing an empty array is an error under
    # Set-StrictMode, and rustup says nothing about a toolchain it does not
    # know.
    [string] $line = $Said | Where-Object { $_ -like "$Toolchain - *" } | Select-Object -First 1
    [string] $current = ''
    [string] $latest = ''

    if ($line -match 'update available: (\S+) .*-> (\S+)') {
        $current = $Matches[1]
        $latest = $Matches[2]
    }
    elseif ($line -match 'up to date: (\S+)') {
        $current = $Matches[1]
    }

    [pscustomobject]@{
        Toolchain    = $Toolchain
        Current      = $current
        Latest       = $latest
        Unverifiable = '' -eq $current
    }
}
