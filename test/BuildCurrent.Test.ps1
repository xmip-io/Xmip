#requires -PSEdition Core

<#
    Build once, start many (Test-XmipBuildCurrent). The web operations tool
    and the Desktop operations app built on every start, and a build with
    nothing to do cost the owner's demo start 14 to 108 seconds (2026-12-05).
    A successful build leaves a stamp dated when it started, naming its
    program and listing its inputs; a start builds only when an input is
    newer, or the inputs are not the ones listed: a file of the project or
    of a project it references, bin and obj aside, a build settings file
    above them, or the runtime library the program ships, which cargo
    builds elsewhere. These hold the check, the stamp, and both starts
    building nothing when current and building when not, a change to the
    Rust alone included (the estate code review of 2026-12-06).
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    <#
        .SYNOPSIS
        A file with its contents, written at a time of the test's choosing.

        .PARAMETER Path
        The file.

        .PARAMETER Value
        Its contents.

        .PARAMETER At
        Its last write time, in UTC.
    #>
    function Set-XmipTestFile {
        [CmdletBinding()]
        [OutputType([void])]
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'Test fixture: writes only into the test drive')]
        param(
            [Parameter(Mandatory)]
            [string] $Path,

            [Parameter(Mandatory)]
            [AllowEmptyString()]
            [string] $Value,

            [Parameter(Mandatory)]
            [datetime] $At
        )

        $null = New-Item -ItemType Directory -Path (Split-Path -Path $Path -Parent) -Force
        Set-Content -LiteralPath $Path -Value $Value
        [System.IO.File]::SetLastWriteTimeUtc($Path, $At)
    }

    <#
        .SYNOPSIS
        The stamp a build of App under Root leaves now, naming Program and
        listing its inputs, Library among them where it is given.

        .PARAMETER App
        The project built.

        .PARAMETER Root
        The estate root its inputs are read under.

        .PARAMETER Program
        The program the stamp names.

        .PARAMETER Library
        The runtime libraries it ships.
    #>
    function Set-XmipTestStamp {
        [CmdletBinding()]
        [OutputType([void])]
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'Test fixture: writes only into the test drive')]
        param(
            [Parameter(Mandatory)]
            [string] $App,

            [Parameter(Mandatory)]
            [string] $Root,

            [Parameter(Mandatory)]
            [string] $Program,

            [Parameter()]
            [AllowEmptyCollection()]
            [string[]] $Library = @()
        )

        [hashtable] $given = @{ App = $App; Root = $Root; Program = $Program; Library = $Library }

        InModuleScope Xmip -Parameters $given {
            param($App, $Root, $Program, $Library)

            [string[]] $inputs = @(Get-XmipBuildInput -Project $App -Root $Root -Shipped $Library)
            [string] $listing = Get-XmipBuildListing -File $inputs
            [hashtable] $stamp = @{ Project = $App; Program = $Program; Listing = $listing }
            Set-XmipBuildStamp @stamp -Started ([datetime]::UtcNow) -Confirm:$false
        }
    }

    <#
        .SYNOPSIS
        Two projects under a fresh root, the app referencing the library, all
        written an hour ago, a runtime library beside them as cargo leaves
        one, and the app's stamp written now naming its program: a build
        that is current.

        .PARAMETER Name
        The fresh root's folder under the test drive.
    #>
    function New-XmipTestProjectPair {
        [CmdletBinding()]
        [OutputType([hashtable])]
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'Test fixture: writes only into the test drive')]
        param(
            [Parameter(Mandatory)]
            [string] $Name
        )

        [string] $root = Join-Path -Path $TestDrive -ChildPath $Name
        [datetime] $before = [datetime]::UtcNow.AddHours(-1)
        [string] $app = Join-Path -Path $root -ChildPath 'src/App'
        [string] $library = Join-Path -Path $root -ChildPath 'src/Library'
        [string] $reference = '<ProjectReference Include="..\Library\Library.csproj" />'
        [string] $csproj = "<Project><ItemGroup>$reference</ItemGroup></Project>"

        [string] $empty = '<Project />'
        Set-XmipTestFile -Path (
            Join-Path -Path $app -ChildPath 'App.csproj') -Value $csproj -At $before
        Set-XmipTestFile -Path (
            Join-Path -Path $app -ChildPath 'Program.cs') -Value 'class P {}' -At $before
        Set-XmipTestFile -Path (
            Join-Path -Path $library -ChildPath 'Library.csproj') -Value $empty -At $before
        Set-XmipTestFile -Path (
            Join-Path -Path $library -ChildPath 'Part.cs') -Value 'class Q {}' -At $before
        Set-XmipTestFile -Path (
            Join-Path -Path $root -ChildPath 'Directory.Build.props') -Value $empty -At $before

        [string] $native = Join-Path -Path $root -ChildPath 'target/debug/xmip_core_operate.dll'
        Set-XmipTestFile -Path $native -Value 'old' -At $before
        [string] $program = Join-Path -Path $app -ChildPath 'bin/app.exe'
        Set-XmipTestFile -Path $program -Value '' -At $before
        Set-XmipTestStamp -App $app -Root $root -Program $program -Library @($native)

        return @{
            Root    = $root
            App     = $app
            Library = $library
            Program = $program
            Stamp   = Join-Path -Path $app -ChildPath 'obj/xmip.program'
            Native  = $native
        }
    }
}

Describe 'A build is current while nothing it is built from changed since its stamp' {
    It 'is current when every input is older and the inputs are the ones listed' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'current') {
            param($Root, $App, $Stamp, $Native)

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root -Shipped $Native |
                Should-BeTrue
        }
    }

    It 'is not current when a file of the project is newer, and names it' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'own') {
            param($Root, $App, $Stamp, $Native)

            [string] $changed = Join-Path -Path $App -ChildPath 'Program.cs'
            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            Set-Content -LiteralPath $changed -Value 'class P { }'

            [hashtable] $asked = @{ Project = $App; Output = $Stamp; Root = $Root }
            $said = Test-XmipBuildCurrent @asked -Shipped $Native -Verbose 4>&1
            @($said | Where-Object { $_ -is [bool] }) | Should-BeCollection @($false)
            "$($said | Where-Object { $_ -isnot [bool] })" | Should-BeLikeString '*Program.cs*'
        }
    }

    It 'is not current when a referenced project''s file is newer' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'referenced') {
            param($Root, $App, $Library, $Stamp, $Native)

            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            Set-Content -LiteralPath (
                Join-Path -Path $Library -ChildPath 'Part.cs') -Value 'class Q { int x; }'

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root -Shipped $Native |
                Should-BeFalse
            Get-XmipProjectClosure -Project (Join-Path -Path $App -ChildPath 'App.csproj') |
                Should-ContainCollection @([System.IO.Path]::GetFullPath($Library))
        }
    }

    It 'is not current when a build settings file above the projects is newer' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'settings') {
            param($Root, $App, $Stamp, $Native)

            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            Set-Content -LiteralPath (
                Join-Path -Path $Root -ChildPath 'Directory.Build.props') -Value '<Project/>'

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root -Shipped $Native |
                Should-BeFalse
        }
    }

    It 'is not current when the runtime library it ships is newer, its Rust alone changed' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'native') {
            param($Root, $App, $Stamp, $Native)

            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            Set-Content -LiteralPath $Native -Value 'new'

            [hashtable] $asked = @{ Project = $App; Output = $Stamp; Root = $Root }
            $said = Test-XmipBuildCurrent @asked -Shipped $Native -Verbose 4>&1
            @($said | Where-Object { $_ -is [bool] }) | Should-BeCollection @($false)
            "$($said | Where-Object { $_ -isnot [bool] })" |
                Should-BeLikeString '*xmip_core_operate*'
        }
    }

    It 'is not current when a source file was removed, which leaves nothing newer' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'removed') {
            param($Root, $App, $Library, $Stamp, $Native)

            Remove-Item -LiteralPath (Join-Path -Path $Library -ChildPath 'Part.cs')

            [hashtable] $asked = @{ Project = $App; Output = $Stamp; Root = $Root }
            $said = Test-XmipBuildCurrent @asked -Shipped $Native -Verbose 4>&1
            @($said | Where-Object { $_ -is [bool] }) | Should-BeCollection @($false)
            "$($said | Where-Object { $_ -isnot [bool] })" |
                Should-BeLikeString '*removed or added*'
        }
    }

    It 'is not current when a file was added with an older time, as a copy keeps one' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'added') {
            param($Root, $App, $Library, $Stamp, $Native)

            [string] $copied = Join-Path -Path $Library -ChildPath 'Copied.cs'
            Set-Content -LiteralPath $copied -Value 'class R {}'
            [System.IO.File]::SetLastWriteTimeUtc($copied, [datetime]::UtcNow.AddDays(-1))

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root -Shipped $Native |
                Should-BeFalse
        }
    }

    It 'passes over bin and obj, which the build writes' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'output') {
            param($Root, $App, $Library, $Stamp, $Native)

            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            $null = New-Item -ItemType Directory -Path (
                Join-Path -Path $Library -ChildPath 'bin') -Force
            $null = New-Item -ItemType Directory -Path (
                Join-Path -Path $App -ChildPath 'obj/Debug') -Force
            Set-Content -LiteralPath (
                Join-Path -Path $Library -ChildPath 'bin/Library.dll') -Value ''
            Set-Content -LiteralPath (
                Join-Path -Path $App -ChildPath 'obj/Debug/App.assets.cache') -Value ''

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root -Shipped $Native |
                Should-BeTrue
        }
    }

    It 'is not current where the stamp is not there, or lists nothing' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'missing') {
            param($Root, $App, $Program, $Stamp, $Native)

            Set-Content -LiteralPath $Stamp -Value $Program -NoNewline
            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root -Shipped $Native |
                Should-BeFalse

            Remove-Item -LiteralPath $Stamp

            Test-XmipBuildCurrent -Project $App -Output $Stamp -Root $Root | Should-BeFalse
            Get-XmipCurrentBuild -Project $App -Root $Root | Should-BeEmptyString
        }
    }
}

Describe 'The stamp names the program and lists its inputs, dated when its build started' {
    It 'gives the program back while current, and nothing once it is gone' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'stamp') {
            param($Root, $App, $Program, $Stamp, $Native)

            [datetime] $started = [datetime]::UtcNow.AddMinutes(-1)
            [string] $listing = Get-XmipBuildListing -File @(
                Get-XmipBuildInput -Project $App -Root $Root -Shipped $Native)
            [hashtable] $stamped = @{ Project = $App; Program = $Program; Listing = $listing }
            Set-XmipBuildStamp @stamped -Started $started -Confirm:$false

            [System.IO.File]::ReadAllText($Stamp) | Should-Be "$Program`n$listing"
            [System.IO.File]::GetLastWriteTimeUtc($Stamp) | Should-Be $started
            Get-XmipCurrentBuild -Project $App -Root $Root -Shipped $Native | Should-Be $Program

            Remove-Item -LiteralPath $Program
            Get-XmipCurrentBuild -Project $App -Root $Root -Shipped $Native | Should-BeEmptyString
        }
    }
}

Describe 'A start builds only when something changed' {
    It 'starts the Desktop app''s last build unbuilt, and builds when it is not current' {
        InModuleScope Xmip -Parameters (New-XmipTestProjectPair -Name 'desktop') {
            param($Root, $App, $Program, $Stamp, $Native)

            Mock -CommandName Build-XmipRuntimeLibrary -MockWith { $Native }
            Mock -CommandName Invoke-XmipTool -MockWith {
                throw [System.InvalidOperationException]::new('built')
            }
            Build-XmipOperationDesktop -Project $App -Root $Root | Should-Be $Program
            Should-Invoke -CommandName Invoke-XmipTool -Times 0 -Exactly
            Should-Invoke -CommandName Build-XmipRuntimeLibrary -ParameterFilter {
                $Fresh
            } -Times 1 -Exactly

            Set-Content -LiteralPath $Native -Value 'new'
            [System.IO.File]::SetLastWriteTimeUtc($Stamp, [datetime]::UtcNow.AddMinutes(-5))
            { Build-XmipOperationDesktop -Project $App -Root $Root } |
                Should-Throw -ExceptionMessage '*built*'
        }
    }

    It 'starts the web host''s last build unbuilt, and builds when it is not current' {
        [string] $estate = Join-Path -Path $TestDrive -ChildPath 'web'
        [string] $relative = 'module/core/operation/gui/src/Xmip.Gui.Web'
        [string] $project = Join-Path -Path $estate -ChildPath $relative
        [datetime] $before = [datetime]::UtcNow.AddHours(-1)
        [string] $program = Join-Path -Path $project -ChildPath 'bin/xmip-gui-web.exe'
        [string] $native = Join-Path -Path $estate -ChildPath 'target/debug/xmip_core_operate.dll'
        [string] $csproj = Join-Path -Path $project -ChildPath 'Xmip.Gui.Web.csproj'
        Set-XmipTestFile -Path $csproj -Value '<Project />' -At $before
        Set-XmipTestFile -Path $program -Value '' -At $before
        Set-XmipTestFile -Path $native -Value 'old' -At $before
        Set-XmipTestStamp -App $project -Root $estate -Program $program -Library @($native)
        [hashtable] $given = @{
            Estate  = $estate
            Project = $project
            Program = $program
            Native  = $native
        }

        InModuleScope Xmip -Parameters $given {
            param($Estate, $Project, $Program, $Native)

            Mock -CommandName Build-XmipRuntimeLibrary -MockWith { $Native }
            Mock -CommandName Invoke-XmipTool -MockWith {
                [pscustomobject]@{ Passed = $true; Said = @() }
            }
            Build-XmipOperationWeb -Root $Estate -Program $Program
            Should-Invoke -CommandName Invoke-XmipTool -Times 0 -Exactly

            # The Rust alone changed: cargo built the library again, and the
            # host is built so that its bin copies it.
            Set-Content -LiteralPath $Native -Value 'new'
            [string] $stamp = Join-Path -Path $Project -ChildPath 'obj/xmip.program'
            [System.IO.File]::SetLastWriteTimeUtc($stamp, [datetime]::UtcNow.AddMinutes(-5))
            Build-XmipOperationWeb -Root $Estate -Program $Program
            Should-Invoke -CommandName Invoke-XmipTool -Times 1 -Exactly
            Get-XmipCurrentBuild -Project $Project -Root $Estate -Shipped $Native |
                Should-Be $Program
        }
    }
}
