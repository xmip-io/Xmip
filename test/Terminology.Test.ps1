# Wording, not length. The estate's names are settled (doc/terminology.md);
# this test keeps a settled-but-overloaded word from drifting back into
# ambiguity. ADR-0035.
#
# The instrument is the ratchet from Rust.Style.Test.ps1, pointed at prose
# instead of lines: a frozen count that may fall and must never rise. It does
# not judge whether a given bare use reads clearly — a lint cannot — so it does
# not force the historical uses to be rewritten. It forbids a NEW unqualified
# use, and every edit to an old record is a chance to qualify its uses and lower
# the ceiling.
#
# It counts a use, not a mention: the word wrapped in quotes, backticks or
# markdown emphasis is the word discussed as a word (as this file and the record
# do), not a concept left ambiguous, so it does not count.

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')
    [string] $script:DocsRoot = Join-Path -Path $script:Root -ChildPath 'doc'

    # Built in pieces so each rule is legible and no line runs long.
    [string] $mtn = '(?<!["`*-])'                 # not a mention or a cmdlet's noun, before
    [string] $qual = '(?<!(Work|Xmip|Host|System|Sending|Receiving|Business) )'
    [string] $mtnAfter = '(?!["`*])'                          # not a mention, after
    [string] $axis = '(?! (Definition|Instance))'             # the Definition/Instance axis
    # The owner's three, 2026-10-22: Receive, Process and Send Preparation.
    [string] $prepared = '(?! Preparation| and Send Preparation)'

    # The four a program, a protocol or a broker also has (the owner,
    # 2026-12-29: Stream is Xmip Stream, Message is Xmip Message, Journey is
    # Xmip Journey, Subscription is Xmip Subscription). Another system's own
    # name for one, and a term that already says which, are not bare.
    [string] $own = '(?<!\b(Xmip|Redis|Data|Kinesis|Dead|Large|Event)\s)'
    [string] $named = '(?! (Queue|Queuing))'

    [pscustomobject[]] $script:Watchwords = @(
        [pscustomobject]@{
            Word    = 'Process'
            Pattern = [regex]($mtn + $qual + '\bProcess\b' + $mtnAfter + $axis + $prepared)
            # Frozen 2026-09-06 at the count then present across docs. It may
            # fall, never rise. Qualify a new one (Work Process / Host Subprocess /
            # System Process / Process Definition); do not raise this number.
            Ceiling = 81
        }
        # Frozen 2026-12-29. Write Xmip in front of a new one; do not raise these.
        [pscustomobject]@{
            Word    = 'Stream'
            Pattern = [regex]($mtn + $own + '\bStreams?\b' + $mtnAfter)
            Ceiling = 679
        }
        [pscustomobject]@{
            Word    = 'Message'
            Pattern = [regex]($mtn + $own + '\bMessages?\b' + $mtnAfter + $named)
            Ceiling = 1713
        }
        [pscustomobject]@{
            Word    = 'Journey'
            Pattern = [regex]($mtn + $own + '\bJourneys?\b' + $mtnAfter)
            Ceiling = 858
        }
        [pscustomobject]@{
            Word    = 'Subscription'
            Pattern = [regex]($mtn + $own + '\bSubscriptions?\b' + $mtnAfter)
            Ceiling = 484
        }
    )

    <#
        .SYNOPSIS
        How many times a watchword's pattern matches across the documents.

        .PARAMETER Pattern
        The watchword's pattern.
    #>
    function Measure-Watchword {
        [CmdletBinding()]
        [OutputType([int])]
        param(
            [Parameter(Mandatory)]
            [regex] $Pattern
        )

        [int] $sum = 0
        foreach ($file in Get-ChildItem -Path $script:DocsRoot -Recurse -File -Filter '*.md') {
            $sum += $Pattern.Matches([System.IO.File]::ReadAllText($file.FullName)).Count
        }
        $sum
    }

    <#
        .SYNOPSIS
        A retired name across every file the estate and its submodules track:
        the files naming it, and those that still use it once each record
        $Kept matches is taken out, rustdoc, READMEs and fixtures alike.

        .PARAMETER Pattern
        As git grep reads it, finds the files that may hold the name.

        .PARAMETER Kept
        The records that keep the name, taken out before a file is read.

        .PARAMETER Use
        Where a name's use is narrower than the word, what counts as one.

        .PARAMETER KeptFile
        A file it names is a record whole and is not searched.
    #>
    function Find-RetiredName {
        [CmdletBinding()]
        [OutputType([pscustomobject])]
        param(
            [Parameter(Mandatory)]
            [string] $Pattern,

            [Parameter(Mandatory)]
            [AllowEmptyCollection()]
            [string[]] $Kept,

            [Parameter()]
            [string] $Use = "(?i)$Pattern",

            [Parameter()]
            [AllowEmptyCollection()]
            [string[]] $KeptFile = @()
        )

        [string[]] $named = @(
            git -C $script:Root grep --recurse-submodules -I -l -i -E $Pattern |
                Where-Object { $_ -ne 'test/Terminology.Test.ps1' }
        )
        [string[]] $searched = @($named | Where-Object { $_ -notin $KeptFile })
        [string[]] $uses = @(
            foreach ($file in $searched) {
                [string] $text =
                [System.IO.File]::ReadAllText((Join-Path -Path $script:Root -ChildPath $file))

                foreach ($record in $Kept) {
                    $text = [regex]::Replace($text, $record, '')
                }

                if ($text -cmatch $Use) {
                    $file
                }
            }
        )

        [pscustomobject]@{
            Named = $named
            Uses  = $uses
        }
    }
}

Describe 'Terminology: the glossary carries the disambiguation' {
    It 'keeps terminology.md defining the senses of Process' {
        [string] $file = Join-Path -Path $script:DocsRoot -ChildPath 'terminology.md'
        [string] $terminology = [System.IO.File]::ReadAllText($file)
        [string[]] $senses = @(
            'System Process', 'Xmip Service', 'Xmip Host Service',
            'Xmip Host Subprocess', 'Work Process'
        )

        $terminology | Should-MatchString 'Process terminology'
        $terminology | Should-MatchString 'bare word \*\*Process\*\* is ambiguous'
        foreach ($sense in $senses) {
            $terminology | Should-MatchString ([regex]::Escape($sense))
        }
    }
}

Describe 'Terminology: another system is a Party' {
    It 'keeps the word partner out of the records but for the ruling that retired it' {
        # The owner, 2026-09-29: Party, plural Parties. The ruling quotes the
        # old word once, in terminology.md; nothing else in doc/ may use it.
        [string] $ruling = '*Partner is the wrong word. It is Party, plural Parties.*'
        [System.IO.FileInfo[]] $records =
        Get-ChildItem -Path $script:DocsRoot -Recurse -File -Filter '*.md'
        [string[]] $uses = @(
            foreach ($file in $records) {
                [string] $text = [System.IO.File]::ReadAllText($file.FullName).Replace($ruling, '')
                if ($text -match '(?i)partner') {
                    $file.FullName
                }
            }
        )

        $uses | Should-BeCollection -Count 0 -Because 'the estate says Party, plural Parties'
    }
}

Describe 'Terminology: the System Tests and the Systems Tests' {
    It 'keeps the retired names out of every file the estate tracks but the records of them' {
        # The owner, 2026-11-23: *Essentials is a problem*, and *we can't have
        # Playground and Essentials*. ADR-0028's amendment of that date quotes
        # both once; nothing else the estate or any submodule of it tracks may
        # use either, rustdoc, READMEs and fixtures alike (ADR-0028; until
        # 2026-11-24 this read the root's doc/ alone, open problem 148). A
        # third party's name keeps it: MAUI's package.
        [string[]] $kept = @(
            ('(?s)## Amendment, 2026-11-23: the System Tests, local, and the Systems Tests, ' +
            'on machines.*?(?=\n## |\z)')
            'Microsoft\.Maui\.Essentials'
        )
        [pscustomobject] $found = Find-RetiredName -Pattern 'essentials|playground' -Kept $kept

        $found.Named.Count | Should-BeGreaterThan 0 -Because 'the ruling itself is tracked and read'
        $found.Uses | Should-BeCollection -Count 0 -Because (
            'the estate says System Tests and Systems Tests')
    }
}

Describe 'Terminology: the Reference Environment' {
    It 'is named, and the test estate and the Estate Cluster are kept out but in the ruling' {
        # The owner, 2026-11-26: *Yes, go with the reference environment*, for
        # Xmip's one definition of an environment, after calling it the Estate
        # Cluster. The estate is the repositories, so ADR-0028's amendment of
        # that date and the terminology row are the only places either old
        # word stands.
        [string] $terminology = [System.IO.File]::ReadAllText(
            (Join-Path -Path $script:DocsRoot -ChildPath 'terminology.md'))
        [string[]] $kept = @(
            ('(?s)## Amendment, 2026-11-26: the Reference Environment, Xmip''s one ' +
            'definition of an environment.*?(?=\n## |\z)')
            '(?m)^\| \*\*Reference Environment\*\* \|.*$'
        )
        [pscustomobject] $found = Find-RetiredName -Pattern 'test estate|estate cluster' -Kept $kept

        $terminology | Should-MatchString '(?m)^\| \*\*Reference Environment\*\* \|'
        $found.Named.Count | Should-BeGreaterThan 0 -Because 'the ruling itself is tracked and read'
        $found.Uses | Should-BeCollection -Count 0 -Because (
            'the estate says the Reference Environment')
    }
}

Describe 'Terminology: the suites Xmip runs' {
    It 'keeps the suite names retired on 2026-12-08 out of all but the records of them' {
        # The owner, 2026-12-08, folded the suites that rolled the Reference
        # Environment into one: *And then Core.Core, Core.Internal* and *If we
        # agree, let's go*; then gave Xmip's own suites the provider Xmip,
        # *Good, go ahead*. Pre-GA no alias is kept: ADR-0028 and ADR-0059,
        # whose amendments record the suites before and after, and the
        # terminology row are the only places the old names stand. No letter
        # or dot may lead, so a package's AndroidX.Core.Core is no suite.
        [string[]] $records = @(
            'doc/decision/ADR-0028-the-xmip-system-test.md'
            'doc/decision/ADR-0059-a-test-suite-carries-its-provider.md'
        )
        [string[]] $kept = @('(?m)^\| \*\*Core\.System, Core\.Systems, Core\.Estate.*$')
        [string] $suite = 'Demo|Estate|System|Systems|ReferenceEnvironment|Core|Internal'
        [string] $retired = "(^|[^A-Za-z.])Core\.($suite)([^A-Za-z]|`$)"
        [pscustomobject] $found = Find-RetiredName -Pattern $retired -Kept $kept -KeptFile $records

        $found.Named.Count | Should-BeGreaterThan 0 -Because 'the ruling itself is tracked and read'
        $found.Uses | Should-BeCollection -Count 0 -Because (
            'the estate says Xmip.Test.System, Xmip.Test.Estate and Xmip.Test.Module')
    }

    It 'keeps the names of 2026-12-08 out of all but the records of them' {
        # The owner, 2026-12-30, chose each suite's name by what it tests: Core
        # is also the provider, and both of the suites it named were internal
        # (ADR-0059, amendment that day). No alias is kept.
        [string[]] $records = @(
            'doc/decision/ADR-0028-the-xmip-system-test.md'
            'doc/decision/ADR-0059-a-test-suite-carries-its-provider.md'
        )
        [hashtable] $retired = @{
            Pattern  = 'Xmip\.(ReferenceEnvironment|Core|Internal)([^A-Za-z]|$)'
            Use      = '\bXmip\.(ReferenceEnvironment|Core|Internal)\b'
            Kept     = @('(?m)^\| \*\*Xmip\.ReferenceEnvironment, Xmip\.Core, Xmip\..*$')
            KeptFile = $records
        }
        [pscustomobject] $found = Find-RetiredName @retired

        $found.Named.Count | Should-BeGreaterThan 0 -Because 'the ruling itself is tracked and read'
        $found.Uses | Should-BeCollection -Count 0 -Because 'each suite is named by what it tests'
    }

    It 'says stream, never document, for what the System Tests send' {
        # The owner, 2026-12-30: *Xmip does not deal with documents, it deals
        # with streams* (ADR-0035, amendment that day). A GraphQL document is
        # that standard's own word, and the license is not ours to reword.
        [string] $rig = Join-Path -Path $script:Root -ChildPath 'test/core/system-test'
        [string[]] $files = @(
            git -C $rig grep -I -l -i 'document' -- . ':!LICENSE'
            git -C $rig ls-files | Where-Object { $_ -match 'document' }
        )
        [string[]] $uses = @(
            foreach ($file in $files) {
                [string] $text = [System.IO.File]::ReadAllText(
                    (Join-Path -Path $rig -ChildPath $file))
                if ($file -match 'document' -or
                    $text.Replace('GraphQL document', '') -match 'document') {
                    $file
                }
            }
        )

        [System.IO.Directory]::Exists((Join-Path -Path $rig -ChildPath 'stream')) |
            Should-BeTrue -Because 'the streams the System Tests send are kept there'
        $uses | Should-BeCollection -Count 0 -Because 'the System Tests send streams'
    }
}

Describe 'Terminology: Forgiving Floating Predictive Design' {
    It 'is named, and the Floating Predictable Designer and FPD are kept out but in the rulings' {
        # The owner, 2026-12-08: *FPD, now called FFPD. Forgiving Floating
        # Predictive Design*. ADR-0064's amendment of 2026-12-05 named the old
        # word, the one of 2026-12-06 quotes it once, the one of 2026-12-08
        # retires it, and the terminology's retired row says what replaces it;
        # nothing else the estate or a submodule of it tracks may use either.
        [string] $terminology = [System.IO.File]::ReadAllText(
            (Join-Path -Path $script:DocsRoot -ChildPath 'terminology.md'))
        [string[]] $kept = @(
            ('(?s)## Amendment, 2026-12-05: the designers are Floating Predictable ' +
            'Designers.*?(?=\n## |\z)')
            '\*That is Floating Predictable Design, FPD\*'
            '\*FPD, now called FFPD\. Forgiving Floating Predictive Design\*'
            ('(?s)## Amendment, 2026-12-08: Forgiving Floating Predictive Design, ' +
            'FFPD.*?(?=\n## |\z)')
            '(?m)^\| \*\*Floating Predictable Designer\*\*, FPD \|.*$'
        )
        [hashtable] $retired = @{
            Pattern = 'floating predictable|predictable designer|fpd'
            Kept    = $kept
            Use     = ('(?i:floating\s+predictable|predictable\s+designer)' +
                '|(?<![A-Za-z])FPDs?(?![A-Za-z])')
        }
        [pscustomobject] $found = Find-RetiredName @retired

        $terminology | Should-MatchString '(?m)^\| \*\*Forgiving Floating Predictive Design\*\* \|'
        $found.Named.Count | Should-BeGreaterThan 0 -Because 'the ruling itself is tracked and read'
        $found.Uses | Should-BeCollection -Count 0 -Because (
            'the estate says Forgiving Floating Predictive Design, FFPD')
    }
}

Describe 'Terminology: Work Process stands alone' {
    It 'keeps Xmip off Work Process in every file but the rulings and the words the owner said' {
        # The owner, 2026-12-30: *never Xmip Work Process*, since it is a
        # foreign codebase, BPMN, that Xmip forks (ADR-0035, amendment that
        # day). A line may end between the two words. The C header's types all
        # carry the prefix, so XmipWorkProcessVtable is no use of it.
        [string[]] $kept = @(
            '(?s)## Amendment, 2026-12-30: Work Process stands alone.*?(?=\n## |\z)'
            '(?s)## 751\. The text says Xmip Work Process.*?(?=\n## |\z)'
            '\*never Xmip Work Process\*'
            '\*I\s+requested Xmip Work Process\*'
            'want Debatching and Batching without a Xmip Work Process\. It is not stream'
        )
        [hashtable] $retired = @{
            Pattern = 'work process'
            Kept    = $kept
            Use     = '\bXmip[\s/!#>]+Work\s+Process'
        }
        [pscustomobject] $found = Find-RetiredName @retired

        $found.Named.Count | Should-BeGreaterThan 0 -Because 'the ruling itself is tracked and read'
        $found.Uses | Should-BeCollection -Count 0 -Because 'the estate says Work Process'
    }
}

Describe 'Terminology: the types carry Xmip' {
    It 'defines no type that speaks of a Xmip Stream, Message or Journey without saying Xmip' {
        # The owner, 2026-12-30 (ADR-0035, amendment that day): XmipStream,
        # XmipMessage and XmipJourney, and what is named after them. A
        # program's stream and a protocol's message are defined elsewhere, in
        # the libraries and the technologies, and keep their names.
        [string[]] $homes = @('module/foundation', 'module/platform', 'module/core/operation')
        [string] $defined =
        '^\s*pub (struct|enum|trait|type|record) (Dead|Failed|Kept|Archived|Paused|Receive)?' +
        '(Stream|Message|Journey)([A-Z]\w*|s)?\b'
        [string[]] $found = @(
            git -C $script:Root grep --recurse-submodules -h -E $defined -- (
                $homes.ForEach({ "$_/*.rs" }))
        )
        [string] $three = 'pub struct Xmip(Stream|Message|Journey) \{'
        [string[]] $said = @(
            git -C $script:Root grep --recurse-submodules -h -E $three -- '*.rs'
        )

        $said | Should-BeCollection -Count 3 -Because 'each of the three is defined once'
        $found | Should-BeCollection -Count 0 -Because 'a bare name is not Xmip''s'
    }
}

Describe 'Terminology: Receiving, Work Processing and Sending, and the nodes WPn' {
    BeforeAll {
        # The owner, 2026-12-08: *So let's retire Executing and introduce Work
        # Processing to be clear, other roles are Receiving and Sending*; *Sort
        # it out all over files and code*; *So TX, WP and RX then*; and *So be
        # sure to erase EXn and use WPn*. ADR-0056's two amendments of that
        # date say so. Nothing else the estate or a submodule of it tracks may
        # say the retired role words or name a node EXn or PXn, but what stays
        # as it was written: a decision record before that date, a record's
        # past being history (ADR-0018, amendment 2026-12-08), the owner's
        # words quoted in italics, terminology.md's row retiring the word, and
        # the license's own sentence.
        [string[]] $script:RoleKept = @(
            ('(?s)\A# ADR-\d{4}:.*?(?=\n## Amendment, ' +
            '(?:2026-12-(?:0[89]|[12]\d|3[01])|20(?:2[7-9]|[3-9]\d)-)|\z)')
            ('(?s)\n## Amendment, 2026-12-08: (?:Work Processing, and Executing retired|' +
            'WPn names the nodes between)[^\n]*.*?(?=\n## |\z)')
            '(?<![*\w/])\*(?=[^*\s])(?:[^*\n]|\n(?![ \t]*\n))*?(?<=[^*\s])\*(?![*\w])'
            '(?m)^\| \*\*Executing\*\*, the node role \|.*$'
            'except\s+executing\s+it\s+on\s+a'
            # RFC 8555's order status (section 7.1.6), the protocol's word.
            'The order is `processing` while it is issued'
            'order\.status = "processing";'
        )
        # Processing is a word of its own, so only its forms as the role's
        # count: the role's variant and profile, the word quoted or declared,
        # a node, role or lane named by it.
        [string] $script:RoleFile = 'executing|\b(ex|px)([0-9]+|n)\b|processing'
        [string] $script:RoleUse = '(?i:\bexecuting\b)|\b(?:EX|PX)(?:[0-9]+|n)\b|' +
        'NodeRole::Processing|(?i:(?<![\w-])processing\.toml\b|role/processing\b)|' +
        '(?<![\w-])["''`]processing["''`]|(?<![\w-])processing[,+]sending\b|' +
        '(?<=\broles?\s*=[^\n]*)(?<![\w-])processing\b|' +
        '(?<=--role[ =]\S*)(?<![\w-])processing\b|' +
        '(?i:(?<!work[ -])(?<![\w-])processing (?:node|role|lane)s?\b)'
    }

    It 'keeps the retired role words and EXn out of every file but the records of them' {
        [hashtable] $retired = @{
            Pattern = $script:RoleFile
            Kept    = $script:RoleKept
            Use     = $script:RoleUse
        }
        [pscustomobject] $found = Find-RetiredName @retired

        $found.Named.Count | Should-BeGreaterThan 0 -Because 'the ruling itself is tracked and read'
        $found.Uses | Should-BeCollection -Count 0 -Because (
            'the stage roles are receiving, work-processing and sending, and their nodes RXn, ' +
            'WPn and TXn (ADR-0056, amendments 2026-12-08)')
    }

    It 'counts each retired form as a use, and the records and the new words as none' {
        [string[]] $used = @(
            'roles = "executing"', 'The executing lane', 'the node EX1', 'XMIP-EX2', 'EXn and PX1'
            'NodeRole::Processing', "-Role 'processing'", 'processing+sending'
            'roles = "receiving, processing"', '--role processing', 'the processing node'
            'deploy/profile/role/processing.toml'
        )
        [string[]] $unused = @(
            'roles = "receiving, work-processing, sending"', 'the work-processing node'
            'Work Processing node', '--role work-processing,sending', 'EXTTX1 and EXTRX3'
            'routing, processing, waiting', 'a Stream-processing node', 'the WP1 node'
            'stream processing depth', 'deploy/profile/role/work-processing.toml'
        )

        foreach ($line in $used) {
            $line | Should-MatchString -CaseSensitive $script:RoleUse -Because (
                "$line says a retired word")
        }

        foreach ($line in $unused) {
            $line | Should-NotMatchString -CaseSensitive $script:RoleUse -Because "$line says none"
        }

        [string] $record = "# ADR-0001: a`n`nEX1 then`n`n## Amendment, 2026-12-08: x`n`nEX1 now`n"
        [string] $quoted = 'the owner: *Leave Executing as it is* and EX2 here'
        [string[]] $kept = @(
            foreach ($text in $record, $quoted) {
                [string] $left = $text

                foreach ($each in $script:RoleKept) {
                    $left = [regex]::Replace($left, $each, '')
                }

                $left
            }
        )

        $kept[0] | Should-MatchString -CaseSensitive '\bEX1 now' -Because (
            'an amendment of the ruling''s day is read')
        $kept[0] | Should-NotMatchString -CaseSensitive '\bEX1 then' -Because (
            'a record''s past stays as written')
        $kept[1] | Should-NotMatchString -CaseSensitive 'Executing' -Because (
            'the owner''s words stay his')
        $kept[1] | Should-MatchString -CaseSensitive '\bEX2 here' -Because 'only the quote is kept'
    }
}

Describe 'Terminology: a settled but overloaded word stays qualified' {
    BeforeAll {
        # Each watchword counted once across the documents, for both tests.
        [hashtable] $script:Counted = @{}
        foreach ($watchword in $script:Watchwords) {
            $script:Counted[$watchword.Word] = Measure-Watchword -Pattern $watchword.Pattern
        }
    }

    It 'does not let a bare watchword grow past its frozen ceiling' {
        foreach ($watchword in $script:Watchwords) {
            [int] $count = $script:Counted[$watchword.Word]

            [string] $because =
            "bare unqualified '$($watchword.Word)' is frozen at $($watchword.Ceiling); a new " +
            'one must be qualified, not added to the ceiling'

            $count | Should-BeLessThanOrEqual $watchword.Ceiling -Because $because
        }
    }

    It 'has the ceiling no higher than the debt, so it only ever falls' {
        foreach ($watchword in $script:Watchwords) {
            [int] $count = $script:Counted[$watchword.Word]

            [string] $because =
            "bare '$($watchword.Word)' is now $count; lower the ceiling to match so " +
            'the next unqualified use is caught'

            $watchword.Ceiling | Should-BeLessThanOrEqual $count -Because $because
        }
    }
}
