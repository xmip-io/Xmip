using namespace System.Collections.Generic

# The operator module this session loaded for the estate's own use, once.
[System.Management.Automation.PSModuleInfo] $script:XmipOperatorModule = $null

# What the operator module is built from, relative to the estate root: the
# build settings every .NET project reads from the root, abi's license over
# them, each repository's layout, the project and the three it references.
[string[]] $script:XmipOperatorModuleSource = @(
    'global.json'
    'nuget.config'
    'Directory.Build.props'
    'Directory.Build.targets'
    'Directory.Packages.props'
    '.globalconfig'
    'application.globalconfig'
    'module/core/operation/powershell/.editorconfig'
    'module/core/operation/powershell/src/Xmip.PowerShell'
    # What writes the module's help after it builds (New-CmdletHelp.ps1).
    'module/core/operation/powershell/build'
    'module/foundation/abi/.editorconfig'
    'module/foundation/abi/dotnet/Directory.Build.props'
    'module/foundation/abi/dotnet/Xmip.Abi'
    'module/core/operation/operate/.editorconfig'
    'module/core/operation/operate/dotnet/Xmip.Operate'
    'module/core/operation/operate/dotnet/Xmip.Surface'
)

function Get-XmipOperatorModuleKey {
    <#
        .SYNOPSIS
            The key of the operator module's build: sixteen hexadecimal digits
            that change when anything it is built from changes.

        .DESCRIPTION
            Each file Get-XmipOperatorModuleInput returns, by its path, its
            length and its last write: what the directory listing already
            says, so no file is opened. Reading the sources' content cost
            thirty milliseconds a session for nothing an edit, a checkout or a
            cargo link does not already change in the write time. Whole
            columns, not a loop: a PowerShell loop over the files cost thirty
            milliseconds more.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Root
    )

    [System.IO.FileInfo[]] $file = Get-XmipOperatorModuleInput -Root $Root
    [string] $listing = (@($file.FullName) -join "`n") + "`n" +
    (@($file.Length) -join "`n") + "`n" + (@($file.LastWriteTimeUtc.Ticks) -join "`n")
    [byte[]] $hash = [System.Security.Cryptography.SHA256]::HashData(
        [System.Text.Encoding]::UTF8.GetBytes($listing))

    return [System.Convert]::ToHexString($hash).Substring(0, 16)
}

function Get-XmipOperatorModuleInput {
    <#
        .SYNOPSIS
            What the operator module is built from, as files: the sources of
            Xmip.PowerShell, Xmip.Surface, Xmip.Operate and Xmip.Abi (bin/
            and obj/ aside) and the runtime library Xmip.Operate.csproj copies
            beside them.

        .DESCRIPTION
            Xmip.Operate.csproj reads the runtime where cargo builds, by
            cargo's own rule, which Get-XmipEstateLayout's Build is: its
            files are counted, so a new runtime rebuilds the module.

            In the order the file system lists them, which is the same for a
            directory that has not changed; one that has changes the key
            anyway. Read through .NET alone: it runs before every command
            that needs the operator module, and in a new session every
            PowerShell expression and pipeline costs milliseconds the first
            time it runs.
    #>
    [CmdletBinding()]
    [OutputType([System.IO.FileInfo])]
    param(
        [Parameter(Mandatory)]
        [string] $Root
    )

    [List[System.IO.FileInfo]] $found = [List[System.IO.FileInfo]]::new()
    [Stack[System.IO.DirectoryInfo]] $pending = [Stack[System.IO.DirectoryInfo]]::new()

    foreach ($source in $script:XmipOperatorModuleSource) {
        [string] $path = [System.IO.Path]::Combine($Root, $source)
        [System.IO.FileInfo] $file = [System.IO.FileInfo]::new($path)

        if ($file.Exists) {
            $found.Add($file)
        }
        elseif ([System.IO.Directory]::Exists($file.FullName)) {
            $pending.Push([System.IO.DirectoryInfo]::new($file.FullName))
        }
    }

    while ($pending.Count -gt 0) {
        [System.IO.DirectoryInfo] $directory = $pending.Pop()
        $found.AddRange($directory.GetFiles())

        foreach ($below in $directory.GetDirectories()) {
            if ($below.Name -cne 'bin' -and $below.Name -cne 'obj') {
                $pending.Push($below)
            }
        }
    }

    # Every file cargo links beside the library is counted too, without the
    # project's exclusions: they are written with it, so they change with it.
    # Where cargo builds is the estate's one rule (Get-XmipEstateLayout, Build).
    [string] $runtime = [System.IO.Path]::Combine((Get-XmipEstateLayout -Root $Root).Build, 'debug')

    if ([System.IO.Directory]::Exists($runtime)) {
        [System.IO.DirectoryInfo] $built = [System.IO.DirectoryInfo]::new($runtime)
        $found.AddRange($built.GetFiles('*xmip_core_operate.*'))
    }

    Write-Output -InputObject $found
}

function Test-XmipOperatorModuleBuild {
    <#
        .SYNOPSIS
            True when the directory holds a finished build of the operator
            module, to be imported as it is; false when it must be built.

        .DESCRIPTION
            A build is made beside its directory and moved into it whole, so a
            directory that exists with the binary module in it is finished.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Directory
    )

    return [System.IO.File]::Exists((Join-Path -Path $Directory -ChildPath 'Xmip.PowerShell.dll'))
}

function Import-XmipOperatorModule {
    <#
        .SYNOPSIS
            Loads the operator module, Xmip.PowerShell, whose Xmip.Surface
            this module calls for every rule it would otherwise write again.

        .DESCRIPTION
            Code is placed once and everything else uses it (CONTRIBUTING, the
            owner, 2026-09-24). A node's declared capability, a published
            snapshot and the worst leaf are Xmip.Surface's, which calls the
            runtime's own rules (xmip_operate.h section 7), so this module
            reads them through the operator module rather than keeping a copy.

            An operator module already in the session is used as it is.
            Otherwise it is built once per change, not once per session: into
            .local-work/operator/<key>, the key naming what it is built from
            (Get-XmipOperatorModuleKey), and imported from there; a session
            finding that directory imports it in milliseconds. Never from the
            project's bin/, which a loaded module would lock against the next
            build (Test-XmipDotnetModule's reason, 2026-09-03): a change makes
            a new key and the next build a new directory, so no build ever
            writes where a session has loaded. The prompt integration is not
            loaded: only the assemblies are wanted, each loaded with it
            (Import-XmipOperatorAssembly). Nothing is loaded before a command
            needs it, so a bare machine still imports this module and asks
            what it is missing.

        .PARAMETER NoBuild
            Report missing assemblies without triggering a build during offline checks.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param([switch] $NoBuild)

    if ($null -ne $script:XmipOperatorModule) {
        return
    }

    # Import-Module Xmip -Force forgets the module but not its assembly: .NET
    # never unloads one, and a second of the same name is refused (the owner's
    # console, 2026-09-29). The one already in the process is imported again.
    [System.Reflection.Assembly] $loaded = Get-XmipOperatorAssemblyLoaded

    if ($null -ne $loaded) {
        $script:XmipOperatorModule = Import-Module -Assembly $loaded -PassThru -ErrorAction Stop
    }
    else {
        [string] $root = Get-XmipRepositoryRoot
        [string] $output = Get-XmipOperatorModuleOutput -Root $root

        if (-not (Test-XmipOperatorModuleBuild -Directory $output)) {
            if ($NoBuild) {
                throw [IO.FileNotFoundException]::new('Build the Xmip operator module first.')
            }
            Build-XmipOperatorModule -Root $root -Output $output
        }

        [string] $binary = Join-Path -Path $output -ChildPath 'Xmip.PowerShell.dll'
        $script:XmipOperatorModule = Import-Module -Name $binary -PassThru -ErrorAction Stop
    }

    Import-XmipOperatorAssembly -Module $script:XmipOperatorModule
}

function Test-XmipOperatorModuleAtHand {
    <#
        .SYNOPSIS
            True when Import-XmipOperatorModule builds nothing: the operator
            module is in this session or in this process, or a finished build
            of the tree as it is now is there. Builds nothing itself.

        .DESCRIPTION
            For what must not build here: a run on a test computer builds there
            and records its start there (Write-XmipAudit -Built).
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    if ($null -ne $script:XmipOperatorModule -or $null -ne (Get-XmipOperatorAssemblyLoaded)) {
        return $true
    }

    [string] $output = Get-XmipOperatorModuleOutput -Root (Get-XmipRepositoryRoot)

    return Test-XmipOperatorModuleBuild -Directory $output
}

function Get-XmipOperatorAssemblyLoaded {
    <#
        .SYNOPSIS
            The operator module's assembly where this process has loaded it,
            else nothing.

        .DESCRIPTION
            A loop, not a pipeline: a new session pays twenty milliseconds for
            the first Where-Object.
    #>
    [CmdletBinding()]
    [OutputType([System.Reflection.Assembly])]
    param()

    foreach ($loaded in [System.AppDomain]::CurrentDomain.GetAssemblies()) {
        if ($loaded.GetName().Name -eq 'Xmip.PowerShell') {
            return $loaded
        }
    }
}

function Get-XmipOperatorModuleOutput {
    <#
        .SYNOPSIS
            Where the operator module of the tree as it is now is built:
            .local-work/operator/<key> (Get-XmipOperatorModuleKey).
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Root
    )

    [string] $built = (Get-XmipEstateLayout -Root $Root).Operator

    return Join-Path -Path $built -ChildPath (Get-XmipOperatorModuleKey -Root $Root)
}
