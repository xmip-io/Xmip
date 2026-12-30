#requires -PSEdition Core

[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseApprovedVerbs', '',
    Justification = 'dpkg-query stands in for the program of that name')]
param()

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')
}

Describe 'The one rule for an installed build' {
    BeforeAll {
        # The node's own Package step and a rollout to a running node load this one file.
        $resources = Join-Path $script:Root 'deploy/dsc/msdsc/environment'
        . (Join-Path $resources 'Program.ps1')
        . (Join-Path $resources 'NodeBuild.ps1')
        . (Join-Path $resources 'NodePackage.ps1')
        . (Join-Path $resources 'NodeMembership.ps1')
        . (Join-Path $resources 'NodeMachine.ps1')
        $script:programs = 'xmip-service.exe', 'xmip.exe', 'xmip_core_operate.dll'

        function New-TestArchive {
            [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
                'PSUseShouldProcessForStateChangingFunctions', '',
                Justification = 'Writes to the test drive alone')]
            param([string] $Path, [string[]] $Name)
            $zip = [IO.Compression.ZipFile]::Open($Path, 'Create')
            try {
                foreach ($each in $Name) {
                    $stream = $zip.CreateEntry($each).Open()
                    $stream.Write([Text.Encoding]::UTF8.GetBytes($each))
                    $stream.Dispose()
                }
            }
            finally { $zip.Dispose() }
        }
    }

    BeforeEach {
        $area = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $null = [IO.Directory]::CreateDirectory($area)
        $build = @{
            node    = 'n'
            path    = Join-Path $area 'xmip-1-windows-x64.zip'
            program = Join-Path $area 'installed/xmip-service.exe'
        }
        New-TestArchive -Path $build.path -Name (@('xmip/README.md') + @(
                $script:programs | ForEach-Object { "xmip/bin/$_" }))
    }

    It 'installs the archive''s own programs, nothing lying where one was unpacked' {
        $lying = Join-Path $area 'xmip/bin'
        $null = [IO.Directory]::CreateDirectory($lying)
        [IO.File]::WriteAllText((Join-Path $lying 'planted.dll'), 'another account wrote this')
        Test-NodeBuildInstalled -Instance $build | Should-BeFalse
        Expand-NodeArchive -Instance $build
        Test-NodeBuildInstalled -Instance $build | Should-BeTrue
        @(Get-ChildItem (Split-Path $build.program) | ForEach-Object { $_.Name } | Sort-Object) |
            Should-BeCollection @($script:programs | Sort-Object)
    }

    It 'finds a change in any one of its programs, for the node''s own step as for a rollout' {
        function Test-NodeRegistered { param($Node) $null -ne $Node }
        function Get-NodeHostsPath { Join-Path $area 'hosts' }
        Expand-NodeArchive -Instance $build
        Test-NodePackage -Instance $build | Should-BeTrue
        foreach ($name in $script:programs) {
            $file = Join-Path (Split-Path $build.program) $name
            [IO.File]::WriteAllText($file, 'another build')
            Test-NodeBuildInstalled -Instance $build | Should-BeFalse -Because $name
            Test-NodePackage -Instance $build | Should-BeFalse -Because $name
            Expand-NodeArchive -Instance $build
        }
    }

    It 'leaves each program the access its folder gives, installed again too' {
        if (-not $IsWindows) {
            Set-ItResult -Skipped -Because 'a file on Linux takes no access from its folder'
            return
        }
        foreach ($time in 1, 2) {
            Expand-NodeArchive -Instance $build
            foreach ($name in $script:programs) {
                $file = Join-Path (Split-Path $build.program) $name
                $own = [IO.FileSystemAclExtensions]::GetAccessControl([IO.FileInfo] $file)
                $own.GetAccessRules($true, $false, [Security.Principal.SecurityIdentifier]).Count |
                    Should-Be 0 -Because "$name, installed $time"
            }
        }
    }

    It 'refuses an archive that holds anything but its programs' {
        foreach ($other in 'xmip/bin/../../evil.dll', 'evil.dll', 'xmip/bin/sub/evil.dll',
            'xmip/bin/XMIP.exe', 'xmip/bin/xmip.exe.') {
            [IO.File]::Delete($build.path)
            New-TestArchive -Path $build.path -Name @(
                @($script:programs | ForEach-Object { "xmip/bin/$_" }) + $other)
            { Expand-NodeArchive -Instance $build } | Should-Throw -ExceptionMessage 'REFUSED*'
            Test-Path (Split-Path $build.program) | Should-BeTrue
            @(Get-ChildItem (Split-Path $build.program)).Count | Should-Be 0
        }
    }

    It 'compares every program of a .deb, the version unchanged' {
        if (-not (Get-Command dpkg-deb -ErrorAction Ignore)) {
            Set-ItResult -Skipped -Because 'dpkg-deb is not on this computer'
            return
        }
        . (Join-Path $resources 'Program.ps1')
        # A package dpkg-deb itself builds and unpacks; the machine's own
        # package database alone is stood in for.
        $tree = Join-Path $area 'tree'
        $into = Split-Path $build.program
        $null = [IO.Directory]::CreateDirectory((Join-Path $tree 'DEBIAN'))
        $null = [IO.Directory]::CreateDirectory((Join-Path $tree 'opt/xmip/bin'))
        $null = [IO.Directory]::CreateDirectory($into)
        [IO.File]::WriteAllText((Join-Path $tree 'DEBIAN/control'), (@('Package: xmip',
                    'Version: 1.0', 'Architecture: amd64', 'Maintainer: Xmip',
                    'Description: a test') -join "`n") + "`n")
        & chmod -R 0755 $tree
        foreach ($file in 'xmip-service', 'xmip', 'libxmip_core_operate.so', 'added-later') {
            [IO.File]::WriteAllText((Join-Path $tree "opt/xmip/bin/$file"), $file)
            [IO.File]::WriteAllText((Join-Path $into $file), $file)
        }
        $build.path = Join-Path $area 'xmip-1-linux-x64.deb'
        $null = & dpkg-deb --root-owner-group --build $tree $build.path
        $script:known = 'install ok installed 1.0'
        function dpkg-query { $global:LASTEXITCODE = $script:known ? 0 : 1; $script:known }
        Test-NodeBuildInstalled -Instance $build | Should-BeTrue
        foreach ($file in 'xmip', 'added-later') {
            [IO.File]::WriteAllText((Join-Path $into $file), 'another build')
            Test-NodeBuildInstalled -Instance $build | Should-BeFalse -Because $file
            [IO.File]::WriteAllText((Join-Path $into $file), $file)
        }
        $script:known = 'install ok installed 0.9'
        Test-NodeBuildInstalled -Instance $build | Should-BeFalse
        $script:known = ''
        Test-NodeBuildInstalled -Instance $build | Should-BeFalse
    }

    It 'finds an .rpm''s file changed since, its header still the one shipped' {
        $build.path = 'xmip.rpm'
        $script:changed = $false
        function rpm {
            if ($args[0] -eq '--verify') { $global:LASTEXITCODE = $script:changed ? 1 : 0; return }
            $global:LASTEXITCODE = 0
            'aa'
        }
        Test-NodeBuildInstalled -Instance $build | Should-BeTrue
        $script:changed = $true
        Test-NodeBuildInstalled -Instance $build | Should-BeFalse
    }
}

Describe 'The package a rollout is given' {
    It 'is Xmip''s for this host, and only ever tried without installing it' {
        & (Get-Module Xmip) {
            $metadata = @{ Package = 'xmip'; Architecture = 'amd64' }
            function Invoke-DscProgram {
                param($Program, $Argument)
                if ($Program -eq 'dpkg-query') { return 'install ok installed' }
                if ($Program -eq 'dpkg-deb') { return $metadata[$Argument[-1]] }
                if ($Program -ne 'dpkg' -or $Argument[0] -ne '--no-act') {
                    throw 'Preflight must never install software.'
                }
            }
            $item = @{ path = 'xmip-test-linux-x64.deb' }
            Assert-XmipBuildPackage -Instance $item
            $metadata.Package = 'other'
            { Assert-XmipBuildPackage -Instance $item } |
                Should-Throw -ExceptionMessage '*installed Xmip Debian package*'
        }
    }
}
