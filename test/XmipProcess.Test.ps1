# Every System Process Xmip owns is named xmip or xmip-<what> and declares its name,
# its location and its purpose (ADR-0053). Get-XmipProcess lists them with what
# they said; this holds the rules the listing rests on: where the
# declarations are, that a killed process's declaration does not outlive it,
# and that every program Xmip starts says what it is (amendment 2026-12-06).

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    # The cluster and node names are the test cluster's (ADR-0056, amendment
    # 2026-10-03).
    $script:Cluster = Get-XmipTestCluster
    $script:Named = @{ Name = $script:Cluster.Name; Node = $script:Cluster.Nodes[0] }
}

Describe 'Where a System Process declares itself' {
    It 'is the directory the node names, and this module keeps no rule for it' {
        # The rule is xmip-core-runtime's (declared.rs), tested there; the
        # listing reads where it says (xmip_operate.h section 13). Until 2026-09-27 this
        # module kept the rule again, and read the files with a reader of its own.
        InModuleScope Xmip {
            Get-Command -Name 'Get-XmipProcessDirectory' -ErrorAction Ignore |
                Should-BeNull

            Import-XmipOperatorModule
            [string] $named = [Environment]::GetEnvironmentVariable('XMIP_PROCESS_DIRECTORY')
            [string] $expected = if ([string]::IsNullOrEmpty($named)) {
                Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath 'xmip', 'process'
            }
            else {
                $named
            }

            # The same directory, however each side spells the temporary one.
            [string] $read = [Xmip.Surface.ProcessDeclaration]::Standing($null).Directory
            [string] $marker = "marker-$([System.Guid]::NewGuid().ToString('n'))"
            $null = New-Item -ItemType Directory -Path $expected -Force
            $null = New-Item -ItemType File -Path (Join-Path -Path $expected -ChildPath $marker)

            try {
                Test-Path -LiteralPath (Join-Path -Path $read -ChildPath $marker) |
                    Should-BeTrue -Because $read
            }
            finally {
                Remove-Item -LiteralPath (Join-Path -Path $expected -ChildPath $marker) -Force
            }
        }
    }
}

Describe 'What a killed process left behind' {
    It 'is dropped, because a process that is gone declares nothing' {
        [hashtable] $given = @{
            Area = $TestDrive; Location = "$($script:Cluster.Scope)/node/$($script:Named.Node)"
        }

        InModuleScope Xmip -Parameters $given {
            param($Area, $Location)

            # No process has this id: the highest a pid can be on Windows is
            # far below it, and Linux stops at four million by default.
            [string] $stale =
            Join-Path -Path $Area -ChildPath 'xmip-system-test-node-2000000000.toml'
            Set-Content -LiteralPath $stale -Encoding utf8 -Value @(
                'name = "xmip-system-test-node"'
                "location = `"$Location`""
                'purpose = "test"'
                'pid = 2000000000'
            )

            $declared = Read-XmipProcessDeclaration -Path $Area

            $declared.Count | Should-Be 0
            Test-Path -LiteralPath $stale | Should-BeFalse
        }
    }

    It 'is not a declaration when the pid belongs to something that is not Xmip''s' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            # This shell is alive and is not named xmip or xmip-*: a recycled pid
            # must not lend a dead declaration to a stranger.
            [string] $borrowed = Join-Path -Path $Area -ChildPath "xmip-$PID.toml"
            Set-Content -LiteralPath $borrowed -Encoding utf8 -Value @(
                'name = "xmip"'
                'location = "xmip:///"'
                'purpose = "runtime"'
                "pid = $PID"
            )

            (Read-XmipProcessDeclaration -Path $Area).Count | Should-Be 0
            Test-Path -LiteralPath $borrowed | Should-BeFalse
        }
    }

    It 'answers nothing, and does not fail, where no process ever declared' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            [string] $nowhere = Join-Path -Path $Area -ChildPath 'none'
            (Read-XmipProcessDeclaration -Path $nowhere).Count | Should-Be 0
        }
    }

    It 'is taken away by the runtime, and this module removes no declaration itself' {
        # Until 2026-11-13 the listing deleted a gone process's file with
        # Remove-Item (xmip_operate.h section 13, xmip_process_undeclare_v1).
        InModuleScope Xmip {
            [string] $listing = (Get-Command -Name 'Read-XmipProcessDeclaration').Definition

            $listing | Should-MatchString 'ProcessDeclaration\]::TryUndeclare\('
            $listing | Should-NotMatchString 'Remove-Item|IO\.File\]::Delete'
        }
    }
}

Describe 'What a System Tests process is called' {
    <#
        ADR-0053, amendment 2026-09-20. The owner, reading eleven rows of
        Get-Process with two clusters up: "these process names do not tell an
        operator or developer much. Cluster, Node and test suite shall be
        incorporated in the process name."
    #>
    It 'carries its suite, its cluster and what it is' {
        InModuleScope Xmip -Parameters $script:Named {
            param($Name, $Node)

            Get-XmipSystemTestImageName -Cluster $Name -What 'roll' |
                Should-Be "xmip-system-test-$Name-roll"
            Get-XmipSystemTestImageName -Cluster $Name -What 'cluster' |
                Should-Be "xmip-system-test-$Name-cluster"
            Get-XmipSystemTestImageName -Cluster $Name -What "node-$Node" |
                Should-Be "xmip-system-test-$Name-node-$Node"

            # Clause 1 is untouched: the owner's one line still finds them.
            foreach ($what in 'roll', 'cluster', "node-$Node") {
                Get-XmipSystemTestImageName -Cluster $Name -What $what |
                    Should-BeLikeString 'xmip-*'
            }
        }
    }

    It 'lets a node be called roll or cluster, and is still unambiguous' {
        # The owner, 2026-09-20: "A node is a node and can have one or more
        # roles, roll is something different." The marker carries the kind, so
        # no name has to be reserved for the shape's convenience.
        InModuleScope Xmip -Parameters @{ Name = $script:Named.Name } {
            param($Name)

            [string] $prefix = "xmip-system-test-$Name"
            Get-XmipSystemTestImageName -Cluster $Name -What 'node-roll' |
                Should-Be "$prefix-node-roll"
            Get-XmipSystemTestImageName -Cluster $Name -What 'node-roll' |
                Should-NotBe (Get-XmipSystemTestImageName -Cluster $Name -What 'roll')

            Get-XmipSystemTestImageKind -Name "$prefix-node-roll" | Should-Be 'Node'
            Get-XmipSystemTestImageKind -Name "$prefix-node-cluster" | Should-Be 'Node'
            Get-XmipSystemTestImageKind -Name "$prefix-roll" | Should-Be 'Roll'
            Get-XmipSystemTestImageKind -Name "$prefix-cluster" | Should-Be 'Cluster'

            # A far end outside the cluster carries a marker of its own, and
            # the first marker is the kind: a node called external-roll is a
            # node, a far end called node-roll a far end (ADR-0028, amendment
            # 2026-11-22).
            Get-XmipSystemTestImageKind -Name "$prefix-node-external-roll" | Should-Be 'Node'
            Get-XmipSystemTestImageKind -Name "$prefix-external-node-roll" |
                Should-Be 'External'
            Get-XmipSystemTestImageKind -Name "$prefix-external-roll" | Should-Be 'External'
        }
    }

    It 'says which of the four it is, named for a cluster or not' {
        InModuleScope Xmip -Parameters $script:Named {
            param($Name, $Node)

            # A node called node is a node too.
            [string] $prefix = "xmip-system-test-$Name"
            [hashtable] $expected = @{
                "$prefix-roll"              = 'Roll'
                "$prefix-cluster"           = 'Cluster'
                "$prefix-node-$Node"        = 'Node'
                "$prefix-node-node"         = 'Node'
                "$prefix-external-$Node"    = 'External'
                'xmip-system-test-roll'     = 'Roll'
                'xmip-system-test-cluster'  = 'Cluster'
                'xmip-system-test-node'     = 'Node'
                'xmip-system-test-external' = 'External'
                'xmip-gui-web'              = ''
                'xmip'                      = ''
                'notepad'                   = ''
            }

            foreach ($name in $expected.Keys) {
                Get-XmipSystemTestImageKind -Name $name | Should-Be $expected[$name]
            }
        }
    }

    It 'is the System Tests'' own where its image is, whatever the built file is called' {
        # The image is deliberately not the built binary: a process name is
        # its image's name. Nothing but this module writes that directory, so
        # a process running out of it is the System Tests' without a warning
        # about a binary that changed under it.
        InModuleScope Xmip -Parameters $script:Named {
            param($Name, $Node)

            [string] $area = (Get-XmipSystemTestLayout).Image
            [string] $image =
            Join-Path -Path $area -ChildPath $Name, "xmip-system-test-$Name-node-$Node.exe"

            Test-XmipSystemTestOwnImage -Path $image | Should-BeTrue
            Test-XmipSystemTestOwnImage -Path '' | Should-BeFalse
            Test-XmipSystemTestOwnImage -Path 'C:/Windows/notepad.exe' | Should-BeFalse
            Test-XmipSystemTestOwnImage -Path (
                Join-Path -Path (
                    Get-XmipSystemTestLayout).SystemTest -ChildPath 'target/debug/x.exe') |
                Should-BeFalse
        }
    }

    It 'lives under .local-work, device-local and never in the repository' {
        InModuleScope Xmip -Parameters @{ Name = $script:Named.Name } {
            param($Name)

            $layout = Get-XmipSystemTestLayout

            $layout.Image | Should-BeLikeString '*.local-work*'
            Get-XmipSystemTestImageArea -Cluster $Name |
                Should-Be (Join-Path -Path $layout.Image -ChildPath $Name)
        }
    }

    It 'carries the Work Process units built as examples beside the roll, and nothing else built' {
        # The roll finds a unit above its own image (`file::built`), and runs
        # from the image, not from the build directory: so the image carries
        # every library built as an example, named nowhere here.
        [string] $tree = Join-Path -Path $TestDrive -ChildPath 'images'
        InModuleScope Xmip -Parameters @{ Tree = $tree; Name = $script:Named.Name } {
            param([string] $Tree, [string] $Name)

            [string] $built = Join-Path -Path $Tree -ChildPath 'measured'
            [string] $examples = Join-Path -Path $built -ChildPath 'examples'
            $null = New-Item -ItemType Directory -Path $examples -Force
            foreach ($file in 'roll', 'cluster', 'node', 'external') {
                Set-Content -LiteralPath (Join-Path -Path $built -ChildPath $file) -Value $file
            }
            foreach ($file in 'unit.dll', 'libunit.so', 'libunit.dylib', 'unit.pdb', 'unit.d') {
                Set-Content -LiteralPath (Join-Path -Path $examples -ChildPath $file) -Value $file
            }
            Mock Get-XmipSystemTestLayout {
                [pscustomobject] @{
                    Roll     = Join-Path -Path $built -ChildPath 'roll'
                    Cluster  = Join-Path -Path $built -ChildPath 'cluster'
                    Node     = Join-Path -Path $built -ChildPath 'node'
                    External = Join-Path -Path $built -ChildPath 'external'
                    Examples = $examples
                    Image    = Join-Path -Path $Tree -ChildPath 'image'
                    Suffix   = ''
                }
            }

            $null = New-XmipSystemTestImage -Cluster $Name -Confirm:$false
            [string] $units =
            Join-Path -Path (Get-XmipSystemTestImageArea -Cluster $Name) -ChildPath 'examples'
            @(Get-ChildItem -LiteralPath $units -File).Name | Sort-Object |
                Should-BeCollection @('libunit.dylib', 'libunit.so', 'unit.dll')
        }
    }
}

Describe 'Which processes are Xmip''s' {
    <#
        ADR-0053, amendment 2026-10-22. The owner, 2026-09-18: "xmip-cli, not
        xmip: every System Process Xmip owns matches xmip-*"; and 2026-10-22:
        "Xmip CLI should be named just xmip". A forgotten follow session of
        the command line is found and stopped with the rest.
    #>
    It 'is xmip or xmip-<what>, and nothing else' {
        InModuleScope Xmip -Parameters @{ Roll = "xmip-system-test-$($script:Named.Name)-roll" } {
            param([string] $Roll)

            foreach ($owned in 'xmip', 'xmip-service', $Roll) {
                Test-XmipProcessName -Name $owned | Should-BeTrue -Because $owned
            }

            foreach ($other in 'xmipx', 'myxmip', 'notepad', 'pwsh') {
                Test-XmipProcessName -Name $other | Should-BeFalse -Because $other
            }
        }
    }

    It 'finds and stops a forgotten process named xmip' {
        # A stand-in for a forgotten `xmip health --follow`: a program that
        # waits, copied under the command's name, so the test needs no build.
        [string] $folder = Join-Path -Path $TestDrive -ChildPath 'forgotten'
        $null = New-Item -ItemType Directory -Path $folder -Force
        [string] $waiting = if ($IsWindows) {
            Join-Path -Path $env:SystemRoot -ChildPath 'System32\PING.EXE'
        }
        else {
            # The first on PATH, as a shell runs it: where /bin is /usr/bin,
            # both are on PATH and each names its own sleep.
            (Get-Command -Name 'sleep' -CommandType Application | Select-Object -First 1).Source
        }
        [string] $xmip = Join-Path -Path $folder -ChildPath ($IsWindows ? 'xmip.exe' : 'xmip')
        Copy-Item -LiteralPath $waiting -Destination $xmip
        [string[]] $arguments = $IsWindows ? @('-n', '60', '127.0.0.1') : @('60')
        [hashtable] $start = @{
            FilePath     = $xmip
            ArgumentList = $arguments
            PassThru     = $true
        }

        $forgotten = & (Get-Module -Name Xmip) {
            param([hashtable] $Launch) Start-XmipHiddenProcess -Launch $Launch
        } $start

        try {
            $found = @(Get-XmipProcess -Name 'xmip' | Where-Object -Property Id -EQ $forgotten.Id)
            $found.Count | Should-Be 1
            $found | Stop-Process -Force
            $forgotten.WaitForExit(5000) | Should-BeTrue
        }
        finally {
            if (-not $forgotten.HasExited) {
                $forgotten.Kill()
            }
        }
    }
}

Describe 'The module stops a process in one place' {
    It 'calls Stop-Process only in Stop-XmipProcess' {
        [string] $folder = Join-Path -Path $script:Root -ChildPath 'Xmip'
        [string[]] $calling = @(Get-ChildItem -LiteralPath $folder -Filter '*.ps1' |
                Where-Object { $_.Name -ne 'Stop-XmipProcess.ps1' } |
                ForEach-Object {
                    [string] $file = $_.Name
                    [System.Management.Automation.Language.Ast] $tree =
                    [System.Management.Automation.Language.Parser]::ParseFile(
                        $_.FullName, [ref] $null, [ref] $null)
                    $tree.FindAll({
                            param($node)

                            $node -is [System.Management.Automation.Language.CommandAst] -and
                            $node.GetCommandName() -eq 'Stop-Process'
                        }, $true) | ForEach-Object { "${file}:$($_.Extent.StartLineNumber)" }
                })

        $calling | Should-BeCollection -Count 0
    }
}

<#
    ADR-0053, amendment 2026-12-06. The owner, 2026-12-06: *The processes that
    Xmip starts needs a name and a relevant description. Now I see names like
    .NET, what is that?*; and *Also the processes started by Xmip has to have
    the Xmip icon. It would be great if the icon could have a sub icon. Sub
    icon for what it does.* What each executable says is stated once, in
    xmip-core-node's executable table for Rust and in each .NET program's
    project; each build links it, and a process declares it.
#>
Describe 'What a System Process says it is' {
    BeforeAll {
        [string] $table = Get-Content -Raw -LiteralPath (
            Join-Path -Path $script:Root -ChildPath 'module/foundation/node/src/executable.rs')
        [string] $shape = 'name: "(?<name>[^"]+)",\s*package: [^,]+,\s*' +
        'description: "(?<description>[^"]+)",\s*icon: "(?<icon>[^"]+)"'
        $script:Stated = @{}
        foreach ($stated in [regex]::Matches($table, $shape)) {
            $script:Stated[$stated.Groups['name'].Value] = [pscustomobject] @{
                Description = $stated.Groups['description'].Value
                Icon        = $stated.Groups['icon'].Value
            }
        }
        $script:Badge = @(InModuleScope Xmip { Get-XmipBrandBadge }).Purpose
    }

    It 'names every Rust executable the estate builds, with words and a badge' {
        [string[]] $built = @(
            git -C $script:Root grep --recurse-submodules -h -A3 '^\[\[bin\]\]' -- '*Cargo.toml' |
                Select-String -Pattern '^name = "(?<name>[^"]+)"' |
                ForEach-Object { $_.Matches[0].Groups['name'].Value })
        $built.Count | Should-BeGreaterThan 0

        foreach ($name in $built) {
            $script:Stated.ContainsKey($name) |
                Should-BeTrue -Because "xmip-core-node's executable table says $name"
            $script:Stated[$name].Description | Should-MatchString '^Xmip ' -Because $name
            $script:Badge |
                Should-ContainCollection $script:Stated[$name].Icon -Because (
                    "$name's badge is drawn")
        }
    }

    It 'has every .NET program Xmip starts say what it is' {
        # Xmip.Module.Entry runs under the dotnet host, inside a module's
        # build: the host is what any system lists, so nothing it says would
        # be seen. Test projects are the test runner's.
        [string[]] $projects = @(git -C $script:Root ls-files --recurse-submodules '*.csproj' |
                Where-Object { $_ -notmatch '\.Test/|/content/|Xmip\.Module\.Entry' })
        [int] $programs = 0

        foreach ($project in $projects) {
            [string] $text =
            Get-Content -Raw -LiteralPath (Join-Path -Path $script:Root -ChildPath $project)
            [string] $program = '<OutputType>(Win)?Exe</OutputType>|Sdk="Microsoft\.NET\.Sdk\.Web"'
            if ($text -notmatch $program) {
                continue
            }

            $programs++
            $text | Should-MatchString '<AssemblyTitle>Xmip [^<]+</AssemblyTitle>' -Because $project
        }

        $programs | Should-BeGreaterThan 0
    }

    It 'names each System Tests node by ADR-0053 clause 4, served or simulated' {
        # From 2026-10-22 until 2026-12-06 the nodes a run started of the
        # assembled service ran as xmip-service itself: served.rs never asked
        # for an image, and only the simulated nodes' names were tested.
        [string] $source = Join-Path -Path $script:Root -ChildPath 'test/core/system-test/src'
        foreach ($spawning in 'served.rs', 'cluster.rs') {
            Get-Content -Raw -LiteralPath (Join-Path -Path $source -ChildPath $spawning) |
                Should-MatchString 'image::of_node\(' -Because (
                    "$spawning starts a node from its image")
        }
    }
}
