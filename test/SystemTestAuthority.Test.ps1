#requires -PSEdition Core

<#
    The System Tests tester acts in the web GUI with an operator certificate:
    the roll's host serves https on 127.0.0.1 under the roll's authority, the
    tester presents a certificate from New-XmipCertificate -Operator, and the
    tester directory knows that certificate's subject (the owner,
    2026-10-21; ADR-0009). These hold the authority the System Tests keep, the
    file a tester signs by, and what Start-XmipOperationWeb hands a host over
    a roll, and with -Desktop the Desktop operations app over one (ADR-0028,
    amendment 2026-12-05). Nothing is started: Start-XmipHiddenProcess, the
    one way the host starts, Start-Process for the app and dotnet are stood
    in for.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    $script:AuditBefore = $env:XMIP_AUDIT_DIRECTORY
    $env:XMIP_AUDIT_DIRECTORY = Join-Path -Path $TestDrive -ChildPath 'audit'
}

AfterAll {
    $env:XMIP_AUDIT_DIRECTORY = $script:AuditBefore
}

Describe "The System Tests' authority" {
    It 'is made once, keeps its anchor, issues the host anew and names itself to sign by' {
        [string] $area = Join-Path -Path $TestDrive -ChildPath 'system-test'
        InModuleScope Xmip -Parameters @{
            Folder = (Join-Path -Path $area -ChildPath 'authority')
            Area   = $area
            Phone  = (Join-Path -Path $TestDrive -ChildPath 'phone')
        } {
            param($Folder, $Area, $Phone)

            $first = Initialize-XmipSystemTestAuthority -Folder $Folder -Confirm:$false
            [string] $anchor = Get-Content -Raw -LiteralPath $first.TrustAnchor
            [string] $host1 = Get-Content -Raw -LiteralPath $first.Certificate
            $again = Initialize-XmipSystemTestAuthority -Folder $Folder -Confirm:$false

            Get-Content -Raw -LiteralPath $again.TrustAnchor | Should -Be $anchor
            Get-Content -Raw -LiteralPath $again.Certificate | Should -Not -Be $host1
            $loader = [System.Security.Cryptography.X509Certificates.X509CertificateLoader]
            $leaf = $loader::LoadCertificateFromFile($again.Certificate)
            $leaf.Subject | Should -Be 'CN=127.0.0.1'
            # Named by every name of loopback, so https://localhost reaches it
            # as https://127.0.0.1 does (ADR-0009, amendment 2026-12-08).
            $named = $leaf.Extensions | Where-Object { $_.Oid.Value -eq '2.5.29.17' }
            [type] $alternative = 'System.Security.Cryptography.X509Certificates.' +
                'X509SubjectAlternativeNameExtension'
            $names = $alternative::new($named.RawData, $named.Critical)
            ($names.EnumerateDnsNames() -join ',') | Should -Be 'localhost'
            ($names.EnumerateIPAddresses() -join ',') | Should -Be '127.0.0.1,::1'
            $leaf.Dispose()
            $again.PrivateKey | Should -Exist

            # The slice of the node the cluster's file declares the table for,
            # signed by this authority, beside its folder (ADR-0031, amendment
            # 2026-11-19).
            $again.Configuration | Should -Be (Join-Path -Path $Area -ChildPath 'operator.xmip')
            [string] $signing = Get-Content -Raw -LiteralPath $again.Configuration
            $signing | Should -Match '\[provision\.operator\]\s+authority = "authority"'
            $signing | Should -Match '\[signature\]'

            # A tester's request is signed by it, and by nothing edited by hand.
            $certificates = [Xmip.Surface.RuntimeLibrary]::Rules.Certificates
            [string] $key = ''
            [string] $request = ''
            [string] $chain = ''
            [string] $refused = ''
            $certificates.Request('alice@example.org', $Phone, [ref] $key, [ref] $request,
                [ref] $refused) | Should -BeTrue -Because $refused
            [string] $asked = Get-Content -Raw -LiteralPath $request
            $certificates.Sign($again.Configuration, $asked, [ref] $chain, [ref] $refused) |
                Should -BeTrue -Because $refused
            Set-Content -LiteralPath $again.Configuration -NoNewline -Value $signing.Replace(
                'authority = "authority"', "authority = `"authority`"`nlifetime = `"876000h`"")
            $certificates.Sign($again.Configuration, $asked, [ref] $chain, [ref] $refused) |
                Should -BeFalse
            $refused | Should -BeLike '*changed after it was signed*'
        }
    }

    It 'is named the System Tests'' authority, one kept under another name signed anew' {
        # Found 2026-12-08: the authority kept since 2026-10-30 named itself
        # by the word the System Tests retired on 2026-11-23, and the browser
        # showed it; kept as made where none was, it was never named anew.
        [string] $folder = Join-Path -Path $TestDrive -ChildPath 'renamed/authority'
        InModuleScope Xmip -Parameters @{ Folder = $folder } {
            param($Folder)

            Import-XmipOperatorModule
            $hosting = [Xmip.Surface.RuntimeLibrary]::Rules.Hosting
            $issued = $null
            [string] $refused = ''
            $hosting.Issue($Folder, 'a retired name', '127.0.0.1', $Folder, [ref] $issued,
                [ref] $refused) | Should -BeTrue -Because $refused
            [string] $key =
                Get-Content -Raw -LiteralPath (Join-Path -Path $Folder -ChildPath 'authority.key')

            $kept = Initialize-XmipSystemTestAuthority -Folder $Folder -Confirm:$false

            $loader = [System.Security.Cryptography.X509Certificates.X509CertificateLoader]
            $anchor = $loader::LoadCertificateFromFile($kept.TrustAnchor)
            $anchor.Subject | Should -Be 'CN=Xmip System Tests authority'
            $anchor.Dispose()
            Get-Content -Raw -LiteralPath (Join-Path -Path $Folder -ChildPath 'authority.key') |
                Should -Be $key
        }
    }

    It 'refuses a folder the trust does not read beside a slice' {
        [string] $folder = Join-Path -Path $TestDrive -ChildPath 'kept'
        InModuleScope Xmip -Parameters @{ Folder = $folder } {
            param($Folder)

            { Initialize-XmipSystemTestAuthority -Folder $Folder -Confirm:$false } |
                Should -Throw -ExpectedMessage '*not named authority*'
            $Folder | Should -Not -Exist
        }
    }

    It 'writes nothing under -WhatIf' {
        [string] $folder = Join-Path -Path $TestDrive -ChildPath 'whatif/authority'
        InModuleScope Xmip -Parameters @{ Folder = $folder } {
            param($Folder)

            Initialize-XmipSystemTestAuthority -Folder $Folder -WhatIf | Should -BeNullOrEmpty
            $Folder | Should -Not -Exist
        }
    }
}

Describe 'A web host over a roll' {
    BeforeEach {
        InModuleScope Xmip {
            [string] $area = (Get-XmipSystemTestLayout).Area
            $null = New-Item -ItemType Directory -Path $area -Force
            [string] $leaf = "xmip-pester-$([guid]::NewGuid().ToString('n')).xmip"
            $script:Snapshot = Join-Path -Path $area -ChildPath $leaf
            Set-Content -LiteralPath $script:Snapshot -Value '' -NoNewline
            $script:Launched = $null

            # The host starts through the one launcher, Start-Process on
            # Windows alone: stood in for there, it starts nothing anywhere.
            Mock -CommandName Start-XmipHiddenProcess -MockWith {
                $script:Launched = $Launch.ArgumentList
                [PSCustomObject]@{ Id = 1 }
            }
            Mock -CommandName dotnet -MockWith { $global:LASTEXITCODE = 0 }

            # A build dotnet only pretended must leave no stamp on the real
            # project, or the next real start would take it for current.
            Mock -CommandName Get-XmipCurrentBuild -MockWith { '' }
            Mock -CommandName Set-XmipBuildStamp -MockWith { }
            Mock -CommandName Build-XmipRuntimeLibrary -MockWith { 'kept/xmip_core_operate.dll' }
            Mock -CommandName Test-XmipOperationWebAnswering -MockWith { $false }
            Mock -CommandName Initialize-XmipSystemTestAuthority -MockWith {
                [PSCustomObject]@{
                    Certificate   = 'C:/kept/host.pem'
                    PrivateKey    = 'C:/kept/host.key'
                    TrustAnchor   = 'C:/kept/authority.pem'
                    Configuration = 'C:/kept/operator.xmip'
                }
            }
        }
    }

    AfterEach {
        InModuleScope Xmip {
            Remove-Item -LiteralPath $script:Snapshot -Force -ErrorAction SilentlyContinue
        }
    }

    It "is served https under the roll's authority, knowing the tester's subject" {
        InModuleScope Xmip {
            Start-XmipOperationWeb -Snapshot $script:Snapshot -Tester 'alice@example.org'

            [string[]] $said = $script:Launched
            $said | Should -Contain '--Kestrel:Endpoints:Http:Url=https://127.0.0.1:5087'
            $said | Should -Contain '--Xmip:Directory=tester'
            $said | Should -Contain '--Xmip:Tester=CN=alice@example.org'
            $said | Should -Contain '--Xmip:Certificate=C:/kept/host.pem'
            $said | Should -Contain '--Xmip:PrivateKey=C:/kept/host.key'
            $said | Should -Contain '--Xmip:TrustAnchor=C:/kept/authority.pem'
        }
    }

    It 'binds what the call names, and issues nothing for plain http' {
        InModuleScope Xmip {
            Start-XmipOperationWeb -Snapshot $script:Snapshot -Url 'http://127.0.0.1:5099'

            [string[]] $said = $script:Launched
            $said | Should -Contain '--Kestrel:Endpoints:Http:Url=http://127.0.0.1:5099'
            @($said | Where-Object { $_ -like '--Xmip:Certificate=*' }).Count | Should -Be 0
            @($said | Where-Object { $_ -like '--Xmip:Tester=*' }).Count | Should -Be 0
            Should -Invoke -CommandName Initialize-XmipSystemTestAuthority -Times 0
        }
    }

    It 'starts nothing and issues nothing under -WhatIf' {
        InModuleScope Xmip {
            Start-XmipOperationWeb -Snapshot $script:Snapshot -Tester 'alice' -WhatIf

            Should -Invoke -CommandName Start-XmipHiddenProcess -Times 0
            Should -Invoke -CommandName Initialize-XmipSystemTestAuthority -Times 0
        }
    }
}

Describe 'The Desktop operations app over a roll' {
    # ADR-0028, amendment 2026-12-05: the demo shows Retry, Dismiss, Replay
    # and Pause from the Desktop over the roll's snapshot, so the app is told
    # the tester directory the web host is told there (ADR-0009, amendment
    # 2026-10-06), through the one start an operator uses.
    BeforeEach {
        InModuleScope Xmip {
            [string] $area = (Get-XmipSystemTestLayout).Area
            $null = New-Item -ItemType Directory -Path $area -Force
            [string] $leaf = "xmip-pester-$([guid]::NewGuid().ToString('n')).xmip"
            $script:Snapshot = Join-Path -Path $area -ChildPath $leaf
            Set-Content -LiteralPath $script:Snapshot -Value '' -NoNewline
            $script:Opened = $null

            Mock -CommandName Start-XmipOperationDesktop -MockWith {
                $script:Opened = [PSCustomObject]@{
                    Local    = @($Local)
                    Snapshot = @($Snapshot)
                    Roll     = [bool] $Roll
                    PassThru = [bool] $PassThru
                }
            }
            Mock -CommandName Start-XmipOperationWebHost -MockWith { throw 'the web host' }
        }
    }

    AfterEach {
        InModuleScope Xmip {
            Remove-Item -LiteralPath $script:Snapshot -Force -ErrorAction SilentlyContinue
        }
    }

    It "is told the roll's snapshot from the pipeline and the tester directory, and no web host" {
        InModuleScope Xmip {
            [PSCustomObject]@{ Snapshot = $script:Snapshot } |
                Start-XmipOperationWeb -Desktop -PassThru

            $script:Opened.Roll | Should -BeTrue
            $script:Opened.Snapshot | Should -Be @([System.IO.Path]::GetFullPath($script:Snapshot))
            $script:Opened.PassThru | Should -BeTrue
            Should -Invoke -CommandName Start-XmipOperationWebHost -Times 0
        }
    }

    It "is told the tester directory over a roll's node at its local endpoint" {
        # ADR-0028, amendment 2026-12-09: the demo follows the roll's
        # monitoring node, since a snapshot is never acted on.
        InModuleScope Xmip {
            Mock -CommandName Get-XmipRollNode -MockWith {
                [PSCustomObject]@{ Endpoint = 'xmip-pester-beta' }
            }

            Start-XmipOperationWeb -Desktop -Local 'xmip-pester-beta'

            $script:Opened.Roll | Should -BeTrue
            $script:Opened.Local | Should -Be @('xmip-pester-beta')
            $script:Opened.Snapshot | Should -BeNullOrEmpty
        }
    }

    It "is told no directory over a snapshot that is no roll's" {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            [string] $elsewhere = Join-Path -Path $Area -ChildPath 'node-snapshot.xmip'
            Set-Content -LiteralPath $elsewhere -Value '' -NoNewline

            Start-XmipOperationWeb -Desktop -Snapshot $elsewhere

            $script:Opened.Roll | Should -BeFalse
        }
    }

    It "refuses the web host's address and tester, and a pipeline that names nothing" {
        InModuleScope Xmip {
            { Start-XmipOperationWeb -Desktop -Url 'http://127.0.0.1:5099' -ErrorAction Stop } |
                Should -Throw -ErrorId 'AmbiguousParameterSet*'
            { Start-XmipOperationWeb -Desktop -Tester 'alice' -ErrorAction Stop } |
                Should -Throw -ErrorId 'AmbiguousParameterSet*'
            { @() | Start-XmipOperationWeb -Desktop -ErrorAction Stop } |
                Should -Throw -ExpectedMessage '*REFUSED*named no run to follow*'
            Should -Invoke -CommandName Start-XmipOperationDesktop -Times 0
        }
    }
}

Describe 'The Desktop operations app is the Windows build alone, for now' {
    It 'is refused off Windows before anything is built' -Skip:$IsWindows {
        InModuleScope Xmip {
            Mock -CommandName Invoke-XmipTool -MockWith { throw 'built' }

            { Start-XmipOperationWeb -Desktop -ErrorAction Stop } |
                Should -Throw -ExpectedMessage '*REFUSED*Windows alone*'
            Should -Invoke -CommandName Invoke-XmipTool -Times 0
        }
    }

    It 'writes the deployed document beside the program it built and starts it' -Skip:(
        -not $IsWindows) {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            $script:Program = Join-Path -Path $Area -ChildPath 'bin/xmip-operations.exe'
            $null = New-Item -ItemType Directory -Path (Split-Path $script:Program) -Force
            Set-Content -LiteralPath $script:Program -Value ''
            Mock -CommandName Build-XmipOperationDesktop -MockWith { $script:Program }
            Mock -CommandName Set-XmipOperationDesktopDocument -MockWith { }
            Mock -CommandName Start-Process -MockWith {
                [PSCustomObject]@{ Id = 7; StartTime = Get-Date }
            }

            Start-XmipOperationDesktop -Snapshot @('a.xmip') -Roll -WhatIf
            Should -Invoke -CommandName Build-XmipOperationDesktop -Times 0

            $app = Start-XmipOperationDesktop -Snapshot @('a.xmip') -Roll -PassThru

            $app.Id | Should -Be 7
            $app.Directory | Should -Be 'tester'
            $app.Document |
                Should -Be (Join-Path -Path (Split-Path $script:Program) -ChildPath 'gui.toml')
            Should -Invoke -CommandName Set-XmipOperationDesktopDocument -ParameterFilter {
                $Roll -and $Snapshot -contains 'a.xmip' -and $Deployed -like '*gui.toml'
            }
        }
    }
}
