#requires -PSEdition Core

<#
    Who holds which role on the nodes a deployment makes (ADR-0009,
    amendment 2026-12-26): the snapshot written for a test environment, kept
    while it says the same, this host's own given as it is, and a node's
    placed and put in place by its own program.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    [string] $script:Template =
    Join-Path -Path $script:Root -ChildPath 'deploy/dsc/msdsc/environment'
    foreach ($part in 'Program.ps1', 'NodeFile.ps1', 'NodeMembership.ps1') {
        . (Join-Path -Path $script:Template -ChildPath $part)
    }
    [string] $script:Cluster = (Get-XmipTestCluster).Name
    $script:Before = @{}
    foreach ($name in 'XMIP_DIRECTORY_ID', 'XMIP_DIRECTORY_SNAPSHOT') {
        $script:Before[$name] = [Environment]::GetEnvironmentVariable($name)
        Remove-Item -LiteralPath "Env:$name" -ErrorAction Ignore
    }

    # A certificate of its own, as the deployment issues the operator's.
    function New-TestOperator {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute(
            'PSUseShouldProcessForStateChangingFunctions', '',
            Justification = 'Writes to the test drive alone')]
        param([string] $Folder)
        $null = New-Item -ItemType Directory -Path $Folder -Force
        $key = [Security.Cryptography.ECDsa]::Create()
        $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new(
            'CN=tester', $key, [Security.Cryptography.HashAlgorithmName]::SHA256)
        $made = $request.CreateSelfSigned(
            [DateTimeOffset]::UtcNow, [DateTimeOffset]::UtcNow.AddDays(1))
        Set-Content -LiteralPath (Join-Path -Path $Folder -ChildPath 'operator.pem') -Value (
            $made.ExportCertificatePem())
        [Convert]::ToHexStringLower([Security.Cryptography.SHA256]::HashData($made.RawData))
    }

    function Read-XmipTestToml {
        param([string] $Path)
        InModuleScope Xmip -Parameters @{ Path = $Path } {
            param($Path)
            ConvertTo-XmipTomlTable -Node (Read-XmipToml -Path $Path)
        }
    }

    function Write-TestMembership {
        param([hashtable] $Asked)
        InModuleScope Xmip -Parameters @{ Asked = $Asked } {
            param($Asked)
            Write-XmipDeployMembership @Asked
        }
    }
}

AfterAll {
    foreach ($name in $script:Before.Keys) {
        Set-Item -LiteralPath "Env:$name" -Value $script:Before[$name]
    }
}

Describe 'Who holds which role on the nodes of an environment' {
    It 'grants the deployment''s certificate Administrator and each account Operator' {
        [string] $operator = Join-Path -Path $TestDrive -ChildPath 'operator'
        [string] $hash = New-TestOperator -Folder $operator
        [string] $folder = Join-Path -Path $TestDrive -ChildPath 'made'
        [hashtable] $asked = @{ Cluster = $script:Cluster; Folder = $folder
            Certificate = $operator; Account = @('HOST\alice')
        }
        Write-TestMembership -Asked $asked
        [string] $path = Join-Path -Path $folder -ChildPath 'approved.toml'
        $read = Read-XmipTestToml -Path $path
        $read.bindings.Count | Should-Be 2
        foreach ($grant in $read.bindings) {
            $grant.scope | Should-Be 'Cluster'
            $grant.cluster | Should-Be $script:Cluster
        }
        $read.bindings[0].role | Should-Be 'Administrator'
        $read.members[0].certificate_sha256 | Should-Be $hash
        $read.members[0].groups[0] | Should-Be $read.bindings[0].group_id
        $read.members[1].account | Should-Be 'HOST\alice'
        $read.members[1].groups[0] | Should-Be $read.bindings[1].group_id

        foreach ($family in 'Linux', 'Windows') {
            $settings = Read-XmipTestToml -Path (
                Join-Path -Path $folder -ChildPath $family, 'directory.toml')
            $settings.directory_id | Should-Be $read.directory_id
            $settings.snapshot | Should-MatchString '[/\\]membership[/\\]members\.toml$'
            $settings.checkpoint | Should-MatchString '[/\\]checkpoint[/\\]membership\.state$'
        }

        # The same people: the same bytes. Another: a later one of the same directory.
        [string] $first = Get-Content -LiteralPath $path -Raw
        Write-TestMembership -Asked $asked
        Get-Content -LiteralPath $path -Raw | Should-BeString -CaseSensitive $first
        $asked.Account = @()
        Write-TestMembership -Asked $asked
        $next = Read-XmipTestToml -Path $path
        $next.directory_id | Should-Be $read.directory_id
        $next.issued | Should-BeGreaterThan $read.issued
        @($next.members).Count | Should-Be 1
    }

    It 'refuses a certificate''s subject, which any certificate may carry' {
        { Write-TestMembership -Asked @{ Cluster = $script:Cluster; Account = @('CN=another')
                Folder = Join-Path -Path $TestDrive -ChildPath 'subject'
            } } | Should-Throw -ExceptionMessage "REFUSED: -Operator 'CN=another'*"
    }

    It 'gives this host''s own directory snapshot as it is, and no name beside it' {
        [string] $own = Join-Path -Path $TestDrive -ChildPath 'own.toml'
        Set-Content -LiteralPath $own -Value 'as approved'
        [string] $folder = Join-Path -Path $TestDrive -ChildPath 'provisioned'
        [hashtable] $asked = @{ Cluster = $script:Cluster; Folder = $folder }
        try {
            $env:XMIP_DIRECTORY_SNAPSHOT = $own
            $env:XMIP_DIRECTORY_ID = 'the-directory'
            Write-TestMembership -Asked $asked
            { Write-TestMembership -Asked ($asked + @{ Account = @('alice') }) } |
                Should-Throw -ExceptionMessage 'REFUSED: this host has a provisioned directory*'
        }
        finally {
            $env:XMIP_DIRECTORY_SNAPSHOT = $null
            $env:XMIP_DIRECTORY_ID = $null
        }
        Get-Content -LiteralPath (Join-Path -Path $folder -ChildPath 'approved.toml') |
            Should-Be 'as approved'
        (Read-XmipTestToml -Path (Join-Path -Path $folder -ChildPath 'Linux/directory.toml')
        ).directory_id | Should-Be 'the-directory'
    }
}

Describe 'Who holds which role on one node' {
    It 'is placed before the package, and a later one put in place by the node''s program' {
        Mock -CommandName Invoke-DscProgram
        [string] $shipped = Join-Path -Path $TestDrive -ChildPath 'shipped'
        $null = New-Item -ItemType Directory -Path $shipped
        [hashtable] $instance = @{
            program       = Join-Path -Path $TestDrive -ChildPath 'node/bin/xmip-service'
            configuration = Join-Path -Path $TestDrive -ChildPath 'node/config'
            settings      = Join-Path -Path $shipped -ChildPath 'directory.toml'
            approved      = Join-Path -Path $shipped -ChildPath 'approved.toml'
        }
        Set-Content -LiteralPath $instance.settings -Value 'settings'
        Set-Content -LiteralPath $instance.approved -Value 'first'
        (Get-NodeMembershipState -Instance $instance)._exist | Should-BeFalse
        Set-NodeMembership -Instance $instance -Confirm:$false
        (Get-NodeMembershipState -Instance $instance)._exist | Should-BeTrue
        Should-Invoke -CommandName Invoke-DscProgram -Times 0 -Exactly

        # Installed since, holding the first; then another is approved.
        [hashtable] $place = Get-NodeMembershipPlace -Instance $instance
        Copy-Item -LiteralPath $instance.approved -Destination $place.members
        (Get-NodeMembershipState -Instance $instance)._exist | Should-BeTrue
        Set-Content -LiteralPath $instance.approved -Value 'second'
        (Get-NodeMembershipState -Instance $instance)._exist | Should-BeFalse
        Set-NodeMembership -Instance $instance -Confirm:$false
        Should-Invoke -CommandName Invoke-DscProgram -Times 1 -Exactly -ParameterFilter {
            $Program -eq $instance.program -and
            ($Argument -join ' ') -like "*--membership $($place.settings)"
        }
        # Until the program has put it in place, the node does not hold it.
        (Get-NodeMembershipState -Instance $instance)._exist | Should-BeFalse
    }
}
