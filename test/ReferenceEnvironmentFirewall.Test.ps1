#requires -PSEdition Core

using namespace System.Collections.Generic

<#
    The Reference Environment and the firewall beside it agree (ADR-0028,
    amendment 2026-12-08; the owner, 2026-12-08: "Keep it in a TOML file").
    Placement reads the Node capabilities in the cluster's file and never the
    firewall's file, which the far ends, the machines' firewall rules and the
    Firewall & Proxy Report read: each opening is a capability its node declares,
    each node declaring a firewall's capability has an opening of it, and
    each Location requiring one crosses an opening of it at its own path.
    Firewall::agrees of xmip-core-firewall (ADR-0072, amendment
    2026-12-09) refuses the same, as a run starts; this fails the change
    that lets the two drift apart. The decks
    draw the same wiring, each far end joined to the nodes it reaches by a
    connector glued to both: slide 1 of the Reference Environment deck and
    slide 7 of the overview, which copies it; this fails a drawing that
    differs from the file.

    Style: doc/governance/powershell-style.md
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string] $script:Folder =
    Join-Path -Path $script:Root -ChildPath 'test/core/system-test/configuration'
    [string] $script:Cluster =
    Join-Path -Path $script:Folder -ChildPath 'Xmip-reference-environment.xmip'
    [string] $script:Firewall =
    Join-Path -Path $script:Folder -ChildPath 'reference-environment-firewall.toml'

    function Get-FirewallDisagreement {
        <#
        .SYNOPSIS
        Every way the cluster's file at Cluster and the firewall's file at
        Firewall disagree, a sentence each; none where they agree.
        #>
        [CmdletBinding()]
        [OutputType([string[]])]
        param(
            [Parameter(Mandatory)]
            [string] $Cluster,

            [Parameter(Mandatory)]
            [string] $Firewall
        )

        [hashtable] $files = @{ Cluster = $Cluster; Firewall = $Firewall }
        return InModuleScope Xmip -Parameters $files {
            param(
                [string] $Cluster,

                [string] $Firewall
            )

            # A table's value, or Default where it has none.
            [scriptblock] $value = {
                param($Node, [string] $Name, $Default)
                Get-TomlValue -Node $Node -Name $Name -Default $Default
            }
            $file = Read-XmipToml -Path $Cluster
            $nodes = & $value $file 'nodes' @{}
            [string[]] $names = @(Get-TomlKey -Node $nodes)
            [object[]] $openings = @(& $value (Read-XmipToml -Path $Firewall) 'openings' @())
            [System.Collections.Generic.List[string]] $said =
            [System.Collections.Generic.List[string]]::new()

            # A Location's name folded as placement folds it: each letter
            # and digit lowercased, anything else a hyphen.
            [scriptblock] $fold = {
                param([string] $Name)
                -join @($Name.ToCharArray() | ForEach-Object {
                        [char]::IsAsciiLetterOrDigit($_) ? [char]::ToLowerInvariant($_) : '-'
                    })
            }
            [scriptblock] $declared = {
                param([string] $Node)
                @(& $value (& $value $nodes $Node @{}) 'capabilities' @())
            }
            [pscustomobject[]] $ends = @(foreach ($opening in $openings) {
                    [string] $direction = & $value $opening 'direction' ''
                    [string] $side = ($direction -eq 'inbound') ? 'to' : 'from'
                    [pscustomobject] @{
                        Capability = [string](& $value $opening 'capability' '')
                        Direction  = $direction
                        Node       = [string](& $value $opening $side '')
                        Path       = [string](& $value $opening 'path' '')
                    }
                })
            [string[]] $named = @($ends.Capability | Sort-Object -Unique)

            foreach ($end in $ends) {
                [string] $node, [string] $by = $end.Node, $end.Capability
                if ($names -notcontains $node) {
                    $said.Add("$node is no node of the cluster, yet $by opens it")
                }
                elseif ((& $declared $node) -notcontains $by) {
                    $said.Add("$node does not declare $by, which the firewall opens it by")
                }
            }
            foreach ($node in $names) {
                [string[]] $own = @(& $declared $node | Where-Object { $named -contains $_ })
                foreach ($capability in $own) {
                    [pscustomobject[]] $opened = @($ends | Where-Object {
                            $_.Node -eq $node -and $_.Capability -eq $capability
                        })
                    if ($opened.Count -eq 0) {
                        $said.Add(
                            "$node declares $capability, and no opening of the firewall is it")
                    }
                }
            }
            [object[]] $kinds = @(@('receive_locations', 'inbound'), @('send_ports', 'outbound'))
            foreach ($application in @(& $value $file 'xmip_applications' @())) {
                foreach ($kind in $kinds) {
                    [string] $direction = $kind[1]
                    foreach ($location in @(& $value $application $kind[0] @())) {
                        [string] $name = & $value $location 'name' ''
                        [string] $path = & $fold $name
                        [string[]] $requires = @(& $value $location 'requires' @() |
                                Where-Object { $named -contains $_ })
                        foreach ($capability in $requires) {
                            [pscustomobject[]] $crossed = @($ends | Where-Object {
                                    $_.Capability -eq $capability -and
                                    $_.Direction -eq $direction -and $_.Path -eq $path
                                })
                            if ($crossed.Count -eq 0) {
                                $said.Add("$name requires $capability, and no $direction " +
                                    "opening of it is at $path")
                            }
                        }
                    }
                }
            }

            return $said.ToArray()
        }
    }

    function Get-FirewallPair {
        <#
        .SYNOPSIS
        Each far end and node the firewall's file at Firewall joins, as
        `<far end> <node>`, once each, sorted.
        #>
        [CmdletBinding()]
        [OutputType([string[]])]
        param(
            [Parameter(Mandatory)]
            [string] $Firewall
        )

        return InModuleScope Xmip -Parameters @{ Firewall = $Firewall } {
            param([string] $Firewall)

            $file = Read-XmipToml -Path $Firewall
            [object[]] $openings = @(Get-TomlValue -Node $file -Name 'openings' -Default @())
            [string[]] $pairs = foreach ($opening in $openings) {
                [string] $from = Get-TomlValue -Node $opening -Name 'from' -Default ''
                [string] $to = Get-TomlValue -Node $opening -Name 'to' -Default ''
                [string] $direction = Get-TomlValue -Node $opening -Name 'direction' -Default ''
                ($direction -eq 'inbound') ? "$from $to" : "$to $from"
            }
            return @($pairs | Sort-Object -Unique)
        }
    }

    function Get-DrawnPair {
        <#
        .SYNOPSIS
        Each far end and node slide Slide of the deck at Path joins by a
        connector glued to both, as `<far end> <node>`, once each, sorted: a
        shape is named by the first word of its text, a far end's EXT. The
        map draws the last of a kind with n, RXn, as no node count is
        needed: it is read as the last of Named of its kind, RX3.
        #>
        [CmdletBinding()]
        [OutputType([string[]])]
        param(
            [Parameter(Mandatory)]
            [string] $Path,

            [Parameter(Mandatory)]
            [int] $Slide,

            [Parameter(Mandatory)]
            [string[]] $Named
        )

        # A word as Known names it: the last of its kind where it is one.
        [scriptblock] $last = {
            param([string] $Word, [string[]] $Known)
            if ($Word -notmatch '^(?<kind>[A-Z]+)n$') {
                return $Word
            }
            [string] $kind = $Matches['kind']
            [string[]] $numbered = @($Known | Where-Object { $_ -match "^$kind(\d+)$" } |
                    Sort-Object -Property { [int]($_ -replace '^[A-Z]+', '') })
            ($numbered.Count -gt 0) ? $numbered[-1] : $Word
        }

        [Xml.XmlNamespaceManager] $space = [Xml.XmlNamespaceManager]::new([Xml.NameTable]::new())
        $space.AddNamespace('p', 'http://schemas.openxmlformats.org/presentationml/2006/main')
        $space.AddNamespace('a', 'http://schemas.openxmlformats.org/drawingml/2006/main')
        [string] $office = 'http://schemas.openxmlformats.org/officeDocument/2006'
        $space.AddNamespace('r', "$office/relationships")
        $space.AddNamespace('g', 'http://schemas.openxmlformats.org/package/2006/relationships')

        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipArchive] $zip = [IO.Compression.ZipFile]::OpenRead($Path)
        try {
            [scriptblock] $read = {
                param([string] $Name)
                [IO.StreamReader] $reader = [IO.StreamReader]::new($zip.GetEntry($Name).Open())
                try {
                    [xml] $reader.ReadToEnd()
                }
                finally {
                    $reader.Dispose()
                }
            }
            # The slide at a place in the deck is the one its order names
            # there, not the file of that number: a moved slide keeps its file.
            [xml] $presentation = & $read 'ppt/presentation.xml'
            [object[]] $order = @($presentation.SelectNodes('//p:sldIdLst/p:sldId', $space))
            [string] $id = $order[$Slide - 1].GetAttribute('id', $space.LookupNamespace('r'))
            [xml] $related = & $read 'ppt/_rels/presentation.xml.rels'
            [string] $target =
            $related.SelectSingleNode("//g:Relationship[@Id='$id']", $space).Target
            [xml] $xml = & $read "ppt/$target"
        }
        finally {
            $zip.Dispose()
        }
        # Not $named: a variable's name ignores case, and that is the parameter.
        [hashtable] $word = @{}
        foreach ($shape in $xml.SelectNodes('//p:sp', $space)) {
            [string[]] $runs = @($shape.SelectNodes('.//a:t', $space) |
                    ForEach-Object { $_.InnerText })
            [string] $text = ($runs -join ' ').Trim()
            if ($text) {
                [string] $shapeId = $shape.SelectSingleNode('.//p:cNvPr', $space).id
                $word[$shapeId] = & $last ($text -split '[\s,]+')[0] $Named
            }
        }
        [string[]] $pairs = foreach ($connector in $xml.SelectNodes('//p:cxnSp', $space)) {
            $start = $connector.SelectSingleNode('.//a:stCxn', $space)
            $end = $connector.SelectSingleNode('.//a:endCxn', $space)
            if ($null -eq $start -or $null -eq $end) {
                continue
            }
            [string[]] $ends = @($word[$start.id], $word[$end.id])
            [string[]] $far = @($ends | Where-Object { $_ -like 'EXT*' })
            [string[]] $near = @($ends | Where-Object { $_ -and $_ -notlike 'EXT*' })
            if ($far.Count -eq 1 -and $near.Count -eq 1) {
                "$($far[0]) $($near[0])"
            }
        }
        [string[]] $sorted = @($pairs | Sort-Object -Unique)
        return $sorted
    }
}

Describe 'The Reference Environment and its firewall' {
    It 'names its firewall''s file, beside it' {
        $file = InModuleScope Xmip -Parameters @{ Path = $script:Cluster } {
            param([string] $Path)
            Read-XmipToml -Path $Path
        }
        $environment = InModuleScope Xmip -Parameters @{ File = $file } {
            param($File)
            Get-TomlValue -Node $File -Name 'environment' -Default @{}
        }
        [string] $named = InModuleScope Xmip -Parameters @{ Environment = $environment } {
            param($Environment)
            Get-TomlValue -Node $Environment -Name 'firewall' -Default ''
        }
        [string] $beside = Join-Path -Path $script:Folder -ChildPath $named

        $named | Should-Be 'reference-environment-firewall.toml'
        Test-Path -LiteralPath $beside | Should-BeTrue
    }

    It 'agrees: each opening a capability, each capability an opening, each Location crossing' {
        @(Get-FirewallDisagreement -Cluster $script:Cluster -Firewall $script:Firewall) |
            Should-BeCollection -Count 0
    }
}

Describe 'A cluster''s file and a firewall that disagree' {
    BeforeAll {
        [string] $script:Drifted = Join-Path -Path $TestDrive -ChildPath 'cluster.xmip'
        [string] $script:Walled = Join-Path -Path $TestDrive -ChildPath 'firewall.toml'

        # The test cluster's receiving nodes, taken and never written
        # (test/NodeName.Test.ps1): the first two declared, the third opened
        # by the firewall alone.
        $cluster = Get-XmipTestCluster
        [string[]] $receiving = @(
            $cluster.Nodes | Where-Object { $cluster.Role[$_] -eq 'receiving' })

        if ($receiving.Count -lt 3) {
            throw [System.InvalidOperationException]::new(
                "the test cluster declares $($receiving.Count) receiving nodes, and this needs 3")
        }

        [string] $first = $receiving[0]
        [string] $script:Second = $receiving[1]
        [string] $script:Third = $receiving[2]
        Set-Content -LiteralPath $script:Drifted -Encoding utf8 -Value @"
[nodes.$first]
roles = "receiving"
capabilities = ["firewall-party-a"]

[nodes.$script:Second]
roles = "receiving"
capabilities = ["firewall-party-b"]

[[xmip_applications]]
name = "Trade"

[[xmip_applications.receive_locations]]
name = "Orders from Party-A"
receive_port = "Orders"
requires = ["firewall-party-a"]

[[xmip_applications.receive_locations]]
name = "Orders from Party-C"
receive_port = "Orders"
requires = ["firewall-party-a"]
"@
        Set-Content -LiteralPath $script:Walled -Encoding utf8 -Value @"
[[openings]]
capability = "firewall-party-a"
direction = "inbound"
from = "EXT1"
to = "$first"
protocol = "http"
path = "orders-from-party-a"

[[openings]]
capability = "firewall-party-c"
direction = "inbound"
from = "EXT2"
to = "$script:Third"
protocol = "http"
path = "orders-from-party-c"
"@
    }

    It 'is told apart, each disagreement in a sentence' {
        [string[]] $said = @(
            Get-FirewallDisagreement -Cluster $script:Drifted -Firewall $script:Walled)

        $said | Should-ContainCollection (
            "$script:Third is no node of the cluster, yet firewall-party-c opens it")
        $said | Should-ContainCollection (
            'Orders from Party-C requires firewall-party-a, and no inbound ' +
            'opening of it is at orders-from-party-c')
        $said.Count | Should-Be 2 -Because (
            "$script:Second's firewall-party-b is no capability of this firewall: " +
            'placement alone reads it')
    }
}

Describe 'The decks draw the firewall''s wiring' -ForEach @(
    @{ Deck = 'Xmip-reference-environment.pptx'; Slide = 1 }
    @{ Deck = 'Xmip-overview_en-US.pptx'; Slide = 7 }
) {
    BeforeAll {
        [string] $script:Deck =
        Join-Path -Path $script:Root -ChildPath "asset/brand/presentation/$Deck"
        # Git LFS keeps the decks: where only its pointer was checked out,
        # there is no drawing to read.
        [byte[]] $head = [byte[]]::new(7)
        [int] $read = 0
        [IO.FileStream] $stream = [IO.File]::OpenRead($script:Deck)
        try {
            $read = $stream.Read($head, 0, $head.Length)
        }
        finally {
            $stream.Dispose()
        }
        [bool] $script:Pointer = [Text.Encoding]::ASCII.GetString($head, 0, $read) -eq 'version'
    }

    It 'joins each far end on slide <Slide> of <Deck> to the nodes the file opens, no other' {
        if ($script:Pointer) {
            Set-ItResult -Skipped -Because "$Deck is a Git LFS pointer here"
            return
        }

        [string[]] $file = @(Get-FirewallPair -Firewall $script:Firewall)
        [string[]] $named = @($file -split ' ' | Sort-Object -Unique)

        Get-DrawnPair -Path $script:Deck -Slide $Slide -Named $named | Should-BeCollection $file
    }
}
