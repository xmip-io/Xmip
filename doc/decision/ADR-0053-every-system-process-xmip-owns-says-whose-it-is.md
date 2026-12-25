# ADR-0053: Every System Process Xmip owns says whose it is

- Status: Accepted
- Date: 2026-09-18
- Amended: 2026-12-16 (Monitor system-tray indicator)
- Related: ADR-0011 (names), ADR-0014 (the operator surfaces; clause 8, the
  executable), ADR-0052 (clause 5, the executable), ADR-0028 (the
  System Tests spawn nodes as System Processes),
  ADR-0025 (module loading), ADR-0045 (offline is the default)

## In brief

- Theme: Operating Xmip
- Subject: What a System Process Xmip owns is called, and what it says of itself
- Name: Every System Process Xmip owns says whose it is
- Order: 13
- Concepts: System Process names; xmip-; process declaration; purpose, test, runtime; process description, version resource; process icon, badge

**Every System Process and every service Xmip owns is named `xmip` or
`xmip-<what>`, and declares three things about itself: its name, its
location and its purpose, which is Test or Runtime. One line finds them all,
and one line stops them all: `Get-Process xmip, xmip-* | Stop-Process -Force`.**

## Context

The owner, 2026-09-18, after an evening of locked build directories: *every
process, every service that Xmip owns should declare its name, location and
purpose. Test or Runtime. I want to be able to kill all processes by running
`Get-Process Xmip-* | Stop-Process -Force`.*

The quote keeps the owner's own capital. Windows matches a process name
without regard to case, so `Xmip-*` finds them and nobody noticed for two
days — but the processes are named `xmip-*`, and on 2026-09-20 the owner
caught the estate's own instructions teaching the wrong spelling. They were
corrected; this line was not, because a quote is what was said and not what
is true. Where the two differ in this record, that is why.

Xmip built six executables and one of them would have matched. The
System Tests' were `roll` and `node`, and `node` was Node.js's name long
before it was this one's. The web monitor was `Xmip.Gui.Web`, the desktop
`Xmip.Operations`, the executable `xmip` with no dash, and only the language
server, `xmip-lsp`, fit. What that cost was paid the same day: a web host
started elevated locked the GUI's build output, `Get-XmipOperationWeb` could not see
it because an elevated process shows no path, `Stop-XmipOperationWeb` could not stop
it, and a landing waited on its owner finding the shell it came from. A
PowerShell session holding the prompt module did the same twice.

The rule already existed for everything else. A name that enters a shared
namespace carries the prefix, and a name inside the estate does not (the
owner, 2026-09-05: *there is a world outside of Xmip*). The operating
system's process list is a shared namespace. And the vocabulary already asks
it of the Xmip Host Service, whose *service name and description are
generated from configuration when it is registered, so an operator reading
the service list can tell what each one does* (`terminology.md`).

## Decision

### 1. The name is `xmip` or `xmip-<what>`

Every executable Xmip builds, and every service it registers, is named
`xmip-` and then what it is, lower case, words joined by dashes; the
command a person types is `xmip` alone (amendment 2026-10-22). A forgotten
`xmip --follow` session is exactly the process that holds a lock, so the one
line finds `xmip` as it finds `xmip-*`.

| was | is |
|---|---|
| `roll` | `xmip-system-test-roll` |
| `node` | `xmip-system-test-node` |
| `xmip` | `xmip` |
| `Xmip.Gui.Web` | `xmip-gui-web` |
| `Xmip.Operations` | `xmip-operations` |
| `xmip-lsp` | `xmip-lsp` |

The Xmip Service and the Xmip Host Services, when they are built, are
`xmip-service` and `xmip-host-<name>`, the name generated from
configuration as the vocabulary already says. A project, a namespace and a
source file keep the names they have; this is the name the operating system
schedules.

### 2. The name vouches where the path cannot

Tooling that finds Xmip's processes asked each for its path and compared it
with the build output, and an elevated process shows no path to a session
that is not. Since nothing else is named `xmip-*`, the name vouches for a
process whose path cannot be read.

### 3. A process declares its name, its location and its purpose

Three things, said by the process itself and readable while it runs:

- **name** — what it is, the `xmip-<what>` above.
- **location** — where in Xmip it belongs: the scope it serves, such as
  `xmip:///C1` or `xmip:///C1/node/alpha`, or the surface it reads where it
  serves none.
- **purpose** — `test` or `runtime`. The System Tests and everything they spawn
  are test. A process is runtime unless what started it says test.

Built the same day. A process writes its declaration where it starts, to
one file named for it and its pid — `xmip-gui-web-4242.toml` — and takes it
away where it ends. The directory is the node's to say, in
`XMIP_PROCESS_DIRECTORY`. Without an override, interactive processes use
`xmip/process` under the temporary directory. On Linux a node with a
systemd runtime directory under `/run/xmip` writes into its own
`process` subdirectory. Default discovery reads the interactive directory
and each service directory. An explicit path limits the reader to that
path. No service needs write access to another account's directory.
A process that is killed
cannot take its declaration away, so whoever lists them drops those whose
process is gone, and those whose pid now belongs to something not named
`xmip-*`.

One declaration: what it says is `xmip-core-node`'s (`Declaration`), and its
file is `xmip-core-runtime`'s (`declared`), forwarded by `xmip_operate.h`
section 13, which .NET (`ProcessDeclaration`) and the estate's PowerShell
module call (amendments 2026-09-27 and 2026-11-13). The
System Tests' roll and nodes say test and the scope they are; the web host
says the surface it reads and test where `Start-XmipOperationWeb` started it over a
roll's file; the executable says the scope it was asked about and the
purpose its document states; the desktop says runtime.
`Get-XmipProcess` lists every `xmip-*` process with the three beside it,
and `Get-XmipProcess -Purpose Test | Stop-Process -Force` stops the tests
and leaves the product running. A process that declared nothing is still
listed, by its name: the name is the rule, the declaration the courtesy.
The language server is named as the rule says and does not declare yet; it
depends on the ABI alone, and the declaration is not the ABI's.

## Consequences

- ADR-0014 clause 8 and ADR-0052 clause 5 name the executable `xmip`, and
  an operator types `xmip health <scope>`.
- `Get-XmipOperationWeb`, `Get-XmipTestStatus` and `Get-XmipTestNode` find processes
  by the new names, and see one started elevated.
- On Linux the kernel keeps fifteen characters of a process name, so
  `xmip-system-test-roll` and `xmip-system-test-node` both read
  `xmip-system-test`; the prefix survives, which is what the one line needs.
- The deploy lists name repositories, not processes, and do not change.

## Alternatives considered

**Keep `xmip` for the executable and exempt it.** Declined: the one line
would miss a running `xmip ... --follow`, the process most likely to be
forgotten, and a rule with one exception is a rule someone has to remember.
The command is `xmip`, and the rule is widened to take it rather than to
exempt it (amendment 2026-10-22).

**A registry of process ids instead of a name.** The System Tests already
writes a record per roll. A record is lost where a process dies hard, and a
name cannot be; the record stays, as the declaration of clause 3, beside the
name and not in place of it.

## Provenance

The requirement and the one line are the owner's, 2026-09-18; the
command's name, `xmip`, is his, 2026-10-22. The table, clause 2 and the
shape of clause 3 are the assistant's drafting of it.

## Amendment, 2026-09-19: the cluster is a process, and says so

The owner: *even clusters have to be spawned as processes during tests.*

A fourth name joins the table, `xmip-system-test-cluster`, and a System Tests
run is a tree of three declarations rather than two. The roll is the test,
the cluster is a process the roll spawns, and the nodes are processes the
cluster spawns; each declares its name, its location and purpose Test where
it starts, as clause 3 requires:

| process | location |
|---|---|
| `xmip-system-test-roll` | `xmip:///<cluster>` |
| `xmip-system-test-cluster` | `xmip:///<cluster>` |
| `xmip-system-test-node` | `xmip:///<cluster>/node/<name>` |

The roll and its cluster share a location, because they are the test of that
cluster and the cluster itself; the name tells them apart, which is what
clause 1 is for. `Get-XmipProcess` shows all three, and
`Get-XmipProcess -Purpose Test | Stop-Process -Force` still stops them all.
The ordinary way to end a run is `Stop-XmipTest`, which ends the tree from
the leaves up so nothing is orphaned (ADR-0028, amendment 2026-09-19).

## Amendment, 2026-09-20: the name says which cluster and which node

The owner, reading `Get-Process Xmip-*` with two clusters rolling: *these
process names do not tell an operator or developer much. … Cluster, Node
and test suite shall be incorporated in the process name.* Eleven rows said
`xmip-system-test-node` six times over, `xmip-system-test-cluster` twice and
`xmip-system-test-roll` twice, and nothing in the list said which cluster any
of them belonged to. The information existed — every one of them declares its
location under clause 3, and `Get-XmipProcess` printed `xmip:///W1/node/P1`
beside it — but `Get-Process`, Task Manager, Resource Monitor and every other
tool the operating system gives show the image name and nothing else.

### 4. A System Tests process is named for its suite, its cluster and itself

`xmip-<suite>-<cluster>-<what>`, where `what` is `roll`, `cluster`, or
`node-<name>`:

| process | name | location |
|---|---|---|
| the roll | `xmip-system-test-W1-roll` | `xmip:///W1` |
| its cluster | `xmip-system-test-W1-cluster` | `xmip:///W1` |
| a node | `xmip-system-test-W1-node-alpha` | `xmip:///W1/node/alpha` |

Clause 1 is untouched and is why this works: every one still begins `xmip-`,
so `Get-Process xmip, xmip-* | Stop-Process -Force` still stops them all, and
`Get-Process xmip-system-test-W1-*` is now one cluster's tree. The cluster
sits at a fixed column, which is what makes twenty rows readable at a glance;
the kind follows it, which is what tells the roll and its cluster apart where
they share a location.

The name a process was given before this stays its name where nobody named a
cluster: a roll started by hand with `cargo run --bin xmip-system-test-roll`,
and the crate's own tests, are still `xmip-system-test-roll`,
`xmip-system-test-cluster` and `xmip-system-test-node`.

**The kind is a marker the name carries, and no word is reserved.** The shape
first drafted here made the kind the *last* word — `xmip-system-test-W1-R1` for
a node — and then had to forbid a node being called `roll` or `cluster`, or
ending in `-roll` or `-cluster`, so that `xmip-system-test-W1-my-roll` could not
be read as W1's roll. The owner struck that the same day: *a node is a node and
can have one or more roles, roll is something different.* He had ruled hours
earlier that node names are the operator's and arbitrary (*Rn, Pn and Sn are
arbitrary node names*), and a reserved word contradicts it: the shape must
carry the distinction, not the operator. So a node's word is `node-<name>`.
`xmip-system-test-W1-node-roll` is the node called `roll` and is nobody's roll;
`xmip-system-test-W1-roll` is still W1's roll. A reader — and
`Get-XmipSystemTestImageKind` — takes the marker first and the endings second,
which is what makes the two unambiguous.

A node's name is a file name, for the reason clause 5 gives, so it takes the
same shape a cluster's name takes — letters, digits and hyphens, starting with
a letter — and **that is the whole of the rule**. Anything else is REFUSED at
the door and nothing is spawned (ADR-0055); it is never quietly mangled into a
name that works.

The cost is paid where a level names its own nodes `node-01`: that node is
`xmip-system-test-W1-node-node-01`. It is ugly, it is rare, and it is true,
which is worth more than a name an operator may not use. What the marker does
not settle is a *cluster* whose name ends in `-node`: its roll would read as a
node of a shorter cluster. No cluster is named that today, nothing is refused
for it, and the declaration of clause 3 says which it is; if it ever matters
the owner rules, and the answer is not a reserved word.

### 5. The name is a file, because a process cannot be renamed

On Windows a process's name is its **image file's** name, and a running
process cannot be renamed; on Linux the name follows the executable too. A
distinct name per instance is therefore a distinct file per instance. Each is
a **hard link** to the built binary in device-local space — `.local-work`,
which `CONTRIBUTING.md` reserves for what this machine needs to run Xmip —
and a copy only where a link cannot be made, on another volume or a file
system without them. Nothing is written into the repository, and the links go
when the roll ends: the roll takes what it can on its way out, `Stop-XmipTest`
takes the rest, and the next roll on the same cluster clears the directory
before it starts.

A link is not a micro-optimization here. The node binary is twenty-one
megabytes and the brutal level brings forty nodes; copying would write eight
hundred megabytes for every roll, on every start.

### 6. The declaration is the name the process actually has

Clause 3 says a process declares its name. It now declares the name the
operating system lists it under, read from its own image rather than written
as a constant, so a declaration cannot drift from the process list — which is
what would make `Get-XmipProcess` lie. `Get-XmipSystemTestProcess` judges a
process by its declaration first and by its name second (2026-09-19), and the
per-instance names go through it: it is asked for a **kind** — Roll, Cluster
or Node — rather than for one of three fixed names, and the kind is read off
the name the same way on both paths. A roll stays findable and stoppable by
`Get-XmipTestStatus`, `Get-XmipTestNode` and `Stop-XmipTest`.

### What the other processes do, and why

- `xmip-gui-web` keeps its name. One web host now serves every cluster at
  once (ADR-0052, amendment 2026-09-20), so there is no one cluster to put in
  its name, and its declared location already says which surface it reads.
  Naming it for a cluster would be the lie this amendment exists to remove.
- `xmip` keeps its name. An invocation is short-lived and answers about
  one scope, which it declares; it is not a process an operator finds in a
  list and wonders about. `--snapshot <path>` already says which cluster it
  read.
- `xmip-lsp`, `xmip-operations`, `xmip-service` and `xmip-host-<name>` are
  unchanged; none of them is one of many alike.

### What follows from it

- On Linux the kernel keeps fifteen characters of a process name, so every
  one of these still reads `xmip-system-test` in `ps -o comm`. The prefix
  survives, which is what the one line needs; the whole name is in
  `/proc/<pid>/exe`, in `ps -o args`, and to `pgrep -f`. The consequence
  ADR-0053 already recorded is widened, not introduced, and an operator on
  Linux reads the cluster from `Get-XmipProcess` as before.
- `Get-XmipTestNode`'s walk from a node up to its roll asks which **kind** a
  parent is rather than comparing its whole name, since the name now carries
  a cluster.
- The image directory is the System Tests' alone, so a process running out of
  it is the System Tests' without further proof — which is what keeps the
  rebuilt-binary warning of 2026-09-19 from firing on every ordinary run.
- **Every surface, and the one that owes nothing** (ADR-0014, amendment
  2026-09-19). A process name reaches exactly one surface: PowerShell's
  `Get-XmipProcess`, whose table widened for it, with `Get-XmipTestStatus`
  and `Get-XmipTestNode` finding a run's tree by kind. `xmip`, the web
  GUI, the desktop and the prompt show scopes, health and rates and have
  never shown a process name, so none of them changes; a scope like
  `xmip:///W1/node/alpha` already said which cluster and which node, and this
  amendment exists because the operating system's own list did not.
- Where a session's build directory is held open by another session's roll,
  `CARGO_TARGET_DIR` moves both the build and what the cmdlets link and run:
  `Get-XmipSystemTestLayout` asks cargo rather than assuming `target/debug`.
  That is the *target choice* `CONTRIBUTING.md` reserves `.local-work` for,
  and it is how a second session builds at all while a roll is up.

The requirement and the shape are the owner's, 2026-09-20, as is striking the
reserved words the assistant had drafted under it the same day; the node
marker that replaced them, the link and clause 6 are the assistant's drafting.

## Amendment, 2026-09-25: a roll's processes are the ones declared in its cluster

On 2026-09-25 a brutal roll's cluster restarted its nodes faster than they
could be listed (ADR-0052, amendment of the same date): each node read by
`Get-XmipTestNode` was already gone, or not yet a child, when its parent was
asked, so `Get-XmipTestStatus` said *Nodes: none* while seventeen ran, and
`Stop-XmipTest`, which asked the nodes beneath the roll to leave, asked none
and ended their cluster under them. The tree is a fact of one moment; the
location a process declared is not.

- `Get-XmipTestNode` carries each node's declared `Location`, and a node is
  its roll's by the tree **or** by a location inside the roll's cluster
  (`Test-XmipTestNodeOfRoll`), for the status and the stop alike.
- After the roll's cluster process, `Stop-XmipTest` ends every live process
  that declared its location as the cluster's root or inside it
  (`Stop-XmipTestCluster`, `Test-XmipClusterLocation`): `xmip:///C1` and
  `xmip:///C1/node/node-01` are C1's, `xmip:///C10/...` is not. A declaration
  is compared as its segments' prefix and never read for meaning.
- A declaration file whose process ended between the listing and the read
  is a process gone, not an error (`Read-XmipProcessDeclaration`).

`test/XmipTest.Test.ps1` holds it: a stopped roll ends every process
declared in its cluster and nothing declared in another. The owner's report
is the lead's, 2026-09-25; the rule is the assistant's drafting.

## Amendment, 2026-09-27: one declaration, written and read by the node

Clause 3 said the declaration was written twice, `Declaration` in
`xmip-core-node` and `ProcessDeclaration` in `Xmip.Surface`, and the estate's
PowerShell module read the files with a TOML reader and a directory rule of
its own; a System Tests node's flags were read by parsing its command line
again, with a copy of the node binary's defaults. Code is placed once
(CONTRIBUTING), so:

- The declaration's purpose words and its reading are `xmip-core-node`'s
  (`Declaration`), and its file and directory `xmip-core-runtime`'s
  (`declared`; amendment 2026-11-13). The runtime's library forwards them
  as `xmip_process_declare_v1` and `xmip_process_declarations_v1`
  (`xmip_operate.h` section 13); .NET binds
  them as `RuntimeProcesses`, `ProcessDeclaration` declares and lists through
  them, and `Read-XmipProcessDeclaration` calls that and only judges which
  processes still run.
- A purpose is `test` or `runtime`, exactly, as a stage's word is. A process
  whose starter states nothing is runtime; one that states another word is
  REFUSED, naming the words there are, rather than taken for runtime.
- A declaration may say more than the three things, key to text. A
  System Tests node says the flags it was started with — `node`, `shared`,
  `stress`, `rounds`, `snapshot`, `interval_ms`, `capability`, `online` — and
  `Get-XmipTestNode` reads them from the declaration; no command line is
  parsed.

## Amendment, 2026-09-28: `xmip-service` declares itself

`xmip-service` (ADR-0018, amendment 2026-09-28) declares the name its image
has, the location `xmip:///<cluster>/node/<node>` of the node it runs, and
its purpose. The purpose is runtime unless whoever started it passes
`--purpose test`; any other word is REFUSED, and a test starting it passes
`test`. It declares once the node accepts work and removes the declaration
after the drain, and it adds the `configuration` it was started with.

## Amendment, 2026-10-06: a Host Subprocess is named for its parent

The process vocabulary agreed with the owner on 2026-10-06 (ADR-0018,
amendment of the same date) adds the **Xmip Host Subprocess**: a process for
things we do not want to execute within a Xmip Host Service. It spawns with
a name of its parent's name, a dash and something readable but short. Its
parent is a Xmip Host Service, `xmip-host-<name>` under clause 1, so the
Host Subprocess's name begins `xmip-` as every name here does, and clause 1's
one line still finds and stops it.

Nothing spawns a Host Subprocess yet
([decided, not built](../architecture/estate-map.md#host-subprocess)).

## Amendment, 2026-10-22: the command is `xmip`, and the rule is `xmip` or `xmip-<what>`

The owner, 2026-10-22: *Xmip CLI should be named just xmip, no need for the
'-cli' part of the name.* Told that clause 1 named it `xmip-cli` by his own
word of 2026-09-18 — *xmip-cli, not xmip: every System Process Xmip owns
matches xmip-\** — he approved the assistant's recommendation the same day:
rename it, and widen the one place that finds Xmip's processes.

1. **The command a person types is `xmip`** (`xmip.exe` on Windows); the
   repository and crate names, `xmip-core-cli`, stay. No `xmip-cli` alias
   and no shim: the old name is deleted with every use (CONTRIBUTING.md,
   nothing is deprecated before the first release).
2. **Every System Process Xmip owns is named `xmip` or `xmip-<what>`.** The
   one line becomes `Get-Process xmip, xmip-* | Stop-Process -Force`;
   `Get-XmipProcess` lists both, and the runtime's reading of declarations
   (`xmip-core-runtime`'s `declared::standing`) takes both, so a forgotten `xmip
   --follow` is found and stopped with the rest — held by
   `test/XmipProcess.Test.ps1`.
3. **No collision**: the PowerShell module is `Xmip`, a module and not a
   command, and PowerShell resolves an executable on the path by its
   extension; from the estate's root, `Xmip/` is a folder, and neither
   Windows nor PowerShell runs a folder; no package names it — winget, AlmaLinux
   10's repositories (`dnf provides */bin/xmip`), Debian 13's contents
   (<https://packages.debian.org/search?searchon=contents&keywords=xmip&mode=exactfilename&suite=stable&arch=any>)
   and npm's registry each answered none on 2026-10-22.

## Amendment, 2026-11-13: the declaration's file is the runtime's

The amendment of 2026-09-27 made the declaration's file, its directory, its
purpose words and its reading `xmip-core-node`'s alone. A Foundation crate
opens no file (ADR-0058 clause 1, amendment of this date), so the two halves
are placed apart, each still once:

- **What a declaration says is the node's**: `Declaration` with its name
  rule and `with`, `Purpose`, `to_toml`, the text it is written as, and
  `Standing::read`, the one reading of that text.
- **The file is the runtime's**, `xmip-core-runtime`'s `declared`: the
  directory (`XMIP_PROCESS_DIRECTORY`, else `xmip/process` under the
  system's temporary directory), the writing (`declare`), the taking away
  (`Declared`, dropped or `handed_over`) and the listing of every
  declaration standing in a directory (`standing`). Section 13's exports
  forward to it, as they did to the node.
- **The runtime is the one remover too.** `xmip_process_undeclare_v1`
  (`declared::undeclare`) takes away the declaration standing in a file,
  and only a declaration's, one named `xmip-*.toml` as the listing reads
  them; anything else is REFUSED and left where it is. `Declared` drops
  through it; .NET's `ProcessDeclaration.Dispose` and
  `ProcessDeclaration.Undeclare`, and `Read-XmipProcessDeclaration` for a
  process it found gone, call it, where until this day `File.Delete` and
  `Remove-Item` removed the file themselves.

The file, its name, its place and its text are unchanged. .NET and the
estate's PowerShell module reach it only through section 13, its removal
included.

## Amendment, 2026-12-06: a process says what it is, in words and in its icon

The owner, 2026-12-06: *The processes that Xmip starts needs a name and a
relevant description. Now I see names like .NET, what is that?* And the same
day: *Also the processes started by Xmip has to have the Xmip icon. It would
be great if the icon could have a sub icon. Sub icon for what it does.*

Task Manager lists a process by its executable's description and icon, and
by its file's name only where the executable has neither. Xmip's Rust
executables carried no description: `xmip-service`, `xmip` and `xmip-lsp`
linked the plain mark as their icon (2026-11-04) and said nothing in words,
and the System Tests' four linked nothing. The two .NET programs said their
assembly's name. The *.NET Host* rows were none of Xmip's programs: they were
the MSBuild nodes and the compiler server a Xmip build started through
`dotnet` and left running. And the eleven nodes of the CRE roll were eleven
rows of `xmip-service`, against clause 4: from 2026-10-22, when the System
Tests first started nodes of the assembled service (ADR-0028, amendment
2026-10-22), they ran the built binary itself and never an image named for
the node, and the tests held only the simulated nodes' names.

### 7. Every executable says what it is, stated once

`xmip-core-node`'s `executable` is the one list of what each executable Xmip
builds is called, what it says it is, and the badge its icon shows; every
place below reads it:

| executable | says it is | badge |
|---|---|---|
| `xmip-service` | Xmip node | `node` |
| `xmip` | Xmip command line | `command-line` |
| `xmip-lsp` | Xmip language server | `language-server` |
| `xmip-system-test-roll` | Xmip System Tests roll | `test-roll` |
| `xmip-system-test-cluster` | Xmip System Tests cluster | `test-cluster` |
| `xmip-system-test-node` | Xmip System Tests simulated node | `test-node` |
| `xmip-system-test-external` | Xmip System Tests far end | `far-end` |
| `xmip-gui-web` (.NET) | Xmip operations web view | `web-view` |
| `xmip-operations` (.NET) | Xmip Operations Desktop | `desktop` |

- **On Windows each Rust executable carries one resource file**: its icon,
  the mark with its badge at 16 to 256, and its version resource —
  `FileDescription` as above, `ProductName` and `CompanyName` Xmip, the
  crate's version, and its file's name. Each binary crate's `build.rs` calls
  `node::executable::linked`; the bytes are `xmip-core-library-codec`'s
  (`resource`, `version`), the file is written and linked by
  `xmip-core-library-file`'s `linked`, since a Foundation crate opens no file
  (ADR-0058 clause 1). The three `xmip-x.res` files of 2026-11-04 are
  deleted. A package that builds an executable the list does not name fails
  its build, and `test/XmipProcess.Test.ps1` holds every `[[bin]]` of the
  estate to the list.
- **A .NET program states its words in its project**: `AssemblyTitle`, which
  Windows shows as its description, and `ApplicationIcon`, or for the
  Operations Desktop the Windows `MauiIcon`; `Product` and `Company` are
  Xmip in each repository's `Directory.Build.props`.
- Words for the System Tests are plural, *System Tests*, as the prose of
  `terminology.md` has them; the code's singular stays in the names.

### 8. A process says it in its declaration too

Clause 3's declaration carries the words as `description`, one of the keys a
declaration may add (amendment 2026-09-27), so `xmip_process_declare_v1` is
unchanged. Each says which one it is: `Xmip node DS1, cluster CRE` for a node
the operating system started, `Xmip test node DS1, cluster CRE` for one a test
started, `Xmip System Tests roll, cluster CRE`, `Xmip System Tests cluster
CRE`, `Xmip System Tests simulated node DS1, cluster CRE`, `Xmip System Tests
sending far end A1, cluster CRE`, `Xmip command line`; a .NET program says its
`AssemblyTitle` through `ProcessDeclaration`. `Get-XmipProcess` shows it as
**Description**: the declared words, else on Windows the executable's own.

Linux and macOS keep no description of a process: `ps` and `top` show the
name, the kernel keeps fifteen characters of it (clause 4's consequence), and
neither an ELF nor a Mach-O executable has a field for one. There the
declaration, through `Get-XmipProcess`, is the description.

### 9. A served node is named by clause 4 again

A node the System Tests start of the assembled service runs the image
`xmip-system-test-<cluster>-node-<name>`, as a simulated node does
(`served::imaged`), and declares `node`, so `Get-XmipTestNode` lists it with
the simulated ones. `test/XmipProcess.Test.ps1` holds both paths to
`image::of_node`.

### 10. An instance's image is a link on every system

Clause 5 holds on every system: each image is a hard link to the built
binary, and a copy only where a link cannot be made. A hard link is the same
file, so it shares the binary's resources: where Windows lists an image, it
shows its executable's words and badge, which name the purpose and not the
instance — a simulated node `Xmip System Tests simulated node` with
`test-node`, a served node `Xmip node` with `node`, a far end `Xmip System
Tests far end` with `far-end`. Which instance it is, its name says (clause 4)
and its declaration (clause 8), which `Get-XmipProcess` shows as its
Description on every system. The roll's image, which
`New-XmipSystemTestImage` links before the roll exists, keeps the roll's
words; its declaration names the cluster.

### 11. A service is named as its process says it

A node's Xmip Service is shown as `Xmip node DS1, cluster CRE`, where it was
`Xmip Service (DS1)`; on Windows its description keeps the sentence saying
what it does. A systemd unit's `Description=` is that name and not the
sentence: systemd shows it as the unit's label, and `systemd.unit` asks that
*this string should identify the unit rather than just describe it, despite
the name*. launchd has no description: its `Label` stays `xmip-<node>`, the
identifier `launchctl` and the local endpoint's folder share. A far end
registered as a service is named `Xmip System Tests far end <name>`.

### 12. The icon is the mark with a badge for what it does

Every process Xmip starts shows the mark as drawn, never redrawn, with a
badge in its lower right corner: a disc of the mark's own fold green with the
purpose's glyph cut out of it, the mark cleared around it. Nine purposes,
one for each executable of clause 7; a simulated node's is the node's
hexagon with a dot. `Write-XmipBrand` draws them in PowerShell from the shapes
`asset/brand/brand.toml` declares, alike on every system, as part of
`Sync-XmipEstate -Brand`; no second pipeline. A line is never thinner than
1.25 pixels, so a glyph holds at 16.

**The badges are drafts for the owner's approval.** `Sync-XmipEstate -Brand
-Preview <path>` draws every icon at 16, 32 and 256 on a light and a dark
ground to judge them by; a glyph he changes is a shape in `brand.toml`, and
nothing else moves.

On Linux and macOS an executable carries no icon, and a process list shows
none for a service or a command; an icon there is an application bundle's or
a desktop entry's, and the Operations Desktop, the one application, is built
for Windows and the phones alone. So nothing applies there: the phones'
launchers show the plain mark, as `MauiIcon` gives it.

### 13. No .NET build server outlives its build

Every `dotnet` the estate's tooling runs goes through `Invoke-XmipTool`, and
there it runs with MSBuild's nodes not kept for reuse
(`MSBUILDDISABLENODEREUSE=1`), MSBuild's own server not started
(`DOTNET_CLI_USE_MSBUILD_SERVER=0`) and the compiler in the build rather
than in VBCSCompiler (`UseSharedCompilation=false`), set for that call alone
and put back after it. A test computer's run set the three since 2026-11-20
(`Set-XmipTestComputerEnvironment`); every system's does now, and that
setting moved here. Not `dotnet build-server shutdown` after the build: it
stops every build server of the account, one a build beside this one is
using among them.

The price is the tooling's, never a running Xmip's. On a Linux test computer on 2026-12-06 a
whole build of `Xmip.Surface` took 4.8 s with the servers kept and reused,
12.4 s with none, the median of four rounds taken in turn; dotnet's own
`--disable-build-servers` took 10.7 s. `test/Publish-XmipChange.Test.ps1`
holds the three, that each is put back, absent where it was absent, and
that no Pester file, the estate's or a module's, runs `dotnet` but through
`Invoke-XmipTool`: the PowerShell module's own file did, and left MSBuild's
server and VBCSCompiler running on the Linux test computer after the first run of this
amendment.

`Xmip.Module.Entry`, the program a module's .NET build runs to write its
entry, runs under the `dotnet` host inside that build and ends with it: the
host is what any system lists, so it says nothing of its own.

### What follows from it

- `Get-XmipProcess` has a Description column; the service list, the process
  list and the declaration say the same words, from one table.
- `test/XmipProcess.Test.ps1` holds every Rust executable and every .NET
  program to saying what it is; `test/Brand.Test.ps1` holds the icons to
  what `Write-XmipBrand` makes and each badge to a surface that shows it;
  `xmip-core-node` tests the words; the System Tests test that an instance's
  image is a link to its binary where one can be made (amendment
  2026-12-08).
- `xmip-lsp` is started by the editor and declares nothing; its executable
  says what it is.

The requirement is the owner's, 2026-12-06; the table, the words, the badges'
shapes and the build servers' rule are the assistant's drafting.

## Amendment, 2026-12-08: an instance's image is a link on every system

The owner, 2026-12-08: *Go with the hard link.* That answers clause 10 as it
stood, which left him the choice. A copy stamped with each instance's words
and its purpose's icon cost what clause 5 spared: on 2026-12-06 the 30 MB
`xmip-service` took 1.8 ms to link, 34 ms to copy and 340 ms more to stamp,
so the CRE roll's eleven served nodes started some four seconds later on
Windows, and the brutal level's forty some fifteen. By the millisecond rule
(`CONTRIBUTING.md`) that was a defect unless he ruled the words worth it, and
he ruled the link.

- **Clause 10 is replaced.** Every system links an instance's image to the
  built binary, and copies it only where a link cannot be made, as clause 5
  said: one `image::laid` for every system. Each image shows its
  executable's words and badge, which name the purpose; its name and its
  declaration say which instance it is.
- **The stamp is deleted**, with its unsafe code: `runtime::ffi::stamped`,
  Windows' resource update calls and the version read beside them, and the
  System Tests' icon for each purpose. `node::executable::resources` stays,
  private, as what `linked` builds each executable's resource file from.
  `Described` carries words alone, since nothing shows an instance's icon.
- **The badges only a stamped image showed are deleted**: `far-end-sender`
  and `far-end-receiver`, with their icons and the System Tests' copies. A
  far end still declares which way it carries, `Xmip System Tests sending
  far end A1, cluster CRE`, and its image shows `xmip-system-test-external`'s
  `far-end` badge. Clause 12 counts nine purposes.
- **Measured** on the owner's laptop on 2026-12-08, its processor 66% busy,
  under `.local-work`: a hard link to a 30 MB executable took 1.2 ms and a
  copy 37 ms, the median of nine. Laying an image is the link
  again, where the stamped copy took some 0.37 s.

The ruling is the owner's, 2026-12-08; what follows from it is the
assistant's drafting.

## Amendment, 2026-12-16: Monitor status in the system tray

The owner asked for red, orange, yellow or green Monitor status, then rejected
the taskbar badge and requested a system-tray solution. Windows Operations
Desktop owns a notification-area icon whose full colored light remains legible
at tray size. Taskbar and executable purpose icons remain static.

The light follows the selected cluster on every page and while its window is
hidden, independently of Visualize Integration. It reads Monitor's unfiltered
health tree, excludes operation-only nodes and uses the runtime's worst-first
order. Runtime color names render in four lights: green and blue as green,
yellow and slate as yellow, burnt and orange as orange, red as red. Missing
health is yellow. Its tooltip names the cluster and condition.

Closing the window hides it while monitoring continues. The tray menu can show
or hide Operations, or exit it. Exit removes the tray entry and disposes its
icons and menu. Windows Desktop's managed NotifyIcon supplies this lifecycle;
the application remains a MAUI/WinUI host and introduces no custom native ABI.

The tray request is the owner's; lifecycle details and palette reduction are
the assistant's implementation.
