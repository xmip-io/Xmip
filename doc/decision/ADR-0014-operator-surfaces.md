# ADR-0014: The operator surfaces and their language

## Status

Accepted. Implementation follows in separate reviewed changes.

The versioning question the 2026-08-26 amendment left open — one header, two
audiences, different stability expectations — is answered by ADR-0027: a second
header, `xmip_operate.h`, versioned apart from the module boundary.

The identity consequence the same amendment recorded is answered by the
amendment of 2026-10-13: every surface operates a node through the node's
operate listener and holds no runtime state, so no operator session sits beside
a node's identity contexts (open problem 20, option C).

## In brief

- Theme: Operating Xmip
- Subject: The operator surfaces and their language
- Name: The operator surfaces
- Order: 1
- Concepts: ABI, the interface into Xmip; act, an operator's: taken, refused, asked or uncertain; Audit, the durable record; Blazor, .NET, the GUI; CLI, `xmip`, Rust; door, an operator's act's; Observation, and why it is lossy; Phone app, APK; Remote operation, WinRM, SSH

Rust is the language of the runtime; everything in the message path is Rust.
Across a language boundary everything goes through the C ABI; Rust to Rust,
through traits (amendment 2026-10-12). The command line, `xmip`, is Rust
on the runtime's traits, so it runs where .NET does not; the PowerShell module
and the GUIs, a MAUI desktop and a Blazor web, are .NET 11 through the C ABI
(`Xmip.Abi`). The four stay, each for its purpose (amendment 2026-10-13); the
desktop runs on Windows, macOS and Linux, Linux through Avalonia's backend for
.NET MAUI (amendment 2026-10-19).

**No surface goes through another surface to reach Xmip.** `xmip-core-abi` is the interface *into* Xmip —
configuration, runtime, observing, eventing, auditing — and not only the
boundary loadable Modules plug into. The amendment of 2026-08-26 put it there,
superseding the original clauses that made every surface a client of the `xmip`
executable: that made the CLI a chokepoint, where a capability had to be a
command before it could be a screen, and left the PowerShell module scraping
JSON out of a subprocess.

The guarantee that mattered survives and is stronger. One definition of what an
operator can do, so surfaces cannot drift the way the BizTalk console and its
PowerShell provider did — now held by a normative versioned contract with a
written specification rather than by a Rust library inside one executable.

Observation never sits in the message path and is lossy by design; `report` and
`audit` are the durable records. A command is run on another machine through
existing shell remoting — PowerShell Remoting over WinRM or SSH, and the CLI
over SSH; a surface operates a node over gRPC to its operate listener — on
TCP inside mutual TLS from another machine, at its local endpoint, a named
pipe or a Unix domain socket, from its own — and calls the C ABI directly
only for what has no node behind it (ADR-0052, amendment 2026-10-05;
amendment 2026-10-13), and SignalR is only between the web host and a GUI
client.

**An operator's act goes through Xmip Storage.** The node a surface reaches
is the act's door: it admits the caller by the caller's own role and writes
the act to Xmip Storage, with who and when, asked of the node that owns
what it acts on; that node's act watch judges the caller again by its own
lists, takes it and decides it once, and the door answers *taken*,
*refused* or *asked*, an act that waits, never expiring, for a node not
running. An act whose answer is lost is *uncertain* and is never sent again
(amendment 2026-12-25). Only a door declaring the operational role carries
an act to another node, and a snapshot is never acted on (amendment
2026-11-13).

## Context

Xmip has a runtime and no way to look at it. The manifest already declares the four observation capabilities, xmip-core-event, xmip-core-observe, xmip-core-report and xmip-core-audit, and the three surfaces, abi, cli and powershell. What it does not have is anything an operator sits in front of.

Two are required: an executable, and a web solution. Both configure, operate, report and observe.

Monitoring is not a fifth verb. It is xmip-core-observe, which was already declared and is only now getting a surface.

BizTalk is the warning. Its Administration Console was simultaneously the live monitor and the historical query tool, reading the same tracking tables in the same SQL Server instance the runtime depended on. Turning tracking on cost throughput, so the standard field advice became to turn tracking off in production. A monitoring system that must be disabled to go fast is not a monitoring system.

The same console reached into the MessageBox directly. That is why parts of it were never scriptable, and why what the console could do and what the PowerShell provider could do drifted apart.

## Amendment, 2026-08-26: the ABI is the interface into Xmip

**Supersedes clauses 3, 9 and 13.**

`xmip-core-abi` is **the interface into Xmip** — configuration, runtime,
observing, eventing, auditing and the rest. It is not only the boundary that
loadable Modules plug into.

**Its clients are the operator surfaces in every language but Rust:**

```text
xmip-core-powershell   the PowerShell module
xmip-core-gui          .NET 11 MAUI, the desktop GUI
xmip-core-gui          .NET 11 Blazor, the web GUI
```

All three go to the ABI; the command line, Rust, calls the same code Rust to
Rust through the runtime's traits (amendment 2026-10-12). None of them goes
through another surface to get there.

### What this replaces

Clauses 3, 9 and 13 made every surface a client of the `xmip` executable, and
so made the CLI a chokepoint: every capability any surface needed
had to be expressible as a command first, and every other surface was a client
of a *program* rather than of a contract. The PowerShell module's job became
scraping JSON out of a subprocess.

### What holds instead

**The guarantee survives and gets stronger.** Clause 13's real value was
*implemented once* — one definition of what an operator can do, so surfaces
cannot drift the way the BizTalk console and its PowerShell provider did. That
now sits at the ABI, which ADR-0012 already made a **normative, versioned
contract with a written specification**. A Rust library inside one executable
was never that.

**One path becomes one contract.** Clause 3's intent — no surface gets a
privileged route, no private endpoint, no direct store access — is unchanged.
What changed is where the single route runs: through the ABI rather than through
the `xmip` binary.

**The CLI stops being special.** It is one surface among four, and a
capability does not have to be a command before it can be a screen.

### Consequences, recorded rather than discovered

**The .NET surfaces P/Invoke a C ABI.** `xmip_module.h` is C (ADR-0012), so
`powershell` and `gui` carry native libraries per platform and per
architecture — Windows, Linux, macOS, x64 and arm64. ADR-0015 packages the node
and does not yet cover a PowerShell module shipping native binaries.

**The runtime loads in-process** for what has no node behind it. ADR-0022
clause 3 says different identity contexts must not share a Host Service; a
surface operates a node through the node's operate listener and holds no
runtime state (amendment 2026-10-13), so no operator session sits beside a
node's identity contexts (open problem 20, option C).

**The ABI serves two audiences.** Module authors plug *in*; operator surfaces
drive *from outside*. One header, two consumers, different stability
expectations — a versioning question ADR-0012 did not have to answer when the
boundary faced one way.

**Remoting is unaffected in principle.** PowerShell Remoting still carries a
session over WinRM or SSH for a command run on another machine; a surface that
reads, follows or acts on another node reaches the node's operate listener over
gRPC inside Xmip's mutual TLS (amendment 2026-10-12).

## Amendment, 2026-08-26: xmip-core-webapi is retired

`xmip-core-webapi` was declared in `architecture.toml` as *"HTTP Web API for
addressing Xmip Streams, Messages and Journeys"*, created on GitHub, and mounted
as a submodule — with no architecture document describing it and no decision
record authorizing it. It is retired, and its repository deleted (amendment
2026-09-22).

**It contradicted clauses 3 and 6 of this record.** An HTTP API for addressing
Xmip's own Streams, Messages and Journeys is a private endpoint and a second
path from an operator to the runtime, which clause 3 forbids in its first
sentence, and it is a bespoke remote control protocol, which clause 6 forbids by
name.

**The capability already exists.** `xmip-core-logic-http-api` over
`xmip-core-transport-http` is the Web API, and `[logic]` in the manifest reads
*"**Expose** and invoke method-oriented protocol operations"* — serving an HTTP
API was always in scope there. `webapi` duplicated it at module level, in a
different domain, distinguished only by plane: integration versus management.
Management is the one this record rules out.

**The case that could have justified it does not exist.** A Blazor WebAssembly
GUI cannot invoke an executable and would need an HTTP endpoint. But
`xmip-core-gui` declares *"two hosts: Hybrid in the desktop application and
server-side on the web"* — neither is WebAssembly, and both reach a node
through its operate listener (amendment 2026-10-13).

**How it survived.** It was `xmip-core-api`, renamed to `webapi` to stop it
colliding with `xmip-core-abi`. The rename made it look deliberate — an
ambiguous name someone might have questioned became a specific one that reads
like a decision. Nobody asked whether it should exist, including the assistant
that created it on GitHub on 2026-08-26 and cemented it.

**If a management surface over HTTP is ever wanted**, the answer is not a
module. It is an ordinary Xmip artifact: a Receive Location on
`transport-http` with `logic-http-api`, routing to Processes that answer each
request with a response Message (`runtime-model.md` section 11). Xmip operated through
its own message model, with identity, authorization, audit and Journeys applying
to management operations for free.

That carries a real hazard, named in `open-problems.md` problem 16 as the
tempting wrong answer: an estate that reconfigures itself through its own
message flow has no configuration anyone can read. It needs deciding, not
building.

## Decision

1. Rust is the language of the runtime. Everything in the message path is Rust.
2. The PowerShell module and the GUIs, desktop and web, are written in .NET 11; the command line is Rust (clause 7; amendment 2026-10-12).
3. A surface gets no privileged path, no direct store access and no private endpoint. Across a language boundary every surface reaches Xmip through the C ABI, and Rust to Rust through the runtime's traits; none goes through another surface (amendments 2026-08-26 and 2026-10-12).
4. Observation never sits in the message path. observe consumes events. It is not a step that must succeed for a Message to proceed.
5. Observation is lossy by design and says so. report and audit are the durable records. observe is a sample of what is happening now.
6. A command is run on another machine through existing shell remoting: PowerShell Remoting over WinRM or SSH, and the CLI over SSH; Xmip adds no remote command protocol. A surface that reads, follows or acts on another node does so over gRPC to the node's operate listener, inside Xmip's mutual TLS (amendment 2026-10-12).
7. The runtime is Rust. abi is Rust, as the binding crate over the C header that ADR-0012 made normative. cli is Rust: one cross-platform executable that bash and PowerShell both drive, which is why there is no bash module and no bash repository. powershell is PowerShell Core, cross-platform, and Windows PowerShell is not supported. The GUI is .NET 11 Blazor.
8. There is one command-line executable. It is written in Rust, produced by xmip-core-cli, and it is called xmip.
9. No operator surface goes through another surface: the PowerShell module and the GUIs call the C ABI and a node's operate listener, the command line the runtime's traits (amendments 2026-08-26, 2026-10-12 and 2026-10-13).
10. The executable emits text for a person and, with `--toml`, one TOML document for a program (ADR-0052 clause 5). A follow mode emits JSON Lines, one object per line, so it streams down a pipe, over SSH and through a remoting session without becoming a different mechanism.

    **Amendment 2026-12-20 (owner).** Configuration is TOML, including
    environment files with the `.xmip` extension. This replaces the earlier
    `--json` option for single CLI answers. Service protocols including MCP
    and the language server retain their JSON transport. Selection reads
    the cluster declared in each file. A folder with one environment selects
    it automatically. Otherwise a person can select or load a file, and
    unattended commands require an explicit file.
11. A GUI operates a node over gRPC at the node's operate listener — at its local endpoint on the node's own machine, inside Xmip's mutual TLS from another — and calls the C ABI only for what has no node behind it (amendment 2026-10-13).
12. The GUI is one component library with two hosts: Blazor Hybrid for the desktop application and server-side Blazor for the web solution. Both live in xmip-core-gui. The desktop host is .NET MAUI, so every operator surface runs on Windows, macOS and Linux; WPF and WinForms are excluded because they are Windows only. WebAssembly is excluded because a browser sandbox cannot satisfy clause 6. gui is a surface module alongside abi, cli and powershell.
13. What every surface shares is implemented once, in Rust: `operate::surface` in `xmip-core-operate`, which the command line calls Rust to Rust and the .NET surfaces through `xmip_operate.h` (amendment 2026-11-17).
14. A module that is not a Rust crate carries a language key in the manifest. powershell and gui are not crates, and the crate policy assumes Rust. ADR-0011 governs module and repository names; it governs neither the name of a command a person types nor the names of .NET projects.

## Why the split

Rust holds the runtime because that is where correctness under concurrency is decided, where throughput is won or lost, and where a defect is most expensive to find. It is also where the module boundary lives, and ADR-0012 already made that boundary a C ABI rather than a language.

The operator surfaces are .NET because that is where the operators are. The people replacing BizTalk are .NET people, running Windows, already holding PowerShell. A surface they can read, extend and script in a language they know is worth more than one written in the same language as the runtime.

## Reach

Clause 6. A web solution serving many operators across many nodes cannot call into a machine it is not running on. A command run on another machine rides the shells: PowerShell Remoting carries a session over WinRM or over SSH, and the CLI runs over SSH like any other command. A surface that reads, follows or acts on another node reaches the node's operate listener over gRPC (amendment 2026-10-12).

For a command this is worth more than the convenience. Remoting brings its own authentication with it, Kerberos and Active Directory on one path and SSH keys on the other, both already understood and already permitted inside the organizations Xmip is aimed at. The operate listener admits a caller by the identity its client certificate proves inside Xmip's mutual TLS, or by the account the operating system proves at the local endpoint (amendments 2026-10-12 and 2026-10-21).

Streaming survives the crossing. A remoting session returns objects as they are produced rather than at the end, and SSH streams standard output, so a follow mode works remotely without becoming a different mechanism.

## The .NET version

Version 11 is generally available since 10 November 2026 (amendment 2026-11-12) and is a Standard Term Support release, supported until 9 November 2028. Version 10 is the current Long Term Support release and is supported until November 2028, so the LTS window ends later than the STS one.

That tradeoff was put and 11 was chosen. The consequence is recorded rather than argued: the .NET surfaces will need to move to the next LTS sooner than an equivalent version 10 codebase would.

The Xmip runtime is unaffected. It is Rust and does not wait for a .NET release.

## Consequences

ExecutionHostKind::DotNet already exists in contracts.rs. .NET was already a declared execution host, so nothing in the module model changes to accommodate this.

A web solution that can remote into every node holds credentials that reach the whole cluster. That makes the web host a high-value target and it must be treated as one: its own identity rather than a shared operator account, least privilege on each node, and every remote invocation audited through xmip-core-audit like any other operator action. Inheriting mature authentication does not mean inheriting a safe deployment. ADR-0062 (2026-09-25) widens the audit clause from remote invocations to every Xmip program and every act and failure in it, and sends to the operating system's log what audit cannot persist.

## The command

Clause 8. Bash cannot call a C ABI. It can execute a binary and read what comes back, and that is the whole of it, so the command line is one binary. PowerShell can P/Invoke into a native library and reaches the same code through the C ABI (amendment 2026-10-12); what every surface shares is implemented once (clause 13), so the two cannot drift the way the BizTalk Administration Console and its PowerShell provider did.

The binary is called xmip. The repository and the crate are xmip-core-cli under ADR-0011, but ADR-0011 governs module names, not the name of a command a person types at a prompt. A command is one word.

## The GUI

Clause 12. Blazor is what turns two requirements into one. A Razor class library holds the components, Blazor Hybrid hosts them in the desktop application and server-side Blazor hosts them on the web. The two are then literally the same screens. They cannot drift, because there is nothing to keep in step.

MAUI hosts the desktop application because every other decision in Xmip is cross-platform and this one should not be the exception: PowerShell Core runs everywhere, ADR-0015 packages for Windows, Linux and macOS, and the command is a Rust binary. WPF with a BlazorWebView is the better-trodden path and it is Windows only, which would make the desktop application the one surface an operator on Linux cannot run.

The render mode is not a preference. A web solution has to reach many nodes; reaching them means PowerShell Remoting or SSH for a command, and gRPC to each node's operate listener for the rest (amendment 2026-10-12); and a browser sandbox can do neither. WebAssembly cannot satisfy clause 6, so the web solution runs server-side. That is a constraint falling out of an earlier decision rather than a fresh choice.

gui joins abi, cli and powershell in surfaceModules. A provider may ship xmip-<provider>-gui, on the same terms as the other three: their license, their support, no approval.

## Open

**Backpressure.** Clause 10 settles what a follow mode emits and says nothing about what happens when a consumer cannot keep up. Dropping is consistent with clause 5, since observation is lossy by design and says so. Which samples are dropped, and whether the consumer is told it missed some, is not settled. A monitor that silently skips is worse than one that admits a gap.

## Amendment, 2026-09-05: the desktop GUI runs what a browser cannot

Both GUIs read the same operator surface, but they are not interchangeable, and
the reason is the browser's sandbox. **The desktop GUI executes commands a
browser cannot** — it reads and writes the node configuration TOML files on
disk, loads the native runtime library, and asks it to validate or start a node
(`xmip_validate_v1`, `xmip_start_v1`). None of that is available to a page in a
browser: no local file it did not receive over the wire, no native library, no
process control.

The owner's point, 2026-09-05: *the GUI shall be able to execute commands that a
browser can't.* What a page cannot do, the web GUI's server does on the page's
behalf (amendment 2026-09-14).

## Amendment, 2026-09-09: the .NET binding is one project in xmip-core-abi

The 2026-08-26 amendment made every surface a client of the ABI and recorded
that *the .NET surfaces P/Invoke a C ABI*. By 2026-09-09 they did so three
times: `xmip-core-cli` and `xmip-core-powershell` each carried a copy of the
`xmip_module.h` binding and the probe, and `xmip-core-gui` bound
`xmip_operate.h` on its own with its own `XmipStr`. Three bindings of one
header is the drift ADR-0012 and this record exist to prevent, one header at a
time.

**The binding lives with the header.** architecture.toml already says so —
`xmip-core-abi` is *C header, specification and language bindings* — and
ADR-0044 says shared code goes up to what both already depend on. So
`module/foundation/abi/dotnet/Xmip.Abi` is the one .NET binding: the module
boundary (`XmipStr`, `XmipStatus`, the descriptor, host and module structs, the
probe) and the operator boundary (`Operator` over `xmip_operate.h`, with the
health, measurement and lifecycle calls, and the record types the GUI's
`IOperatorSurface` returns). It targets net11.0 like every other project
(amendment 2026-11-02).

**The .NET surfaces reference it by path inside the composed estate**
(ADR-0016): `../../../../foundation/abi/dotnet/Xmip.Abi/Xmip.Abi.csproj`
from each surface project. .NET has no `git = ..., branch = "main"`; a NuGet
feed would be the equivalent and is not worth standing up for four consumers
in one estate. A surface repository therefore builds inside the estate, which
is where `xgit` builds it. This is the one place the estate's "each repository
builds on its own" does not hold, and it is recorded here rather than
discovered.

**What it makes possible.** With the operator boundary bound once, the
PowerShell module gains what only the desktop GUI had: `Get-XmipHealth` and
`Test-XmipNodeConfiguration`, driving a node through `xmip_operate.h` rather
than describing the binding (ADR-0027's complaint about `abi`, `status` and
`probe`); the command line's `xmip health` and `xmip validate` call the same
code Rust to Rust (amendment 2026-11-17). A capability no longer has to be
a screen before it can be a command, which is the 2026-08-26 amendment's
promise the other way round.

## Amendment, 2026-09-10: the configuration tool has two faces

The desktop GUI's configuration half (amendment 2026-09-05) is one tool with
two faces, for two kinds of people. **Operators** run the MAUI executable —
screens, a health tree, Validate, Save and Start. **Developers** edit the same
node configuration where they already are, in VS Code: a **VS Code
extension** is the second face of the configuration tool, and it is a surface
on the same terms as the other four. The owner, 2026-09-10: *the GUI
configuration tool has to be represented as a MAUI executable and a VS Code
extension. Operators are more likely to use the MAUI executable and
developers the VS Code extension.*

**It goes to the ABI, like every surface.** The extension is a TypeScript
shell and nothing more: it starts a language server and shows what the server
says. The server is a Rust binary, `xmip-lsp`, that loads the runtime's
native library and calls `xmip_validate_v1` through `xmip_operate.h` — the
same call the desktop GUI makes through `Xmip.Abi`. No surface goes through
another surface to get there (amendment 2026-08-26): the extension does not
run the `xmip` command, and the server does not link the runtime's crates
directly, because the boundary is the C ABI and the estate has one route
through it.

**Repository.** `xmip-core-gui-vscode`, a technology of `xmip-core-gui`,
mounted at `module/core/operation/gui/vscode`, Rust as its primary language because
the server is the substance and the shell is thin. It ships what a developer
wants from an editor: diagnostics on save from the runtime's own validation
report, and a command to validate a document on demand. Anything the MAUI
face does with the runtime beyond validation — start a node, pause a scope —
stays on the desktop, where an operator is.

**TypeScript lives in the extension and nowhere else, and no JavaScript is
written by hand** (amendment 2026-10-22). The owner, 2026-09-10: *keep
TypeScript and JavaScript only to the VS Code extension; I do not want it
anywhere else.* The estate had already refused
the language twice — it is not a module technology (`module-model.md`,
section 1) and not a contract language (ADR-0042) — and this closes the third
door: no surface, tool, test or build step in any other repository is written
in it. The extension carries it because VS Code's extension host runs nothing
else, and the shell is kept to what that host requires: starting the server,
passing the runtime's path, and showing what comes back. The moment a piece
of logic could live in the Rust server instead, it does.

## Amendment, 2026-09-14: the web GUI offers every role

The amendment of 2026-09-05 made the web GUI monitor-only, on the ground that
a page in a browser cannot read a file on disk, load the native library or
control a process. The owner ruled on 2026-09-14 that the limit is the
browser's and was wrongly made the web GUI's: the web GUI is server-side
Blazor, and its server reaches a node over the node's operate listener, as
clause 11 says every GUI does (amendment 2026-10-13). So the web offers what
the desktop offers, by role:
an Observer watches, an Operator also pauses, resumes and configures, a
Developer also opens the specific point's configuration from its scope. The
rulings and their reasons are ADR-0052, amendment 2026-09-14, which also
requires every surface — the CLI, the PowerShell module and both GUIs — to
drill from the cluster to the leaf, and the prompt to name the node when the
session is remote. What stays from 2026-09-05 is the fact: a browser page
does none of this itself; the web GUI's server does it on the page's behalf.

*Wired 2026-09-29:* until then the web host still ran as Observer, fixed in
its code. Both hosts now take the role by one rule, `RoleAssignment`
in `Xmip.Surface`, per proven caller (ADR-0009, amendments 2026-10-03 and
2026-10-06), as ADR-0009's amendment
of 2026-09-14 says where a role comes from (ADR-0052, amendment
2026-09-29), and an Operator on the web pauses,
resumes and removes an Event subscription (ADR-0065, amendment 2026-09-29),
and pauses and resumes a Subscription (ADR-0013, amendment 2026-09-30).

## Amendment, 2026-09-15: as few cmdlets as possible

The owner, 2026-09-15: *create as few cmdlets as possible; use parameters,
like the CLI uses commands and arguments.* This says how small the PowerShell
module is. `xmip` is one executable with eleven commands and
their arguments. The PowerShell module is one cmdlet per noun, and what it
does to the noun is a parameter or a parameter set — a new act on a known
noun is a parameter, and only a new noun earns a cmdlet. Every parameter is
named in every documented command. Every cmdlet that exists today stays as
named; the rule governs what is added, and a consolidation is the owner's
call. The estate module (`Xmip`) is held to the same rule.

## Amendment, 2026-09-19: a change reaches every surface, or says which it did not

The owner, after a day in which three separate things were published and
reached one surface each: *with all you do, keep API, CLI, PowerShell & GUI
up to date.*

The four are one model (ADR-0052) so that an operator sees the same estate
whichever one they open. A change that reaches only the surface its author
happened to be working in does not leave the others empty — it leaves them
**wrong**, and confidently so, which is worse. Each of the day's three was
found by the owner opening the surface nobody had updated.

- **Every change asks the question four times.** When something is newly
  published, recorded or named, what should the ABI and `Xmip.Surface`
  expose, the CLI print, the PowerShell module return as an object, and the
  GUI show? A change is not finished until each has its answer.
- **A surface left behind is named in the landing message.** Not omitted,
  not deferred silently, and never *"left for the owner to ask for"* — that
  phrase was written the same day about node capabilities reaching the
  snapshot and not the GUI, and it is the failure this amendment exists to
  stop. The operator should not have to ask for the view of a thing the
  estate already knows.
- **The order is the model first.** `Xmip.Surface` reads it once; the three
  faces render it. A surface that parses a published file itself is the
  drift ADR-0052 was written to end.
- **What a surface shows nothing about, it says nothing about.** Silence is
  reserved for what is genuinely absent; a value the estate holds and a
  surface does not show is a defect, not a design.

Applies to everything from this day forward, and to the debt named above,
which is now owed rather than optional.

## Amendment, 2026-09-19: every object an operator sees is typed and has a table view

The owner, looking at his console: *"Now revise the output from Xmip, it does
not look well."*

He was right, and the cause was measurable rather than aesthetic. The module
exported twenty-seven commands and `Xmip/Xmip.Format.ps1xml` declared a view
for four types. PowerShell renders an object of more than four properties and
no view as a vertical list, one property per line with a blank line between
objects, so `Get-XmipStatus` printed five lines *per changed file* — hundreds
of lines on a dirty estate where a table of six rows says the same thing. Most
of those objects could not be given a view at all, because they carried no
`PSTypeName` for a view to select on.

**The rule: every object an operator sees is typed `Xmip.<Noun>` where it is
built, and every such type has a table view that fits a 120-column console.**
A type name is not decoration — it is the only handle formatting, parameter
validation (`[PSTypeName('Xmip.TestStatus')]`) and a future `Xmip.Surface`
have on the shape: the shape is also *named*.

Typed and given a view on this day, all in the estate module:

| Type | Cmdlet |
| --- | --- |
| `Xmip.Status` | `Get-XmipStatus` |
| `Xmip.StatusSummary` | `Get-XmipStatus -Short` |
| `Xmip.Change` | `Publish-XmipChange` |
| `Xmip.DecisionRecord` | `Get-XmipDecisionRecord` |
| `Xmip.EstateRepository` | `Get-XmipEstateRepository` |
| `Xmip.History` | `Get-XmipHistory` |
| `Xmip.Prerequisite` | `Install-XmipPrerequisite -PassThru` |

Given a view, having already been typed: `Xmip.Process` (`Get-XmipProcess`)
and `Xmip.TestSuite` (the suites `Start-XmipTest -Suite` takes). The four that
had views — `Xmip.TestStatus`, `Xmip.TestNode`, `Xmip.TestResult`, `Xmip.Web`
— keep their shape; `Xmip.TestStatus` was 134 columns wide and wrapped its own
header, and it and `Xmip.Web` now fit.

Three conventions the views follow, so that a reader meets one style:

- **A long free-text field or a path is the last column**, where truncation
  costs least, and a full path is shortened to its file name. A full path in a
  table is almost always wrong; `Format-List` still holds it whole.
- **A time in a table is `MM-dd HH:mm`.** The year is this year and the
  seconds are not what the eye is looking for. `Xmip.History` is the exception
  and keeps `yyyy-MM-dd HH:mm:ss`, because there the instant *is* the
  measurement.
- **An empty, zero or null value is rendered as the word for it** — `none`,
  `open`, `absent`, `by hand`, `unsaid`, `Xmip runs it` — which the four
  original views already did. A blank cell is a question; a word is an answer.

Presentation only. No cmdlet's return changed: same objects, same properties,
same pipeline behavior, and `Format-List` still shows every property,
including the ones a table drops. Columns a table drops are named in the view
file, not hidden: `Leaf`, `Parent` and `Mounted` from `Xmip.EstateRepository`
(the first two are read off `Name`, the third is `Mount` being non-empty),
`Branch` from the per-file `Xmip.Status` (it repeats once per file and is kept
in the `-Short` summary), and `Prose`, `Concepts`, `Subject`, `Note`, `Order`
and `File` from `Xmip.DecisionRecord`.

The four surfaces of the amendment above are not all reached by this: it is
the PowerShell module's rendering alone. The CLI, the GUIs and the ABI publish
the same model and render it their own way, and nothing here changes what they
are given.

## Amendment, 2026-09-22: xmip-core-webapi is deleted

The GitHub repository this record retired on 2026-08-26 is deleted, on the
owner's word: *xmip-core-webapi can be deleted.* Nothing is released, and
`xmip-core-logic-http-api` over `xmip-core-transport-http` is the web API. The
reason it went is kept here.

## Amendment, 2026-10-12: MCP comes in through the command line

The Model Context Protocol server is a mode of the command line,
`xmip mcp`, not a fifth surface of its own: the fifth way into the
operator boundary, through what every surface shares (clause 13), read only, its
tools the command line's read commands and its resources the scopes, and
remote over SSH as clause 6 says (ADR-0071).

## Amendment, 2026-10-12: the command line is Rust; across languages the ABI, Rust to Rust the traits

**Amends clause 2 where it makes the executable .NET.** The owner,
2026-10-12: *I'm questioning my decisions, regarding the
CLI, the CLI has to be usable without .NET. If you are on an MCU or any kind
of edge device, .NET might not be the way to go. So ABI is fine, CLI should
be Rust relying on ABI, PowerShell should also rely on ABI* — asked whether
the GUI stays .NET over the ABI: *Go ahead* — and, the same day, the rule
behind it: *I like .NET, but on MCU, Edge devices it is to heavy. A clean C
by Rust CLI is the way. So the CLI goes, Rust, ABI. Where PowerShell is it
will go through the ABI. Everything will go through the ABI unless it is
Rust2Rust, then it is Traits.*

```text
xmip-core-abi          Rust         the C ABI: the door for every other language
xmip-core-cli          Rust         xmip, on the runtime's traits
xmip-core-powershell   PowerShell   on .NET, through the C ABI (Xmip.Abi)
xmip-core-gui          .NET 11      desktop and web, through the C ABI (Xmip.Abi)
```

- **Across a language boundary, the C ABI; Rust to Rust, traits** (ADR-0068,
  every dependency is a trait handed in). The command line is Rust calling
  Rust, so it uses the runtime's traits and loads no native library; that is
  also what lets it build small and statically for an edge device. The .NET
  surfaces, and any other language, call the same code through
  `xmip_operate.h`. None goes through another surface.
- **What the surfaces share is implemented once, in Rust.** A rule the
  command line and the .NET surfaces both apply — which surface an
  invocation reads, what a scope argument selects, the words for a mood, a
  figure, a refusal — lives in the crate that owns it; the command line
  calls it as a trait, the .NET surfaces through its export, as ADR-0052's
  amendment of 2026-09-24 began (*the surfaces call the runtime's exports*).
  `Xmip.Surface` keeps only what is .NET's own.
- **`xmip mcp` moves with it** (ADR-0071): MCP is a mode of the Rust
  command line.
- **Built** on 2026-11-17 (amendment of that date): the .NET executable is
  deleted with every use.

## Amendment, 2026-10-12: a surface reaches another node over gRPC, SignalR only to a GUI

**Amends clause 6.** The owner, 2026-10-12, finding the remote surfaces
still on SignalR: *I thought we dropped SignalR for everything but GUI/Web* —
and, told they were not yet: *Go do it then, I'm not a fan of waiting.* He
had ruled it on 2026-10-05 (ADR-0052, amendment of that date): *Events is
the way to go, even between processes using gRPC over net pipe, even
between machines using gRPC over TCP*, and *SignalR is between a server and
a client using a GUI.* That later ruling is the one built here.

- **Running a command on another machine stays shell remoting**: `ssh
  <host> xmip …` and PowerShell Remoting over WinRM or SSH, as clause 6
  says. Xmip adds no remote command protocol.
- **A surface that reads or follows another node does so over gRPC on TCP
  to the node's operate listener** (ADR-0067), inside Xmip's mutual TLS
  (ADR-0063): the node's publication read, a follower told when it advances,
  and the acts the surfaces have, each admitted by the role the node grants
  the identity its client certificate proves and audited, taken or refused
  (ADR-0009). Both ends are the runtime's, once (`xmip-core-runtime`'s
  `plane`); the surface's end is exported through `xmip_operate.h` section
  17, so the command line, the PowerShell module and the GUIs follow a node
  the same way (ADR-0027). The recovery loop of ADR-0052's note of 2026-10-05
  moved down with it.
- **gRPC on Xmip's own stack**: the estate's HTTP/2 (`net::http2`), its TLS
  (`xmip-core-library-tls`) and its gRPC framing (`net::grpc`, which the gRPC
  logic technology now frames with too); no gRPC crate and no async runtime.
  The messages are JSON (`application/grpc+json`), the wire's form in the
  estate; the publication they carry is the TOML its file holds, read by
  the one reader (section 8).
- **SignalR only between the web host and a GUI client**: the browser's own
  circuit of server-side Blazor. The surface hub the web host served remote
  surfaces (`SurfaceHub`, `SurfaceRelay`) and the SignalR client in
  `Xmip.Surface` are deleted with every use.
- **`--remote` and `-Remote` keep their names** and take the node's operate
  address, `host:port`; a host's document names it as `Address` with
  `Surface = "remote"`. A node serves its operate listener from its
  configuration's `[operate]` (`listen`, `certificate`, `key`, `anchors`,
  `role`).
- **Measured** on the owner's Windows machine, debug builds, loopback: from
  a node posting its next publication to a follower told, a median of about
  0.3 to 0.6 ms in the runtime (`tests/plane`), and about 1.7 ms to a .NET
  watch, which reads and parses the publication before it tells.

Provenance: the owner's rulings, quoted; the plane's shape — gRPC on the
estate's own HTTP/2, JSON messages, the follow as a held wait, the gate
moved into Rust, `[operate]` and its keys — is the assistant's, for the
owner to overrule.

## Amendment, 2026-10-13: the four surfaces stay, each for its purpose

Asked whether the desktop should go and the web GUI be the one GUI, the
owner, 2026-10-13: *We are keeping CLI, PowerShell, Desktop via MAUI, Web
via Blazor. All (G)UI Tools has there purpose.*

- **The four surfaces stay**: `xmip`, the PowerShell module, the MAUI
  desktop and the Blazor web, each for its purpose, on Windows, macOS and
  Linux alike (amendment 2026-10-19).
- **The desktop's configuration logic is placed beneath it.** The cluster's
  file opened, compared, locked and written whole, its slices delivered to
  each node, and Validate, Save and Plan with their audit
  (`ClusterConfiguration`, `SliceDelivery`, `NodeDelivery`, `ClusterSave`,
  `RuntimeCommands`) moved from `Xmip.Operations` to `Xmip.Surface`, and
  their tests to `Xmip.Surface.Test`, so they are proved without MAUI; the
  desktop keeps its pages. The web GUI does not gain the editor.
- `README.md`, the gui README and `doc/planning/compatibility.md` say where
  the desktop runs.
- **A target gets its tools by what its OS offers, not by who makes it.**
  The owner, the same day: *runtime is going to all specified targets,
  Operations is going to various targets depending if their OS has only UI
  or GUI, regardless of OS maker.* The runtime is designed for every target
  `doc/planning/compatibility.md` names. An operating system with a text
  interface only gets the command line; one with a graphical interface gets
  the command line and the GUIs too. Xmip is the cross-platform — the X —
  Messaging & Integration Platform; no surface is chosen by a vendor's name.
  Which targets are built at a given time is a choice of the moment, not
  this record's.

## Amendment, 2026-10-13: every .NET surface operates a node over gRPC, here and elsewhere

**Amends the amendment of 2026-10-12 (*across languages the ABI*) where a
.NET surface operated a node through the C ABI, and its amendment *a surface
reaches another node over gRPC*, which said it for another machine only.**
The lead proposed that a .NET surface operate a node on its own machine the
way it operates one on another; the owner, 2026-10-13, agreeing: *Fix it and
disagree more often, just tell me first.*

- **Operating a node goes over gRPC for every .NET surface, local and remote
  alike**: its health, figures and scopes, its Journeys, Dead Messages and
  Subscriptions, the acts on them and the follow. On the node's own machine
  the surface reaches the node's operate listener at its **local endpoint** —
  a named pipe on Windows, a Unix domain socket elsewhere, as ADR-0052's
  amendment of 2026-10-05 put it, *gRPC over net pipe* — and from another
  machine at its operate address, inside Xmip's mutual TLS, as before.
  `LocalOperator` and `RemoteOperator` in `Xmip.Surface` are the two faces
  of one `ListenerOperator` over the runtime's client (`xmip_operate.h`
  section 17: `xmip_remote_open_local_v1`, `xmip_operate_serve_local_v2`);
  `NativeOperator`, which loaded the runtime into the surface's own process
  and so operated only the nodes that process ran, is deleted with every
  use, and `Surface = "native"` with it: a host's document says
  `Surface = "local"` and `Local = <endpoint>`, a line `--local` or `-Local`.
  `-Library` names the library a surface calls the runtime through and
  chooses no surface; a line and a document naming no node say
  so (`LocalOperator.Unnamed`).
- **The C ABI stays only for what has no node behind it**: validating,
  editing and slicing configuration, the language server's design exports,
  module probing, the audit file read, and Modules (`xmip_module.h`).
  `ConfigurationRuntime` holds Validate and Plan, which `RuntimeCommands`
  asks. The command line in Rust is not touched by this amendment; it moves
  to the runtime's traits on its own (amendment 2026-10-12).
- **The node's side**: `[operate] local` names the endpoint; `listen`,
  `certificate`, `key` and `anchors` the network listener, which now may be
  left out, and either may stand alone (`plane::Listener::local`,
  `plane::local`). Plain HTTP/2 inside the machine is the one exception
  ADR-0063 clause 1 allows, said where it is made: an `operate.local` record
  in the node's audit. The operating system is the gate: on Windows the
  pipe's security descriptor admits its owner — the node's account —
  `SYSTEM`, the machine's administrators and each account or group
  `[operate] admit` names, and no caller from another machine; on Unix the
  socket file is `0600`, or `0660` of `[operate] group` where `admit` names
  someone (amendment 2026-10-21). Who acts is the user the
  operating system says the connecting process runs as — `DOMAIN\user` on
  Windows, the user name elsewhere — never a name the caller gives, and its
  role is the one `[operate] observers`, `operators` or `developers` lists
  that account with, none where none does (ADR-0009, amendment
  2026-11-07). `xmip-service` declares where it is operated
  (ADR-0053).
- **Told first, read after.** A `ListenerOperator` tells every watch when the
  node's publication advances and reads it by the next question; until this
  date it read and parsed the whole publication before it told.
- **Measured** on the owner's Windows machine, debug builds: from a node
  posting its next publication to a follower told on the local endpoint, a
  median of about 0.22 ms in the runtime (`tests/plane/local.rs`) and about
  0.3 ms into a .NET watch (`LocalOperatorTest`, held under a millisecond);
  over loopback TCP with mutual TLS into .NET about 0.55 to 0.6 ms, from the
  1.7 ms the amendment of 2026-10-12 recorded.

The owner's questions this left — whether every node serves a local
endpoint, by what name, and whom it admits — are answered in the amendment
*the owner's answers* below and the amendment of 2026-10-21.

Provenance: the owner's agreement, quoted; the endpoint's shape — a named
pipe with its security descriptor, a `0600` socket, the caller the operating
system proves, `[operate] local`, `Surface = "local"` — is the assistant's,
for the owner to overrule.

## Amendment, 2026-10-13: the owner's answers — the local endpoint always, a bounded call, acts through Xmip Storage

**Amends the amendment of the same date, *every .NET surface operates a
node over gRPC*, where it left the owner's questions open.** Decided by the
owner, 2026-10-13, question by question.

- **The local endpoint always starts.** *The local endpoint always starts,
  named `xmip-<node>` unless the configuration names it.* A node serves it
  whether or not its configuration has an `[operate]`, named as its Xmip
  Service is (ADR-0053), and `[operate] local` names another. `[operate]`
  keeps its keys: *`[operate]` keys kept (`listen`, `certificate`, `key`,
  `anchors`, `role`, `local`)*. Built: `Running::operate`,
  `Running::local_endpoint`; the starter configuration `xmip-service
  --install` writes names no endpoint.
- **Where it is.** On Windows the folder is the pipe namespace,
  `\.\pipe\`; on Linux and macOS each node's socket is in a folder of its
  own beneath `/run/xmip` and `/var/run/xmip`, `<folder>/<name>/<name>.sock`,
  made by systemd and launchd for the node's account (amendment
  2026-11-15). `plane::local::place` is the one rule the node binds by and
  every surface connects by, and it refuses a name that would leave the
  folder.
- **Who may open it.** *The local pipe stays the service account's and
  Administrators'*, and each account or group `[operate] admit` names
  beside them (amendment 2026-10-21).
- **A local call waits at most a set time.** *A local call waits at most a
  set time — `[tuning]`, default 2 s — then says the node did not answer and
  shows it so; the tool recovers on its own.* Built: `[tuning]
  local_timeout`, two seconds where it says nothing
  (`plane::remote::LOCAL_TIMEOUT`); the node declares it beside its
  endpoint in its process declaration (ADR-0053, `local_timeout_ms`), and a
  surface opened with no wait of its own takes it from there —
  `Remote::local`, `xmip_remote_open_local_v1`'s `within_ms`,
  `LocalOperator`'s `within`. A socket keeps the time itself; a named pipe
  has none, so a thread per surface cancels the call's read when its time
  passes (`plane::deadline`). The surface says *the node did not answer
  within 2 s*, shows the node unreachable, and the follow's recovery loop
  (ADR-0052, note of 2026-10-05) hears it again. That the node declares its
  wait, and the surface reads it there, is the assistant's, for the owner
  to overrule.
- **Receive Locations, Send Ports and Send Locations start only when the
  configuration says `true`.** *Nothing or `false` means not started, shown
  on every surface as "not started: the configuration does not say true";
  the designer writes `true` when it creates one.* The key is each one's
  `start`, which was required until this date.
- **Acts go to Xmip Storage.** *Nodes are consumable: pause, resume, retry,
  dismiss and replay are written to Storage with who and when, and every
  node honors them; reading live state from a node over gRPC stays. Order
  files are deleted with every use; snapshot files are for tests only.
  Built once Storage is assembled in the service (open problem 33).* The
  failed Journeys and a scope's pause go the same way, and the per-node act
  exports go with the order files (the owner's questions 5 and 6, folded
  into this one). Built 2026-11-13 (amendment of that date). ADR-0052's
  note of this date says it for the surfaces' shared model.

Provenance: the owner's decisions, quoted from his answers of 2026-10-13;
the key names `local_timeout` and `start`, the declared wait and the
deadline thread are the assistant's, for the owner to overrule.

## Amendment, 2026-10-14: the desktop host on the phone, and an MCP server to talk to Xmip

**Provenance.** The owner, 2026-10-14: *we need a phone app. The operator
wants to know what is going on. Extend it on .NET Blazor.* Offered three
forms — the MAUI host on phone targets, the web GUI made phone-shaped, a
separate phone host — he chose the MAUI host on phone targets, and, for
what the operator sees first, cluster health. Of MCP: *I know, that requires
internet, so it is not the first choice, but it has to be an opportunity as
MCP*; *MCP does not relate to apps on a phone*; *As a developer or operator
I can ask the MCP server, What do you got*; *What the MCP server responds is
my way to talk to Xmip*; corrected, *No, it gives me answers on how to talk
to Xmip*; and, told what the Model Context Protocol offers — prompts,
resources, tools, and `server/discover` with the three lists for *What do
you got* — *Great, so that is what the Xmip MCP Server has to do, the
implementation is one of, general, the questions, request being asked is
per installation.* Of how a phone reaches the nodes away from the site:
*VPN, would be nice, not only for the phone apps*; asked whether Xmip
provides it or relies on one out of the box, *Depends if it is hard or shall
we use out of the box*; told that the hard part is each OS's virtual network
interface and that WireGuard ships for every target, *So let's get it out of
the box. Now we have Phone apps and VS Code extensions and VPN, we depend on
external parties. Let's keep that to a minimum.*

- **The phone is the MAUI desktop surface on more targets**, not a fifth
  surface: `Xmip.Operations` gains Android and iOS beside Windows, the
  components stay `Xmip.Gui`'s, and on a phone it follows nodes remotely
  over their operate listener (amendment 2026-10-12), inside Xmip's mutual
  TLS. Its first view is cluster health: every node and every Receive
  Location, Xmip Process and Send Location by its health, with the reason,
  a tap drilling down. Offered the web GUI over the VPN instead, to depend
  on fewer parties, the owner kept it: *Native GUI for the phones, fueled by
  Blazor if possible.* *And an iPhone target, not only Android.* With no
  Mac, the iOS target is written but neither built nor tested until one is
  at hand: *I do not have a Mac so that has to be pseudo, virtual ... Test
  will be done later.* Built for Android the same day, not yet run on a
  phone: `Xmip.Operations` targets `net11.0-android` everywhere,
  `net11.0-windows10.0.19041.0` on Windows and `net11.0-ios` only on
  macOS, so the iOS target is built by hand on macOS alone, for the
  simulator: the runtime's remote build by `Build-XmipService -Remote iOS`,
  then the host; not signed, not run. What
  configures a cluster — the Configure page and its editing components (both
  gone since ADR-0064's amendment of 2026-12-16) and
  the desktop's start (`MauiProgram.Desktop.cs`) — is compiled for Windows
  alone; the phone's start (`MauiProgram.Phone.cs`) takes `Surface =
  "remote"` and nothing else, reads the document shipped inside the app,
  resolves its certificate files and audit directory under the app's data,
  and holds the Observer role, which is not configurable there. The
  stylesheet's narrow-screen block lays the same pages out in one column.
  Its first page is the web's: asked whether it should list every Location
  instead, the owner, 2026-10-15: *Same as the web version.* One page,
  `Xmip.Gui`'s `Cluster.razor`, for both.
- **An MCP server gives answers on how to talk to Xmip.** A developer or
  operator asks it what it has — *What do you got* — and it answers how to
  talk to Xmip, through what the protocol offers: prompts, resources and
  tools, discovered and listed. The implementation is one, general; the
  questions and requests it is asked are per installation. It is not about
  the phone, and it is not the first choice, because it needs the
  internet; it has to be there as an opportunity. Decided, not built; its
  form is to be designed.
- **A VPN out of the box, not only for the phone apps.** Xmip builds no VPN
  of its own. It names no supplier: the owner, *I'm not sure about
  pinpointing a supplier like WireGuard, it should be by protocol or
  multiple suppliers of VPN.* Which protocols are to be decided.
- **Dependence on external parties is kept to a minimum.** The phone apps
  (Android, Apple), the VS Code extension and the VPN each depend on
  another party; the owner named them and asked that such dependence stay
  as small as it can.

Provenance: the owner's decisions, quoted; the wording of the forms he
chose between is the assistant's.

## Amendment, 2026-10-19: .NET MAUI is cross-platform

**Withdraws the 2026-10-13 correction of clause 12; clause 12 stands.** The
owner, 2026-10-19: *.NET MAUI is cross platform, so correct the decisions.*
That correction named only Microsoft's unsupported GTK4 backend, maui-labs,
for Linux, and missed Avalonia's backend for .NET MAUI, which adds Linux and
WebAssembly on .NET 11, the estate's .NET (Preview 1, 2026-03-16,
<https://avaloniaui.net/blog/maui-avalonia-preview-1>).

- **The desktop runs on Windows, macOS and Linux**, as clause 12 says:
  Microsoft's targets are Windows, macOS, Android and iOS, and Linux comes
  through Avalonia's backend, a preview today.
- Which targets are built at a given time remains a choice of the moment
  (the 2026-10-13 amendment's last point).
- `README.md`, the gui README and `doc/planning/compatibility.md` say so.

Provenance: the owner's decision, quoted; the wording is the assistant's.

## Amendment, 2026-10-21: local callers are proven by the operating system

**Amends the amendment of 2026-10-13, *every .NET surface operates a node
over gRPC*, where the local endpoint's gate was fixed, and its answers of
the same date.** Decided by the owner, 2026-10-19 (open problem 35): *local
callers are proven by the operating system*, through a named pipe on
Windows or a Unix socket's peer account elsewhere, and *tcp loopback is no
longer trusted by itself* (ADR-0009, amendment 2026-10-21).

- **Every local surface reaches a node at its local endpoint**: `xmip`
  (`--local`), the PowerShell module (`-Local`) and both GUIs (`Surface =
  "local"`), each through the runtime's one connecting end
  (`plane::local::connect`, `xmip_remote_open_local_v1`). The VS Code
  extension's language server reaches no node: it validates and designs
  through the ABI alone. The operate listener's network address asks every
  caller for its certificate, from loopback as from anywhere.
- **Windows.** Every surface opens the pipe lent for identification alone
  (`SECURITY_SQOS_PRESENT | SECURITY_IDENTIFICATION`,
  `net::pipe::connect`, amendment *the named pipe is placed once*, below),
  asking to read and write its data and
  nothing more, so a node — or whatever made a pipe of that name first —
  reads who the caller is and can never act as it. The node reads the
  account from the client's token (`ImpersonateNamedPipeClient`, the
  token's user, `LookupAccountSidW`), held by a test to the
  identification level. The security descriptor admits the node's account,
  `SYSTEM` and the machine's administrators fully, and each account or
  group `[operate] admit` names to read and write the pipe and never make an
  instance of it (`FILE_GENERIC_READ | FILE_WRITE_DATA`), so no admitted
  caller can stand in for the node; a name Windows does not know is refused
  as the node starts. Remote callers are rejected, as before.
- **Unix.** The kernel names the peer (`SO_PEERCRED` on Linux,
  `getpeereid` elsewhere) and the node admits its own account, the
  superuser and each user or group `admit` names, a member of a named group
  by the system's group list, and refuses anyone else in words. The socket
  is `0600` where `admit` names nobody, so the file system refuses everyone
  else first, and `0660` where it names some, belonging to `[operate]
  group` — the node's own group where it is left out — so the file system
  lets only that group's members connect, and the kernel's word against the
  admitted is the second gate (decided by the owner, 2026-10-21, below).
  The folder — `/run/xmip`, `/var/run/xmip` — must be the node's account's
  or the superuser's and writable by nobody else, or a stranger could put a
  socket where a surface looks; a node refuses to make its endpoint in any
  other (`plane::local::unix::guarded`).
- **What authorization judges** is that account: who acts, audited, and
  admitted by the role `[operate] observers`, `operators` or `developers`
  lists it with (ADR-0009, amendment 2026-11-07).
- **Measured** on the owner's Windows machine, debug build: a surface's
  connection from nothing to its first answer — the pipe opened, the
  account read, HTTP/2 agreed and one call answered — about 0.28 to
  0.45 ms the fastest of five and 0.30 to 0.49 ms the median over four
  runs, the process's processor time 0.48 to 0.74 ms (`tests/plane/local.rs`,
  held under the millisecond, wall and processor alike); on Linux, the
  AlmaLinux 10 guest under WSL, 0.70 to 0.82 ms the fastest of five and
  0.78 to 0.97 ms the median over three runs.
  Four costs were found and taken out on the way, each measured:
  - Windows took about 0.35 ms to name an account's identifier, so a name
    is kept by the identifier the token proved for the process's life; an
    account renamed meanwhile keeps its old name until the node restarts.
  - Every surface on a pipe started a thread of its own to keep its calls'
    deadline (amendment *the owner's answers*, above); one thread now keeps
    every surface's in the process, woken only where a call's deadline
    falls before its next look (`plane::deadline`).
  - A connection's thread is kept for the next connection, at most eight
    waiting (`plane::workers`): starting and ending one cost about a fifth
    of a millisecond.
  - HTTP/2 is generic over its connection, so the runtime's own tests
    compiled it unoptimized: a call took about 0.4 ms of the caller's
    processor time there and 0.13 ms as it ships. Both ends of the plane
    ride a boxed connection and ask the code `net` compiled
    (`net::http2::BoxedClient`, `BoxedServer`), and a call takes about
    0.2 ms.
    A surface that states no wait of its own first lists the node
    declarations to learn the node's (`deadline::declared`), which took 0.4
    to 0.6 ms of processor time on this machine's temporary folder alone;
    that is not taken out, and is the owner's to weigh.

**Drafted, for the owner:** the key's name and reach, `[operate] admit`, a
list of accounts and groups beside the node's account and the machine's
administrators, empty where it is left out — so the owner's *the local
pipe stays the service account's and Administrators'* holds until a site
names someone.

**Decided by the owner, 2026-10-21:** *Unix socket 0660 with a group, not
0666* — when `admit` names anyone, the socket belongs to a group and is
`0660`, and the node's peer check stays as the second gate; and an
account's name is kept until the node restarts, as drafted above. Built
the same day: the group is `[operate] group`, the node's own group — the
group the node's service account runs under — where it is left out; the
socket is given it as it is made (`plane::local::unix::Acceptor::bind`), a
group the system does not know, or one the node's account may not give
it, refused in words as the node starts; an admitted account outside the
group is refused by the file system. Windows admits by the pipe's security
descriptor and reads no `group`. Proved in the AlmaLinux 10 guest
(`a_socket_others_are_admitted_to_is_0660_of_its_group_and_0600_otherwise`),
where every plane test passed, the deadline test with `/run/xmip` made.

**Repaired the same day: a surface connected once, not twice.** Beside the
runtime's other test programs `a_caller_lends_its_account_for_identification_alone`
read nothing from a caller in some 35 runs of a hundred, and the local
connection's test went over its millisecond (1.24 to 1.6 ms of processor
time). Traced: the pipe library's stream, made from a handle, opens it
again (`ReOpenFile`) and closes the original, which on a pipe is a second
connection and the first one's end, so every surface connected twice and,
on a loaded machine, the node held the connection the surface had let go
while the surface waited on the other; and its accept waited for a client
by `ConnectNamedPipe` with no `OVERLAPPED` on an overlapped instance, which
Windows documents may say *connected* early. The runtime now makes each
instance, waits for its client and reads and writes it itself
(`ffi::pipe`, `ffi::pipe_io`), the security descriptor read once for every
instance, and the `interprocess` dependency is deleted. And a connection a
surface went away from is let go with nothing more said, where the node
answered its `GOAWAY` with its own and read on until it closed, a quarter
of a millisecond of processor time a connection (`plane::served::calls`).
After: the lent test failed none of 150 runs beside the library tests; a
connection from nothing to its first answer took 0.59 to 0.66 ms of the
process's processor time the fastest of five, from 0.77 to 0.87, and the
plane tests passed four runs in four beside the library and the Ledger
tests.

Provenance: the owner's decisions of 2026-10-19 and 2026-10-21, quoted; the
key, the access an admitted caller gets, the folder rule, and the group's
key and its default are the assistant's, for the owner to overrule.

## Amendment, 2026-10-21: the named pipe is placed once

**Amends the amendment above, *local callers are proven by the operating
system*, where the runtime made its pipe itself.** Agreed by the owner,
2026-10-21: the named pipe transport moves off the `interprocess` crate onto
Xmip's own pipe code, placed once.

- **One pipe, in `net`.** The runtime's pipe code moved down to
  `xmip-core-library-net` (`net::pipe`), the lowest layer both the runtime
  and the named pipe transport reach, beside `net::pipe::path_of`, which
  already said where a pipe is: `Listener::bind`, `Listener::accept`,
  `connect`, `Stream` and `Cancel`, the same on Windows and Unix. On
  Windows the system's calls — the security descriptor read from SDDL once
  for every instance, the instance made, its client waited for with an
  `OVERLAPPED` of its own, the overlapped reads and writes, the client
  opened lent for identification alone, the account read from its token
  and the identifier of an account admitted — are `net`'s folder of calls
  to Windows, `src/system/pipe/` since 2026-11-14 (ADR-0050, amendments
  2026-10-21 and 2026-11-14). The runtime's
  `ffi::pipe`, `ffi::pipe_io` and `ffi::system` are deleted; its local
  endpoint on Windows calls `net::pipe` (`plane::local::windows`), and its
  Unix domain socket is unchanged.
- **The transport on both systems.** On Windows the transport's pipe is
  made with the same descriptor, admitting nobody beyond its owner, the
  system and the administrators, and a Receive Location's wait for a
  writer is the system's event within its timeout, where it napped a
  quarter of a millisecond between tries. On Unix it is a FIFO, its
  owner's alone, made by `mkfifo` through `nix`; an open within a time is
  released at its deadline by the other end, as before. The writer's
  process id travels as it did (`named-pipe.client-process-id`).
- **One client is one connection, and an accept returns only with a
  client.** An instance is never disconnected to be used again and the
  next is made before a connected one is handed out; a timed-out wait is
  cancelled and the instance listens on. Held by `net`'s tests
  (`one_client_is_exactly_one_connection`,
  `an_accept_never_returns_without_a_client`) and the transport's
  (`one_writer_is_one_stream_and_no_second`). A writer that wrote nothing
  and closed before its reader waited is now a Stream of nothing; a
  Windows pipe dropped it until today, and the transport's loopback refused
  an empty Stream there.
- **`interprocess` is deleted** from every manifest in the estate. Its
  defects were reported upstream (#100, #101).

Proved on Windows and in the AlmaLinux 10 guest: `net`'s pipe tests, the
transport's tests, and the runtime's plane tests.

Provenance: the move is the owner's, agreed 2026-10-21; the place, `net`,
was his preference; the API and the folder are the assistant's, for the
owner to overrule.

## Amendment, 2026-10-22: the command is `xmip`

The owner, 2026-10-22: *Xmip CLI should be named just xmip, no need for the
'-cli' part of the name.* ADR-0053 named it `xmip-cli` on 2026-09-18,
by his word that day — *xmip-cli, not xmip: every System Process Xmip owns
matches xmip-\** — and he approved widening that rule rather than keeping
the name: every System Process Xmip owns is `xmip` or `xmip-<what>`
(ADR-0053, amendment 2026-10-22). An operator types `xmip health <scope>`,
`xmip certificate …`, `xmip mcp`; the repository and crate stay
`xmip-core-cli`. Nothing else about the command line changes.

## Amendment, 2026-10-22: the extension's shell is TypeScript, built without Node.js, and nothing it needs is fetched at run time

**But not JavaScript.** The owner, 2026-10-22, of his words of 2026-09-10,
*keep TypeScript and JavaScript only to the VS Code extension*: *But not
JavaScript.* The extension's shell is TypeScript, and the estate holds no
hand-written JavaScript. What runs as JavaScript is the compiler's
output in `out/`, never tracked. `test/JavaScript.Test.ps1` fails on any
tracked `.js`, `.mjs` or `.cjs` file in the root or any submodule.

**Offline.** The owner, 2026-10-22: *We can't be dependent on resources
online, check that out!* Checked: the designer's webview allows nothing but
its own resources (`default-src 'none'`, its stylesheet and nonce-bound
modules from the extension's own folder), the extension contributes no JSON
or TOML schema and no schema-store association, reports no telemetry and
fetches nothing; `xmip-lsp` opens no connection, only the runtime's library
it is named. Everything it runs is in the extension's package.

**The runtime's library stays named**, `xmip.runtime.library` required
(the owner, 2026-10-22; ADR-0064, amendment of this date).

**Built without Node.js.** The owner, 2026-10-22, on the extension's build:
*Do it*; Node.js is never installed on his machine. So:

- **The compiler is TypeScript 7's native one**, the Go port, stable since
  2026-07-08, released as a program of its own for each platform outside
  npm (<https://github.com/microsoft/typescript-go/releases/tag/typescript/v7.0.2>,
  checked 2026-10-22). `prerequisite.toml`'s `[archive.typescript]` names
  each platform's asset and its SHA-256, and `Install-XmipPrerequisite
  -Install -IncludeOptional` fetches, verifies and unpacks it under
  `.local-work/tool` (`Install-XmipArchive.ps1`), no package manager and no
  Node. The Node.js prerequisite is deleted.
- **The VSIX is zipped by Xmip's own PowerShell**: `Build-XmipService
  -Extension VsCode` restores the packages the shell compiles against and
  runs with — the language client and its dependencies, the type
  declarations of VS Code and Node's API — from the extension's lock, each
  tarball refused unless it is the lock's integrity; compiles the shell and
  its webview with the native compiler; and writes `extension.vsixmanifest`,
  `[Content_Types].xml` and `extension/` into one zip
  (`Build-XmipExtension.ps1`). No vsce, no npm. The language client is the
  one JavaScript the package carries that is not the compiler's output: the
  extension host speaks the language server protocol through it.
- **Tests.** Every rule is the Rust server's and tested in Rust. The
  shell's tests run in its CI alone, where Node.js lives in a throwaway
  runner, and are reported there; the landing compiles the shell with the
  native compiler and says the rest SKIPPED, naming why. The tests are
  stubbed node tests, not `@vscode/test-electron`'s: moving them is the
  owner's to ask for, since they would download VS Code itself in the CI.
- **The shell is at its least**: it starts the server, registers what VS
  Code asks it to — the commands, the custom editor — asks the developer
  what the server sends it to ask, and carries the webview's messages; the
  webview draws. No rule is left in it to move.
- `test/JavaScript.Test.ps1` stays.

**Current as of 2026-10-22.** VS Code 1.143 is the latest release
(<https://code.visualstudio.com/updates>, updated 2026-10-19); the owner
runs 1.141.2, and `engines` stays `^1.140.0`, the newest `@types/vscode`
(1.140.0). `vscode-languageclient` 10.1.2 is the latest and asks VS Code
`^1.91.0`. TypeScript 7.0.2 is released, and the shell and its webview
compile with it (amendment 2026-11-03).

## Amendment, 2026-10-22: the phone app is one act of the build

The owner, 2026-10-22: *I'm so eager to try it out, I want to see the
monitoring, how it works. Deploying to VMs, checking it out on a phone.*
`Xmip.Operations` built for `net11.0-android` since 2026-10-14, but nothing
made the file a person puts on a phone.

- **One act, on the existing build command** (the amendment of 2026-09-15:
  as few cmdlets as possible): `Build-XmipService -Remote Android -Package
  apk -Address <host:port>` builds the runtime's two Android libraries as
  before, then publishes `Xmip.Operations` for `net11.0-android`, Release,
  as one APK holding both, to
  `.local-work/package/<version>/xmip-operations-<version>-android.apk`
  (`Xmip/New-XmipApk.ps1`). `-Address` is the node the app follows: the
  shipped `Resources/Raw/gui.toml` with that `Address` written in is
  the document the APK carries (`XmipPhoneDocument`), so nobody edits the
  shipped one; left out, the shipped one goes as it is. `-Package apk` is
  refused for a site and without Android, and `-Address` without an APK,
  in words.
- **Signed for side-loading, not for a store.** No signing key is named,
  so the build signs with the Android SDK's debug key, made once per user.
  `adb install -r <apk>`, or the file copied to the phone and opened, puts
  it on a phone whose owner allowed installing from that source.
- **What it needs is optional and said** (`prerequisite.toml`, checked
  2026-10-22): the maui-android workload of the SDK's band, the Android
  SDK at the API level the workload targets (37), the NDK's latest LTS
  (r30, 30.0.16248370), and Microsoft's OpenJDK 21, the JDK Microsoft tests
  .NET for Android with — Java, optional, and not the Java event binding's
  JDK 27. Nothing in it is JavaScript or needs Node.js.
- **What only a phone proves.** The Android keeper (the Android Keystore,
  StrongBox where the phone has one) is built and has never run: on this
  machine no emulator and no system image is installed, so nothing ran on
  an emulator either, and none was installed for it. A real phone proves
  that the key is made in the keeper and never leaves it, that the
  Certificate page's request is signed by it, that a handshake with a
  node's operate listener is signed by it, and that the app follows a node
  over the phone's network — over the VPN the amendment of 2026-10-14 asks
  for, away from the site.

Provenance: the owner's words above. `-Package apk`, the debug key and the
file's name are the assistant's drafting, for the owner to overrule.

## Amendment, 2026-10-29: a secret is set from the surfaces, and never read back

A Location's secret (ADR-0019, amendment 2026-10-29) is set through a node
at its operate listener — the plane's method `SetSecret`, admitted by role
and audited as every act, its value never in the audit — and listed by
`Secrets`, by name, kind, and when and by whom it was set. Across the C ABI
it is `xmip_operate.h` section 24, `xmip_secret_v1` and `xmip_secrets_v1`
over a handle of section 17; in `Xmip.Surface`, `IOperatorSurface.SetSecret`
and `Secrets`, gated by `GatedOperator`. PowerShell has one cmdlet for the
noun, `Set-XmipSecret`, `-Value` a secure string or `-Path` a file, and
`-List` to list (the amendment of 2026-09-15); the command line has one
command for the noun, `xmip secret`, `--set` its act, `--kind` the kind and
the value from `--file` or standard input, never the line itself. No
surface offers a secret's value back. Built in pieces, by the owner's order
of 2026-10-29: the core and PowerShell first, then the command line, then
the GUI's Secrets page and the VS Code extension's
completion of `secret`, each landing on its own.

## Amendment, 2026-10-30: the GUI's Secrets page

The third piece of the amendment of 2026-10-29, built: the GUI's **Secrets**
view, `/secrets`, on the bar between the Event subscriptions and the Audit,
in both hosts. It lists the secrets a node keeps through
`IOperatorSurface.Secrets` — name, kind, when set and by whom, never a
value — and sets or replaces one through `IOperatorSurface.SetSecret` behind
`GatedOperator`, its value typed into a password field or read from a
chosen file, let go before the act is raised and recorded nowhere; the
host's audit says `secret.set` with the name and the kind. A time is shown
where the person is, in the zone and culture of the machine the view is
drawn for, with its offset from UTC; records keep UTC. The listing and the
act are an Operator's and up, as the node's rule for `Secrets` and
`SetSecret` has it, so an Observer is shown neither
(`module/core/operation/gui/README.md`, *The Secrets view*).

Decided by the assistant while building, for the owner to overrule: the
view's place on the bar; one node at a time — the one the surface reaches,
or the one the address names — since a secret is a node's; the listing
asked as the view opens, moves and sets, not at each tick of the
publication; a file read as text, as `Set-XmipSecret -Path` and
`xmip secret --file` read it, a mebibyte at most. Not reached here: on the
web host the time is the server's zone and the invariant culture — the
browser's zone could only be said by a script, which the GUI does not
carry, and the GUI builds with invariant globalization
(`Directory.Build.props`).

The fourth piece, the VS Code extension, landed the same day. `secret` is a
key of every Receive and Send Location as `xmip-core-configure`'s reading of
a Location has it, so the editor suggests it, its hover and suggestion say
what it means, and the designer's inspector offers it and shows that meaning
beside the key: the words are the reader's own, `ConfiguredLocation::MEANINGS`,
carried in the keys and the offered keys (ADR-0064, amendment 2026-10-13),
never a list in the extension. A `secret` that is no secret's name — a key
or a certificate written in, a password holding a character no name may —
is refused by the runtime's validation, and a Location
now refuses every key it does not read, so a deleted one (`transport`, the
proof's old table) is said where it is written, on a node's own Location as
on a bound one. The extension reaches no node: `xmip-lsp` loads the
runtime's library and nothing else, so it does not complete a secret's
names from a node's listing, and none is built for it.

## Amendment, 2026-11-02: what pwsh loads is net11.0 too

PowerShell's floor is 7.7.0 (ADR-0021, amendment 2026-11-02), and pwsh 7.7
hosts .NET 11, so the PowerShell module and the binding it loads, `Xmip.Abi`
and `Xmip.Surface`, target net11.0 like every other project, and
`architecture.toml` names no hosted target. The module compiles against
`Microsoft.PowerShell.SDK` 7.7.0 (amendment 2026-11-12), PowerShell
7's own surface, in place of `PowerShellStandard.Library`, Windows PowerShell
5.1's, and takes only its compile assets: pwsh provides the rest. The
binding's configuration and Event Log packages follow .NET 11, the copies
pwsh 7.7 carries, and the test projects no longer roll a net10.0 build
forward onto .NET 11. The test projects are on xUnit v3, run by VSTest
through `xunit.runner.visualstudio` (`IsTestingPlatformApplication` false)
until the estate's `dotnet test` moves to Microsoft's testing platform.

## Amendment, 2026-11-03: the shell has no linter, and its packages are raised in CI

The owner, 2026-11-03: *Why would we want TypeScript, Node.js … I said no
JavaScript!!!* — and, once VS Code's reason stood beside it, *I get it, for
VS Code. Just keep it to a minimum and up to date. I do not endorse
JavaScript or Chromium.* The extension's shell stays only because VS Code's
extension host runs nothing but JavaScript and its designers are webviews;
it holds no rule, and it is kept to the minimum with every package at its
latest release.

ESLint, `@eslint/js` and `typescript-eslint` are deleted with
`eslint.config.ts` and the CI's lint step: the latest `typescript-eslint`,
8.72.1, accepts TypeScript below 6.1 alone, which held the shell below
TypeScript 7 (the owner: *Drop ESLint from shell, there are better ways*).
The compiler is the check: `strict`, `noUnusedLocals`,
`noUnusedParameters`, `noImplicitReturns`, `noImplicitOverride`,
`noFallthroughCasesInSwitch` and `noUncheckedIndexedAccess`, in the shell's
and the webview's `tsconfig.json`, both compiling clean with TypeScript
7.0.2.

The packages are raised where Node.js runs alone, the repository's CI: its
Verify workflow, run with `update`, writes the lock anew from every
package at its latest release, a major included, sets `engines.vscode` to
the `@types/vscode` it installed, compiles and tests, and hands back
`package.json` and `package-lock.json` as an artifact to land. It never
pushes; the workflow reads the repository only.

## Amendment, 2026-11-03: VS Code opens the Operations Web

The owner, 2026-11-03, asked whether VS Code has an operations view: *It
will need it. Developers needs to see what happens with their changes* —
and *We have operations Web, just incorporate that.* The extension's command
**Xmip: Open Operations** opens the Operations Web in VS Code's own browser
view at the address the `xmip.operations.url` setting names, required; no
page is drawn twice, and the shell holds no rule for finding the address.

## Amendment, 2026-11-05: the Rust command line's ten choices, as decided on 2026-10-12

The owner, 2026-10-12, on the choices the move of the command line to Rust
needed: *I'm not that tech savvy, you decide, I'll change later if needed.*
Decided then as recommended, and not recorded until now:

1. **Finding the runtime library:** none; the command line links the
   runtime, so nothing is found before it loads (amendment 2026-11-17).
2. **The command line's own configuration** is read before the runtime loads
   through `xmip-core-configure`, the one module that reads configuration
   (ADR-0031, amendment of this date).
3. **The rules it moves** go to `operate::surface`, what every operator
   surface calls, which calls observe's and the runtime's rules (amendment
   2026-11-17; ADR-0058, amendment 2026-11-16).
4. **Header facts**, such as status names and ABI versions, it takes from the
   `xmip-core-abi` crate directly: the contract, not the runtime.
5. **A probe's sentence:** the one operators see today, the C# command
   line's, wins, written once in Rust.
6. **Audit when no runtime loads:** the audit capability's operating-system
   log fallback, as the language server and the service have.
7. **Following a snapshot file:** the runtime's own directory watch, no third
   party's crate (amendment 2026-11-17).
8. **Remote:** the Rust command line, `--remote` included; the C# one is
   deleted (amendment 2026-11-17).
9. **Devices without a dynamic loader:** a static-link build over the same C
   symbols. Open.
10. **Both in one repository during the move:** not needed; the port landed
    whole (amendment 2026-11-17).

## Amendment, 2026-11-12: the packages are .NET 11.0.0

GitHub advisory GHSA-m28h-pj36-4364 (CVE-2026-118749, ASP.NET Core denial of
service, published 2026-11-10) covers `Microsoft.Extensions.Validation`
11.0.0-rc.1 through rc.3; 11.0.0 is the first patched version. The restore
treats the advisory as an error (NU1902), so the gui module stopped the
landing of 2026-11-12. ADR-0021's rule:

- **The packages the projects name are 11.0.0:**
  `Microsoft.AspNetCore.Components.Web`, `Microsoft.Extensions.Logging.Debug`,
  `Microsoft.Extensions.Configuration` and `System.Diagnostics.EventLog`,
  published 2026-11-10, more than 24 hours before. bUnit is 2.15.2, whose `net11.0` target references the final .NET 11
  packages; 2.13.3 still brought the rc.2 packages into the desktop's tests.
  Every lock file is restored again. The SDK and what it brings follow in
  the next amendment.

Provenance: the advisory and the versions were read from GitHub's advisory
database and nuget.org on 2026-11-12; ADR-0021's rule; the gate's refusal.

## Amendment, 2026-11-12: the SDK is 11.0.100, generally available

The owner installed .NET SDK 11.0.100 and its workloads on 2026-11-12.
ADR-0021's rule,
applied to it:

- **Every `global.json` names 11.0.100, `allowPrerelease` false and
  `rollForward` latestFeature:** the floor is the release, so a release
  candidate still installed, or a feature band's preview a tool brings, is
  never what builds, while a newer 11.0 patch or feature band is taken.
  `architecture.toml` declares the stable channel (`[project] sdk`), and
  `test/Dotnet.Target.Test.ps1` holds every `global.json` to one version
  and to that channel.
- **The packages the SDK brings are 11.0.0:** ILCompiler and ILLink for the
  command line's ahead-of-time build and the ASP.NET Core assets of the Web
  GUI, which runs on the 11.0.0 runtime. The ASP.NET Core shared framework
  now carries `Microsoft.Extensions.Configuration` and
  `System.Diagnostics.EventLog` at the version `Xmip.Surface` names, so
  NuGet prunes them from the Web host's, the relay's and the surface tests'
  lock files.
- **MAUI comes from the workload set 11.0.100.1:** maui 11.0.0, which
  `$(MauiVersion)` names for `Microsoft.Maui.Controls` and
  `Microsoft.AspNetCore.Components.WebView.Maui`, and Android 37.2.31.
  MAUI 11.0.10, published 2026-11-11 at 12:00 UTC, was younger than 24
  hours when the lock files were restored, and is the next to take.
- **The PowerShell module compiles against `Microsoft.PowerShell.SDK`
  7.7.0**, of 2026-11-10, in place of 7.7.0-rc.1, so no release candidate
  package is left in any lock file. The test projects take
  `Microsoft.NET.Test.Sdk` 18.11.1 and xUnit v3 4.0.3, the newest old
  enough; 18.12.0 was not. Every lock file is restored again.
- **`prerequisite.toml`** says the stable channel, the floor 11.0.100 and
  winget's `Microsoft.DotNet.SDK.11`; a release candidate of a release floor
  is below it (`Test-XmipFloor`), since its numbers alone read as the
  release.
- **Not yet:** the Roslyn fix that lets a `<safety>` element keep an
  `unsafe` modifier (dotnet/roslyn#85732) is not in SDK 11.0.100, whose
  analyzer still flags `XmipStr.Read` with one, so `Xmip.Abi` keeps
  IDE0380 off.

Provenance: the SDK, the workload set and its packs were read from this
computer's installation, the packages and their publication times from
nuget.org, on 2026-11-12; ADR-0021's rule.

## Amendment, 2026-11-13: an act is written to Xmip Storage at a node's door, and taken by its node

**Built: the amendment of 2026-10-13's *Acts go to Xmip Storage*.** The
owner agreed on 2026-11-12 to the design of the operation node, its
recommendations among them: acts go through Xmip Storage, as decided
2026-10-13, admitted once at the door rather than relayed node to node; a
node without the operational role still takes acts on itself; the node an
act is asked of trusts a door's row, judging the named caller again by its
own lists, until signed slices exist; and an act asked never expires.

- **The door.** The node a surface reaches is the act's door. Its operate
  listener admits the caller first, by the caller's own role, before it
  reads the call (ADR-0009), then writes the act to Xmip Storage, asked of
  the node that owns what it acts on (the scope's node, which every
  surface already sends). Where that node runs in the door's process the
  act is written through that node's Xmip Storage, whatever the door
  declares; where it does not, only a node declaring the operational role
  writes it (`node::Capability::carries_acts`, read from the declared roles
  and never from a name), and every other node refuses in words: *REFUSED:
  no node at … runs in this process, and this node declares no operational
  role, so it carries no act to another node; ask … itself, or a node
  declaring the operational role (ADR-0056)*. A listener a program hosts
  through the C ABI is the door of no node and carries no act to another.
  `act_watch::Door` in the runtime.
- **A dedicated table, every value its own column.** `operator_act` in the
  administration database: `act` (its `UUIDv7`, the key), `node` (the
  scope it is asked of) and `node_id` (that scope's name-based identifier,
  what its waits and indexes name), `place` (its place among its node's
  acts, Xmip Storage's to set), `noun`, `target`, `act_word`, `who`,
  `proven` (`mutual-tls` or `peer-credentials`), `certificate` (the one the
  caller presented, which the owning node reads its role from again by the
  door's own rule), `role` (the role the door judged it by), `through`
  (the relay, where one vouched), `door`,
  `asked_at`, `outcome` (`asked`, `taken`, `refused`, `failed`), `said`,
  `decided_at` and `open` (still asked); indexed by its node's identifier
  and place (25, `operator_act_node`) and, holding only those still asked,
  the same (26, `operator_act_open`). A secret's value never enters it;
  secrets stay set at the node itself. Kept, never deleted (ADR-0040).
  Added at schema version 1: nothing is released.
- **Over the Storage wire**, admitted as a node's: operation 41
  `ask_act` and 42 `decide_act` (writes) and 43 `read_acts` (a read), each
  answered with the act (29) or the acts (30). An act asked again by its
  identifier after a lost answer writes nothing; a decision is a
  conditional write that takes effect only where the act is still asked,
  so it is decided once, across a restart too.
- **The act watch.** Every running node holds a wait on Xmip Storage for
  the acts asked of it (operation 37, the kind *the acts asked of a
  node*), beside its queue watch, and is told at once of each written on
  whichever node; the administration database's writer tells as it
  writes. It is the one taker of its node's acts: each is judged again
  against the node's own `[operate]` lists, from the certificate or the
  account the caller presented, by the one rule the door admitted it by
  (`plane::grant::Grants::of`; ADR-0009, amendment 2026-11-13), applied by
  the one apply
  (`applied::apply`), decided, and audited at the node — *who asked at
  which door, through which relay, to do what, and what came of it*. As
  it starts it takes every act still asked of its node, so an act asked of
  a node that was not running is taken when it runs. `act_watch::ActWatch`.
- **One taker, one path.** Where the owning node runs in the door's own
  process, the door writes the same row and the node's act watch takes it,
  woken by the write in process; the design's fast path that applied it at
  the door is not built, so no act is ever applied by two (decided while
  building).
- **The asker is answered.** The door waits on the act's decision (the
  wait's kind *one act decided*) for at most `[tuning] operate_act`, one
  second where it says nothing, and answers the owning node's decision and
  sentence, or the new outcome **asked**: *asked of RX1; not taken yet; RX1
  takes it as soon as it runs*. Every surface says it: section 17's
  `xmip_remote_act_v1` answers `XMIP_E_AGAIN`, no failure; the command
  line prints `ASKED.` and its sentence and exits 0, its `--json`
  (`--toml` since 2026-12-20, clause 10) gaining `outcome`; the PowerShell module's act cmdlets return the record with
  `Outcome` `Asked` and a warning carrying the sentence; the Web and the
  Desktop say the node's sentence and audit it as no failure. Every act's
  record carries `Outcome`: `Taken`, `Asked` or `Refused`
  (`Xmip.Surface.ActOutcome`).
- **Deleted**, every order path in one sweep: the root's order files,
  `.src/service/orders.rs`, with the service's watch on its orders
  directory, the `orders` its process declaration and its start record
  said, and the place its publication named; observe's `Order::leave`,
  `Order::take` and `Order::place` and the publication's `orders`, so no
  list of section 11, 14, 15 or 16 carries one; section 14's
  `xmip_order_v1` and the per-node act exports `xmip_subscription_act_v1`,
  `xmip_dead_message_replay_v1` and `xmip_message_act_v1`, with their
  .NET bindings and tests; the snapshot surface's orders
  (`SnapshotOrder`): a snapshot is read and never acted on, and declines
  every act in one sentence (`SnapshotOperator.NotActed`); and the
  System Tests' orders — a simulated node taking them each round, the roll
  carrying them to the nodes it reads. Every act now reaches its node
  through a door and Xmip Storage alone; `xmip_event_subscription_act_v1`
  stays, the act on a process's own hub.

Measured on 2026-11-13 by the runtime's timing program (`acted.rs`, run
alone, 40 acts over an embedded Storage node): an act asked at the door to
its answer, the fastest of five 238 µs (median 339 µs), against Xmip
Storage's own four calls of it at 96 µs and the machine's own wake at
13 µs, taken twice, so the act path's own share is about 115 µs; the
door's write 77 µs, Xmip Storage's own; the act watch's pickup, woken by
that write, 0.6 µs. Run again beside another worker's builds: 378 µs
against 151 µs and 17 µs, the share about 190 µs. The act watch's audit
record of each act it decided, written after the decision and the answer,
took 11.4 ms here, the file sink reading a file just written; since the
same day it is on the disk within a millisecond of the disk's own durable
write (ADR-0062, amendment 2026-11-13), 3.5 ms the fastest of five beside
four workers' builds.

Provenance: the owner's decisions of 2026-10-13 and 2026-11-12; the table's
columns, the wire's numbers, the one taker and the status of *asked* are
the assistant's, decided while building.

## Amendment, 2026-11-15: a folder per node, and the folder a run outside the service manager names

**Amends the amendment of 2026-10-13, *the owner's answers*, where it
placed the local endpoint: *a name may change, the folder may not*.**
Decided by the owner, 2026-11-15, two things:

1. `XMIP_RUNTIME_DIRECTORY` may name another folder for a run no service
   manager started: a shell, the tests, the WSL guest. A deployment keeps
   `/run/xmip` on Linux and `/var/run/xmip` on macOS. Nothing falls back on
   its own.
2. A folder per node, so two nodes under different accounts
   (`XMIP_ACCOUNT`) on one machine no longer take each other's socket (open
   problem 70, found the day before). `/run/xmip` stays the root-owned
   parent; each node gets its own folder beneath it, owned by its account,
   and its socket moves into that folder.

Decided while building, the same day, and built:

- **The place** is `<folder>/<name>/<name>.sock`: the socket's name stays
  what it was, and only the node's folder is added, named as the endpoint
  is, whole, so `xmip-node1` is `/run/xmip/xmip-node1/xmip-node1.sock` and
  `[operate] local = "orders"` is `/run/xmip/orders/orders.sock`; nothing
  reads meaning from the name (`plane::local::own_folder`). Windows is
  unchanged: the pipe namespace, and no node's folder.
- **A socket's path the system has no room for is refused**, by the node
  binding and the surface connecting alike, before either touches the
  socket, in words naming the path, its bytes and the room: a Unix domain
  socket's path holds at most 107 bytes on Linux and 103 on macOS
  (`sun_path`, 108 and 104 with its ending zero); the standard library's
  own refusal, *path must be shorter than SUN_LEN*, names neither. The
  folder repeats the name, so the place costs its length twice.
- **The variable names the parent**, the folder that holds the node
  folders, so a surface finds any node by its name alone, through the one
  rule the node binds by and every surface connects by
  (`plane::local::place`). It is read on Unix alone, once a process
  (`plane::local::folder`); unset, the system's folder; empty, relative or
  not UTF-8, refused in words naming it. Not the Cluster TOML: a surface
  must find the folder without the node's configuration, as it finds
  `XMIP_AUDIT_DIRECTORY` and `XMIP_PROCESS_DIRECTORY`. Not
  `$XDG_RUNTIME_DIR` on its own: the node would choose by who runs it, and a
  surface in another session would look elsewhere.
- **Both levels are guarded** as the node binds
  (`plane::local::folders::guarded`): the folder of local endpoints is the
  superuser's or the node's account's, the node's folder the node's
  account's, and no one else may write either. An absent one is refused in
  words naming the variable.
- **systemd.** The unit `registration.rs` writes says
  `RuntimeDirectory=xmip/<name>`, the endpoint the node will bind, placed by
  the same rule (`plane::local::own_folder`), with
  `RuntimeDirectoryMode=0755` and `RuntimeDirectoryPreserve=yes` as before.
  Which endpoint is one rule too, `registration::local_endpoint`: the
  running node binds by it (`Running::local_endpoint`), and `xmip-service
  --install` and `--definition` hand it the node's configuration as it is
  then (`ServiceDefinition::serving_at`), so a custom `[operate] local` is
  the unit's folder. One changed after install is the unit's when the node
  is installed again, as the package's postinstall does on an upgrade;
  until then the node refuses at start, naming the folder it found absent.
  A Host Service binds no endpoint and is given no folder. systemd.exec,
  systemd 262, read
  2026-11-15: *"Except in case of ConfigurationDirectory=, the innermost
  specified directories will be owned by the user and group specified in
  User= and Group=."* Of `RuntimeDirectory=foo/bar baz`: *"the service
  manager creates /run/foo (if it does not exist), /run/foo/bar, and
  /run/baz. The directories /run/foo/bar and /run/baz except /run/foo are
  owned by the user and group specified in User= and Group="*. So
  `/run/xmip` is the service manager's, root's, and the hand-over the
  survey found — *"all files and directories below the specified
  directories as well as the directories themselves will have their file
  ownership recursively changed"* — reaches the node's own folder alone.
  **macOS.** The launchd daemon `xmip-<node>.run` runs `mkdir -p -m 0755
  /var/run/xmip/<name>` and, where the node runs as an account, `chown`s
  that folder alone (`registration::launchd_run_directory`, which moved with
  `launchd_plist` to `registration/launchd.rs`, beside `windows_scm.rs`).
- **A node started under the variable** makes the folder it names and its
  own folder in it where they are absent, each its account's and `0755`,
  and keeps them when it stops, as `RuntimeDirectoryPreserve=yes` keeps the
  service manager's (`plane::local::folders::readied`). It never makes the
  system's folder, which is the service manager's.
- **Who sets the variable** is whatever starts a node outside the service
  manager. The estate's tooling sets it for its session unless it names
  one, `$XDG_RUNTIME_DIR/xmip` on Linux and `$TMPDIR/xmip` on macOS
  (`Initialize-XmipRuntimeDirectory`), wherever it sets the audit's
  directory — every `Start-Xmip*` that starts a process, `Start-XmipTest`
  and the System Tests' runs among them — and before every cargo and dotnet
  it runs (`Invoke-XmipTool`); Windows is unaffected. A Rust test cannot
  set it — edition 2024 makes it `unsafe`, which the runtime denies outside
  `src/ffi/` — so a test run is started with it, and a unit test hands its
  folder to the rule (`plane::local::place_in`).
- **The surfaces**, in order. The ABI's `xmip_remote_open_local_v1` keeps
  its signature; its text says the node's folder and the variable, and its
  refusal names the folder it holds a name to, or the path and the room
  where a socket's path is too long. `xmip --local`'s help and
  `-Local`'s help say where it looks, and so do their READMEs. Both GUIs
  reach a node through the ABI, so only text changed. The .NET
  `LocalOperatorTest` wrote `/run/xmip/` itself, a second copy of the rule;
  it takes the place from the runtime now, from an endpoint served there a
  moment (`xmip_operate_served_address_v1`).

Proved the same day in the AlmaLinux 10 guest under WSL, as the user
(uid 1000) and without root, the guest having no `/run/xmip`: with
`XMIP_RUNTIME_DIRECTORY=$XDG_RUNTIME_DIR/xmip`, the runtime's plane tests
passed (27, and 70 of the library's under `plane::` and `registration::`,
the folders' among them) and so did the deadline test, and `xmip-service`
itself was operated at its local endpoint (the root's three `operate`
tests); each node made its folder, `/run/user/1000/xmip/<name>`, `0755`
and the user's, beneath the folder it named, `0755` and the user's. With
the variable unset `xmip-service` refused in words naming it: *"refused at
accept-work: [operate] local = "xmip-DS1": /run/xmip: No such file or
directory (os error 2); the service manager makes it for the node's
account, and XMIP_RUNTIME_DIRECTORY names another for a node no service
manager starts"*. Not proved: two nodes installed under two accounts, which needs
root in the guest; the units' two folders are held by
`registration`'s `two_nodes_under_two_accounts_are_given_two_folders`.

Provenance: the owner's two decisions of 2026-11-15; the socket's place,
the folder named as the endpoint is and the refused path its room, the
variable naming the parent, the guard's two levels, the unit's
`RuntimeDirectory=xmip/<name>` from the configuration at install, the node
making its folder and keeping it, and the tooling's folder are the
assistant's, decided while building.

## Amendment, 2026-11-17: the probe and every TOML document cross the C ABI

Two answers every .NET surface gave from code of its own now come from the
runtime's library, in the surface order ABI, CLI, PowerShell, GUI:

1. **A module library probed.** `xmip_module_probe_v1` (`xmip_operate.h`
   section 26) is the runtime loader's probe (ADR-0012, amendment of this
   date); `xmip probe` renders its answer, the lines the module logged on
   stderr and its refusal the exit's reason, and `Get-XmipModuleDescriptor`
   emits it as `ModuleProbed`, the lines on the verbose stream, a library it
   cannot load an error record. Neither surface opens the library itself any
   more. The GUI has no probe and gains none.
2. **A configuration document read and written.** `xmip_document_read_v1`,
   `_write_v1` and `_set_v1` (section 27) are `xmip-core-configure`'s, the
   runtime's one reader (ADR-0031, amendment of this date). The command
   line's, the PowerShell module's and both GUI hosts' documents are read
   through them, the phone's too — the remote build carries section 27 — and
   the Desktop's `preferences.toml` is edited through them; no TOML package is
   linked into .NET. A surface's document no longer names the runtime library,
   since the runtime reads it (ADR-0052, amendment of this date).

## Amendment, 2026-11-17: the command line is Rust, and the .NET one is gone

The amendment of 2026-10-12 (*CLI should be Rust*) is built. `xmip` is the
Rust executable of `xmip-core-cli` (the package `xmip-core-cli`, its one
binary `xmip`, ported in place at `module/core/operation/cli`), linking
`xmip-core-operate` and the runtime's crates and calling them Rust to Rust;
it loads no native library and crosses no C ABI, and it needs no .NET. The
.NET 11 executable, `src/Xmip.Cli`, is deleted with every use: its projects
and tests, the repository's `global.json`, `nuget.config` and
`Directory.Build.props`, its workflow, and every document that named it.

- **What an operator types and reads is what it was.** Every command,
  argument, option, text and JSON output, exit code, help text and audit
  record is the .NET one's, each held by the same test cases ported to
  Rust. Six things differ, each decided: lines end in a line feed on every
  system; text is written as UTF-8, where a Windows console's code page
  once replaced `—`, `–` and `·`; a parse error's or an unreadable file's
  words are Rust's own; three cases the .NET one ended unhandled — an act
  naming more than one, an unreadable `validate` file, a broken MCP stream —
  are refused in words with exit 1; MCP refuses `secret --set` as the act it
  is; and a list sorts its text ordinally, the one order every surface sorts
  by.
- **`--runtime` is deleted**, with `RuntimeLibrary` in `cli.toml` and
  `XMIP_RUNTIME_LIBRARY`, from the command line: the runtime is linked, not
  found. The PowerShell module and the GUIs keep theirs.
- **What every surface shares is implemented once, in Rust**:
  `operate::surface` is the surface a command, a cmdlet and a screen read —
  over a published snapshot or a node's operate listener, chosen by the line
  over the host's document — and the scope tree, its rows, what a wildcard
  selects, the six figures, the English, the run, a node's declaration, the
  three noun queries and their order, and the words of an act's outcome.
  The command line calls it; the .NET surfaces call it through
  `xmip_operate.h`, and `Xmip.Surface` keeps only what is .NET's own.
- **Of the ten choices of 2026-11-05**: the first is gone, since nothing is
  found before it loads; the third went to `operate::surface`, which became
  what every operator surface calls on 2026-11-16 (ADR-0058, amendment), not
  to observe and the runtime, whose rules it calls; the seventh is the
  runtime's own directory watch, no third party's crate; the tenth was not
  needed, since the port was built beside the .NET one outside the tree and
  lands whole. The ninth, a static build for a device without a dynamic
  loader, stays open.
- **`cli.toml`** is the repository's, copied beside the executable the build
  makes where it is newer, its `Snapshot` relative to `target/<profile>`.

## Amendment, 2026-11-19: `xmip` ships in every package

Every package carries `xmip` beside `xmip-service` and puts it on `PATH`
where it has an installer, and none ships the repository's `cli.toml`:
ADR-0015, amendment 2026-11-19.

## Amendment, 2026-12-05: no JavaScript, Node.js or npm outside the extension

The owner, 2026-12-05, told where JavaScript, Node.js and npm stood in the
estate: *Good, great. We do not want JavaScript, node.js or npm anywhere
else.* The amendment of 2026-10-22 kept TypeScript to the extension's shell;
this one keeps Node.js and npm there too.

- **The extension is the one place.** Its TypeScript, `package.json`,
  `package-lock.json` and `tsconfig.json` files stay in
  `module/core/operation/gui/vscode/extension/`, built by
  `Build-XmipExtension` without Node.js or npm. The extension's own GitHub
  workflow compiles and tests the shell and raises its lock with Node.js,
  on GitHub alone.
- **Everything else is Rust for the runtime and .NET for operations**
  (the owner, the same day: *Rust for runtime, .NET for operations*),
  PowerShell among the latter. No script, workflow or program the estate
  tracks starts `node`, `npm` or `npx`, or runs JavaScript in another
  program's Node.js
  (`ELECTRON_RUN_AS_NODE`). The overview presentation's media tooling,
  JavaScript on Node.js until that day, is PowerShell driving ffmpeg and the
  installed Edge's command line.
- **A test holds it.** `test/JavaScript.Test.ps1` fails on a tracked `.js`,
  `.mjs` or `.cjs` file anywhere, on TypeScript or an npm manifest outside
  the extension, and on a tracked command that starts Node.js or npm.

## Amendment, 2026-12-09: a node takes a scope's pause and resume at its door

The owner, 2026-12-08: *Right now we have to make the CLI, PowerShell and
Operation in Desktop and Web to work and be presentable.* A scope's pause
was declined by every surface that reached a node: the node's operate
listener took the acts on what it publishes, not a scope's pause, so
`xmip pause`, `Suspend-XmipScope` and the GUIs' Pause said REFUSED of every
node. The amendment of 2026-10-13 had already placed it (ADR-0052, that
day's amendment: *a scope's pause … every node the act concerns honors it
from there*); this builds it.

- **Each its own type's, at the door.** A node, a stage, a Receive
  Location, a Work Process and a Send Port each declare Pause and Resume, an
  act (`action::HELD`; ADR-0052, amendment 2026-12-09, *an action belongs
  to the type of an object*); a scope is no type. The target is the scope's
  Xmip URI, and which of the five it is is read by its place beneath its
  node, once (`observe::held`). A pause or resume is asked at a node's door
  with that type's own action, as a Subscription's is, written to Xmip
  Storage, taken by the act watch of the node the scope is on and applied
  by the one apply (`applied::apply`), which hands each of the five to the
  one scope pause, audited under its type (`node.pause`,
  `send-port.resume`); answered *taken*, *asked* or *refused* (amendment
  2026-11-13). A scope asked as another type than it is, or above every
  node — the cluster — is refused in words, nothing done: each node beneath
  it, or a scope beneath one, is paused.
- **A paused scope takes no new work.** What can be paused is what takes
  work on the node: the node, its receive, send or process stage, or a
  Receive Location, Send Port or Work Process it runs; any other scope is
  refused in words. A Receive Location held asks its transport for nothing,
  so what arrives stays at its far end; a Send Port held claims nothing, so
  what is bound for it waits durable and unclaimed in its queue in the
  Ledger; a Work Process held takes no turn. What each carries already is
  carried to its end. A resume lets each go on at once: a Location's rest
  ends, and the send and Work Process steps read their queues. Each step
  asks its own node's pause, handed to it as the node starts, never one
  found by a name. `runtime::scope_pause::ScopePause`.
- **Operator state, kept.** What is paused — the scope, by whom, since
  when — is one record of the node's in the administration database,
  written before the act is said to be done and read back as the node
  starts, so a pause survives a restart (`deployment-model.md` section 7).
  Xmip Storage not taking it changes nothing and says FAILED.
- **Paused is a mood** (ADR-0052 clause 4): the node publishes the scope
  paused, and each one taking work that a pause holds, `Paused`, its
  evidence saying who paused what.
- **Every surface.** `xmip_surface_control_v1` answers `outcome` beside
  `applied` and `result` (section 28.3's `XMIP_ACTED_*`) and takes the
  caller as every act does; `ScopeOperation.Outcome` in .NET and `outcome`
  in the command line's `--json` (`--toml` since 2026-12-20, clause 10).
  The command line prints `OK.` or
  `ASKED.` and exits 0, and `REFUSED.` with the node's reason on stderr,
  exit 1; `Suspend-XmipScope` and `Resume-XmipScope` emit the operation,
  Asked with a warning, and a refusal is an error. A snapshot still
  declines both.

Provenance: the owner's words of 2026-12-08, and the amendment of
2026-10-13; the five types' own Pause and Resume, one scope pause holding
them all, the coordinator's, after the owner's ruling of 2026-12-09 that an
action belongs to the type of an object; the record, what a paused scope
holds and the refusals are the assistant's, decided while building.

## Amendment, 2026-12-09: the .NET surfaces' build is written once, analyzed in full, tested on Microsoft's platform, and calls the runtime through generated imports

The owner, 2026-12-09: *Redo every file*, by the rules learned from the
primary sources that day (`doc/governance/dotnet-style.md`, adopted with
this amendment). For the .NET surfaces that meant:

- **Build settings are placed once.** One `Directory.Build.props`,
  `Directory.Build.targets`, `Directory.Packages.props`, `.globalconfig`,
  `application.globalconfig`, `global.json` and `nuget.config` at the
  estate's root serve every .NET project, in place of the copies each .NET
  repository kept, which had begun to drift. xmip-core-abi keeps a
  `Directory.Build.props` of its own only to import the root one and say
  its packages' license, Apache-2.0. Package versions are central, with
  transitive pinning, and every project restores with a lock file.
- **Every analyzer rule runs.** `AnalysisLevel` is `latest-all` with
  `AnalysisModeStyle` `All`. The `preview-all` the projects said before
  turned on no CA rule at all on SDK 11.0.101, which has no level-12 file,
  so about 240 findings no build had shown were fixed or answered at their
  site with a reason. Severities live in global analyzer configuration
  files, never in an option's suffix; the one for an application, a user
  interface and a test turns CA2007 and CS1591 off and is added from the
  root props, since a `.targets` file's analyzer files are dropped without
  a word.
- **Tests run on Microsoft.Testing.Platform**, which `global.json` names as
  the runner of `dotnet test`, with xUnit v3 4.0.4. This replaces the VSTest
  run of the amendment of 2026-11-02: xUnit's 4.0.3 and 4.0.4 release notes
  say that run can leave a result unreported, and that the platform's
  runners are not affected. `Microsoft.NET.Test.Sdk` and
  `xunit.runner.visualstudio` are gone; a project is run with
  `dotnet test --project`.
- **The runtime is called through `[LibraryImport]`.** The function
  pointers each surface fetched by hand and marshalled itself are generated
  imports, typed as the header types them: a function that returns
  `XmipStatus` returns it, never an `int` and a cast. `XmipStr` is marshalled
  by `XmipStrMarshaller`, from a string, a span of characters or a span of
  UTF-8 bytes, and a list of them by `XmipStrListMarshaller`, each a stateful
  marshaller that borrows the caller's stack and allocates only past it. A
  refusal the runtime answers — INVALID, or MALFORMED for a text it cannot
  read — is a value the caller is handed, never an exception.
  One `NativeLibrary.SetDllImportResolver` maps the
  library's name to the runtime the surface loaded, so a process loads one
  runtime library; a second path asked for in the same process is refused,
  where before each path loaded its own copy. The copy a process loads sits
  in a folder `Directory.CreateTempSubdirectory` made, which only its user
  can write, not a fixed name under the shared temporary path.
- **The SDK floor is 11.0.101.** Every `global.json` names it, the root's
  and the one `dotnet new xmip-module` writes, rolling forward to the latest
  feature band; `prerequisite.toml` and CONTRIBUTING say the same, and every
  lock file is written by it.
- **Runtime async is on for every target a test has proven it on**, named
  once in the root props and conditioned on the target, never on the
  machine that builds, where two projects had conditioned it on the
  operating system of the machine that built them. `net11.0`, which every
  library, tool and test targets, is proven: built with it on Linux, its
  tests pass, and the assemblies carry the runtime's async methods where the
  compiler's state machines were. The MAUI heads, `net11.0-windows`,
  `-android` and `-ios`, were not built in this round, so they compile their
  own code without it until a build of them is proven (open problem 590);
  the `net11.0` libraries they load carry it. The updated memory-safety
  rules follow the same condition since 2026-12-11: the Windows App SDK
  adds a C# file of its own to the Desktop app whose `extern` method is
  marked neither `safe` nor `unsafe`, which the rules refuse (CS9389), and
  the Reference Environment check found the Desktop app no longer built.
- **A secret never becomes a .NET string.** `Set-XmipSecret`, the GUI's
  Secrets page and the secure surface's private key hand the runtime UTF-8
  bytes in a pinned buffer that is wiped after the call.
- **Not yet:** the C header's spellings that cross into .NET (`Cancelled`,
  `Catalogue`, `Io`) and a zero member for `XMIP_COUNTED_*` and
  `XMIP_PROTECTION_*` change in the header first, in the bottom-up naming
  round, so the binding keeps mirroring it.

Provenance: the owner's words of 2026-12-09; the rules and their counts from
`course\learn-dotnet-design.md`, `learn-dotnet-language.md` and
`learn-dotnet-performance.md` of that day, each read from Microsoft's
documentation and proven on SDK 11.0.101; the coordinator's decisions of
the same day (latest-all, the platform runner, runtime async by target).

## Amendment, 2026-12-14: explicitly enable Runtime Async in the validated hosts

The owner asked to use .NET 11's new async feature and emphasized that it
must be enabled. Microsoft documents Runtime Async V2 as an opt-in through
`<Features>runtime-async=on</Features>` even when the target is .NET 11
([Runtime async](https://learn.microsoft.com/en-us/dotnet/csharp/asynchronous-programming/runtime-async)).

The root props keep that explicit opt-in for the shared `net11.0` libraries
and Web host, and extend it to the Windows and Android heads. This is
separate from the updated memory-safety rules: those remain conditioned to
plain `net11.0` because of the platform-generated extern declarations
recorded above. The iOS head remains gated until its build on an
Apple-silicon Mac is verified, problem 590: Xcode 27 only installs and runs
on Apple silicon
([Apple's release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes)).
Evaluated compiler features and builds are checked;
targeting .NET 11 by itself is never treated as enabling Runtime Async.

The new regulation runner also awaits its native probes away from the UI
thread and honors a stop between probes, preserving completed results.
The native opening contract stays synchronous; the .NET host schedules it
and the shared component awaits it, with progress and an estimated time left.

The owner's requirements are Runtime Async and the new .NET 11 features.
The feature split and cancellable report scheduling are the assistant's
implementation choices.

## Amendment, 2026-12-25: an act whose answer is lost is Uncertain, and the local pipe trusts the service's account

The review of 2026-12-25 found and corrected both.

**An act is sent once.** A surface whose connection to the node broke asked
the same call again on a fresh one. A read may be asked twice; an act may
not, for the node could have done it before the answer was lost, and it was
then done twice or answered as refused. Since this day:

- Only the calls that read are asked again. An act, a secret's setting and a
  caller vouched for or let go are written once.
- A connection held open answers one ping before such a call is written, so
  one the node has closed is found while nothing of the call is written, and
  a fresh one is used.
- Where nothing was written, the call fails and nothing was done. Where any
  of it was written and no answer came, every object of the act is
  **uncertain**, a fourth outcome beside taken, refused and asked: the act
  may have been done, and the operator checks the state of its object
  before repeating it. No surface sends it again.
- Added 2026-12-26: a call that panicked in the middle of an act
  (`XMIP_E_PANIC`) says nothing of how far it came, so the act is uncertain
  too, not refused.

The wire and the numbers are ADR-0027's amendment of this date, and what each
surface says ADR-0052's.

**The local endpoint on Windows is the node's when its owner is.** Before it
sends anything, a surface compares the owner of the pipe it connected to.
Only the caller's own account, SYSTEM and Administrators were taken, so a
node installed under its own virtual account, `NT SERVICE\xmip-<node>`, was
refused by local Operations. The account Windows' own registration states for
the service named as the endpoint, `xmip-<node>`, is taken too. Only an
administrator registers a service, so no other program can take the name. Any
other owner is refused as an *untrusted Operations pipe owner*. An endpoint
`[operate] local` names otherwise is known since 2026-12-28 (the amendment of
that date).

## Amendment, 2026-12-28: a node's service states the local endpoint it serves

A surface on Windows knew a node's pipe by the service named as the endpoint
is, `xmip-<node>` (amendment 2026-12-25), so a node whose `[operate] local`
names its endpoint otherwise was refused under its own virtual account (open
problem 699).

- **The registration states it.** Installing a node writes the endpoint it
  serves in its own service's registration, the value `LocalEndpoint` beside
  its environment (`registration::windows_service_settings`). Installing it
  again writes it again, and removing the service removes it. Only an
  administrator writes there. On Linux and macOS the registration already
  named the endpoint's folder.
- **The surface reads it.** Where no service is named as the endpoint is,
  Windows says which process serves the pipe and which service runs in it.
  The owner is trusted where that service's registration states the endpoint
  reached and the account it runs under is the owner's. The process only says
  which registration to read, so one that has been replaced proves nothing.
- **Nothing is set on a surface.** The problem leaned to telling every surface
  the service's name beside the endpoint's: a setting more in the ABI, the
  command line, PowerShell and the GUI, for a name its user need not know.
- An `[operate] local` changed after a node was installed is known to a
  surface once the node is installed again, as its folder is on Linux. Until
  then it is refused, and the refusal says so.

Provenance: the owner, 2026-12-28: *fix problem 699 next*. The registration
in place of the setting is the assistant's.
