# Xmip PowerShell style

PowerShell has community conventions. These are those, plus this project's
opinions where they differ. The opinions exist because the code has to be read
and debugged by a person, not admired for being terse.

## 1. Layout

**Opening brace on the statement line.** Closing brace on its own line, aligned
with the statement that opened it, and `else`, `elseif`, `catch` and `finally`
start a line of their own after it.

```powershell
if ($null -eq $manifest) {
    throw [System.InvalidOperationException]::new('The manifest is missing.')
}
else {
    return $manifest
}
```

**Format Document is the formatter.** `PSScriptAnalyzerSettings.psd1` at the
root holds the layout: these braces, four-space indentation, a continued
pipeline indented once, whitespace around operators and pipes, and `=` aligned
in a hashtable. VS Code formats with the same settings (section 6), and the
landing refuses a file Format Document would change.

**One statement per line.** No collapsed blocks, even for a single `return`.

```powershell
# No.
if (-not $Text) { return $null }

# Yes.
if ([string]::IsNullOrWhiteSpace($Text)) {
    return $null
}
```

The collapsed form cannot hold a breakpoint, and a debugger stepping through it
tells you nothing about which branch was taken.

**Four spaces, never tabs. Lines no longer than 100 characters.**

100 is a **strict recommendation**, not a law, and it was 120 until 2026-08-30
— a longer leash than the owner wanted, corrected by the owner: code shall be
readable. It is gated because gating it has paid — over one long session it
caught twenty-five real violations, including one with trailing whitespace a
grep had reported as clean. A line that genuinely needs the width, such as a URL
or a fixture string that cannot be broken without changing what it tests, is
allowed to exceed it and says why in a comment beside it.

The 89 lines that sat between 101 and 120 when the limit moved were recorded in
a per-file ratchet in the test — counted debt, not permission. Each file's
number could only shrink, and the last two files reached zero on 2026-12-09:
the ratchet stands empty, so every line holds the limit. rustfmt already holds
the Rust side to the same width by default.

**Ask before breaking it.** The exception is agreed first and the reason written
into the code afterwards, never the other way round — `rust-style.md` makes the
argument in full, and it applies to an assistant more strictly than to anyone
else.

`rust-style.md` makes the same argument about file length: neither is a rule
good code never breaks, both are rules good code breaks knowingly.

**Blank line between logical steps.** A wall of twenty consecutive statements is
one step to the parser and twenty to the reader.

**A file is named for what it defines, in the singular.** `Publish-XmipChange.ps1`
defines that cmdlet; `test/Allocation.Test.ps1` is the allocation test. Pester
discovers `*.Tests.ps1` by default, so the estate tells Pester its extension
through `Get-XmipPesterConfiguration` — every run, the gate and
`Start-XmipTest -Suite Xmip.Test.Estate` alike — rather than bending its files to the
tool. The owner's ruling, 2026-09-11: the tool's convention is not the estate's.
The verb is Start: Xmip's tests are suites a person starts, the System Tests and
the estate's Pester suite alike. Invoke is for crossing a boundary — another
language, process or computer, as `Invoke-XmipCargo` crosses into cargo — and a
test run crosses none (the owner, 2026-09-12).

## 2. Functions

**A function fits on half a page — about 30 lines of body.** Longer means it is
doing more than one thing, and the fix is naming the parts rather than
scrolling.

**Of body.** The `param()` block below costs four lines per parameter, so a
three-parameter function spends fourteen lines before it does anything. Counting
that against the limit set this rule fighting the next one, and the next one
always won. `Xmip.Style.Test.ps1` subtracts the parameter block, and a doc
comment above a nested function counts against whichever function encloses it —
which is why the pure helpers in `Sync-XmipEstate.ps1` sit at file scope.

**Full `param()` block, always.** Never the inline `function Foo($a, $b)` form,
which cannot carry attributes and hides what is mandatory.

```powershell
function Test-XmipFloor {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string] $Name,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string] $Minimum
    )
```

`[Parameter(Mandatory)]` is the form Microsoft's examples use;
`Mandatory = $false` is never written.

**One parameter per line, blank line between them, type on every one.**
`[AllowNull()]` and `[AllowEmptyString()]` where empty is genuinely legal — they
document what the caller may pass, which a bare `[string]` does not.

**Declare `[OutputType()]`.** PowerShell does not enforce it. It drives
completion and states intent, and a wrong one is a bug worth fixing.

**Comment-based help on anything non-obvious**, stating what it returns and
when — particularly what `$null` means.

## 3. Calls

**Name every argument.** Positional calls are a puzzle at the call site and a
silent failure when a parameter is inserted.

```powershell
# No.
Test-XmipFloor $name $found $minimum

# Yes.
Test-XmipFloor -Name $name -Found $found -Minimum $minimum
```

**Splat when a call would exceed 100 characters**, or when it takes more than
about four arguments.

```powershell
[hashtable] $install = @{
    Name            = $id
    Repository      = 'PSGallery'
    Scope           = 'CurrentUser'
    TrustRepository = $true
    AcceptLicense   = $true
}

Install-PSResource @install
```

A splat is also a value: it can be built conditionally, logged, and inspected in
the debugger, which a 200-character invocation cannot.

**Never use backtick line continuation.** Reach for a splat.

The backtick exists to make a multi-line call *pretend* to be one line, and
that is the whole problem: it treats a call that has outgrown a line as a
formatting inconvenience rather than as a call with too many arguments. The
formatting is a symptom.

A splat fixes the actual thing. The arguments become a value with a name — you
can build it conditionally, log it, assert on it, and stop on it in a debugger.
None of that is true of a 200-character invocation, and none of it is true of
the same invocation wearing backticks.

And the mechanical hazard is real on top of the design one: the character is
invisible, and **one trailing space after it silently breaks the statement** —
PowerShell stops treating it as a continuation and you get two statements that
each parse. A `grep` for a backtick at end of line reported zero in a file that
had one, because of exactly that trailing space.

Use a splat, a pipeline, or parentheses.

## 4. Values

**Single quotes unless the string expands something.** `'literal'` cannot
surprise you with a `$` and needs no escaping. Reserve `"..."` for interpolation
and subexpressions.

**Type every variable at its first assignment, and every parameter.** The
owner, 2026-10-05: *why aren't you treating it as a typed language when one
can. You can say $a = 1 or $a = "1", both will still work but compute better
or worse later, just spell out the type and we will be fine.* A
scriptblock's parameters are typed too.

```powershell
[version] $actual = Get-XmipReportedVersion -Text $Found
[string[]] $names = @($manifest.repositories.name)
```

**`$null` on the left of a comparison.**

```powershell
if ($null -eq $actual) {
```

Not style — correctness. `$array -eq $null` *filters* the array and returns its
null elements rather than a boolean. Null on the left is always a comparison.

**Test emptiness explicitly.** `[string]::IsNullOrWhiteSpace($x)` rather than
`-not $x`, which is true for `0`, `''`, `$false` and an empty array alike.

**A loop variable is never a parameter.** Also correctness rather than taste,
and gated.

```powershell
param([string[]] $Module)

foreach ($module in $Module) { ... }    # one variable, two meanings
foreach ($name in $Module)   { ... }    # two variables
```

Variable names are case-insensitive, so `$module` and `$Module` are the same
storage. The loop still runs — the enumerator was taken before the first
assignment — but every read inside the body is ambiguous, and the array the
caller passed is gone after the first iteration.

Both `Test-XmipModule` and `Submit-XmipModule` were written this way and neither
misbehaved visibly, because `Join-Path`, `Write-Host` and `ShouldProcess` all
accept an array and do something plausible with one. It surfaced on 2026-08-29
only when the variable reached a `[string]` parameter, which refused it. The
second instance was in the function that commits and pushes the estate.

**Nor is any local written under another spelling of a parameter.** The same
defect in a second shape, found on 2026-09-22 when helpers nested inside
`Sync-XmipEstate` were lifted out and given a `$GitHub` connection parameter:
one of them already held a local `$github` for a repository's settings, and
handed the settings on as the connection. Assigning to a parameter can be
right — `$Root = Get-XmipRepositoryRoot` fills a default — so the gate asks
only whether the spelling differs, which is never deliberate. It found two
more on its first run, one of them giving the `-Install` switch of
`Install-XmipPrerequisite` a hashtable's type.

**Explicit `return`.** PowerShell's implicit output is real and useful; it is
also how a stray expression ends up in a function's return value. Say what comes
back.

**Declare, then branch. Never assign a default you would immediately
overwrite.** This is the one rule here that was learned rather than imported.

```powershell
# No. $Path[-2] is evaluated for every caller, including the ones where
# $Path has a single segment, and those throw IndexOutOfRange.
[string[]] $topics = @('technology', $Path[-2], $Path[-1])

if (-not $isImplementation) {
    $topics = @($domain.ToLowerInvariant())
}

# Yes. Each expression is evaluated only where it is valid.
[string[]] $topics = @()

if ($isImplementation) {
    $topics = @('technology', $Path[-2], $Path[-1])
}
else {
    $topics = @($domain.ToLowerInvariant())
}
```

Default-then-override *reads* as though the default is provisional. It is not:
it is an unconditional statement, and it runs before the condition that would
have excused it. `Resolve-XmipNodeFact` acquired this defect during a restyle,
threw on `xmip.core`, and took four failing tests to find.

The declarative form is the second one, even though it is longer — the
condition governs the expression rather than following it. Where the value is a
simple constant and the expression cannot fail, a default is fine. The rule
bites when the default *computes* something.

## 5. Behavior

**Strict mode and `'Stop'` once.** Xmip.psm1 sets `Set-StrictMode -Version
3.0`, `$ErrorActionPreference = 'Stop'` and
`$PSNativeCommandUseErrorActionPreference = $true` at module scope, and
every function of the module runs under all three; a script outside the
module sets them on its first lines. `Latest` is not used: it means
whatever the next release makes it.

**An operation switch means do it. `-WhatIf` means do not.** There is no
`-Apply`. Reporting is the default and needs no ceremony to reach.

**`SupportsShouldProcess` on anything that changes the world**, and call
`$PSCmdlet.ShouldProcess()` before it changes.

**A failed precondition is an error, not a warning.** A function that cannot
go on throws (5a: a typed throw); an error the command goes on after is
`$PSCmdlet.WriteError()`, which sets `$?` to false where `Write-Error` may
not. A rule that reports and returns success is not a rule.

**A script writes to the streams. Capturing them is the caller's business,
with `*>`.** No `Start-Transcript`, no `-LogPath` parameter, no logging
framework. PowerShell already has redirection and it works on any command.

```powershell
& { ... } 6>&1 5>&1 4>&1 3>&1 2>&1 | Tee-Object -FilePath ./land.log
```

There are six redirectable streams, and a seventh that cannot be redirected:

| # | Stream | Written by |
| --- | --- | --- |
| 1 | Success | `Write-Output` |
| 2 | Error | `Write-Error`, and a native command's stderr |
| 3 | Warning | `Write-Warning` |
| 4 | Verbose | `Write-Verbose` |
| 5 | Debug | `Write-Debug` |
| 6 | Information | `Write-Information`, **`Write-Host`** |
| — | Progress | `Write-Progress` — no redirection exists |

**Only Success can be redirected *into*.** `n>&1` is the only merge direction
PowerShell has, so anything `Tee-Object` is expected to see must be merged into
Success first — one operator per stream, and each one is easy to forget.

`Write-Host` writing to Information rather than Success is the trap: a script
that reports its progress with `Write-Host` produces a log that looks complete
and contains none of it, unless `6>&1` is there.

`*>` is not this. It sends every stream to a *file* and nothing to the console,
which leaves the operator watching an empty terminal while the log fills up.
Useful for an unattended run and wrong for a run somebody is watching.

See [about_Redirection](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_redirection).

**A script that builds its own log file is a script that decided for its
caller.** It writes where it wants, it names the file what it wants, and it
still cannot be redirected somewhere else without a parameter nobody asked for.

**A native command's output goes through the streams too**, so it lands in the
same redirect:

```powershell
& git -C $Directory @Arguments 2>&1 | ForEach-Object { Write-Host "     git| $_" }
```

**A temporary folder is `New-TemporaryDirectory`'s, or `$TestDrive` in a
test**, and a temporary file is `New-TemporaryFile`'s. Never a name built
under `[System.IO.Path]::GetTempPath()` or `/tmp`, and never
`GetTempFileName()`: the platform's call names the folder at random, where a
name built by hand can be known and made first by another account (ADR-0015,
amendment 2026-11-11) and is left behind when a run stops early. A folder a
script makes it removes in a `finally`; Pester removes `$TestDrive` with its
block. PowerShell 7.7.0 brought `New-TemporaryDirectory` (ADR-0021, amendment
2026-11-19).

```powershell
[string] $folder = (New-TemporaryDirectory -Prefix 'xmip-pester-').FullName

try {
    Set-Content -LiteralPath (Join-Path -Path $folder -ChildPath 'run.ps1') -Value $run
}
finally {
    Remove-Item -LiteralPath $folder -Recurse -Force -ErrorAction SilentlyContinue
}
```

## 5a. Idiom: PowerShell 7.7 as its own guides write it

Sections 1 to 5 say how the estate lays PowerShell out. These rules come from
Microsoft's cmdlet development guidelines, the about_ topics, "Everything
about exceptions", "Script authoring considerations" and the 7.4 to 7.7
release notes; the estate runs the latest PowerShell (CONTRIBUTING,
toolchain). Where a rule says *proven*, it was run in pwsh 7.7 before it was
written.

### Commands

**A command is an approved verb and a singular noun** (guidelines RD01 and
SD01; `PSUseApprovedVerbs`, `PSUseSingularNouns`). A new act on a known noun
is a parameter, not a new command.

**A function that takes the pipeline does its work in `process`, and writes
each result as it is made** (SC02, SC03; `PSUseProcessBlockForPipelineCommand`).
Gathering results to return at the end holds the whole set in memory and shows
the caller nothing until the last one. Section 4's explicit `return` is for a
function that gives one value.

**A switch changes the default to the less common mode, has no default value,
is never positional, and is read by its value, never its presence**
(about_Functions_Advanced_Parameters). Since 7.7 the shipped cmdlets honor
`-Switch:$false` too, so a forwarded `-Recurse:$Recurse` means what it says. A
parameter is `[switch]`, never `[bool]` (SD03); `[Nullable[bool]]` only where
"not given" is a third state.

**A completer several commands share is one `Register-ArgumentCompleter`** in
Xmip.psm1, calling a private helper, not the same `[ArgumentCompleter()]`
copied onto each command.

**The module's floor is Xmip.psd1's `PowerShellVersion`.** A file the module
dot-sources carries no `#requires` of its own.

**`-WhatIf` reaches the cmdlets a function calls, through `$WhatIfPreference`,
never a native command or a .NET method.** A function that does both guards
its whole change with one `ShouldProcess`. A value is read with
`Select-Object -ExpandProperty` or `-Process`, never `ForEach-Object
-MemberName`, which asks `ShouldProcess` and under `-WhatIf` reads nothing.

**A wildcard never reaches a native command in an array.** On Linux and macOS
PowerShell expands a `'*.ps1'` splatted to `git` against the current folder,
so the pathspec git gets is whatever files stand there (found 2026-12-09, in
the landing's own list of changed PowerShell files). A wildcard is written
in the command itself, quoted, or the output is filtered in PowerShell.

### Errors

**A failure is a typed throw:** `throw [System.InvalidOperationException]::new($message)`,
or the .NET type that names the failure (`[System.IO.FileNotFoundException]`,
`[System.ArgumentException]`), never `throw 'text'`. The message stays the
error's text and the type tells a `catch` what failed. Not
`$PSCmdlet.ThrowTerminatingError()`, which "Everything about exceptions"
offers: proven, a `throw` in a function stops the caller's script even under
the caller's `'Continue'`, while `ThrowTerminatingError` ends only the
caller's statement, and the script goes on to its next one. A landing that
goes on after a failed step is the defect this rule prevents.

**An error the command goes on after is `$PSCmdlet.WriteError()`**, which sets
`$?` to false where `Write-Error` may not.

**A `catch` names the types it handles,** several in one clause, derived before
base: `catch [System.IO.IOException], [System.UnauthorizedAccessException]`. A
`catch` that returns a default for any exception hides the defect it caught; a
`catch` that only throws the same error again is deleted. `trap` is not used.
Since 7.7, null or empty argument validation throws `ArgumentException`, not
`PSArgumentNullException`.

**An expected outcome is tested, not caught** (the owner, 2026-12-09: *.NET
exceptions might be expensive, try to avoid them*). In pwsh 7.7,
`try { [int]'x80' } catch { }` cost about 626 µs a round and
`[int]::TryParse('x80', [ref] $value)` about 133 µs. Use the .NET Try forms
(`TryParse`, `TryGetValue`, `TryAdd`), `Test-Path` or `[IO.File]::Exists`
before a read that may miss, and `-ErrorAction Ignore` on a cmdlet whose miss
is an answer the next line tests (`Get-Command`, `Get-Process -Id`).

`-ErrorAction Ignore` on a call to an advanced function does **not** stop a
`throw` inside it, and `SilentlyContinue` does, running on past the failure
(proven). Neither asks a question: a function whose miss is an answer gives
that answer, a `$null`, a `[bool]` or a result object, and the caller tests it.
`$ErrorActionPreference` is never set to `SilentlyContinue` or `Ignore` over a
block.

**A native command's exit code is an error.** With
`$PSNativeCommandUseErrorActionPreference = $true` (section 5) a non-zero exit
throws. A command whose non-zero code is an answer, not a failure, runs in its
own scope with the variable `$false` and reads `$LASTEXITCODE` on the next
line:

```powershell
[int] $code = & {
    $PSNativeCommandUseErrorActionPreference = $false
    $null = & git -C $Directory diff --quiet
    $LASTEXITCODE
}
```

A native command runs through `Invoke-XmipGit` or `Invoke-XmipTool` where one
fits. `native || $(throw ...)`, never `native || throw ...`, which runs a
command named `throw`. A program's output is read in its own encoding with
`$PSApplicationOutputEncoding` (7.7), never by swapping
`[Console]::OutputEncoding`.

**A long call into .NET is cancelled with the pipeline.** Pass
`$PSCmdlet.PipelineStopToken` (7.6) to an async .NET method, so Ctrl+C stops
the work rather than leaving it running.

### Values and cost

**One variable, one type.** A variable keeps one meaning and one type in its
function; a value of another kind takes another name.

**A value chosen by a condition is a ternary,** `[string] $kind = $IsWindows ?
'zip' : 'rpm'`; a default is `$a ?? $b`, a late default `$a ??= $b`, and a
member of what may be `$null` is `${a}?.Name`. One value tested against
several constants is a `switch`. An `if` statement keeps its block on lines
of its own.

**A collection is the loop's own output, assigned: `$x = foreach (...) { ...
}`.** A `List[T]` is only for a collection several places add to, and `+=` on
an array never. Measured in pwsh 7.7 at 50,000 items: the assigned loop took
169 ms, `List.Add` 2,273 ms, array `+=` 21,043 ms.

**Output is discarded with `$null =`**, 1.65 times faster than `| Out-Null`;
`[void]` is kept for a method call. An array is kept whole on output with
`Write-Output -NoEnumerate -InputObject $a`, not `, $a`.

**Look up by key.** A lookup inside a loop builds `@{}` once, or
`Group-Object -AsHashtable`, and indexes it, never a `Where-Object` per item.
A property bag is `[ordered]@{}` cast once to `[pscustomobject]`, with
`PSTypeName = 'Xmip.X'` as its first key, never `Add-Member` in a loop. One
property joined is `Join-String -Property Name -Separator ', '`. A large file
is streamed with `[System.IO.File]::ReadLines()` or read whole with `-Raw`.

**Parallel work is a thread job** (`Start-ThreadJob`, `ForEach-Object
-Parallel`): 20 items took 7.58 s with `Start-Job`, 2.37 s with
`Start-ThreadJob` and 0.79 s with `-Parallel`. `Start-Job` stays only where a
job changes process-wide state, as `Invoke-XmipLandingPart` sets each part's
environment variables.

**Importing Xmip is measured like any start.** It took 8 to 9 seconds in
2026-12, about 5 of them dot-sourcing some 200 files; a change that adds to it
says how much.

**Types and namespaces.** Each file that writes a short generic type states
`using namespace System.Collections.Generic` itself: a `using` reaches the
files dot-sourced after it, so a file that leans on another's breaks when the
order changes (proven). An `[OutputType()]` inside a Pester block writes the
type in full; it does not see `using namespace`.

**Paths.** `Join-Path -Path $root -ChildPath 'a', 'b', 'c.txt'` (7.6), and
`-Extension '.json'` with a `-ChildPath` (7.7; a whole path alone fails,
proven); `Split-Path -LeafBase` for a name without its extension. File names
compare case-sensitively on Linux, while `-eq`, `-in`, `-contains` and
`-match` ignore case: a path identity compares with
`[System.StringComparison]::Ordinal` on Linux.

**Environment variables are removed, not emptied.** `Remove-Item Env:NAME`,
or `[NullString]::Value` as the value: on Linux,
`[Environment]::SetEnvironmentVariable($name, $value)` with a `$null`-valued
variable passes `''` and leaves the variable set and empty (proven).

**JSON.** `ConvertFrom-Json -AsHashtable` keeps key order (7.3) and reads
comments; a field whose date text must stay text is read with `-DateKind
String` (7.5). `ConvertTo-CliXml` and `ConvertFrom-CliXml` (7.5) where
PowerShell writes for PowerShell; a pair whose other end is .NET keeps
`PSSerializer` on both.

**Smaller forms.** `[ValidateRange('NonNegative')]` and `('Positive')`;
`Install-PSResource` from PSResourceGet, not `Install-Module`;
`New-TemporaryDirectory -Prefix` (section 5); `New-Guid` where a time-ordered
UUID version 7 is wanted (7.7), `[guid]::NewGuid()` where random is the
point; `Microsoft.PowerShell.ThreadJob\Start-ThreadJob` (7.6); no
`-NoTypeInformation` on the CSV cmdlets (obsolete in 7.7); no
`Invoke-Expression`, and `--%` only for a Windows native quirk.

### Tests

**Pester 6's `Should-*` assertions, and only those.** `Should.DisableV5` is on
and the floor is Pester 6.3.0, so `Should -Be` fails. `Should-BeTrue` takes a
`[bool]` only, `Should-BeTruthy` anything else; `Should-BeCollection` keeps
order, `Should-ContainCollection` finds members; a mock is asserted with
`Should-Invoke`, `Should-Invoke -Verifiable` and `Should-NotInvoke`. A call
that must not throw is simply called. `Should-Throw` writes the error it
caught to the pipeline, so inside a block whose output is collected it is
`$null = { ... } | Should-Throw`.

**Discovery runs only what a test's name needs.** That value is set once in
`BeforeDiscovery` and handed to its block with `-ForEach`; everything else
runs in `BeforeAll` and `It`.

## 6. What this is enforced by

`test/Xmip.Style.Test.ps1`, over `Xmip/` and `test/`. It fails on:

| Rule | Section | Enforced |
| --- | --- | --- |
| Line over 100 characters | 1 | yes, with a per-file ratchet |
| A file of the module over 400 lines | 1 | yes |
| Backtick line continuation | 3 | yes |
| A loop variable that is a parameter | 4 | yes |
| A local written under another spelling of a parameter | 4 | yes |
| A call to `GetTempPath()` or `GetTempFileName()`, but in a file allowed with its reason | 5 | yes |
| A file that does not parse | — | yes |
| Function over 35 lines | 2 | **reported, not gated** |

The landing checks the rest, over every PowerShell file a change touches in
any repository of the estate, module repositories' build and test scripts
included:

| Rule | Section | Checked by |
| --- | --- | --- |
| A finding of the rules in `PSScriptAnalyzerSettings.psd1`, lines over 120 among them | 5a | the landing's PowerShell part, `Test-XmipPowerShellChange`, with the newest PSScriptAnalyzer |
| A file Format Document would change | 1 | the same part, with the PSScriptAnalyzer the VS Code extension bundles |
| An analyzer that fails to run | — | the same part: an error is a failure, never a pass |
| VS Code formatting otherwise than the settings file | 1 | `test/PowerShellCheck.Test.ps1` |

The analyzer processes receive file paths as CLIXML on standard input, so an
estate-wide check is independent of Windows' command-line capacity. A detached
suite uses an encoded loader of fixed size: it reads its script from a
temporary file and removes that file before running the script.

The finding check runs the settings file's rules less the eleven formatting
rules, which Format Document's check holds; a formatting rule that both ran
would report one defect twice. It calls `Invoke-ScriptAnalyzer` once with
every rule but five, and once for each of the five alone:
`PSUseCorrectCasing`, `PSUseCmdletCorrectly`, `PSAvoidReservedCharInCmdlet`,
`PSProvideCommentHelp` and `PSUseShouldProcessCorrectly` read shared command
data, and together in one call they race and fail at random
(PowerShell/PSScriptAnalyzer#2229). The split goes when a release carries
the fix, pull request #2206. A stub that must break a rule, such as a test's stand-in for a command,
states its reason in a `SuppressMessageAttribute` with a `Justification`.

**The first table is checked.** Every gating test in `Xmip.Style.Test.ps1` must
have a row there, and the count is asserted. The loop-variable rule was gated on
2026-08-29 and went undocumented, because the only checks on this document were
that it names the test file and states the line length — neither of which any
new rule would touch. A document that describes what is enforced has to fail
when it stops doing so.

Findings are returned as objects, not printed as text, so a failure can be
grouped and sorted rather than read:

```powershell
Get-XmipStyleFinding | Group-Object Rule
Get-XmipStyleFinding | Where-Object Rule -eq 'LineLength' | Format-Table
```

Function length is measured with the PowerShell AST, and a function is charged
only for its own lines — a cmdlet that contains eight nested helpers is not
blamed for their length, because that number would hide which helper is
actually too long.

**Function length was a gate and is now a report, and the reason is worth
keeping.** It ran with a waiver list that reached sixteen entries. Over one long
session the line-length rule caught twenty-five real violations and the backtick
rule caught five — including one with trailing whitespace that a `grep` had
reported as zero. The length gate caught **nothing**. Every failure it produced
was a waiver number needing adjustment, four times consecutively, while the work
it interrupted waited.

A rule whose only output is maintenance of its own exception list is not
enforcing anything.

Length was also the wrong measure. `New-XmipTransactionReport` was thirty-eight lines
of which twenty were a single hashtable literal — that is a shape, not
complexity — while a short function with deeply nested branches sails through.
So the report prints **branches** beside length: `if` and `elseif` clauses,
loops, `switch` clauses, `catch` blocks, ternaries, and `-and` / `-or`, which
are branches wearing an operator. That number is the one to read.

Gate it again only with evidence: a real defect it would have caught, and a
threshold taken from measured data rather than guessed.

The rules this file does **not** yet enforce are the ones needing judgment:
one statement per line, named arguments, a typed throw, an expected outcome
tested rather than caught. They are stated above and reviewed by people;
single quotes where nothing expands are the analyzer's
(`PSAvoidUsingDoubleQuotesForConstantString`). Listing them here as enforced
when they are not is the failure mode this section already had once —
`Xmip.Style.Test.ps1` was named here for some time before it existed.

Style that is only written down decays. ADR-0021 made that argument about
version floors, and it applies equally here.
