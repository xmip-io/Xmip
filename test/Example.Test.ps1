#requires -PSEdition Core
using namespace System.Collections.Generic

<#
    A test instead of a promise: what a document shows a reader to copy is
    held to what Xmip itself accepts.

    A documentation review of 2026-10-06 found a "minimal configuration" that
    was not TOML at all and a `xmip subscriptions` pause the command
    line refuses for want of `--location`. Both had been read as true for
    weeks, because nothing read them but people.

    Two kinds of example are held here:

    - A ```toml block whose first line is `# a complete node file` or
      `# a complete cluster file` is a whole document, and the runtime that
      would start it judges it, through Test-XmipNodeConfiguration and
      xmip_validate_v1 — never a reading of this test's own. A block without
      the line is a fragment and is not read.
    - Every `xmip` line a document shows names a command the command
      line's own usage (`usage::text` in module/core/operation/cli) lists and
      passes only the options it lists; a line in a fenced block, which a
      reader copies whole, also gives its command the arguments it requires.
      A span in prose is a mention.

    Decision records keep the words of their day and are not read.

    Style: doc/governance/powershell-style.md
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    [string[]] $script:Document = @(
        git -C $script:Root ls-files --recurse-submodules -- '*.md' |
            Where-Object { $_ -notmatch '^doc/decision/' } |
            Where-Object { Test-Path -LiteralPath (Join-Path -Path $script:Root -ChildPath $_) }
    )

    # The usage text's four parts, each a raw string in its own file, in the
    # order `usage::text` joins them: the lists of objects and their --act
    # have their own since 2026-12-09.
    [string] $usage = Join-Path -Path $script:Root -ChildPath 'module/core/operation/cli/src/usage'
    [string[]] $parts = foreach ($part in 'commands', 'nouns', 'surfaces', 'reports') {
        [string] $source =
        Get-Content -LiteralPath (Join-Path -Path $usage -ChildPath "$part.rs") -Raw
        [int] $opening = $source.IndexOf('"') + 1
        [int] $closing = $source.LastIndexOf('"')
        $source.Substring($opening, $closing - $opening)
    }
    [string] $script:Usage = $parts -join "`n`n"
}

Describe 'A complete configuration a document shows is one the runtime would start' {
    BeforeAll {
        [pscustomobject[]] $script:Marked = @(
            foreach ($document in $script:Document) {
                [string] $path = Join-Path -Path $script:Root -ChildPath $document
                [string[]] $lines = [System.IO.File]::ReadAllLines($path)
                [bool] $inside = $false
                [int] $start = 0
                # The block read so far, emptied at each opening fence.
                [List[string]] $block = [List[string]]::new()

                for ([int] $at = 0; $at -lt $lines.Count; $at++) {
                    [string] $line = $lines[$at]

                    if (-not $inside -and $line -match '^\s*```toml\s*$') {
                        $inside = $true
                        $start = $at + 1
                        $block.Clear()
                        continue
                    }

                    if ($inside -and $line -match '^\s*```\s*$') {
                        $inside = $false

                        if ($block.Count -gt 0 -and
                            $block[0].Trim() -match '^#\s*a complete (node|cluster) file\s*$') {
                            [pscustomobject]@{
                                Where = "${document}:$start"
                                Text  = ($block -join "`n")
                            }
                        }

                        continue
                    }

                    if ($inside) {
                        $block.Add($line)
                    }
                }
            }
        )

        # The runtime this estate built, where cargo builds: a landing builds
        # it before anything is tested, and a machine none built it on builds
        # it here (Build-XmipRuntimeLibrary).
        [string] $script:Runtime = & (Get-Module -Name Xmip) {
            param([string] $Root) Build-XmipRuntimeLibrary -Root $Root
        } $script:Root
    }

    It 'marks some, so the rule has something to hold' {
        $script:Marked.Count | Should-BeGreaterThanOrEqual 2 -Because (
            'node-configuration.md marks its minimal shape and its store as complete')
    }

    It 'is valid by the runtime''s own verdict' {
        Test-Path -LiteralPath $script:Runtime | Should-BeTrue -Because (
            'the runtime judges a configuration; build it: ' +
            'cargo build in module/core/operation/operate')

        [hashtable] $given = @{
            Marked = $script:Marked
            Area   = [string] $TestDrive
        }

        [string[]] $refused = @(
            InModuleScope Xmip -Parameters $given {
                param([pscustomobject[]] $Marked, [string] $Area)

                # The operator module carries that runtime, copied beside it
                # when it is built from it, and a process calls one runtime
                # library, the first it loads (NativeRuntime): the module's.
                Import-XmipOperatorModule

                [int] $count = 0

                foreach ($example in $Marked) {
                    $count++
                    [string] $file = Join-Path -Path $Area -ChildPath "example-$count.xmip"
                    Set-Content -LiteralPath $file -Value $example.Text -Encoding utf8NoBOM

                    [object] $verdict = Test-XmipNodeConfiguration -Path $file

                    if (-not $verdict.Ok) {
                        "$($example.Where): $($verdict.Problems -join '; ')"
                    }
                }
            }
        )

        $refused | Should-BeCollection -Count 0 -Because (
            "a block marked complete is copied as it is:`n$($refused -join "`n")")
    }
}

Describe 'A xmip line a document shows is one the command line takes' {
    BeforeAll {
        # The usage's command list: `xmip <command> <required> [optional]`,
        # then two spaces and what it does, or the description on the next line.
        [hashtable] $script:Required = @{}

        # An example line passes options or a literal and is not one of them.
        [string] $listed = '(?m)^\s+xmip ([a-z-]+)((?: [<\[][^>\]]+[>\]])*)(?:\s{2,}\S|\s*$)'

        foreach ($match in [regex]::Matches($script:Usage, $listed)) {
            [string] $command = $match.Groups[1].Value

            if (-not $script:Required.ContainsKey($command)) {
                $script:Required[$command] = [regex]::Matches(
                    $match.Groups[2].Value, '<[^>]+>').Count
            }
        }

        # Every option the usage names, and which of them take a value.
        [string[]] $script:Option = @(
            [regex]::Matches($script:Usage, '--[a-z][a-z-]*') |
                ForEach-Object -MemberName Value |
                Sort-Object -Unique
        )
        [string[]] $script:Valued = @(
            [regex]::Matches($script:Usage, '(--[a-z][a-z-]*) <') |
                ForEach-Object { $_.Groups[1].Value } |
                Sort-Object -Unique
        )

        [pscustomobject[]] $script:Shown = @(
            foreach ($document in $script:Document) {
                [string] $path = Join-Path -Path $script:Root -ChildPath $document
                [string[]] $lines = [System.IO.File]::ReadAllLines($path)
                [bool] $fenced = $false

                for ([int] $at = 0; $at -lt $lines.Count; $at++) {
                    [string] $line = $lines[$at]

                    if ($line -match '^\s*```') {
                        $fenced = -not $fenced
                        continue
                    }

                    # The command, lower case, then a command word; the Xmip Service
                    # in prose and a binding's `xmip = ...` example are not it.
                    [string[]] $said = @(
                        if ($fenced -and $line -cmatch '^\s*(?:\$ )?(xmip [a-z][a-z-]*\b.*)$') {
                            $Matches[1]
                        }
                        elseif (-not $fenced) {
                            [regex]::Matches($line, '`(xmip [a-z][a-z-]*\b[^`]*)`') |
                                ForEach-Object { $_.Groups[1].Value }
                        }
                    )

                    foreach ($one in $said) {
                        # What follows two spaces or a comment is the line's prose.
                        [pscustomobject]@{
                            Where  = "${document}:$($at + 1)"
                            Line   = ($one -split '\s{2,}|\s#')[0].Trim()
                            Fenced = $fenced
                        }
                    }
                }
            }
        )
    }

    It 'reads the usage it holds the documents to' {
        $script:Required.Count | Should-BeGreaterThan 10
        $script:Required['validate'] | Should-Be 1
        [string] $rule = '--act names an action of the type of the objects the line lists'
        $script:Usage | Should-MatchString $rule
        [string] $because = 'the documents show the command line'
        $script:Shown.Count | Should-BeGreaterThan 10 -Because $because
    }

    It 'names a command the usage lists and its arguments' {
        [string[]] $wrong = @(
            foreach ($example in $script:Shown) {
                # A placeholder is one argument however many words it holds.
                [string] $line = $example.Line -replace '<[^>]+>', '<x>'
                [string[]] $token = @($line -split '\s+' | Select-Object -Skip 1)
                [string] $command = ''
                # Two collections from one walk of the tokens.
                [List[string]] $argument = [List[string]]::new()
                [List[string]] $passed = [List[string]]::new()

                for ([int] $at = 0; $at -lt $token.Count; $at++) {
                    [string] $word = $token[$at]

                    if ($word -match '^\[.*\]$') {
                        continue
                    }

                    if ($word.StartsWith('--')) {
                        # `--local|--remote` shows a choice of two.
                        $passed.AddRange([string[]] ($word -split '\|'))

                        if ($word -in $script:Valued) {
                            $at++
                        }

                        continue
                    }

                    if ([string]::IsNullOrEmpty($command)) {
                        $command = $word
                    }
                    else {
                        $argument.Add($word)
                    }
                }

                foreach ($option in $passed) {
                    if ($option -notin $script:Option) {
                        "$($example.Where): '$option' is no option of xmip"
                    }
                }

                if ([string]::IsNullOrEmpty($command)) {
                    continue
                }

                if (-not $script:Required.ContainsKey($command)) {
                    "$($example.Where): '$command' is no command of xmip"
                    continue
                }

                # In prose, `xmip pause --who` names an option, and a
                # command named alone is a mention: only a fenced line is a
                # whole example.
                if (-not $example.Fenced) {
                    continue
                }

                if ($argument.Count -lt $script:Required[$command]) {
                    "$($example.Where): '$($example.Line)' gives $command " +
                    "$($argument.Count) of its $($script:Required[$command]) required arguments"
                }
            }
        )

        $wrong | Should-BeCollection -Count 0 -Because (
            "the command line refuses these as written:`n$($wrong -join "`n")")
    }
}
