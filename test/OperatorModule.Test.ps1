using namespace System.Collections.Generic

# The operator module is built once per change, not once per session
# (Import-XmipOperatorModule): into .local-work/operator/<key>, the key naming
# what it is built from. Until 2026-10-13 every session built it again, and the
# first Write-XmipAudit of Start-XmipTest spent 8.5 of its 9.3 seconds there.
# This holds the key and the reuse decision over a tree of its own, dotnet never
# run, that the types this module names are found once the operator module
# the estate built is imported (Import-XmipOperatorAssembly), and that the
# runtime library it copies is built first where none is
# (Build-XmipRuntimeLibrary): a Windows clone's first at Idle with at most four
# jobs, by Start-XmipTest before anything is recorded, a build that fails
# refusing the start in the compiler's words (Initialize-XmipRuntimeLibrary).
#
# What a mock records it keeps in the module's own scope, where the mock runs,
# and the test reads it back as InModuleScope's answer.

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    <#
        .SYNOPSIS
        The layout the key reads, with one file in each place and the build
        output a build leaves under bin/ and obj/.

        .PARAMETER Name
        The tree's folder under the test drive.
    #>
    function New-OperatorTree {
        [CmdletBinding()]
        [OutputType([string])]
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'Test fixture: writes only into the test drive')]
        param(
            [Parameter(Mandatory)]
            [string] $Name
        )

        [string] $tree = Join-Path -Path $TestDrive -ChildPath $Name
        [string[]] $file = @(
            'module/core/operation/powershell/src/Xmip.PowerShell/Commands.cs'
            'module/core/operation/powershell/src/Xmip.PowerShell/bin/Xmip.PowerShell.dll'
            'module/core/operation/powershell/src/Xmip.PowerShell/obj/project.assets.json'
            'Directory.Build.props'
            '.globalconfig'
            'module/foundation/abi/dotnet/Directory.Build.props'
            'module/foundation/abi/dotnet/Xmip.Abi/Operate/OperateAbi.cs'
            'module/core/operation/operate/dotnet/Xmip.Operate/RuntimeRules.cs'
            'module/core/operation/operate/dotnet/Xmip.Surface/RuntimeLibrary.cs'
            'target/debug/xmip_core_operate.dll'
        )

        foreach ($relative in $file) {
            [string] $path = Join-Path -Path $tree -ChildPath $relative
            $null = New-Item -ItemType Directory -Path (Split-Path -Path $path -Parent) -Force
            Set-Content -LiteralPath $path -Value $relative -NoNewline
        }

        return $tree
    }
}

Describe 'The key of the operator module build' {
    # Where cargo builds is CARGO_TARGET_DIR, else the workspace root's
    # target (Get-XmipEstateLayout, Build): each tree here is its own root.
    BeforeAll {
        $script:TargetBefore = $env:CARGO_TARGET_DIR
        $env:CARGO_TARGET_DIR = $null
    }

    AfterAll {
        $env:CARGO_TARGET_DIR = $script:TargetBefore
    }

    It 'is the same for an unchanged tree' {
        [string] $tree = New-OperatorTree -Name 'unchanged'

        InModuleScope Xmip -Parameters @{ Tree = $tree } {
            param([string] $Tree)

            [string] $first = Get-XmipOperatorModuleKey -Root $Tree
            $first | Should-MatchString '^[0-9A-F]{16}$'
            Get-XmipOperatorModuleKey -Root $Tree | Should-Be $first
        }
    }

    It 'changes when <Changed> changes' -ForEach @(
        @{ Changed = 'module/core/operation/powershell/src/Xmip.PowerShell/Commands.cs' }
        @{ Changed = 'Directory.Build.props' }
        @{ Changed = '.globalconfig' }
        @{ Changed = 'module/foundation/abi/dotnet/Directory.Build.props' }
        @{ Changed = 'module/foundation/abi/dotnet/Xmip.Abi/Operate/OperateAbi.cs' }
        @{ Changed = 'module/core/operation/operate/dotnet/Xmip.Operate/RuntimeRules.cs' }
        @{ Changed = 'module/core/operation/operate/dotnet/Xmip.Surface/RuntimeLibrary.cs' }
        @{ Changed = 'target/debug/xmip_core_operate.dll' }
    ) {
        [string] $tree = New-OperatorTree -Name "changed-$([guid]::NewGuid().ToString('n'))"

        InModuleScope Xmip -Parameters @{ Tree = $tree; Changed = $Changed } {
            param([string] $Tree, [string] $Changed)

            [string] $before = Get-XmipOperatorModuleKey -Root $Tree
            [string] $path = Join-Path -Path $Tree -ChildPath $Changed

            # The same length, a later write: an edit the size does not show.
            [System.IO.File]::SetLastWriteTimeUtc(
                $path, [System.IO.File]::GetLastWriteTimeUtc($path).AddSeconds(2))

            Get-XmipOperatorModuleKey -Root $Tree | Should-NotBe $before
        }
    }

    It 'changes when a source file is added' {
        [string] $tree = New-OperatorTree -Name 'added'

        InModuleScope Xmip -Parameters @{ Tree = $tree } {
            param([string] $Tree)

            [string] $before = Get-XmipOperatorModuleKey -Root $Tree
            [string] $added = 'module/core/operation/operate/dotnet/Xmip.Surface/New.cs'
            Set-Content -Value 'x' -LiteralPath (Join-Path -Path $Tree -ChildPath $added)

            Get-XmipOperatorModuleKey -Root $Tree | Should-NotBe $before
        }
    }

    It 'does not change when a build writes under bin/ or obj/' {
        [string] $tree = New-OperatorTree -Name 'built'

        InModuleScope Xmip -Parameters @{ Tree = $tree } {
            param([string] $Tree)

            [string] $before = Get-XmipOperatorModuleKey -Root $Tree
            [string] $project = Join-Path -Path $Tree -ChildPath (
                'module/core/operation/powershell/src/Xmip.PowerShell')
            [string] $binary = Join-Path -Path $project -ChildPath 'bin/Xmip.PowerShell.dll'
            Set-Content -Value 'rebuilt' -LiteralPath $binary
            [string] $assets = Join-Path -Path $project -ChildPath 'obj/project.assets.json'
            Set-Content -Value 'restored' -LiteralPath $assets

            Get-XmipOperatorModuleKey -Root $Tree | Should-Be $before
        }
    }
}

Describe 'Reusing a build of the operator module' {
    It 'reuses a directory holding the binary module and builds one without it' {
        InModuleScope Xmip -Parameters @{ Area = [string] $TestDrive } {
            param([string] $Area)

            [string] $built = Join-Path -Path $Area -ChildPath 'reuse/0123456789ABCDEF'
            Test-XmipOperatorModuleBuild -Directory $built | Should-BeFalse

            $null = New-Item -ItemType Directory -Path $built -Force
            Test-XmipOperatorModuleBuild -Directory $built | Should-BeFalse

            Set-Content -Value 'module' -LiteralPath (
                Join-Path -Path $built -ChildPath 'Xmip.PowerShell.dll')
            Test-XmipOperatorModuleBuild -Directory $built | Should-BeTrue
        }
    }

    It 'removes earlier builds no session holds, keeps a held one and one in progress' {
        InModuleScope Xmip -Parameters @{ Area = [string] $TestDrive } {
            param([string] $Area)

            [string] $operator = Join-Path -Path $Area -ChildPath 'operator'

            foreach ($name in @('KEEP', 'FREE', 'HELD', 'KEEP.build-1234abcd')) {
                [string] $directory = Join-Path -Path $operator -ChildPath $name
                $null = New-Item -ItemType Directory -Path $directory -Force
                Set-Content -Value $name -LiteralPath (
                    Join-Path -Path $directory -ChildPath 'Xmip.PowerShell.dll')
            }

            # A session that imported a build holds its binary module open.
            [string] $binary = Join-Path -Path $operator -ChildPath 'HELD/Xmip.PowerShell.dll'
            [System.IO.FileStream] $held = [System.IO.File]::Open($binary, 'Open', 'Read', 'Read')

            try {
                Remove-XmipOperatorModuleBuild -Keep (Join-Path -Path $operator -ChildPath 'KEEP')
            }
            finally {
                $held.Dispose()
            }

            [string[]] $left = @(
                Get-ChildItem -LiteralPath $operator -Directory |
                    ForEach-Object -MemberName Name |
                    Sort-Object
            )
            $left | Should-BeCollection @('HELD', 'KEEP', 'KEEP.build-1234abcd')
        }
    }
}

Describe 'The built operator module reads the snapshot under the estate root' {
    It 'climbs from where the build lies, not from the project bin' {
        [hashtable] $given = @{ Area = [string] $TestDrive; Estate = $script:Root }

        InModuleScope Xmip -Parameters $given {
            param([string] $Area, [string] $Estate)

            [string] $tree = Join-Path -Path $Area -ChildPath 'estate'
            [string] $build = Join-Path -Path $tree -ChildPath '.local-work/operator/KEY.build-1'
            $null = New-Item -ItemType Directory -Path $build -Force
            [string] $document = Join-Path -Path $build -ChildPath 'powershell.toml'
            [string] $shipped = Join-Path -Path $Estate -ChildPath (
                'module/core/operation/powershell/src/Xmip.PowerShell/powershell.toml')
            Copy-Item -LiteralPath $shipped -Destination $document

            # The snapshot's file is the shipped document's configuration, a
            # cluster's name in it: what is held is the climb to it.
            [string] $leaf = [System.IO.File]::ReadAllLines($shipped).Where(
                { $_ -match '^Snapshot\s*=' }, 'First')[0] -replace '^.*/|"\s*$', ''

            Set-XmipOperatorModuleRoot -Directory $build -Root $tree

            [string] $line = [System.IO.File]::ReadAllLines($document).Where(
                { $_ -match '^Snapshot\s*=' }, 'First')[0]
            $line | Should-Be "Snapshot = `"../../../.local-work/system-test/$leaf`""
        }
    }
}

Describe 'The types this module names' {
    It 'are found once the operator module is imported, in a session of its own' {
        # PowerShell finds a type only among the assemblies loaded, and the
        # import loaded Xmip.Surface on Windows alone, as it read the cmdlets:
        # on Linux [Xmip.Surface.ProgramAudit] was unknown and
        # Build-XmipService failed at its first audit (2026-11-20). A session
        # of its own, since this one may have loaded them already.
        [string] $module = Join-Path -Path $script:Root -ChildPath 'Xmip'
        [string[]] $named = @(
            Get-ChildItem -LiteralPath $module -File -Include '*.ps1', '*.psm1' -Recurse |
                Select-String -Pattern '\[(Xmip\.(?:Abi|Operate|Surface)\.[\w.]+)\]' -AllMatches |
                ForEach-Object -MemberName Matches |
                ForEach-Object { $_.Groups[1].Value } |
                Sort-Object -Unique)
        $named | Should-ContainCollection @('Xmip.Surface.ProgramAudit')

        [scriptblock] $asked = {
            param([string] $Manifest, [string[]] $Named)

            Import-Module -Name $Manifest
            & (Get-Module -Name 'Xmip') { Import-XmipOperatorModule }
            foreach ($type in $Named) {
                "$type found: $($null -ne ($type -as [type]))"
            }
        }
        [string] $manifest = Join-Path -Path $module -ChildPath 'Xmip.psd1'
        [string[]] $said = @(
            pwsh -NoProfile -NonInteractive -Command $asked -args $manifest, $named)

        [string[]] $expected = @($named | ForEach-Object { "$_ found: True" })
        @($said | Where-Object { $_ -match ' found: ' }) | Should-BeCollection $expected
    }
}

Describe 'The runtime library the operator module copies' {
    # Xmip.Operate copies it beside the operator module as it is built, and a
    # machine no landing had built it on gave the module none: every rule the
    # estate's tooling reads through Xmip.Surface failed, the estate's Pester
    # suite on Linux first among them (2026-11-20).
    BeforeAll {
        $script:TargetBefore = $env:CARGO_TARGET_DIR
    }

    AfterAll {
        $env:CARGO_TARGET_DIR = $script:TargetBefore
    }

    It 'is built where cargo builds, where it is not, and found there after' {
        [string] $tree = Join-Path -Path $TestDrive -ChildPath 'runtime'

        [pscustomobject] $answer = InModuleScope Xmip -Parameters @{ Tree = $tree } {
            param([string] $Tree)

            [List[object]] $script:XmipTestCrateBuild = [List[object]]::new()
            Mock -CommandName Invoke-XmipCrateBuild -MockWith {
                $script:XmipTestCrateBuild.Add([pscustomobject]@{
                        Folder   = $Folder
                        Target   = $TargetDirectory
                        Argument = $Argument -join ' '
                    })
                $library = Get-XmipPackageProgram | Where-Object -Property Kind -EQ -Value 'Library'
                [string] $debug = Join-Path -Path $TargetDirectory -ChildPath 'debug'
                $null = New-Item -ItemType Directory -Path $debug -Force
                Set-Content -LiteralPath (
                    Join-Path -Path $debug -ChildPath $library.File) -Value 'library'
            }

            $env:CARGO_TARGET_DIR = Join-Path -Path $Tree -ChildPath 'shared'
            [string] $first = Build-XmipRuntimeLibrary -Root $Tree
            [string] $again = Build-XmipRuntimeLibrary -Root $Tree
            $env:CARGO_TARGET_DIR = $null
            [string] $workspace = Build-XmipRuntimeLibrary -Root $Tree

            [pscustomobject]@{
                Said  = @($first, $again, $workspace)
                Built = $script:XmipTestCrateBuild.ToArray()
            }
            Remove-Variable -Name XmipTestCrateBuild -Scope Script
        }
        [string[]] $said = $answer.Said
        [object[]] $built = $answer.Built

        [string] $file = (InModuleScope Xmip {
                Get-XmipPackageProgram | Where-Object -Property Kind -EQ -Value 'Library'
            }).File
        [string] $shared = Join-Path -Path $tree -ChildPath 'shared'
        [string] $workspace = Join-Path -Path $tree -ChildPath 'target'
        $said | Should-BeCollection @(
            (Join-Path -Path $shared -ChildPath "debug/$file")
            (Join-Path -Path $shared -ChildPath "debug/$file")
            (Join-Path -Path $workspace -ChildPath "debug/$file")
        )
        @($built.Target) | Should-BeCollection @($shared, $workspace)
        @($built.Folder | Sort-Object -Unique) |
            Should-BeCollection @('module/core/operation/operate')
        @($built.Argument | Sort-Object -Unique) | Should-BeCollection @('build --lib')
    }

    It 'is built again with -Fresh where one is there, cargo deciding what changed' {
        # A test computer's copy kept the morning's library after a send changed
        # its sources, and 391 tests failed on it (open problem 208).
        [string] $tree = Join-Path -Path $TestDrive -ChildPath 'fresh'

        [string[]] $built = InModuleScope Xmip -Parameters @{ Tree = $tree } {
            param([string] $Tree)

            [List[string]] $script:XmipTestCrateBuild = [List[string]]::new()
            Mock -CommandName Invoke-XmipCrateBuild -MockWith {
                $script:XmipTestCrateBuild.Add($Argument -join ' ')
                $library = Get-XmipPackageProgram | Where-Object -Property Kind -EQ -Value 'Library'
                [string] $debug = Join-Path -Path $TargetDirectory -ChildPath 'debug'
                $null = New-Item -ItemType Directory -Path $debug -Force
                Set-Content -LiteralPath (
                    Join-Path -Path $debug -ChildPath $library.File) -Value 'library'
            }

            $env:CARGO_TARGET_DIR = Join-Path -Path $Tree -ChildPath 'shared'
            $null = Build-XmipRuntimeLibrary -Root $Tree
            $null = Build-XmipRuntimeLibrary -Root $Tree -Fresh
            $null = Build-XmipRuntimeLibrary -Root $Tree -Fresh
            $env:CARGO_TARGET_DIR = $null

            $script:XmipTestCrateBuild.ToArray()
            Remove-Variable -Name XmipTestCrateBuild -Scope Script
        }

        $built | Should-BeCollection @('build --lib', 'build --lib', 'build --lib')
    }

    It 'is built before the operator module, which copies it' {
        [string] $tree = Join-Path -Path $TestDrive -ChildPath 'order'

        [string[]] $order = InModuleScope Xmip -Parameters @{ Tree = $tree } {
            param([string] $Tree)

            [List[string]] $script:XmipTestOrder = [List[string]]::new()
            Mock -CommandName Build-XmipRuntimeLibrary -MockWith {
                $script:XmipTestOrder.Add('runtime')
                'runtime'
            }
            Mock -CommandName Invoke-XmipTool -MockWith {
                $script:XmipTestOrder.Add($Tool)
                [pscustomobject]@{ Passed = $false; Said = @() }
            }
            [string] $output = Join-Path -Path $Tree -ChildPath 'operator/0123456789ABCDEF'

            # Should-Throw answers with the error; the order alone is the answer here.
            $null = { Build-XmipOperatorModule -Root $Tree -Output $output } |
                Should-Throw -ExceptionMessage 'The operator module did not build*'

            $script:XmipTestOrder.ToArray()
            Remove-Variable -Name XmipTestOrder -Scope Script
        }

        $order | Should-BeCollection @('runtime', 'dotnet')
    }
}

Describe 'A clone''s first runtime library' {
    # On 2026-12-09 a Windows clone with none built it at full speed beside
    # other builds, the build ended with no word from the compiler, the audit
    # warned that it was not reached, and Start-XmipTest started its run anyway.
    BeforeAll {
        $script:TargetBefore = $env:CARGO_TARGET_DIR
        [string] $script:ShareBefore = $env:XMIP_TOOL_SHARE
    }

    AfterAll {
        $env:CARGO_TARGET_DIR = $script:TargetBefore
        $env:XMIP_TOOL_SHARE = $script:ShareBefore
    }

    It 'is built on Windows at Idle with at most four jobs, and otherwise as it was' {
        [string[]] $built = InModuleScope Xmip -Parameters @{ Tree = [string] $TestDrive } {
            param([string] $Tree)

            [List[string]] $script:XmipTestCrateBuild = [List[string]]::new()
            [bool] $script:XmipTestAtIdle = $false
            Mock -CommandName Invoke-XmipAtIdle -MockWith {
                $script:XmipTestAtIdle = $true
                try {
                    & $Script
                }
                finally {
                    $script:XmipTestAtIdle = $false
                }
            }
            Mock -CommandName Invoke-XmipCrateBuild -MockWith {
                [string] $idle = ($script:XmipTestAtIdle) ? 'Idle' : 'as it was'
                $script:XmipTestCrateBuild.Add("$idle, share '$env:XMIP_TOOL_SHARE'")
                $library = Get-XmipPackageProgram | Where-Object -Property Kind -EQ -Value 'Library'
                [string] $debug = Join-Path -Path $TargetDirectory -ChildPath 'debug'
                $null = New-Item -ItemType Directory -Path $debug -Force
                Set-Content -LiteralPath (
                    Join-Path -Path $debug -ChildPath $library.File) -Value 'library'
            }
            Mock -CommandName Get-XmipOperatingSystem -MockWith { 'windows' }
            # Assigning nothing removes the variable, set or not.
            $env:XMIP_TOOL_SHARE = $null

            $env:CARGO_TARGET_DIR = Join-Path -Path $Tree -ChildPath 'first'
            $null = Build-XmipRuntimeLibrary -Root $Tree
            $null = Build-XmipRuntimeLibrary -Root $Tree -Fresh
            $env:XMIP_TOOL_SHARE = '2'
            $env:CARGO_TARGET_DIR = Join-Path -Path $Tree -ChildPath 'smaller'
            $null = Build-XmipRuntimeLibrary -Root $Tree
            $env:XMIP_TOOL_SHARE | Should-Be '2' -Because 'the share told is given back'
            $env:XMIP_TOOL_SHARE = $null
            Mock -CommandName Get-XmipOperatingSystem -MockWith { 'linux' }
            $env:CARGO_TARGET_DIR = Join-Path -Path $Tree -ChildPath 'linux'
            $null = Build-XmipRuntimeLibrary -Root $Tree
            $env:XMIP_TOOL_SHARE | Should-BeNull -Because 'none was told'

            $script:XmipTestCrateBuild.ToArray()
            Remove-Variable -Name XmipTestCrateBuild, XmipTestAtIdle -Scope Script
        }

        $built | Should-BeCollection @(
            "Idle, share '4'", "as it was, share ''", "Idle, share '2'", "as it was, share ''")
    }

    It 'is built by Start-XmipTest before anything is recorded, and nothing under -WhatIf' {
        [string[]] $order = InModuleScope Xmip {
            [List[string]] $script:XmipTestOrder = [List[string]]::new()
            Mock -CommandName Build-XmipRuntimeLibrary -MockWith {
                $script:XmipTestOrder.Add('library')
                'library'
            }
            Mock -CommandName Write-XmipAudit -MockWith {
                $script:XmipTestOrder.Add("audit $Phase")
            }
            Mock -CommandName Assert-XmipModuleCurrent
            Mock -CommandName Resolve-XmipTestSuite -MockWith { @() }

            $null = Start-XmipTest -Suite Xmip.Test.Estate
            $null = Start-XmipTest -Suite Xmip.Test.Estate -WhatIf

            $script:XmipTestOrder.ToArray()
            Remove-Variable -Name XmipTestOrder -Scope Script
        }

        # The second start's Begin is under -WhatIf, which builds nothing.
        $order | Should-BeCollection @('library', 'audit Begin', 'audit Begin')
    }

    It 'is not built here for a run on a test computer, which builds its own and records it' {
        # 2026-12-09: a start on a Linux test computer, from a Windows clone
        # with no runtime library, built it here at Idle for 148 minutes, for
        # an audit record alone; the run there builds its own from the copy
        # sent (Install-XmipTestComputerLibrary).
        [object[]] $said = InModuleScope Xmip {
            [List[string]] $script:XmipTestOrder = [List[string]]::new()
            Mock -CommandName Build-XmipRuntimeLibrary -MockWith {
                $script:XmipTestOrder.Add('library')
                'library'
            }
            Mock -CommandName Import-XmipOperatorModule -MockWith {
                $script:XmipTestOrder.Add('operator module')
            }
            Mock -CommandName Test-XmipOperatorModuleAtHand -MockWith { $false }
            Mock -CommandName Assert-XmipModuleCurrent
            Mock -CommandName Resolve-XmipTestSuite -MockWith { @() }

            # The warnings, merged into what this block returns. The name is
            # no computer's.
            [string] $computer = 'linux-test'
            [object[]] $warning = @(
                Start-XmipTest -Suite Xmip.Test.Estate -ComputerName $computer 3>&1)
            $script:XmipTestOrder.ToArray()
            $warning
            Remove-Variable -Name XmipTestOrder -Scope Script
        }

        [string[]] $warned = @(
            $said |
                Where-Object { $_ -is [System.Management.Automation.WarningRecord] } |
                ForEach-Object -Process { $_.Message }
        )
        [string[]] $done = @($said | Where-Object { $_ -is [string] })

        $done | Should-BeCollection -Count 0 -Because 'nothing is built or loaded here'
        $warned.Count | Should-Be 1
        $warned[0] | Should-MatchString "^'Start-XmipTest' is not recorded on this computer"
    }

    It 'records a run on a test computer here where the audit is already built' {
        [string[]] $warned = InModuleScope Xmip {
            Mock -CommandName Build-XmipRuntimeLibrary -MockWith { 'library' }
            Mock -CommandName Test-XmipOperatorModuleAtHand -MockWith { $true }
            # Reached is all this asks: the record itself is the operator module's.
            Mock -CommandName Import-XmipOperatorModule -MockWith {
                throw [System.InvalidOperationException]::new('reached')
            }

            @(Write-XmipAudit -Action 'Start-XmipTest' -Phase Begin -Built 3>&1) |
                ForEach-Object -Process { $_.Message }
            Should-NotInvoke -CommandName Build-XmipRuntimeLibrary
        }

        $warned.Count | Should-Be 1
        $warned[0] | Should-MatchString ': reached$'
    }

    It 'refuses the start in the compiler''s words where it does not build' {
        [string] $words = 'xmip-core-operate: error[E0425]: cannot find value `x` at src/lib.rs:3:5'

        InModuleScope Xmip -Parameters @{ Words = $words } {
            param([string] $Words)

            [string] $script:Words = $Words
            Mock -CommandName Build-XmipRuntimeLibrary -MockWith {
                throw [System.InvalidOperationException]::new(
                    "FAILED: cargo build --lib, in X. $script:Words")
            }
            Mock -CommandName Write-XmipAudit
            Mock -CommandName Assert-XmipModuleCurrent
            Mock -CommandName Resolve-XmipTestSuite -MockWith { @() }

            $said = Start-XmipTest -Suite Xmip.Test.Estate -ErrorVariable refused 2>$null
            $said | Should-BeNull
            [string[]] $told = @(
                $refused |
                    ForEach-Object { "$_" } |
                    Where-Object { $_.StartsWith('REFUSED. ') }
            )
            $told.Count | Should-Be 1
            $told[0].EndsWith($Words) | Should-BeTrue -Because $told[0]
            Should-Invoke -CommandName Write-XmipAudit -Times 0 -Exactly -Because (
                'the audit reads through it')
            Should-Invoke -CommandName Resolve-XmipTestSuite -Times 0 -Exactly -Because (
                'nothing starts')
        }
    }
}
