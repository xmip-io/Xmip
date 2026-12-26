#requires -PSEdition Core
using namespace System.Security.Cryptography.X509Certificates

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

    [string] $script:AuditBefore = $env:XMIP_AUDIT_DIRECTORY
    $env:XMIP_AUDIT_DIRECTORY = Join-Path -Path $TestDrive -ChildPath 'audit'

    function Invoke-TestSign {
        <#
            .SYNOPSIS
                What signing a request answers in a process of the mode given,
                its Signed and what it Said. A process of its own: the runtime
                reads the mode it was started with, and only an explicitly
                isolated test process signs without the directory's grant
                (deployment-model.md).
        #>
        [CmdletBinding()]
        [OutputType([PSCustomObject])]
        param(
            [Parameter(Mandatory)]
            [string] $Configuration,

            [Parameter(Mandatory)]
            [string] $Request,

            [Parameter()]
            [string] $Mode = 'Test'
        )

        [string] $file = Join-Path -Path $TestDrive -ChildPath 'sign.ps1'
        Set-Content -LiteralPath $file -Value @(
            'param($Manifest, $Configuration, $Request)'
            '$xmip = Import-Module -Name $Manifest -PassThru'
            '& $xmip { Import-XmipOperatorModule }'
            '[string] $chain = '''''
            '[string] $refused = '''''
            '$signed = [Xmip.Surface.RuntimeLibrary]::Rules.Certificates.TrySign($Configuration,'
            '    [System.IO.File]::ReadAllText($Request), [ref] $chain, [ref] $refused)'
            '''signed '' + (@{ Signed = $signed; Said = $refused } | ConvertTo-Json -Compress)'
        )
        [string] $manifest = Join-Path -Path $script:Root -ChildPath 'Xmip/Xmip.psd1'
        [string] $before = $env:XMIP_INSTALLATION_MODE

        try {
            $env:XMIP_INSTALLATION_MODE = $Mode
            [string[]] $said = @(
                & pwsh -NoProfile -File $file $manifest $Configuration $Request 2>&1 |
                    ForEach-Object { "$_" }
            )
        }
        finally {
            $env:XMIP_INSTALLATION_MODE = $before ? $before : $null
        }

        [string] $answer = $said | Where-Object { $_ -clike 'signed {*' } | Select-Object -Last 1
        $answer | Should-NotBeEmptyString -Because ($said -join [Environment]::NewLine)

        return $answer.Substring('signed '.Length) | ConvertFrom-Json
    }
}

AfterAll {
    $env:XMIP_AUDIT_DIRECTORY = $script:AuditBefore
}

Describe "The System Tests' authority" {
    It 'is made once, keeps its anchor, issues the host anew and names itself to sign by' {
        [string] $area = Join-Path -Path $TestDrive -ChildPath 'system-test'
        [hashtable] $given = @{
            Folder = (Join-Path -Path $area -ChildPath 'authority')
            Area   = $area
            Phone  = (Join-Path -Path $TestDrive -ChildPath 'phone')
            Sign   = ${function:Invoke-TestSign}
        }
        InModuleScope Xmip -Parameters $given {
            param($Folder, $Area, $Phone, $Sign)

            $first = Initialize-XmipSystemTestAuthority -Folder $Folder -Confirm:$false
            [string] $anchor = [System.IO.File]::ReadAllText($first.TrustAnchor)
            [string] $host1 = [System.IO.File]::ReadAllText($first.Certificate)
            $again = Initialize-XmipSystemTestAuthority -Folder $Folder -Confirm:$false

            [System.IO.File]::ReadAllText($again.TrustAnchor) | Should-Be $anchor
            [System.IO.File]::ReadAllText($again.Certificate) | Should-NotBe $host1
            [X509Certificate2] $leaf =
            [X509CertificateLoader]::LoadCertificateFromFile($again.Certificate)
            $leaf.Subject | Should-Be 'CN=127.0.0.1'
            # Named by every name of loopback, so https://localhost reaches it
            # as https://127.0.0.1 does (ADR-0009, amendment 2026-12-08).
            [X509Extension] $named =
            $leaf.Extensions | Where-Object { $_.Oid.Value -eq '2.5.29.17' }
            [X509SubjectAlternativeNameExtension] $names =
            [X509SubjectAlternativeNameExtension]::new($named.RawData, $named.Critical)
            ($names.EnumerateDnsNames() -join ',') | Should-Be 'localhost'
            ($names.EnumerateIPAddresses() -join ',') | Should-Be '127.0.0.1,::1'
            $leaf.Dispose()
            Test-Path -LiteralPath $again.PrivateKey | Should-BeTrue

            # The slice of the node the cluster's file declares the table for,
            # signed by this authority, beside its folder (ADR-0031, amendment
            # 2026-11-19).
            $again.Configuration | Should-Be (Join-Path -Path $Area -ChildPath 'operator.xmip')
            [string] $signing = [System.IO.File]::ReadAllText($again.Configuration)
            $signing | Should-MatchString '\[provision\.operator\]\s+authority = "authority"'
            $signing | Should-MatchString '\[signature\]'

            # A tester's request is signed by it, and by nothing edited by hand.
            $certificates = [Xmip.Surface.RuntimeLibrary]::Rules.Certificates
            [string] $key = ''
            [string] $request = ''
            [string] $refused = ''
            $certificates.TryRequest('alice@example.org', $Phone, [ref] $key, [ref] $request,
                [ref] $refused) | Should-BeTrue -Because $refused
            [hashtable] $asked = @{ Configuration = $again.Configuration; Request = $request }
            $answer = & $Sign @asked
            $answer.Signed | Should-BeTrue -Because $answer.Said

            # An installed host's directory grants it, never the slice alone.
            $answer = & $Sign @asked -Mode Installed
            $answer.Signed | Should-BeFalse
            $answer.Said | Should-BeLikeString '*Administrator required on this cluster*'
            Set-Content -LiteralPath $again.Configuration -NoNewline -Value $signing.Replace(
                'authority = "authority"', "authority = `"authority`"`nlifetime = `"876000h`"")
            $answer = & $Sign @asked
            $answer.Signed | Should-BeFalse
            $answer.Said | Should-BeLikeString '*changed after it was signed*'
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
            $hosting.TryIssue($Folder, 'a retired name', '127.0.0.1', $Folder, [ref] $issued,
                [ref] $refused) | Should-BeTrue -Because $refused
            [string] $keyPath = Join-Path -Path $Folder -ChildPath 'authority.key'
            [string] $key = [System.IO.File]::ReadAllText($keyPath)

            $kept = Initialize-XmipSystemTestAuthority -Folder $Folder -Confirm:$false

            [X509Certificate2] $anchor =
            [X509CertificateLoader]::LoadCertificateFromFile($kept.TrustAnchor)
            $anchor.Subject | Should-Be 'CN=Xmip System Tests authority'
            $anchor.Dispose()
            [System.IO.File]::ReadAllText($keyPath) | Should-Be $key
        }
    }

    It 'refuses a folder the trust does not read beside a slice' {
        [string] $folder = Join-Path -Path $TestDrive -ChildPath 'kept'
        InModuleScope Xmip -Parameters @{ Folder = $folder } {
            param($Folder)

            { Initialize-XmipSystemTestAuthority -Folder $Folder -Confirm:$false } |
                Should-Throw -ExceptionMessage '*not named authority*'
            Test-Path -LiteralPath $Folder | Should-BeFalse
        }
    }

    It 'writes nothing under -WhatIf' {
        [string] $folder = Join-Path -Path $TestDrive -ChildPath 'whatif/authority'
        InModuleScope Xmip -Parameters @{ Folder = $folder } {
            param($Folder)

            Initialize-XmipSystemTestAuthority -Folder $Folder -WhatIf | Should-BeNull
            Test-Path -LiteralPath $Folder | Should-BeFalse
        }
    }
}

Describe 'A web host over a roll' {
    BeforeEach {
        InModuleScope Xmip {
            [string] $area = (Get-XmipSystemTestLayout).Area
            $null = New-Item -ItemType Directory -Path $area -Force
            [string] $leaf = "xmip-pester-$([guid]::NewGuid().ToString('n')).xmip"
            [string] $script:Snapshot = Join-Path -Path $area -ChildPath $leaf
            Set-Content -LiteralPath $script:Snapshot -Value '' -NoNewline
            $script:Launched = $null

            # The host starts through the one launcher, Start-Process on
            # Windows alone: stood in for there, it starts nothing anywhere.
            Mock -CommandName Start-XmipHiddenProcess -MockWith {
                $script:Launched = $Launch.ArgumentList
                [pscustomobject]@{ Id = 1 }
            }
            Mock -CommandName dotnet -MockWith { $global:LASTEXITCODE = 0 }

            # A build dotnet only pretended must leave no stamp on the real
            # project, or the next real start would take it for current.
            Mock -CommandName Get-XmipCurrentBuild -MockWith { '' }
            Mock -CommandName Set-XmipBuildStamp
            Mock -CommandName Build-XmipRuntimeLibrary -MockWith { 'kept/xmip_core_operate.dll' }
            Mock -CommandName Test-XmipOperationWebAnswering -MockWith { $false }
            Mock -CommandName Initialize-XmipSystemTestAuthority -MockWith {
                [pscustomobject]@{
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
            Remove-Item -LiteralPath $script:Snapshot -Force -ErrorAction Ignore
        }
    }

    It "is served https under the roll's authority, knowing the tester's subject" {
        InModuleScope Xmip {
            Start-XmipOperationWeb -Snapshot $script:Snapshot -Tester 'alice@example.org'

            [string[]] $said = $script:Launched
            $said |
                Should-ContainCollection @('--Kestrel:Endpoints:Http:Url=https://127.0.0.1:5087')
            $said | Should-ContainCollection @('--Xmip:Directory=tester')
            $said | Should-ContainCollection @('--Xmip:Tester=CN=alice@example.org')
            $said | Should-ContainCollection @('--Xmip:Certificate=C:/kept/host.pem')
            $said | Should-ContainCollection @('--Xmip:PrivateKey=C:/kept/host.key')
            $said | Should-ContainCollection @('--Xmip:TrustAnchor=C:/kept/authority.pem')
        }
    }

    It 'binds what the call names, and issues nothing for plain http' {
        InModuleScope Xmip {
            Start-XmipOperationWeb -Snapshot $script:Snapshot -Url 'http://127.0.0.1:5099'

            [string[]] $said = $script:Launched
            $said | Should-ContainCollection @('--Kestrel:Endpoints:Http:Url=http://127.0.0.1:5099')
            @($said | Where-Object { $_ -like '--Xmip:Certificate=*' }).Count | Should-Be 0
            @($said | Where-Object { $_ -like '--Xmip:Tester=*' }).Count | Should-Be 0
            Should-Invoke -CommandName Initialize-XmipSystemTestAuthority -Times 0 -Exactly
        }
    }

    It 'starts nothing and issues nothing under -WhatIf' {
        InModuleScope Xmip {
            Start-XmipOperationWeb -Snapshot $script:Snapshot -Tester 'alice' -WhatIf

            Should-Invoke -CommandName Start-XmipHiddenProcess -Times 0 -Exactly
            Should-Invoke -CommandName Initialize-XmipSystemTestAuthority -Times 0 -Exactly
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
            [string] $script:Snapshot = Join-Path -Path $area -ChildPath $leaf
            Set-Content -LiteralPath $script:Snapshot -Value '' -NoNewline
            $script:Opened = $null

            Mock -CommandName Start-XmipOperationDesktop -MockWith {
                $script:Opened = [pscustomobject]@{
                    Local    = @($Local)
                    Snapshot = @($Snapshot)
                    Roll     = [bool] $Roll
                    PassThru = [bool] $PassThru
                }
            }
            Mock -CommandName Start-XmipOperationWebHost -MockWith {
                throw [System.InvalidOperationException]::new('the web host')
            }
        }
    }

    AfterEach {
        InModuleScope Xmip {
            Remove-Item -LiteralPath $script:Snapshot -Force -ErrorAction Ignore
        }
    }

    It "is told the roll's snapshot from the pipeline and the tester directory, and no web host" {
        InModuleScope Xmip {
            [pscustomobject]@{ Snapshot = $script:Snapshot } |
                Start-XmipOperationWeb -Desktop -PassThru

            $script:Opened.Roll | Should-BeTrue
            $script:Opened.Snapshot |
                Should-BeCollection @([System.IO.Path]::GetFullPath($script:Snapshot))
            $script:Opened.PassThru | Should-BeTrue
            Should-Invoke -CommandName Start-XmipOperationWebHost -Times 0 -Exactly
        }
    }

    It "is told the tester directory over a roll's node at its local endpoint" {
        # ADR-0028, amendment 2026-12-09: the demo follows the roll's
        # monitoring node, since a snapshot is never acted on.
        InModuleScope Xmip {
            Mock -CommandName Get-XmipRollNode -MockWith {
                [pscustomobject]@{ Endpoint = 'xmip-pester-beta' }
            }

            Start-XmipOperationWeb -Desktop -Local 'xmip-pester-beta'

            $script:Opened.Roll | Should-BeTrue
            $script:Opened.Local | Should-BeCollection @('xmip-pester-beta')
            $script:Opened.Snapshot | Should-BeNull
        }
    }

    It "is told no directory over a snapshot that is no roll's" {
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            [string] $elsewhere = Join-Path -Path $Area -ChildPath 'node-snapshot.xmip'
            Set-Content -LiteralPath $elsewhere -Value '' -NoNewline

            Start-XmipOperationWeb -Desktop -Snapshot $elsewhere

            $script:Opened.Roll | Should-BeFalse
        }
    }

    It "refuses the web host's address and tester, and a pipeline that names nothing" {
        InModuleScope Xmip {
            { Start-XmipOperationWeb -Desktop -Url 'http://127.0.0.1:5099' -ErrorAction Stop } |
                Should-Throw -FullyQualifiedErrorId 'AmbiguousParameterSet*'
            { Start-XmipOperationWeb -Desktop -Tester 'alice' -ErrorAction Stop } |
                Should-Throw -FullyQualifiedErrorId 'AmbiguousParameterSet*'
            { @() | Start-XmipOperationWeb -Desktop -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED*named no run to follow*'
            Should-Invoke -CommandName Start-XmipOperationDesktop -Times 0 -Exactly
        }
    }
}

Describe 'The Desktop operations app is the Windows build alone, for now' {
    It 'is refused off Windows before anything is built' {
        if ($IsWindows) {
            Set-ItResult -Skipped -Because 'Checks launch rejection outside Windows'
            return
        }
        InModuleScope Xmip {
            Mock -CommandName Invoke-XmipTool -MockWith {
                throw [System.InvalidOperationException]::new('built')
            }

            { Start-XmipOperationWeb -Desktop -ErrorAction Stop } |
                Should-Throw -ExceptionMessage '*REFUSED*Windows alone*'
            Should-Invoke -CommandName Invoke-XmipTool -Times 0 -Exactly
        }
    }

    It 'writes the deployed document beside the program it built and starts it' {
        if ( -not $IsWindows) {
            Set-ItResult -Skipped -Because 'Requires Windows to start Operations'
            return
        }
        InModuleScope Xmip -Parameters @{ Area = $TestDrive } {
            param($Area)

            [string] $script:Program = Join-Path -Path $Area -ChildPath 'bin/xmip-operations.exe'
            [string] $folder = Split-Path -Path $script:Program -Parent
            $null = New-Item -ItemType Directory -Path $folder -Force
            Set-Content -LiteralPath $script:Program -Value ''
            Mock -CommandName Build-XmipOperationDesktop -MockWith { $script:Program }
            Mock -CommandName Set-XmipOperationDesktopDocument
            Mock -CommandName Start-Process -MockWith {
                [pscustomobject]@{ Id = 7; StartTime = Get-Date }
            }

            Start-XmipOperationDesktop -Snapshot @('a.xmip') -Roll -WhatIf
            Should-Invoke -CommandName Build-XmipOperationDesktop -Times 0 -Exactly

            $app = Start-XmipOperationDesktop -Snapshot @('a.xmip') -Roll -PassThru

            $app.Id | Should-Be 7
            $app.Directory | Should-Be 'tester'
            $app.Document | Should-Be (Join-Path -Path $folder -ChildPath 'gui.toml')
            Should-Invoke -CommandName Set-XmipOperationDesktopDocument -ParameterFilter {
                $Roll -and $Snapshot -contains 'a.xmip' -and $Deployed -like '*gui.toml'
            }
        }
    }
}
