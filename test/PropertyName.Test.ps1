#requires -PSEdition Core

using namespace System.Collections.Generic
using namespace System.Text.RegularExpressions

<#
    A name Xmip writes into a Message Context is written out once
    (doc/governance/rust-style.md section 7b; open problem 739):
    module/foundation/context/src/property/own.rs holds each as a constant,
    and the runtime, the audit and the tests name the constant. A name
    written out a second time costs a Message an allocation where it is made
    text, and one misspelled is found by no compiler.

    A filter a test writes, "xmip.party = '7'", is configuration, as an
    organization writes it, and is not refused: only the whole name in
    quotes is.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string] $script:Own = 'module/foundation/context/src/property/own.rs'
    [string] $full = Join-Path -Path $script:Root -ChildPath $script:Own
    [string] $text = [System.IO.File]::ReadAllText($full)

    # A constant or a layer's name, on a line of its own. The prefix alone,
    # which ends in its dot, is no name.
    [string] $declared = '(?m)^(?:pub const [A-Z_]+: &str =|    [a-z]+:) ' +
        '"(?<name>[a-z.-]+\.[a-z-]+)"[;,]\r?$'
    [string[]] $script:Name = @(
        [regex]::Matches($text, $declared) |
            ForEach-Object { $_.Groups['name'].Value } |
            Sort-Object -Unique
    )

    [string] $any = ($script:Name | ForEach-Object { [regex]::Escape($_) }) -join '|'
    $script:Written = [regex]::new("`"(?:$any)`"", [RegexOptions]::Compiled)
    $script:Second = [List[string]]::new()

    foreach ($file in @(Get-XmipSourceFile -Root $script:Root -Language Rust)) {
        if ($file.Path -eq $script:Own) {
            continue
        }

        [string] $path = Join-Path -Path $script:Root -ChildPath $file.Path
        [string] $code = [System.IO.File]::ReadAllText($path)

        foreach ($match in $script:Written.Matches($code)) {
            $script:Second.Add("$($file.Path): $($match.Value)")
        }
    }
}

Describe 'A name Xmip writes into a Message Context is written out once' {
    It 'reads the names from their one home' {
        [string[]] $expected = @(
            'debatch.count'
            'xmip.arriving'
            'xmip.party'
            'xmip.transport.mechanism'
        )
        [string[]] $missing = @($expected | Where-Object { $_ -notin $script:Name })

        $missing | Should-BeCollection -Count 0
        $script:Written.IsMatch('context.get("xmip.party")') | Should-BeTrue
        $script:Written.IsMatch('filter("xmip.party = 7")') | Should-BeFalse
    }

    It 'finds none of them written out anywhere else' {
        $script:Second | Should-BeCollection -Count 0 -Because (
            "context::property holds the name, and what reads or writes it names the constant:`n" +
            ($script:Second -join "`n")
        )
    }
}
