#requires -PSEdition Core

using namespace System.Collections.Generic
using namespace System.Text.RegularExpressions

<#
    XmipStream, XmipMessage and XmipJourney, and the context of each, are
    immutable (the owner, 2026-12-31: *It is all about evidence*;
    doc/architecture/runtime-model.md section 3; open problem 738). Each is
    made whole and nothing sets, adds or removes anything afterwards.

    Rust refuses a write to a field that is not open, so what can undo the
    rule is an open field, a function that takes the value to change it, or a
    cell that changes behind a shared reference. This refuses each, for the
    three and for what they are made of and tell their history by.

    What is gathered before one is made, BaseStream, XmipJourneyCreation and
    XmipJourneyStep, is no evidence yet and is not held to it. A Context is
    given its values while it is made: with_value takes the Context itself and
    gives it back, and the one a XmipStream or a XmipMessage has is only ever
    lent, so no holder of one can call it on that.
#>

BeforeAll {
    . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-XmipTest.ps1')

    # Each type, the module it is in, and the functions that build it.
    [object[]] $script:Kept = @(
        @{ Name = 'XmipStream'; Module = 'stream'; Making = @() }
        @{ Name = 'XmipMessage'; Module = 'message'; Making = @() }
        @{ Name = 'XmipMessageSection'; Module = 'message'; Making = @() }
        @{ Name = 'XmipJourney'; Module = 'journey'; Making = @() }
        @{ Name = 'XmipJourneyEntry'; Module = 'journey'; Making = @() }
        @{ Name = 'XmipJourneyStanding'; Module = 'journey'; Making = @() }
        @{ Name = 'Context'; Module = 'context'; Making = @('with_value') }
    )

    # What a type's declaration and its impl blocks hold that could change
    # it. A block ends at the first closing brace that starts a line, as
    # rustfmt writes it.
    function Find-Opening {
        [CmdletBinding()]
        [OutputType([string])]
        param(
            [Parameter(Mandatory)]
            [string] $Code,

            [Parameter(Mandatory)]
            [string] $Name,

            [string[]] $Making = @()
        )

        process {
            [string] $plain = [regex]::Replace($Code, '(?m)^\s*//[^\n]*\n', '')
            [string] $own = "$Name(?:<[^>]*>)?"
            [string] $declared = "(?ms)^pub struct $own\s*\{(?<body>.*?)^\}"
            [string] $block = "(?ms)^impl(?:<[^>]*>)?\s(?<of>[^{;]*?)\b$own\s*\{(?<body>.*?)^\}"

            foreach ($match in [regex]::Matches($plain, $declared)) {
                [string] $body = $match.Groups['body'].Value

                foreach ($field in [regex]::Matches($body, '(?m)^\s*pub\s+\w+:')) {
                    "open field: $($field.Value.Trim())"
                }

                foreach ($cell in [regex]::Matches(
                        $body, '\b(?:\w*Cell|Mutex|RwLock|Atomic\w+|OnceLock|LazyLock)\b')) {
                    "cell: $($cell.Value)"
                }
            }

            foreach ($match in [regex]::Matches($plain, $block)) {
                if ($match.Groups['of'].Value -cmatch '\b(?:DerefMut|AsMut|BorrowMut|IndexMut)\b') {
                    "opened by: $($match.Groups['of'].Value.Trim())"
                }

                [string] $taken = '\bfn\s+(?<name>\w+)[^(]*\(\s*' +
                '(?:&(?:''\w+\s+)?mut\s+self|mut\s+self)\b'

                foreach ($function in [regex]::Matches($match.Groups['body'].Value, $taken)) {
                    if ($function.Groups['name'].Value -cnotin $Making) {
                        "changes it: fn $($function.Groups['name'].Value)"
                    }
                }
            }
        }
    }
}

Describe 'XmipStream, XmipMessage and XmipJourney are immutable' {
    It 'refuses an open field, a setter, a cell and a DerefMut' {
        [string] $code = @'
#[derive(Clone)]
pub struct Kept {
    pub id: u8,
    /// pub said: u8 in a comment is no field.
    state: Mutex<u8>,
}

impl Kept {
    pub fn set(&mut self, id: u8) {
        self.id = id;
    }

    #[must_use]
    pub const fn with_id(mut self, id: u8) -> Self {
        self
    }

    pub fn id(&self) -> u8 {
        self.id
    }
}

impl DerefMut for Kept {
    fn deref_mut(&mut self) -> &mut u8 {
        &mut self.id
    }
}
'@ -replace "`r", ''
        [string[]] $found = @(Find-Opening -Code $code -Name 'Kept' -Making 'with_id')

        $found | Should-BeCollection -Expected @(
            'open field: pub id:'
            'cell: Mutex'
            'changes it: fn set'
            'opened by: DerefMut for'
            'changes it: fn deref_mut'
        )
    }

    It 'finds none in them, nor in what they are made of' {
        [List[string]] $open = [List[string]]::new()
        [object[]] $source = @(Get-XmipSourceFile -Root $script:Root -Language Rust)

        foreach ($type in $script:Kept) {
            [string] $module = "module/foundation/$($type.Module)/"
            [int] $declared = 0

            foreach ($file in $source.Where({ $_.Path.StartsWith($module) })) {
                [string] $path = Join-Path -Path $script:Root -ChildPath $file.Path
                [string] $code = [System.IO.File]::ReadAllText($path).Replace("`r", '')

                if (-not $code.Contains($type.Name)) {
                    continue
                }

                if ($code -cmatch "(?m)^pub struct $($type.Name)\b") {
                    $declared++
                }

                foreach ($one in Find-Opening -Code $code -Name $type.Name -Making $type.Making) {
                    $open.Add("$($file.Path): $($type.Name): $one")
                }
            }

            $declared | Should-Be 1 -Because "$($type.Name) is declared once, in $module"
        }

        $open | Should-BeCollection -Count 0 -Because (
            "a different one is a new one, that names its predecessor:`n" + ($open -join "`n")
        )
    }
}
