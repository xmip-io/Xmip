#requires -PSEdition Core

using namespace System.Collections.Generic
using namespace System.Text.RegularExpressions

<#
    A name Xmip writes into a Message Context is written out once
    (doc/governance/rust-style.md section 7b; closed problem 739):
    module/foundation/context/src/property/own.rs holds each as a constant,
    and the runtime, the audit and the tests name the constant. A name
    written out a second time costs a Message an allocation where it is made
    text, and one misspelled is found by no compiler.

    A filter a test writes, "xmip.party = '7'", is configuration, as an
    organization writes it, and is not refused: only the whole name in
    quotes is.

    The media types and the header fields more than one module names are
    written out once too, in the codec library's mime/media.rs and header.rs.
    A comment, a raw string and a byte string may say one: only a string of
    its own is refused. A header field's name is refused as MIME and HTTP
    spell it, for Kafka, AMQP and STOMP have lower-case names of their own.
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

Describe 'A media type or a header field two modules name is written out once' {
    BeforeAll {
        [string] $codec = 'module/core/library/codec/src'
        [string] $types = [System.IO.File]::ReadAllText(
            (Join-Path -Path $script:Root -ChildPath "$codec/mime/media.rs"))
        [string] $fields = [System.IO.File]::ReadAllText(
            (Join-Path -Path $script:Root -ChildPath "$codec/header.rs"))
        [string[]] $script:Type = @(
            [regex]::Matches($types, '(?m)^    [A-Z_]+ = "(?<name>[^"]+)";\r?$') |
                ForEach-Object { $_.Groups['name'].Value }
        )
        [string[]] $script:Field = @(
            [regex]::Matches($fields, '(?m)^pub const [A-Z_]+: &str = "(?<name>[^"]+)";\r?$') |
                ForEach-Object { $_.Groups['name'].Value }
        )

        # Where the same letters are something else: an element of the XML
        # Amazon S3 lists a bucket in.
        [string[]] $own = @(
            "$codec/mime/media.rs"
            "$codec/header.rs"
            'module/core/capability/transport/aws-s3/src/xml.rs'
        )
        [string[]] $names = $script:Type + $script:Field
        [string] $any = ($names | ForEach-Object { [regex]::Escape($_) }) -join '|'
        $said = [regex]::new("`"(?:$any)`"", [RegexOptions]::Compiled)

        # A comment, a raw string, a byte string or a character is stepped
        # over whole, and so is what a Debug or a failed test says.
        [string] $token = '//[^\n]*|/\*[\s\S]*?\*/|b?r(#*)"[\s\S]*?"\1|b"(?:[^"\\]|\\[\s\S])*"|' +
        '(?:debug_struct|expect)\(\s*"(?:[^"\\]|\\[\s\S])*"|' +
        '"(?<text>(?:[^"\\]|\\[\s\S])*)"|''(?:\\[^\n]+?|[^''\\\n])'''
        $script:Token = [regex]::new($token, [RegexOptions]::Compiled)
        $script:Again = [List[string]]::new()

        foreach ($file in @(Get-XmipSourceFile -Root $script:Root -Language Rust)) {
            if ($file.Path -in $own) {
                continue
            }

            [string] $path = Join-Path -Path $script:Root -ChildPath $file.Path
            [string] $code = [System.IO.File]::ReadAllText($path)

            if (-not $said.IsMatch($code)) {
                continue
            }

            foreach ($match in $script:Token.Matches($code)) {
                if ($match.Groups['text'].Success -and $match.Groups['text'].Value -cin $names) {
                    $script:Again.Add("$($file.Path): $($match.Value)")
                }
            }
        }
    }

    It 'reads them from their one home' {
        'application/json' -cin $script:Type | Should-BeTrue
        'multipart/report' -cin $script:Type | Should-BeTrue
        'Content-Type' -cin $script:Field | Should-BeTrue
        'SOAPAction' -cin $script:Field | Should-BeTrue
    }

    It 'steps over a comment, a raw string and a byte string' {
        [string] $code = '// "Host"' + "`n" + 'r#"{"a":"Host"}"# b"Host" x("Host")'
        [object[]] $found = @(
            $script:Token.Matches($code) | Where-Object { $_.Groups['text'].Success }
        )

        $found | Should-BeCollection -Count 1
    }

    It 'finds none of them written out anywhere else' {
        $script:Again | Should-BeCollection -Count 0 -Because (
            "codec::mime names the media type and codec::header the field:`n" +
            ($script:Again -join "`n")
        )
    }
}
