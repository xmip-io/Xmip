#requires -PSEdition Core

<#
    Every vendor technology's scheme is its name. A transport that is one
    vendor's service carries the vendor's token first (ADR-0011, amendment
    2026-11-17), and the scheme a Location's address is entered with, which
    chooses the technology (ADR-0064, amendment 2026-10-28), is that name
    too, the vendor included (ADR-0011, amendment 2026-11-19): until that
    day three were not, Kinesis, Google's object storage and Pub/Sub each
    answering a word of its own.

    Every transport mounted at module/core/capability/transport/<vendor>-*
    is read for the schemes its Configured::SCHEMES declares, and its folder
    name, which is its technology's name, must be one of them.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    # The vendors whose services the estate carries as transports, each a
    # token of the standard slot (ADR-0011, amendment 2026-11-17).
    [string[]] $script:Vendor = @('aws', 'azure', 'google')
    [string] $first = "^($($script:Vendor -join '|'))-"
    [string] $transport = Join-Path -Path $script:Root -ChildPath 'module/core/capability/transport'
    [IO.DirectoryInfo[]] $script:VendorTransport = @(
        Get-ChildItem -LiteralPath $transport -Directory |
            Where-Object -Property Name -Match -Value $first
    )
}

Describe 'A vendor technology''s scheme' {
    It 'is its name, for every vendor''s transport' {
        [string] $declared = 'const\s+SCHEMES\s*:[^=]*=\s*&\[(?<schemes>[^\]]*)\]'
        [string[]] $wrong = @(
            foreach ($folder in $script:VendorTransport) {
                [string] $src = Join-Path -Path $folder -ChildPath 'src'
                [string] $source = (Get-ChildItem -LiteralPath $src -Filter '*.rs' -Recurse |
                        Get-Content -Raw) -join "`n"
                [string[]] $schemes = @(
                    [regex]::Matches($source, $declared) | ForEach-Object {
                        [regex]::Matches($_.Groups['schemes'].Value, '"([^"]*)"') |
                            ForEach-Object { $_.Groups[1].Value }
                        }
                    )
                    if ($folder.Name -notin $schemes) {
                        "$($folder.Name) declares SCHEMES [$($schemes -join ', ')]"
                    }
                }
            )

            $wrong | Should-BeCollection -Count 0 -Because (
                "a vendor technology's scheme is its name, the vendor included " +
                "(ADR-0011, amendment 2026-11-19):`n" + ($wrong -join "`n"))
        }

        It 'reads every vendor''s transports, so the check is not passing on nothing' {
            [string[]] $read = @(
                foreach ($one in $script:VendorTransport) {
                    ($one.Name -split '-')[0]
                }
            )
            @($read | Sort-Object -Unique) | Should-BeCollection $script:Vendor
        }
    }
