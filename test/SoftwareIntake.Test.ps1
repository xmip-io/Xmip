#requires -PSEdition Core

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')
}

Describe 'Software intake and internal distribution' {
    BeforeEach {
        Mock -ModuleName Xmip Import-XmipOperatorModule {}
        Mock -ModuleName Xmip Get-XmipClusterName { 'test' }
        Mock -ModuleName Xmip Assert-XmipDeploymentAccess {}
        Mock -ModuleName Xmip Write-XmipAudit {}
        Mock -ModuleName Xmip Get-XmipDeployPlan {
            @{ Nodes = @(@{ name = 'intake'; online = $true }) }
        }
        Mock -ModuleName Xmip Save-XmipSoftwareFile {
            [IO.File]::WriteAllText($Path, 'package')
        }
        $case = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $drop = Join-Path $case 'inbox'
        $null = [IO.Directory]::CreateDirectory($drop)
        $design = Join-Path $case 'site.xmip'
        $policy = Join-Path $case 'policy.toml'
        $review = Join-Path $case 'review'
        $target = Join-Path $case 'share'
        $package = Join-Path $drop 'library.nupkg'
        [IO.File]::WriteAllText($package, 'package')
        [IO.File]::WriteAllText($design, '[service]')
        $script:receive = @{ Path = $design; Destination = $review }
        $script:publish = @{ Path = $design; Source = $review; Destination = $target }
        $script:online = @{ Online = $true; Policy = $policy; Node = 'intake' }
        $rules = @"
[acquisition]
node = 'intake'
computer = '$([Environment]::MachineName)'
design_sha256 = '$((Get-FileHash $design).Hash)'
[[artifacts]]
file = 'library.nupkg'
version = '1'
url = 'https://example.invalid/library.nupkg'
sha256 = '$((Get-FileHash $package).Hash)'
max_bytes = 100
"@
        [IO.File]::WriteAllText($policy, $rules)
    }

    It 'distributes a screened offline drop without contacting any download source' {
        foreach ($name in 'Server Core.iso', 'fix.msu', 'fix.patch') {
            [IO.File]::WriteAllText((Join-Path $drop $name), 'fixture')
        }
        $set = Receive-XmipSoftware @receive -Drop $drop
        $set.Files | Should-Be 4
        $result = Publish-XmipSoftware @publish -ApprovedSha256 $set.ManifestSha256
        $result.ManifestSha256 | Should-Be $set.ManifestSha256
        $result.Files | Should-Be 4
        Should-Invoke -ModuleName Xmip -CommandName Save-XmipSoftwareFile -Times 0
    }

    It 'rejects a private file without any fallback' {
        [IO.File]::WriteAllText((Join-Path $drop 'node.key'), 'private')
        { Receive-XmipSoftware @receive -Drop $drop } | Should-Throw
        Test-Path $review | Should-BeFalse
        Should-Invoke -ModuleName Xmip -CommandName Save-XmipSoftwareFile -Times 0
    }

    It 'refuses a different approval, a changed package or a changed design' {
        $set = Receive-XmipSoftware @receive -Drop $drop
        { Publish-XmipSoftware @publish -ApprovedSha256 ('0' * 64) } | Should-Throw
        $publish.ApprovedSha256 = $set.ManifestSha256
        [IO.File]::AppendAllText($design, ' ')
        { Publish-XmipSoftware @publish } | Should-Throw
        [IO.File]::WriteAllText($design, '[service]')
        [IO.File]::AppendAllText((Join-Path $review 'library.nupkg'), 'changed')
        { Publish-XmipSoftware @publish } | Should-Throw
        Test-Path $target | Should-BeFalse
    }

    It 'uses the online path only on explicit request and verifies the result' {
        Receive-XmipSoftware @receive @online -WhatIf
        Test-Path $review | Should-BeFalse
        $set = Receive-XmipSoftware @receive @online
        $set.Files | Should-Be 1
        Should-Invoke -ModuleName Xmip -CommandName Save-XmipSoftwareFile -Times 1 -Exactly
    }

    It 'fails closed for unauthorized inputs before fetching anything' {
        foreach ($change in @(
                $rules.Replace('https:', 'http:')
                $rules.Replace([Environment]::MachineName, 'another-host')
                $rules.Replace('intake', 'other')
                $rules.Replace((Get-FileHash $design).Hash, ('0' * 64))
                $rules.Replace('100', '0')
                ($rules + [Environment]::NewLine + "redirect_host = '*'")
            )) {
            [IO.File]::WriteAllText($policy, $change)
            { Receive-XmipSoftware @receive @online } | Should-Throw
        }
        Should-Invoke -ModuleName Xmip -CommandName Save-XmipSoftwareFile -Times 0
    }

    It 'requires the online capability even on the selected host' {
        Mock -ModuleName Xmip Get-XmipDeployPlan {
            @{ Nodes = @(@{ name = 'intake'; online = $false }) }
        }
        { Receive-XmipSoftware @receive @online } | Should-Throw
        Should-Invoke -ModuleName Xmip -CommandName Save-XmipSoftwareFile -Times 0
    }

    It 'cleans up a mismatched download' {
        Mock -ModuleName Xmip Save-XmipSoftwareFile {
            [IO.File]::WriteAllText($Path, 'wrong')
        }
        { Receive-XmipSoftware @receive @online } | Should-Throw -ExceptionMessage '*Digest*'
        Test-Path $review | Should-BeFalse
        @(Get-ChildItem $case -Force -Filter '.xmip-media-*').Count | Should-Be 0
    }
}
