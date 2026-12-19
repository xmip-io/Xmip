#requires -PSEdition Core

<#
    README.md is the front door. It was stale for weeks — pointing at a deleted
    specification, at scripts that had moved, and at four parameters that no
    longer existed — and nothing noticed, because nothing was watching.

    These tests watch. If Xmip is hard to use, no one will use it, and the
    fastest way to make it hard is documentation that lies.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    [string] $script:ModuleRoot = Join-Path -Path $script:Root -ChildPath 'Xmip'
    [string] $script:Readme =
    [System.IO.File]::ReadAllText((Join-Path -Path $script:Root -ChildPath 'README.md'))
    # The first run's one home: README.md links it (2026-10-20).
    [string] $script:Guide = [System.IO.File]::ReadAllText(
        (Join-Path -Path $script:Root -ChildPath 'doc/getting-started.md'))
}

Describe 'README names only commands that exist' {
    It 'mentions no Xmip command the module does not export' {
        [string[]] $exported = @((Get-Module -Name Xmip).ExportedFunctions.Keys)

        [string] $verbs = 'Install|Sync|Get|Test|Expand|New|Remove|Set'
        [string[]] $mentioned = @(
            [regex]::Matches($script:Readme, "\b(?:$verbs)-Xmip\w*") |
                ForEach-Object -MemberName Value |
                Select-Object -Unique
        )

        $mentioned.Count | Should-BeGreaterThan 5 -Because 'the README should show the commands'

        foreach ($name in $mentioned) {
            $exported |
                Should-ContainCollection @($name) -Because (
                    "README shows $name, so the module must export it")
        }
    }

    It 'passes no parameter a command does not have' {
        # The failure this catches by name: -Apply, -CreateRepositories,
        # -ConfigureRepositories and -SynchronizeSubmodules survived in the
        # README for weeks after they were removed from the code.
        [regex] $pattern =
        [regex]::new('\b((?:Install|Sync|Get|Test|Expand)-Xmip\w*)((?:\s+-\w+)+)')

        foreach ($match in $pattern.Matches($script:Readme)) {
            [string] $command = $match.Groups[1].Value
            # A name the module does not have is the first test's to report.
            [System.Management.Automation.CommandInfo] $definition =
            Get-Command -Name $command -ErrorAction Ignore

            if ($null -eq $definition) {
                continue
            }

            foreach ($argument in [regex]::Matches($match.Groups[2].Value, '-(\w+)')) {
                [string] $parameter = $argument.Groups[1].Value

                # Common parameters are real but not in the function's own list.
                if ($parameter -in 'WhatIf', 'Confirm', 'Verbose', 'Debug', 'ErrorAction') {
                    continue
                }

                $definition.Parameters.Keys |
                    Should-ContainCollection @($parameter) -Because (
                        "README passes -$parameter to $command")
            }
        }
    }
}

Describe 'README names every command that exists' {
    It 'names every function and alias the module exports' {
        # The mirror of the first test, and the direction a new command escapes
        # through. The owner, 2026-09-20: *when you change things, you have to
        # change all related — I can see for example, that the main README.md
        # is not updated.* Six exported commands had never reached it:
        # Expand-XmipEstate, Get-XmipEstateRepository, Get-XmipRepositoryRoot,
        # New-XmipEstateMap, Publish-XmipPin and the xmip-git alias. Checking
        # that the README names nothing dead says nothing about a command
        # nobody wrote down, which is the half that rots silently.
        [string[]] $exported = @(
            (Get-Module -Name Xmip).ExportedFunctions.Keys
            (Get-Module -Name Xmip).ExportedAliases.Keys
        )

        $exported.Count | Should-BeGreaterThan 20 -Because 'the module exports a command surface'

        [string[]] $unnamed = @(
            $exported |
                Where-Object { $script:Readme -notmatch "\b$([regex]::Escape($_))\b" } |
                Sort-Object
        )

        [string] $detail = $unnamed -join ', '
        [string] $where = 'name each in README.md where it is used, or in the estate-module ' +
        'table under Developer if it belongs nowhere else'

        $unnamed | Should-BeCollection -Count 0 -Because (
            "README.md names none of these: $detail. $where")
    }
}

Describe 'README links resolve' {
    It 'links to no file that does not exist' {
        # The file a link names, before any ?query (?raw=true downloads it)
        # or #fragment; a link with a scheme (https:, mailto:) is not a file.
        [string[]] $links = @(
            [regex]::Matches($script:Readme, '\]\(([^)#:?]+)(?:[?#][^)]*)?\)') |
                ForEach-Object { [uri]::UnescapeDataString($_.Groups[1].Value) } |
                Where-Object { -not $_.StartsWith('http') } |
                Select-Object -Unique
        )

        $links.Count | Should-BeGreaterThan 5

        foreach ($link in $links) {
            [string] $path = Join-Path -Path $script:Root -ChildPath $link
            Test-Path -LiteralPath $path |
                Should-BeTrue -Because "README links to $link"
        }
    }
}

Describe 'Every estate path a document names exists' {
    # The owner, 2026-09-24, importing Xmip.PowerShell from the path its
    # README gave: module/operation/..., which the mount rule of 2026-09-23 had
    # moved to module/core/operation/.... Decision records keep the paths of
    # their day; every other document is read as true now.
    It 'names no path under module/ or test/ that is not there' {
        [string[]] $documents = @(
            git -C $script:Root ls-files --recurse-submodules -- '*.md' |
                Where-Object { $_ -notmatch '^doc/decision/' }
        )
        $documents.Count | Should-BeGreaterThan 50

        # Named on purpose though absent: test/suite is where a provider drops
        # a declaration and need not exist (Get-XmipTestSuite); the two in
        # repository-model.md are what the mount rule replaced, said as such.
        [string[]] $intended = @(
            'README.md names test/suite'
            'test/core/system-test/README.md names test/suite'
            'doc/architecture/repository-model.md names test/system-test'
            'doc/architecture/repository-model.md names module/capability/core/transport'
        )

        [string[]] $missing = @(
            foreach ($document in $documents) {
                [string] $file = Join-Path -Path $script:Root -ChildPath $document
                # Listed by git and deleted in the working tree: nothing to read.
                if (-not (Test-Path -LiteralPath $file)) {
                    continue
                }
                [string] $text = [System.IO.File]::ReadAllText($file)
                if (-not $text) {
                    continue
                }
                foreach ($match in [regex]::Matches($text, '`((?:module|test)/[^`\s]+)`')) {
                    [string] $named = $match.Groups[1].Value.TrimEnd('/', '.', ',', ':')
                    if ($named -match '[<>*{}$]') {
                        continue
                    }
                    [string] $line = '(\.rs|\.md|\.xmip|\.toml|\.ps1|\.cs):\d+$'
                    [string] $path = $named -replace $line, '$1'
                    [string] $full = Join-Path -Path $script:Root -ChildPath $path
                    if (-not (Test-Path -LiteralPath $full)) {
                        "$document names $named"
                    }
                }
            }
        )
        [string[]] $unintended = @($missing | Where-Object { $_ -notin $intended })
        $unintended | Should-BeCollection -Count 0
    }
}

Describe 'README lists every document that exists' {
    It 'links to every document under doc/architecture' {
        # The reverse direction, and the one that was missing. Checking that
        # every link resolves catches a deleted file; it says nothing about a
        # file nobody linked. doc/architecture/ reached 31 documents against
        # ADR-0020's six that way, and the README looked correct throughout.
        [string] $directory = Join-Path -Path $script:Root -ChildPath 'doc/architecture'
        [string[]] $present = @(
            Get-ChildItem -Path $directory -Filter '*.md' -File |
                ForEach-Object -MemberName Name |
                Sort-Object
        )

        $present.Count | Should-BeGreaterThan 0

        [string[]] $unlisted = @(
            $present | Where-Object { $script:Readme -notmatch [regex]::Escape($_) }
        )

        [string] $detail = $unlisted -join ', '

        # A ratchet, not a target. Twenty-three of these are pre-consolidation
        # documents that allocation.toml section 3b is merging into the six,
        # and the README is right not to list them — they are leaving. Asserting
        # zero here fails on work that is already planned and tracked, and a
        # test that is always red is a test nobody reads.
        #
        # Lower it as section 3b empties. It may fall and may not rise, so a
        # new unlisted document is still caught immediately, which is the case
        # this test was written for.
        $unlisted.Count | Should-BeLessThanOrEqual 0 -Because (
            "ADR-0020 is one document per subject; unlisted: $detail")
    }
}

Describe 'Every argument is named' {
    It 'passes no value to a Xmip command by position' {
        # The owner, 2026-09-12: no shortcuts in a document. A reader who has
        # never seen the command must be able to read every line; a value
        # bound by position tells that reader nothing. The style document says
        # the same of code (powershell-style.md, section 3).
        [string[]] $files = @(
            (Join-Path -Path $script:Root -ChildPath 'README.md')
            (Join-Path -Path $script:Root -ChildPath 'test/core/system-test/README.md')
            (Get-ChildItem -Path (Join-Path -Path $script:Root -ChildPath 'Xmip') -Filter '*.ps1' |
                ForEach-Object -MemberName FullName)
        )
        [string[]] $positional = @(
            '(Start|Get|Stop|Install|Sync|Publish|Import|Test|New)-Xmip\w*\s+[^-|#\s]'
            'Where-Object\s+[A-Za-z]\w*\s+-'
        )

        # What a reader copies: fenced or indented code in a document, and the
        # .EXAMPLE blocks of a command's help. Prose that happens to begin with
        # a command's name is not a command line.
        [string[]] $lines = @(
            foreach ($file in $files) {
                [string] $name = Split-Path -Path $file -Leaf
                [bool] $scriptFile = $name -like '*.ps1'
                [bool] $inside = $false
                [int] $number = 0

                foreach ($line in [System.IO.File]::ReadLines($file)) {
                    $number++

                    if ($scriptFile) {
                        if ($line -match '^\s*\.EXAMPLE') {
                            $inside = $true
                            continue
                        }
                        if ($line -match '^\s*(\.[A-Z]+|#>)') {
                            $inside = $false
                            continue
                        }
                    }
                    elseif ($line -match '^\s*```') {
                        $inside = -not $inside
                        continue
                    }

                    [bool] $code = $inside -or (-not $scriptFile -and $line -match '^ {4}\S')

                    if (-not $code) {
                        continue
                    }

                    foreach ($pattern in $positional) {
                        if ($line -match "^\s*$pattern") {
                            "${name}:${number}: $($line.Trim())"
                        }
                    }
                }
            }
        )

        [string] $detail = $lines -join "`n"

        $lines | Should-BeCollection -Count 0 -Because (
            "these lines bind a value by position:`n$detail")
    }
}

Describe 'The setup procedure is present' {
    It 'shows how to load the module and put it on PSModulePath' {
        # A forward slash: the line is typed on Linux and macOS as often as on
        # Windows, and PowerShell reads it on all three (the owner, 2026-09-12).
        $script:Guide | Should-MatchString 'Import-Module -Name \./Xmip'
        $script:Guide | Should-MatchString 'Install-XmipModule'
        $script:Guide | Should-MatchString 'Import-Module -Name Xmip'
        $script:Readme | Should-MatchString '\(doc/getting-started\.md\)'
    }

    It 'states the PowerShell floor that prerequisite.toml declares' {
        $prerequisite = InModuleScope Xmip {
            Read-XmipToml -Path (
                Join-Path -Path (Get-XmipRepositoryRoot) -ChildPath 'prerequisite.toml')
        }
        [string] $floor = $prerequisite.prerequisite.powershell.minimum

        [string] $because = 'a reader must be told the same floor the tooling enforces'

        $script:Readme | Should-MatchString ([regex]::Escape($floor)) -Because $because
        $script:Guide | Should-MatchString ([regex]::Escape($floor)) -Because $because
    }

    It 'covers both roles a person can set up' {
        $script:Readme | Should-MatchString '-Role operator'
        $script:Guide | Should-MatchString '-Role developer'
    }
}

Describe 'A document cites what is built in the manifest''s words' {
    # A documentation review, 2026-10-06: documents described decided
    # behavior in the present tense where it was not built, or built and not
    # in the assembled service. Each capability's state is declared once, in
    # architecture.toml's [implementation], and rendered into estate-map.md;
    # a promise cites it beside itself as a link whose words are the state.
    # Decision records keep the words of their day and are not read here.
    BeforeAll {
        [string] $path = Join-Path -Path $script:Root -ChildPath 'architecture.toml'
        [pscustomobject] $manifest = Get-XmipManifest -Path $path
        [pscustomobject[]] $script:Built = @(
            InModuleScope Xmip -Parameters @{ Manifest = $manifest } {
                param($Manifest)

                Get-XmipMapImplementation -Manifest $Manifest
            }
        )

        [string[]] $documents = @(
            git -C $script:Root ls-files --recurse-submodules -- '*.md' |
                Where-Object { $_ -notmatch '^doc/decision/' } |
                Where-Object { $_ -ne 'doc/architecture/estate-map.md' }
        )
        [regex] $citation = '\[([^\]]+)\]\(([^)\s#]*estate-map\.md)#([a-z0-9-]+)\)'

        [pscustomobject[]] $script:Cited = @(
            foreach ($document in $documents) {
                [string] $file = Join-Path -Path $script:Root -ChildPath $document

                if (-not (Test-Path -LiteralPath $file)) {
                    continue
                }

                [string] $text = [System.IO.File]::ReadAllText($file)

                if (-not $text) {
                    continue
                }

                foreach ($match in $citation.Matches($text)) {
                    [pscustomobject]@{
                        Document = $document
                        Words    = ($match.Groups[1].Value -replace '\s+', ' ').Trim()
                        Link     = $match.Groups[2].Value
                        Key      = $match.Groups[3].Value
                    }
                }
            }
        )
    }

    It 'declares the states the documents cite' {
        [string] $because = 'architecture.toml says what is built'
        $script:Built.Count | Should-BeGreaterThan 10 -Because $because
        $script:Cited.Count | Should-BeGreaterThan 30 -Because 'the documents cite it'
    }

    It 'cites an entry that exists, through a link that resolves, in its words' {
        [hashtable] $said = @{}

        foreach ($entry in $script:Built) {
            $said[$entry.Key] = $entry.Said
        }

        [string[]] $wrong = @(
            foreach ($one in $script:Cited) {
                [string] $folder = Split-Path -Path (
                    Join-Path -Path $script:Root -ChildPath $one.Document) -Parent
                [string] $target = Join-Path -Path $folder -ChildPath $one.Link

                if (-not (Test-Path -LiteralPath $target)) {
                    "$($one.Document): $($one.Link) does not resolve"
                    continue
                }

                if ($one.Key -eq 'what-is-built') {
                    continue
                }

                if (-not $said.ContainsKey($one.Key)) {
                    "$($one.Document): '$($one.Key)' is no [implementation] entry"
                    continue
                }

                if ($one.Words -ne $said[$one.Key]) {
                    "$($one.Document): '$($one.Key)' cited as '$($one.Words)', " +
                    "and architecture.toml says '$($said[$one.Key])'"
                }
            }
        )

        [string] $because = "a promise's state is the manifest's, word for word " +
        "(case aside):`n$($wrong -join "`n")"

        $wrong | Should-BeCollection -Count 0 -Because $because
    }

    It 'cites every entry somewhere, so none is a state nobody reads' {
        # The keys cited, looked up once per entry.
        [hashtable] $cited = @{}
        foreach ($one in $script:Cited) {
            $cited[$one.Key] = $true
        }
        [string[]] $uncited = @(
            foreach ($one in $script:Built) {
                if (-not $cited.ContainsKey($one.Key)) {
                    $one.Key
                }
            }
        )

        $uncited | Should-BeCollection -Count 0 -Because 'cite each beside the promise it qualifies'
    }
}

Describe 'A record holds its own evidence' {
    # ADR-0020, amendment 2026-11-19: records proved claims by pointing at
    # logs and research in the git-ignored working area, which one machine
    # had and nobody else could read; two pointers named files already gone.
    It 'points to no file in the working area and no log in .local-work' {
        [string] $documents = Join-Path -Path $script:Root -ChildPath 'doc'
        [string] $pointer = '\.ai-interaction[/\\][\w.-]+|\.local-work[/\\][^\s`)]*\.log\b'
        [string[]] $pointing = @(
            Get-ChildItem -LiteralPath $documents -Recurse -File -Filter '*.md' |
                Select-String -Pattern $pointer |
                ForEach-Object {
                    '{0}:{1}: {2}' -f [IO.Path]::GetRelativePath($script:Root, $_.Path),
                    $_.LineNumber, $_.Matches[0].Value
                }
        )

        $pointing | Should-BeCollection -Count 0 -Because (
            'quote the command and the lines of its output that decide the claim, ' +
            'in a text block beside it (ADR-0020, amendment 2026-11-19)')
    }
}
