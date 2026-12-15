<#
.SYNOPSIS
    How every detached run of the tooling starts: a script in a pwsh of its
    own, and the values written into that script.

.DESCRIPTION
    The estate's Pester suite, a roll's build and the checks over a roll each
    run in a pwsh of their own, detached, so the console is the operator's
    meanwhile (the owner, 2026-09-12 and 2026-10-13: nothing starts itself,
    and nothing holds the console). The launch was written out in the first
    two until 2026-11-10, when the third would have been a third copy.

    Every process the tooling starts in the background starts through
    Start-XmipHiddenProcess: the roll, a test's nodes, the web host and these
    shells. Each had asked for a hidden window on every system, which
    PowerShell refuses off Windows, so no System Tests run started on Linux
    (2026-11-21). Off Windows each then wrote its output through a pipe its
    starter copied into the file, so whatever outlived its starter died at
    its next line, every roll among them (open problem 225, 2026-12-06).

    Style: doc/governance/powershell-style.md
#>


# What a launch may name: Start-Process's parameters the tooling starts with,
# each given the process off Windows as Start-Process gives it on Windows.
[string[]] $script:XmipLaunchKey = @(
    'FilePath', 'ArgumentList', 'WorkingDirectory', 'Environment', 'RedirectStandardOutput',
    'RedirectStandardError', 'PassThru'
)


function Start-XmipHiddenProcess {
    <#
        .SYNOPSIS
            Starts -Launch in the background, with no window where the system
            has windows to hide, its output and errors written to their files
            by the process itself, and returns the process where -Launch says
            PassThru: the one way the tooling starts a process in the
            background.

        .DESCRIPTION
            A hidden window is Windows's: elsewhere a process started without
            a terminal has no window, and Start-Process refuses -WindowStyle
            there ("not supported for the cmdlet 'Start-Process' on this
            edition of PowerShell").

            On Windows Start-Process hands the process the files it redirects
            to. Elsewhere it hands it pipes and copies them into the files
            while the pwsh that started it lives, so a roll outliving its
            build's pwsh failed its first line once that pwsh had ended, and
            died of it, its log empty (open problem 225: macOS 2026-11-27,
            Linux 2026-12-06). There the files are opened here and handed
            over as the process's own standard output and error.

        .PARAMETER Launch
            Start-Process's parameters, as $script:XmipLaunchKey names them;
            PassThru among them where the process is wanted back.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'The one way to start a background process; the starting command asks.')]
    [OutputType([System.Diagnostics.Process])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Launch
    )

    [string[]] $unknown = @($Launch.Keys | Where-Object { $_ -notin $script:XmipLaunchKey })

    if ($unknown.Count -gt 0) {
        throw [System.ArgumentException]::new(
            "REFUSED: a background process is started with $($script:XmipLaunchKey -join ', ')" +
            ", never $($unknown -join ', ').")
    }

    if ($IsWindows) {
        [hashtable] $starting = $Launch.Clone()
        $starting.WindowStyle = 'Hidden'

        return Start-Process @starting
    }

    [Diagnostics.ProcessStartInfo] $start = New-XmipProcessStart -Launch $Launch

    try {
        $start.StandardOutputHandle = Open-XmipProcessFile -Path $Launch['RedirectStandardOutput']
        $start.StandardErrorHandle = Open-XmipProcessFile -Path $Launch['RedirectStandardError']
        [Diagnostics.Process] $process = [Diagnostics.Process]::Start($start)
    }
    finally {
        # The process holds its own; this side's go once it has started, or failed to.
        foreach ($handle in @($start.StandardOutputHandle, $start.StandardErrorHandle)) {
            if ($null -ne $handle) {
                $handle.Dispose()
            }
        }
    }

    if ([bool] $Launch['PassThru']) {
        return $process
    }
}


function New-XmipProcessStart {
    <#
        .SYNOPSIS
            What Start-XmipHiddenProcess starts off Windows: -Launch read as
            Start-Process reads it, every path from this session's location,
            and every argument whole, never split at a space as Start-Process
            splits them off Windows. Pure; the files are the caller's.

        .PARAMETER Launch
            As Start-XmipHiddenProcess takes it; a variable Environment gives
            $null is taken away, as Start-Process takes it away.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Builds a ProcessStartInfo in memory; it starts nothing.')]
    [OutputType([System.Diagnostics.ProcessStartInfo])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Launch
    )

    [string] $program = $PSCmdlet.GetUnresolvedProviderPathFromPSPath([string] $Launch.FilePath)
    [Diagnostics.ProcessStartInfo] $start = [Diagnostics.ProcessStartInfo]::new($program)
    [string] $folder = [string] $Launch['WorkingDirectory']
    $start.WorkingDirectory = [string]::IsNullOrEmpty($folder) ?
    (Get-Location -PSProvider FileSystem).ProviderPath :
    $PSCmdlet.GetUnresolvedProviderPathFromPSPath($folder)

    foreach ($word in @($Launch['ArgumentList'] | Where-Object { $null -ne $_ })) {
        $start.ArgumentList.Add([string] $word)
    }

    [System.Collections.IDictionary] $environment = $Launch['Environment']

    foreach ($name in @(if ($null -ne $environment) { $environment.Keys })) {
        if ($null -eq $environment[$name]) {
            $null = $start.Environment.Remove($name)
        }
        else {
            $start.Environment[$name] = [string] $environment[$name]
        }
    }

    return $start
}


function Open-XmipProcessFile {
    <#
        .SYNOPSIS
            A file a background process writes its output or errors to,
            made anew and opened for it to write while others read it;
            $null where -Path is empty, the process then writing where this
            session does.

        .PARAMETER Path
            The file, from this session's location.
    #>
    [CmdletBinding()]
    [OutputType([Microsoft.Win32.SafeHandles.SafeFileHandle])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [AllowNull()]
        [string] $Path
    )

    if ([string]::IsNullOrEmpty($Path)) {
        return $null
    }

    [string] $file = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Path)
    [IO.FileShare] $shared = [IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete

    return [IO.File]::OpenHandle($file, [IO.FileMode]::Create, [IO.FileAccess]::Write, $shared)
}


function Start-XmipDetachedShell {
    <#
        .SYNOPSIS
            Starts -Script in `pwsh -NoProfile -NonInteractive
            -EncodedCommand` from this session's $PSHOME, at the estate root,
            with no window on Windows, and returns the process at once.

        .DESCRIPTION
            An encoded loader reads the script from a temporary file, removes
            that file, then runs it. The command line never grows with the
            script, even when a run names every module. Its output goes to
            -Log and its errors beside it, with the extension
            .err. What it starts audits where the tooling does (ADR-0062):
            the audit's directory is set for this session first, and the
            process inherits it, as it does the folder of local endpoints on
            Linux and macOS (Initialize-XmipRuntimeDirectory).

        .PARAMETER Script
            What the pwsh runs.

        .PARAMETER Log
            Where its output goes.
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Its callers or Start-XmipTest ask ShouldProcess before the run starts.')]
    [OutputType([System.Diagnostics.Process])]
    param(
        [Parameter(Mandatory)]
        [string] $Script,

        [Parameter(Mandatory)]
        [string] $Log
    )

    $layout = Get-XmipSystemTestLayout
    [string] $shell = Join-Path -Path $PSHOME -ChildPath "pwsh$($layout.Suffix)"
    Initialize-XmipAudit
    Initialize-XmipRuntimeDirectory

    [string] $file = (New-TemporaryFile).FullName
    [string] $loader = @'
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
try {{
    [string] $text = [IO.File]::ReadAllText({0})
}}
finally {{
    Remove-Item -LiteralPath {0} -Force
}}
& ([scriptblock]::Create($text))
'@ -f (ConvertTo-XmipLiteral -Text $file)
    [string] $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($loader))

    [hashtable] $launch = @{
        FilePath               = $shell
        ArgumentList           = @('-NoProfile', '-NonInteractive', '-EncodedCommand', $encoded)
        WorkingDirectory       = $layout.Root
        RedirectStandardOutput = $Log
        RedirectStandardError  = [System.IO.Path]::ChangeExtension($Log, '.err')
        PassThru               = $true
    }

    try {
        [IO.File]::WriteAllText($file, $Script)
        return Start-XmipHiddenProcess -Launch $launch
    }
    catch {
        Remove-Item -LiteralPath $file -Force -ErrorAction Ignore
        throw
    }
}


function ConvertTo-XmipLiteral {
    <#
        .SYNOPSIS
            A value as a single-quoted PowerShell literal, so a path or a name
            written into a detached run's script is never parsed as code:
            every quote PowerShell ends such a literal at doubled, the
            typographic ones too, by PowerShell's own escaping (the review of
            2026-11-24: until then only the ASCII apostrophe was).

        .PARAMETER Text
            The value.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Text
    )

    [type] $generation = [System.Management.Automation.Language.CodeGeneration]

    return "'" + $generation::EscapeSingleQuotedStringContent($Text) + "'"
}
