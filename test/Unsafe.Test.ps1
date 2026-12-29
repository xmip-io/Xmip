#requires -PSEdition Core

<#
    Where unsafe code may live (ADR-0050, amendment 2026-09-25): the
    workspace denies unsafe code to every crate, a crate that must call a C
    interface lowers that in one named file with
    `#![expect(unsafe_code, reason = "...")]`, and no other file may.
    Every block says why it holds, one operation at a time: clippy holds that
    (`undocumented_unsafe_blocks`, `multiple_unsafe_ops_per_block`), with the
    compiler's view of the code; this file holds where.

    The runtime keeps its C boundary in one folder, src/ffi/ (ADR-0050,
    refined 2026-09-25), xmip-core-operate its exports in another, src/ffi/
    (amendment 2026-11-16), and net its calls to the operating system in a
    third, src/system/ (amendments 2026-10-21, 2026-11-14 and 2026-11-27);
    every other crate gets one file.
    A crate has one place, a file or a folder, never both. The folders and
    the list below are the whole of the estate's unsafe. A new file on the
    list is a change a reviewer sees here, with its reason; a file that lowers
    the lint anywhere else fails.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    # A crate whose C boundary is too long for one file keeps it in one folder
    # (ADR-0050, refined 2026-09-25 and amended 2026-10-21 and 2026-11-16):
    # the runtime's, the loader (ADR-0057) and the calls a directory watch
    # makes (ffi/directory_watch.rs; ADR-0018, amendment 2026-10-17);
    # xmip-core-operate's, the operator's table and exports (ADR-0027); and
    # net's calls to the operating system: Windows' named pipe, which
    # the runtime's local endpoint and the named pipe transport both make
    # theirs through (ADR-0014, amendment 2026-10-21), the TCP connect,
    # its SYN sent once so a refusal is answered at once (ADR-0044, amendment
    # 2026-11-14), and the one overlapped wait they and a serial port take
    # (ADR-0064, amendment 2026-11-15); and Linux's IEEE 802.15.4 socket,
    # the one radio Thread, Zigbee and WirelessHART reach (ADR-0050,
    # amendment 2026-11-27); and the Oracle transport's calls into Oracle's
    # client library, opened as a Location that uses it starts (open
    # problem 308).
    [string[]] $script:Folders = @(
        'module/platform/runtime/src/ffi/'
        'module/core/operation/operate/src/ffi/'
        'module/core/library/net/src/system/'
        'module/core/capability/transport/oracle/src/ffi/'
    )

    # Every other crate: exactly one file, and why it crosses a C interface.
    [System.Collections.Specialized.OrderedDictionary] $script:Allowed = [ordered]@{
        # The far side of xmip_module.h: the conforming module a loader probes.
        'module/foundation/abi/examples/conforming.rs'                  =
        'ADR-0012, the probe fixture'
        # A step unit's export tables, xmip_module.h sections 14 and 15, its entries
        # in export/table.rs under the same permission.
        'module/foundation/abi/.src/export.rs'                          =
        'ADR-0066, amendment 2026-10-22'
        # A contract's export table (ADR-0061).
        'module/core/capability/contract/.src/export.rs'                = 'ADR-0061 clause 8'
        # A Work Process unit's export table, xmip_module.h section 13.
        'module/core/capability/process/.src/export.rs'                 =
        'ADR-0066, amendment 2026-10-22'
        # The language server loads the runtime's library.
        'module/core/operation/gui/vscode/.src/runtime.rs'              =
        'ADR-0014, amendment 2026-09-10'
        # Ctrl+C handed to the command line, so a follow ends cleanly:
        # SetConsoleCtrlHandler on Windows, sigaction elsewhere.
        'module/core/operation/cli/src/system/interrupt.rs'             =
        'ADR-0014, amendment 2026-11-17'
        # The Windows Event Log and the registry (ADR-0062), audit's
        # windows-event-log technology (amendment 2026-11-16).
        'module/core/operation/audit/windows-event-log/src/system.rs'   =
        'ADR-0050, amendment 2026-09-25'
        # CryptProtectData and CryptUnprotectData: the key home on Windows.
        'module/core/capability/secret/dpapi/src/crypt_protect.rs'      = 'ADR-0063 clause 4'
        # The host's own PAM stack on Linux and macOS: libpam, found by the
        # loader, and the function it asks for the password through.
        'module/core/capability/authenticate/pam/src/libpam.rs'         =
        'ADR-0050, amendment 2026-09-25'
        # The host's own logon on Windows: LogonUserW, its token closed.
        'module/core/capability/authenticate/windows/src/logon_user.rs' =
        'ADR-0050, amendment 2026-09-25'
        # A private file's calls to Windows: the owner-only access list and
        # the move that never replaces, for every key and identity the
        # estate keeps on disk (secret::private_file).
        'module/core/capability/secret/.src/private_file/windows.rs'    = 'ADR-0063 clause 4'
        # A serial port's own calls to the system: on Windows the COM port
        # opened for overlapped I/O, its settings and the starts of its
        # reads, writes and WaitCommEvent, each waited for by net's one
        # overlapped wait (src/system/overlapped.rs, in net's folder); on
        # Unix the descriptor its watch lends to poll.
        'module/core/capability/transport/serial/src/system.rs'         =
        'ADR-0064, amendment 2026-11-15'
        # The kernel's L2CAP socket address on Linux, `struct sockaddr_l2`,
        # which rustix does not write: handed to bind and connect, and read
        # back from accept; every call on the socket is rustix's own.
        'module/core/capability/transport/bluetooth/src/system.rs'      =
        'ADR-0015, amendment 2026-11-27'
        # A Script runtime's process tree, ended as one: on Windows the job
        # object it runs in, its first thread let run once it is in the job,
        # and the job terminated; on Unix the kill of the group it leads.
        'module/core/capability/transform/.src/script/process_tree.rs'  =
        'ADR-0066, amendment 2026-11-20'
        # xmip-core's calls to the operating system: the timed wait's kernel
        # event and high-resolution timer on Windows, the processor time tests
        # measure with, and the one counting allocator every test of bounded
        # memory installs (`xcore::held`), the runtime's Ledger tests' too.
        'module/foundation/core/src/system.rs'                          =
        'ADR-0050, amendment 2026-10-17'
        # WinHTTP's machine-wide proxy setting, read from the registry with
        # RegGetValueW: the platform's word on which proxy a node reaches
        # through.
        'module/core/library/proxy/src/system.rs'                       = 'ADR-0079'
    }

    <#
        .SYNOPSIS
        The crate a file belongs to: the nearest directory above it with a
        Cargo.toml.
    #>
    function Get-UnsafeCrate {
        [CmdletBinding()]
        [OutputType([string])]
        param(
            [Parameter(Mandatory)]
            [string] $Path
        )

        [string] $at = Split-Path -Path (Join-Path -Path $script:Root -ChildPath $Path) -Parent

        # An example is a crate of its own to the compiler, beside the one it shows.
        if ((Split-Path -Path $at -Leaf) -eq 'examples') {
            return [System.IO.Path]::GetFullPath($at)
        }

        while ($at -and -not (
                Test-Path -LiteralPath (Join-Path -Path $at -ChildPath 'Cargo.toml'))) {
            $at = Split-Path -Path $at -Parent
        }

        return [System.IO.Path]::GetFullPath($at)
    }

    <#
        .SYNOPSIS
        Whether a file may allow unsafe code: in a listed folder, or listed.
    #>
    function Test-UnsafePlace {
        [CmdletBinding()]
        [OutputType([bool])]
        param(
            [Parameter(Mandatory)]
            [string] $Path
        )

        return @($script:Folders | Where-Object { $Path.StartsWith($_) }).Count -gt 0 -or
        $script:Allowed.Contains($Path)
    }

    [object[]] $script:Rust = @(Get-XmipSourceFile -Language Rust)

    # `#![expect(unsafe_code, reason = "...")]`, the form a boundary file
    # opens with, and `allow`, which clippy refuses beside it
    # (`allow_attributes`), each inner or outer and over lines.
    [string] $script:Lowering = '#!?\[\s*(allow|expect)\(\s*unsafe_code'
}

Describe 'Unsafe code lives only in the files the estate lists' {
    It 'finds no file allowing unsafe code that is not on the list' {
        [string[]] $found = @(
            $script:Rust | Where-Object {
                (Get-Content -LiteralPath (
                    Join-Path -Path $script:Root -ChildPath $_.Path) -Raw) -match
                $script:Lowering
            } | ForEach-Object { $_.Path -replace '\\', '/' }
        )
        [string[]] $stranger = @($found | Where-Object { -not (Test-UnsafePlace -Path $_) })

        $stranger | Should-BeCollection -Count 0 -Because (
            'unsafe lives in a listed folder or one named file per crate (ADR-0050)')
    }

    It 'gives each crate one place, a file or a folder, never both' {
        # A folder's crate is found from a file in it, as a listed file's is.
        [string[]] $twice = @(
            @($script:Allowed.Keys) + @($script:Folders | ForEach-Object { $_ + 'any.rs' }) |
                ForEach-Object { Get-UnsafeCrate -Path $_ } |
                Group-Object |
                Where-Object -Property Count -GT -Value 1 |
                ForEach-Object -MemberName Name
        )

        $twice | Should-BeCollection -Count 0 -Because (
            'one file per crate, or one folder (ADR-0050)')
    }

    It 'lists no file that is gone or no longer allows it' {
        [string[]] $stale = @(
            $script:Allowed.Keys | Where-Object {
                [string] $path = Join-Path -Path $script:Root -ChildPath $_
                -not (Test-Path -LiteralPath $path) -or
                (Get-Content -LiteralPath $path -Raw) -notmatch $script:Lowering
            }
        )

        $stale | Should-BeCollection -Count 0 -Because 'the list says what is true'
    }
}
