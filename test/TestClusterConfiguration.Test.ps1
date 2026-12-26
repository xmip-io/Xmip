#requires -PSEdition Core

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')
}

Describe 'A test run preserves the configuration its Operations clients read' {
    It 'keeps Applications, routes and identities with the selected nodes and companion files' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param([string] $Area)
            $source = (Get-XmipSystemTestLayout).Configuration
            $original = Read-XmipConfiguration -Path $source
            $roster = Read-XmipTestCluster -Path $source
            $selection = @{
                Nodes          = $roster.Nodes
                NodeRole       = $roster.Role
                NodeCapability = $roster.Capability
                Storage        = $roster.Storage
                Path           = $Area
            }
            $path = Write-XmipTestCluster @selection
            $written = Read-XmipConfiguration -Path $path

            foreach ($key in @(Get-TomlKey -Node $original)) {
                if ($key -in @('service', 'nodes', 'storage')) {
                    continue
                }
                $expected = Get-TomlValue -Node $original -Name $key |
                    ConvertTo-Json -Depth 100 -Compress
                $actual = Get-TomlValue -Node $written -Name $key |
                    ConvertTo-Json -Depth 100 -Compress
                $actual | Should-Be $expected -Because "the run retains its $key configuration"
            }
            foreach ($kind in @('firewall', 'proxy')) {
                $environment = Get-TomlValue -Node $written -Name 'environment'
                $named = Get-TomlValue -Node $environment -Name $kind
                $from = Join-Path (Split-Path $source -Parent) $named
                $to = Join-Path $Area $named
                (Get-Content -LiteralPath $to -Raw) |
                    Should-Be (Get-Content -LiteralPath $from -Raw)
            }
        }
    }
}


Describe 'Selecting environments in a folder' {
    It 'loads one, asks among several, and never infers an identity from a filename' {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param([string] $Area)
            $folder = Join-Path $Area 'choose'
            $null = New-Item -ItemType Directory -Path $folder
            $first = Join-Path $folder 'One [alternate].xmip'
            $second = Join-Path $folder 'Two files.xmip'
            $pick = @{ Option = '-ClusterFile' }
            Mock Test-XmipEnvironmentPrompt { $false }
            Push-Location -LiteralPath $folder
            try {
                Set-Content -LiteralPath 'snapshot.xmip' -Value 'source = "snapshot"'
                { Select-XmipEnvironmentFile @pick } | Should-Throw -ExceptionMessage (
                    '*Found 0 environments*')
                $source = (Get-XmipSystemTestLayout).Configuration
                Copy-Item -LiteralPath $source -Destination $first
                Select-XmipEnvironmentFile @pick | Should-Be $first
                Copy-Item -LiteralPath $source -Destination $second
                { Select-XmipEnvironmentFile @pick } | Should-Throw -ExceptionMessage (
                    '*Found 2 environments*')
                Select-XmipEnvironmentFile @pick -Path $second | Should-Be $second
                Mock Test-XmipEnvironmentPrompt { $true }
                Mock Read-Host { '2' }
                Select-XmipEnvironmentFile @pick -Path $folder 6>$null | Should-Be $second
                Mock Read-Host { '' }
                { Select-XmipEnvironmentFile @pick 6>$null } |
                    Should-Throw -ExceptionMessage '*No environment selected*'
            }
            finally {
                Pop-Location
            }
        }
    }
}
