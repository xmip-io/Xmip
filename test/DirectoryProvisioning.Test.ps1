#requires -PSEdition Core

[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '',
    Justification = 'A stand-in takes the parameters its cmdlet is given, used or not')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseCompatibleCmdlets', '',
    Justification = 'Get-Acl is asked on Windows alone')]
param()

BeforeAll {
    . (Join-Path $PSScriptRoot 'Initialize-XmipTest.ps1')
    $script:tool = $env:XMIP_DIRECTORY_TOOL
    if (-not $script:tool) {
        $target = $env:CARGO_TARGET_DIR ?? (Join-Path $script:Root 'target')
        $exe = $IsWindows ? 'xmip-directory.exe' : 'xmip-directory'
        $script:tool = [IO.Path]::Combine($target, 'debug', $exe)
        if (-not (Test-Path $script:tool)) {
            cargo build --locked -p xmip-core-configure --bin xmip-directory
            if ($LASTEXITCODE) { throw 'Directory utility build failed' }
        }
    }
}

Describe 'Installed directory provisioning' {
    BeforeEach {
        $full = "$((Get-XmipTestCluster).Name) in full"
        $cluster = Join-Path $TestDrive 'Example.xmip'
        @"
[service]
cluster_name = "$full"
short_name = "WH"
[nodes.$((Get-XmipTestCluster).Nodes[0])]
"@ | Set-Content $cluster
        $candidate = Join-Path $TestDrive "$([guid]::NewGuid()).toml"
        $script:site = @{
            Path        = $cluster
            DirectoryId = 'example'
            Expires     = [DateTimeOffset]::Now.AddHours(1)
            OutputPath  = $candidate
            Tool        = $script:tool
        }
    }

    It 'uses the short name for group proposals and the full name for authorization' {
        $row = Get-XmipDirectoryMap -Path $cluster | Where-Object Role -EQ Developer
        $row[1].ProposedGroup | Should-BeString -CaseSensitive 'xmip-WH-developers'
        $row[1].Cluster | Should-BeString -CaseSensitive $full
    }

    It 'refuses a role identifier reused for a different scope' {
        $pins = @{ 'xmip-admins' = '1'; 'xmip-WH-observers' = '1' }
        { Export-XmipDirectorySnapshot @site -GroupId $pins -Account alice } |
            Should-Throw -ExceptionMessage '*duplicate group*'
    }

    It 'rejects a certificate without an enabled account and publishes no candidate' {
        InModuleScope Xmip -Parameters @{ Site = $script:site } {
            param($Site)
            Mock Add-XmipActiveDirectoryMember {}
            $pin = @{ 'xmip-admins' = 'S-1-5-21-3' }
            $certs = @{ 'LAB\Pat' = 'a' * 64 }
            [hashtable] $asked = @{
                GroupId = $pin; Server = 'fixture'; Certificate = $certs
            }
            { Export-XmipDirectorySnapshot @Site @asked } |
                Should-Throw -ExceptionMessage '*without a matching directory account*'
            Test-Path $Site.OutputPath | Should-BeFalse
        }
    }

    It 'exports recursive AD users and excludes disabled accounts using a directory fixture' {
        & (Get-Module Xmip) {
            param($site)
            function Get-ADGroup {
                param($Identity, $Server)
                [pscustomobject] @{ SID = @{ Value = $Identity }; GroupCategory = 'Security' }
            }
            function Get-ADGroupMember {
                param($Identity, $Server, [switch] $Recursive)
                if (-not $Recursive -or $Server -ne 'fixture') { throw 'Wrong query' }
                foreach ($id in 'S-1-5-21-1', 'S-1-5-21-2') {
                    [pscustomobject] @{ SID = @{ Value = $id }; objectClass = 'user' }
                }
            }
            function Get-ADUser {
                param($Identity, $Server, $Properties)
                $sid = [pscustomobject] @{ Value = $Identity }
                $sid | Add-Member ScriptMethod Translate { [pscustomobject] @{ Value = 'LAB\Pat' } }
                [pscustomobject] @{
                    SID                   = $sid
                    Enabled               = $Identity -eq 'S-1-5-21-1'
                    AccountExpirationDate = $null
                }
            }
            $pins = @{ 'xmip-WH-developers' = 'S-1-5-21-3' }
            $certs = @{ 'LAB\Pat' = 'a' * 64 }
            $params = @{ GroupId = $pins; Server = 'fixture'; Certificate = $certs }
            $result = Export-XmipDirectorySnapshot @site @params
            $result.Accounts | Should-Be 1
            $result.SHA256 | Should-Be (Get-FileHash $result.Path).Hash
            Get-Content $result.Path -Raw | Should-MatchString 'certificate_sha256'
        } $site
    }

    It 'exports the actual primary group on an NSS host' {
        if (-not $IsLinux) {
            Set-ItResult -Skipped -Because 'Requires Linux NSS, getent and id'
            return
        }
        $pins = @{ 'xmip-observers' = (id -g) }
        $result = Export-XmipDirectorySnapshot @site -GroupId $pins -Account (id -un)
        $result.Accounts | Should-Be 1
        { Export-XmipDirectorySnapshot @site -GroupId $pins -Account (id -un) } | Should-Throw
        (Get-FileHash $candidate).Hash | Should-Be $result.SHA256
    }

    It 'installs approved TOML once and restricts a receiver to local settings' {
        if (-not ($IsWindows -or $IsLinux)) {
            Set-ItResult -Skipped -Because 'Host provisioning targets Windows and Linux'
            return
        }
        $key = Join-Path $TestDrive 'distribution'
        ssh-keygen -q -t ed25519 -N '' -f $key
        if ($IsWindows) {
            $receiver = [Security.Principal.WindowsIdentity]::GetCurrent().Name
            $sid = [Security.Principal.SecurityIdentifier]::new('S-1-5-19')
            $service = $sid.Translate([Security.Principal.NTAccount]).Value
        }
        else {
            $receiver = id -un
            $service = 'nobody'
        }
        @'
directory_id = "example"
issued = 100
expires = 4102444800
bindings = []
members = []
'@ | Set-Content $candidate
        $install = @{
            Approved        = $candidate
            DirectoryId     = 'example'
            Root            = Join-Path $TestDrive 'host'
            CheckpointRoot  = Join-Path $TestDrive 'volume'
            ServiceAccount  = $service
            ReceiverAccount = $receiver
            PublicKey       = "$key.pub"
            Tool            = $script:site.Tool
        }
        { Initialize-XmipDirectoryHost @install -SHA256 ('0' * 64) } |
            Should-Throw -ExceptionMessage '*digest*'
        Test-Path $install.Root | Should-BeFalse
        $hash = (Get-FileHash $candidate).Hash
        $install.ServiceAccount = '*'
        { Initialize-XmipDirectoryHost @install -SHA256 $hash } |
            Should-Throw -ExceptionMessage '*named account*'
        $install.ServiceAccount = $receiver
        { Initialize-XmipDirectoryHost @install -SHA256 $hash } |
            Should-Throw -ExceptionMessage '*separate runtime*'
        $install.ServiceAccount = $service
        Test-Path $install.Root | Should-BeFalse
        $result = Initialize-XmipDirectoryHost @install -SHA256 $hash
        $result.SHA256 | Should-Be $hash
        Get-Content $result.AuthorizedKeys |
            Should-MatchString '^restrict,command=".* receive .*ssh-ed25519 '
        { Initialize-XmipDirectoryHost @install -SHA256 $hash } |
            Should-Throw -ExceptionMessage '*new dedicated*'
        $snapshot = $result.Environment.XMIP_DIRECTORY_SNAPSHOT
        $update = [IO.File]::ReadAllText($candidate).Replace('issued = 100', 'issued = 101')
        [IO.File]::WriteAllText($candidate, $update)
        $next = (Get-FileHash $candidate).Hash.ToLowerInvariant()
        $start = [Diagnostics.ProcessStartInfo]::new($script:site.Tool)
        $start.ArgumentList.Add('receive')
        $start.ArgumentList.Add($result.Settings)
        $start.UseShellExecute = $false
        $start.RedirectStandardInput = $true
        $start.StandardInputEncoding = [Text.UTF8Encoding]::new($false)
        $start.RedirectStandardOutput = $true
        $child = [Diagnostics.Process]::Start($start)
        $child.StandardInput.Write($next + [char] 10 + $update)
        $child.StandardInput.Close()
        $reply = $child.StandardOutput.ReadToEnd()
        $child.WaitForExit()
        $child.ExitCode | Should-Be 0
        $reply.Trim() | Should-Be $next
        (Get-FileHash $snapshot).Hash | Should-Be $next
        if ($IsWindows) {
            $rules = (Get-Acl $snapshot).GetAccessRules($true, $true,
                [Security.Principal.SecurityIdentifier]) | Where-Object IdentityReference -EQ $sid
            ($rules.FileSystemRights -join ',') | Should-MatchString 'Read'
            ($rules.FileSystemRights -join ',') | Should-NotMatchString 'Write|Modify|FullControl'
        }
        else {
            getfacl -cn $snapshot | Should-ContainCollection "user:$(id -u $service):r--"
        }
    }
}
