#requires -PSEdition Core
#requires -Version 7.7.0

<#
    Build once, start many (Test-XmipBuildCurrent). The web operations tool
    and the Desktop operations app built on every start, and a build with
    nothing to do cost the owner's demo start 14 to 108 seconds (2026-12-05).
    A successful build leaves a stamp dated when it started; a start builds
    only when an input is newer: a file of the project or of a project it
    references, bin and obj aside, or a build settings file above them.
    These hold the check, the stamp, and both starts building nothing when
    current and building when not.
#>

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')

    <#
        .SYNOPSIS
        A file with its contents, written at a time of the test's choosing.
    #>
    function Set-XmipTestFile {
        param([string] $Path, [string] $Value, [datetime] $At)

        $null = New-Item -ItemType Directory -Path (Split-Path -Path $Path -Parent) -Force
        Set-Content -LiteralPath $Path -Value $Value
        [System.IO.File]::SetLastWriteTimeUtc($Path, $At)
    }

    <#
        .SYNOPSIS
        Two projects under a fresh root, the app referencing the library, all
        written an hour ago, and the app's stamp written now naming its
        program: a build that is current.
    #>
    function New-XmipTestProjectPair {
        param([string] $Name)

        [string] $root = Join-Path -Path $TestDrive -ChildPath $Name
        [datetime] $before = [datetime]::UtcNow.AddHours(-1)
        [string] $app = Join-Path -Path $root -ChildPath 'src/App'
        [string] $library = Join-Path -Path $root -ChildPath 'src/Library'
        [string] $reference = '<ProjectReference Include="..\Library\Library.csproj" />'
        [string] $csproj = "<Project><ItemGroup>$reference</ItemGroup></Project>"

        [string] $empty = '<Project />'
        Set-XmipTestFile -Path (Join-Path $app 'App.csproj') -Value $csproj -At $before
        Set-XmipTestFile -Path (Join-Path $app 'Program.cs') -Value 'class P {}' -At $before
        Set-XmipTestFile -Path (Join-Path $library 'Library.csproj') -Value $empty -At $before
        Set-XmipTestFile -Path (Join-Path $library 'Part.cs') -Value 'class Q {}' -At $before
        Set-XmipTestFile -Path (Join-Path $root 'Directory.Build.props') -Value $empty -At $before

        [string] $program = Join-Path -Path $app -ChildPath 'bin/app.exe'
        Set-XmipTestFile -Path $program -Value '' -At $before
        [string] $stamp = Join-Path -Path $app -ChildPath 'obj/xmip.program'
        Set-XmipTestFile -Path $stamp -Value $program -At ([datetime]::UtcNow)

        return @{
            Root = $root; App = $app; Library = $library; Program = $program; Stamp = $stamp
        }
    }
}

Describe 'A build is current while nothing it is built from is newer than its stamp' {
    It 'is current when every input is older' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'current') {
            param($Root, $App, $Library, $Program, $Stamp)

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root | Should -BeTrue
        }
    }

    It 'is not current when a file of the project is newer, and names it' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'own') {
            param($Root, $App, $Library, $Program, $Stamp)

            [string] $changed = Join-Path -Path $App -ChildPath 'Pages/Index.razor'
            Set-Content -LiteralPath $Stamp -Value $Program
            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            $null = New-Item -ItemType Directory -Path (Split-Path $changed) -Force
            Set-Content -LiteralPath $changed -Value 'new'

            $said = Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root -Verbose 4>&1
            @($said | Where-Object { $_ -is [bool] }) | Should -Be @($false)
            "$($said | Where-Object { $_ -isnot [bool] })" | Should -BeLike '*Index.razor*'
        }
    }

    It 'is not current when a referenced project''s file is newer' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'referenced') {
            param($Root, $App, $Library, $Program, $Stamp)

            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            Set-Content -LiteralPath (Join-Path $Library 'Part.cs') -Value 'class Q { int x; }'

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root | Should -BeFalse
            Get-XmipProjectClosure -Project (Join-Path $App 'App.csproj') |
                Should -Contain ([System.IO.Path]::GetFullPath($Library))
        }
    }

    It 'is not current when a build settings file above the projects is newer' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'settings') {
            param($Root, $App, $Library, $Program, $Stamp)

            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            Set-Content -LiteralPath (Join-Path $Root 'Directory.Build.props') -Value '<Project/>'

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root | Should -BeFalse
        }
    }

    It 'passes over bin and obj, which the build writes' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'output') {
            param($Root, $App, $Library, $Program, $Stamp)

            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            $null = New-Item -ItemType Directory -Path (Join-Path $Library 'bin') -Force
            $null = New-Item -ItemType Directory -Path (Join-Path $App 'obj/Debug') -Force
            Set-Content -LiteralPath (Join-Path $Library 'bin/Library.dll') -Value ''
            Set-Content -LiteralPath (Join-Path $App 'obj/Debug/App.assets.cache') -Value ''

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root | Should -BeTrue
        }
    }

    It 'is not current where the stamp is not there' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'missing') {
            param($Root, $App, $Library, $Program, $Stamp)

            Remove-Item -LiteralPath $Stamp

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root | Should -BeFalse
            Get-XmipCurrentBuild -Project $App | Should -Be ''
        }
    }
}

Describe 'The stamp names the program, dated when its build started' {
    It 'gives the program back while current, and nothing once it is gone' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'stamp') {
            param($Root, $App, $Library, $Program, $Stamp)

            [datetime] $started = [datetime]::UtcNow.AddMinutes(-1)
            Set-XmipBuildStamp -Project $App -Program $Program -Started $started -Confirm:$false

            Get-Content -LiteralPath $Stamp -Raw | Should -Be $Program
            [System.IO.File]::GetLastWriteTimeUtc($Stamp) | Should -Be $started
            Get-XmipCurrentBuild -Project $App | Should -Be $Program

            Remove-Item -LiteralPath $Program
            Get-XmipCurrentBuild -Project $App | Should -Be ''
        }
    }
}

Describe 'A start builds only when something changed' {
    It 'starts the Desktop app''s last build unbuilt, and builds when it is not current' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'desktop') {
            param($Root, $App, $Library, $Program, $Stamp)

            Mock Invoke-XmipTool { throw 'built' }
            Build-XmipOperationDesktop -Project $App | Should -Be $Program
            Should -Invoke Invoke-XmipTool -Times 0 -Exactly

            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            Set-Content -LiteralPath (Join-Path $App 'Program.cs') -Value 'class P { }'
            { Build-XmipOperationDesktop -Project $App } | Should -Throw '*built*'
        }
    }

    It 'starts the web host''s last build unbuilt, and builds when it is not current' {
        [string] $estate = Join-Path -Path $TestDrive -ChildPath 'web'
        [string] $relative = 'module/core/operation/gui/src/Xmip.Gui.Web'
        [string] $project = Join-Path -Path $estate -ChildPath $relative
        [datetime] $before = [datetime]::UtcNow.AddHours(-1)
        [string] $program = Join-Path -Path $project -ChildPath 'bin/xmip-gui-web.exe'
        [string] $csproj = Join-Path -Path $project -ChildPath 'Xmip.Gui.Web.csproj'
        [string] $stamp = Join-Path -Path $project -ChildPath 'obj/xmip.program'
        Set-XmipTestFile -Path $csproj -Value '<Project />' -At $before
        Set-XmipTestFile -Path $program -Value '' -At $before
        Set-XmipTestFile -Path $stamp -Value $program -At ([datetime]::UtcNow)
        [hashtable] $given = @{ Estate = $estate; Project = $project; Program = $program }

        InModuleScope Xmip -Parameters $given {
            param($Estate, $Project, $Program)

            Mock Invoke-XmipTool { [pscustomobject]@{ Passed = $true; Said = @() } }
            Build-XmipOperationWeb -Root $Estate -Program $Program
            Should -Invoke Invoke-XmipTool -Times 0 -Exactly

            Set-Content -LiteralPath (Join-Path $Project 'App.razor') -Value 'new'
            [System.IO.File]::SetLastWriteTimeUtc(
                (Join-Path $Project 'obj/xmip.program'), [datetime]::UtcNow.AddMinutes(-5))
            Build-XmipOperationWeb -Root $Estate -Program $Program
            Should -Invoke Invoke-XmipTool -Times 1 -Exactly
            Get-XmipCurrentBuild -Project $Project | Should -Be $Program
        }
    }
}
