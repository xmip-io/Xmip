# The deploy profiles and sites (ADR-0015, amendment 2026-10-01). A site under
# deploy/site picks a target and its node roles from the profiles under
# deploy/profile, and the technologies its user chose (amendment 2026-10-19),
# and Build-XmipService turns it into a build. This holds the estate to it:
# every built technology is mounted where the landing builds and tests it and
# has tests of its own, the role files are the node's own role words, every
# feature named is the root crate's, and every site resolves, or is refused
# exactly where its target says. The deploy files name a site that exists.

using namespace System.Collections.Generic

[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '',
    Justification = 'The nfpm stub and the cargo record are found as a program is: globally')]
param()

BeforeDiscovery {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    $script:SiteName = @(
        Get-ChildItem -LiteralPath (
            Join-Path -Path $script:Root -ChildPath 'deploy/site') -Filter '*.xmip' |
            ForEach-Object { @{ Name = $_.BaseName } }
    )
}

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    $script:Manifest =
    Get-XmipManifest -Path (Join-Path -Path $script:Root -ChildPath 'architecture.toml')

    # Everything the tests ask, read once through the module's own readers
    # and handed out as plain values.
    $script:Read = InModuleScope Xmip -Parameters @{
        Root     = $script:Root
        Manifest = $script:Manifest
    } {
        param($Root, $Manifest)

        [object[]] $technology = @(Get-XmipBuiltTechnology -Manifest $Manifest)
        [hashtable] $read = @{
            Technology = $technology
            Cargo      = Get-XmipRootCargo -Root $Root
            Profile    = @{}
            SiteTarget = @{}
        }

        foreach ($kind in 'target', 'role') {
            $read.Profile[$kind] = [ordered] @{}

            foreach ($name in @(Get-XmipProfileName -Root $Root -Kind $kind)) {
                $file = Get-XmipProfile -Root $Root -Kind $kind -Name $name
                $refuses = Get-TomlValue -Node $file -Name 'refuses' -Default @{}

                $read.Profile[$kind][$name] = @{
                    Features = @(Get-TomlValue -Node $file -Name 'features' -Default @())
                    Refuses  = @(Get-TomlKey -Node $refuses)
                    Roles    = @(Get-TomlValue -Node $file -Name 'roles' -Default @())
                    Instead  = $null -ne (Get-TomlValue -Node $file -Name 'instead')
                }
            }
        }

        # Where each crate is, and what the landing builds and tests: every
        # declared module, nested included (Get-XmipDeclaredModule).
        $read.Crate = @{}

        foreach ($crate in @(Get-XmipEstateCrate -RepositoryRoot $Root)) {
            $read.Crate[$crate.Name] = $crate.Directory
        }

        $read.Declared = @(Get-XmipDeclaredModule -RepositoryRoot $Root)
        $read.Declared += @(Get-XmipHostedCrate -RepositoryRoot $Root | ForEach-Object Path)
        # Each [workspace.dependencies] key to its package, which a crate's
        # source names another crate by.
        $read.Workspace = Get-XmipWorkspaceDependency -RepositoryRoot $Root

        [string] $sites = Join-Path -Path $Root -ChildPath 'deploy/site'

        foreach ($file in Get-ChildItem -LiteralPath $sites -Filter '*.xmip') {
            $site = Read-XmipToml -Path $file.FullName
            $read.SiteTarget[$file.BaseName] = [string] (Get-TomlValue -Node $site -Name 'target')
        }

        return $read
    }

    function Resolve-XmipTestSite {
        param([string] $Site)

        InModuleScope Xmip -Parameters @{
            Root     = $script:Root
            Site     = $Site
            Manifest = $script:Manifest
        } {
            param($Root, $Site, $Manifest)
            Resolve-XmipSite -Root $Root -Site $Site -Manifest $Manifest
        }
    }

    # Each crate's Rust source, read once.
    $script:Source = @{}

    # The text of every Rust file under the crate `Package`'s `src`, or a
    # capability's `.src`; nothing where it has neither.
    function Read-XmipTestSource {
        param([string] $Package)

        if ($script:Source.ContainsKey($Package)) {
            return $script:Source[$Package]
        }

        [string] $text = ''
        [string] $directory = $script:Read.Crate[$Package]

        foreach ($folder in 'src', '.src') {
            [string] $source = $directory ? (Join-Path -Path $directory -ChildPath $folder) : ''

            if ($source -and (Test-Path -LiteralPath $source)) {
                $text = (Get-ChildItem -LiteralPath $source -Filter '*.rs' -File -Recurse |
                        Get-Content -Raw) -join "`n"
                break
            }
        }

        $script:Source[$Package] = $text
        return $text
    }

    # The packages the crate `Package` names through the workspace
    # (`<key> = { workspace = true }`).
    function Get-XmipTestDependency {
        param([string] $Package)

        [string] $manifest = Join-Path -Path $script:Read.Crate[$Package] -ChildPath 'Cargo.toml'
        [string] $entry = '(?m)^(?<key>[\w-]+)\s*=\s*\{[^}\r\n]*\bworkspace\s*=\s*true'

        [regex]::Matches((Get-Content -LiteralPath $manifest -Raw), $entry) |
            ForEach-Object { $script:Read.Workspace[$_.Groups['key'].Value] } |
            Where-Object { $_ }
    }

    # The crates a constant a path names may be written in, read in the
    # crate `Package`: the crate its first segment names, `ssh` in
    # `ssh::userauth::PUBLICKEY`; else `Package` and the crates it names.
    function Get-XmipTestCandidate {
        param([string] $Package, [string] $Path)

        [string] $key = (($Path -split '::')[0]) -replace '_', '-'

        if ($Path -match '::' -and $script:Read.Workspace.ContainsKey($key)) {
            return $script:Read.Workspace[$key]
        }

        $Package
        Get-XmipTestDependency -Package $Package
    }

    # The text the `&str` expression `Expression` reads, in the crate
    # `Package`: a string literal, or the constant a path names, where it is
    # written; nothing where it is neither.
    function Resolve-XmipTestText {
        param([string] $Expression, [string] $Package, [int] $Depth = 0)

        if ($Expression -match '^\s*"(?<text>[^"]*)"\s*$') {
            return $Matches['text']
        }

        if ($Depth -gt 4 -or $Expression -notmatch '^\s*(?<path>(?:\w+::)*(?<name>\w+))\s*$') {
            return $null
        }

        [string] $path = $Matches['path']
        [string] $written = "const\s+$($Matches['name'])\s*:\s*&(?:'static\s+)?str\s*=\s*([^;]+);"

        foreach ($crate in @(Get-XmipTestCandidate -Package $Package -Path $path)) {
            $found = [regex]::Match((Read-XmipTestSource -Package $crate), $written)

            if ($found.Success) {
                $named = @{ Expression = $found.Groups[1].Value; Package = $crate }
                return Resolve-XmipTestText @named -Depth ($Depth + 1)
            }
        }

        return $null
    }

    # The forms the expression `Expression` lists, read in the crate
    # `Package`, each its frame and its name: every
    # `Form::new(Frame::<frame>, <name>)` it writes, or else every constant
    # form or slice of forms it names, `aws::signing::OWN`, where written.
    function Get-XmipTestForm {
        param([string] $Expression, [string] $Package, [int] $Depth = 0)

        [string] $made = 'Form::new\(\s*(?:\w+::)*Frame::(?<frame>\w+)\s*,' +
        '\s*(?<name>[^,)]+?)\s*,?\s*\)'
        $written = [regex]::Matches($Expression, $made)

        foreach ($one in $written) {
            [pscustomobject] @{
                Frame = $one.Groups['frame'].Value
                Name  = Resolve-XmipTestText -Expression $one.Groups['name'].Value -Package $Package
            }
        }

        if ($written.Count -gt 0 -or $Depth -gt 4) {
            return
        }

        [string[]] $mentioned = @(
            [regex]::Matches($Expression, '(?:\w+::)*\w+') | ForEach-Object Value
        )

        foreach ($path in $mentioned) {
            [string] $name = ($path -split '::')[-1]
            [string] $form = "const\s+$name\s*:\s*&?(?:'static\s+)?\[?\s*(?:\w+::)*Form\s*\]?\s*="

            foreach ($crate in @(Get-XmipTestCandidate -Package $Package -Path $path)) {
                $found = [regex]::Match((Read-XmipTestSource -Package $crate), "$form\s*([^;]+);")

                if ($found.Success) {
                    $named = @{ Expression = $found.Groups[1].Value; Package = $crate }
                    Get-XmipTestForm @named -Depth ($Depth + 1)
                    break
                }
            }
        }
    }

    # The frames the crate `Package` carries an identity in, as its source
    # declares them (`transport::Configured::FRAMES`; ADR-0019, amendment
    # 2026-12-04): each `Frame::<name>` a `const FRAMES` of its lists, or,
    # where one names another crate's, `kafka::KafkaTransport::FRAMES`, that
    # crate's. A SQL technology declaring none carries its wire's: a member
    # of a family, `SqlTransport<Plugged<...>>`, the family's
    # (`transport::sql::family`), any other the wire's default,
    # `transport::sql::Wire::FRAMES`, read where the capability declares them.
    function Get-XmipTestFrame {
        param([string] $Package)

        [string] $declared = 'const\s+FRAMES\s*:[^=]*=\s*(?<value>[^;]+);'
        [string] $text = Read-XmipTestSource -Package $Package
        $found = [regex]::Matches($text, $declared)

        if ($found.Count -eq 0 -and $text -match '\bSqlTransport<') {
            [string] $transport = $script:Read.Crate['xmip-core-transport']
            [string] $wire = $text -match '\bPlugged<' ? 'family' : 'wire'
            [string] $source = Join-Path -Path $transport -ChildPath ".src/sql/$wire.rs"
            $found = [regex]::Matches((Get-Content -LiteralPath $source -Raw), $declared)
        }

        foreach ($one in $found) {
            [string] $value = $one.Groups['value'].Value
            [string[]] $frame = @(
                [regex]::Matches($value, '\bFrame::(?<frame>\w+)') |
                    ForEach-Object { $_.Groups['frame'].Value }
            )

            if ($frame.Count -gt 0) {
                $frame
            }
            elseif ($value -match '^\s*(?<key>\w+)::[\w:]*\bFRAMES\s*$' -and
                $script:Read.Workspace.ContainsKey($Matches['key'])) {
                Get-XmipTestFrame -Package $script:Read.Workspace[$Matches['key']]
            }
        }
    }

    # The forms the crate `Package`'s own secret goes out in, as its source
    # declares them (`transport::Configured::OWN`), each its frame and name.
    function Get-XmipTestOwn {
        param([string] $Package)

        [string] $declared = 'const\s+OWN\s*:[^=]*=\s*(?<value>[^;]+);'

        foreach ($one in [regex]::Matches((Read-XmipTestSource -Package $Package), $declared)) {
            Get-XmipTestForm -Expression $one.Groups['value'].Value -Package $Package
        }
    }

    # The forms the crate `Package` carries an identity in, each its frame
    # and name: in a frame its own secret's forms name, those forms; in every
    # other frame it carries, any form of the frame, named `*`.
    function Get-XmipTestCarried {
        param([string] $Package)

        [object[]] $own = @(Get-XmipTestOwn -Package $Package)

        foreach ($frame in @(Get-XmipTestFrame -Package $Package | Sort-Object -Unique)) {
            [object[]] $named = @($own | Where-Object Frame -CEQ $frame)

            if ($named.Count -gt 0) {
                $named
            }
            else {
                [pscustomobject] @{ Frame = $frame; Name = '*' }
            }
        }
    }

    # `Feature` and every feature of the root crate it turns on, as cargo
    # expands them.
    function Get-XmipTestFeature {
        param([string] $Feature, [hashtable] $Seen = @{})

        if ($Seen.ContainsKey($Feature)) {
            return
        }

        $Seen[$Feature] = $true
        $Feature

        foreach ($item in @($script:Read.Cargo.Enables[$Feature])) {
            if ($item -and $script:Read.Cargo.Enables.ContainsKey($item)) {
                Get-XmipTestFeature -Feature $item -Seen $Seen
            }
        }
    }
}

# "Test all" (the owner, 2026-10-19; ADR-0015, amendment 2026-10-19): a
# node's technologies are its user's choice, so every built technology is
# one a user may choose, and each is built and tested. The landing builds
# every declared module with every feature it declares and runs its tests
# (Publish-XmipChange, Test-XmipRustChange); this holds each built technology to
# being such a module, with tests of its own.
Describe 'Every built technology is built and tested' {
    It 'finds something built' {
        $script:Read.Technology.Count | Should-BeGreaterThan 50
    }

    It 'mounts every built technology as a module the landing verifies' {
        [string] $prefix = ($script:Root -replace '\\', '/').TrimEnd('/') + '/'
        [string[]] $wrong = @(
            foreach ($name in $script:Read.Technology.Name) {
                [string] $directory = $script:Read.Crate[$name]

                if (-not $directory) {
                    "$name is declared built and mounted nowhere"
                    continue
                }

                [string] $mount = $directory.Substring($prefix.Length)

                if ($mount -cnotin $script:Read.Declared) {
                    "$name, at $mount, is no declared module"
                }
            }
        )

        $wrong | Should-BeCollection -Count 0
    }

    It 'finds tests in every built technology' {
        [string] $output = '[\\/](target|target-[^\\/]+)[\\/]'
        [string[]] $untested = @(
            foreach ($name in $script:Read.Technology.Name) {
                [string] $directory = $script:Read.Crate[$name]

                if (-not $directory) {
                    continue
                }

                [object[]] $source = @(
                    Get-ChildItem -LiteralPath $directory -Filter '*.rs' -File -Recurse |
                        Where-Object { $_.FullName -notmatch $output }
                )
                $found = $source | Select-String -Pattern '#[test]' -SimpleMatch -List

                if ($null -eq $found) {
                    "$name has no test"
                }
            }
        )

        $untested | Should-BeCollection -Count 0
    }
}

Describe 'The profiles name what exists' {
    It 'has a role file for exactly the node''s role words' {
        [string[]] $word = @(InModuleScope Xmip { Get-XmipNodeRoleWord })

        @($script:Read.Profile['role'].Keys | Sort-Object) |
            Should-BeCollection @($word | Sort-Object)
    }

    It 'names only the root crate''s features, in every target and role' {
        [string[]] $declared = @($script:Read.Cargo.Features)
        [string[]] $unknown = @(
            foreach ($kind in 'target', 'role') {
                foreach ($entry in $script:Read.Profile[$kind].GetEnumerator()) {
                    @($entry.Value.Features) + @($entry.Value.Refuses) |
                        Where-Object { $_ -cnotin $declared } |
                        ForEach-Object { "$kind $($entry.Key): $_" }
                }
            }
        )

        $unknown | Should-BeCollection -Count 0
    }

    It 'composes roles only of roles' {
        [string[]] $role = @($script:Read.Profile['role'].Keys)
        [string[]] $unknown = @(
            $script:Read.Profile['role'].Values.Roles | Where-Object { $_ -cnotin $role }
        )

        $unknown | Should-BeCollection -Count 0
    }
}

Describe 'Every site becomes a build, or is refused where its target says' {
    It 'reports platform capabilities for the requested build even on another host' {
        InModuleScope Xmip {
            Get-XmipBuildPlatform -CargoArgument '--target', 'x86_64-pc-windows-msvc' |
                Should-BeLikeString 'Windows*Unix socket transport unavailable*'
            Get-XmipBuildPlatform -CargoArgument '--target=aarch64-unknown-linux-gnu' |
                Should-BeLikeString 'Linux*Unix socket transport available*'
            Get-XmipBuildPlatform -CargoArgument '--target', 'aarch64-apple-darwin' |
                Should-BeLikeString 'macOS*development and Operations only*'
            Get-XmipBuildPlatform -CargoArgument '--target', 'custom.json' |
                Should-BeLikeString '*unverified*'
        }
    }

    It 'has a site for every target' {
        [string[]] $used = @($script:Read.SiteTarget.Values)

        @($script:Read.Profile['target'].Keys | Where-Object { $_ -notin $used }) |
            Should-BeCollection -Count 0
    }

    It 'resolves <Name>' -ForEach $script:SiteName {
        [string] $target = $script:Read.SiteTarget[$Name]

        if ($script:Read.Profile['target'][$target].Instead) {
            { Resolve-XmipTestSite -Site $Name } |
                Should-Throw -ExceptionMessage "REFUSED: site $Name *--manifest-path*"
            return
        }

        $plan = Resolve-XmipTestSite -Site $Name

        $plan.Target | Should-Be $target
        $plan.Platform | Should-Be (InModuleScope Xmip { Get-XmipBuildPlatform })
        $plan.Command | Should-BeLikeString 'cargo build --bin xmip-service --no-default-features *'
        foreach ($required in $script:Read.Cargo.Required) {
            $plan.Features | Should-ContainCollection $required
        }
    }

    It 'builds the technologies its site names, and links those it can' {
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'chosen.xmip'
        Set-Content -LiteralPath $path -Value @(
            'target = "server"'
            'roles = ["receiving"]'
            'technologies = ["xmip-core-transport-smtp", "xmip-core-transport-aws-s3",'
            '    "xmip-core-transport-aws"]'
        )

        $plan = Resolve-XmipTestSite -Site $path

        $plan.Technologies | Should-BeCollection @(
            'xmip-core-transport-smtp', 'xmip-core-transport-aws-s3', 'xmip-core-transport-aws'
        )
        $plan.Features | Should-ContainCollection 'transport-smtp'
        # Presenting the secret its Location names, aws-s3 is linked since
        # 2026-11-25; aws, what AWS's transports speak and no transport, is
        # not (architecture.toml, linked-transports). It was zigbee until
        # 2026-11-27, when zigbee and Bluetooth were linked on Linux.
        $plan.Features | Should-ContainCollection 'transport-aws-s3'
        $plan.Unlinked | Should-BeCollection @('xmip-core-transport-aws')
    }

    # A contract, a path, an engine and OpenPGP are chosen as a transport is
    # (ADR-0015, amendment 2027-01-02; problem 740): what the site names and
    # nothing beside it.
    It 'links the contracts, paths and engines its site names, and no other' {
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'validating.xmip'
        Set-Content -LiteralPath $path -Value @(
            'target = "server"'
            'roles = ["receiving"]'
            'technologies = ["xmip-core-contract-json-schema", "xmip-core-path-dot",'
            '    "xmip-core-transform-xslt", "xmip-core-prepare-rpgp"]'
        )

        $plan = Resolve-XmipTestSite -Site $path

        $plan.Unlinked | Should-BeCollection -Count 0
        @($plan.Features -match '^(contract|path|transform|prepare)-') | Should-BeCollection @(
            'contract-json-schema', 'path-dot', 'prepare-rpgp', 'transform-xslt')
    }

    It 'has a feature for every contract, path and engine the units can carry' {
        [string] $unit = [System.IO.File]::ReadAllText((Join-Path -Path $script:Root -ChildPath (
                    'module/core/capability/unit/Cargo.toml')))
        [string[]] $carried = @(
            [regex]::Matches($unit, '(?m)^((?:contract|path|transform|prepare)-[a-z0-9-]+) = ') |
                ForEach-Object -Process { $_.Groups[1].Value })

        $carried.Count | Should-BeGreaterThan 20
        foreach ($feature in $carried) {
            $script:Read.Cargo.Linked["xmip-core-$feature"] | Should-Be $feature
        }
    }

    # Site chooses (the owner, 2026-10-20; ADR-0015, amendment 2026-10-20):
    # an archive target is a technology like every other, and the role that
    # archives brings the archive feature, not the targets.
    It 'builds the archive targets its site names, beside its role''s archive feature' {
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'archived.xmip'
        Set-Content -LiteralPath $path -Value @(
            'target = "server"'
            'roles = ["sending"]'
            'technologies = ["xmip-core-archive-parquet"]'
        )

        $plan = Resolve-XmipTestSite -Site $path

        $plan.Technologies | Should-BeCollection @('xmip-core-archive-parquet')
        $plan.Features | Should-ContainCollection 'archive'
        $plan.Features | Should-ContainCollection 'retain'
        @($plan.PSObject.Properties.Name) | Should-NotContainCollection 'Archives'
    }

    It 'refuses a role the target refuses a feature of, in words' {
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'roaming.xmip'
        Set-Content -LiteralPath $path -Value @(
            'target = "computer"'
            'roles = ["operational"]'
            'technologies = ["xmip-core-transport-smtp"]'
        )

        { Resolve-XmipTestSite -Site $path } | Should-Throw -ExceptionMessage (
            'REFUSED: site roaming cannot be built. role operational needs cluster, ' +
            'which the computer target refuses: *')
    }

    It 'refuses a site naming no profile there is' {
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'unknown.xmip'
        Set-Content -LiteralPath $path -Value @(
            'target = "server"'
            'roles = ["astronomy"]'
        )

        { Resolve-XmipTestSite -Site $path } |
            Should-Throw -ExceptionMessage "REFUSED: there is no role called 'astronomy'*"
    }

    It 'refuses a site naming no built technology' {
        [string] $path = Join-Path -Path $TestDrive -ChildPath 'unbuilt.xmip'
        Set-Content -LiteralPath $path -Value @(
            'target = "server"'
            'roles = ["receiving", "work-processing", "sending"]'
            'technologies = ["xmip-core-transport-file", "xmip-core-transport-telescope"]'
        )

        { Resolve-XmipTestSite -Site $path } | Should-Throw -ExceptionMessage (
            'REFUSED: site unbuilt names xmip-core-transport-telescope, ' +
            'which is no built technology*')
    }
}

# Each sign-in mechanism is declared by its own module since 2026-12-04
# (ADR-0068), and a node refuses a Party identified under a mechanism its
# build links no module for. The System Tests start their Storage nodes as the
# deploy's site builds xmip-service, and the Reference Environment's Parties
# are known by mutual TLS: the site linked none, every Storage node refused
# its slice, and the roll of the checks failed (found 2026-12-04).
Describe 'The deploy''s site links what the Reference Environment''s Parties are known by' {
    It 'links every mechanism a Party of the Reference Environment is identified under' {
        [string] $site = InModuleScope Xmip { $script:XmipDeploySite }
        [string] $environment = Join-Path -Path $script:Root -ChildPath (
            'test/core/system-test/configuration/Common Recommended Environment.xmip')
        [string] $text = Get-Content -LiteralPath $environment -Raw
        [string[]] $mechanism = @(
            [regex]::Matches($text, '\{\s*mechanism\s*=\s*"(?<name>[^"]+)"\s*,\s*purpose') |
                ForEach-Object { $_.Groups['name'].Value } |
                Sort-Object -Unique
        )

        $mechanism | Should-NotBeNull -Because (
            'the Reference Environment identifies its Parties')
        $plan = Resolve-XmipTestSite -Site $site
        foreach ($name in $mechanism) {
            $plan.Features | Should-ContainCollection "identity-$name" -Because (
                "a Party is identified under $name, and $site must link its module")
        }
    }
}

# A Location is handed a Party's identity only where a linked presenter says
# it in a frame the technology carries, and Xmip's own certificate only where
# a presenter of one is linked (module/platform/runtime/src/presenting.rs).
# Twelve transports that log in linked no password presenter (open problem
# 304), seven that present a client certificate no mutual-tls one, and
# Event Grid no api-key one (open problem 321): a Party's identity, and
# Xmip's own certificate, reached none of them in the service the root
# builds (ADR-0019, amendment 2026-12-05; the owner, 2026-12-05: *Yes, link
# them all*). A transport carries each frame it declares in the forms its
# own secret goes out in where it names them, and any form of the frame
# where not; what each carries and what each presenter says are read from
# their own declarations, never listed here.
Describe 'Every transport links the presenter of each secret it presents' {
    It 'links each presenter that says an identity in a form a transport carries' {
        [string] $declares = 'pub\s+const\s+\w+\s*:\s*Form\s*=\s*(Form::new\([^;]+);'
        [object[]] $presenter = @(
            foreach ($entry in $script:Read.Cargo.Linked.GetEnumerator()) {
                [string] $text = Read-XmipTestSource -Package $entry.Key
                [object[]] $form = @(
                    [regex]::Matches($text, $declares) | ForEach-Object {
                        Get-XmipTestForm -Expression $_.Groups[1].Value -Package $entry.Key
                    }
                )

                if ($text -match '\bimpl\s+(?:\w+::)*Presenter\s+for\b' -and $form.Count -gt 0) {
                    [pscustomobject] @{ Package = $entry.Key; Feature = $entry.Value; Form = $form }
                }
            }
        )

        $presenter.Count | Should-BeGreaterThan 10 -Because 'the root links modules that present'
        @($presenter | Where-Object Package -CEQ 'xmip-core-identity-password').Form.Frame |
            Should-ContainCollection 'Login' -Because (
                'the password''s presenter says one in a login')

        # Unread names arrive from the presenters and from the carriers both.
        [List[string]] $unread = [List[string]]::new(
            [string[]] @(
                foreach ($one in $presenter) {
                    $one.Form | Where-Object { $null -eq $_.Name } |
                        ForEach-Object { "$($one.Package) says a $($_.Frame) form" }
                }
            ))
        [int] $carriers = 0
        [string[]] $unlinked = @(
            foreach ($entry in $script:Read.Cargo.Linked.GetEnumerator()) {
                [object[]] $carried = @(Get-XmipTestCarried -Package $entry.Key)

                if ($carried.Count -eq 0) {
                    continue
                }

                $carriers++
                $unread.AddRange([string[]] @(
                        $carried | Where-Object { $null -eq $_.Name } |
                            ForEach-Object { "$($entry.Key) goes out in a $($_.Frame) form" }
                    ))
                [string[]] $closure = @(Get-XmipTestFeature -Feature $entry.Value)

                foreach ($one in $presenter) {
                    [string[]] $says = @(
                        foreach ($form in $one.Form) {
                            [object[]] $in = @($carried | Where-Object {
                                    $_.Frame -ceq $form.Frame -and
                                    ($_.Name -ceq '*' -or $_.Name -ceq $form.Name)
                                })

                            if ($in.Count -gt 0) {
                                "$($form.Frame) '$($form.Name)'"
                            }
                        }
                    )

                    if ($says.Count -gt 0 -and $one.Feature -cnotin $closure) {
                        "$($entry.Value) carries $($says -join ', ') and links no $($one.Feature)"
                    }
                }
            }
        )

        $carriers | Should-BeGreaterThan 20 -Because (
            'every transport that presents is read, so the check is not passing on nothing')
        $unread |
            Should-BeCollection -Count 0 -Because 'each form''s name is read where it is written'
        $unlinked | Should-BeCollection -Count 0 -Because (
            "a Party's identity goes out only where its presenter is linked:`n" +
            ($unlinked -join "`n"))
    }
}

Describe 'The deploy files name a site' {
    It 'names, in <_>, a site that exists' -ForEach @(
        'deploy/dsc/ansible/roles/xmip_node/defaults/main.yml'
    ) {
        [string] $text = Get-Content -LiteralPath (Join-Path -Path $script:Root -ChildPath $_) -Raw

        [string] $named = '(?m)^\s*(site|xmip_site): deploy/site/(?<site>[a-z0-9-]+)\.xmip\s*$'

        $text -match $named | Should-BeTrue -Because "$_ names the site its node is built from"
        Test-Path -LiteralPath (
            Join-Path -Path $script:Root -ChildPath "deploy/site/$($Matches['site']).xmip") |
            Should-BeTrue
    }
}

# The packages (ADR-0015, amendment 2026-10-13). Each installs by running
# xmip-service's own install switch and removes by its uninstall switch, so
# no package holds a copy of the layout, the starter or the registration;
# and a package this estate has not built says so where it is described.
Describe 'The packages under deploy/package' {
    BeforeAll {
        $script:Package = Join-Path -Path $script:Root -ChildPath 'deploy/package'
    }

    It 'reads <_> as XML' -ForEach @(
        'windows/Package.wxs'
        'windows/Xmip.wixproj'
        'macos/distribution.xml'
    ) {
        $null =
        [xml] (Get-Content -LiteralPath (Join-Path -Path $script:Package -ChildPath $_) -Raw)
    }

    It 'installs and removes, in <Path>, through xmip-service' -ForEach @(
        @{ Path = 'windows/Package.wxs'; Switch = '--install', '--uninstall' }
        @{ Path = 'linux/postinstall.sh'; Switch = @('--install') }
        @{ Path = 'linux/preremove.sh'; Switch = @('--uninstall') }
        @{ Path = 'macos/scripts/postinstall'; Switch = @('--install') }
    ) {
        [string] $text =
        Get-Content -LiteralPath (Join-Path -Path $script:Package -ChildPath $Path) -Raw

        $text | Should-MatchString 'xmip-service'
        foreach ($named in $Switch) {
            $text | Should-MatchString ([regex]::Escape($named))
        }
    }

    It 'says, in <_>, that it is written and not built' -ForEach @(
        'macos/distribution.xml'
        'macos/scripts/postinstall'
    ) {
        Get-Content -LiteralPath (Join-Path -Path $script:Package -ChildPath $_) -Raw |
            Should-MatchString 'WRITTEN, NOT (BUILT|RUN)'
    }

    It 'refuses a .deb or .rpm off Linux, naming what its build needs' {
        if ($IsLinux) {
            Set-ItResult -Skipped -Because 'Checks package rejection outside Linux'
            return
        }
        foreach ($kind in 'deb', 'rpm') {
            {
                InModuleScope Xmip -Parameters @{ Kind = $kind } {
                    param($Kind)
                    Assert-XmipPackageBuildable -Package $Kind
                }
            } | Should-Throw -ExceptionMessage ("REFUSED: -Package $kind is not built on " +
                "this machine. A .$kind is built on Linux*")
        }
    }

    It 'builds a .deb or .rpm on Linux where nfpm is, and refuses it where not' {
        if ( -not $IsLinux) {
            Set-ItResult -Skipped -Because 'Requires Linux packaging support'
            return
        }
        InModuleScope Xmip {
            Mock Get-Command { [pscustomobject] @{ Name = 'nfpm' } } -ParameterFilter {
                $Name -eq 'nfpm' }
            Assert-XmipPackageBuildable -Package 'deb', 'rpm'
            Mock Get-Command { $null } -ParameterFilter { $Name -eq 'nfpm' }
            { Assert-XmipPackageBuildable -Package 'rpm' } |
                Should-Throw -ExceptionMessage '*made by nfpm 2.48, which is not on PATH*'
        }
    }

    It 'makes the <_> by nfpm.yaml from the staged binaries, version and amd64' -ForEach @(
        'deb', 'rpm') {
        [string] $stage = Join-Path -Path $TestDrive -ChildPath 'stage'
        $global:XmipTestNfpm = @()
        function global:nfpm {
            $global:XmipTestNfpm = @($args) + @("dir=$($env:XMIP_BINARY_DIRECTORY)",
                "version=$($env:XMIP_VERSION)", "arch=$($env:XMIP_ARCH)", "at=$(Get-Location)")
            $global:LASTEXITCODE = 0
        }
        try {
            [string] $made = InModuleScope Xmip -Parameters @{ Kind = $_; Stage = $stage
                Root = $script:Root; Output = [string] $TestDrive
            } {
                param($Kind, $Stage, $Root, $Output)
                [hashtable] $made = @{ Root = $Root; Site = 'personal-computer'; Version = '0.1.1'
                    Architecture = 'x64'; Stage = $Stage; Output = $Output; Kind = $Kind
                }
                New-XmipLinuxPackage @made 6> $null
            }
        }
        finally {
            # The global function itself: a scope in a provider path names none.
            Remove-Item -Path 'Function:\nfpm'
        }
        $made | Should-Be (
            Join-Path -Path $TestDrive -ChildPath "xmip-0.1.1-personal-computer-linux-x64.$_")
        $global:XmipTestNfpm[0..6] | Should-BeCollection @(
            'package', '--config', 'nfpm.yaml', '--packager', $_, '--target', $made)
        $global:XmipTestNfpm |
            Should-ContainCollection "dir=$(Join-Path -Path $stage -ChildPath 'xmip/bin')"
        $global:XmipTestNfpm | Should-ContainCollection 'version=0.1.1'
        $global:XmipTestNfpm | Should-ContainCollection 'arch=amd64'
        $global:XmipTestNfpm |
            Should-ContainCollection "at=$(Join-Path -Path $script:Package -ChildPath 'linux')"
        # Gone on Windows; empty on Linux, where a $null put back reaches .NET as ''.
        [string] $env:XMIP_ARCH | Should-BeEmptyString -Because 'the variables are put back'
    }

    It 'names, in nfpm.yaml, scripts that exist' {
        [string] $linux = Join-Path -Path $script:Package -ChildPath 'linux'
        [string] $text =
        Get-Content -LiteralPath (Join-Path -Path $linux -ChildPath 'nfpm.yaml') -Raw

        $named = [regex]::Matches($text, '(?m)^\s+\w+: \./(?<file>\S+)\s*$')

        $named.Count | Should-Be 2 -Because 'nfpm.yaml names postinstall.sh and preremove.sh'
        foreach ($entry in $named) {
            Test-Path -LiteralPath (Join-Path -Path $linux -ChildPath $entry.Groups['file'].Value) |
                Should-BeTrue
        }
    }

    # The command line ships in every package (ADR-0015, amendment
    # 2026-11-19): what each declares is Get-XmipPackageProgram's list, the
    # one list of the programs, and `xmip` is on PATH where there is an
    # installer.
    It 'names, in <Path>, exactly the programs every package carries' -ForEach @(
        @{
            Path    = 'windows/Package.wxs'
            System  = 'windows'
            Pattern = '\$\(var\.BinaryDirectory\)\\(?<file>[^"]+)"'
        }
        @{
            Path    = 'linux/nfpm.yaml'
            System  = 'linux'
            Pattern = '(?m)^\s+- src: \$\{XMIP_BINARY_DIRECTORY\}/(?<file>\S+)\s*$'
        }
        @{
            Path    = 'archive/README.md'
            System  = 'windows'
            Pattern = '(?m)^\| `bin/(?<file>[^`]+)`'
        }
    ) {
        [string] $text =
        Get-Content -LiteralPath (Join-Path -Path $script:Package -ChildPath $Path) -Raw
        [string[]] $named = @(
            [regex]::Matches($text, $Pattern) | ForEach-Object { $_.Groups['file'].Value })
        [string[]] $program = @(
            InModuleScope Xmip -Parameters @{ System = $System } {
                param($System)
                (Get-XmipPackageProgram -System $System).File
            })

        if ($Path -like 'archive/*') {
            # The archive's README names a program as every system does, with
            # its .exe said beside it.
            $program = @($program -replace '\.exe$', '')
        }

        $named.Count | Should-Be 3
        @($named | Sort-Object) | Should-BeCollection @($program | Sort-Object)
    }

    It 'puts the MSI''s bin folder on the machine''s PATH with xmip.exe, while installed' {
        [xml] $wxs = Get-Content -LiteralPath (
            Join-Path -Path $script:Package -ChildPath 'windows/Package.wxs') -Raw
        [hashtable] $namespace = @{ w = 'http://wixtoolset.org/schemas/v4/wxs' }
        [object[]] $found = @(
            Select-Xml -Xml $wxs -XPath '//w:Environment[@Name="PATH"]' -Namespace $namespace)

        $found.Count | Should-Be 1
        [Xml.XmlElement] $row = $found[0].Node
        $row.GetAttribute('Value') | Should-Be '[BINFOLDER]'
        $row.GetAttribute('Action') | Should-Be 'set'
        $row.GetAttribute('Part') | Should-Be 'last'
        $row.GetAttribute('System') | Should-Be 'yes'
        $row.GetAttribute('Permanent') | Should-Be 'no'

        # In the component that installs xmip.exe, so the two go together.
        [Xml.XmlElement] $component = $row.ParentNode
        $component.GetAttribute('Directory') | Should-Be 'BINFOLDER'
        $component.GetElementsByTagName('File')[0].GetAttribute('Source') |
            Should-BeLikeString '*\xmip.exe'
    }

    It 'links /usr/bin/xmip to the command line in the .deb and .rpm, run as xmip-service is' {
        $nfpm =
        Read-XmipTestYaml -Path (Join-Path -Path $script:Package -ChildPath 'linux/nfpm.yaml')
        [object[]] $content = @($nfpm['contents'])
        [object[]] $link = @($content | Where-Object { $_['type'] -eq 'symlink' })

        $link.Count | Should-Be 1
        $link[0]['src'] | Should-Be '/opt/xmip/bin/xmip'
        $link[0]['dst'] | Should-Be '/usr/bin/xmip'

        $service = $content | Where-Object { $_['dst'] -eq '/opt/xmip/bin/xmip-service' }
        $command = $content | Where-Object { $_['dst'] -eq '/opt/xmip/bin/xmip' }
        $command['file_info']['mode'] | Should-Be $service['file_info']['mode']
    }

    It 'links /usr/local/bin/xmip to the command line in the macOS postinstall' {
        Get-Content -LiteralPath (
            Join-Path -Path $script:Package -ChildPath 'macos/scripts/postinstall') -Raw |
            Should-MatchString ([regex]::Escape('ln -sf /opt/xmip/bin/xmip /usr/local/bin/xmip'))
    }

    It 'names xmip among the commands of the winget manifest, and the owner''s release' {
        [string] $msi = Join-Path -Path $TestDrive -ChildPath 'xmip-0.1.1-personal-computer-x64.msi'
        Set-Content -LiteralPath $msi -Value 'msi'

        [string] $folder = InModuleScope Xmip -Parameters @{
            Msi  = $msi
            Into = Join-Path -Path $TestDrive -ChildPath 'winget'
        } {
            param($Msi, $Into)
            Mock Get-XmipMsiProperty { '{00000000-0000-0000-0000-000000000000}' }
            New-XmipWingetManifest -Msi $Msi -Version '0.1.1' -Architecture x64 -Destination $Into
        }

        $installer =
        Read-XmipTestYaml -Path (Join-Path -Path $folder -ChildPath 'Xmip.Xmip.installer.yaml')
        @($installer['Commands']) | Should-BeCollection @('xmip')
        # Where architecture.toml's owner keeps Xmip (ADR-0016, amendment
        # 2026-12-04), read there rather than said again.
        [string] $release = "https://github.com/$($script:Manifest.owner)/Xmip/releases/"
        $installer['Installers'][0]['InstallerUrl'] | Should-BeLikeString "$release*"
    }

    Context 'A package''s staging, with cargo mocked' {
        BeforeAll {
            # An estate of its own: the root crate's version and the folders
            # of the library and the command line, members of its one
            # workspace. xmip-service is built, as Build-XmipService leaves
            # it; cargo writes what it builds where it would, and the command
            # line's build.rs the developer's cli.toml beside xmip.
            [string] $script:Estate = Join-Path -Path $TestDrive -ChildPath 'estate'
            [string] $script:Target = Join-Path -Path $TestDrive -ChildPath 'target'

            foreach ($folder in 'module/core/operation/operate', 'module/core/operation/cli') {
                $null = New-Item -ItemType Directory -Path (
                    Join-Path -Path $script:Estate -ChildPath $folder) -Force
            }
            Set-Content -LiteralPath (
                Join-Path -Path $script:Estate -ChildPath 'Cargo.toml') -Value @(
                '[package]', 'name = "xmip"', 'version = "0.1.1"')

            [object[]] $script:Program = @(InModuleScope Xmip { Get-XmipPackageProgram })
            $service = $script:Program | Where-Object -Property Kind -EQ 'Service'
            [string] $release = Join-Path -Path $script:Target -ChildPath 'release'
            $null = New-Item -ItemType Directory -Path $release -Force
            Set-Content -LiteralPath (
                Join-Path -Path $release -ChildPath $service.File) -Value $service.Kind

            [string] $script:Was = $env:CARGO_TARGET_DIR
            [string] $script:Before = (Get-Location).Path
            $env:CARGO_TARGET_DIR = $script:Target
            $global:XmipTestCargo = [List[object]]::new()

            try {
                $script:Made = InModuleScope Xmip -Parameters @{ Root = $script:Estate } {
                    param($Root)
                    Mock Invoke-XmipTool {
                        $global:XmipTestCargo.Add([pscustomobject] @{
                                Argument = @($Argument)
                                At       = (Get-Location).Path
                                Target   = $env:CARGO_TARGET_DIR
                            })
                        [string] $kind = ($Argument -contains '--lib') ? 'Library' : 'Command'
                        $one = Get-XmipPackageProgram | Where-Object -Property Kind -EQ $kind
                        [string] $into = Join-Path -Path $env:CARGO_TARGET_DIR -ChildPath 'release'
                        $null = New-Item -ItemType Directory -Path $into -Force
                        Set-Content -LiteralPath (
                            Join-Path -Path $into -ChildPath $one.File) -Value $kind

                        if ($kind -eq 'Command') {
                            Set-Content -LiteralPath (
                                Join-Path -Path $into -ChildPath 'cli.toml') -Value '[Xmip]'
                        }

                        [pscustomobject] @{ Passed = $true; Said = @() }
                    }
                    Mock New-XmipArchive { 'archive.zip' }
                    Mock Write-XmipStep { }

                    [hashtable] $asked = @{
                        Root          = $Root
                        Site          = 'personal-computer'
                        Package       = 'archive'
                        CargoArgument = '--release', '--locked'
                    }
                    New-XmipPackage @asked
                }
                $script:After = $env:CARGO_TARGET_DIR
                $script:Cargo = @($global:XmipTestCargo)
            }
            finally {
                $env:CARGO_TARGET_DIR = $script:Was
                Remove-Variable -Name XmipTestCargo -Scope Global
            }

            # -Force: off Windows, .local-work is hidden by its leading dot.
            [hashtable] $listing = @{
                LiteralPath = $script:Estate
                Directory   = $true
                Recurse     = $true
                Force       = $true
            }
            [object[]] $staged = @(Get-ChildItem @listing)
            $script:Bin = $staged |
                Where-Object { $_.Name -eq 'bin' -and $_.Parent.Name -eq 'xmip' }
        }

        It 'stages the three programs, each from its own build, and never a cli.toml' {
            $script:Made.Kind | Should-Be 'archive'
            @($script:Bin).Count | Should-Be 1

            [string[]] $staged = @(Get-ChildItem -LiteralPath $script:Bin.FullName -File).Name
            @($staged | Sort-Object) | Should-BeCollection @($script:Program.File | Sort-Object)
            Test-Path -LiteralPath (Join-Path -Path $script:Target -ChildPath 'release/cli.toml') |
                Should-BeTrue
            Test-Path -LiteralPath (Join-Path -Path $script:Bin.FullName -ChildPath 'cli.toml') |
                Should-BeFalse

            foreach ($one in $script:Program) {
                Get-Content -LiteralPath (
                    Join-Path -Path $script:Bin.FullName -ChildPath $one.File) |
                    Should-Be $one.Kind
            }
        }

        It 'builds <Kind> in its folder with the site''s arguments, beside the service' -ForEach @(
            @{ Kind = 'Library'; Build = @('build', '--lib') }
            @{ Kind = 'Command'; Build = @('build', '--bin', 'xmip') }
        ) {
            $one = $script:Program | Where-Object -Property Kind -EQ $Kind
            [string] $folder =
            [IO.Path]::GetFullPath((Join-Path -Path $script:Estate -ChildPath $one.Folder))
            [object[]] $call = @($script:Cargo |
                    Where-Object { [IO.Path]::GetFullPath($_.At) -eq $folder })

            $call.Count | Should-Be 1
            $call[0].Argument | Should-BeCollection (@($Build) + @('--release', '--locked'))
            $call[0].Target | Should-Be $script:Target
        }

        It 'gives the session its folder and CARGO_TARGET_DIR back' {
            $script:Cargo.Count | Should-Be 2 -Because 'xmip-service was built before'
            $script:After | Should-Be $script:Target
            (Get-Location).Path | Should-Be $script:Before
        }
    }

    # Until 2026-12-09 a failed build said the command and the crate alone, and a
    # Windows clone's first runtime library failed with no reason given.
    It 'gives both back when cargo fails, saying the command, the crate and <Kind>' -ForEach @(
        @{
            Kind     = 'the compiler''s words'
            Failure  = @([pscustomobject] @{
                    Package = 'xmip'
                    Message = 'error[E0425]: cannot find value `x` at src/main.rs:3:5'
                })
            Telling  = @('error: could not compile `xmip` (bin "xmip")')
            Expected = 'xmip: error[E0425]: cannot find value `x` at src/main.rs:3:5'
        }
        @{
            Kind     = 'its last telling lines where it named nothing'
            Failure  = @()
            Telling  = @('error: linking failed', 'error: could not compile `xmip`')
            Expected = 'error: linking failed | error: could not compile `xmip`'
        }
    ) {
        [string] $before = (Get-Location).Path
        [string] $was = $env:CARGO_TARGET_DIR
        [string] $crate = [IO.Path]::GetFullPath($TestDrive)
        Remove-Item -Path 'env:CARGO_TARGET_DIR' -ErrorAction Ignore
        [hashtable] $ran = @{ Root = [string] $TestDrive; Failure = $Failure; Telling = $Telling }

        try {
            [string] $said = ''

            try {
                InModuleScope Xmip -Parameters $ran {
                    param($Root, $Failure, $Telling)
                    $script:Ran = [pscustomobject] @{
                        Passed = $false; Said = @(); Failure = $Failure; Telling = $Telling
                    }
                    Mock Invoke-XmipTool { $script:Ran }
                    [hashtable] $building = @{
                        Root            = $Root
                        Folder          = '.'
                        TargetDirectory = Join-Path -Path $Root -ChildPath 'target'
                        Argument        = 'build', '--bin', 'xmip'
                    }
                    Invoke-XmipCrateBuild @building
                }
            }
            catch {
                $said = $_.Exception.Message
            }

            $said | Should-Be "FAILED: cargo build --bin xmip, in $crate. $Expected"
            $env:CARGO_TARGET_DIR | Should-BeNull
            (Get-Location).Path | Should-Be $before
        }
        finally {
            if ($was) {
                $env:CARGO_TARGET_DIR = $was
            }
        }
    }
}
