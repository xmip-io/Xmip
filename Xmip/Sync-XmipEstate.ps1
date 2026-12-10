<#
.SYNOPSIS
    Reconciling the Xmip repository estate on GitHub with architecture.toml,
    and the path each repository mounts at.

.DESCRIPTION
    Dot-sourced by Xmip.psm1, which supplies the shared manifest reader:
    Import-Module ./Xmip.psm1 rather than running this file directly.

    Style: doc/governance/powershell-style.md
#>


# The domains that start Xmip on a node: linked into the node binary, one of
# them per estate, and so mounted with no provider in the path. Every other
# domain is something a provider ships, and mounts under that provider.
[string[]] $script:XmipNodeDomain = @('foundation', 'platform')

# The domain of what shows how a module is built on Xmip and is no part of
# it, and the folder at the root it mounts in (ADR-0016, amendment
# 2026-11-28).
[string] $script:XmipExampleDomain = 'example'


<#
    .SYNOPSIS
    The path a repository mounts at inside its owner, or '' if it has none.

    .DESCRIPTION
    Two levels, per ADR-0016 and section 14 of the repository creation
    blueprint.

    Depth two mounts under Xmip, grouped for human navigation: what starts
    Xmip by its domain, everything else by its provider and then its domain:

        xmip-core-journey     ->  module/foundation/journey
        xmip-core-transport   ->  module/core/capability/transport

    Depth three mounts directly inside its own parent capability, because at
    that level the parent is the grouping and everything in that repository is
    the module (ADR-0016, amended 2026-09-07):

        xmip-core-transport-kafka  ->  kafka

    The name is the TOML tree path with dots as hyphens, so the mount name is
    the last segment and the owner is the name minus that segment.

    **What starts Xmip carries no provider; everything else carries one, and
    the provider comes before the purpose.** The owner, 2026-09-23: *What is
    needed to start Xmip on a node does not need to be mounted with provider.
    Everything else has to be mounted with provider*, and then *provider
    before purpose*. The second refines the first rather than replacing it —
    the owner, 2026-09-24, when both had been read as one rule and
    `foundation` moved under `core`: *Do you think core is not needed to
    start Xmip?*

        xmip-core                        ->  module/foundation/core
        xmip-core-node                   ->  module/foundation/node
        xmip-core-runtime                ->  module/platform/runtime
        xmip-core-transport              ->  module/core/capability/transport
        xmip-core-transport-kafka        ->  kafka, inside that
        xmip-<provider>-transport        ->  module/<provider>/capability/transport
        xmip-<provider>-transport-kafka  ->  kafka, inside that
        xmip-core-library-asn1           ->  module/core/library/asn1
        xmip-core-contract-go            ->  example/contract-go, an Example
#>
function Get-XmipMountPath {
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param(
        [Parameter(Mandatory)]
        $Repository,

        [Parameter(Mandatory)]
        [AllowEmptyCollection()]
        [string[]] $Declared
    )

    [string] $name = [string](Get-XmipPropertyValue -Object $Repository -Name 'name')

    # An explicit mount wins over the computed path. Almost nothing declares one
    # — the path computed below is right for a module. One whose owner is
    # reserved (a library, the System Tests) mounts where it says.
    [string] $declaredMount = [string](
        Get-XmipPropertyValue -Object $Repository -Name 'mount' -Default ''
    )
    if ('' -ne $declaredMount) {
        return [pscustomobject]@{ Owner = ''; Mount = $declaredMount }
    }

    # The provider is the second segment: xmip-<provider>-<module>.
    [string[]] $segment = $name.Split('-')
    [string] $provider = ($segment.Count -ge 2 -and $segment[0] -ieq 'xmip') ? $segment[1] : ''

    [hashtable] $asked = @{ Name = 'architecturalDomain'; Default = 'Capability' }
    [string] $domain = [string](Get-XmipPropertyValue -Object $Repository @asked).ToLowerInvariant()

    # An example is no part of Xmip and no module: by its domain it mounts at
    # example/<leaf>, the name without its provider, beside module/, sdk/ and
    # template/ (ADR-0016, amendment 2026-11-28), and is owned by no module
    # its name happens to begin with.
    if ($domain -eq $script:XmipExampleDomain) {
        [string] $named = ($segment | Select-Object -Skip 2) -join '-'
        return [pscustomobject]@{ Owner = ''; Mount = "$script:XmipExampleDomain/$named" }
    }

    [string] $owner = Get-XmipDeclaredOwner -Name $name -Declared $Declared
    [string] $leaf = $name

    if ('' -ne $owner) {
        $leaf = $name.Substring($owner.Length + 1)
    }
    elseif ($name.StartsWith('xmip-', [StringComparison]::OrdinalIgnoreCase)) {
        $leaf = $name.Substring(5)
    }

    # xmip-core is both a repository and the prefix every module carries, so a
    # module resolves to it. Modules mount under the estate root regardless —
    # ADR-0016 has Xmip pin every module directly.
    if (('' -eq $owner) -or ($owner -ieq 'xmip-core')) {

        # The leaf is what follows the provider, whoever the provider is:
        # xmip-core-transport is transport, and so is any other provider's.
        # A name that is only a provider — xmip-core itself — is its own leaf.
        if ('' -ne $provider -and $segment.Count -gt 2) {
            $leaf = ($segment | Select-Object -Skip 2) -join '-'
        }

        # What starts Xmip carries no provider, and nor does a name with none.
        if ($domain -in $script:XmipNodeDomain -or '' -eq $provider) {
            return [pscustomobject]@{ Owner = ''; Mount = "module/$domain/$leaf" }
        }

        return [pscustomobject]@{ Owner = ''; Mount = "module/$provider/$domain/$leaf" }
    }

    return [pscustomobject]@{ Owner = $owner; Mount = $leaf }
}


function Sync-XmipEstate {
    <#
        .SYNOPSIS
            Reconciles the Xmip repository estate on GitHub with
            architecture.toml.

        .DESCRIPTION
            Remote only. Creates repositories that the manifest names and GitHub
            does not have, and configures description, topics and features on
            those that exist. Nothing is cloned and nothing is built.

            An operation switch means do it. -WhatIf means do not. There is no
            -Apply: git does not work that way and neither should this.

        .EXAMPLE
            Import-Module ./Xmip.psm1
            Sync-XmipEstate -Create -Configure -WhatIf

        .EXAMPLE
            Sync-XmipEstate -Brand

        .EXAMPLE
            Sync-XmipEstate -Brand -Preview .local-work/icon-preview.png

        .EXAMPLE
            Sync-XmipEstate -Workflow

        .EXAMPLE
            Sync-XmipEstate -Cargo

        .EXAMPLE
            Sync-XmipEstate -Solution -WhatIf

        .EXAMPLE
            Sync-XmipEstate -Format -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([pscustomobject])]
    param(
        [Parameter()]
        [switch] $Create,
        [Parameter()]
        [switch] $Configure,
        [Parameter()]
        [switch] $Compose,
        # The estate's one Cargo workspace written from its crates: the
        # root's members and [workspace.dependencies], each member's estate
        # dependencies taken from it, and no [patch] (Update-XmipWorkspace;
        # ADR-0005, amendment 2026-11-28). Local; alone, GitHub is not asked.
        # Not -Crate. One letter from -Create on the same cmdlet, where a typo
        # would create repositories instead of rewriting Cargo.toml.
        [Parameter()]
        [switch] $Cargo,
        # The estate's one .NET solution, Xmip.slnx at the root, written from
        # every project the estate's walk finds, each in the solution folder
        # of the module that holds it (Write-XmipSolution): the one VS Code's
        # C# extension opens, which .vscode/settings.json names. Local;
        # alone, GitHub is not asked.
        [Parameter()]
        [switch] $Solution,
        # The brand carried to every surface asset/brand/brand.toml names:
        # the icons made from the mark, plain and with each purpose's badge,
        # and each repository's copy (Write-XmipBrand). Local; alone, GitHub
        # is not asked.
        [Parameter()]
        [switch] $Brand,
        # With -Brand, only the sheet of every icon at 16, 32 and 256 on a
        # light and a dark ground, written to this path to judge a badge by;
        # the brand is not written (ADR-0053, amendment 2026-12-06).
        [Parameter()]
        [string] $Preview = '',
        # What each module repository keeps from its template written from
        # it: .github/workflows/verify.yml, .gitignore, .gitattributes,
        # .editorconfig and LICENSE (Write-XmipWorkflow). Local; alone,
        # GitHub is not asked.
        [Parameter()]
        [switch] $Workflow,
        # Every file of the root and every module formatted as Visual
        # Studio's and VS Code's Format Document formats it, each language
        # by its formatter (Format-XmipSource; ADR-0021, amendment
        # 2026-12-09); with -WhatIf, each file that would change said with
        # the formatter's words, and nothing written. Local; alone, GitHub is
        # not asked. With -PassThru, what was found.
        [Parameter()]
        [switch] $Format,
        [Parameter()]
        [switch] $IncludeReserved,
        [Parameter()]
        [switch] $Report,
        # Restrict -Create to these repository names. Without it, -Create makes
        # every repository the manifest declares and GitHub lacks - which is
        # 200+ once the technology children are counted, and nobody has ever
        # wanted them all at once. Names must be declared in the manifest;
        # anything else is refused, not guessed at. Not -Name: three loops in
        # this function iterate $name, and a loop variable is never a
        # parameter - the gate that enforces it caught this parameter's first
        # spelling.
        [Parameter()]
        [string[]] $Only = @(),
        [Parameter()]
        [string] $ManifestPath = (Get-XmipEstateLayout).Manifest,
        [Parameter()]
        [string] $WorkingDirectory = (
            Join-Path -Path (Get-XmipRepositoryRoot) -ChildPath '.ai-work'),
        [Parameter()]
        [string] $ReportPath,
        [Parameter()]
        [string] $GitHubToken = $env:GITHUB_TOKEN,
        [Parameter()]
        [string] $GitHubApiBaseUri = 'https://api.github.com',
        [Parameter()]
        [switch] $PassThru
    )

    if (-not $ReportPath) {
        $ReportPath = Join-Path -Path $WorkingDirectory -ChildPath 'architecture-report.json'
    }

    if ($Brand) {
        [string] $sheet = $Preview ? $PSCmdlet.GetUnresolvedProviderPathFromPSPath($Preview) : ''
        Write-XmipBrand -Preview $sheet
    }
    if ($Workflow) { Write-XmipWorkflow }
    if ($Cargo) { Update-XmipWorkspace -RepositoryRoot (Get-XmipRepositoryRoot) }
    if ($Solution) { Write-XmipSolution -RepositoryRoot (Get-XmipRepositoryRoot) }

    if ($Format) {
        [object[]] $unformatted = @(
            Format-XmipEstate -RepositoryRoot (Get-XmipRepositoryRoot) -Caller $PSCmdlet
        )

        if ($PassThru) {
            foreach ($one in $unformatted) {
                $one
            }
        }
    }

    # Alone, each is done here; the rest reads the manifest and GitHub.
    [bool] $rest = $Create -or $Configure -or $Compose -or $Report
    if (($Brand -or $Workflow -or $Cargo -or $Solution -or $Format) -and -not $rest) { return }

    # The GitHub connection every helper is handed, rather than one they read
    # out of this function's scope. They were nested here and read it
    # unseen until 2026-09-22, when they became files of their own.
    [hashtable] $GitHub = @{ Token = $GitHubToken; BaseUri = $GitHubApiBaseUri }

    # The tree is the data: a repository name is derived from its position, so
    # a name cannot drift from the structure that owns it.
    #
    #   xmip.core.transport         -> xmip-core-transport
    #   xmip.core.transport.kafka   -> xmip-core-transport-kafka

    # No operation switch means report only. That is the safe default and it
    # needs no ceremony to reach.
    [bool] $operating = $Create -or $Configure -or $Compose -or $Cargo -or $Solution

    $manifest = Get-XmipManifest -Path $ManifestPath
    Test-XmipManifest -Manifest $manifest
    [object[]] $actual = @(Get-XmipGitHubRepository -Manifest $manifest -GitHub $GitHub)
    $drift = New-XmipTransactionReport -Manifest $manifest -Actual $actual
    $split = Split-XmipDrift -Manifest $manifest -Missing @($drift.missing)

    [string] $drifted = "$($split.actionable.Count) missing, $($drift.unexpected.Count) unexpected"
    Write-XmipStep -Message "Drift: $drifted"

    foreach ($entry in @($split.actionable)) {
        Write-Warning -Message "MISSING: $($entry.Name)  ($($entry.Maturity))"
    }

    foreach ($name in $drift.unexpected) {
        Write-Warning -Message "UNEXPECTED: $name"
    }

    if (0 -lt $split.expected.Count) {
        [string] $note = '{0} reserved and not created, as designed. -IncludeReserved overrides.' -f
        $split.expected.Count

        Write-XmipStep -Message $note
    }

    if ($Create) {
        [hashtable] $creating = @{
            Manifest        = $manifest
            Report          = $drift
            GitHub          = $GitHub
            IncludeReserved = $IncludeReserved
            Only            = $Only
        }

        New-XmipRepository @creating
    }
    if ($Configure) {
        Set-XmipRepository -Manifest $manifest -Report $drift -GitHub $GitHub -Only $Only
    }
    if ($Compose) { Invoke-XmipCompose -Manifest $manifest -Actual $actual }

    if (-not $operating) { Write-XmipStep -Message 'Reporting only; no operation selected.' }

    if ($Report) {
        [string] $directory = Split-Path -Path $ReportPath -Parent
        if ($directory) { $null = New-Item -ItemType Directory -Force -Path $directory }
        $drift | ConvertTo-Json -Depth 50 | Set-Content -LiteralPath $ReportPath -Encoding utf8NoBOM
        Write-Host -Object "Report written: $ReportPath"
    }

    [string] $reported = $operating ? '' : ' (report only)'
    Write-XmipStep -Message "Estate reconciliation completed$reported"
    if ($PassThru) { [pscustomobject]$drift }
}
