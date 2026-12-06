# Xmip roadmap

What Xmip builds next, in order. This file is the queue: work is chosen from
it, and a change that resolves a problem takes its line out in the same
commit. Every line names a problem in the register,
[`doc/planning/open-problems.md`](doc/planning/open-problems.md), where its
options and the recommendation are. Where Xmip stands today is in the
README's [Current maturity](README.md#current-maturity).

The owner, 2026-12-05: *If we are going to keep it, it has to be updated*;
*Not only updated, used*.

## How it is used

- **The phases are taken in order.** Within a phase, a round of work chooses
  which problems it takes; the owner may name others.
- **A change keeps it true.** A change that resolves a problem removes its
  line here. One that records a problem a general availability (GA) release
  needs adds it to its phase.
- **A test holds it.** `test/OpenProblem.Test.ps1` fails when this file
  names a problem that is resolved or not needed at GA, or leaves out one
  that is.
- **Everything else waits.** A problem the register marks *after GA* is not
  listed here; a round takes those in the order it chooses once the phases
  below are done.

## To general availability

Each problem below is one a BizTalk or MuleSoft user moving to Xmip needs at
GA (the owner, 2026-12-03, marking every open problem by that measure).

### One home each

Everything Xmip says or does lives in one place, so a fix lands once.

- **25.** One thing in several places: row v, the OpenTelemetry and
  Prometheus exporters linked into the service

### A node runs

A node carries a moving user's traffic as they expect: every wire secured,
every module pluggable, and no Message lost or held when a node stops.

- **26.** A provider other than core cannot plug in
- **31.** No Xmip path places a node's slice on a remote node
- **33.** Two authentication mechanisms, no secrets kept: HTTP receives,
  client certificates on sends, SMB signing, a database server
- **45.** Embedded Storage nodes have no witness
- **47.** Debatching on receive is decided, not built
- **60.** What a transport does with what it refuses, and where it resumes
- **64.** Routes in Xmip Applications, not integrations
- **68.** A receive riding on HTTP terminates no TLS
- **93.** A backlog behind a sequence drains one Message a pass
- **101.** The send step reads its queue whole
- **107.** A cluster one standby short called fine
- **121.** A refused hand-on waits for its claim to lapse
- **123.** A standby not named races the named successor
- **144.** A Storage handover leaves no record
- **150.** A node opens no Promote unit a module holds
- **151.** Only Promote and Work Process cross the module boundary
- **196.** No network Stream without TLS is received
- **200.** A Journey retried after its timer failed is written Active
- **201.** A retried Journey goes to the end of its queue
- **202.** Published Instances current only for a node's own turns
- **213.** A Google Location's bearer token expires within the hour
- **254.** A web host's secure listener takes every connection
- **267.** A Receive Location's transport does not say it holds a Message
  whole
- **277.** A Kafka Location speaks no consumer groups, compression or
  idempotent producer
- **278.** Which transports protect their wire and present who they are: 57
  of 86 lack some of their standard's
- **285.** On the Mac, files dropped into the ftps drop box are never taken
- **286.** An archive presents no identity a node hands it
- **292.** An NTLM logon names no workstation, no target service and no
  channel binding
- **305.** A Kafka send goes to its address's broker, and a receive to
  partition 0's leader
- **306.** A WebSocket message its client sends in fragments arrives as
  several Streams
- **307.** An SNS Receive Location takes a delivery nobody signed
- **308.** The oracle transport reaches no real Oracle Database
- **309.** No Location receives from Azure Event Hubs
- **310.** Redpanda's Admin API is asked in the clear and with no login
- **317.** The pam and windows authenticate modules ask no host, so every
  logon is refused
- **319.** No Location calls a Logic technology
- **323.** A MySQL-family login under TLS once waited ten seconds for the far
  end's handshake
- **328.** Files waiting their turn behind a sequence burn the processor
- **329.** A larger burst costs more processor a file
- **330.** No profile of a Message's processor time; its payload copied along
  its path
- **331.** Speed against resource usage is no choice an operator makes

### What a buyer checks

What an evaluation looks for before Xmip is chosen: tracking, transformation,
signing, packaging, a signed release, a manual and a way in from BizTalk.

- **19.** Tracking and message search
- **21.** Packaging for surfaces with native libraries
- **28.** No node runs under a group Managed Service Account
- **42.** The setup packages are not built or signed
- **52.** CMS has no engine (JOSE after GA)
- **53.** No node links an XSLT engine
- **238.** BizTalk migration has its home and no code
- **242.** The Operation Desktop's pages: confirmations
- **243.** The web views: an empty cluster, confirmations
- **270.** No manual for the people who run Xmip
- **274.** Where Xmip lives at GA
- **275.** Stressed and Exhausted said from no load
- **279.** EDI neither acknowledged nor agreed per Party
- **280.** No release signed as a whole or with an SBOM
- **281.** A stored record failing its tag is not audited
- **322.** The Operation Desktop runs on Windows alone
- **324.** A security role includes every role before it
- **325.** Nothing stands above a cluster
- **326.** DSC creates no VMware machines
- **327.** The Desktop's Monitor scrolls itself sideways while it settles

## Vision

A vision is a direction the owner has set that is larger than any one
problem. It is designed in a decision record of its own before it is built,
and the problems it brings join the phases above, or the register, as they
are recorded.

### Versioned, long-running Work Processes

The owner, 2026-12-05: *In the roadmap there has to be an entry of type
vision. A vision about handling versioned long running work process. It is a
big job.*

A Work Process may wait for days. Its Instance lives in the cluster's
Ledger, not in a thread, and survives every restart, failover and recovery in
between ([runtime model, section 22](doc/architecture/runtime-model.md#22-the-work-process)).
What Xmip cannot yet do is let a Work Process change while its Instances are
in flight. An Instance's form carries a version, and a unit refuses an
Instance of another form in words (ADR-0066, amendment 2026-11-25), so a new
version of a Work Process is no way forward for the Instances still waiting
on the old one. A BizTalk user expects an orchestration's versions to run
side by side.

The design answers:

- Which version an Instance in flight finishes on, and whether it may move to
  a newer one.
- How two versions of one Work Process run side by side on a node and across
  the cluster, and when the older one is retired.
- How Correlation hands an arriving Message to the Instance of the right
  version.
- What the designer in VS Code, every operator surface and the audit show of
  versions.

### The Xmip Debugger

The owner, 2026-12-05: *In the roadmap we need a new entry, Xmip Debugger. A
debugger that lets a developer follow a Stream, Messages and Journeys through
Xmip. Breakpoints, call stack and all that juice*; *Context values and what
not. Like a real debugger.*; *It should be language, OS and IDE agnostic. In
the end there has to be visualization and interaction. That is fine. But any
OS or IDE should be able to jack in to the Xmip Debugger.*

A developer follows one Stream as it is received, becomes Messages, is
routed, runs through Work Processes and is sent, with what a real debugger
gives:

- **Breakpoints**, conditional on an Expression or on a hit count, and
  logpoints that write a line and stop nothing.
- **Step** over a step, into a Work Process or a Subscription's Messages, and
  out to the Journey; continue; or let the Message go.
- **The call stack**: where the Journey stands and how it got there.
- **Variables**: the Message's Context values and promoted properties, the
  Stream's content in its representation, and a Work Process Instance's
  values.
- **Watch** Expressions, evaluated at every stop, and a console that
  evaluates one on demand.
- **Set a value** in the Context or the Instance before continuing.

BizTalk's Orchestration Debugger and MuleSoft's Anypoint Studio debugger give
their developers much of this.

What it reuses, so that little is new (the owner, 2026-12-05: *Reuse is
good, when one can*):

- **The node and the C ABI.** The debugger is the node's: attaching, a
  breakpoint, a stop, a step and a value are acts of the C ABI, so the CLI,
  PowerShell and the GUI reach them as they reach every other act, on every
  OS a node runs on.
- **The Debug Adapter Protocol, for any editor.** The adapter is Rust in
  `xmip`, beside the language server, over standard input and output or a
  socket, and it speaks for the ABI alone. Any editor with a client of the
  protocol jacks in, on any OS: VS Code, Visual Studio, Eclipse through
  LSP4E, the JetBrains IDEs, Emacs and Zed among them. Breakpoints, the call
  stack, variables, watch, the debug console and setting a value are each
  editor's own view; VS Code's extension only registers the adapter, as
  another editor's configuration does.
- **Xmip's framing.** The protocol frames its messages with Content-Length
  as the Language Server Protocol does, and `net::rpc` already frames the
  language server and `xmip mcp`. The Rust `dap` crate is an alpha that
  warns of frequent breakage, so the few requests Xmip answers are its own.
- **Expressions.** Conditions, logpoints and watches are Xmip Expressions
  (ADR-0066), the same compiled tree as a Subscription's filter, with its
  three truths.
- **The Journey.** A Journey's lineage (ADR-0013), each Work Process
  Instance's values and history of Messages (open problem 192, resolved),
  Replay and Retry, and, once built, tracking and message search (open
  problem 19, in the phases above). A finished Journey can then be stepped
  through from what was tracked, as BizTalk's Orchestration Debugger reads
  a tracked instance.
- **No process attach.** The node holds the one Journey and answers over
  its operate listener while the process runs on, so another debugger may
  attach beside it.
- **A Module's own code, in any language.** Flow is the same whatever
  language a Module is written in. A Module runs in the node's process
  (ADR-0018), and stepping into its code is the work of its language's own
  debug adapter: netcoredbg (MIT) for C#, lldb-dap for Rust, C and C++, and
  any language whose debugger speaks the protocol. It starts as a second
  session beside Xmip's, since the protocol's `startDebugging` starts only a
  session of the caller's own type. Roslyn, asked about the same day, has no part: it compiles C#, it
  neither stops nor inspects a program, and Xmip's Expressions are not C#.

It debugs in three modes (the owner, 2026-12-05: *I guess we should have
three debugger modes*):

- **Flow**: Streams, Messages, Journeys and Work Process steps alone. A
  breakpoint holds one Journey and the node runs on, so Flow may follow a
  node others use, under the role that allows it.
- **Code**: a Module's own code alone, in its language's debugger attached
  to the node's process.
- **All**: Flow and Code at once. Stepping into a step that calls a Module
  goes into the Module's code, and stepping out of it returns to the
  Journey.

A breakpoint in code stops the node's process, every Journey on it, as a
language's debugger does; Code and All are therefore for a developer's own
node, and Flow alone for a node others use.

The design answers:

- Where a breakpoint may stand: a Receive Location, a Subscription, a step of
  a Work Process, a Send Port.
- What a breakpoint stops: one Journey while every other passes, so a node
  keeps its order and no other Message is held.
- What the call stack is in Xmip: the Journey's steps, a Work Process's
  scopes, and the Journeys a Message descends from.
- The ABI's debugging acts, which the adapter and every surface share, and
  how each editor's visualization and interaction, VS Code's beside the
  designers first, and Xmip's own GUI show a stopped Journey.
- Who may attach to which node, under which role, since a stopped Message
  holds a Party's data, and how a value set by hand is audited.

### The graphical cluster designer

The owner, 2026-12-05: *We need a new roadmap item. For the cluster design.
One wants to draw the nodes and their capabilities in real time. Are
firewalls open, are software packages on that node*; *It should interact
with the DSC possibilities*; *The designer should not only interact with
current nodes, changed and future nodes as well*; *Creation is missing. The
first Xmip installation, node*; *Use standard formats and documents as much
as you can. If not just build on top of them. In this case I thought of
ITIL*; *The developer role drives the cluster in any tool they choose.
Operators operate on the past and current situation*; *A person might have
the developer role, another the Monitoring role. A person might have both
roles*; *I wanted a roadmap item for a graphical cluster designer. Remember
the Reports, Investigating Reports (Quests) that combination would be
great.*

The cluster designer there is today, in VS Code (ADR-0064;
[its README](module/core/operation/gui/vscode/README.md#the-cluster-designer)),
is a form for each artifact kind over the cluster's one file; nothing draws
the cluster. A node's Node capabilities are words today. Whoever runs a node names in
`[nodes.<name>] capabilities` what its environment gives it, a firewall
opening, software installed, `online` for a route off the machine, and
placement matches them against what work `requires`
([deployment model](doc/architecture/deployment-model.md); ADR-0056,
amendment 2026-11-24). Nothing checks that the words are true: a node
declaring a firewall opening that is shut is given the work and fails it.
The Reference Environment's map is drawn by hand, in a deck.

The developer role drives the cluster, its creation and its current,
changed and future nodes, in any tool they choose; operators operate on its
past and current situation, on the Operation surfaces. A role is the
person's (ADR-0009): one person may hold the Developer role, another the
Observer role, and one person both (the owner, the same day: *Monitor,
Observer, lets just call it Observer*), each role granted for Xmip, an Xmip
domain or one cluster (ADR-0009, amendment 2026-12-05, being designed). The
cluster is drawn and checked in one view:

- **Drawn.** Nodes, their roles and their Node capabilities are drawn, and
  the drawing is the cluster file, as the designers write what they draw.
- **In real time.** Each capability shows whether it holds on the running
  node, the firewall opening open, the software package installed, the
  route out reachable, and changes as the node does.
- **Creation.** The designer starts where there is no Xmip yet: the first
  node drawn is the first installation, the smallest Xmip, one node with
  every role, and deploying it installs Xmip on its machine through DSC
  (`Xmip.Node/Package`, `Account`, `Slice`, `Program`, `Service` and
  `Opening`). Every node drawn after it joins that cluster.
- **Current, changed and future nodes.** A node running now is shown as it
  is; a node changed in the drawing, by what its change would do to it;
  a node drawn that does not exist yet, by what deploying it would make.
  `Deploy-XmipEnvironment -WhatIf` already tests an environment and
  changes nothing; the deploy itself makes the change or the new node.
- **Reports and Quests on the drawing.** Every Report in the one list
  ([the Reports](module/core/operation/report/doc/reports.md)) is shown
  where it belongs on the drawing: Throughput and latency on each
  integration, Capacity on each Storage node, Expiring certificates and
  secrets on each node, Dead Messages where they lie. Each Quest is started
  from the drawing and probes what is drawn: the Firewall Quest every port
  and path a node opens, the Security Quest its identities and isolation,
  the Resilience Quest its single points of failure, the Dependency Quest
  how its integrations connect. A Quest probes a configuration, a node's or
  the cluster file sliced for one node, so it probes a changed or future
  node as readily as a current one; set beside what DSC's `test` finds on
  the machine, what the design says and what is there are drawn together.

More a developer finds useful in it, beyond the Quests (the owner,
2026-12-05, asked whether there are more: *Put that on the work queue*):

- **The drawing runs on the developer's own machine.** The cluster file is
  the TOML of both test levels (ADR-0028), so the drawn cluster starts as
  local processes, `Start-XmipTest -Process`, before anything is deployed.
- **Placement shown as it is drawn.** Which node would take each Receive
  Location, Send Port and Work Process (`cluster::place`), and each refusal
  with the requirement and every node considered.
- **Problems as it is drawn.** What slicing refuses, a requirement no node
  meets and what a node's target or site cannot run, in VS Code's Problems
  view through the language server.
- **What a failure would do.** A node failed by a click shows what moves:
  succession, the Storage handover, the Journeys that would wait; what the
  Resilience Quest lists, drawn.
- **Designed, deployed and running, side by side.** The drawing beside the
  signed slice each node runs (ADR-0031) and what DSC's `test` finds on its
  machine, with the audit's history of who changed what.
- **The Debugger from the drawing.** A breakpoint set, or a step taken, on
  a Location by clicking it, in Flow mode (*The Xmip Debugger*, above).
- **Pictures generated, not drawn.** The Reference Environment's map, drawn
  by hand that day over a dozen rounds, generated from the cluster file,
  and exported to [C4](https://c4model.com/) or
  [draw.io](https://www.drawio.com/), each a standard format.
- **A change as a pull request.** An ITIL change proposed as a git branch
  and authorized as its review, so a developer keeps their own tools
  (ADR-0077 clause 8).

What it reuses:

- **Node capabilities and placement** as they are (`Capability::satisfies`,
  `cluster::place`).
- **The cluster designer** in VS Code: the same document, the runtime's
  section 10 exports, its views per artifact kind beside the drawing.
- **Reports and Quests** (ADR-0072): one list, a Quest probing and changing
  nothing, every role allowed to probe. The Firewall and Security Reports,
  mandatory and not yet available, are the first a drawing needs.
- **The operate listener**, through which every surface already follows a
  node's state.
- **Microsoft DSC**, as `deploy/dsc` already uses it. A resource's `test`
  says whether a machine is as declared and its `set` makes it so, and
  Xmip's own resources answer two of the questions already:
  `Xmip.Node/Opening`, a firewall opening for each port the node listens
  on, and `Xmip.Node/Package`, the node's Xmip package. The cluster file the
  drawing writes is the one `Deploy-XmipEnvironment` makes an environment
  from, so what is drawn is what DSC deploys, and the live view asks `test`
  of what it deployed.

What it stands on: standard formats and documents wherever one fits, and
where none does, Xmip's own built on the nearest. For the cluster's design
that is ITIL, PeopleCert's, now
[ITIL (Version 5)](https://www.peoplecert.org/itil-version-5-explained),
released 2026-02-12, its 34 management practices named as ITIL 4 named them
([Global Knowledge](https://www.globalknowledge.com/en-us/certifications/certification-training/itil/itil-version-5-certification-faq)):

- **Service Configuration Management.** Each node, its machine and each of
  its Node capabilities is a configuration item, the cluster file their
  record, and the live view that record verified against what runs.
- **Change Enablement.** A changed node and a future node are changes,
  assessed and authorized before they are made, creation the first of
  them.
- **Deployment Management.** The deploy through DSC moves an authorized
  change onto the machines.
- **Monitoring and Event Management.** A capability that stops holding is
  an event, said where it is drawn and on every operator surface.

The design answers:

- In which standard format a configuration item and a change are exchanged
  with an organization's own configuration management database and change
  tooling, so that Xmip's records join theirs rather than stand apart.

- Which DSC resource checks each Node capability: a Party's firewall
  opening, a software package by the system's own package manager, a route
  out; and whether the cluster file or the module that needs it names the
  resource.
- Whether a capability drawn and not holding is made so from the drawing
  through `set`, as the operator's act, the way a Regulation Quest offers
  its actions and applies none unasked.
- What the first node is installed on, a virtual machine DSC makes as
  `Deploy-XmipEnvironment` does or a machine that is already there, and
  how the designer works before any node runs, its live parts having
  nothing to ask yet.
- How a changed or a future node is told from a current one in the
  drawing, and how a change reaches a running node: through its signed
  slice, refused when edited by hand, and the deploy.
- Who runs `test` on a running node and as whom, since a firewall
  opening's `test` needs an elevated context.
- Who probes: the node from inside its environment, or a node reaching it
  from where its traffic comes; and how often, at what cost to the node.
- What placement does with a declared capability a probe finds false, and
  how the operator is told before work placed by it fails.
- How any tool a developer chooses reaches the design, the logic in Xmip's
  Rust server and each tool a thin client of it, as the language server
  is.
- Who may see it, under which role, since a node's open ports and installed
  software are what an attacker looks for first.

## After GA

The register marks the rest *after GA*. One problem, 20, which host process
an operator session is, is marked *not needed* and waits for the owner to
close it.
