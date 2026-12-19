<#
.SYNOPSIS
    Builds the operator module Import-XmipOperatorModule loads, into a
    directory of its own per change, and removes the builds no session holds.

.DESCRIPTION
    Apart from Import-XmipOperatorModule.ps1 since 2026-12-09, when that file
    passed the 400 lines the estate allows a file.

    Style: doc/governance/powershell-style.md
#>


function Set-XmipOperatorModuleRoot {
    <#
        .SYNOPSIS
            Points the built module's document at the estate root from where
            the build lies.

        .DESCRIPTION
            powershell.toml as shipped reaches the estate root from the
            project's bin/Debug/net11.0, nine levels up, and its Snapshot is
            relative to the module's directory. A build under
            .local-work/operator/<key> lies three levels down, so the shipped
            path climbed past the root: Get-XmipHealth read
            D:\.local-work\system-test (2026-10-20). The climb is written again
            for where this build lies; the rest of the path is the
            document's own.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Part of the build an import needs; an outer -WhatIf must not halve it')]
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Directory,

        [Parameter(Mandatory)]
        [string] $Root
    )

    [string] $document = Join-Path -Path $Directory -ChildPath 'powershell.toml'

    if (-not (Test-Path -LiteralPath $document -PathType Leaf)) {
        return
    }

    [string] $relative = [System.IO.Path]::GetRelativePath($Directory, $Root)
    [int] $depth = @($relative -split '[\\/]' | Where-Object { $_ -eq '..' }).Count
    [string] $climb = '../' * $depth
    [string] $text = [System.IO.File]::ReadAllText($document)
    [string] $pointed = [regex]::Replace(
        $text, '(?m)^(Snapshot\s*=\s*")(\.\./)+', "`${1}$climb")
    [System.IO.File]::WriteAllText($document, $pointed)
}

function Build-XmipOperatorModule {
    <#
        .SYNOPSIS
            Builds the operator module into Output, whole or not at all, and
            removes the builds of earlier keys no session holds.

        .DESCRIPTION
            Built into a directory of its own beside Output and moved into
            place when done, so a build stopped half way is never taken for a
            finished one, and two sessions building at once both end with one.
            The runtime library it copies is built first where none is
            (Build-XmipRuntimeLibrary); one built then is a new input, so the
            next session builds the operator module once more.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Root,

        [Parameter(Mandatory)]
        [string] $Output
    )

    [string] $project = Join-Path -Path $Root -ChildPath (
        'module/core/operation/powershell/src/Xmip.PowerShell/Xmip.PowerShell.csproj')

    if (-not (Get-Command -Name 'dotnet' -ErrorAction Ignore)) {
        throw [System.InvalidOperationException]::new('Xmip reads capabilities and snapshots ' +
            'through the operator module, which needs dotnet to build: ' +
            'Supply screened prerequisites, or Install-XmipPrerequisite -Install -Online.')
    }

    # The runtime library it copies, built first where no landing built one.
    $null = Build-XmipRuntimeLibrary -Root $Root

    [string] $id = [System.Guid]::NewGuid().ToString('n').Substring(0, 8)
    [string] $staging = "$Output.build-$id"
    [string[]] $building = @(
        'build', $project, '--output', $staging, '--verbosity', 'quiet', '--nologo'
    )
    [pscustomobject] $built = Invoke-XmipTool -Tool dotnet -Argument $building -Output Keep
    [string[]] $said = $built.Said

    if (-not $built.Passed) {
        Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction Ignore
        throw [System.InvalidOperationException]::new('The operator module did not build, ' +
            'and Xmip reads capabilities and snapshots through it. Run: dotnet build ' +
            "$project`n$($said -join "`n")")
    }

    Set-XmipOperatorModuleRoot -Directory $staging -Root $Root

    try {
        [System.IO.Directory]::Move($staging, $Output)
    }
    catch [System.IO.IOException] {
        Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction Ignore

        # Another session finished the same key first; its build is this one.
        if (-not (Test-XmipOperatorModuleBuild -Directory $Output)) {
            throw
        }
    }

    Remove-XmipOperatorModuleBuild -Keep $Output
}

function Test-XmipOperatorModuleHeld {
    <#
        .SYNOPSIS
            True when a process holds the build's binary module open, as a
            session that imported it does.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Directory
    )

    [string] $binary = Join-Path -Path $Directory -ChildPath 'Xmip.PowerShell.dll'

    if (-not [System.IO.File]::Exists($binary)) {
        return $false
    }

    # Held is what a sharing violation says; no API asks it without opening.
    try {
        [System.IO.FileStream] $alone = [System.IO.File]::Open(
            $binary, 'Open', 'ReadWrite', 'None')
        $alone.Dispose()

        return $false
    }
    catch [System.IO.IOException], [System.UnauthorizedAccessException] {
        return $true
    }
}

function Remove-XmipOperatorModuleBuild {
    <#
        .SYNOPSIS
            Removes every build of the operator module beside Keep that no
            session holds; one a session has loaded stays, whole.

        .DESCRIPTION
            A build whose binary module some process holds open is a session's
            and stays, since that session still loads the assemblies beside it
            as it needs them; a later build removes it once it is free. A free
            one is renamed out of its key before it is removed, so one that
            cannot be removed entirely is never left under its key missing
            files. A build still in progress (.build-) is another session's
            and is left alone.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
        'PSUseShouldProcessForStateChangingFunctions', '',
        Justification = 'Part of the build an import needs; an outer -WhatIf must not halve it')]
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [string] $Keep
    )

    foreach ($old in @(Get-ChildItem -LiteralPath (Split-Path -Path $Keep -Parent) -Directory)) {
        [string] $gone = $old.FullName

        if ($old.Name -eq (Split-Path -Path $Keep -Leaf) -or $old.Name -like '*.build-*') {
            continue
        }

        if ($old.Name -notlike '*.gone-*') {
            if (Test-XmipOperatorModuleHeld -Directory $old.FullName) {
                continue
            }

            [string] $id = [System.Guid]::NewGuid().ToString('n').Substring(0, 8)
            $gone = "$($old.FullName).gone-$id"

            # A build a session took up since it was asked stays, as a held one does.
            try {
                [System.IO.Directory]::Move($old.FullName, $gone)
            }
            catch [System.IO.IOException], [System.UnauthorizedAccessException] {
                continue
            }
        }

        Remove-Item -LiteralPath $gone -Recurse -Force -ErrorAction Ignore
    }
}
