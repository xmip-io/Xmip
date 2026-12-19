#requires -PSEdition Core

using namespace System.Collections.Generic

<#
    The firewall a node machine is given (ADR-0028, amendment 2026-12-08:
    the firewall's file is the one source for the enforcement on processes,
    the machines' own firewall rules and the Permission, Firewall & Proxy Report), without the
    machines: the openings xmip-service --openings prints on the machine
    deploying the environment, written beside each node's slice
    (EnvironmentSlice.ps1); each port the node listens on held to the far
    ends its openings name, and an outbound rule for each outbound opening
    on Windows (NodeOpening.ps1); on Linux, firewalld's ipsets and rich
    rules, every firewall-cmd a stub (NodeFirewalld.ps1).

    Style: doc/governance/powershell-style.md
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string] $script:Template =
    Join-Path -Path $script:Root -ChildPath 'deploy/dsc/msdsc/environment'
    foreach ($part in 'Program.ps1', 'NodeOpening.ps1', 'NodeFirewalld.ps1',
        'EnvironmentSlice.ps1') {
        . (Join-Path -Path $script:Template -ChildPath $part)
    }

    # What xmip-service says of a receiving node: its operate listener and
    # two Receive Locations, and the openings it was given.
    [string[]] $script:Listening = @('7401/tcp operate', '7480/tcp receive location from a',
        '7481/tcp receive location from b')
    [string[]] $script:Openings = @('inbound 7480/tcp EXTTX1', 'inbound 7480/tcp EXTTX2',
        'outbound 7422/tcp EXTRX1', 'noise')
    [hashtable] $script:Addresses = @{
        EXTTX1 = @('10.77.0.31'); EXTTX2 = @('10.77.0.32'); EXTRX1 = @('10.77.0.41')
    }
    # A receiving node and a sending one, no cluster's: no name is written
    # where a node's name stands (NodeName.Test.ps1).
    [string] $script:Receiving = 'n'
    [string] $script:Sending = 'm'
}

Describe 'The rules a node machine is to hold' {
    BeforeEach {
        [string] $script:File = Join-Path -Path $TestDrive -ChildPath 'openings'
        Set-Content -LiteralPath $script:File -Value $script:Openings
        [hashtable] $script:Instance = @{
            program = 'xmip-service'; configuration = 'node.xmip'; node = $script:Receiving
            openings = $script:File
        }
        Mock -CommandName Invoke-DscProgram -MockWith { $script:Listening }
        Mock -CommandName Resolve-NodeAddress -MockWith { $script:Addresses[$Name] }
    }

    It 'reads each opening line, and none where there is no file' {
        [pscustomobject[]] $read = @(Read-NodeOpening -Path $script:File)
        [string] $absent = Join-Path -Path $TestDrive -ChildPath 'absent'

        $read.Count | Should-Be 3
        $read[2].Direction | Should-Be 'outbound'
        $read[2].Port | Should-Be '7422/tcp'
        $read[2].FarEnd | Should-Be 'EXTRX1'
        @(Read-NodeOpening -Path $absent).Count | Should-Be 0
        @(Read-NodeOpening -Path '').Count | Should-Be 0
    }

    It 'holds each port an opening names to its far ends, and leaves the others open' {
        Get-NodeWanted -Instance $script:Instance -Outbound $false |
            Should-BeCollection @('7401/tcp', '7480/tcp from 10.77.0.31,10.77.0.32', '7481/tcp')
    }

    It 'adds an outbound rule for each outbound opening where the machine filters outbound' {
        Get-NodeWanted -Instance $script:Instance -Outbound $true |
            Should-ContainCollection 'out EXTRX1 7422/tcp to 10.77.0.41'
    }

    It 'opens every port to any address where no openings were shipped' {
        $script:Instance.Remove('openings')

        Get-NodeWanted -Instance $script:Instance -Outbound $true |
            Should-BeCollection @('7401/tcp', '7480/tcp', '7481/tcp')
    }
}

Describe 'A far end''s addresses, as its machine resolves its name' {
    It 'refuses a far end its machine cannot resolve, in words' {
        { Resolve-NodeAddress -Name 'no-such-far-end.invalid' } |
            Should-Throw -ExceptionMessage '*no-such-far-end.invalid resolves to no*'
    }

    It 'gives the addresses of every far end named, sorted, once each' {
        Mock -CommandName Resolve-NodeAddress -MockWith {
            @{ a = @('10.0.0.2', '10.0.0.1'); b = @('10.0.0.1') }[$Name]
        }

        Get-NodeAddressList -FarEnd @('a', 'b') | Should-Be '10.0.0.1,10.0.0.2'
    }
}

Describe 'Windows Defender Firewall rules, as New-NetFirewallRule takes them' {
    It 'holds an inbound rule to its addresses, and opens one to any where it names none' {
        [string] $wanted = '7480/tcp from a,b'
        [hashtable] $held = ConvertTo-NodeFirewallRule -Node $script:Receiving -Wanted $wanted
        [hashtable] $open = ConvertTo-NodeFirewallRule -Node $script:Receiving -Wanted '5140/udp'

        $held.Name | Should-Be 'xmip-n-7480-tcp'
        $held.Direction | Should-Be 'Inbound'
        $held.LocalPort | Should-Be '7480'
        $held.Protocol | Should-Be 'TCP'
        @($held.RemoteAddress) | Should-BeCollection @('a', 'b')
        $open.Protocol | Should-Be 'UDP'
        $open.ContainsKey('RemoteAddress') | Should-BeFalse
    }

    It 'makes an outbound rule to its far end''s port and addresses, named for it' {
        [string] $wanted = 'out EXTRX1 7422/tcp to c'
        [hashtable] $out = ConvertTo-NodeFirewallRule -Node $script:Sending -Wanted $wanted

        $out.Name | Should-Be 'xmip-m-out-EXTRX1-7422-tcp'
        $out.Direction | Should-Be 'Outbound'
        $out.RemotePort | Should-Be '7422'
        @($out.RemoteAddress) | Should-BeCollection @('c')
        { ConvertTo-NodeFirewallRule -Node $script:Sending -Wanted 'anything' } |
            Should-Throw -ExceptionMessage '*is no rule of node m*'
    }
}

Describe 'firewalld''s rules, every firewall-cmd a stub' {
    BeforeEach {
        [List[string]] $script:Ran = [List[string]]::new()
        [string] $script:Rule = ConvertTo-NodeRichRule -Set 'xmip-n-7480-tcp' -Port '7480/tcp'
        [string] $script:Entries = '10.77.0.31 10.77.0.99'
        [string] $script:Other = 'rule family="ipv4" source address="x" accept'

        function Invoke-DscProgram {
            param(
                [string] $Program,

                [string[]] $Argument
            )

            $script:Ran.Add("$Program $($Argument -join ' ')")

            switch ($Argument[-1]) {
                '--get-services' { 'ssh xmip-n' }
                '--get-ports' { '7401/tcp 9999/tcp' }
                '--get-ipsets' { 'xmip-n-7480-tcp other' }
                '--list-rich-rules' { $script:Rule; $script:Other }
                '--get-entries' { $script:Entries }
            }
        }
    }

    It 'says a rich rule as firewalld lists it' {
        [string] $listed = 'rule family="ipv4" source ipset="xmip-n-7480-tcp" ' +
        'port port="7480" protocol="tcp" accept'

        $script:Rule | Should-Be $listed
    }

    It 'finds the service''s ports open to any address and each held port by its ipset' {
        Get-NodeLinuxOpened -Node $script:Receiving |
            Should-BeCollection @('7401/tcp', '7480/tcp from 10.77.0.31,10.77.0.99', '9999/tcp')
    }

    It 'finds no held port where no rule names its ipset' {
        $script:Rule = $script:Other

        Get-NodeLinuxOpened -Node $script:Receiving | Should-BeCollection @('7401/tcp', '9999/tcp')
    }

    It 'puts back exactly what is wanted, the node''s old ipsets and their rules removed first' {
        [string[]] $wanted = @('7401/tcp', '7480/tcp from 10.77.0.31')
        Set-NodeLinuxOpened -Node $script:Receiving -Wanted $wanted
        [string] $fw = 'firewall-cmd --permanent'
        [string[]] $expected = @(
            "$fw --service=xmip-n --remove-port=7401/tcp"
            "$fw --service=xmip-n --remove-port=9999/tcp"
            "$fw --service=xmip-n --add-port=7401/tcp"
            "$fw --remove-rich-rule=$script:Rule"
            "$fw --delete-ipset=xmip-n-7480-tcp"
            "$fw --new-ipset=xmip-n-7480-tcp --type=hash:ip"
            "$fw --ipset=xmip-n-7480-tcp --add-entry=10.77.0.31"
            "$fw --add-rich-rule=$script:Rule"
            "$fw --add-service=xmip-n"
            'firewall-cmd --reload'
        )

        @($script:Ran | Where-Object { $_ -notmatch '--get-|--list-' }) |
            Should-BeCollection $expected
        $script:Ran | Should-NotContainCollection "$fw --delete-ipset=other"
    }
}

Describe 'The openings written beside each node''s slice' {
    It 'asks xmip-service for them as the slice is bound, without what signs it' {
        Mock -CommandName Invoke-DscProgram -MockWith { $Argument -join ' ' }
        [hashtable] $asked = @{
            program = 'xmip-service'; configuration = 'cluster.xmip'; node = 'n'; cluster = 'c'
            authority = 'keep'; bind = 'EXTRX1,EXTRX2'; nodes = 'n,m'; listen = $true
        }
        [string] $asking = '--configuration cluster.xmip --node n --cluster c ' +
        '--bind EXTRX1,EXTRX2 --nodes n,m --listen --openings'

        Get-EnvironmentOpening -Instance $asked | Should-Be "$asking`n"
        Mock -CommandName Invoke-DscProgram -MockWith { @() }
        Get-EnvironmentOpening -Instance $asked | Should-Be ''
    }

    It 'writes them whatever the slice, and is out of its state where they changed' {
        [string] $script:Said = 'inbound 7480/tcp EXTTX1'
        Mock -CommandName Invoke-DscProgram -MockWith {
            if ($Argument -contains '--openings') {
                return $script:Said
            }

            return "[service]`nnode_name = `"n`"`n[signature]`nvalue = `"a`""
        }
        [string] $authority = Join-Path -Path $TestDrive -ChildPath 'keep'
        [string] $pem = Join-Path -Path $authority -ChildPath 'authority.pem'
        $null = New-Item -ItemType Directory -Force -Path $authority
        Set-Content -LiteralPath $pem -Value 'authority'
        [hashtable] $asked = @{
            program = 'xmip-service'; configuration = 'cluster.xmip'; node = 'n'; cluster = 'c'
            authority = $authority; into = Join-Path -Path $TestDrive -ChildPath 'n'
        }
        [string] $openings = Join-Path -Path $TestDrive -ChildPath 'n/openings'

        Set-EnvironmentSlice -Instance $asked -Confirm:$false
        Get-Content -LiteralPath $openings -Raw | Should-BeString -CaseSensitive "$script:Said`n"
        (Get-EnvironmentSlice -Instance $asked)._exist | Should-BeTrue
        $script:Said = 'inbound 7480/tcp EXTTX2'
        (Get-EnvironmentSlice -Instance $asked)._exist | Should-BeFalse
        Set-EnvironmentSlice -Instance $asked -Confirm:$false
        Get-Content -LiteralPath $openings -Raw | Should-BeString -CaseSensitive "$script:Said`n"
    }
}
