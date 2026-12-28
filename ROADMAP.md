# Xmip Roadmap

The one order of Xmip's work: what is done when, in dated rounds, each
citing the open problems it closes. What each problem is lives once, in
the register, `doc/planning/open-problems.md`; what is decided lives in its
ADR; the work running now is each run's own, never a plan. The owner,
2026-12-06: *Plan, road map, problems. Seems there are multiple sources of
activities*; and, offered the register for what and this order for when,
*Agreed*.

A round names its problems by number. A problem done moves to the
register's Resolved section and leaves this order in the same change: an
order nobody retires entries from stops being an order.

## 1. The demo, 2026-12-18

The owner, 2026-12-03: *we shall finish. But a demo has to work on the 18th
of December. So let's say the 10th of December. So hold me back.*

- **Demo-ready on 2026-12-10.** The demo runs what
  `Xmip.ReferenceEnvironment` runs (ADR-0028, amendment 2026-12-08): a roll
  of the Reference Environment, cluster CRE, as processes, every node and
  Location of it exercised; the web operations tool; the Desktop operations
  app over the same snapshot; and the VS Code extension with its language
  server. It gates every landing from 2026-12-04.
- **Any change lands, as long as main works on 2026-12-16** (the owner,
  2026-12-09: *Let the rules go. As long as Xmip works on 2026-12-16.*).
  It replaces the rule of 2026-12-07 that only minor changes land before
  the demo.
- **The landing of 2026-12-10** brings what is built in work clones: the
  Monitor's Topology laid out as the Reference Environment map; both
  presentations at the estate's state; the speed round (328, 329 and 331,
  and 85 narrowed to macOS); every process Xmip starts named and described
  (ADR-0053); the Mac's failures (220, 221, 226, 273, 285); and the estate
  code review of 2026-12-06 recorded as open problems, its three critical
  findings and the landing tool's findings fixed.
- **Main is frozen from 2026-12-15 to the demo** (agreed 2026-12-05): only
  fixes on the demo's path land.

## 2. After the demo

- **Consolidate common behavior across Xmip** (owner request, 2026-12-23).
  Map responsibilities and dependencies across repositories and crates.
  Identify duplicated implementations and changes that routinely touch
  several modules. Give each common responsibility one owner and a reusable
  interface. Keep dependencies directional and preserve independently
  evolving transports, contracts, security mechanisms and industry standards.
  Review repository mergers separately from sharing code. Verify behavior,
  performance and readability as each caller migrates.
- **Shared Rust cache crate** (owner request, 2026-12-23). Provide one
  reusable Xmip module for other crates. Centralize memory limits, eviction,
  concurrency and metrics. Let callers define typed keys, data lifetimes and
  invalidation events. Inventory existing caches and consolidate reusable
  behavior. Evaluate available Rust implementations behind the shared API.
  Profile repeated reads and compilation on Windows and Linux. Compare
  throughput, tail latency, memory, hit rate and CPU cost with the current
  runtime. Verify isolation by cluster and configuration version, reload
  and restart behavior. Keep the Ledger authoritative and require a measured
  improvement before adopting caching in each path.
- **Every decision held by a problem.** The ADRs say a decision is not
  built in 157 places; those worded *decided, not built* were checked on
  2026-12-06 and given problems 430 to 440. The rest are checked the same
  way: built, held by a problem, or given one.
- **Speed's held part.** The AES-GCM nonce drawn without a system call for
  each seal, built and held until after 2026-12-18 (330).
- **674.** Work Process lifecycle monitoring (the owner, 2026-12-17).
  Lifecycle capture, independent Storage-backed history publication and the shared
  history view are verified; terminal timers have a conditional completion model.
  Complete retained-data provenance and paging, historical query flexibility and
  broader validated completion prediction.
  Completion history survives detailed Instance cleanup; no period is preselected.
  Routing Journeys are separate telemetry and cannot substitute for these counts.
- **The Forgiving Floating Predictive Design** (ADR-0064, amendments 2026-12-04
  to 2026-12-08). First a module taking part by its library on the path,
  and the language server caching the modules and asking them (217, 48;
  ADR-0025, amendment 2026-12-06); then the canvas of `cluster.xmip` the
  developer draws and drills into, its form asked of the owner first.
- **What a buyer checks first**, the head of phase D below, recommended
  2026-12-03: message search (19), XSLT maps (53), signed
  setup packages with an SBOM (42, 280), and BizTalk migration (238). A
  release set of about 20 transports, each complete with its security,
  was recommended the same day and waits for the owner.
- **An Instance's path** (445; the owner, 2026-12-08). Every surface shows
  the hops an Instance's Messages took, node to node, in place of its count
  of turns, and a Receive Location's and a Send Location's Instances; built
  2026-12-09 (ADR-0066, amendment 2026-12-09), each Instance named by its
  complete Xmip URI, every step drillable (the owner, 2026-12-09; ADR-0066,
  amendment of the same day).
- **Whom to ask** (446; the owner, 2026-12-08). Every Receive Location,
  Send Port and Party may name a Contact, a person or a group, from the
  directory or by name and address; about a day.
- **Secrets by Party** (447; the owner, 2026-12-08). A Location names its
  Party, never a secret; the Party's identities name what Xmip presents;
  about a day.
- **The System Tests' authority bound to its names** (448; the owner,
  2026-12-08). It signs only for loopback and a roll's own names, so a
  tester who trusts it trusts nothing else; a few hours.
- **What the machine's firewall drops** (465; the owner, 2026-12-08). On
  machines, a node counts the inbound attempts its machine's firewall logs
  as dropped, so the Firewall & Proxy Report sees a closed crossing knocked on;
  about three hours.
- **An action belongs to the type of an object** (ADR-0052, amendment
  2026-12-09; the owner, 2026-12-09: *Do it.*). Built 2026-12-09 in a work
  clone: every per-view act moved behind its type on every surface, one
  action bar in both GUIs, `Invoke-XmipAction`, `--act` and `--yes`, and
  Retry folded into Resume. A wide change: it lands when the owner takes
  it, by the rule above.
- **From nothing to a Xmip cluster** (ADR-0078; the owner, 2026-12-09: *It
  should be automated, as installable as it can get. Then VS Code and the
  Xmip Extensions takes over*). First the install module, the command
  line's `install`, the authority in one place and the packages (454, 455,
  42); then a slice
  delivered over the operate listener (31); then nodes added to machines
  that exist and removed (456, 457).

## 3. To GA: what a BizTalk or MuleSoft user needs

Moved here from the register's Suggested order on 2026-12-06.

Rewritten 2026-12-03 (the owner, 2026-12-03: *For the rest do as you
recommend*, to mark each open problem by what a BizTalk or MuleSoft user
needs at GA). The problems marked **At GA:** required come first, in the
phases of 2026-09-23 below; those marked after GA follow, in the order a
round chooses; the one marked not needed, problem 20, an operator session's
Host Service, waits for the owner to close it.

The phases list every problem the register marks required, and only those,
each as `- **N.** title`: `test/OpenProblem.Test.ps1` fails when a listed
problem is resolved or after GA, or a required one is left out (the owner,
2026-12-05: *If we are going to keep it, it has to be updated*; *Not only
updated, used*).

### B. One home each

Everything Xmip says or does lives in one place, so a fix lands once.

- **25.** One thing in several places: row v, the OpenTelemetry and
  Prometheus exporters linked into the service
- **356.** Logins checked beside `net::login::Check`
- **374.** The authorize modules read evidence each its own way

### C. A node runs

A node carries a moving user's traffic as they expect: every wire secured,
every module pluggable, and no Message lost or held when a node stops.

- **26.** A provider other than core cannot plug in
- **31.** No Xmip path places a node's slice on a remote node
- **33.** Two authentication mechanisms, no secrets kept: HTTP receives,
  client certificates on sends, SMB signing, a database server
- **45.** Embedded Storage failover and standby recovery
- **47.** Debatching on receive is decided, not built
- **60.** What a transport does with what it refuses, and where it resumes
- **64.** Group work under Integrations and verify dependencies through report probes
- **68.** A receive riding on HTTP terminates no TLS
- **93.** A backlog behind a sequence drains one Message a pass
- **101.** The send step reads its queue whole
- **107.** A cluster one standby short called fine
- **123.** A standby not named races the named successor
- **144.** A Storage handover leaves no record
- **150.** A node opens no Promote unit a module holds
- **151.** Only Promote and Work Process cross the module boundary
- **196.** No network Stream without TLS is received
- **202.** Published Instances current only for a node's own turns
- **213.** A Google Location's bearer token expires within the hour
- **254.** A web host's secure listener takes every connection
- **267.** A Receive Location's transport does not say it holds a Message
  whole
- **277.** A Kafka Location speaks no consumer groups, compression or
  idempotent producer
- **278.** Which transports protect their wire and present who they are: 57
  of 86 lack some of their standard's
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
- **323.** A MySQL-family login under TLS once waited ten seconds for the
  far end's handshake
- **330.** No profile of a Message's processor time; its payload copied
  along its path
- **332.** A Message kept in its sequence asks Xmip Storage more than one
  side by side
- **333.** A wake on the membership table costs nearly its millisecond
- **338.** Items a receive leaves in place are received again at every poll
- **339.** A PostgreSQL literal is safe only under
  `standard_conforming_strings`
- **340.** An IPv4 address carried in IPv6 escapes rules written for IPv4
- **341.** Locks held across a read, a write or a wait on another thread
- **344.** Memory or work taken on a sender's word before its bytes
- **345.** Frames and lines gathered without a bound
- **346.** Fragments put together without checking the Message is whole
- **347.** A send counted delivered before the far end keeps it
- **348.** A name or payload a sender chose reaches a protocol's commands
- **349.** A receive's listing read in part, or a folder taken for a file
- **350.** SMB, NFS and POP3 receive without a claim or a stability check
- **351.** SMB and NFS are proven only against Xmip's own far ends
- **355.** FTP and object store receives keep no file name
- **357.** A pooled receive waits for most of its room, or for good
- **359.** One MQTT client identifier shared by every connection
- **360.** A panic on a number or byte a peer or a file chooses
- **365.** The ACME service's own certificate is never renewed
- **366.** The Prometheus listener serves one connection at a time
- **367.** A waiting transport's receive rests not at all after a failure
- **368.** A Work Process flow's turn that never finishes
- **369.** A token, password or key presented over a channel in the clear
- **370.** A read-only SQL contract passes a statement that writes
- **371.** A Cedar policy that errors is skipped on Allow
- **375.** The cluster's own ACME and provisioning slip at their edges
- **378.** net's HTTP reads a cut message as whole, keeps a closed
  connection
- **380.** Work that grows with the square of its input
- **381.** A secret quoted in an error, a record or a Debug form
- **384.** The web host relays a browser's certificate unchecked for
  revocation
- **392.** A signed configuration's signature can be split anew
- **393.** A configuration Xmip should refuse is taken
- **395.** The web host's secure connection bridge ends on one bad
  connection
- **396.** An error dropped where it should be said
- **397.** A file written whole without its directory synced
- **400.** Pausing a paused scope saves its placeholder over the kept record
- **402.** The SQL script archive loses or refuses what it kept
- **403.** The archive's metadata does not escape its own separators
- **434.** A Peppol Send Location finds an access point only in its own
  directory
- **477.** Reaches outside the transports dial directly
- **479.** The root's service and measured tests do not compile with every
  feature
- **485.** A Storage node started before the other refuses to accept work
- **530.** Text compares differently on each database server
- **531.** The administration database keeps five kinds of data in one table
- **532.** Drops that still wait on a thread
- **590.** The MAUI heads have not been built since the .NET redo
- **664.** A MySQL-family login under TLS timed out its handshake under load
- **672.** Operations regression checks are out of step with accepted behaviour
- **692.** Investigate Web Monitor response time during Chaos
- **693.** Rehearse installation, configuration and deployment at an air-gapped site

### D. What a buyer checks

What an evaluation looks for before Xmip is chosen: message search (what
BizTalk calls tracking), transformation, signing, packaging, a signed release, a manual and a way in
from BizTalk.

- **19.** Message search
- **21.** Packaging for surfaces with native libraries
- **28.** No node runs under a group Managed Service Account
- **42.** The setup packages are not built or signed
- **52.** CMS has no engine (JOSE after GA)
- **53.** No node links an XSLT engine
- **238.** Migration from other integration platforms, starting with BizTalk
- **242.** The Operation Desktop's pages: confirmations
- **243.** The web views: an empty cluster, confirmations
- **270.** No manual for the people who run Xmip
- **274.** Where Xmip lives at GA
- **275.** Stressed and Exhausted said from no load
- **279.** EDI neither acknowledged nor agreed per Party
- **280.** No release signed as a whole or with an SBOM
- **281.** A stored record failing its tag is not audited
- **322.** The Operation Desktop runs on Windows alone
- **324.** Enforce scoped authorization on every administrative path
- **325.** Nothing stands above a cluster
- **326.** DSC creates no VMware machines
- **376.** Conversions write what is not well-formed
- **405.** VS Code's executable and library settings are not machine-scoped
- **406.** OTLP exports a window's figure as a cumulative sum
- **407.** The Audit page queries and verifies the whole file each
  publication
- **410.** Deploy leaves a node's key and a machine's answer readable
- **411.** The firewall resource's test and set disagree
- **412.** Deploy retries a failed install for good
- **417.** A person's name in tracked files
- **430.** A node refuses every Port and Location that attaches a
  Preparation Step, Promotion, Demotion or Transformation
- **433.** Refresh and verify provisioned directory membership
- **444.** Where no directory is present, no TOML directory file signs the
  current user in; asked of the owner 2026-12-08: before the demo or after

- **446.** No Receive Location, Send Port or Party names whom to ask
- **447.** A Location names its own secret instead of its Party
- **448.** The System Tests' authority may sign for any name, and a tester trusts it
- **453.** Xmip conformant as a product: the Cyber Resilience Act's duties;
  first the owner's answer, a manufacturer's or a steward's
- **454.** No install in one step: the first node takes a build and three
  commands
- **455.** The cluster's authority is kept in three places
- **456.** No node is added to a machine that exists, or from the extension
- **457.** No node is removed: out of the cluster's file, uninstalled and
  archived
- **465.** An inbound attempt the machine's firewall drops is counted nowhere
- **566.** Secrets lie unwiped in memory in eight places
- **567.** Authorization by transport tells an address by a mechanism's name

Phase D of 2026-09-23 named two things no problem recorded until
2026-12-03: EDI acknowledgements and Party agreements (problem 279), and an
SBOM with the signed release (problem 280). What the Cyber Resilience Act
asks of Xmip as a product, its reporting duties among them, is gathered in
problem 453 since 2026-12-08, and the Product Liability Directive beside it
since 2026-12-09.

The phases' meaning, from 2026-09-23:

Rewritten 2026-09-23, and corrected to what is built on 2026-11-10. The
owner asked what Xmip needs against the competition; the answer, surveyed
that day with sources, is in `market-position.md` section 8. It sorts into
phases, and the phases are the order:

```text
B. One home each        problem 25's list; dead code deleted or wired
C. A node runs          item 1 below: whether a surface may run a node
                        (problem 20)
D. What a buyer checks  transformation (XSLT first: BizTalk maps are XSLT);
                        message search; EDI acknowledgements
                        and Party agreements; sign, encrypt, compress
                        (prepare); the OpenTelemetry exporter linked into
                        the service; a signed release with an SBOM (the
                        Cyber Resilience Act's reporting duties began
                        2026-09-11); BizTalk artifact import
```

Phase D's transformation and prepare: a node runs none of their standard
units (ADR-0066, amendment 2026-10-22), and CMS, JOSE and XSLT have no
engine (problems 50 to 53).

Phase D's BizTalk import has its home, `xmip-core-migrate`, mounted on
2026-11-28 with no code (problem 238), and a visual mapper none in the
surfaces; the owner decides each.

Carried from the order of 2026-09-05, by its numbers, where cited: item
1's question is problem 20; item 2 is problems 278 (its SSH cipher), 434
and 435; item 3 is problem 433; items 4 and 5 are problem 19:

```text
1. Run a node for real                 a surface's `xmip_start_v1` validates
                                       and plans a node and runs none
                                       (`runtime::start`); whether a surface
                                       may run one at all is problem 20
2. Protocol implementations            a second SSH cipher suite
                                       (`xmip-core-library-ssh` speaks
                                       `aes256-ctr` alone), `tls-unique`
                                       (ADR-0054: `tls-server-end-point` is
                                       the only channel type built), and
                                       peppol's SMP lookup
3. The three views and the exact scope a role from a real directory: which
                                       directory group means which role, the
                                       callers Kerberos and Active Directory
                                       prove, and the account behind an SSH
                                       key (ADR-0014, Reach) (ADR-0009,
                                       amendment 2026-10-06); the System Tests'
                                       directory is the fake
                                       `TesterDirectory`
4. Message search                      problem 19: finding a Message by a
                                       promoted property, its laid-out
                                       columns waiting on the owner
5. Cluster coordination and placement  problem 19: the consolidation the
                                       owner agreed on 2026-11-07, begun
                                       2026-11-13 — the cluster crate is
                                       Platform and its pure part built,
                                       membership through Xmip Storage
                                       built, persist on its Rotation, the
                                       sync plane moved into it, configure
                                       placing by it; left: [sync]
6. Cross-compilation                   what runs where is
                                       `doc/planning/compatibility.md`'s,
                                       which the owner keeps
7. Organization and second owner       problem 15, independent of all the above
```

## 4. After GA

The problems the register marks after GA follow those marked required, in
the order a round chooses. Problem 20, marked not needed, waits for the
owner to close it.

Two later business scenarios cover XML approval by several people before
CSV delivery to multiple destinations (problem 695) and collecting related
inputs from several sources before calling an API (problem 696).

After GA, recorded 2026-12-03: 282, `Start-XmipTest` tests the estate of
the folder it is started in; 283, Xmip's TLS offers one of the three hybrid
groups, and nothing signs post-quantum; 284, a test computer's copy keeps
the sender's modification times, so cargo builds stale. Recorded
2026-12-04: 288, Xmip cannot act for the sender toward a Kerberos service;
291, the SFTP far end answers a key query with a refusal. Recorded
2026-12-05: 293, a file an SFTP or FTP send could not remove stays where no
Receive Location of its node lists; 294, an SFTP or FTP Send Location cannot
write in a folder of its own. Recorded 2026-12-06 from decisions no
problem held: 435, a channel binding checked only as
`tls-server-end-point`; 437, nothing spawns a Xmip Host Subprocess; 438, a Send
Port configures retry alone; 439, the web host runs on the operator's
computer, never on the monitoring node; 440, a node serves no alive
listener.

Marked after GA on 2026-12-05: 84, two root service tests fail under heavy
load. Recorded 2026-12-06 by the speed round: 334, what a node favors moves
none of RocksDB's memory; 335, an idle node spends 3.5 ms of processor time
a second; 336, RocksDB checksums in software on x86-64. By the stream round:
337, a hand-over between several nodes on both its ends carries no measured
traffic. By the estate code review of 2026-12-06: 343, the System Tests wait
by polling for what they could be told; 352, ISO-TP keeps its own pace and
takes a first frame of any length; 353, CoAP remembers its last 64 answers
whatever their age; 354, a lease a receive holds is never extended; 358,
LoRaWAN frame counters live in memory; 361, a claimed file whose turn could
not be dropped is stranded; 362, a receive with no timeout blocks in accept
on macOS; 363, transport details; 372, two processes creating the
keychain's key at once lose a store; 373, a guard refused before its
attempt strands the guards before it; 377, SOAP, gRPC and an exported Work
Process read their answers short; 382, a distinguished name's text does not
survive a round trip; 383, smaller foundation and library findings; 386, a
stop that waits on a thread for good; 387, the act watch answers *asked*
before its act; 388, memory that grows without a bound; 389, a hand-on past
a missing Journey waits its lease unaudited; 390, tests that sleep for what
they assert; 391, each write to a watched file queues one inotify event;
394, a turn asked again after its answer was lost is refused; 398, a pause
admitted at a scope is audited as Execute though declined; 399, code nothing
calls; 401, Ctrl+C stops only `--follow`; 408, an audit record cut by its
fallback sink is reported kept; 409, the System Tests' result shows a
previous roll's verdicts as current; 413, a roll never sees its cluster's
process end; 414, headroom counts the run's own nodes as others' load; 415,
the System Tests' budgets pass a regression and fail a busy machine; 416, a
gate that does not see what it guards; 418, nodes of the Topology's
combined lane can stand on one another. By the workers the same day: 419,
every audited command builds the operator module and the runtime library on
a fresh clone; 420, from Git Bash, `Start-XmipTest -ComputerName` runs Git
Bash's own tar and ssh; 421, `Get-XmipTestStatus -ComputerName` exits with
code 7 and says nothing in a host that is not interactive. By the Mac's
round: 441, `Install-XmipPrerequisite` on Ubuntu 24.04 installs a git below
the floor; 442, RoundTrip's rounds over one in-process bus take each other's
frames. By the suite fold of 2026-12-08: 449, the Desktop check cannot
follow a roll on another computer. By the regulations round of
2026-12-08: 450, no Location, Party or node says whose jurisdiction it is
under; 451, no Location says that it reaches an AI system or carries its
output; 452, no Stream says the personal or patient data it carries. By the
formatting round of 2026-12-09: 459, Razor is not formatted; 460, SQL is
not formatted; 461, XML project files are not formatted. By the regulations
round of 2026-12-09: 462, no Location says that it signs, seals or validates
what crosses it; 463, a node reads no retention window; 464, no operator is
asked for a second factor. By the redo of the VS Code extension's
TypeScript, 2026-12-09: 657, the extension is loaded as many small files,
not one bundle; 660, some of the extension's requests answer an expected
refusal as an error.

## 5. Vision

A vision is a direction the owner has set that is larger than any one
problem. It is designed in a decision record of its own before it is built,
and the problems it brings join the register as they are recorded, and this
order by their mark: section 3's phases, or section 4.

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

And on 2026-12-28: *A live debugger is needed. Not like BizTalk, it only has
an Orchestration debugger. Xmip needs a debugger from Receive Location to
Send Location via a potential Work Process, through all the Subscriptions,
like a thread-enabled debugger, following Journeys.* *The debugger has to
have visualizers. Streams are hard to read for a human.* *The debugger should
be able to let the user view Message and Journey contexts, properties and
values.* *Use VS Code to visualize Xmip debugging. But debugging to its core
is C ABI, CLI and PowerShell.* *Xmip is not building code, so the debugger has
to be activated or deactivated. We do not want the debugger activated for
production or any environment unless a developer or operator activates it.*
*The debugger is activated for a cluster. Breakpoints are set, and the user
follows the Stream, the Message, the Work Process and the Streams through
Xmip.* *The Forgiving Floating Predictive Design and the Work Process (BPMN)
designers are closely tied to it, to get a good debugging experience.* Its
repository is to be named `xmip-core-debugger`.

A developer follows one Stream as it is received, becomes Messages, is
routed, runs through Work Processes and is sent, with what a real debugger
gives:

- **Breakpoints**, conditional on an Expression or on a hit count, and
  logpoints that write a line and stop nothing.
- **Step** over a step, into a Work Process or a Subscription's Messages, and
  out to the Journey; continue; or let the Message go.
- **The call stack**: where the Journey stands and how it got there.
- **Variables**: the Message's Context values and promoted properties, the
  Journey's own Context, its properties and their values, the
  Stream's content in its representation, and a Work Process Instance's
  values.
- **Threads**: each Journey is one. A Message that several Subscriptions take
  becomes a Journey for each, so the debugger lists them side by side, each
  with its own call stack and its own step, continue and stop, and follows
  every one to its Send Location. The Debug Adapter Protocol has threads, so
  every editor shows them in its own view.
- **Visualizers**: a stopped Stream or Message is shown as a person reads
  it, by its format, such as an XML document as a tree or an EDI interchange
  by its segments, and as its bytes on demand.
- **Watch** Expressions, evaluated at every stop, and a console that
  evaluates one on demand.
- **Set a value** in the Context or the Instance before continuing.

BizTalk's Orchestration Debugger and MuleSoft's Anypoint Studio debugger give
their developers much of this.

What it reuses, so that little is new (the owner, 2026-12-05: *Reuse is
good, when one can*):

- **The node and the C ABI.** Every act of debugging works from the CLI and
  PowerShell alone, with no editor; VS Code draws it and adds none of its
  own. The debugger is the node's: attaching, a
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
  Replay and Resume, and, once built, message search (open problem 19, in
  the phases above). A finished Journey can then be stepped through from
  its Audit and what was retained, as BizTalk's Orchestration Debugger
  reads a tracked instance.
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

**It is off until a person turns it on.** Xmip has no debug build to tell from
a release build, so the debugger is activated and deactivated on a running
installation, by a developer or an operator and in no other way. It is
activated for a cluster, so a breakpoint holds wherever the Journey is, and
the user follows it from node to node as one. The activation and the
breakpoints belong to the cluster, not to a node (the owner, 2026-12-28:
*yes, the breakpoints belong to the cluster*): a node that joins, or comes
back, has them before it takes its first Message, and one that was away as
the debugger was deactivated comes back with it off. In every
environment, production first, it is deactivated unless one of them activated
it, and while it is, nobody attaches and no breakpoint holds a Journey.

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

- Where a visualizer comes from: the Module that already reads the format,
  so that a new format brings its own and every editor and Xmip's own GUI
  show the same.
- Where a breakpoint may stand: a Receive Location, a Subscription, a step of
  a Work Process, a Send Port.
- What a breakpoint stops: one Journey while every other passes, so a node
  keeps its order and no other Message is held.
- What the call stack is in Xmip: the Journey's steps, a Work Process's
  scopes, and the Journeys a Message descends from.
- The ABI's debugging acts, which the adapter and every surface share, and
  how each editor's visualization and interaction, VS Code's beside the
  designers first, and Xmip's own GUI show a stopped Journey.
- Whether activating lasts past a restart of the whole cluster, and that it is
  audited, as deactivating is; what becomes of a Journey held as the debugger
  is deactivated; and that it costs a Message nothing while deactivated.
- Who may attach to which node, under which role, since a stopped Message
  holds a Party's data, and how a value set by hand is audited.

### The Operations tools together

The owner, 2026-12-28: *The Operations tools should interact and use each
other's strengths*; *and also use their strengths regarding debugging* (*The
Xmip Debugger*, above).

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
the cluster yet. ADR-0064's amendment of 2026-12-06 decides the first
drawing, the Forgiving Floating Predictive Design's canvas of `cluster.xmip`, which
the developer draws and drills into whether a node exists or not, and
section 2 takes it after the demo; this vision is what that canvas grows
into. A node's Node capabilities are words today. Whoever runs a node names in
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
Observer, lets just call it Observer*), each role granted for Xmip, a Xmip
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
  from the drawing and probes what is drawn: the Firewall & Proxy Quest
  every crossing a node makes or accepts, the Security Quest its identities
  and isolation, the Resilience Quest its single points of failure, the
  Dependency Quest how its integrations connect. A Quest probes a configuration, a node's or
  the cluster file, sliced for one node or, for the Security, Resilience
  and Dependency Quests, read whole (ADR-0072, amendment 2026-12-09), so it
  probes a changed or future node as readily as a current one; set beside
  what DSC's `test` finds on the machine, what the design says and what is
  there are drawn together.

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
  nothing, every role allowed to probe. The Firewall & Proxy and Security
  Reports, mandatory, are the first a drawing needs: the Firewall & Proxy
  Report sets every crossing each node makes or accepts, open or blocked,
  by the firewall its cluster's file names or the proxy settings beside it,
  and why, beside what Xmip attempted across it (ADR-0072, amendments
  2026-12-08 and 2026-12-10), and the Security Report reads the cluster
  file whole, as the Resilience and Dependency Reports do (amendment
  2026-12-09).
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
