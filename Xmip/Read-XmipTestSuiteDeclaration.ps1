<#
.SYNOPSIS
    Reading and checking a third party's declared test suite.

.DESCRIPTION
    Apart from Get-XmipTestSuite.ps1 since 2026-09-22, when that file was 469 lines against the
    400 the estate allows a file and the owner asked for the estate to be
    consolidated. One subject per file.

    Xmip's own suites are one of each per installation and reserved: a module
    built into Xmip is Xmip's, under the AGPL, so its core and internal tests
    are Xmip.Core's and Xmip.Internal's. A module loaded through the C ABI
    is its provider's (ADR-0061 clause 6), and what that provider declares is
    a suite of its own purpose, signed (ADR-0015; the owner, 2026-12-08:
    "Xmip.Core does not compete with <Provider>.Core, there can be only one
    / installation. Nor does <Provider>.Internal compete with Xmip.Internal.
    It is fine, develop, research. AGPL, it has to go back to Xmip.Core,
    Xmip.Internal. <Provider>.<Xmip>.<Purpose>, signed that is fine";
    ADR-0059, amendment 2026-12-08). Its middle word is the provider Xmip's
    own suites are spelled with, $script:XmipSuiteProvider, so a name a third
    party declares has three words and is never one of Xmip's.

    Style: doc/governance/powershell-style.md
#>


function Read-XmipTestSuiteDeclaration {
    <#
        .SYNOPSIS
            One third party's suite, from the signed TOML file that declares it.

        .DESCRIPTION
            The file says who provides the suite, its purpose and the command
            that starts it. Three lines are the whole of it, with Example
            standing in for whatever the third party calls itself — the
            estate names no placeholder company (ADR-0059, amendment
            2026-09-20):

                provider = "Example"
                purpose  = "Research"
                command  = "Start-ExampleXmipTest"

            The suite is Example.Xmip.Research. The command is the third
            party's, from its own PowerShell module (ADR-0011 names it
            xmip-<provider>-powershell). Start-XmipTest hands it everything
            -Suite was given beside it, and hands it no -Test when the
            operator named none, which means the whole suite.

            The file is read only when signed (ADR-0015): beside it, its name
            with .p7s added, a detached Cryptographic Message Syntax signature
            over its bytes by a certificate this computer trusts
            (Test-XmipTestSuiteSigned). One unsigned, or whose signature does
            not hold, is REFUSED, saying how to sign it, and its suite is not
            there.

        .PARAMETER Path
            The declaration file.
    #>
    [CmdletBinding()]
    [OutputType('Xmip.TestSuite')]
    param(
        [Parameter(Mandatory)]
        [string] $Path
    )

    [string] $unsigned = Test-XmipTestSuiteSigned -Path $Path

    if ($unsigned -ne '') {
        throw [System.IO.InvalidDataException]::new(
            "REFUSED. $Path is not signed: $unsigned. Sign it as its provider: " +
            "a detached Cryptographic Message Syntax signature over the file in $Path.p7s, " +
            'by a certificate this computer trusts (ADR-0015; ADR-0059, amendment 2026-12-08).')
    }

    $declared = Read-XmipToml -Path $Path

    [hashtable] $said = @{
        provider = [string](Get-TomlValue -Node $declared -Name 'provider' -Default '')
        purpose  = [string](Get-TomlValue -Node $declared -Name 'purpose' -Default '')
        command  = [string](Get-TomlValue -Node $declared -Name 'command' -Default '')
    }

    Assert-XmipTestSuiteDeclaration -Said $said -Path $Path

    [hashtable] $made = @{
        Provider = $said.provider
        Name     = "$script:XmipSuiteProvider.$($said.purpose)"
        Kind     = 'command'
        Command  = $said.command
        Source   = $Path
    }

    return New-XmipTestSuite @made
}


function Assert-XmipTestSuiteDeclaration {
    <#
        .SYNOPSIS
            A suite declaration says all three things, says them as names,
            and claims nothing of Xmip's. Throws REFUSED naming the file
            otherwise; a half-written declaration is never read as no
            declaration.

        .PARAMETER Said
            The provider, purpose and command read from the file.

        .PARAMETER Path
            The file, so a refusal names which one.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param(
        [Parameter(Mandatory)]
        [hashtable] $Said,

        [Parameter(Mandatory)]
        [string] $Path
    )

    foreach ($key in 'provider', 'purpose', 'command') {
        if ([string]::IsNullOrWhiteSpace($Said[$key])) {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED. $Path declares no $key. A suite declaration says " +
                'provider, purpose and command, and nothing less.')
        }
    }

    foreach ($word in 'provider', 'purpose') {
        if ($Said[$word] -notmatch '^[A-Za-z][A-Za-z0-9]*$') {
            throw [System.IO.InvalidDataException]::new(
                "REFUSED. $Path declares $word '$($Said[$word])', which is not a " +
                'name: a letter, then letters and digits.')
        }
    }

    if ($Said.provider -in 'core', $script:XmipSuiteProvider) {
        throw [System.IO.InvalidDataException]::new(
            "REFUSED. $Path declares the provider $($Said.provider), which is " +
            "reserved for Xmip itself: $script:XmipCoreSuite and $script:XmipInternalSuite " +
            'are one per installation (ADR-0059, amendment 2026-12-08). Name the ' +
            "provider who publishes the suite, as <Provider>.$script:XmipSuiteProvider.<Purpose>.")
    }

    # Xmip's own suites, by the word after their provider: a third party's
    # purpose never repeats one, so its name never reads as Xmip's.
    [string[]] $own = @(
        $script:XmipReferenceEnvironmentSuite, $script:XmipCoreSuite, $script:XmipInternalSuite |
            ForEach-Object { ($_ -split '\.')[-1] }
    )

    if ($Said.purpose -in $own) {
        [string] $named = "$($Said.provider).$script:XmipSuiteProvider.$($Said.purpose)"
        throw [System.IO.InvalidDataException]::new(
            "REFUSED. $Path declares $named, whose purpose is one of Xmip's own " +
            "suites, $($own -join ', '): a third party's core and internal tests go " +
            "back into Xmip's (ADR-0059, amendment 2026-12-08). Name its own purpose, " +
            "as $($Said.provider).$script:XmipSuiteProvider.Research.")
    }
}


function Test-XmipTestSuiteSigned {
    <#
        .SYNOPSIS
            Why a suite declaration is not signed, or the empty string where
            it is: its .p7s beside it is a detached Cryptographic Message
            Syntax signature (RFC 5652) over the file's bytes, by a
            certificate that builds to a root this computer trusts.

        .DESCRIPTION
            The signature is checked over the bytes as they are on storage,
            so a declaration edited after it was signed is refused. The
            signer's certificate is built to a root of this computer's, or of
            -Anchor where given. Revocation is not asked: offline first, so a
            run never waits on a network to read a file.

        .PARAMETER Path
            The declaration file.

        .PARAMETER Anchor
            The roots to trust in place of this computer's.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string] $Path,

        [Parameter()]
        [AllowEmptyCollection()]
        [System.Security.Cryptography.X509Certificates.X509Certificate2[]] $Anchor = @()
    )

    [string] $signature = "$Path.p7s"

    if (-not (Test-Path -LiteralPath $signature -PathType Leaf)) {
        return "no signature, $signature"
    }

    [byte[]] $content = [System.IO.File]::ReadAllBytes($Path)
    $info = [System.Security.Cryptography.Pkcs.ContentInfo]::new($content)
    $cms = [System.Security.Cryptography.Pkcs.SignedCms]::new($info, $true)

    try {
        $cms.Decode([System.IO.File]::ReadAllBytes($signature))
        $cms.CheckSignature($true)
    }
    catch [System.Security.Cryptography.CryptographicException] {
        # A signature that does not decode or does not verify is the answer.
        return "its signature does not hold over the file: $($_.Exception.Message)"
    }

    if ($cms.SignerInfos.Count -eq 0) {
        return "$signature signs nothing"
    }

    foreach ($signer in $cms.SignerInfos) {
        $chain = [System.Security.Cryptography.X509Certificates.X509Chain]::new()

        try {
            $policy = $chain.ChainPolicy
            $policy.RevocationMode = 'NoCheck'

            if ($Anchor.Count -gt 0) {
                $policy.TrustMode = 'CustomRootTrust'
                $policy.CustomTrustStore.AddRange($Anchor)
            }

            if (-not $chain.Build($signer.Certificate)) {
                [string] $why =
                @($chain.ChainStatus | ForEach-Object -Process { $_.Status }) -join ', '
                return "its signer, $($signer.Certificate.Subject), is not trusted here ($why)"
            }
        }
        finally {
            $chain.Dispose()
        }
    }

    return ''
}
