# Xmip — Open Problems and Possible Solutions

Options per problem, with a lean. Nothing here is decided. The order the
problems are taken in is the queue, [`ROADMAP.md`](../../ROADMAP.md).

This is the register: what each open problem is, once. The order they are
taken in is `ROADMAP.md`'s, at the estate's root, and nowhere else (the
owner, 2026-12-06, agreeing to the register for what and the roadmap for
when). A decision recorded as decided and not built in an ADR is held by a
problem here, so that nothing to be done lives only in a record of why.

**A problem keeps its number for life.** The numbers are cited from outside
this file — ADR-0024 cites 18, ADR-0014 cites 16, ADR-0002 and
`allocation.toml` cite 19 — so renumbering would silently repoint a citation at
someone else's problem. Sections are ordered so the numbers ascend; they are
not renumbered to make them.

There is no problem 12, and nothing is missing. A renumbering pass moved its
subject to 14 and Succession to 15 while the register was still small enough
for that to be safe. It is not any more, which is what the paragraph above is
for.

**Resolved problems stay**, at the end, with what resolved them. A register
that deletes its answers cannot be told from one nobody has read.

**Every unresolved problem says what Xmip's first Linear release needs of
it**, in one line directly under its heading: `**At GA:** required.`,
`**At GA:** after GA.` or `**At GA:** not needed.`, then one sentence in a
user's terms: what a BizTalk Server or MuleSoft user moving to Xmip meets at
GA without it, why they can wait, or why the problem should be closed (the
owner, 2026-12-03: *For the rest do as you recommend*). A problem filed
carries its line from the start; a resolved problem carries none.
`test/OpenProblem.Test.ps1` holds both.

---

# Runtime safety

## 13. Nothing bounds a publication chain — **option A landed**

**At GA:** after GA. Neither BizTalk nor MuleSoft detects a publication loop at
all, and Xmip's depth ceiling already refuses one naming its Subscription and
Work Process; cycle detection and a budget can follow.

*Option A landed 2026-09-03 as ADR-0026. B and C stay open, which is what
the lean below said would happen.*

Every Journey carries a depth, a node configures a ceiling, and
`Journey::following` — the only way a chain grows — refuses the link that
would pass it, naming the Subscription and the Work Process rather than a
number. It was cheap because the chain did not exist yet: `following` was
called nowhere outside its own tests, so nothing publishes back into Xmip and
nothing can loop today. The bound shipped with the chain, exactly as the lean
said to do it.

What is still true below: a depth limit cannot tell a loop from a long
legitimate chain, cycle detection needs the chain persisted and cheap to walk,
and an execution budget needs traffic to measure. The trailing paragraph is
untouched by ADR-0026.

A Process may publish back into Xmip. A Subscription may start a Process. So a
Process that publishes a Message matching a Subscription that starts the same
Process is a loop. Before ADR-0026 the runtime had no depth limit, no cycle
detection and no execution budget; it now has the first of the three.

Recovered from `message-runtime-context.md` during the ADR-0020 consolidation,
2026-08-26, where it sat as two of six unanswered questions: how are
Subscription Instance chains bounded, and how are repeated publication chains
controlled. Neither was ever answered.

This is the classic way an integration platform takes itself down, and it does
it at three in the morning with a message that looked ordinary.

| option | effect |
|---|---|
| **A. Depth limit on the Subscription Instance chain** | simple, cheap, catches the direct case; a long legitimate chain and a loop look identical near the limit |
| **B. Cycle detection over artifact identities** | precise — the same Subscription firing twice for one lineage is the actual signal; needs the chain persisted and walked on every publication |
| **C. Execution budget per originating Message** | covers loops and runaway fan-out together, in one number an operator can reason about; the number is arbitrary until someone has production data |
| **D. Publication generation counter with a ceiling** | cheapest to implement, and it is A wearing a different name |

**Lean: A now, B later, C eventually.** A is one integer on the chain and can
ship with the chain itself. B is the correct answer and needs the chain to be
persisted and cheap to walk, which is a `xmip-core-persist` question. C is what
an operator actually wants — "this Message has cost enough" — but the budget
number is unguessable before there is traffic to measure.

Whichever wins, the failure must name the cycle, not just refuse: the operator
needs the Subscription and the Process that formed the loop, or they are
reading configuration files at three in the morning.

**Also unanswered from the same document**, and smaller: what exactly is
preserved, what exactly is recovered, the canonical representation of Message
content at each lifecycle stage, and whether a Message Contract is a first-class
Artifact Definition or a module-provided validation capability.

---

# Governance

## 15. Succession

**At GA:** after GA. A moving user's Messages and operators meet nothing of it;
a buyer's procurement may ask who succeeds one personal account, which problem
274, where Xmip lives at GA, answers in part.

AGPL protects the code. The name, the GitHub account, the manifest registry and conformance
have no successor. Everything currently depends on one personal account.

| option | effect | cost |
|---|---|---|
| **A. Move to a GitHub organization, add a second owner** | survives one person stopping | an afternoon |
| **B. DCO on contributions** | clean provenance for a future transfer | a file and a CI check |
| **C. Register the trademark** | protects the name specifically | money, jurisdiction-by-jurisdiction |
| **D. Written statement of intent** | says what should happen; not binding alone | an hour |

**Lean: A first, then B.** An organization with two owners is the single cheapest thing that
changes the outcome if you stop — everything else protects assets that an organization is
already holding. C matters only once someone else wants the name.

## 622. A style report asserts that a count is at least zero

**At GA:** after GA. Nothing a user meets depends on it: it is the estate's
own style test.

Found 2026-12-09 by the PowerShell redo: `test/Xmip.Style.Test.ps1`'s report
of the functions over 35 lines ends in `$script:Finding.Count |
Should-BeGreaterThanOrEqual 0`, which no count fails, though the comment above
it says an empty report means the walk broke. Options: **A.** count the
functions the walk measured and assert more than none, which is what the
comment means and keeps the report a report; **B.** drop the assertion and say
the test only prints. **Lean: A.**

---

# Capabilities

## 16. Can a Receive Location bind to a discovered endpoint?

**At GA:** after GA. Neither BizTalk nor MuleSoft binds a receive endpoint to a
device found by discovery, so a moving user configures fixed addresses as they
do today.

**Not a filing question.** `mdns`, `ssdp`, `dns` and `dhcp` are transports and
that is settled — `repository-model.md` section 5 explains why what a Stream
carries does not decide which capability moves it. Receiving an mDNS
announcement as a Stream that becomes a Message is transport, plainly.

The open question is the other feature, which uses the same protocols and is
not transport at all: **the runtime using discovery to find an endpoint and
bind a Receive Location to it.**

Today a Receive Location is configured with an address. On an edge or
industrial node the address is frequently not knowable in advance — the PLC,
the camera, the sensor gateway appears on the network and announces itself.
Configuration that requires a fixed address cannot express that.

| option | effect |
|---|---|
| **A. Nothing. Addresses stay static** | works for every estate where someone can write the address down. Rules out the edge case Xmip explicitly targets |
| **B. A Receive Location may declare a discovery predicate instead of an address** | *bind to whatever announces service type `_opcua._tcp` on this subnet*. Expressive, and it makes the set of Receive Location Instances change at runtime |
| **C. Discovery produces Messages; a Process creates the binding** | uses only what exists — an mDNS announcement is a Message, a Process reacts. No new configuration model, and the estate becomes self-modifying, which is worse |

**Lean: B, and it is a decision record when it happens.** It changes what a
Definition means: today a Receive Location Definition yields a known set of
Instances at startup, and under B the set is discovered and mutable. That
touches the Definition and Instance model in `runtime-model.md` section 21, the
execution tree built at startup in ADR-0018, and identity — an endpoint that
announced itself has claimed nothing, so ADR-0022's classes apply as
`anonymous` until something proves otherwise.

C deserves naming because it will look attractive: it needs no new concepts.
That is exactly its problem — an estate that reconfigures itself through its own
message flow has no configuration anyone can read.

---

# Carried in from must-remember.md

## 19. What `must-remember.md` still knew when it was retired

**At GA:** required. A BizTalk administrator queries tracked messages and opens
their bodies in the Administration Console; no Xmip surface finds a Message by
a promoted property or shows its body.

Carried in on 2026-08-30, when that file was deleted. Most of it had gone
false — it said the submodules were planned when 43 were real, that no module
loading existed when ADR-0025 had landed, that no identity implementation
existed when the three gates did. A next-steps list that is mostly wrong is
worse than none, because it is trusted exactly when nobody is checking.

Three of its items are still open, and this register is where they belong:

- **Message search.** Finding a Message by a promoted
  property is not built: the laid-out columns a search reads wait on the
  owner (`deployment-model.md`, *Proposed 2026-10-09: laid-out columns, in
  the clear*; the amendment drafted for ADR-0063).
- **Cluster coordination.** The consolidation the owner agreed on
  2026-11-07: the cluster code moved from Foundation to Platform, where it
  runs the sync plane, the protocol between nodes (ADR-0067); placement by
  a node's stages; and membership through Xmip Storage. One Rotation for
  Storage's round robin and placement is the assistant's, told to the
  owner the same day. **Begun 2026-11-13:** `xmip-core-cluster` is Platform
  at `module/platform/cluster`, its pure part built — the members moved
  from `xmip-core-event`, placement over `node::Requirement` and
  `Capability::satisfies`, refusing what no node satisfies, and the one
  Rotation — and `test/Layer.Test.ps1` holds the layers (ADR-0058 and
  ADR-0056, amendments 2026-11-13). **Membership through Xmip Storage is
  built the same day:** each node writes its row of the `membership`
  table as it starts and stops in order, follows the members through
  Xmip Storage's wait, implements `xcluster::Membership` over them, and
  flags a save not its peers' (ADR-0056, amendment 2026-11-13). **Also
  built the same day:** persist's Storage client turns on the Rotation, and
  the sync plane is the cluster's behind `sync`, its bounds `[tuning]`
  keys, and Event delivery with it behind `delivery` — the hub, its
  subscribers, an operator's acts, the forwarder and the Event link's
  conversation — `xmip-core-event` keeping what an Event is and running
  nothing (ADR-0058, ADR-0065 and ADR-0067, amendments 2026-11-13). Left:
  `[sync]`, read by a node that then joins the plane; `configure` places
  its work through it since 2026-11-13 (`placed.rs`).
- **A typed configuration loader.** The surfaces' library carries every
  transport's declaration and no contract's (problem 48), which is what
  remains. **The
  reading resolved 2026-11-17:** what the estate's PowerShell reads and
  writes of a configuration Xmip runs — a cluster's `cluster.xmip`, a node's
  document — is read by `configure`, the runtime's one reader, through the
  operator module (`Read-XmipConfiguration`, `xmip_operate.h` section 27),
  as every .NET surface's documents are; its own manifests stay on
  `Read-XmipToml` and PSToml, by decision (problem 25, row u; ADR-0031,
  amendment 2026-11-17).

---

# The operator surfaces

## 20. An operator session is a Host Service, and nobody has said which

**At GA:** not needed. Close it: every surface operates a node through the
node's operate listener and holds no runtime state, option C in effect, so no
operator session sits beside a node's identity contexts.

ADR-0014's amendment of 2026-08-26 made every operator surface a client of
the ABI, loaded in-process. So a PowerShell session calling it holds runtime
state, which makes it a Host Service — and ADR-0022 clause 3 says different
identity contexts must not share one.

The amendment recorded this in one sentence and left it: *that needs settling
before anything ships*. It was never filed here, so the register did not carry
it while two records were written on top of it. ADR-0027 adds a second reason
and settles nothing.

An operator is a person with a Kerberos ticket, or a service account, or a
shared secret in a script. The node they are operating runs identity contexts
of its own. Whether the session may sit beside them is exactly the question
ADR-0022 exists to answer, and it does not answer this one.

| option | effect |
|---|---|
| **A. The session is its own identity context, always isolated** | simple, and honest about what a session is; an operator surface can never run inside a Host Service, so a local GUI is a separate process |
| **B. The session inherits the context it authenticated as** | matches what an operator expects; makes co-residency depend on who is logged in, which is the property ADR-0022 says must be derived and never configured |
| **C. The surface holds no runtime state; it talks to the Xmip Service** | dissolves the question by reversing the amendment, and reintroduces the chokepoint the amendment removed |

**Lean: A, and it is close.** ADR-0022 derives a class from *how an identity is
proven*, and a session proves the operator, not the node. B is what people will
assume and it makes an isolation rule depend on a login. C is the one to argue
about properly, because it is the only one that questions the amendment rather
than working under it.

## 21. Packaging does not cover a surface that ships native libraries

**At GA:** required. BizTalk's administration tools install on an
administrator's workstation, while Xmip's packages carry no PowerShell module
or Operation Desktop with the native library each needs.

The .NET surfaces P/Invoke a C ABI, so `powershell` and `gui` carry native
libraries per platform and per architecture — Windows, Linux, macOS, x64 and
arm64, and arm64 is not optional under ADR-0015.

ADR-0015 packages the **node**: MSI through winget, `.deb` and `.rpm`, an OCI
image, a portable archive. A PowerShell module is none of those. It is
installed from a gallery or a file share, by someone who is not installing
Xmip, onto a machine that may not have it.

Recorded by ADR-0014's amendment in one line — *ADR-0015 packages the node and
does not yet cover a PowerShell module shipping native binaries* — and filed
here on 2026-09-03, with the other two consequences it left loose.

| option | effect |
|---|---|
| **A. One module carrying every runtime identifier** | one artifact, works offline, and every operator downloads five platforms to use one |
| **B. A meta-module with per-platform packages** | what .NET tooling already does; needs a gallery that resolves them, which an air-gapped estate does not have |
| **C. The surface requires a local Xmip install and loads its libraries** | nothing to package; makes the PowerShell module useless on an administrator workstation, which is where it is most wanted |

**Lean: A, revisit if size becomes real.** Air gaps are a stated target and B
fails them. C is the tidiest and it defeats the point: an operator surface that
only runs on the server is a shell prompt with extra steps.

## 22. Nothing starts Xmip on a device

**At GA:** after GA. Neither BizTalk nor MuleSoft runs on a microcontroller,
and service managers on Windows, Linux and macOS already start a node, so a
board's reset and watchdog can wait.

`deployment-model.md` section 6 says the installer registers the Xmip Service
**where services exist**, and section 8 says a configured node has the service
**registered and running where services are supported**. Both sentences are
carefully true and neither says what happens where they do not.

A Meadow-class board has no service manager. There is no SCM, no systemd, no
launchd — the runtime *is* what the board runs, and it is entered from reset
rather than started by anything. ADR-0018 gives the Xmip Service nine startup
phases and a supervisor that registers and deregisters Host Services by name,
and on a microcontroller there is nobody to register with and nobody to
supervise it in turn.

Filed 2026-09-03, when `registration.rs` landed and had to name the case it
does not handle. `ServiceManager::None` is that name. The three platforms
that do have a service manager are answered; this is the fourth deployment
target the owner named — cloud, on-prem, computer, device — and it is the one
with no answer.

| option | effect |
|---|---|
| **A. The runtime is the entry point; supervision is the hardware watchdog** | honest about the platform: reset is the only restart a board has. Host Services stop being separate processes and become tasks, so ADR-0018 clause 3 means something different here than on a server |
| **B. A tiny supervisor task inside the firmware** | keeps ADR-0018 shape — something registers and restarts the rest — at the cost of writing a scheduler Xmip does not otherwise need |
| **C. Devices run the purpose-compiled runtime and no Service concept at all** | `deployment-model.md` section 2 already has the purpose-compiled runtime, and this says the Service is a server idea. Cleanest, and it makes one word mean two things across the range |

**Lean: A, and it needs ADR-0018 amended rather than reinterpreted.** The
watchdog is what actually restarts a stuck board and pretending otherwise buys
nothing. What A costs is that *Host Service* stops meaning a registered
operating system service and starts meaning a supervised unit of work, which
is a terminology change and terminology.md does not permit that quietly.

C is the tempting one and should be resisted for the reason the deployment
model already gives: **the runtime semantics are identical on all of them.**
A device that has no Service has different semantics, not fewer modules.

Since 2026-10-13 the packages register through `xmip-service --install`
(ADR-0015, amendment 2026-10-13), which refuses where `ServiceManager::None`
holds; it answers nothing here.

---

## 24. There is no serial bus, so no serial protocol is proved on one — **option A landed**

**At GA:** after GA. M-Bus, HART and CAN buses are no BizTalk adapter or
MuleSoft connector, and the bus in process and Linux's pseudo-terminal prove
them already; com0com on Windows can wait.

*Option A landed 2026-09-24, on the owner's "get it done":
`serial::bus::Bus`, an in-process multi-drop bus with addressed devices,
silence, collision, turnaround, unsolicited frames, a lost character and a
break condition. M-Bus meters and HART field devices are devices on it, two of
each proved on one bus; their stand-in lines are gone. The frame line both
declared for themselves is one trait, `transport::line::Line`, in the
capability they share (ADR-0044), and wireless M-Bus uses it too. A serial
port reads a protocol's frames by the length the protocol says
(`Framing::Measured`), so a real port and the bus are the same boundary. Two
of the four riders named below are not on a serial line: DNP3 is implemented
over TCP only, and WirelessHART is radio with a time-slotted `Radio` of its
own. Option C, a real port behind com0com or a pty, stays open. From
2026-11-15 the port is handed in (`serial::Opens`) and the loopback line is a
port of that kind, so the port's own paths — kept open between a write and a
read, each read's wait set on it, a read that times out with nothing being
nothing arrived — are what the tests drive; the driver is still C's to prove.
The same day the bus became a bus on a real port too: a device has one port
per node, shared by every Location naming its path (`transport::Sharing`,
handed in by the node), each exchange holding it from transmit through
receive, so several meters on one multi-drop line are each a Location
(ADR-0064, amendment 2026-11-15). The two left open by it were decided by
the owner the same day: M-Bus keeps its frame count bit per meter, with the
port, so two Locations on one meter alternate one bit; and a receive holds
the port only while a frame arrives, waiting for its first byte on the
port's watch holding nothing — `poll` on Unix, `WaitCommEvent` on Windows,
where the serial technology now opens the port itself for overlapped I/O,
as `serialport` opens it for synchronous I/O, on which a wait held every
write, each operation waited for by net's one overlapped wait. The Unix path
is proved on a pseudo-terminal pair in the Linux guest; the calls to Windows
are proved to compile and to refuse a port no box has, and on a device they
are C's to prove too.*

*The same day the CAN bus followed, into the SDK as `sdk::broadcast`, a
medium every node hears: every other node gets each frame, the sender does
not, and a frame nobody hears is not acknowledged. The CAN riders had faked one
bus with two one-way queues per exchange; each party is a node on one bus now.
What it showed at once: ISO-TP takes any frame that arrives, and so UDS and
OBD-II above it would read another node's traffic on a bus that carried any.
CANopen filters by identifier and J1939 parses it. ISO-TP filtering by the
peer's identifier is open.*

The owner, 2026-09-20: *I guess Xmip is missing a serial bus simulator to test
serial transport protocols.* He is right, and the shape of what is missing is
sharper than the guess.

**What exists.** `SerialTransport::loopback()` is a line, not a bus. Its
`round` is `round_in_order` — write the frame, then read it back, one thread,
no second party. It proves framing: delimited frames end at the delimiter, a
fixed frame is exactly its length, a partial match inside a payload is not a
frame boundary. That is real and it is all of it. The `serialport` crate is
behind the `port` feature and nothing in any test opens a port.

**What rides on it.** Four technologies declare `xmip-core-transport-serial`:
`dnp3`, `m-bus`, `hart` and `wireless-hart` through `hart`. Each stood up its
own device stand-in on top of that line — `m-bus/src/loopback.rs` has a
loopback meter, `hart/src/loopback.rs` a loopback field device. This is the
same duplication `transport/.src/loopback.rs` was written to end one level up,
where the dance had been written in the System Tests *forty-two times over*
(ADR-0051). It has reappeared below, per protocol, unremarked.

**What none of them can prove.** A serial bus is multi-drop: several devices
on one pair of wires, each with an address, a master that polls one of them,
and turnaround between the two directions. M-Bus addresses a primary; HART
addresses a polling address; DNP3 carries a link-layer source and destination.
Against a line that echoes, every one of those is written and none is
exercised — nothing can show that a device at the wrong address stays silent,
that a second device does not answer over the first, or that a master that
polls before turnaround reads its own frame back. The line cannot lose a
character, hold a break condition or run at the wrong baud either, so the
error paths a field bus exists to survive are unreached.

**The shape already exists in the estate.** `can-bus` did this properly:
`Loopback` there is an in-process *bus* held behind `Arc<dyn Bus>`, with
`CanTransport` a participant on it and the bus a thing in its own right. Three
technologies — `j1939`, `obd-ii` and `uds` through `iso-tp` — sit on it. A
serial bus would be the same object: an addressed multi-drop line in
`xmip-core-transport-serial`, with `SerialTransport` a party on it and the
present echo kept as the one-party case.

| option | effect |
|---|---|
| **A. A multi-drop bus in `serial`, modeled on `can-bus`'s** | the four riders drop their own stand-ins and gain addressing, silence and turnaround; the pattern is proved and the parallel is exact |
| **B. Leave the per-protocol stand-ins and add addressing to each** | four places to keep true, which is the duplication ADR-0051 named |
| **C. A real port behind `com0com` or a pty** | proves the driver, needs a machine set up for it, and cannot run in the gate — a later addition, not the first one |

**Lean: A**, with C named as what it does not replace: a bus in process proves
the protocol, never the port. Filed 2026-09-20 on the owner's observation,
verified the same hour.

---

*Option C in part, 2026-11-25:* a real port is driven through a pseudo-terminal, serial's `terminal::Terminal`, and serial, M-Bus, HART and IO-Link Send Locations are proven through a node on Linux; com0com on Windows stays open. On 2026-11-27 wireless M-Bus joined them: its air is a receiver stick on a serial port, framed by SLIP (`Framing::Slip`), and a node's Send Location is proven through the stick its crate stands on the pair (ADR-0015, amendment 2026-11-27; open problem 218).

## 590. The MAUI heads still need platform launch checks and an iOS build

**At GA:** required. Xmip Operations ships on Windows, Android and iOS from
them.

Found 2026-12-10 finishing the .NET redo (ADR-0014, amendment 2026-12-09).
`Xmip.Operations` targets `net11.0-windows10.0.19041.0`, `net11.0-android`
and, on a Mac, `net11.0-ios`, and no computer the redo built on has the MAUI
workload: the Linux test computer and the WSL guest have none, and the
owner's Windows computer builds nothing since 2026-12-02. What
`Xmip.Operations.Test` compiles by link — `CngKeeper` and the status icon
and light — is built and passes; the rest is not: the start-up of each head, the Android and iOS keepers, the
pages the test does not link, and the project file itself, which now reads
the estate root's build settings and central package versions. Its
`packages.lock.json` is still the one written before the redo, and runtime
async stays off for the three platform targets, since none has been proven.

Progress, 2026-12-14: Windows and Android build with Runtime Async explicitly
enabled in the root `Directory.Build.props`, with no warnings or errors.
MSBuild's evaluated `Features` contains `runtime-async=on` for both targets.
The shared GUI's 228 tests pass, including stopping a regulation batch after
its current native probe completes. The earlier account above describes the
gap found during the redo; it no longer describes these two targets' builds.
The shared tests also pass on Linux and macOS: 228 GUI tests and 12 desktop
component tests on each. On the Mac these ran directly, because the module
runner skips the GUI module when the Android NDK is absent; that skipped
run is not counted as evidence for the shared tests. The Mac tests ran on
15.8.3 before the OS upgrade; they have not been repeated on 26.7.3.

The Mac initially checked on 2026-12-14 ran macOS 15.8.3. It has since been
upgraded to macOS 26.7.3, with MacHyperVSupport 1.0.0 verified after reboot,
a full pre-upgrade recovery export, SDK 11.0.101 and the `maui-ios` workload
set 11.0.101.1 installed. Xcode is still absent. The .NET 11 iOS release
requires Xcode 27.2. The OS upgrade meets its macOS floor, but the VM is
Intel: Xcode 27 only installs and runs on Apple silicon
([Xcode 27 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes)).
XMIP-MAC01 therefore cannot build this iOS head with the current toolchain.
A paid Apple Developer membership is not the blocker: Apple permits Xcode
downloads with a free Apple Account
([Xcode resources](https://developer.apple.com/xcode/resources/)).

Needed: use an Apple-silicon Mac with Xcode 27.2, build and test the iOS
head, and enable Runtime Async there when its build and tests pass. Launch
and exercise each head on its platform; the shared GUI tests do not prove
the native hosts' start-up.

## 621. The operator module names powershell.toml where its runtime library is missing

**At GA:** after GA. An installed Xmip carries its runtime library beside the
module, so only a clone where none was built meets the wrong words.

Found 2026-12-09 by the PowerShell redo: importing `Xmip.PowerShell` where no
runtime library is built and `XMIP_RUNTIME_LIBRARY` names none fails at the
module's first read of `powershell.toml` (`ModuleAudit.Watch`, through
`TomlDocument.Read`), which needs the library, so the error sends its reader
to a file that is there and well formed. A landing builds the library first
and names it, which is why none has met it. Needed: the import refused in
words that name the missing library and `Build-XmipRuntimeLibrary`, which
makes it, before anything is read; a test that imports with none.

# Consolidation

## 25. The estate still says one thing in several places

**At GA:** required. A team that watches BizTalk through SCOM or Mule through
Anypoint Monitoring finds xmip-service links neither the OTLP nor the
Prometheus exporter; the other open rows can wait.

The owner, 2026-09-23: *Let's consolidate, refactor and re-engineer if needed.
Look at competition, what do we need for Xmip.* Four read-only audits that day,
each finding checked in the code before it was written here. The 2026-09-22
list of homes was **a third done**: of its 32 items, 7 done, 10 partial, 15 not
started, and every adapter written that day to save call-site edits still in
place. `xmip-core-library-codec` is described in the manifest as holding hex,
base64, checksums, cursors, varints, civil dates and lexers; it holds XML
escaping and nothing else.

**Copies that behave differently — bugs, first:**

| # | Concept | Where it diverges | One home |
|---|---|---|---|
| a | A Journey across a restart | `persist::DurableJourneyState` dropped `previous_journey_id`, `cause`, `depth` and entries, so a recovered Journey restarted its chain depth at zero and loop protection was off | **Resolved 2026-09-24:** persist stores `journey::Journey` whole, and a test writes and reads one two links deep |
| b | A node's configuration | modeled four times: two trees in `configure`, a subset in `runtime/execution_tree.rs`, and the editor's own in C#, which defaults a location's `start` and `transport` where the runtime requires them, never unescapes, and matches keys by prefix | **Resolved 2026-09-24:** `configure::XmipConfigurationDocument` is the one model; the runtime's execution tree is built from it and the second tree and the runtime's startup types are gone; the desktop editor edits the document's syntax tree through `TomlDocument`, keeping comments and layout, matching keys whole, adding no `start` or `transport`, and takes its only verdict from `xmip_validate_v1`; a Work Process's lists default to empty (ADR-0031, amendment 2026-09-24) |
| c | Protocol Buffers wire rules | contract refused groups and checked only field 0; message accepted groups and capped the field number | **Resolved 2026-09-24:** one walk, `message::protobuf`, with the encoders beside it; the contract checks the schema over it, tag before value |
| d | CSV | contract split on lines, refused a quoted line break and took a quote anywhere as opening one; message follows RFC 4180 | **Resolved 2026-09-24:** the contract reads `message::record`, and refuses a NUL byte as the shape does |
| e | A path lexer | FHIRPath and the predicate language consume whitespace as one byte and panic on U+00A0 | **Resolved 2026-09-24:** `codec::char_reader::CharReader` is the one character reader, every position on a character boundary; the FHIRPath, predicate, JSONPath, GraphQL, SQL-contract, proto and SQL-archive lexers read through it, each tested with U+00A0, U+3000 and non-ASCII names and strings |
| f | TOML string quoting | the node declaration escapes three characters; archive's copy escapes all | **Resolved 2026-09-24:** `codec::toml::{quote, unquote}` is the one TOML basic string, every control character escaped; the node's declaration and the file archive's sidecar use it, and the archive now reads a quoted key holding `=` |
| g | msmq over https | always writes `http://`; its `tls` feature does nothing | **Resolved 2026-09-24:** msmq sends through `http::endpoint` as as2, as4 and webdav do; `msmqs://`, `https://` and `DIRECT=HTTPS://` queues go over the one TLS behind `tls`, are refused rather than sent in the clear without it, and a test holds both |
| h | A null context value | route's `X` reads null as present, `context:X` as absent | **Resolved 2026-09-24:** `route::routable`, beside `text_of`, is the one reading; `X`, `context:X`, `header:`, `party:`, `regex:` and `content:` read a missing value and a Null as absent and refuse bytes, a test holds both spellings, and ADR-0046 records the owner's ruling |
| i | A node's capability | parsed three ways: System Tests and PowerShell refuse an unknown word, the surface drops it silently and is case-sensitive | **Resolved 2026-09-24:** `node::Stage::declared` is the one parse and `Stage::WORDS` the one word list, exact lowercase only (the owner, 2026-09-24); the runtime's library forwards both (`xmip_stage_words_v1`, `xmip_stage_declared_v1`, `xmip_operate.h` section 7), `Xmip.Surface` and the script module call them through the operator module, and no copy is kept anywhere (ADR-0056, amendment 2026-09-24, corrected the same day; ADR-0052). Since 2026-10-01 a node declares its roles instead, `node::NodeRole::declared` the one parse, forwarded as `xmip_role_declared_v1` (ADR-0056, amendment 2026-10-01). |
| j | A health color | `SegmentRender.Traffic` maps Paused yellow and Holding red, the prompt grey and orange | **Resolved 2026-09-24:** the prompt paints `English.Color`'s name in posh-git's palette (`SegmentRender.Paint`); `Traffic` holds no table of its own and `PromptMonitor.Paint` is gone (ADR-0041, clarified) |
| k | Scope containment | `observe` compares text, `ScopeTree` strips scheme and authority first | **Resolved 2026-09-24:** `observe::Scope` is the one implementation of containment and a scope's parts; the runtime's library forwards it (`xmip_scope_contains_v1`, `xmip_scope_parts_v1`) and `ScopeTree` calls it, so the snapshot and every surface answer by one rule; the two-writer ruling and `scope-vector.xmip` are struck by the owner (ADR-0052, amendments 2026-09-24) |
| l | Landing a pin | `Publish-XmipPin` checked only the push, so a failed commit followed by an empty push reported success | **Resolved 2026-09-23:** `Invoke-XmipGit` is the one way the module runs git, and a test refuses any other |
| m | Reading TOML in PowerShell | three readers assume one of the two shapes PSToml has returned | **Resolved 2026-09-24:** every reader goes through `Get-TomlValue`, `Get-XmipDeclaredText` is gone, and `test/Toml.Test.ps1` holds the readers on both shapes and refuses a reader that asks for one |
| n | Promotion at arrival | `runtime/src/arrival.rs` routes with `Promoted::from_context` rather than `route::promote`, so in a running node bytes under a bare `X` decline as nothing promoted instead of being refused, and no prefixed property (`header:`, `party:`, ...) is read at arrival | **Resolved 2026-09-25:** arrival promotes every name its Subscriptions' filters use through `route::Gathering`, compiled once with the Runtime, before the Journey opens; a Null is absent, and bytes under a bare `X` or a prefix no loaded technology provides refuse the Message (`Refused::Promotion`), and the runtime's tests hold a bare `X` of bytes, a Null and `party:sender` read at arrival (ADR-0046) |
| p | The operator surfaces' rules | the CLI and `Xmip.PowerShell` each wrote which surface to read, the runtime override, wildcard selection, the acts, the validation verdict, status meaning, the ABI boundaries, probe conformance and the mood, figure and nothing-at wording; five of them disagreed (the cmdlets took scopes literally, never used the discovery rule, reported one boundary, never judged a probe, and said `Unknown` where the CLI said `unknown`) | **Resolved 2026-09-24** (the owner: *CLI and PowerShell shall share*; *code shall be uniquely placed*): each rule is written once — in its Rust crate where the runtime owns it (scope, stage, mood word and color, worst-first order, called through `xmip_operate.h` section 7), else in `Xmip.Abi` or `Xmip.Surface` — and tested there; the cmdlets take `-Remote`, `-Snapshot`, an optional `-Library` and wildcard scopes as the executable does, and the script module loads the operator module and keeps no capability words, snapshot reader or mood ranking of its own (ADR-0052, amendments 2026-09-24) |
| q | Where a node sits in a scope | `ScopeTree.Node` takes segment 0, so the Monitor's rows name the cluster as a record's node, and the prompt's `SegmentRender.At` reads the literal `node` segment itself: the scope's shape known in two surfaces (found 2026-09-25) | **Resolved 2026-09-25:** `observe::Scope::node` and `Scope::stage` are the one reading — the node the segment after the `node` marker beneath the cluster, never the cluster, the stage the first stage word beneath it — forwarded as `xmip_scope_node_v1` (`xmip_operate.h` section 7) and bound once in `RuntimeRules.Node`; `ScopeTree.Node`, `ScopeTree.Stage`, `ScopeIndex` and the prompt's `SegmentRender.At` call it, and a Monitor row names the node, not the cluster (ADR-0027, ADR-0052, amendments 2026-09-25) |
| r | Headers into the Message Context | `<protocol>.header.<name>` is one name (`context::property::header`, case folded per protocol), but `transport::Arrived` carries only an origin and bytes, so no header reaches a Message | **Resolved 2026-10-08:** a transport hands the headers it received with `transport::Arrived` (`transport::Headers`, under the protocol's word) and writes into no context; the runtime writes each into the Message Context once, at arrival, as `<protocol>.header.<name>` through `context::property::header`, case folded where the protocol folds it (`arrival::identity_context`; ADR-0046, amendment 2026-09-25, later) |
| s | Tests that fail under load | google-pub-sub's brim (10 MiB in a debug build against a 2 s loopback timeout), the System Tests' `cluster::a_silent_node_is_restarted_and_the_restart_is_a_yellow` and `low_latency::spikes_push_a_pair_over_its_budget` fail when the machine is busy and pass alone; they stopped two landings on 2026-09-25 | a test judges what it tests, not the machine's speed: a deadline scaled to the payload or measured from the work itself, never a wall-clock guess |
| t | Slow where it should not be | Xmip's own, the Rust: a brutal node's first round far past 10 s (the millisecond rule, CONTRIBUTING). The estate's tooling: Xmip.Core takes 11 minutes idle, `EstateMap.Test.ps1` 104 s idle and 1,170 s under load, `Dependency.Test.ps1` 104 s, `Start-XmipTest` 2.5 to 4.8 s to return, importing the module seconds (PSToml); `transport::socket::accept_tcp` with a timeout sleeps 2 ms between polls, adding up to 2 ms to every bounded accept (found 2026-09-26) | the Rust measured and fixed to the millisecond rule; the tooling made quick enough that a developer does not wait on it — the owner, 2026-09-26: *CLI, PowerShell and Web operation tools are built on .NET for the tooling and ease of development* |
| u | Xmip's tools not using Xmip | the .NET surfaces use the platform's TLS (problem 29 step 6); the .NET side reads TOML with Tomlyn and the PowerShell module with PSToml, where `configure` and `codec` are Xmip's; the web host serves HTTP with Kestrel where `net::http` and `net::http2` are Xmip's | the owner, 2026-09-26: *Xmip shall use its own tool chain, dogfooding as much as possible* (CONTRIBUTING) — each moved onto Xmip's own implementation through the runtime's library, or its reason recorded. **TOML resolved 2026-11-17:** every TOML read or write .NET makes crosses `xmip_operate.h` section 27 to `configure::document`, the runtime's one reader, and Tomlyn is deleted (`TomlDocument`, `TomlConfigurationSource`; ADR-0052 and ADR-0031, amendments 2026-11-17); the estate's PowerShell reads and writes a configuration Xmip runs — a cluster's `cluster.xmip`, a node's document — the same way over the operator module (`Read-XmipConfiguration`). **PSToml stays, by decision** (the placement plan of 2026-11-13): for the estate's own files alone — its manifests (`architecture.toml`, `allocation.toml`, `prerequisite.toml`), its run and build records, its profiles, sites and deployment environments, through `Read-XmipToml` — since the tool that builds the runtime reads them and cannot need the runtime to. TLS and Kestrel remain open. |
| v | Observation lags, or never arrives | what a node observes reaches the surfaces as a TOML publication written once per round, re-read and re-parsed; and in the runtime itself `start_published` (`runtime/src/start.rs`) publishes once, at start, while Receive, Work Process and Send never call `record_count` (outside tests it is called only in `ffi/operate.rs`'s fixtures) — so nothing a node does after it starts reaches an operator, a surface or an exporter (found 2026-09-26 building OTLP and Prometheus) | the owner, 2026-09-26: *everything — stream, message, receive, process, send, observe, event — has to be near, very near real time* (CONTRIBUTING) — every Receive, Work Process and Send outcome records its figure as it happens, the runtime publishes on change to the surfaces' change feed and to observe's exporters (`offer(Arc<Snapshot>)`, measured at a lock and a handle), and a file written per round becomes a record, not the channel |
| w | A host and its port | split by hand in seven places beside `net::authority`, which reads an IPv6 literal in its brackets: `configure/src/cluster.rs`, lines 170 to 172, keeps the brackets on the host it compares with a node's name; `configure/src/storage.rs`, lines 155 to 166, refuses an IPv6 address out of brackets, and `configure/src/placed.rs`, lines 319 to 327, brackets one; `cluster/src/sync/upstream.rs`, lines 99 to 103, `persist/.src/storage/client/node.rs`, lines 50 to 58, `persist/.src/storage/standby/finding.rs`, lines 309 to 313, and `runtime/src/plane/line.rs`, lines 269 to 277, trim brackets they never check are closed (found 2026-12-06, the estate code review) | `net::authority::parse` and `host_of`, called by every one |
| x | A body's length | `net::http::body` takes `Content-Length` as digits alone and refuses two that disagree (`net/src/http/body.rs`, lines 94 to 104); the JSON-RPC framing of the language server and `xmip mcp` (`net/src/rpc/content_length.rs`, lines 40 to 43), HTTP/2's check of a request (`net/src/http2/message.rs`, lines 115 and 116) and a signed request (`net/src/http/signing.rs`, lines 60 to 64) each parse it again by Rust's integer reading, which takes `+5`, and the framing keeps the last of two (found 2026-12-06, the estate code review) | one reading, `net::http::body`'s, which the others call |
| y | Whether a database's refusal may pass on a second attempt | its SQLSTATE class read three times, each with a set of its own: `08` and `40` for MariaDB (`library/mariadb/src/client.rs`, line 324), `08`, `40`, `53` and `57` for PostgreSQL (`library/postgresql/src/client.rs`, line 169), `08`, `40` and `57` for DB2 (`transport/db2/src/sqlca.rs`, line 159) (found 2026-12-06, the estate code review) | one reading of SQLSTATE's classes in `xmip-core-library-sql` |
| z | A table in a schema | `sql::Dialect::insert` quotes its table as one identifier (`library/sql/src/dialect.rs`, lines 156 to 162) where `quote_table` beside it quotes each segment (lines 107 to 116), so an INSERT into `sales.orders` names one table called `sales.orders` in the default schema (found 2026-12-06, the estate code review) | `insert` quoting its table by `quote_table` |
| aa | A frame's header, or a clean close before it | five transports read its first byte with a bare `read` and fail on an interrupted one, beside `net::read::header`, which asks again: `cotp/src/tpkt.rs`, lines 42 to 52; `db2/src/wire.rs`, lines 237 to 246; `dnp3/src/link.rs`, lines 114 to 124; `ethernet-ip/src/encapsulation.rs`, lines 78 to 88; `iec-60870-5-104/src/apci.rs`, lines 77 to 90 (found 2026-12-06, the estate code review) | `net::read::header`, which each calls |
| ab | How deep a document nests | `message::json`'s scan reads 512 levels (`message/json/src/scan.rs`, line 16), where `codec::depth::MAX_DEPTH`, the bound the estate holds its other nested structures to, is 64 (found 2026-12-06, the estate code review) | `codec::depth::within`, which the scan calls |
| ac | An XML document's root namespace | `message::xml` reads it from the root's attributes itself (`message/xml/src/root.rs`, lines 46 to 67): the value as written, its entity and character references unread, and the last of two declarations winning, beside codec's namespace resolution (`codec/src/xml/namespaces.rs`) (found 2026-12-06, the estate code review) | codec's resolution, which the shape asks |
| ad | A multipart body's boundary | `message::multipart` takes the `boundary` parameter as declared (`message/multipart/src/lib.rs`, line 52), beside `codec::mime::boundary_of`, which holds it to RFC 2046's 1 to 70 characters, the last not a space (found 2026-12-06, the estate code review) | `codec::mime::boundary_of` |
| ae | A wide string for Windows | the runtime ends the path it asks a volume's room of with a NUL of its own (`runtime/src/ffi/room.rs`, line 17), so a path holding a NUL is read cut short and another directory's room is said, where `codec::wide::terminated` refuses it (found 2026-12-06, the estate code review) | `codec::wide::terminated` |
| af | TOML in the VS Code language server | `vscode/.src/settings.rs` reads a node's file line by line itself (lines 156 to 246), its list of calls a copy of `configure::step::LISTS` (lines 136 to 145), so a literal string, an escaped quote or a comment after a value is read wrong; `vscode/.src/quickfix.rs`, line 134, takes a table for free-form settings because its name ends in `settings`, a meaning read from a name; and `vscode/.src/edit.rs`, lines 79 and 91, writes a TOML string as a JSON string, which leaves DEL unescaped where TOML forbids it (found 2026-12-06, the estate code review) | `configure::document`, the runtime's one TOML reader, and `codec::toml::quote`, through the runtime the server loads |
| ag | A list's name as a person reads it | the language server makes a list's key a title by cutting its last `s` (`vscode/.src/model.rs`, `title_of`, lines 245 to 256), so `parties` reads *Partie*, and the webviews make a kind words by a rule of their own (`webview/dom.ts`, `words`, lines 65 to 71) (found 2026-12-06, the estate code review) | each list's and kind's name for a person said once, where it is declared, and asked by the server and the webviews |
| ah | Where a problem in a file is | the language server reads a problem's line and column back out of the runtime's English, *line N* and *column M* (`vscode/.src/diagnostic.rs`, `position`, lines 78 to 92), and counts a line in characters (line 44) where the Language Server Protocol counts UTF-16 code units, so a reworded message loses its place and a line holding a character beyond U+FFFF is marked short (found 2026-12-06, the estate code review) | the runtime's validation answering each problem's place as data, in the protocol's units |

**One concept, several copies, the same behavior.** Loopback rigs in 51
transports over a parent that shares only the traits; `rabbitmq` rewriting
`amqp`; three SQL archives that are one type; Kerberos AP-REQ and SPNEGO read
twice; NTLM type 3 twice; two JOSE key types; a clock in ten authenticate
crates; evidence names declared on both sides of the identity gate; dns and
mdns message codecs; CANopen and EtherCAT SDO; webdav's own HTTP codec; three
MIME writers; seven lexers; three hand-written HTTP clients; SQL quoting five
times; hex twelve times, base64 three, SHA-1 two, CRC four, byte readers
fourteen, civil dates six — one of them inside `library/asn1`; SigV4, AWS Query
and Azure SAS still in `transport/http`, where the owner ruled on 2026-09-22
they leave for `xmip-core-transport-aws` and `-azure`, neither yet created;
four time types; record-then-sink written four ways with three error
contracts; three models of a location; two predicate languages; two resilience
models; two host-type rules and two module registries in the runtime; three
transport traits for one concept, two of them with no implementation outside
a test.

Found 2026-12-06 by the estate code review, copies that behave alike
today: a span in nanoseconds as a `u64` five times in the runtime
(`held_work.rs`, line 127; `ledger/publication.rs`, line 218;
`plane/line.rs`, line 236; `send_step/pass.rs`, line 326;
`sequence/late.rs`, line 108) beside `xcore::clock::nanos`; Redpanda's
send written again beside Kafka's over Kafka's own client
(`redpanda/src/lib.rs`, lines 272 to 283; `kafka/src/lib.rs`, lines 325
to 336); some 230 lines of the MySQL transport again in MariaDB's; a
message cut into first and last parts three times (`lorawan`, `knx`,
`hart`); one reader shared among Locations twice (`lorawan`'s
`gateways.rs`, `wireless-m-bus`'s `heard.rs`) and in part a third time
(`serial`'s `shared_port.rs`); what was received left in place four
times under three names, one of them of the opposite sense
(`delete_after_fetch` in imap, `delete_after_retrieve` in pop3 and nfs,
`leave_files` in smb); a datagram decoded, and its Location failed on
one it cannot read, four times (problem 60); TLS's handshake driven
three times (`tls/src/alpn.rs`, line 40; `suite.rs`, line 147;
`peer.rs`, line 87); whether a role may operate or configure in C#
(`Xmip.Surface/Role.cs`, lines 32 to 46) beside the runtime's
`Role::may_operate` (`runtime/src/plane/role.rs`, line 90), a language
boundary being no reason for a second copy; the routes' and the
cluster's edits, their edges' geometry and BPMN's kinds in the VS Code
webviews' TypeScript (`webview/routes.ts`, lines 136 to 145 and 202 to
219; `designer.ts`, lines 133 to 264; `process.ts`, lines 70 to 75 and
343) beside the language server's Rust (`vscode/.src/edit.rs`,
operate's `design/view_edit.rs`), the GUI's curves
(`TopologyGraph.Curve.cs`) and process-bpmn's own (`diagram.rs`); the
SQL script archive's columns and receipts
(`archive/sql/src/statement.rs`, lines 22 and 23; `lib.rs`, lines 48 to
75) beside `archive::sql::COLUMNS` and `archive::directory`;
`rusqlite`'s version in three manifests; a media type cut from its
parameters in 16 contracts beside `codec::mime::media_type`; a TOML
string quoted three times in `configure` by the `toml` crate
(`signed.rs`, lines 67 and 160; `placed.rs`, line 362) beside
`codec::toml::quote`; and a sync link's tap given back twice
(`cluster/src/sync/serving.rs`, lines 253 and 259).

**Done 2026-09-24, phase B's first wave.** `xmip-core-library-codec` holds the one hex, base64 and base64url, SHA-1, parameterised CRC, byte cursor and writer, varint with zig-zag, civil calendar, character reader, TOML string and SQL delimiter, and every copy is gone (transport's cursor, hex and CRC among them). `xmip-core-transport-aws` and `xmip-core-transport-azure` exist and hold SigV4, the Query API, JSON 1.1, SAS and Shared Key; http holds HTTP (ADR-0044, amendment 2026-09-24). `rabbitmq` rides the one AMQP 0-9-1 in `amqp`; the three SQL row archives are one `archive::sql::SqlArchive<D>`. Identity reads Kerberos, NTLM type 3, JOSE keys, the clock and window, and the names crossing the gates each in one place, and the 2026-09-22 `ber`/`der` shims are gone (ADR-0050, amendment 2026-09-24). Found by it and fixed: hex took a sign, AS2's base64 a `=` anywhere, SAML and asn1 30 February, the MariaDB and PostgreSQL far ends a doubled delimiter as an end, and jwt, oidc and oauth2 a token at its `exp`.

**Done 2026-09-24, phase B's second wave.** The transport capability holds the one far-end rig (`Listening`, `Bound`, `Held`, `Standing`, `both_ends`, `poke`, `ceiling::within`), and 84 technologies keep only what their far end does (ADR-0051, amendment). `xmip-core-library-ntlm` is the NTLM layout for identify, both gates and SMB; `context::property` holds every name one layer writes and another reads; `authenticate::secret` is the one secret store (ADR-0050, ADR-0019, amendments). `xmip-core-library-net` holds the authority, the minimal HTTP/1.1 client, MAC notation, percent-encoding and a path as a URI; codec gained MIME and UTF-16. dns owns the DNS codec, canopen the SDO, http the message webdav writes; `archive/sqlite` is `SqlArchive<Sqlite>`. The rollup, counted words, stage facts, capability evidence, topology, run header and the publication, history and activity formats are each written once in `observe` or `node`, and the surfaces read them through `xmip_operate.h` sections 7 and 8 (ADR-0052, ADR-0027). Found and fixed: percent-decoders took a sign, the snapshot reader counted an unknown kind as streams, msmq split MIME mid-line, EtherCAT cut an SDO to four bytes, the topology drew parents in a leaf's mood.

**Done 2026-09-27 and 2026-09-28:** one body ceiling `net::MAX_BODY` and one refusal `net::ceiling::within`; one TCP connect `net::connect`; one target reading `net::Target`, technologies declaring their `Schemes` (no `as_http`, websocket and `msmq::queue_url` read through it); one form and query reader `net::percent::decode_pairs`, which `aws::query` calls; redpanda through `http::endpoint::Connections` and `http::status::judge`; as2 and as4 answering through `http::server::serve_one_from`, which hands them the peer; Receive Locations keep their listener (`transport::kept`, `transport::serving`) and connected sessions share one pool (`transport::pool`).

**Done 2026-09-25:** the `Loopback` trait learned `exchanges_in_order` and `FarEnd::datagram`, and 16 `round` and 26 `unblock` overrides are gone (ADR-0051); HTTP/1.1 is one codec, `net::http`, with `net::Endpoint` and `net::head`, and http keeps TLS, serving and status (ADR-0044); the CAN pair is one `can_bus::loopback::Session`; `xmip-core-library-ssh` holds RFC 4251's types (ADR-0050); a header is `<protocol>.header.<name>` with case folded per protocol (ADR-0046).

**Owned by the wrong crate.** The System Tests hold the snapshot format the
surfaces read, the topology and run header they draw, retention's policy,
node capability and placement, and a claim by rename it documents elsewhere
as unsafe; the runtime holds Message treatment presets `message` owns.

**Wired, 2026-09-28** (the owner: *The runtime starts on a node, loading all
modules needed to work according to dependencies and configuration. […] No
code should be duplicated*). `running::Running::start` runs ADR-0018's nine
phases and serves the message path: `host.rs` plans the Host Services by one
host-type rule, `capability_registry.rs` registers each capability once,
`library.rs` opens each started library through `ffi/loaded_module.rs` and
`ffi/loaded_contract.rs`, `catalogue::carry` is called as each technology
loads, the `Runtime` is built once and every Receive Location runs
`arrival::arrive` and `departure::depart` through `message_path::carry`.
Deleted as second copies: the runtime's `ModuleRegistry`,
`plan_host_services`, `RuntimeDispatcher` and `RuntimeNode` (with `abi`'s
`HandlerInvocation`, `HandlerResult` and `HandlerStatus`, which served only
that dispatcher), the host-type rule in `HostService::from_manifest`,
`host::dynamic::verify_dynamic_module` and `compatibility.rs` (one check,
`abi::accepts` beside `abi::validate_module_abi`), `service.rs`'s phases-1-3
plan, `receive`'s `ReceiveLocation`, `ReceiveTransport` and
`ReceivePublisher` and `send`'s `SendLocation` and `SendTransport` (the
Location is `configure`'s `ConfiguredLocation`, the transport trait is
`transport::Transport`), and `promote`'s code (route's `Gathering` is the one
promotion; whether `xmip-core-promote` stays mounted is the owner's).
`assign` reads a missing or `Null` source as absent (ADR-0046). Still
unwired, each waiting on something not built: `registration.rs` (the
installer, problem 28), `generation.rs`'s assignment and transformation and
the `assign`, `demote`, `prepare`, `process` and `transform` traits (a
Work Process or a transform compiled at design time, ADR-0066 clause 4), and the
`xmip-service` executable that would start a node outside a test (ADR-0018,
amendment 2026-09-26).

| option | effect |
|---|---|
| **A. Divergences first, then one home per concern, then the runtime** | what is wrong stops being wrong before anything is built on it; the order the owner set on 2026-09-22 |
| **B. The runtime first, consolidating what it touches** | a node runs sooner, over copies that disagree |

**Lean: A**, because (a) and (b) sit on the runtime's own path: a node
started on today's configuration model and recovered by today's persist would
inherit both. Every row was checked in the code on 2026-09-23; the change that
resolves a row names the paths it touched, and the row moves to Resolved with
it.

## 26. A provider other than core cannot plug in

**At GA:** required. A BizTalk user with a custom adapter, or a Mule user with
a connector built on the Mule SDK, finds no transport a third party can load
through the C ABI and no versioned SDK to build one on.

The owner, 2026-09-24: *Put yourself in a provider's position — would you be
pleased with the documentation, tools and opportunities?* No, and in this
order of how soon a provider would stop:

1. **Nothing to plug into.** No node runs a technology; only contracts can be
   loaded through the ABI, and nothing loads them.
2. **Nothing stable to build against.** Every crate `publish = false`, every
   dependency `branch = "main"`; the ABI's `trait_minor` rule reads one way in
   ADR-0012 and the other in `specification.md`.
3. **The license boundary was unclear**: *the boundary is the trait*, while a
   Rust technology links the AGPL trait crates into itself.
4. **Documentation written for the estate's maintainer**: the provider guide
   was twenty lines of pointers into records.
5. **Tooling for one owner**: the templates on one account, and nothing that
   starts a provider's module.
6. **No route to a customer**: nothing packages, signs or distributes a
   provider's module, or says which node it works with.

**Decided 2026-09-24, ADR-0061 and its amendment the same day:** a provider
builds against the capability its module belongs to, as core does — every
trait stays in the repository it belongs to; the SDK, `xmip-core-sdk` at the
estate root, `sdk/`, holds only simulators, emulators and the test ACME
server; the ABI is the license boundary; a provider declares its modules in
core's manifest. Whether anything is taken at a versioned tag is open again.

**The work, in order** — each step one change, and each moves every copy:

| step | what | closes |
|---|---|---|
| 1 | the SDK repository created and mounted at the root; ADR-0061; CONTRIBUTING's boundary sentence — **done 2026-09-24** | 3 |
| 2 | the export that wraps a Rust contract in its table, in the contract capability — **done 2026-09-24**: `contract/rust` is the worked example, and the runtime's loader opens it (the trait moved into the SDK that morning and back the same day) | 2, first trait |
| 3 | an export for each other table the header declares — transport, message, path — in the capability each belongs to; the transport trait's shape and the table's differ, and neither gives: ADR-0057 clause 9, accepted 2026-09-20, keeps the published tables and the ergonomic Rust traits, and the export absorbs the difference | 2 |
| 4 | the runtime loads every table the header declares, from the library a node's configuration names — **the contract table since 2026-09-28**: a node opens each `[[modules]]` library it starts and drives its lifecycle; transport, message and path wait on step 3 | 1 |
| 5 | the tag: a test holding `sdk-v…` to the traits it describes, and the landing tagging the SDK when it changes | 2 |
| 6 | a provider quick start in the SDK's README, and a module of provider `example` built outside core's crates, loaded by a node | 4, 5 |
| 7 | packaging a provider's module with its declaration of which SDK it was built against | 6 |

The `trait_minor` disagreement is settled (the owner, 2026-09-26): a node
refuses a module newer in `trait_minor` than itself, as ADR-0012 and now
`specification.md` say (ADR-0057, amendment of 2026-09-19).

## 27. A running node obtains no certificate yet, and identity is tested once

**At GA:** after GA. BizTalk and Mule use certificates that IT installs, and
Xmip's cluster authority already issues, revokes and warns before renewal; a
node's own ACME client and Let's Encrypt can follow.

Follow-up requested 2026-12-24. Finalize both ACME variants. Verify issuance
and renewal against a local directory without internet access and against
a configured online provider through an approved node. Keep the provider
configurable, including Let's Encrypt.

The owner, 2026-09-24: *The identity test has to be split into two. One local,
on-prem version and one using ACME when a node is online* — and then *ACME has
to be incorporated both locally and internetwise for Xmip* — an online node uses
Let's Encrypt, any other the CA its end user chooses, and step-ca is for tests
only. Decided the same day, ADR-0034 amendment 2026-09-24: provisioning is a
capability, `xmip-core-provision`, ACME one of its technologies for both
reaches, and two tests, `identity-local` and `identity-online`.

What exists: certificate **usage** — mutual TLS on Receive and Send, a stand-in
certificate authority, the certificate authenticators — and, since 2026-10-13,
the sources that **obtain** one, proved in their own tests. What does not: a
running node using them, and the System Tests' two identity tests; identity is
still a stage inside `round-trip`.

| step | what | state |
|---|---|---|
| 1 | `xmip-core-provision` declared and created, its trait in the capability (a provider may ship a certificate source) | done 2026-10-13 |
| 2 | `xmip-core-provision-acme`: RFC 8555 — directory, nonce, an account key and JWS, order, challenge, a CSR finalized, the chain fetched, renewal before expiry — against any directory a node's configuration names | done 2026-10-13: http-01 on any port, dns-01 through a provider's `DnsWriter`; tls-alpn-01 not built |
| 3 | `self-signed` and `internal-ca` beside it, so an offline node has a source without ACME | done 2026-10-13; `internal-ca` also serves ACME to the cluster |
| 4 | `identity-local`: a node not online provisions by ACME and presents the result on mutual TLS | proved 2026-10-13 in `internal-ca`'s tests against its own ACME server, offline, nothing installed; the System Tests test is not built, and whether it runs step-ca (the SDK, `prerequisite.toml`) is the owner's |
| 5 | `identity-online` on nodes that declare online, against Let's Encrypt, and relayed for nodes without internet by any one node that is online (ADR-0034, amendments 2026-11-22 and 2026-12-05) | configuration only; the relay decided, not built; open below |

The owner, 2026-10-13: Let's Encrypt for Receive Locations and between nodes
*as an option* — never required, never a default — and the validation *on any
port*. Let's Encrypt has issued no client authentication since 2026-07-08, so
between nodes the cluster's authority issues (ADR-0033, amendment
2026-10-13). Not built yet: `xmip-service` starts no provisioner or
authority — since 2026-10-19 it reads `[provision.receive]` from an
operator's own files as it starts, for the TLS a tcp Receive Location
terminates (problem 33), refuses that table naming a `source`, renews
nothing while running and reads no other purpose's table; a provisioned key is a PEM file, not
sealed under the key home; no DNS writer or lookup ships. A person's
certificate, purpose `operator`, is requested and signed since 2026-10-15
(ADR-0034, amendment 2026-10-15) over the folder `internal-ca` keeps its
authority in; since the same day the phone's and the desktop's key is made
in the platform's keeper and never leaves it — the Android Keystore, the iOS
keychain's Secure Enclave, Windows CNG and the TPM — the request signed
there in two halves the runtime writes, and every handshake signed there
(`Identity::from_signer`, `xmip_remote_open_kept_v1`). The Android keeper is
built and not run on a phone; the iOS keeper is written and not built.
Revocation of an operator's certificate is not decided. Until a node
provisions its own, a node an environment template puts on a machine of its
own is issued its key and certificate on the operator's machine, from the
cluster's authority kept in a folder (`provision::node::issue_into`,
`xmip_operate.h` section 22, `New-XmipCertificate -Node`; ADR-0015,
amendment 2026-10-21), and given them by the template: a key made away from
the node it is for, which a node's own provisioner ends.

**Offline, both ways, since 2026-10-22** (ADR-0034, amendment 2026-10-22;
the owner: *There has to be tools, aid, to support 'Let's Encrypt', ACME
when being offline* — both cases). The premises' own ACME service: the node
whose `[provision.node]` names `internal-ca` and `serve` answers ACME in
`xmip-service`, with ACME Renewal Information (RFC 9773) and revocation, its
accounts kept, its revocation list and certificate published over plain
HTTP at the address every certificate it signs names; a standard client,
lego 5.5.2, obtains, is told when to renew, revokes and renews against it,
nothing installed; dns-01 is checked against a DNS server on the premises.
The authority keeps a register of everything it signed, and every surface
sets it up, inspects, revokes from, exports and backs up (`xmip
certificate`, `New-` and `Get-XmipCertificate`, the desktop's Authority
page; `xmip_operate.h` section 23). Across an air gap: a node writes its
request to a file, the authority signs it where it is kept, the node imports
the chain, each step checking the file it is given, and the node's health
says when the next request is due (`<node>/certificate/<use>`). Node
certificates last ninety days (the owner, 2026-10-22), and a node's always
comes from the cluster's authority: Let's Encrypt serves the public server
side alone. Still open here: Xmip's own provisioner does not ask renewal
information, and `xmip-service` starts no provisioner for its own
certificates; win-acme and certbot are not tested.

**Open for the owner before step 5:** Let's Encrypt validates that the node
controls a name — `http-01` needs the name's public port 80 reaching the
node's answer, which may listen on any port behind forwarding; `dns-01` needs
write access to the name's DNS, through a DNS provider's `DnsWriter`, and no
port. A laptop has neither. `identity-online` needs one of them named: a
domain and the way its DNS is written, or a public host and its port 80 the
System Tests may use. Its configuration is `[provision.receive]` with `source =
"xmip-core-provision-acme"`, `directory` Let's Encrypt's, `names` that domain,
`agree_terms = true` and the challenge chosen (`node-configuration.md`).

**Decided 2026-11-22** (ADR-0034, amendment 2026-11-22): a node with
internet obtains public certificates for nodes without, through the
premises' own ACME service, each key made on its own node and never
moved, the name proved by dns-01, across an air gap by the file route;
proved first against the cluster's own authority standing in for Let's
Encrypt. Built in the round after problems 92 to 98; the domain and its DNS
provider stay open.

## 28. A node cannot run under a group Managed Service Account

**At GA:** required. BizTalk Server 2020 runs host instances under a group
Managed Service Account that reaches SQL Server and shares with its Kerberos
ticket; a Xmip node installs under no gMSA.

The owner, 2026-09-25: *where it exists it should be supported* (ADR-0019,
amendment 2026-09-25). A node installs as a service — the Windows service
control manager, systemd or launchd (`runtime::registration`) — as the
platform's default account or a named one, and none of them as a gMSA.

| step | what |
|---|---|
| 1 | the node installs as a Windows service under a gMSA (`DOMAIN\name$`, no password), refusing in words when the host cannot retrieve the account's password |
| 2 | the technologies that reach a counterparty as the node — mssql integrated security, smb, ldap, http's Negotiate — authenticate with the service's own Kerberos ticket, and a test proves each on a domain |
| 3 | Windows containers and Kubernetes Windows pods: the credential spec a deployment names |
| 4 | Linux: an AD-joined host with a gMSA ticket fetched by a daemon (e.g. `credentials-fetcher`), verified on AlmaLinux before it is claimed |

**Open for the owner before step 2 can be proven:** a test domain — a domain
controller Xmip's tests may use, or one the System Tests stand up.

## 30. HTTP/3 is declared and not built

**At GA:** after GA. A moving user's Parties are reached over HTTP/1.1 and
HTTP/2, both built, and HTTP/3 adds speed on lossy links, not reach.

`architecture.toml` declares the http technology over *IETF RFC 9110, with
the applicable HTTP/1.1, HTTP/2 and HTTP/3 documents*. HTTP/1.1 is
`net::http` and HTTP/2 `net::http2` since 2026-09-25 (ADR-0043 and ADR-0044,
amendments 2026-09-25), the version chosen per connection by ALPN or prior
knowledge. HTTP/3 is not: it does not ride TCP at all.

| step | what |
|---|---|
| 1 | QUIC, RFC 9000, over UDP: packets and their numbers, connection IDs, streams and their flow control, loss detection and congestion control (RFC 9002) — a transport in its own right, and where it lives decided first (a library beside `net`, or a transport technology) |
| 2 | QUIC's TLS, RFC 9001: the TLS 1.3 handshake carried in CRYPTO frames and packet protection, through `xmip-core-library-tls`, hybrid key exchange kept (ADR-0063) |
| 3 | HTTP/3, RFC 9114: its frames on QUIC streams, the control and unidirectional streams, and `Alt-Svc` or HTTPS records to discover it |
| 4 | QPACK, RFC 9204: the header compression HTTP/3 uses in place of HPACK, with its encoder and decoder streams |
| 5 | the http transport offers `h3` where a service advertises it, and falls back to HTTP/2 or HTTP/1.1 over TCP where UDP is blocked |

**Decided 2026-09-26, the owner, from three (hand-written, quinn with tokio,
not now): QUIC is hand-written** — synchronous, like the rest of the estate,
tested against RFC 9000, 9001 and 9002, with no async runtime brought in.

**Where it lives, decided 2026-09-28 (the owner: *do what you think is best;
the developer, the end user, should not need to write code unless they really
need to*): a library, `xmip-core-library-quic` under `module/core/library`,
beside `tls` and `ssh`** — not a transport technology. QUIC is a layer other
technologies ride, as TLS and SSH are: the http transport takes `h3` from it,
and a later technology on QUIC does the same. An operator never sees it as a
thing to pick; they configure the http transport, and `h3` is offered where a
service advertises it (step 5). No one writes code to get HTTP/3.

## 31. No Xmip path places a node's slice on a remote node

**At GA:** required. BizTalk's Administration Console and Mule's Runtime
Manager apply a change to every server, while the Operation Desktop saves and
slices a cluster and ships a slice to its own node alone.

The owner, 2026-10-05 (ADR-0031, amendment): *When editing is done, the
cluster TOML file is sliced into node TOML files and shipped to each node on
save.* The Operation Desktop slices on save through `xmip_cluster_slices_v1`
and writes each slice to `<SliceDirectory>/<node>/node.xmip`; only its
own node, `gui.toml`'s `Node`, counts as shipped, and every other node
shows *sliced, not shipped*; writing a slice to a folder is an export, never
delivery (ADR-0078, *What this settles*). Desired state slices and signs on
the deploying machine, where the cluster's authority is held, and ships the
slice with the authority's certificate, never the cluster's file (ADR-0031,
amendments 2026-11-06 and 2026-12-09). Missing: an operate-plane act that places a
node's configuration through the node's listener over Xmip's TLS,
authorized by role and audited — the operate listener it would ride is
built (ADR-0067, built 2026-10-12: reads, a follow and the operator's acts;
no act places a configuration yet) — and each node's address known to the
desktop.

**Decided 2026-10-05** (ADR-0031, amendment): the Xmip Service on the
editor's machine pushes each slice to the node's Xmip Service over gRPC on
TCP; the node validates and answers.

**Decided 2026-12-09** (ADR-0078 clause 5), in place of the relay: the
surface where the cluster's authority is held sends each node its signed
slice at its operate listener, over mutual TLS from a person's operator
certificate, as an act of a role that may make the change; the node checks
it, restarts only the threads and Host Services whose configuration changed,
answers accepted or refused, and keeps its last good slice. Rollback is
signing the older file again under a new serial. A member's address comes
from the cluster's membership, a new node's from where it was added (problem
456). Built second, after problems 454 and 455.

## 32. Every dependency is a trait, handed in — where the estate breaks it

**At GA:** after GA. How code takes its dependencies is internal structure;
nothing a moving user's Messages or operators meet changes with it.

ADR-0068 (the owner, 2026-10-05). The audit of 2026-10-05 found, outside the
one composition root (the root crate's features and `.src/service/built.rs`):

| wave | what | size |
|---|---|---|
| A | traits that lack a method a consumer needs: `Transport` cannot say what it holds; `IOperatorSurface` has no liveness, forcing `is ListenerOperator` and `is SnapshotOperator`; observe has no exporter trait; `ProgramAudit` cannot be handed an `AuditSink`; CAN `Bus` and Ethernet `Link` live in technology crates | 6 |
| B | Rust singletons and names in place of injection: `ProgramAudit`'s fixed file sink and `XMIP_AUDIT_DIRECTORY`; `Hub::process()`; `catalogue::CARRIED`; `send_step`/`pickup` registries, `operator::PUBLISHED`; technology names in `configure::store` and `runtime::storage`; persist's closed `Server` enum where a dialect trait belongs; bus and link factories inside technologies; a mechanism matched by name in authorize-transport | ~25 sites |
| C | technology-to-technology Cargo edges: observe, archive backends and every HTTP-shaped, cloud and field-bus technology on a sibling technology, and across capabilities (mllp on hl7-v2, http-api on openapi, route-regex on path-regex, toon on json-schema, ubl on message-xml); shared parts belong in a library or the capability, behavior handed in as a trait. Since 2026-11-15 a Capability's or Foundation module's technology on another module's is refused but a contract's on the shape of its own standard (ADR-0044, amendment 2026-11-15), and the eight such edges standing are listed in `test/Layer.Test.ps1`, which may only shrink | 62 edges |
| D | .NET: one interface in the estate; `RuntimeLibrary.Rules` static (61 sites), `new ConfigurationRuntime` in three hosts, `SurfaceChoice`'s closed switch, concrete `RoleContext`, `ProgramAudit` registered and injected (`RuntimeCommands` is deleted, 2026-12-25); PowerShell and CLI statics | ~30 classes |
| E | tests reaching implementations by path, name or environment variable: runtime dev-dependencies on concrete technologies, the contract library by sibling path, fixtures by relative path, assertions keyed on technology names | ~30 |

Kept as they are: the composition root, `Linked`, the core traits
(`Transport`, `Engine`, `XmipStorage`, `KeyStore`, the gates), canopen's
handed-in `Bus`, archive's `Dialect`, audit's `AuditSink`, the cluster's
`Membership` (event's until 2026-11-13, when it moved to
`xmip-core-cluster`, ADR-0058, amendment of that date), event's `Wire`,
`IOperatorSurface` and the hosts' DI containers.

## 33. The assembled service authenticates by two mechanisms alone, and keeps no credentials

**At GA:** required. A user whose HTTP receives take Basic, an API key or a
bearer token, whose sends present a client certificate or sign SMB, or whose
state lives on a database server finds none of them at GA.

Found 2026-10-06 while documenting what is built: `xmip-service`
(`.src/service/built.rs`) links no authenticator and no authorization policy,
so every Receive Location refuses every Stream at authentication; it serves no
Storage node and refuses a configuration listing `[storage] nodes`; and no
PostgreSQL or SQL Server client exists. The message path is built and tested
inside the runtime's tests, which hand it stand-in gates; the program an
operator installs runs none of it. Needed: the identity technologies of
ADR-0050 linked into the service and chosen by configuration (ADR-0068: handed
in), a Storage node in the service, and the first database server client.
`architecture.toml` `[implementation]` says the same per capability.

*Narrowed the same day.* The owner: *The first stream will come from
somewhere, it will carry its identity via transport or on its message*, and
*that goes for all streams*. The runtime drops nothing a transport hands
over: what it observed of the sender, under `context::property`'s names, and
its headers reach the first gate, and the headers the Message Context
(`receiving/received.rs`); every receiving technology says what its arrival
carries (`transport::ArrivalIdentity`), held by its own loopback rounds. The
service links the identify technologies that need no configuration — `ip`,
`jwt`, `api-key`, `username` — so a Stream's transport claim reaches the
gate, and a refused attempt is audited with the claim, its layer and how it
was established (ADR-0013 clause 1). What remains of the first part:
`accept.party` — the Parties themselves are configuration since 2026-10-13,
`[[parties]]` (ADR-0028, amendment 2026-10-13) — the `location` policy, an
authenticator the configuration sets up with its credential store, and a
receiving transport that terminates TLS so `mutual-tls` has a peer
certificate to verify. A message identity — an X12 `ISA06` — reaches the
gate only after transport authentication passes and a contract or the
`message` identifier is configured, so the service cannot show one yet; the
runtime's tests do (`arrival.rs`).

*Repaired 2026-10-19: the service receives from a configured Party.*
`accept.party` is read (`configure::Accept`), each name a `[[parties]]`
Party, and a name none declares is a problem the binding reports; a
verified identity resolves to the Party holding it (the runtime's
`Parties`; ADR-0019, amendment 2026-11-06), and a Location naming Parties
refuses at authentication one resolving to another or to none
(`Refusal::NoParty`, new; clause 1 of ADR-0019, amendment 2026-10-19). The
`location` policy is set up from the Receive Locations a node starts
(`Linked::receive_policies`) and admits at each what its `accept` takes.
`xmip-service` links `identify/certificate`, `authenticate/mutual-tls` and
`authorize/location`, and its tcp terminates TLS where a Receive Location
says `tls = true`: the node's `[provision.receive]` certificate, read from
the operator's files as it starts, presented, and a client's verified
against the anchors given there before a byte of content is read
(`transport::Guard`, `tls::peer`; ADR-0033, amendment 2026-10-19). Proved in
the assembled service by `.src/test/service/accepted.rs`: a configured
Party's Stream received over TLS with `mutual-tls`, another Party's refused
at authentication and audited with its claim, a stranger's certificate
refused in the handshake; and in each module changed.

*Repaired 2026-10-20: one node carries a file in to a file out.* The
owner's rulings of 2026-10-19, each built and recorded:

- *The `location` policy also admits each Send Location the node starts,
  as it admits Receive Locations* — set up from every Location the node
  starts (`Linked::location_policies`, `linked::Started`; ADR-0050 and
  ADR-0068, amendments 2026-10-20), so a Message routed onward is sent.
- *Each `[[parties]]` entry gets an `id` key holding a UUIDv7 written once
  with the Party* — `configure::PartyConfiguration::id`, minted by
  `PartyConfiguration::new` and by the designer; a Party
  without one is refused in words; `configure::party::id`, the place, is
  deleted (ADR-0019, amendment 2026-10-20).
- *Identities state their mechanism and purpose* — `{ mechanism, purpose,
  value }`, `purpose` `receive` or `send`; a verified identity resolves by
  the mechanism that verified it, for `receive` (the same amendment).
- *A file Send Location's address names a directory*, each Message written
  under the name it was received under, `file.name` in its context
  (`context::property::FILE_NAME`, kept by the runtime at arrival); the
  `out/out` of a relative address is gone; the atomic write and the
  node-named temporary file are kept (ADR-0024, amendment 2026-10-20).
- *A drop folder's implied identity is linked into the service and chosen
  by configuration* — `xmip-core-authenticate`'s `Circumstance`, in every
  build (`authenticate` is a required feature of `xmip-service`), taken
  where a Receive Location's `accept.mechanism` names `circumstance`
  (ADR-0019, amendment 2026-10-20).

Beside them: the TLS handshake a Receive Location terminates is read under
its own bound, `[tuning] receive_handshake`, apart from the Location's
wait, and the service test is back to the Location's tenth of a second,
passing at `RUST_TEST_THREADS=4` across six runs (ADR-0033, amendment
2026-10-20); and every one-machine example site declares `storage`
(ADR-0056 and ADR-0015, the amendments of 2026-10-20). Proved in the
assembled service by `.src/test/measured/carried.rs`: one node, roles
receiving, work-processing, sending and storage, a file Receive Location
accepting by circumstance, the Loopback Application's Subscription, a file
Send Port; ten files dropped one after another each arrive whole in the
send directory under their names, counted in the node's audit.

**Measured against the millisecond rule.** From the node's claim of a
dropped file to the file whole in the send directory — read, the three
gates, the Ledger's write, the route, the Journey, the send step and the
sent file — took 6.2 ms, the fastest of five, on 2026-10-20, of which the
sent file's own write, sync and rename took 2.8 ms; and a file waited 64 to
77 ms for its claim at a 50 ms poll, about 1.7 s at the default. Repaired
the same day: the drop directory tells the Location of a file the moment it
lands, a file is finished once no writer holds it, and the poll is a
recovery sweep (`[tuning] receive_sweep`; ADR-0024, amendment 2026-10-20);
a Publication is answered before its sync, its sends prepared meanwhile and
let out only once it is durable (ADR-0018, amendment 2026-10-20). After:
the claim waits 1.57 to 1.79 ms; the carry takes 3.68 to 3.87 ms, the sent
file's own work 2.06 to 2.08 ms and the Ledger's durable copy of the payload
0.98 to 1.06 ms beside it, so Xmip's own share is 0.60 to 0.83 ms, held
under a millisecond beside the machine's own wake for each of its five
hand-offs between threads by `.src/test/measured/carried.rs`, run alone in
the root's timing program, `measured` (2026-10-31).

*Counted by the node itself, 2026-11-01.* The share above was a total less
I/O timed apart, beside it, and noise decided it: alone on a quiet machine
it read 928 µs, 0, 0, 2.07 ms and 910 µs. The owner, 2026-11-01: Xmip's own
share is *the processor time its threads spent working for the Message*,
and the millisecond is measured on the optimized build (`.cargo/config.toml`
builds every crate under the estate root at opt-level 3; `rust-style.md`
section 5b). Each Message has an account (`xcore::spent`), opened as its
transport hands it over; each thread that works for it — the carrying
thread, the send thread — counts its processor time into it
(`xcore::processor_time`: `QueryThreadCycleTime` on Windows, its rate
measured once as the node starts, `CLOCK_THREAD_CPUTIME_ID` elsewhere),
except inside the payload's I/O: its Stream read from its transport, the
Ledger's appends and syncs, its send, the Message read back from the
Ledger as it is sent among it. The Storage node's writer counts each batch
on an account of its own and shares it equally among the batch's writes
(`persist::storage::Durable::worked`). The node keeps the fastest of five
(`xcore::fastest`) as `Outcomes::own_share` and says it as its stop
record's `own_share_ns`; both `carried.rs` and the runtime's loopback node
test hold it under a millisecond, with no allowance for a wake, since a
thread waiting runs nothing, and print the time end to end beside it. The
waits for a storage device to sync among that I/O are the disk's time
(ADR-0018, amendment 2026-11-09): counted through `xcore::spent::on_sync`,
the Ledger's shared like the writer's work (`Durable::synced`), kept as
`Outcomes::disk_sync`, said as the stop record's `disk_sync_ns` and
printed beside the share, never held to it.
Two things are not counted: the scheduler's and an interrupt's time the
operating system charges to a thread it wakes, a few microseconds at a
time, and whatever a transport does before it hands a Message over — its
listing, its claim, its accept.

On the way, the Storage node's writer was found to wait on nothing — no
timer, no gather window, no lock; its time is the batch's own work: about
seventeen point reads, each a keyed hash, a `RocksDB` read and an
authenticated open, the Publication's SHA-1 digest, sealing, and two index
ranges per queue that each queue's first is found again with
(`persist::storage::due::settle`). Those ranges are now read only where
they can change the first: every entry of a part is at or after where its
first was, so a first the batch wrote at or before it is the first, and a
part that held no retry still holds none — a lone Message published to an
empty queue reads no range (about 70 µs fewer). Counted so, built optimized
(2026-11-01): the runtime's loopback test 0.85, 0.93 and 0.80 ms alone and
0.56 ms beside its suite; `carried.rs` 0.89, 1.12 (over) and 0.93 ms alone
and 0.98 ms after the service's other tests. Of a loopback Message's share
about 0.26 to 0.39 ms is its part of the Storage node's batch and 0.30 to
0.43 ms the carrying and send threads. Still open: a file's share sits at
the millisecond, and what of it is Xmip's work to take off the path.

*Measured again, 2026-11-01, where the share grew under load.* `carried.rs`
read 0.89 to 1.12 ms alone and 1.98 ms in a landing. Three errors in the
measurement, each repaired:

- **The far end's telling was counted by a race.** A drop folder's
  acknowledgement — the claimed file deleted, 0.38 to 0.73 ms of the
  operating system's time on the carrying thread — runs once the
  Publication is durable, beside the send. It landed in the share only
  where the carrying thread finished before the send thread read the
  share, which a loaded machine made the rule. It is the transport's I/O
  with its far end, as its Stream's read is, and is timed apart now
  (`receiving::telling`).
- **The Stream's closing was counted.** The transport's file let go of after
  its last read, 40 to 60 µs, is part of that read's I/O
  (`xcore::spent::ReadOnIo`, which closes inside `on_io`).
- **The rate was read low.** A thread's cycles against the clock, the most of
  five spins of a millisecond, read up to 0.8 % low under a parallel build
  and 0.2 % low idle — a thread's cycles leave out its preemptions and the
  interrupts it took — and every duration read at it was that much too
  long. On x86-64 a thread's cycles are the time-stamp counter's
  (`QueryThreadCycleTime` against `RDTSC` over a 5 ms spin: 0.998), so the
  rate is that counter against the clock, the median of five, which
  neither moves (`xcore::processor_time`).

Not an error, and not taken out: the same work runs longer under load. A
fixed piece of work measured 393 µs on an idle machine, 560 to 720 µs under
a parallel build, and 615 to 642 µs on the same machine an hour later with
only a browser beside it — the processor's clock falls as its cores are busy
or it is hot, another thread shares the core, and a system call costs more
(`QueryThreadCycleTime` itself 0.86 µs beside the browser, 2.1 to 3.8 µs
under a build).

Work taken off the path, each measured by phase on the threads before it
was changed: a Stream's first chunk is read into eight kilobytes of room,
not grown from thirty-two bytes nor a whole chunk set aside (a 64 KiB block of
the operating system's heap cost 3.6 to 10 µs to take and give back, eight
kilobytes 0.2 µs); the Storage node's writer reads each record once a batch
(`persist::storage::commit::Batch::before`: three of a Publication's sixteen
reads were the same record read again to lay out its columns and to find
its queue's first); a record found is opened without first spelling the
words a refusal of it would say; a sealed value is sealed after its layout
byte in one allocation (`secret::DataKey::seal_after`); SHA-1 reads each
whole block where the message is, never copying it to pad it; and an audit
record's TOML quotes each value where it is written (`codec::toml::quote_into`).

Measured after, built optimized, each run beside the fixed work above as
the machine's speed then: alone 0.84, 0.42, 0.77, 0.36 and 0.43 ms (the
fixed work 1249, 509, 441, 397 and 384 µs); while the runtime's suite runs
its tests 0.73, 0.49 and 0.52 ms; while it compiles 1.25, 0.99 and 1.08 ms
(the fixed work 807 to 1285 µs). Built without debug assertions and
overflow checks, alone, 0.34 to 0.64 ms: no difference the machine's own
spread lets be seen. Still open: under a parallel build the share is over
the millisecond in two runs of three, because the work itself runs two to
three times longer there. What would take off more is the owner's to
decide: a Publication writes some fourteen sealed records and reads
thirteen (about 10 to 20 µs each, a keyed hash, a `RocksDB` read and an
authenticated open), and the operating system's heap costs 0.1 to 0.4 µs
for each of the path's several hundred allocations, where a faster
allocator is another external party.

*Taken off again, 2026-11-01: the Storage batch on the caller's thread.*
`carried.rs` read 1.15 ms alone on a machine hot from 20 minutes of builds.
Measured by phase, a lone Message's Publication batch, about half its
share, ran three to five times slower than the same work on a thread that
had just run: each write woke the writer's own thread on a processor whose
caches had gone cold. Now no thread of its own decides a batch. The caller
that finds none being decided leads it on its own thread, and the writes
that arrive meanwhile are the next batch (`persist::storage::commit::Waiting`;
ADR-0018, amendment 2026-11-01). Also taken off: the Publication is handed
over by value, never copied; SHA-1 runs its rounds without asking which
round it is in (23 to 6 µs); and `RocksDB` keeps a whole-key Bloom filter,
so a read of a record that is not there searches neither the memory table
nor a table file. After, alone: 0.44, 0.29, 0.24, 0.27 and 0.25 ms on a
quiet machine, and 0.34 to 0.48 ms with it 36 to 43 percent busy with other
programs, against 0.68 ms before on a quiet machine; the runtime's loopback
node test 0.24, 0.28 and 0.28 ms, against 0.71 to 0.87 ms. Still open: under
a parallel build the work itself
runs two to three times longer.

*Counted whole, 2026-11-15: a Message's hand-on in its own share.* Until
then the share was read once the far end had the Message, so the send
thread's work on its hand-on and its share of the Storage node's batch
that writes it — some 150 to 250 µs, measured by phase the same day — were
in no one's share. Now the send thread works for the Message until its
hand-on is answered, and Xmip Storage answers a hand-on with what its
batch worked for it (`XmipStorage::hand_on`, `Durable::worked`), counted
beside its Publication's share (ADR-0018, amendment 2026-11-15). Paid for
in the same change: the Storage node's writer keeps the records it wrote
(`persist::storage::commit::kept`, `[tuning] storage_writer_kept`), so a
hand-on reads none of the nine records its Publication wrote from the
store; a Journey or a queue's entry it replaces is laid out once over
what the batch read of it; a batch finds each place by its bytes; and the
send thread moves the Journey out and back rather than copy it. Held
under the millisecond on a quiet machine, as before: the owner's run
before the landing.

*Cut at its sources, 2026-11-17.* `carried.rs` held a file's own share at
520 to 590 µs at full clock and went over the millisecond as the laptop's
clock fell toward its base. Measured by phase, the Storage node's writer
was about half the share and the operating system's heap a fifth to a
quarter of it, 863 allocations a file. Each cut where the work is made,
nothing written, read, sealed or synced otherwise: a sequence's head read
at its place, never a range of the queue's index; the writer's maps keyed
by places kept inline; an index entry's key written once; a queue's due
places settled from each entry's standing; a record written in the room
its form says; a TOML string escaped by runs; a thread's processor time
read once at a change of account (ADR-0018, amendment 2026-11-17). After:
577 allocations a file, the share 15 to 28 % less on a shared machine.
Still open: the aim of 350 µs at full clock; what remains is the writer's
sealing and laying out of each record, each batch's wake of the sync
thread, and the receiving thread's digest and wakes. A faster allocator is
not adopted: the owner's decision, 2026-11-17.

*Repaired again 2026-10-20, under load.* The runtime's loopback node test
(`running.rs`, `a_node_carries_every_message_…`) went 0.8 to 1.2 ms over
its load alone and up to 2.8 ms beside the rest of the suite: each
Message's Stream chunk, written unsynced, waited out the previous
Message's Journey hand-on sync, since on Windows a write to the
write-ahead log's file waits while another thread flushes it. `RocksDB`
now writes its log at a sync alone (`manual_wal_flush`), a write not yet
synced going with its process; beside four processor-bound jobs the
Message took 0.23 ms less to 0.02 ms more than its load in six runs. The
same day a stop's one wake connection, lost with the machine's ports in
use, held the library tests 41 minutes; every listener's stop now knocks
until its accept has heard (`net::accepting`; ADR-0018, amendment
2026-10-20, *one kept from its processor*).

*Repaired 2026-10-21, run after run.* The machine ran out of ports after
many runs: one run of the runtime's library tests left 1,259 connections
waiting to close, every one a raw TCP Stream's sender, which closes first
since the connection frames the Stream. *Repaired again the same day, as
the owner ruled:* a tcp arrival closes normally again, the reset drafted
for it deleted; the runtime's eight senders carry their Messages over HTTP
on kept connections, the Xmip technologies whose protocol carries many
Messages on one connection keep theirs at both ends, and a connection
freed while a receive waits is waited on at once (`serving::Freed`). A run
of the runtime suite leaves 522 to 526 waiting to close where it left
1,306 (ADR-0018, amendment 2026-10-21); the loopback node test, still on
raw TCP, leaves 480 of them. A test process now holds its block of ports
(`net::fixture`), so
two test programs never share one, the plane test's race; a passed local
deadline cancels until its call has ended (`plane::deadline`), and the
local-endpoint tests join their stand-in's accept by knocking, two hangs
beside eight jobs. The loopback node's Message is held back by Xmip's own
processor time on the path, not its hand-offs: a plain wake beside it took
17 to 19 µs at the median, the path some 0.5 ms of processor time more
than its load in the test build. Beside four jobs it passed five runs in
five, 0.16 to 0.92 ms over its load; beside eight, six in ten (ADR-0018,
amendment 2026-10-21).

*Repaired again 2026-10-21, where the processor time went.* Sampled thread
by thread, the Storage node's writer took about 40 percent of the node
test's processor time: two batches a Message, its Publication and its
Journey's hand-on, each deciding (the due places half of it), sealing and
writing, and syncing. The test build was not the cause — built whole at
`opt-level = 3` a Message took 2.96 ms of processor time against 3.1 to 3.5
— so no profile changed. The defect was a wait: the writer synced each
batch before taking the next, so a Message's Publication waited out the
previous Message's hand-on sync, answered in 1.2 ms back to back against
0.53 ms apart. The sync is a thread of its own now, one sync for every
batch written meanwhile (`persist::storage::commit::Syncer`), and a data
key sets its cipher and keyed hash up once (`secret::DataKey`), where it
did so some sixty times a Message (ADR-0018, amendment 2026-10-21). The
node test beside four jobs and the suite, five runs: 0.47 ms less to 0.32
ms more than its load; beside eight, five runs in five, 0.52 ms less to
0.23 ms more. And the file-drop test's claim, 14 ms once beside a build:
on Windows a dropped file's turn is now the file held open, one open where
a turn file took four changes to the directory and an open more (ADR-0024,
amendment 2026-10-21); the claim takes 1.60 to 1.99 ms beside four jobs,
1.90 to 2.72 ms beside eight, from about 3 ms idle and 5 ms beside jobs and
a busy disk before.

What remains of it, the owner's to decide:

- **The path's processor time.** The writer's own work stands: about
  0.25 ms deciding and 0.24 ms sealing and writing per batch, two batches a
  Message, a fifth of it the heap; the due places found again
  (`due::settle`) are the largest single part. The test process still
  spends 2.8 to 2.9 times its load's processor time on a Message. Over
  kept HTTP connections, its load down to what the path's two requests
  cost, the loopback node's receive cycle took 1.0 to 1.3 ms over its load
  in three runs in four, the Publication's write through the writer 0.65 to
  1.1 ms of it (2026-10-21), so that test stays on raw TCP and its 480
  connections a run (ADR-0018, amendment 2026-10-21). On Linux, in the
  AlmaLinux guest, the node test fails by about 4 ms; the eight senders,
  over HTTP now, and the deadline test, with `/run/xmip` made, pass — and
  since 2026-11-15 the deadline test passes there as the user, without
  root, the run naming `XMIP_RUNTIME_DIRECTORY=$XDG_RUNTIME_DIR/xmip`
  (ADR-0014, amendment 2026-11-15).
- **Seen under load the same day, not this problem's** — and repaired on
  2026-10-21, both of the plane's: a surface connected to the local
  endpoint twice through the pipe library, which the runtime no longer
  uses (ADR-0014, amendment 2026-10-21). The named pipe transport
  (`xmip-core-transport-named-pipe`) accepted and read through that
  library too; closed the same day: the runtime's calls moved down to
  `net::pipe`, which the runtime's local endpoint and the transport both
  make their pipes through, one client one connection and an accept
  returning only with a client, on Windows and as a FIFO on Unix, and
  `interprocess` is deleted from the estate (ADR-0014, amendment
  2026-10-21, *the named pipe is placed once*). Beside four or
  eight jobs, `plane`'s
  `a_connection_on_this_machine_is_proven_and_answered_within_the_millisecond`
  took 1.24 to 1.60 ms of processor time and failed one or two runs in five
  beside four, four in five beside eight (problem 35's); the library's
  `a_caller_lends_its_account_for_identification_alone` read nothing from
  its client three times in some twenty runs beside four; and the paced
  fan-out read 277 and
  304 chunks for 132 twice in 23 runs of the Ledger tests beside four
  (none in eight runs before the sync's thread, at most 221).

- **Decided by the owner, 2026-10-21:** the Ledger's disk sync counts as
  load for the millisecond rule, as `carried.rs` counts it; the bounded
  fan-out wait (ADR-0018, amendment 2026-10-20, *one kept from its
  processor*); unsynced writes are lost with the process; the defaults —
  `[tuning] receive_sweep` 1 s, five kept chunks per other departure. Not
  decided, still drafted: the Storage node's sync on a thread of its own,
  and on Windows a dropped file's claim held open (ADR-0018 and ADR-0024,
  amendments 2026-10-21).
- **Linux and macOS take a file at the second listing**, at the next change
  or the sweep, since the system does not say whether a writer holds it;
  the watch hears a close after writing there, and telling it by name
  would let the claim take that file at once.

What remains of the first part:

- **The secrets a Location presents are kept, repaired 2026-10-29.** A
  Location names its proof with `secret = "<name>"` and the secret is kept
  in the Administration Database's own `secret` table, its value sealed by
  Xmip whatever store keeps it, read as the Location connects, set with
  `Set-XmipSecret` and never read back out (ADR-0019, ADR-0015, ADR-0063,
  ADR-0064 and ADR-0014, amendments 2026-10-29); SFTP presents a password
  or a key, FTP, FTPS, HTTP and HTTPS a password, IMAP and MQTT a password
  with the Location's user (ADR-0019, amendment 2026-11-10), AMQP,
  RabbitMQ, ActiveMQ and POP3 a password with the Location's user, and SMB
  the NTLMv2 response its password makes, computed once in
  `xmip-core-library-ntlm` (ADR-0019, amendment 2026-11-25), the four AWS
  technologies a secret access key with the Location's `access_key_id`,
  Azure Blob an account key, Event Grid a topic key, Event Hubs and Service
  Bus a shared access policy's key with its `key_name`, and Google Cloud
  Storage and Pub/Sub a bearer token (ADR-0015, amendment 2026-11-25), and
  SQL Server, PostgreSQL, MySQL, MariaDB, Oracle Database and IBM DB2 the
  login's password. Built in pieces by the owner's order of 2026-10-29, the command
  line's `xmip secret` with them, and the GUI's Secrets page and the VS Code
  extension's `secret` on 2026-10-30 (ADR-0014, amendment 2026-10-30): the
  extension reaches no node, so it suggests the key and not a node's secret
  names. Not built: a `certificate`
  secret presented by any technology (a client certificate over HTTPS or
  FTPS); SMB's message signing, so a server that requires it, as Windows
  11 24H2 and Windows Server 2025 do by default, refuses the session; and
  one key the Storage nodes in
  front of one database server share, so a value one seals another opens:
  each seals under its own administration data key today, and no server
  backend is built (ADR-0063, amendment 2026-10-29). An authenticator a store of verifiers
  sets up on receive (`password`, `basic`, `digest`, `scram`, against
  `authenticate::store`; `api-key` and `bearer` against
  `authenticate::secret`) is still not linked, so a Location accepting one
  is refused as the node starts. What the owner agreed on 2026-10-28 and is
  not built: a probe asking the far end which proof it takes; Xmip issuing
  a key pair or a client certificate from the cluster's authority, `accept`
  defaulting from the Party's identity (step 4); and a hand-out per Receive
  Location telling a Party the address to use and how to trust Xmip, on
  every surface (step 5).
- **Decided by the owner, 2026-10-21:** the `location` policy admits
  whoever the Location's mechanisms authenticated, at a Receive and at a
  Send Location; a TLS handshake read waits five seconds by default; a
  drop folder's circumstance value stays the whole file path — the folder
  was considered and declined (ADR-0019, amendment 2026-10-21); a Message
  without `file.name` is named from a pattern configured on the file Send
  Location, falling back to the Message's identifier — built the same day,
  the Location's `name` setting, `{message}` in it the identifier (ADR-0024,
  amendment 2026-10-21). Still drafted: the certificate a TLS handshake
  verified is the first claim the first gate takes, and the circumstance's
  verifier lives in the authenticate capability, not a repository of its
  own (ADR-0050, amendment 2026-10-20).
- **Not reported or not published:** the peer's chain (`tls.peer.chain`),
  so `certificate` over a terminated handshake has nothing to walk; a
  failed handshake, which no audit records; which Parties a Location takes,
  which the node's publication and the Topology do not show (one Party per
  node and side, `TX-Party n` and `RX-Party n`); renewal of the `receive`
  certificate while a node runs (problem 27).

The second part, a Storage node in the service: a node declaring the
`storage` role is its own embedded Storage node in the assembled service
(ADR-0056, amendment 2026-10-20) — RocksDB and SQLite under its data
directory, sealed under the key store `[store]` names (`embedded-storage`,
assembled) — and since 2026-10-22 it serves the others at `[storage]
listen`, and a node whose `[storage] nodes` lists Storage nodes reaches them
with the identity `[storage]` names (`storage-nodes` and `storage-standby`,
assembled; ADR-0056, amendment 2026-10-22). The third part, the first
database server client, is not built: each data domain's table is read and
checked, and a node naming a server is refused as it starts
(`database-server`, decided).

Found 2026-12-06 by the estate code review: three authenticators that wait
to be linked admit what their standards refuse. Kerberos reads a
decrypted ticket's realm, client, times and session key and never its
flags (`module/core/capability/authenticate/kerberos/src/enc_ticket_part.rs`,
lines 68 to 104), so a ticket the KDC marked `INVALID`, postdated and not
yet validated, is accepted. Signature Version 4 and Azure's Shared Key
check the signature over the request and never its date against the
node's clock (`module/core/capability/authenticate/aws-sigv4/src/admit.rs`,
lines 58 to 88 and 127 to 160;
`module/core/capability/authenticate/azure-shared-key/src/admit.rs`, lines
55 and 123), so a request recorded once is admitted again whenever it is
sent, where AWS refuses one more than 15 minutes from its clock. And
Digest keeps every nonce it issued for its lifetime with no cap
(`module/core/capability/authenticate/digest/src/nonce.rs`, lines 55 to
60), so a sender asking for challenges without answering them grows the
book without a bound. Needed: the ticket's flags read and `INVALID`
refused; the signed date held to a window of the clock; the nonces a
node holds bounded, the oldest given up first.

## 36. A green root CI run is not evidence for the composed estate

**At GA:** after GA. A moving user never runs Xmip's root CI or its landing
tool, so the evidence each landing publishes is the estate's own record.

Raised by the outside review of 2026-10-08. The root workflow
(`.github/workflows/rust.yml`) resolved the dependencies from the branches
ADR-0005 tracked, not the module revisions the root pins; since 2026-11-28
it builds each estate crate by path from the submodules it checks out, the
revisions the root pins (ADR-0005, amendment 2026-11-28). The .NET
operator surfaces' workflows (`module/foundation/abi/.github/workflows/verify.yml`)
run only by hand. A green root run therefore does not show that Desktop,
Web, CLI and PowerShell work together at the estate's recorded revisions;
`xgit` verifies that locally before it pushes, and leaves no record of it.
The review asks that each landing publish an identifiable verification
result beside root CI: the revisions it resolved and the surface checks it
ran.

## 37. A configuration has no revision a node accepts or runs

**At GA:** after GA. A node already says which signed revision it runs and why
it refused another; the saved revision shown beside it on every surface can
follow the delivery of slices.

Raised by the outside review of 2026-10-12. Repaired the same day: a
save's write and its slices' delivery are one step under the cluster
file's lock, a delivery whose cluster text a newer save replaced delivers
nothing, and every slice is written through a file of its own and renamed
into place. What remains is a design question, the owner's: no
configuration carries a revision, so no surface can say which revision is
saved, which each node accepted, and which is running, and saved,
delivered and applied are told apart only in each screen's own words
(*takes effect when the node starts again*). The review asks for an
immutable revision carried from save through validation, slicing,
delivery and the node's acceptance (problem 31's push), a node refusing
one older than it holds, and the four surfaces answering the same four
questions: saved, accepted, running, and what resolves the failure.

## 38. Admission bounds Journeys, not bytes

**At GA:** after GA. Messages larger than memory stream, take the large lane or
are refused in words at a node's ceiling; what is left trims memory peaks and
wording and loses nothing.

Raised by the outside review of 2026-10-12. The send pool admits a bounded
number of Journeys, and each reads its Message whole before its transport
sends it, since `Transport::send` takes a byte slice
(`transport/.src/protocol.rs`), so resident memory grows with the sizes
of what is in flight. The audit file reader kept every record it had read
(repaired for audit 2026-10-16, below); problem 34's backlog, which grew with the
failures, is kept by Xmip Storage since 2026-10-16, the node holding a
bounded window of it. Needed: a send that streams through the transport capability,
taking the Message a chunk at a time as `runtime-model.md` section 10
already allows; a byte budget beside the pool's count; audit queries read
a page at a time from Storage.

Widened by the performance review of 2026-10-12. A fan-out's departures
each read the same Stream whole. Receive takes every arrival a transport's
`receive` returns before it waits for room (`receiving.rs`), and the file
transport claims a whole directory listing at once, so what waits in memory
grows with the batch; excess should stay at its durable source. Each
Receive Location has a pool of its own, at most twice the hardware threads
by default, so a node of many Locations has no ceiling of its own: needed
is a node-wide execution and memory budget beside each Location's
isolation. The audit file reader filtered, grouped and sorted the whole
history it kept for every query, whatever page it returned, and the
keeper's inbox was unbounded.

Repaired for audit 2026-10-16. The reader keeps no record: `audit_store::ask`
keeps an index of each audit file (`audit_index`) — blocks of 64 records by
their bytes, each with its earliest and latest time and its count of each
kind, a kind being what a query asks by but time and identifier — extended
by what was appended since. The counts, groups and actions come from it;
the page from the few blocks it can be in, walked from the page's own end
and stopped where the page is found, read from the file and kept parsed
while they fit (`audit_cache`). What a process keeps of its audit is
bounded in bytes by `audit_store::BUDGET`, 16 MiB, half the indexes, half
the blocks read lately: an index over its half merges its older blocks, so
the newest stay short. A surface reads no node's configuration, so the
budget is a constant, not `[tuning]`. A verification and a page sorted by
the summary read the file through a piece at a time, holding the page
(`audit_scan`). The keeper's inbox holds at most 4,096 hand-overs and, full,
makes the writer wait: an audit record is evidence and is never dropped or
sent to the operating system's log for being late (ADR-0062 clause 3,
ADR-0070 clause 5; ADR-0062, amendment 2026-10-16). The pages are those a
whole read gives, held equal over every column, order, filter and time
window, and a page took 3.1 ms over 2,048 records and 3.5 ms over 204,800
on a machine at 96% load (`audit_store`'s tests). What remains: a deep
page into an old history reads a merged block, longer the longer the
history; a page sorted by the summary and a verification read the whole
file; a query naming a time counts the blocks within it; looking up a
record that is not there reads every block; and audit is read from the
program's file, not yet from Xmip Storage, where ADR-0062's amendment of
2026-10-01 puts it.

Repaired for sending and receiving 2026-10-19 (`runtime-model.md` sections
3, 5 and 10, corrected 2026-10-19; ADR-0018, ADR-0024 and ADR-0057,
amendments 2026-10-19; ADR-0031's `[tuning]` list).

- **A send streams through the transport capability.** `Transport::send`
  and `send_keyed` took a byte slice and are gone from what a technology
  implements: it implements `send_from`, handed an `Outgoing`
  (`transport/.src/outgoing.rs`) — the Message read from the Ledger a chunk
  at a time, its length known before its first byte, opened from its start
  by every read so a kept session's resend reads it again, held to its
  length, and its key — written once in the capability with what every
  technology needs of it: `write_to`, `pieces` in requests of a protocol's
  own size, `gather`, and `checked`, which keeps a send whose claim was lost
  while a large Message was read from starting. `send(target, bytes)` is
  `send_from` over bytes in memory, for a test or a tool. Every technology
  says whether it streams or gathers, and why (`Transport::sending`, no
  default). Ten stream: file, TCP, a Unix domain socket, a named pipe, MLLP,
  WebSocket, FTP, SFTP, SMB and NFS (eighteen since 2026-12-02, below).
  The rest gather, most because their
  protocol needs the whole body first — a datagram, a frame, a record with
  its CRC, a signed or encrypted message, an INSERT's literal.
- **A byte budget beside the Send pool's count.** A send holds what its
  transport holds of the Message from the node's byte budget for sends
  (`runtime`'s `budget`, `[tuning] send_chunks_per_thread`), waiting for
  room before the transport's I/O: the whole Message where its transport
  gathers, six chunks of reading where it streams, as measured.
- **A fan-out's departures share their reads.** The departures of one
  Stream in flight on a node take each chunk from one read of it, lent,
  while they keep up (`runtime`'s `stream_share`, over
  `persist::storage::ChunkReader::shared_from` and `next_chunk`); one
  further behind reads on from Xmip Storage itself. *Repaired 2026-10-20* (the owner: *a departure that falls
  behind starts reading at the chunk it reached, catches up from Storage
  over only the chunks it missed, and rejoins the shared read; never from
  chunk 0 or the whole Stream*): the read kept two chunks, less than a
  millisecond of a far end's pace, and one behind read the Stream again
  from its first chunk and never came back, so on a loaded machine four
  paced departures read 264 or 528 chunks for 132. It now keeps one chunk
  for a departure alone and five for each other
  (`stream_share::KEPT_PER_READER`, the room each one's own read would
  have held), one behind reads from the chunk it reached
  (`ChunkReader::shared_from`) and rejoins once among the kept chunks;
  under the full runtime suite in parallel the same test read 132 to 176
  (ADR-0018, amendment 2026-10-20). *Repaired again 2026-10-20*: on the
  landing it read 425, since departures paced alike never close a gap a
  stall opened, and one behind came back only where the kept chunks came
  back to it. Now one about to be left behind holds the one ahead back for
  as long as it keeps taking, what is kept counted in chunks, and one that
  took nothing for `[tuning] stream_stall` is left behind, so a stalled
  Send Port holds the others back for that, once (ADR-0018, amendment
  2026-10-27); and
  one behind reads from a read of its Stream that reaches its place, or one
  of its own the next behind shares, the reads coming together as their
  places meet. Under the full suite in parallel beside four
  processor-bound jobs, six runs, it read 132 to 196 (ADR-0018, amendment
  2026-10-20, *one kept from its processor*). Left, the owner's: whether a
  bounded hold-back is the bulkhead he wants.
- **Receive takes no more than it has room for.** A receive asks its
  transport for at most as many arrivals as its Location's pool has threads
  free and the node has places (`Transport::receive_up_to`); the rest stay
  at the far end. The file family claims no more of a listing than that,
  the rest left as dropped for the next listing (`claim::Claiming::take`);
  an object store's listing, a SQL query's rows, a kept subscription, SMB,
  NFS, WebDAV, IMAP and POP3 listings, Kinesis, SQS, Pub/Sub, Service Bus,
  Kafka, Redpanda, Redis Streams and JetStream hand over no more.
- **A node-wide execution and memory budget.** Beside each Receive
  Location's own pool the node bounds the arrivals it carries at once
  across all its Locations (`node_receive_threads_per_hardware_thread`)
  and the bytes those carries hold (`receive_chunks_per_thread`), every one
  a default only in `[tuning]`, the defaults the assistant's drafting.

Measured (`runtime`'s `tests/ledger/send_streamed.rs` and `roomed.rs`, what
the test program allocated counted): a 64 MiB Message carried in and sent
to four Send Ports held 1.1 MB at most; four departures at a far end's pace
read an 8 MiB Stream's 132 chunks 132 times; sends that gather a Message as
large as the byte budget went one after the other; two Locations of 32
threads on a node of 16 places never had more than 16 arrivals taken and
untold at once; 32 Streams of 4 MiB, 128 MiB whole, held 2.3 MB at most
under a receive byte budget of 4.1 MB.

Repaired for the technologies that could stream 2026-12-02 (the owner,
2026-12-02: *Yes, go ahead*, and *I thought we solved larger messages than
available memory. Streams, read in chunks and storage*; ADR-0018,
amendment 2026-12-02; `runtime-model.md` section 10, widened). Until then
the HTTP ones gathered, because the HTTP client (`net::http`) wrote a
request whole, its length counted from it; SMTP, to dot-stuff its `DATA`
whole; Bluetooth, which wrote a Stream's UIH frames once it was gathered.
Each now streams its send through `transport::Outgoing` and says
`Streamed` in its `sending`, so the byte budget charges it six chunks, not
the Message (`departure.rs` reads `sending` for the charge, unchanged):

- **`net::http` writes a body as it is read.** A request is framed by its
  body's length before its first byte, and the body written on from what
  it is read from (`net::http::Streamed`, held to its length): on HTTP/1.1
  (`exchange_kept`) and in HTTP/2's `DATA` as the windows allow
  (`http2::Client::send_from`), each piece released as it is written. A
  body in memory is the same path over its bytes. The http technology's
  `endpoint::Connections::exchange_from` sends an `endpoint::Body` — a
  `transport::Outgoing`, read from its start by every attempt — over it,
  and http, WebDAV, Azure Blob (Shared Key signs the length, not the
  bytes: `Signer::sign_sized`), Google Cloud Storage, S3 and MSMQ (the
  SRMP envelope before the attachment and the closing delimiter after it,
  `codec::mime::leading` and `closing`) stream.
- **S3 reads its Message twice.** Signature Version 4 signs the payload's
  SHA-256 before the request goes: the Message is read from Xmip Storage
  once to hash it (`aws::sigv4::payload_hash`, over `codec::digest::Sha256`
  written as a sink) and once as it is sent (`Signer::sign_hashed`),
  never held.
- **SMTP stuffs as it reads.** `transport::stuffed::Stuffing` dot-stuffs a
  piece at a time, a line straddling two pieces carried across them, and
  `stuff` is the same writer over bytes in memory. A Message that could not
  be read whole cuts its session off before the terminator, so the relay
  keeps nothing of it and reads no `QUIT` as part of it.
- **Bluetooth frames as it reads.** Each UIH frame carries the next N1
  bytes as the Stream is read (`Outgoing::pieces`); a Stream that could not
  be read whole leaves its data link undisconnected, and nothing is taken.

Proved in each technology's `tests/bounded.rs`, a program of one test, what
the process allocated counted (`xcore::held`), its Message made as it is
read (`transport::made`) and its far end in the process digesting what
arrives as it comes (`http::fixture::drained`): on a Linux test computer a 16 MiB Message
held 25.8 KB to 32.9 KB at most through http, WebDAV, Azure Blob, Google
Cloud Storage, S3 and SMTP, and 0.9 KB through Bluetooth, MSMQ's four
mebibytes 28.5 KB (ADR-0018, amendment 2026-12-02). Still gathering, each saying why
in its `sending`: AS2, AS4 and Peppol, whose message is signed — and AS2's
encrypted — whole; and the messaging services over HTTP — Kinesis, SNS,
SQS, Event Grid, Event Hubs, Service Bus and Pub/Sub — whose body travels
inside an envelope the service bounds, at ten mebibytes at most
(Pub/Sub's) and a mebibyte or less for the rest.

What remains:

- **A message signed or encrypted whole is gathered.** AS2, AS4 and
  Peppol hold the whole Message while they sign, encrypt and send it, and
  the runtime's byte budget charges them all of it: streaming them is
  S/MIME's and WS-Security's signature and encryption over a stream, which
  Xmip does not compute (decided 2026-12-02: a technology that signs or
  encrypts the whole message keeps gathering where streaming it would mean
  writing a signature over a stream).
- **Two gather before they refuse a Message over their ceiling.**
  Pub/Sub (`google-pub-sub/src/lib.rs`, `send_from`) and Service Bus
  (`azure-service-bus/src/lib.rs`, `send_from` and `send_under`) gather
  the Message and only then hold it to the service's ceiling, where
  Kinesis, SNS, SQS, Event Grid and Event Hubs refuse by its length before
  it is read; found 2026-12-02, not built.
- **Departures started apart read apart.** Four departures of a 64 MiB
  Message to far ends faster than Xmip Storage's read took 4,184 chunk
  reads for 1,045 chunks: a departure more than two chunks behind reads on
  by itself. Holding a fan-out's departures together would make one read
  of each chunk certain and would couple their far ends' pace, which the
  bulkhead forbids today; that is the owner's to decide.
- **A carry holds seven chunks, not two.** A carry of a 64 MiB Stream held
  seven chunks at most where section 3 designs for two, the chunk written
  and the one read ahead: Xmip Storage encodes and seals each chunk written
  in copies of its own. The budget counts what was measured, eight; the
  copies are not removed.
- **Some receives still take what they are handed.** A query's rows are
  all read before the bound is applied (the query itself is not bounded);
  a Kafka or Redpanda fetch brings more records than are taken, read again
  later; a technology that hands over a whole message holds it before its
  carry, bounded by the room it was asked for, not by bytes; and a
  connection whose far end let go of what it sent — COTP, SECS/GEM, syslog
  over TCP — is taken whole.
- **The C ABI's transport table** has no place for `sending` or for a
  receive's bound (ADR-0057, amendment 2026-10-19).
- **A budget is no ceiling for one Message over it, nor for what is
  parsed** (a review of the estate, 2026-11-22, its finding 7, confirmed in
  the source). A charge above the budget's most was held as the most, alone
  (`budget::Budget::hold`), so a large Message took more than the budget
  said; and a bound JSON Schema's validation loads the whole Stream and
  parses it into a document beside it (the `json-schema` contract
  capability), as other validators and path languages keep whole
  documents. *Repaired 2026-12-02* (the owner, 2026-12-02: *I thought we
  solved larger messages than available memory. Streams, read in chunks
  and storage*; *Yes, go ahead*; `runtime-model.md` section 3, *Nothing
  above the ceiling is held whole*; ADR-0018, amendment 2026-12-02): what a
  Message over the allowance meets is a refusal in words. A step that must
  hold a Message whole takes it only up to the node's ceiling, `[tuning]
  whole_chunks`, by default the smaller of its byte budgets
  (`budget::Ceiling`). At a Receive Location the kept Stream is read whole
  to its ceiling and no further (`ReceiveGate::ceiling`,
  `stream::Stream::whole_within`), so the first step asking for more is
  refused, and the arrival with it, before its sender is told, audited as a
  refusal; a send whose transport gathers fails in words for good, its
  Journey Failed for Resume or Dismiss (`NodeBudget::hold_send`); and
  `Budget::hold` refuses a charge above the ceiling it answers to, holding
  one up to it alone and whole, never counted as less
  (`tests/ledger/held_whole.rs`, `budget`'s tests). What remains:
  a Work Process's turn reads a Message from the Ledger with no ceiling, so a unit
  reading it whole holds it whole; the Messages held whole at once by
  concurrent receives are each bounded by the ceiling, not together by the
  receive budget, which holds a carry's chunks — a whole read held from it
  would wait on the carries that hold it — and that peak is not measured;
  a contract's `identify` still reads a Stream whole; and the far end of a
  refused arrival is told the content is refused, not that it is too large
  (`transport::Refusal` has no such word).

## 42. The setup packages are written and not yet built

**At GA:** required. A BizTalk user installs from Microsoft's signed setup,
while Xmip has no MSIX or winget package, no macOS package, a .deb installed
nowhere and nothing signed.

The owner, 2026-10-13: *Leave it as a quest for later, but it has to be
done.* `xmip-service --install` and the portable archive are built and run on
Windows (ADR-0015, amendment 2026-10-13). What remains, each needed before a
release:

- **The Windows MSIX and its winget manifest** (ADR-0015, amendment
  2026-12-09; ADR-0078 clause 1), in place of the MSI, which WiX 7 builds
  only once its Open Source Maintenance Fee terms are accepted. Proven first:
  that a packaged service under MSIX's fixed name and its three accounts —
  local system, local service, network service — carries the Xmip Service,
  that the package installs on Server Core, and that the command line's
  `install` writes
  the person's own Xmip folder outside MSIX's virtualized application data.
  The MSI's files in `deploy/package/windows` go when the MSIX lands.
- **The Linux repositories and brew** (ADR-0015, amendment 2026-12-09): the
  `.deb` and the `.rpm` published in a repository each, so that `apt` and
  `dnf` install and update Xmip, and a brew formula on macOS.
- **The Linux `.deb` and the macOS `.pkg`**: the `.rpm` is built on Linux
  and was installed on AlmaLinux 10.2 by both environment templates on
  2026-11-11, the systemd branch of `install.rs` compiled for the first time
  (ADR-0015, amendment 2026-11-11); the `.deb`, from the same definition, is
  installed nowhere yet, and the `.pkg` and the launchd branch need a macOS
  build, which waits on the owner. No Linux package is built by the CI or
  the landing, which build Windows alone.
- **Signing**: Authenticode, Apple Developer ID with notarization, Linux
  package signing, of the package and its three programs, `xmip-service`,
  the runtime library and `xmip` (ADR-0015, amendment 2026-11-19).
- **The service account** (open problem 28) and whether the starter grants
  local tools more than Observer (ADR-0014, amendment 2026-10-13).

## 45. Embedded Storage failover and standby recovery

**At GA:** required. A witnessed pair can promote a ready standby
after primary loss. Ownership must remain exclusive through witness
restarts. An acknowledged write must survive the loss of either disk.

Owner clarification, 2026-12-16: *I have always put that trust into the
database technology.* Storage durability and recovery belong to the
selected database technology's guarantees. Xmip must use those guarantees
correctly, acknowledge work at the appropriate durability boundary, and
reconnect and resume its persisted work after recovery. This issue records
a defect in Xmip's current embedded replication path; it is not evidence
that the same defect exists in other database backends.

**Blackout regression fixed, 2026-12-21.** The election previously counted
a returning writer as empty because promotion had cleared its follower
positions. A lagging standby could then replace a locally durable Journey.
In the latest ready epoch the returning writer now takes precedence. The
Runtime Ledger tests in `tests/ledger/blackout.rs` kill both processes
with a standby offline, recover from both disk orders and verify the
original Journey through delivery. The witness, full copy and permanent
disk loss questions below remain open.

Before extending that path with more Xmip-owned recovery machinery,
review why Xmip manages replication and standby bootstrap itself, what
the selected technology already provides, and which responsibilities
belong in its storage adapter. State each technology's actual guarantees;
local durability alone does not establish replicated availability. The
existing witness and copy proposals below remain options to evaluate
against that boundary, not a requirement to duplicate database recovery
in Xmip's general message-processing runtime.

Built 2026-10-22, drafted (ADR-0056, amendment 2026-10-22): embedded
Storage nodes are a primary and its standbys, settled among themselves.
Three things are left:

- **Repeated delivery across failover.** Sustained tests on 2026-12-22
  reconciled 516 acknowledged Journeys over two trials per writer placement.
  One destination saw a repeated Stream with the same Journey ID and
  payload. A live sender now retries completion alone after confirmed
  delivery and a failed hand-on, including a restart on the same node
  after saving its confirmation (runtime model section 15). The regression
  test forces two failed writes. Sustained tests reject repeated receipts.
  The SQLite transport now commits the Journey receipt and queue row
  together. A process kill after destination commit and before the hand-on
  proved recovery by another sender with a single row. Other destinations
  still need their own atomic receipt and effect, including on loss of the
  acknowledgement. Independent Send Locations need shared evidence.
  On 2026-12-24 the Windows and Linux Ledger tests in
  `send_committed::lost_reply` verified one supplier order after a SQLite
  retry, failover between Locations sharing receipts, an HTTP timeout
  and an HTTP disconnect followed by Resume. Both HTTP cases sent two
  POSTs with the same Journey key and payload.
  **Delivery evidence updated 2026-12-24.** A lost HTTP response after
  the body was written now records “Delivery unconfirmed” in Journey
  history. Timeout uses the configured retry. A clean disconnect leaves
  Resume available. The HTTP connection pool cannot silently repeat a
  keyed POST. Plain File and raw TCP can still deliver a replay twice.
  Use shared Journey receipts for File or an application protocol with
  durable receiver deduplication where a second business effect is unsafe.
  See [Send outcomes](../architecture/runtime-model.md).
- **Witnessed failover under infrastructure faults.** The embedded
  two-copy mode uses an independent Xmip node (ADR-0056, amendment
  2026-12-22). The Linux primary shutdown and reboot test passed on
  2026-12-22. Windows took over, refused a lone write and resumed
  writes after rejoin. The pending Journey reached the test receiver
  once. The AlmaLinux witness shared the Windows host. On 2026-12-23
  the two-host Windows/Linux test stalled peer traffic in one direction
  and independently delayed witness requests or replies. Both writer
  placements passed the competing write probes. The outgoing writer
  lost authority before the survivor took over. Matching disk positions
  alone preceded the primary's receipt in some samples. The test now
  checks that receipt before declaring write readiness. See the
  [network fault drill](../architecture/deployment-model.md) for reproduction.
  On 2026-12-23 the sustained traffic drill kept the writer process
  offline for 125 seconds with intact disks. The Windows and Linux
  local runs reconciled 383 and 385 Journeys. The mixed runs reconciled
  383 with the Linux writer down and 380 with the Windows writer down.
  The source retained and retried 1,019 refused orders after two-copy
  writes resumed. All 1,531 orders matched completed Journeys and
  destination receipts by ID and payload, with zero missing, repeated
  or unexpected deliveries. The source stayed alive throughout.
  Abrupt power loss on either Storage host with three independent
  hosts remains open.
- **Witness clock steps at restart fixed, 2026-12-23.** The
  [clock drill](../architecture/deployment-model.md) reproduced two
  simultaneous primaries when the witness reopened a minute ahead.
  Both isolated stores refused writes. Reopening a minute behind
  delayed ownership to 63 seconds. Each grant and renewal now keeps
  its remaining duration and opening identifier in the encrypted claim.
  A new opening waits out that duration on its elapsed clock, refuses
  stale renewals and preserves the fence. Each restart begins that
  wait again. The mixed Windows/Linux drill with each starting writer
  measured 3.16–3.23 seconds to ownership across both steps and the
  stable control. No overlap was observed. Older held witness grants
  without a duration require coordinated migration as described in the
  deployment model.
- **Incremental standby recovery implemented, 2026-12-23.** After a
  history change or replay eviction, compatible peers compare sealed
  records and transfer only missing or changed values. Local scans
  remain necessary. The replay-gap test transferred two changed or new
  entries and removed obsolete keys. The blackout test transferred no
  snapshot entries for 64 matching chunks. An interrupted comparison
  remained ineligible for promotion and replayed a concurrent write
  after restart. See the [recovery drill](../architecture/deployment-model.md).
- **Permanent loss of one embedded disk verified in witnessed mode.**
  The [disk loss drill](../architecture/deployment-model.md) replaced
  either store with an empty directory and fresh key store. Local Windows
  and Linux runs reconciled 258 Journeys each. Four mixed runs with
  ten-second outages reconciled 1,354 more. All 1,870 acknowledged
  Journeys completed with one matching destination receipt each. The
  source retained refused orders. This covers two-copy acknowledgements
  with one surviving disk. It does not measure unacknowledged writes
  or test an external database administrator's recovery procedures.
- **Witnessed recovery under sustained traffic, 2026-12-25.** A lost
  standby could leave a locally committed write waiting for its receipt
  while new requests queued behind it. The writer now refuses new Ledger
  writes during isolation and waits for the pending receipt while its
  witness grant remains valid. The [disk loss drill](../architecture/deployment-model.md)
  also reconciles uncertain Publications by their original identifiers
  before retry. In the final Windows and Linux runs, including outages
  of 5 and 125 seconds, 3,156 acknowledged Journeys and three recovered
  after lost replies matched 3,159 destination receipts. None were
  missing, repeated or unexpected. The test source retained those IDs.
  An anonymous external retry still needs a stable source identity.

Found 2026-12-06. A whole copy could repeatedly lose its starting
position under load. More than `[tuning] storage_kept` bytes of writes
arrived while the primary scanned the database. Eviction forced the
standby to start the copy again before it could replay those writes.

Observed again in the 2026-12-16 review of the running Reference Environment: all eleven
nodes answered, while DS2 remained a standby in Holding and reported that
it had fallen further behind than its primary kept. The same publication
reported connection-limit refusals; their independent contribution has
not been isolated. Acceptance should cover a whole copy under sustained
writes and interrupted copies, with accepted Messages accounted for after
recovery. Reachability alone is not evidence that a standby is ready.

**Panic on the Common Recommended Environment, Pluto, 2026-12-21.** Two 345-second runs with eleven
local service processes exposed two separate failure points.

- With the default 67,108,864 bytes per database (seed 11638513802432232395),
  DS1 resumed as primary after the first planned stop. DS2 reported that
  it fell further behind than the primary kept. The handover was never
  verified, so the drill deferred the blackout.
- A temporary copy with `storage_kept = 268435456` (seed 7892276674402158998)
  verified both handovers in 14.4 and 18.8 seconds. After the blackout
  at 150 seconds, ten nodes passed readiness. DS2 announced that it
  accepted work but missed the one-minute readiness bound while copying.
  The same retention error recurred. The different seeds and load mean
  these runs cannot establish that the larger window caused the earlier
  handovers to succeed. Neither run justifies raising the default.

**Catch-up change, 2026-12-22.** The primary now registers the starting
position under the database write lock before reading any page. Writes
evicted while that connection still needs them survive in encrypted
temporary segments. The standby replays the original frames in order.
A segment waits until every write in it is synced. Catch-up or disconnect
releases the local files. Scratch space still depends on the backlog.
Monitor disk usage and replay rate when new writes outpace the standby.
A permanent throughput deficit cannot be resolved by retention alone.

The loopback regression forces 96 writes between pages, twelve times
the test window. The old implementation copied the database twice and
replayed zero writes. It must now replay the intervening writes and end
with matching contents. The normal replay budget remains unchanged.

**Verification on Pluto, 2026-12-22.** Panic on the Common Recommended
Environment with eleven service processes and the unchanged default replay budget (seed 4427512187158166363)
verified five alternating handovers. The successor was first observed
0.88 to 1.50 seconds after injection. Audit recorded recovery of both
blackouts in 10.53 and 15.96 seconds. No replay-window refusal appeared in
the roll log. These are service readiness results. The delivery checker
also flagged documents still waiting after its 60-second threshold.
That needs separate reconciliation before drawing conclusions about loss.

Count acknowledged Journey IDs through final delivery or explicit failure.
A `subscription.routed` record alone cannot prove delivery. The Ledger
blackout tests now also check all three pending persisted Debatch Journey
IDs, their order and payloads after restart.

The Ledger reconciliation test also restarts a standby during repeated
two-destination delivery. It checks that copying advances while traffic
continues, waits for equal durable positions, then requests an orderly
handover. It checks every acknowledged Journey on the former standby,
checks that this peer became primary, and checks the IDs again after a
blackout. The unmatched Message must remain in DMQ throughout. This
covers a controlled handover and subsequent crash. A missing writer
without a witness still blocks promotion by design (ADR-0056).

Treat permanent loss of the writer separately. Local sync can leave an
acknowledged write on just one disk. A witness can arbitrate ownership
but cannot reconstruct missing bytes. Test this boundary on disposable
embedded stores before promising zero loss. For an external database,
verify its commit and failover guarantees in its adapter. The deployment
scripts alone do not demonstrate those guarantees.

## 46. A delivery across nodes is 1.2 ms behind one node's in the System Tests

**At GA:** after GA. A delivery across nodes 1.2 ms behind one node's loses
nothing, where BizTalk's MessageBox is polled every 500 ms by default.

One defect by the millisecond rule, open. What is built (2026-11-12;
ADR-0018, ADR-0066, ADR-0027, ADR-0028 and ADR-0067, amendments of that
date): a node waits on its queues in Xmip Storage (`XmipStorage::
wait_queues`), and its send step, and its Work Process step, read a queue
the moment another node's Publication, hand-on, turn or Replay puts a
Journey in it, from what is due in it as the wait's answer carried it, with
no read of their own first; a Journey behind another Stream of its
sequence, and a turn its Instance did not take, wait through the same wait
on the sequence's head, the Instance as read and each key no Instance holds,
and are taken up the moment any node moves one; a Message's place, Journey
and Message are read under its claim as one request
(`XmipStorage::read_claimed`); and each sending node times every send step
by step, each Send Port's record saying the median of each step
(`send_step::Steps`). `[tuning] send_scan` and `work_scan` are only the
bound on one wait. The node-to-node sync plane (ADR-0067) is not built for
any of it. **And the claim a send scan takes is answered once readable**
(`XmipStorage::claim_ahead`; over the wire one request and two frames, wire
operation 40, answers 4 and 28), the send prepared while it syncs and its
far end letting it out only once it is durable — a technology that holds
its last step at that step, every other before its first byte — and a send
whose claim never is abandoned unseen (the owner, 2026-11-12: *Do as you
recommend*, *Go ahead*; ADR-0018, third amendment of that date).

**Where it stands.** In the System Tests, twelve rounds on C1, the median
from drop to arrival: 10.9 ms on one node, 14.8 to 19.8 ms across nodes;
like for like, one Send Port sent by L1, 14.8 ms from R1 against 10.9 ms
from L1 itself, 3.9 ms apart where it was 6.1 ms that morning (ADR-0028,
second amendment 2026-11-12, the rolls of 09:01 and 10:31). Over the wire on
its own, the runtime's timing program sends a Message another node
published 0.17 ms after one the sending node published itself (`woken.rs`;
ADR-0018, second amendment 2026-11-12).

On 2026-12-20 the measured loopback run on Pluto missed the 1 ms
cross-node limit. With RocksDB the fastest-of-five figures were 9.527 ms
on one node and 15.290 ms across nodes, a 5.763 ms gap. The medians over
201 deliveries each were 15.942 and 15.886 ms respectively. Six diagnostic
runs of the same TLS workload with the encrypted in-memory Ledger gave
gaps of 0.099–0.163 ms. Each checked that the wake carried the due work
without a further read. These runs isolate the storage backend. They do
not establish which part of the durable path caused the spread.

ADR-0018 now applies the millisecond limit to the in-memory comparison.
On Pluto the new run gave 213 µs locally and 332 µs across nodes. With
RocksDB the corresponding full delivery times were 9.263 and 14.910 ms.
Both runs verify delivery and the absence of a redundant due read.

**What is left, on the sending node, per Send Port** (the roll of 10:31):

- **The claim, 0.37 to 0.58 ms**, the readable round trip, where it was
  3.4 to 5.8 ms with its sync on the path; like for like, one Send Port sent
  by the node serving all three stages, a delivery from another node is
  1.2 ms behind one the node received itself, where it was 3.9 ms
  (ADR-0028, third amendment 2026-11-12, the record roll of 18:54). What is
  left of the 1.2 ms is the send of a Stream another node received, 1.36 ms
  longer than one handed in memory, its chunks read over the wire, below. **A technology that cannot hold its last
  step waits for the claim's sync before its first byte**, the read and the
  sequences overlapping it only: on machines of their own the System Tests'
  Send Ports are SFTP, which holds next, then FTP and FTPS, then the SQL
  family through one helper, each in a piece of its own; SFTP and FTP write
  their target in place until then, so a reader listing the far end can
  take a file half written.
- **Its place, Journey and Message, 0.28 to 0.40 ms**, one round trip,
  needed under the claim: the page that found it may be older than the
  claim (0.77 to 0.96 ms as three reads until that day); under a claim
  answered once readable it overlaps the claim's sync.
- **Its Stream's chunks over the wire**, about 0.64 ms on the one Port sent
  both ways: the send taken from its queue 10.10 ms against 9.46 ms handed
  in memory, which reads what its receive held. Not timed apart from the
  send yet.
- **The wake 0.02 to 0.05 ms and a send thread 0.03 to 0.05 ms**, under
  the rule; its sequences, 0.18 to 0.28 ms, are the same on one node.

## 47. Debatching recovery after interrupted staging

**At GA:** required. A failed or interrupted batch must leave no orphaned
child Streams. A retry must distinguish a committed batch from one whose
worker stopped before publication.

Decided 2026-10-22 and 2026-10-27 (ADR-0031, amendments of both dates;
ADR-0066, amendment 2026-10-27): debatching runs on receive and in a Xmip
Work Process, one splitting implementation called from both, a splitting
unit of the capability `debatch`; batching runs only in a Work Process
(the owner: *It is not stream friendly.*). A debatch is all or nothing,
its records in their inbound order, each written as soon as it is
complete and routed only once every record is split and validated, each
then a Journey of its own carrying three values that keep the records
together (drafted `debatch.message`, `debatch.position`, `debatch.count`).

**Built.** The standard Debatch unit recognizes a configured literal
delimiter. Receive and compiled Work Processes use the same incremental
splitter and can stage each complete record under its parent in the Ledger.
On receive, the Location and Port checks run per record. Framing and
validation failures are collected by position. Private Streams are discarded
on rejection. A successful publication or Work Process turn releases the
private markers in its own transaction. A late discard leaves committed
children intact. The configured record count and record size are required.
The whole input can exceed the normal ceiling on the large lane when no
whole-input preparation step is required.

**Built.** Small Debatch inputs can commit children inline. Private Streams
staged by current writers have a durable directory and an inactivity lease.
A replacement writer can reclaim them without the old worker. Batch can
avoid retaining a second list of member Messages. Encoding borrows the
ordered Sections. A Receive worker releases through its sealed parent
and leaves later groups to their workers. See the runtime model
for `batch_persist` and `debatch_persist` in node tuning.

**Open.** Old unindexed private Streams cannot be enumerated. Known
Debatch parent and Stream IDs allow a verified private child to rejoin
cleanup on retry or explicit reindexing. Unknown IDs and Streams without
proof of private ownership remain outside automatic recovery. A stalled
worker that makes no progress for five minutes can lose its private children.
The runtime checks estimated metadata against a shared budget, which bounds
admission but does not measure allocator or database overhead. A retry of the same
publication preserves identifiers. Receive now records a stable source key
with publication or sealing, including across restart. Anonymous retries
remain indistinguishable. Indexed receipts have a configurable capacity
and optional replay window. Older unindexed receipts remain protected
outside that limit. At capacity, new identified inputs retry until
headroom or eligible expiry. Storage reclaims interrupted private originals
and contract-conversion outputs in pages. The original and published
payload survive, as do complete authorized originals refused at Message
creation. Message-level identification can require staging the entire
Stream before admission. See
“Redelivery after a lost Receive acknowledgement” in the runtime model.
Persisted Receive debatching now prepares
children separately and releases sealed groups in pages. Queue readers
can see a prefix during release. Work Process Batch membership, Section
metadata and legacy transfers can still grow with record count. The Message
reader validates Section descriptors in place and resolves them in order.
The encoded record and final Section list still occupy memory together.
Combine and the Ledger reader now share their completed Batch vectors
without copying the Section array into another allocation. A waiting
Instance still transfers the complete checkpoint on each turn. The sole
compiled Batch can now keep previous IDs encoded until Combine. Total
checkpoint traffic still grows quadratically across a long series of
single arrivals. The writer now borrows the earlier checkpoint during
its version check and uses those fields to update the index. A
Work Process Debatch still holds staged descriptors, encoded records and queue
entries for one atomic turn. Inline children now go directly into the final
write one at a time. Automatic Batch caches reserve their estimated cost
against the shared Debatch allowance. Explicit in-memory Batch caching and
the assembled output Section list remain outside that reservation.
Storage consumes input chunks and Message records one by one while the
atomic write still holds all staged rows. Compiled Debatch releases each live child and
its Journeys after preparing their records. Pickup totals grow with the
number of subscriptions. Loaded units still exchange child arrival and
publish lists. The loop guard now
counts the Debatch call once for its ordered output. Persisted Receive uses
a separate paged path. The writer releases non-cacheable records as it
seals them. The writer now drops decision lookups before encryption
and enforces the cache allowance as rows arrive. Large encrypted writes
use a reusable page inside one SQLite transaction or one native RocksDB
WriteBatch. The staged rows, index entries and native RocksDB batch still
scale with the atomic decision. A single record can exceed a page target.
Engines implementing only the slice API collect pages for compatibility.
Replicated writes within the replay allowance keep a packed copy.

A Linux probe on Pluto (2026-12-21) wrote one atomic group of 65,536-byte
records through Copied with a 1,048,576-byte replay allowance. It sampled
process peak resident memory immediately before and after the write,
with all input already resident. Every record was read back and checked.
These are individual measurements, including native engine allocations.
They exclude the input and do not measure a whole Work Process.

| Records | Input (MB) | SQLite extra peak (MB) | RocksDB extra peak (MB) |
| ---: | ---: | ---: | ---: |
| 256 | 16.8 | 6.3 | 35.3 |
| 2,048 | 134.2 | 6.3 | 270.7 |
| 8,192 | 536.9 | 7.0 | 1,078.6 |

**Native RocksDB investigation, 2026-12-21.** Pluto reproduced the peak
with RocksDB 11.8.1 alone, reusing one synthetic value. The native batch
held 537,411,596 bytes before submission. The program's RSS rose by 537.6 MB
during assembly and peak RSS rose another 540.9 MB during the write.
The [memtable insertion code](https://github.com/facebook/rocksdb/blob/v11.8.1/db/memtable.cc#L1060-L1090)
allocates and copies entries while the batch still exists. These
measurements include allocator and engine overhead. Preallocating the
batch, reducing the write buffer, deferring sync and a disposable control
without the WAL each left the extra peak above 1,076 MB.

A second native test compared plain WriteBatch with TransactionDB
[WriteUnprepared](https://github.com/meta/rocksdb/wiki/WriteUnprepared-Transactions).
Three alternating runs per method used fresh databases, 8,192 distinct
32-byte keys, 65,565-byte values, compression off, a 67,108,864-byte
write buffer and one explicit WAL sync after commit. The unprepared
transaction flushed at 1,048,576 bytes. Timing covered insertion through
sync, excluding database open and readback. Every value matched before
and after reopening. These are native engine results only.

| Method | Median extra peak RSS | Median elapsed | Range |
| --- | ---: | ---: | ---: |
| WriteBatch | 1,079.6 MB | 1,042 ms | 1,034–1,081 ms |
| WriteUnprepared | 209.9 MB | 835 ms | 835–841 ms |

TransactionDB started about 67 MB higher. A smaller 4,194,304-byte
write buffer kept the extra peak near 64 MB for 16,384 records, but
writes stalled. For 2,048 records its median was 2,049 ms versus 217 ms
at the larger buffer. Separate checks saw no uncommitted keys through
the database reader, after rollback or after process exit before commit
with the WAL synced. No machine power loss or Xmip failover was simulated.

Next, test the native policy behind the existing engine interface in an
isolated build. The [native API](https://github.com/facebook/rocksdb/blob/v11.8.1/include/rocksdb/c.h)
has both settings. The current Rust binding lacks the corresponding
write policy and batch flush threshold setters. A local patch against
[rust-rocksdb 7c67cfa](https://github.com/rust-rocksdb/rust-rocksdb/blob/7c67cfa1e6b27775c466217ad4b80f036b340cb3/src/transactions/options.rs)
exposes both settings. All 25 TransactionDB tests passed on Pluto,
including visibility, rollback, commit and reopen. The patch has not
been submitted or adopted. Evaluate small-write overhead, repeated keys, index deletes,
existing database compatibility, startup recovery, snapshot readers,
replication and promotion before adopting it. Keep private Ledger staging
as an alternative. Independent visible writes would break atomicity.

Oversized replay uses an encrypted temporary file. File creation and
writing add latency under the writer lock. Disk use depends on the size
of writes and how long readers hold them. A failed file write during a
paged transaction aborts it. Raw changes already accepted by the engine
fall back to memory if their replay file cannot be written.
The public row-based history reader materializes individual rows on
request. Sending a large single change from memory borrows its key and value.
For large replica writes and snapshot frames the standby decodes each
key and value directly from validated pages. It still needs space for the
decoded changes in one logical record and a receive frame. Full copies
stop each database scan at the entry or byte target, whichever comes
first. An individual value can still exceed that target. Small frames
still use the ordinary decoder.
Send replays the ordered Section bytes on failover. Formats requiring
a new envelope or record separators still need explicit serialization.
Other record grammars need their own splitters. Literal delimiters do not
handle quoting, XML or EDI envelopes.

**Preparation recovery.** New multi-chunk Receive preparation outputs are
tracked until completion. Storage reclaims interrupted output in bounded
passes after inactivity. This does not discover older untracked chunks
or cover ordinary raw input writes.

**Streaming gaps.** Receive preparation still has an output ceiling. Convert and
some content paths still materialize bounded data. The Send path streams
the Section bytes but does not execute the full outbound preparation
chain described in ADR-0031. Verify on-demand text conversion, binary
pass-through, ordering and replay per Location before relying on that
chain.

## 48. The surfaces' library carries no technology's declaration

**At GA:** after GA. Every transport's settings are already offered and checked
on every surface; the contracts' settings there too is editing comfort a moving
user can wait for.

Decided by the owner, 2026-10-22 (ADR-0064, amendment 2026-10-22): the
runtime library the surfaces load carries every technology's declaration —
names, settings, kinds and words, not the technologies' code — so every
Location's settings are suggested and checked on every surface. Not built:
today the library carries what a node in its process loaded, which for a
surface is nothing, so no transport, contract or setting — the file Send
Location's `name` among them — is suggested in VS Code or on the desktop.
Each declaration is a `const` in its technology's crate, beside the code.
The owner chose the way the same day, from two (the other a catalogue
generated at build time): a `declaration` feature in each technology
crate, its code and its dependencies behind the default feature, so the
declaration stays placed once. The plan, its own work after the current:

1. A test that a technology built with its declaration alone pulls in no
   heavy dependency.
2. The crates in batches, each landed in its own repository.
3. A gathering crate last, which the surfaces' runtime build links every
   declaration through, since a platform service depends on no technology
   (`architecture.toml`).

Steps 1 and 2 begun 2026-11-26 (ADR-0064, amendment 2026-11-26):
`test/Declaration.Test.ps1` holds that a technology built with its
`declaration` feature alone compiles nothing beyond its capability's own
build and other technologies' declarations, and refuses a transport or
contract without one; every transport crate, the 86 transports and the
vendor crates aws and azure, and the 20 contracts have the feature, each
declaration in `src/declaration.rs`. Step 3 built the same day: the
gathering crate `xmip-core-declaration`, linked by xmip-core-operate's node
build, gathers every transport, so the language server, the desktop and
`xmip validate` suggest and check every transport's settings. The
gathering list is overruled as the way (ADR-0025 and ADR-0064, amendments
2026-12-06): a module takes part by its library on the path, and the
surfaces ask the modules, which problem 217 holds, the contracts and the
other capabilities' technologies with it.

## 50. Validation and the path languages hold a Stream whole

**At GA:** after GA. Every Contract validates a Message up to the node's
ceiling, which `[tuning] whole_chunks` raises, so a moving user's sizes
validate; streaming the other formats lowers memory alone.

The standard units stream (ADR-0066, amendment 2026-10-22), and the
contract technologies Validate calls, and the path languages Promote and
Demote call, mostly do not: they read `Stream::text` or `Stream::load`, so
what one holds grows with the payload. Recorded as the owner's rule asks
(*streamed, bounded in memory*), each with its bound and why:

| Technology | Holds | Why |
| --- | --- | --- |
| `json-schema`, bare | a piece and one string | streamed since 2026-10-22: well-formedness read through `serde_json`'s reader and discarded |
| `json-schema`, bound | the document | the schema's keywords look across it (`required`, `oneOf`); a streamed evaluation is a validator of its own |
| `xml-schema`, bare | a piece, and the namespaces the open elements declare | streamed since 2026-12-02: well-formedness read through the reader streamed (`codec::xml::streamed`) by `codec::xml::well_formed`, which refuses what the tree refuses in the same words at the same byte, the namespace rules in one place for both (`codec::xml::namespaces`); a refusal placed by line and column read again from the Stream's start |
| `xml-schema`, bound, `schematron`, `wsdl` | the document, as the estate's one XML reader's tree (`codec::xml::tree`); a bound `schematron` also as `sxd-document`'s model, filled from it for the `XPath` engine (2026-11-13) | the XML Schema subset and Schematron's XPath read a tree |
| `csv` | a piece and the record that straddles it | streamed since 2026-12-02: the records read through `message::record`'s streamed walk, each placed by the line it opens on; its piece cut now reads a quote as the walk does, where every quote toggled and a quote inside a field cut a later quoted field in two |
| `fixed-width` | the text | the record walk takes a slice; `message::record`'s streamed walk is what a streamed check reads through |
| `edi-edifact`, `edi-x12`, `hl7-v2` | the text and its segments | the envelope checks count segments across the interchange; a streamed reader keeps the counts and one segment |
| `yaml`, `toml`, `avro`, `protobuf`, `fhir`, `openapi`, `asyncapi`, `graphql-schema`, `sql`, `toon`, `regex` | the text or the bytes | each parser reads a slice |
| path languages (`xpath`, `jsonpath`, `dot`, `json-pointer`, `fhirpath`, `index`, `regex`) | the form they parse, once per Message | a path reads a parsed form shared by every path of the Message; a promotion that stops early (a Content Selector's `stream-prefix`) is a reader of its own |
| `edi` and `hl7-v2` paths | the text, and one segment as a read walks it; a write the whole interchange or message | a read walks the whole text by the one segment walk (`message::segment`, 2026-11-15) through its syntax and cuts only the segment it points at, so a malformed one is refused as before (`edi` 2026-11-14, `hl7-v2` 2026-11-15); a write edits the tree it writes back |

Each holds it once however many gates read it (`Stream::load`,
`path::Content`). CSV and bare XML stream since 2026-12-02, the cheapest
first, as the owner decided that day (*Yes, go ahead*), each held in
bounded memory over a Stream of 1,200,000 records (`xmip-core-unit`'s
`tests/bounded.rs`, what the test program allocated counted). Every row
that holds the document is bounded since by the node's ceiling, not by
the payload: at a Receive Location its Stream is read whole only up to
the Location's ceiling, `[tuning] whole_chunks`, and a step asking for
more is refused in words before the sender is told (problem 38,
*Repaired 2026-12-02*; `runtime-model.md` section 3). What remains: the
other rows read their payload whole up to it; a contract's `identify`
reads it whole, CSV's and XML's too; and the order of the rest is the
owner's to decide.

## 51. A module is updated only on the end user's request, and no surface asks yet

**At GA:** after GA. An operator updates a module by saving its new version in
the configuration, much as a BizTalk or Mule user redeploys to update; an
update act on every surface can follow.

Decided by the owner, 2026-10-22 (ADR-0045, amendment 2026-10-22): *The
offline units may be updated, but on the end user's request, after a
review.* A module's version is pinned by the configuration
(`[modules.manifest.identity] version`) and nothing updates it by itself;
updating is an operator's act on every surface — showing what changes (the
version, the manifest, the dependencies, the offline declaration), taking the
end user's approval, audited (ADR-0062). Not built: no surface offers the
act, and no review is shown.

The broader online-node acquisition and internal distribution path is
problem 673. This entry owns the reviewed module-update action, not the
transport and staging of software throughout the estate.

## 52. CMS and JOSE have no engine

**At GA:** required. A BizTalk user who signs or encrypts with the MIME/SMIME
Encoder outside AS2 finds no CMS engine at GA; the JOSE engine can follow.

Encryption and Signature take `format = "cms"` and `format = "jose"`
(ADR-0066, amendment 2026-10-22), and no engine implements either: a step
naming one is refused when it is opened, in words. OpenPGP's engine, `rpgp`,
is built. Neither format streams as its common forms are written — CMS in
DER needs its lengths before its content, so a streamed CMS is BER with
indefinite lengths, which `xmip-core-library-asn1` refuses; a JWS or JWE in
compact form spells its whole payload in one token — so each is a design of
its own, and the dependency (the estate's `aws-lc-rs` and asn1 reader, or a
third party's) is the owner's to choose. A key protected by a passphrase is
not opened by any engine yet: where a passphrase is kept is the secret
capability's (problem 29). Since 2026-11-16 the JWS format itself — read
compact or flattened, signed flattened, its keys over aws-lc-rs — is
`xmip-core-library-jose`'s (ADR-0050, amendment 2026-11-16), which a JOSE
engine would build on; JWE is not built.

## 53. The XSLT engine pulls in url's DNS lookup

**At GA:** required. BizTalk maps are XSLT 1.0, and no node links an XSLT
engine, so a moving BizTalk user runs none of their maps.

Stylesheet's first engine was `xrust` (XSLT 1.0, Apache-2.0), built as
`xmip-core-transform-xrust`. It depends on `url`, not optionally, and
`url`'s `Url::socket_addrs` resolves a host name through the standard
library's `ToSocketAddrs`: a name lookup over the network. The offline gate
(`test/Offline.Test.ps1`, ADR-0045, amendment 2026-10-22) admits no crate
that can reach a network, even where nothing calls it, so the engine is not
linked and Stylesheet has none: a step naming one is refused when it is
opened. The repository `xmip-core-transform-xrust` is mounted at
`module/core/capability/transform/xrust` since 2026-11-28 (the owner, that
day: *Mount the rest, they should have code*), a member of the estate's
workspace that no unit and no node build links, so the gate, which reads
only what the standard units compile, still holds. Open: an XSLT engine
whose dependencies reach no network — `xrust` without `url`, upstream or by
its fetcher taking a path, or another engine — and, for `xrust`, the XML it
reads with its own parser (problem 237).

---

## 54. Human tasks and waiting on people

**At GA:** after GA. Neither BizTalk nor Mule 4 runs human tasks itself,
BizTalk users adding SharePoint or another product, so a moving user keeps that
work outside Xmip at first.

The owner, 2026-10-22, of the Work Process's BPMN 2.0 subset: *Human tasks,
waiting for an email, text or a phone call can wait.* A BPMN `userTask` or
`manualTask` is refused in words today (`xmip-core-process-bpmn`'s
`refused.rs`; ADR-0066, amendment 2026-10-22): Xmip runs no human workflow,
and a Work Process is not one unless that workflow is represented by Xmip
configuration and runtime state (`runtime-model.md` section 22). Later: what a
task for a person is in the Ledger, who may complete it and on which surface,
and how a reply by email, text or phone reaches the waiting Instance — most
likely a Receive Location whose Messages correlate to it like any other.

Beside it, recorded the same day: **other design formats come later**, each a
technology behind `process::DesignFormat`. WS-BPEL 2.0 is one. The Open
Workflow Specification is another only where a technology for it can be built
that explicitly works offline: its catalogs, `use` resources and endpoints may
name remote documents, and such a technology resolves locally only and
refuses a remote reference at design and compile time (the owner,
2026-10-22: *We can only use standards, code and compiled units that
explicitly work offline!*).

## 55. Failures are accumulated and reported as a summary with details

**At GA:** after GA. BizTalk stops a pipeline at its first failure, so
gathering every failure of a step into one report goes beyond what a moving
user has today.

Decided by the owner, 2026-10-27 (ADR-0013, amendment 2026-10-27):
*Failures during processing (Receive, Promote, Transform, Processing,
Demote, Send) shall be accumulated. The caller shall get a summary and
detailed information of what failed. Each failure would be tedious to
handle*, and *The same goes for Prepare, summarize failures, then report
back.* So in Prepare, Receive, Promote, Transform, Processing, Demote and
Send, a stage goes on past an item that fails, gathers every failure, and
fails once. And the same day: *All failures in each stage through Xmip
shall report what, where and if possible why. Like a compiler, just
batched per stage.* Each failure says what (a code and a message), where
(the stage, the artifact, the place inside the data) and why where known;
a stage's report is a summary line, then a block per failure.

**Built**: the shape, `xcore::Outcomes`, `xcore::Succeeded`, `xcore::Failed`
and `xcore::Place` (the field names decided with the owner's leave: `stage`,
`item`, `total`, `succeeded`, `failed`; `position`, `artifact`; `code`, `message`, `stage`, `artifact`, `at`, `cause`;
`position`, `offset`, `line`, `column`, `path`), and debatching reporting
through it (`xmip-core-runtime`'s `split`: code `record-refused`, the
unit as the artifact, the record's position). A splitting unit says only
a reason today, so a record's finer place and cause wait for the unit
trait to carry them.

Also decided the same day: *Receive, stop with accumulated errors.*
*Process, stop with accumulated errors. Send, stop with accumulated errors.
Sometimes the error has to burst out, that is fine. But it is preferred to
get accumulated errors per stage.* A stage collects every error it can;
where it has any, the path stops at the end of that stage and reports
them, and no later stage runs, not even as a trial. A failure that cannot
go on may stop the stage at once, reported in the same form.

**Open**: every other stage. Which items a stage counts — a Preparation's
steps, a receive's Streams, a send's Locations — is each stage's to say.

## 56. A store capability has no module ABI section

**At GA:** after GA. A store section in the module ABI removes duplicated store
code and opens a seam for third parties; a moving user does not meet its
absence.

Decided by the owner, 2026-10-27, resolving problem 7: *Why not use the
ABI, there shall not be any duplication of code unless it is modulewise.*
A store is a capability with a section of its own in `xmip_module.h`; each
store technology — postgres, aws-s3, elasticsearch, otlp and the rest — is one
loadable module behind it, written once; audit, report, observe, retain
and archive stay five modules, each with its own policy and tables, and
each reaches its store through that section. Not built: the section, its
Rust mirror in `xmip-core-abi`, and the five moved onto it.

## 58. Resilience and exclusiveness are not pluggable

**At GA:** after GA. Xmip's own resilience and exclusiveness serve a moving
user as BizTalk's and Mule's built-in ones do; making them pluggable can
follow.

Decided by the owner, 2026-10-27, resolving problem 9: *I thought we left
exclusiveness behind us* (ADR-0024), and *There might be someone else who wants
to do better on 'resilience' and 'exclusiveness'.* Resilience and
exclusiveness — the Correlations and the claim through Xmip Storage —
become pluggable capabilities, each with a section in `xmip_module.h`, Xmip's
own the built-in default. Not built: both sections, and Xmip's own
resilience guards and Sequence behind them.

## 59. A claim no authenticator checked

**At GA:** after GA. Every claim is checked before authorization on receive, on
the operate plane and at Xmip's SSH and FTP servers; hardening against a
compromised web host goes beyond either platform.

The owner, 2026-10-29: *First you present your identity, then you get
identified. Then we look to authentication, does your identification hold
up. When authenticated we look for Authorization, then you may enter your
load, stream.* No claim may reach authorization, or be recorded as proven,
without an authenticator having checked it (ADR-0019, amendment
2026-10-30). The receive spine already was so. Landed 2026-10-30: the
Message Context's `proven` read from the gate's verdict, not the
mechanism's catalog; every claim beyond one a layer recorded as claimed
(`IdentityFacts::unchecked`). Landed 2026-10-31 (ADR-0019, amendment
2026-10-31): a fourth verdict, `vouched`; each Receive Location's minimum
per layer, `accept.transport` and `accept.message`, `proven` where absent,
checked in `authorize::authorize` before any policy is asked; and the
broker's word, `broker`, vouched where the transport's own connection
proved the broker and claimed otherwise — `aws-sqs` over `https://` the
one transport that proves it today.

Landed 2026-11-01 (ADR-0009, amendment 2026-11-01):

- **The operate plane's caller, through the one gate.** The plane's claim
  is run through `authenticate::authenticate` (`plane::caller`): a
  certificate's subject as `mutual-tls`, verified by
  `authenticate::Handshake`, the handshake's rule moved down from the
  technology, and the local endpoint's account as `peer-credentials`,
  verified by `authenticate::PeerCredentials`, both beside `Circumstance`;
  `plane::role::admitted` takes the authenticated identity, only a proven
  one anyone; `xmip_caller_proven_v1` answers the proven caller of a
  secure session (section 21) and `xmip_act_admitted_v1`'s `proven` byte
  is deleted; `GatedOperator.Proven` is deleted, `ProvenCaller` reading
  the runtime's answer alone (`ProvenConnection`). Today's rule stays: a
  caller nothing proved acts on nothing. Closed the same day: the screen's
  gate takes an opaque handle the runtime handed out for a caller it
  proved (`plane::held`; `xmip_caller_proven_v1`, `xmip_caller_hold_v1`,
  `xmip_caller_release_v1`, `xmip_caller_named_v1`,
  `xmip_caller_process_v1`), never a name; a handle released, revoked
  with its listener, past its certificate or forged is no one; and the
  desktop's caller is the account the runtime reads from the operating
  system, `GatedOperator.HostUser` deleted. Then the node decides for a
  caller a web host relays (ADR-0009, the amendment after): an identity
  `[operate] relay` names hands the node the browser's certificate
  (`Vouch`), which the node verifies against its own anchors and gate
  before it answers a handle of its own (`plane::vouched`); every call for
  the caller names it (`xmip-caller`), the act admitted by the caller's own
  role, never the relay's, and audited `through` the relay; the host lets
  it go (`Unvouch`); `xmip_remote_act_v1`, `xmip_secret_v1` and
  `xmip_secrets_v1` take the caller. Then the browser's handshake is bound
  to the node (ADR-0009, amendment 2026-11-02): the node issues its relays
  fresh nonces (`Nonces`, `plane::fresh`), the host binds them into the
  `ServerHello` random and hands each node the recorded transcript
  (`tls::possession`), and the node vouches only once the browser's
  CertificateVerify verifies with its certificate's key, the random holds
  its own unspent nonce, and the server certificate is the relay's own
  listener (`plane::possessed`); TLS 1.3 and 1.2 alike, no session resumed.
  Open, for the owner: a compromised host can act only for a browser that
  made a fresh handshake with it, and for as long as it keeps the node's
  handle; ending the browser's TLS in the node itself takes even that away.

Landed 2026-11-01 (ADR-0019, amendment 2026-11-01):

- **The SSH and FTP servers check the password.** Xmip's server sides
  for the loopbacks and the System Tests' far ends are handed the check
  rather than linking an authenticator, since identity presentation is
  not a transport's (`architecture.toml`): `net::login::Offered` (user,
  secret) asked of a `net::login::Check`. `ssh::userauth::serve` admits a
  password only where the check admits it and lets a client go after six
  requests; the FTP session answers `PASS` 230 only where the check
  admits the user `USER` named, refuses `anonymous` and `ftp` before any
  check is asked, and answers every command but the login's 530 until
  then; the SFTP far end chooses a directory only by a name the check
  admitted, or a verified key signed for. The check is
  `authenticate/password`'s (`PasswordAuthenticator::admits`); the
  loopbacks check the one login their near end presents
  (`net::login::only`); the System Tests' drop box mints each Party's
  password per server, and the real nodes' far end mints each
  Location's, sets it on the Location's node through its operate
  listener (`far-end.<user>`, named by `configure::placed`) and keeps
  only the verifier. The built-in SFTP login `xmip`/`xmip` and the FTP
  client's anonymous login are deleted: a Location that names no secret
  presents nothing, and Xmip's servers refuse it.
- **The SSH server checks the key.** A key offered is
  `net::login::OfferedKey` (user, public key blob) beside `Offered`, and
  the server is handed one check for both (`net::login::Offer`):
  `ssh::userauth::serve` verifies the signature, then admits the key only
  where the check admits it for the user it names. The check is the
  `ssh-key` gate's (`Verifier::admits`, the lookup and narrowing its
  `verify` uses); a loopback admits the one key its near end presents
  (`net::login::only_key`, through `sftp::Credential::admitted_as`), and
  the System Tests' drop box and real nodes' far end enroll no key. The
  SFTP far end chooses a directory only by a name the check admitted,
  with its password or its key.

## 60. What each transport does with what it refuses, and where it resumes

**At GA:** required. A Mule user's Kafka listener resumes at its committed
offset, while Xmip's Kafka and Kinesis Locations read again after a restart,
and a refused IBM MQ message never reaches its backout queue.

Follow-ups queued while transports were built in October, written down on
2026-11-05 from working notes that never reached a record. None is the
owner's ruling; each is a gap in a built transport.

- **Where a reader resumes:** Kafka's and Kinesis's cursors kept through Xmip
  Storage; a lease for SQLite; a polled read remembering the last value it
  refused.
- **What a refused Message becomes at its source:** IBM MQ's to the queue's
  backout queue (`BOQNAME`); Service Bus's dead-letter over AMQP; IMAP's
  moved to a folder.
- **The wire:** library-net streaming bodies rather than holding them; an SSH
  channel of Xmip's own; a 401 answered with the challenge of the
  Location's authenticator.
- **To check:** the clause numbers cited for DNP3, Zigbee, LoRaWAN, J1939
  and BACnet.

Updated 2026-12-24. The runtime now counts and audits rejected datagrams
through the shared transport receive boundary and continues on the same
Location. Ethernet, HART and Bluetooth report consumed frame decode failures
through that boundary too. Listener setup and I/O failures remain separate.

Still open from the 2026-12-06 review: an OPC
UA Receive Location stops on a value read with any status but Good
(`opc-ua/src/lib.rs`, lines 199 to 201), where Uncertain, or a Bad its
device clears, is what a server says while a sensor recovers.

## 61. No test holds an FTPS data connection to resuming its login's session

**At GA:** after GA. FTPS data connections already resume their login's TLS
session; only the test against a server that insists on it is missing.

Found 2026-11-10, when TLS session resumption was turned off in
`xmip-core-library-tls` (ADR-0033, amendment 2026-11-10). The ftp
transport builds a client configuration for each login
(`tls::ClientSettings::login`), so a login's data connections resume its control
connection's session, which a server insisting on reuse checks (vsftpd's
`require_ssl_reuse`, on by default). Xmip's own FTP server insists on
nothing, so no test fails if they stop resuming. Left: a test against a
far end that refuses a data connection that is not `Resumed`.

## 62. A Party per Location

**At GA:** after GA. Traffic is drawn from and to the Party facing each node;
drawing it at the Party each Location takes is a finer view a moving user can
wait for.

Found 2026-11-11, building motion that follows traffic (ADR-0052,
amendment 2026-11-10). The traffic between real nodes is drawn since the
same day, measured where it passes: each Storage node counts, from their
answers, the Publications each node of the cluster wrote into it and the
Journeys each took on from it, and draws them; the roll merges what each
node it reads drew of itself, so RX → DS1 → TX moves at the rate measured.
From and to is said on every observation since the same day, once in
observe, and each Subscription publishes the Send Ports it reaches
(ADR-0052, amendments 2026-11-11). What a primary ships to its standby is
counted per standby, by the node its certificate names, and drawn DS1 →
DS2, *copies to*, at the rate measured, since 2026-11-13 (ADR-0052 and
ADR-0056, amendments 2026-11-13); every node is related by its roles, and
a Party faces each node on each side, *TX-Party n* and *RX-Party n*, since
the same day (ADR-0052, amendment 2026-11-13, the cluster's nodes related
and stood by role). Who acted is answered since 2026-11-13: an act asked
at a node's door is written to Xmip Storage with who asked, the relay they
came through and the door, and audited so at the node that takes it, and
the roll carries no act (ADR-0014, amendment 2026-11-13). The Party a Send
Port names is drawn by its name, and from and to end at it, since
2026-12-09 (ADR-0052, amendment 2026-12-09). Problem 458 added
configured sources on Receive Locations and Ports. A shared machine
still shows its associated Parties together. Its aggregate traffic
cannot identify which caller sent a particular Stream.

## 63. The board and the Topology measure a rate in two places

**At GA:** after GA. The board and the Topology state one traffic over
different windows; nothing is lost or misplaced, and stating one rate is a
refinement.

Found 2026-11-11, in the review of motion that follows traffic. The
Monitor board and the prompt read a rate of Streams, Journeys and Messages
from `FigureFlow.Between` in `Xmip.Surface`: the rise between the two
publications a reader saw, one round, a fall read as unknown. The Topology
reads what `observe::topology::window` stated at the publisher: over thirty
seconds, a fall measured from the new start. For one node the board can say
`0/s` in a quiet round while the Topology says `0.5/s through it`, and a
burst reads far higher on the board than on the line. One rule is wanted:
the publication carries the window's figures per scope, `FigureFlow.Between`
is deleted, and every reader takes what was stated — the ABI, the CLI,
PowerShell, the prompt and the GUIs alike.

## 64. The configuration groups routes in Xmip Applications, not integrations

**At GA:** required. The owner chose the integration in place of the Xmip
Application with no alias, so every cluster file a moving user writes at GA
would break if the change came after it.

Decided by the owner, 2026-11-11 (ADR-0064, amendment 2026-11-11), shown
BizTalk's Applications: *I do not like the BizTalk way, I do not like
applications for integration*; and, asked whether an integration is one
path from a Receive Location through its Subscriptions and Work Processes
to a Send Location, and so the unit in place of the Xmip Application group:
*Yes it is, it never goes backwards, but there is replay.* An integration is
Receive Location, Receive Port, Publication, Subscription, a Work Process
where the route has one, Send Port or Send Port Group, Send Location; a
replay re-enters it forward as a new Journey with lineage
(`doc/architecture/integration-path.svg`). Not built: the code reads the
cluster's `[[xmip_applications]]` section. To build, the integration in its
place, with no alias:

- **configure**: the section and its one reading, `XmipApplication` and
  `parse_application` (`module/platform/configure/src/application.rs`,
  `section.rs`), the binding (`binding.rs`, `configure::bind`,
  `binding_problems`) and `module/platform/configure/doc/application.md`
  and `node-configuration.md`;
- **slicing**: `configure::slice` gives a node what it runs of each
  integration;
- **the runtime**: the execution tree takes those steps, and what a node
  publishes of a Subscription (`observe::Subscription`) names its
  integrations where it names its Application (ADR-0013, amendment
  2026-11-11);
- **the VS Code designer**: the views and references
  (`views.rs`, `references.rs`) and the Route view draw integrations, each
  one path, and *Put together* in the designer writes one;
- **the System Tests**: the RoundTrip Application of
  `test/core/system-test/configuration/Common Recommended Environment.xmip` becomes its
  integrations;
- **every surface**, in order: the ABI (`xmip_operate.h` section 10's
  views, edits and slices), the CLI, PowerShell and the GUI, which opens the
  cluster's configuration read-only (ADR-0064, amendment 2026-12-16);
- **the records**: `terminology.md`'s Xmip Application row deleted, and
  every document that names an Application follows.

For the owner before it is built: whether a binding names integrations or
the Locations they hold; and how a response is drawn on a path that never
runs backwards — a Work Process's answer carried back by the Receive
Location that took the request, or a far end's response Message on the
same Journey (`runtime-model.md` section 11).

Offline design promotion is available through
[the configuration package tool](../../module/platform/configure/doc/integration-promotion.md).
Bindings stay local to each environment. Both source and destination Locations
reuse Parties. The package records module requirements. Signed executable
distribution, installation probes, coordinated activation and rollback remain open.

Design direction, 2026-12-22. Group work under **Integrations** throughout
Xmip. Use the same integration identity in the designer, deployment plans,
debugger and Operations. A developer should be able to start at a Journey
and find the integration version, route and configuration that ran it.

Use the Dependency Report's existing configuration walk
(`configure::dependency`) to list required artifacts and capabilities.
Reuse report probing, including the Permission, Firewall & Proxy checks,
to test access from each eligible node in the selected environment.
Show the last observation, its time and any failure reason alongside each
requirement. Keep untested, unreachable and missing distinguishable. An
offline design still shows all dependencies. Probe results can change
without changing the design or inventing a route.

For each dependent integration and assembly (a module or other deployable
artifact), list the consuming integration and the nodes where it is
required alongside the nodes where it is actually installed. Show required
and observed versions, the reason for placement, and whether a node is
eligible for takeover. Include installed copies outside the required set.
Allow the reverse lookup from a node to everything it needs or hosts.
Calculate placement from the selected configuration's bindings, execution
priorities and capabilities. Keep node names out of Subscriptions. A node
that cannot be probed has unknown current inventory. Label any last known
version with the observation time.

The selected **Cluster** is the root. **All Integrations**, **All Dependencies**,
**All Resources** and **All Nodes** are its first branches. Keep unused resources
visible and show which integrations use a resource in its badge tooltip.
The Dependency Report describes navigation and the evidence available today.
Each integration
may contain sub-integrations, which may themselves contain sub-integrations.
Show them beneath their parent at every level. Keep the configured hierarchy
separate from dependency references. A shared integration can be referenced
from several branches without being copied or moved into them.
At each level, group **Dependencies** by resource type, including modules
and other integrations.
Expand each dependency to compare the Required and Installed versions
side by side for each node. Build the rows from the union of both sets. Bring
differences up to the parent branch so a collapsed tree reveals problems.
Keep a link to the probe evidence and a filter for differences. Link back
to shared dependencies and cycles instead of expanding them indefinitely.

For example, Orders and Returns can use the same contract. Show both
consumers before changing it, resolve compatible versions already present,
and show exactly what Orders needs to deploy or roll back independently.
Report missing dependencies, cycles and incompatible versions before
activation. Distinguish required artifacts and execution capabilities
from conditional routes selected by Subscriptions. A possible delivery
does not by itself require deploying both integrations together.

Test a shared contract upgrade with one integration still on the previous
version, including in-flight Journeys and a waiting Work Process. Verify
that a rollback leaves the other integration running.

## 65. Nothing shows how things are connected, integration by integration — **built per Application**

**At GA:** after GA. The VS Code designer draws each Application's routes and
the Topology its traffic meanwhile; a Quest naming every gap per integration
waits on the integration itself.

*Built per Application 2026-12-09 (ADR-0072, amendment 2026-12-09): the
Dependency Report reads a cluster's file whole, a row per Xmip
Application, through configure's one walk (`dependency::of`), each
connection said and each gap with its action — a design its node refuses,
work no node takes, a step no Subscription routes to, a module the node of
a Work Process is not given, a Party that presents nothing. Open still:
the row per integration, which waits on problem 64; what only a running
cluster answers — a node that runs, what it holds, the Dead Message Queue,
a filter nothing satisfies — which waits on the probe of a running node;
and the replay entry points and the audit events each step writes.*

Decided by the owner, 2026-11-11 (ADR-0072, amendment 2026-11-11): *What I
would like is a dependency tree, a Quest, to tell me how things are
connected within Xmip*; and *There is no such thing as a working
installation. There is only working integrations, hence a gap is a gap,
report it.* The Dependency Quest, on ADR-0072's seam, probes and changes
nothing, at three levels: the cluster with a tally of integrations, things,
connections and gaps; a row per integration, which works or has its gaps;
one integration in full, each step with what it needs (node, transport
module, secret, certificate, Party; a Subscription's filter and the
properties it reads; a Work Process's module) and what needs it, each link
live or not, the replay entry points with their lineage, and the audit
events each step writes. Every gap is reported, every time, with the action
that closes it, which the operator applies. What counts as a gap is the
assistant's draft, which the owner has not confirmed (the amendment lists
it). To build:

- **the Quest** in `xmip-core-report`
  (`module/core/operation/report/src/quest.rs`), listed in
  `Reports::standard()` (`catalog.rs`) as one that takes longer, not yet
  available until it is built; it reads the cluster's `cluster.xmip`
  whole, where the Regulation Quest reads one node's slice, and what a
  configuration cannot answer — whether a node runs, holds the secret,
  certificate or Party a Location names and carries the module a step
  needs, and what the Dead Message Queue holds — needs the probe of a
  running node, ADR-0072's *Left open* 4;
- **every surface**, in order, through the one answer every Quest has: the
  ABI (`xmip_report_v1`, `xmip_operate.h` section 25), the CLI (`xmip
  report`), PowerShell (`Get-XmipReport`) and the GUI (the Reports view),
  its row an integration, with no command of its own.

It waits on problem 64 for the integration it reports by.

## 66. No binding's draining, call back or latency is tested

**At GA:** after GA. Subscribing to Events from a C, .NET, Java or Python
program of its own goes beyond what BizTalk or MuleSoft give; its tests return
once a test can serve a node in its own process.

Since 2026-11-11 a program subscribing to Events names no Party: it is the
Party the account its process runs as proves to be, resolved through the
Parties of a node serving in that process (ADR-0019 and ADR-0065,
amendments 2026-11-11). No export lets a node serve in a binding's process
— `xmip_start_v1` validates and plans and runs nothing (problem 20) — so a
standalone C, C++, .NET, Java or Python program is always refused, and
each binding's tests prove that refusal alone. Untested since: each
binding's drain, listen and call back marshalling — .NET's
`RuntimeEvents.Subscription` and `EventFeed.Follow`, C++'s
`xmip_event.hpp` trampoline, Java's `Library.called`, Python's
`_CALLBACK` and `_copied` — and the near real time of ADR-0065 clause 2
through a binding: the .NET latency test was deleted, and the figures for
.NET, Java and Python are not measured again. The runtime's Rust tests
reach the C exports, never a binding's marshalling. To build: an export,
or the System Tests' test node, that serves a node in a test's process, so
the drain, call back and latency tests return in every binding.

Found 2026-12-06 by the estate code review: the untested marshalling
holds two faults that end the process. Every binding frees the policy
it handed before as it hands the next (`xmip_event.hpp`,
`authorize_by`, lines 305 to 312; Java's `Library.authorizeBy`, lines
134 to 157; Python's `authorize_by`, lines 306 to 326, which lets the
old one go before the hub holds the new; .NET's
`RuntimeEvents.AuthorizeBy`, lines 108 to 134), while the hub hands a
subscribe in flight the policies it read before the change and asks
them holding no lock (`cluster/src/delivery/gate.rs`, `Gate::policies`,
lines 28 to 31): a subscribe beside a change of policy calls into freed
memory. And C++'s listen trampoline catches nothing (`xmip_event.hpp`,
`trampoline`, lines 395 to 397), so a callback that throws unwinds into
the runtime's thread and the process aborts, against the boundary's
rule that nothing unwinds across it (specification, section 6), where
the policy's trampoline beside it catches everything. Needed with the
tests: a policy freed only once no subscribe can still ask it, and every
trampoline catching what its callback throws.

Fixed 2026-12-09 in three bindings by the bindings redo, open in .NET:
C++'s, Java's and Python's `Library` now keep every policy they hand for
as long as the library is loaded (`xmip_event.hpp`,
`Library::authorize_by` into `policies`; `Library.authorizeBy`, whose
arena is never closed; `Library.authorize_by` into `_policies`), so a
subscribe asking a policy handed before asks live memory, at the cost of
one small object held per change of policy; and C++'s listen trampoline
catches what its callback throws, as the policy's does. .NET's
`RuntimeEvents.AuthorizeBy` still frees the policy it handed before, and
the drain, call back and latency tests are still needed in every binding.

## 67. A node hands its process's hub no policy, and an act names its own actor

**At GA:** after GA. The process's hub admits nobody until it is handed a
policy and is reached only from inside the node's own process; tying it to the
node's policy and proven caller can follow.

Found by the trust path's review, 2026-11-11, and outside its piece.
Nothing in the runtime calls `Hub::process().authorize_by` as a node
starts, so the only policy an in-process subscriber is judged by is the
one the same program hands through `xmip_event_authorize_v1`: a program
grants itself what it may see (every binding's test and the C example hand
one that allows all). And `xmip_event_subscription_act_v1` audits the
`who` its caller passes as the actor of a pause, resume or remove. To
build: a serving node hands the process's hub its configured policy, which
`xmip_event_authorize_v1` cannot replace while it serves, and an act's
actor is the proven caller (`plane::caller::local_of`), never an argument.

Found 2026-12-06 by the estate code review, more acts that take their
actor from the caller. The table `xmip_operate_v1` hands out carries
`pause` and `resume` (`operate/src/ffi/table.rs`, lines 33 and 34, 173
to 225), which pause and resume a scope by a `who` the caller passes and
ask no role (ADR-0009, ADR-0014); no surface calls them, so the path is
dead and ungated. .NET's binding of `xmip_event_subscription_act_v1`
(`RuntimeEventSubscriptions.Act`, line 73) is called by tests alone. And
`--who` (`cli/src/invocation.rs`, lines 188 to 193; `run.rs`, line 39)
and PowerShell's `-Who` (`SecretCommands.cs`, lines 87 to 93, and five
other cmdlet files) say they name who acts as the node's audit records
it, where a node reached over its listener acts as, and audits, the
caller its listener proved (`runtime/src/plane/served/acts.rs`, lines 76
and 88 to 127), and reads no name an act carries. Needed besides: the
table's `pause` and `resume` deleted, or gated as every act at a node's
door is; and `--who` and `-Who` deleted, with their help.

## 68. A receive riding on HTTP terminates no TLS

**At GA:** required. BizTalk's HTTP and AS2 receives run over HTTPS in IIS and
Mule's HTTP Listener takes TLS, while Xmip's HTTP, AS2, AS4, Peppol and MSMQ
Receive Locations listen in the clear alone.

Found by the design review of 2026-11-10; the owner wants every protocol
to come directly into the node and to be safe on an open network. HTTP,
AS2, AS4, Peppol and MSMQ Receive Locations, and WebDAV's far end, listen
in the clear only: one entered `https://`, `as2s://`, `as4s://`,
`msmqs://` or `webdavs://` is refused as it binds (`http::server::listen`;
ADR-0033, amendment 2026-11-13), whether or not the node has a `receive`
certificate. So none of them can be received over TLS, and a Peppol access
point cannot be received on the network, whose AS4 profile requires TLS.
tcp already terminates TLS through the node's guard (ADR-0033, amendment
2026-10-19). Not built:

- **The connection read through the guard.** `http::inbound` (and the
  `transport::serving` it keeps callers on) generic over the stream
  `transport::Guard` answers, `tls::GuardedServer`, rather than a bare
  `TcpStream`, the handshake's peer written on the arrival as tcp's is.
- **Each technology keeping its guard.** `Configured::guarded_by`
  overridden by HTTP, AS2, AS4, Peppol and MSMQ: kept where the address's
  scheme asks for TLS, refused to be built without one, as tcp does.
- **One place deciding.** `http::server::listen` serving TLS where a guard
  is given and refusing a secure scheme only where none is.
- **Peppol's own address.** A Peppol Location is entered `peppol://`, and
  its access point binds through AS4, which reads the address under AS4's
  schemes; `peppol://` is not one of them, and there is no secure Peppol
  scheme.

Tests: a secure-scheme Location on a node with a `receive` certificate
serves a TLS client and refuses a plain one; on a node without, it is
refused at bind as now.

## 72. An S3-compatible endpoint that ignores `If-Match` receives an object twice

**At GA:** after GA. Only an S3-compatible store that ignores the `If-Match` S3
documents is affected, for an object rewritten during its pickup; a conforming
store avoids it.

*Narrowed 2026-11-20 (ADR-0024, amendment 2026-11-20): two nodes listing
one bucket never both receive one object. A listing claims each object it
hands over by writing `<name>.xmip-claim` only where none lies (S3 and
Azure Blob `If-None-Match: *`, Google Cloud Storage `ifGenerationMatch=0`);
a node lets go of its own claims as it starts again, and one gone for good
leaves its objects claimed and in place, the cluster's half of the
recovery open as for the file family.*

Found 2026-11-19 with the conditional get and delete (ADR-0024, amendment
2026-11-19), which hold an object store's read and delete to the version
listed (`If-Match`, `ifGenerationMatch`). What stays open: an
S3-compatible endpoint that ignores `If-Match` on DELETE deletes by the
name, so an object written again between the read and the acceptance is
deleted unread there; one that ignores it on GET hands over the
replacement's bytes under the old stamp, the conditional delete then
answers Changed, and the replacement is received again at the next
listing: twice, never lost. The azure-blob and google-cloud-storage
receives are checked only against their test sessions, which honor the
conditions as Microsoft and Google document them; whether Azurite or
another compatible endpoint honors them is not checked yet.

## 75. An S3-compatible endpoint that ignores `If-None-Match: *` writes an archived item over

**At GA:** after GA. Only a store that ignores `If-None-Match: *` is affected,
where an archived item can be written over and an object received twice; a
conforming store avoids it.

ADR-0040, amendment 2026-11-19, never writes an archived item over; the
aws-s3 archive holds that only where the endpoint honors
`If-None-Match: *` on PUT. An S3-compatible endpoint that ignores it
writes an archived object over, and the archive cannot tell. The same
endpoint takes every receive claim (ADR-0024, amendment 2026-11-20), one
node's over another's, so two nodes may both receive one object there:
twice, never lost.

## 77. The file and Parquet archives need hard links

**At GA:** after GA. The archive is beyond what BizTalk or MuleSoft ship, and
it refuses in words on a volume without hard links, while NTFS, ext4 and XFS
take it.

An item is created whole by linking it to its name (`link(2)`,
`CreateHardLinkW`; ADR-0040, amendment 2026-11-19). On FAT, exFAT or a
share without hard links an archive is refused, not written.

## 82. A carried file's own share rises with the machine's load faster than its bound

**At GA:** after GA. Xmip's sub-millisecond share of a carried file grows with
the machine's load, while every file still arrives whole and in order.

Found 2026-11-20 when the root's `measured` program failed once at
landing on Windows: `carried 50 files: 22.6763ms fastest of five, Xmip's
own share 1.140289ms`, `the process's processor time for a plain wake: the
fastest of five 123.32µs`. On a quiet machine the same test passed four
runs at 411 to 725 µs, a carried file taking 3.5 to 5.2 ms end to end;
the failing run was made with the machine as a whole slow (22.7 ms end to
end). The file transport's file system time is not in the share: its
claim runs before the Message's account opens, and its read, close,
removal and whole send run inside `xcore::spent::on_io` (ADR-0018). The
share still rises with load while the bound moves only with the plain
wake. Measured per file on a quiet machine, in means: the receiving thread
341 µs, the Storage writer 375 µs (two batches of about 188, 167 of each
before its index write), the send thread 166 µs. Cutting the Storage
writer's batches is where the room is.

*Cut at the writer, 2026-11-20 (ADR-0018, amendment 2026-11-20).* A
varint is written from the stack, every record and boxed value in the room
its form says, a claim from itself, a lone stage taken whole into its
batch, a queue's hold as it came, and a batch is sealed into one buffer of
keys and one of values, handed to the engine borrowed. A file's two
batches take 187 allocations where they took 337 and about 248 µs where
they took 270 to 280; Xmip's own share of a carried file reads 487 µs at
the median where it read 535 (525 where 553 routed by content; forty
alternated rounds, a quiet machine). Still open: one build's own runs
spread 350 to 650 µs on a quiet machine, wider than the cut; the receiving
thread (about 341 µs a file) and the send thread (about 166 µs) are not
yet probed; each Publication still reads its own record from RocksDB
(9 µs) and each batch wakes the sync thread (9 µs).

## 83. How long a start takes to become a member is not measured

**At GA:** after GA. How soon a started node becomes a member is unmeasured,
but the node serves meanwhile, so no Message waits on it.

Found 2026-11-20 when the runtime's stop test failed at a landing on
Windows under load: `a_node_stops_cleanly_and_lets_its_listener_go`
panicked at `tests/running/main.rs` reading the node's membership record
as `Working`, "not a member yet: its row is not in Xmip Storage: writing
it". Since ADR-0056, amendment 2026-11-20, a start's number is kept and its
membership row written after serving begins, so a node serves before its
start is a member. The test now waits for the outcome, as rust-style.md 5c
allows a test that is not a timing program, but nothing holds the delay
itself to the millisecond rule: `Running` exposes no signal for the
membership, only its published health. To do: a wait on the membership's
own revision (no poll), and the runtime's timing program holding the delay
from serving to member, fastest of five.

## 84. Two root service tests fail when the machine is heavily loaded

**At GA:** after GA. What is left is a directory watch the operating system
refuses on a loaded machine: the node polls instead and a file arrives a poll
late, never lost; the failover test's part is problem 161's.

Found 2026-11-20 on the Linux build machine, the whole workspace's tests
run with 20 threads beside two other test runs (load average 30 on 20
hardware threads): `routed::an_edifact_document_goes_to_the_send_port_its_message_type_and_recipient_name`
(`.src/test/service/started.rs:283`) and
`failover::every_file_dropped_arrives_once_when_the_primary_storage_node_stops_mid_run_and_returns`
(`.src/test/service/failover.rs:270`) failed. Run alone on the same tree
they passed three times in three, the failover test taking 12 to 39 s. The
failover test had failed the same way on Windows a week earlier, while a
System Tests cluster ran beside it, and passed alone. Whether a node's own
deadline or the test's bound gives way under load is not yet known; the
millisecond rule says which must not.

Two more failed together twice on 2026-11-22, in a landing's runs of every
changed crate's tests on the Linux build machine, the second beside another
build (load average 21 on 20 hardware threads):
`stop::a_stop_drains_the_node_and_the_service_exits_zero`
(`.src/test/service/stop.rs:47`) and
`activation::a_signed_slice_the_node_cannot_start_leaves_its_active_configuration_running_and_recoverable`
(`.src/test/service/activation.rs:46`). Each node, stopped just after its
test delivered over TCP, drained in some 60 ms saying *received 0*. Their
binary run again alone passed three times in three. Whether a stop that
comes before a Location's first receive leaves callers queued at its
listener untaken is not looked into. In a third run that day, the machine
near idle (load average 3), the failover test failed at the same line as
above: the ten files dropped just before the primary's stop, `order-20` to
`order-29`, had not arrived 30 s after its return, while the ten dropped
after the stop had; it passed in the other runs. Then, the machine quiet,
stop and activation passed five runs of the whole binary in five, and the
failover test 14 of 15: four of the five, the same ten missing in the
fifth, and ten of ten run alone. Whether those ten are lost or late is not
looked into.

*Narrowed 2026-12-05.* Stop and activation lost what they delivered: a
Receive Location listens from its node's start (*Bind at open*), so
callers queue in its backlog before its first receive, and the drain
learned that a far end lets go only from what a receive had handed over,
so a stop raised before that first receive closed the backlog away
unreceived. A waiting Location that has handed over nothing yet now
drains too (ADR-0018, amendment 2026-12-05; the runtime's
`receiving/drain.rs`, and `tests/ledger/drained.rs`, which fills the
backlog and raises the stop before the first receive). Routed lost no
file: `started.rs:283` was the test's own `watched`, its
`expect("watched")`, so the operating system refused the test's watch on
a Send Port's folder before anything was dropped. The Linux test computer
allows 128 inotify instances per user (`fs.inotify.max_user_instances`);
each `DirectoryWatch` takes one, a node one per file Receive Location's
drop directory, so whole-workspace runs side by side share them, and a
node whose watch is refused polls instead without saying so. Failover
then stopped the primary mid-run and waited for its return; since
2026-11-23 it stops it in order and its standby succeeds at once, and
that form's failure is problem 161's. Left: a watch the operating system
refuses — one inotify instance a process rather than one a watch, and a
refused watch said rather than polled unsaid.

## 85. On macOS a lone dropped file is claimed by the receive sweep, never by the directory's notice

**At GA:** after GA. On macOS and the BSDs a lone dropped file waits for the
one-second sweep instead of the file system's notice, so it arrives under a
second late and is never lost. Linux and Windows take it at once. macOS is
a developer platform, a node there running as processes only.

Found 2026-11-20 on the Linux build machine in the root's `measured`
program, and measured again on 2026-11-21 in three runs of three:
`carried::a_file_dropped_in_arrives_whole_in_the_send_directory_under_its_name`
and
`carried::an_edifact_order_routed_by_its_content_keeps_xmip_s_own_share_under_its_bound`
(`.src/test/measured/carried.rs:259`) fail their claim bound of 10 ms:
`a dropped file to its claim, told by the file system: the fastest of five
1.000669357s; median 1.000885423s, p99 1.00106294s, worst 1.001083894s over
50`. One second is the runtime's `receive_poll` (`tuning.rs`, `"1s"`): the
file is claimed when the Receive Location next lists its folder, so on Linux
the directory watch's notice of the drop never reaches the receive. Xmip's
own share of the same files holds its bound (313.938µs and 345.261µs), and
on Windows both tests pass.

*The cause, found 2026-12-05* on another Linux laptop, both tests failing
alike in seven runs of eight: the notice does reach the receive, and the
listing it wakes finds the file, but on Linux and macOS a file Location
cannot ask whether a writer still holds the file (`finished` is Windows'
alone, `module/core/capability/transport/file/src/directory.rs`), so it
takes the file only once two listings find the same stamp (ADR-0024 clause
5, the stability check). A lone file's second listing is the one-second
sweep. A burst of 2,000 renamed in at once was claimed from its first file
in 7 to 40 ms, its own notices waking the second listing. Needed: a file
that inotify says was closed after writing or renamed in whole taken by the
listing it wakes, as Windows takes one whose open no writer refuses, and
kqueue's equivalent on macOS.

*Narrowed 2026-12-05* (ADR-0024, amendment 2026-12-05): on Linux and
Android the drop directory's watch keeps what inotify says of each file by
name, and a file heard closed after writing or renamed in is taken by the
listing its word wakes, unless something heard of it since says it is
being written again. A lone file reaches its claim in 243 to 353 µs, the
fastest of five, and `carried.rs`'s two tests pass in six runs of six.
Open: kqueue says only that the directory changed, never which file, so
on macOS and the BSDs the stability check decides, a lone file's second
listing the sweep. Decided 2026-12-06 to keep the one-second sweep there:
macOS says nothing of a file closed after writing, and a second listing a
short gap after the change would take a file whose writer paused longer
than the gap half-written. It stays open for macOS.

## 89. A unit test of the System Tests wait twenty seconds for timeouts

**At GA:** after GA. A unit test of the System Tests waits instead of working,
and no BizTalk or MuleSoft user runs the System Tests.

Found 2026-11-21, when it stopped a landing: the System Tests'
`round_trip::tests::harsh_sizes_are_carried_or_refused_with_a_reason` ran
past the minute a landing gives one test, beside the landing's other parts.
Alone it passes in 25.4 s on Windows and 22.5 s on Linux, of which 0.3 s is
the processor's: it waits, not works. Not yet measured is on what: its
twelve rounds carry file, TCP and UDP at sizes up to 65,537 bytes, the UDP
round trip declares the datagram ceiling but does not pass the refusal it
gives above it on, and the file transport claims at its receive poll on
Linux (problem 85). A test that waits measures nothing it asserts and is the
first to fail under load. A second landing the same day stopped on it in
another way: its TCP rounds connected fast enough beside the landing's
other parts to exhaust Windows's ports (*Only one usage of each socket
address*, os error 10048). It now runs for the runner, `#[ignore]` as the
larger sizes are, and `Start-XmipTest -Stress Brutal` drives the same sizes;
what it waits on and why it exhausts ports are still open.

2026-12-20, Anyverse. Harsh alone passed in 26.29 s. Across that run
and the preceding 26 runtime measurements Windows logged no new port
allocation failure. During the runtime suite, sampled dynamic TCP port
numbers peaked at 1,409 across the machine, including up to 1,313 local
ports in TIME_WAIT. In isolation the two raw TCP carry tests raised
local TIME_WAIT from 295 to 1,081. The 400 measured Messages each cross
two TCP legs plus warm-up. A close ends each Stream (ADR-0018,
2026-10-21). These observations show connection turnover, not a leak or
the cause of earlier TCP or UDP failures. Compare concurrent workloads
and capture port owners at failure before changing the protocol.

2026-12-23, Anyverse. Brutal Filing passed separately in earlier runs.
In a run immediately after Low Latency it failed in round one, restoring
the Google Cloud Storage simulation for the AsyncAPI probe. Windows
returned 10048 while connecting to the local peer. No request reached
Google. The same three tests passed on Pluto. Deferred by the owner.
Compare local port availability before and after Low Latency against a
standalone Filing run. Keep the failed restore visible until verified.

Found 2026-12-06 by the estate code review, another that waits:
`external::running::tests::a_far_end_slow_to_start_is_taken_once_it_says_it_is_ready`
sleeps 5.1 seconds, the bound a sender is given to answer and 100 ms
more, before its far end says it is ready
(`test/core/system-test/src/external/running.rs`, lines 207 to 220;
`ANSWER`, `external.rs`, line 49). Needed for it: the bound handed to
the wait, so the test sets one of a millisecond and its far end says it
is ready after two.

## 90. On Linux the System Tests' roll ends as it starts, saying nothing

**At GA:** after GA. The System Tests' roll on a Linux developer's computer is
the estate's own; no user runs it.

Found 2026-11-21, once the roll could be started on Linux at all (problem 88):
`Start-XmipTest -Suite Xmip.ReferenceEnvironment` built, started the roll,
and the roll ended within its first second, its standard output and error
empty and its run record unchanged. Not looked into.

## 91. Windows blocks a program the System Tests start, its firewall prompt unanswered

**At GA:** after GA. Only the System Tests' own programs on one Windows
computer meet the firewall prompt; a deployed node's ports are opened from what
it reports listening.

Found 2026-11-21 driving the Hyper-V environment's real nodes: the roll's
Parties' far end listened on `0.0.0.0:7422`, the machines timed out
reaching it (os error 10060), and Windows Firewall held inbound *block*
rules for `xmip-system-test-c1-roll` and `Xmip.Gui.Web` on the Public
profile, which Windows makes itself when a new program listens and its
prompt is not answered. A block rule wins over the port rule that allows
7422, and every new name a build gives the roll, one per cluster, is a new
program to Windows. Removing them takes an elevated console; how the
System Tests should stand with Windows Firewall on one computer, a rule of
its own made once by the elevated install or none needed, is open.

## 93. A backlog behind a Receive Location's sequence drains through a Work Process one Message a pass

**At GA:** required. After an outage an operator sees no figure for what waits
behind a sequence's head in a Work Process's queue, and the repaired drain is
unmeasured on a real cluster.

Found 2026-11-22 on the Hyper-V environment's real cluster. The System Tests'
Parties dropped files for five and a half hours while Windows Firewall kept
WP1 from them (problem 91). Once let through, every direct route drained its
backlog of about 5,000 at about four a second, and the sales orders bound
for the Work Process "Order approval", 10,777 in its queue, went through at
two to four a minute, in bursts about 45 s apart: some 50 hours to drain.
Restarting WP1 changed nothing.

Read from Xmip Storage as WP1 reads it, every entry was due, unclaimed and
not failed, its Journey, Message and identity facts readable, no Instance
written. The first entry of each Receive Location heads its end-to-end
sequence (the owner, 2026-10-22: *one stream, message, journey at a time*);
every other waits behind it. The Work Process step takes a turn of each
entry its pass reads: the claim, the Journey and Message read,
`sequence::heading` asking the Ledger, *behind*, the claim given back. A
pass over 10,000 is some 40,000 requests, 25 to 50 s on two hardware
threads, and completes the one Message of each sequence that heads. The
head is read again only once the pass is through, since `dispatch::quantum`
reads the pass first and its head with the places left. In memory and over
loopback (a probe of `tests/ledger`, not kept) 2,000 drained in half a
second, every client a sequence of its own.

The send step takes a Message up the same way (`sequence::may_go` after its
claim); why its queues drained a thousand times faster is not looked into.
A turn that waits says so nowhere, no figure and no audit, and a node's
Work Process step publishes no figures beside its Journeys: this was found
by reading Storage by hand. Not built: the step learning that a Message
waits behind its Stream's head before it claims it, or reading a
sequence's head rather than every entry behind it, belongs with ADR-0066's
step and the owner's sequences of 2026-10-22 together.

Built 2026-11-22 (the owner: "Do them all"; ADR-0066, amendment
2026-11-22): a Work Process's queue is read once and on from where its
reads went, each entry naming the places its Stream holds, and what waits
behind a sequence's head is kept by the head, unclaimed and unread, its
next handed over as the head moves: 1,000 Messages over four sequences are
claimed once each, and 2,000 behind four over loopback go at 0.71 ms a
sequence's next. The send step drained faster since it remembers what it
found behind a head (`send_step::behind`). Still open: the send step on the
same implementation (open problem 101), and the Work Process step's
figures beside its Journeys — a turn that waits is said nowhere yet.

Proved 2026-11-22 on the Hyper-V environment not to drain a queue written
before the upgrade: the new step does not read an entry the earlier build
wrote (open problem 103), so every Receive Location's sequence is headed by
an entry its turn releases unread, and Order approval drained none in 28
minutes, where the earlier build drained some four a minute. A queue
written by the new build alone is still to be measured there.

2026-12-20, interleaved Work Process queues. When a page includes the
first missing place of several sequences, the dispatcher now refills
each eligible sequence from that page. It leaves earlier gaps and pages
with Messages shared between sequences to the existing per-sequence
path. The bounded backlog, admission, claim and head checks still apply.

Across five instrumented drains of 2,000 Messages on Pluto the median
number of ReadDue requests fell from 139 to 63. All five retained 2,000
claims and 2,000 turn writes. In separate optimized runs, after warm-up,
the median of three fastest-of-five figures per sequence went from
514 to 506 µs. This small elapsed difference is within normal variation.
A trial sending a turn and a request for the next head together showed
no consistent latency gain and was removed.

On the shared Windows host, the final optimized run took 1.248 ms per
sequence's next Message. At below-normal priority, three warm repeats
took 1.224, 1.218 and 1.259 ms against 1.234, 1.403 and 1.542 ms before
the change. At normal priority three further runs took 1.321–2.084 ms.
The 1 ms goal remains open. Profile the time spent waiting for the
dispatcher, claim and turn replies on Windows before changing the wire
protocol. The final timing suites passed 26 of 26 on Pluto and 23 of 26
on Windows. Ordered Send and browser authentication also missed on Windows.

Four further runs per host used Rust 1.100.1, the measured profile and
one test thread. Each cell below is the median of the four reported
fastest-of-five values, in milliseconds. The two drains measure elapsed
time per next Message in a sequence over 2,000 Messages using in-memory
Storage on loopback. Browser verification measures the node's CPU time.

| Host | Four Work Process sequences | Ordered Send | Browser verification |
| --- | ---: | ---: | ---: |
| Pluto, Linux, i7-12700H | 0.496 | 0.280 | 0.614 |
| Windows, i9-9880H, below normal priority | 1.457 | 1.020 | 3.102 |
| AlmaLinux under WSL 2, same i9 | 2.194 | 1.597 | 1.491 |

Pluto met all three limits every time. Windows met the Send limit once.
All other attempts on Windows and WSL missed these three limits. The
separate cross-node wake check passed on every host in every run.

A control outside Xmip timed 10,000 round trips seven times. Median
time per 128-byte TCP echo with TCP_NODELAY was 5.8 µs on Pluto, 94.9 µs
on Windows and 136.7 µs on WSL. A rendezvous over two synchronous Rust
channels took 3.7, 3.8 and 105.9 µs respectively. No traffic traversed
Wi-Fi. These are shared hosts and WSL adds virtualization. The controls
cannot isolate an operating system effect or assign a particular share
of the drain time to TCP.

Trace serial Storage round trips on Windows before changing batching.
Investigate browser possession verification separately. Its median
fastest-of-five was 1.964 ms on Windows and 0.328 ms under WSL on the
same machine. Keep certificate validation and the 1 ms checks intact.

## 100. On Windows a standby Storage node's stop waits for its read's 50 ms watch

**At GA:** after GA. On Windows a standby's stop takes up to 50 ms longer than
on Linux; no Message is lost or delayed.

Found 2026-11-22 by the round's workers, building problem 94: a stop ends a
standby's following by shutting the socket it reads its primary on, at
once on Linux and macOS. Windows leaves a receive blocked on a socket
waiting, so there the read looks at the stop each 50 ms (`server::WATCH`,
as the Storage server's connections do; `standby::follow`), and a
standby's stop ends within the watch, not at once. By the millisecond rule
that wait is a defect. Needed: a receive in the net library that a stop
can cancel on Windows too.

## 101. The send step claims again what waits behind a Send Port's or a Group's sequence

**At GA:** required. After a Party's outage a Send Port's backlog kept in
the Port's own order is claimed again at every scan, so the catch-up a
BizTalk user expects as routine drains slowly.

Found 2026-11-22 by the round's workers, building problem 93 (ADR-0066,
amendment 2026-11-22): the send step does not keep what waits behind a
sequence's head as the Work Process step now does (`sequence::Heads`). Its
scan reads its queue whole for its figures, the retries waiting and what
failed; at each `send_scan` it claims again every Message it found behind a
head (`send_step::behind`); and it takes a page Xmip Storage read short, an
entry let go of between the range of the queue's index and its own read,
for its queue's end, reading on only at its next scan. Putting it on
`Heads` replaces `send_step::behind` and its take-up with the hand-over,
keeping the next of a sequence taken up beside the send ahead of it
(ADR-0018, amendment 2026-11-15), against some thirty send tests.

*Narrowed 2026-12-05* (ADR-0018, amendment 2026-12-05; problem 328): the
send step reads each queue on from where its reads have gone, never whole
but at the scan of every queue, and what waits behind the head of a
sequence its Stream holds end to end, a Receive Location's own, is kept by
`sequence::Heads` and handed over as the head moves. Open: a Message
behind its Send Port's, its Send Location's or its Group's sequence is
still claimed again at each `send_scan` (`send_step::behind`), and a page
Xmip Storage reads short is still taken for the queue's end, read on at
the next read.

## 102. A standby says its primary went silent when the primary closed the connection

**At GA:** after GA. Failover still proceeds; only the reason a standby gives
when its primary closes the connection points an operator at a network fault
that is not there.

Found 2026-11-22 by the round's workers, building problem 92: a standby
following its primary opens every receive that failed with *heard nothing
for* its silence bound (`standby::follow`; 1 s by default, 400 ms in the
tests where it was seen), the receive's own error after it, so a primary
that closed the connection, stopping or restarting, is said first to have
gone silent, and an operator reading it looks for a network fault that is
not there.

## 103. A Work Process's queue entry the step cannot read heads its sequence, released unread and unaudited

**At GA:** after GA. At GA no queue of an earlier release exists, so nothing
unreadable heads a sequence; it must be settled before the first upgrade
between releases.

Found 2026-11-22 on the Hyper-V environment, proving problem 93. Building
93 changed a Work Process queue entry's body from the identity facts to the
places its Stream holds (`sequence::Kept`), and the new step reads an entry
the earlier build wrote as holding no place: its turn's read finds it
unreadable and releases it, "it is not one to take a turn of"
(`work_step::turning`), with no audit record. The first such entry of each
Receive Location heads its sequence, so every Message behind it waits, and
nothing anywhere says why. Pre-GA an earlier body need not be read (the
owner's rule: delete, don't keep compatibility), but an entry the step
cannot read must never hold its sequence in silence. Whether it is audited
and moved to the Dead Message Queue, its sequence going on, or audited and
the sequence held for an operator, is the owner's to choose.

Decided for now 2026-11-23 (the owner: "The queues can be dropped for now,
we are developing"): before the first release a queue an earlier build
wrote is dropped with its Storage, not read, so neither choice is built yet.

## 105. A node started with `--console` panics after its stop once nobody reads its output

**At GA:** after GA. Only a node started with `--console` whose reader has gone
records a false panic after its stop; a service manager keeps the output open.

Found 2026-11-22 in the served rolls of the System Tests' cluster: a node
started as `xmip-service --console` panics once its stop is recorded, if
the program that read its output has gone: "failed printing to stdout: The
pipe is being closed. (os error 232)". 9 of 11 nodes recorded it as
`unhandled` right after their stop, when `Stop-XmipTest` ended the roll.
The service prints with `println!` (`.src/service/activation.rs`), which
panics on a closed pipe, where a node should say nothing more once nobody
reads it.

## 106. A standby cannot finish a whole copy from a primary of an earlier build

**At GA:** after GA. At GA every Storage node runs one release, so mixed builds
first meet at the first upgrade, which must settle this before it ships.

Found 2026-11-22 on the Hyper-V environment, its two Storage nodes upgraded
one after the other: DS1, on the new build, came back a standby of DS2, the
primary on the earlier build, and alternated every 2 to 10 s between
copying and finding its primary for nearly four minutes, never finishing
its whole copy, until DS2 was upgraded too. Every upgrade of a cluster runs two builds side by side for a while; what a
Storage node says to one of another build, and whether a standby refuses
it plainly rather than trying again, is not decided.

## 107. A node calls a standby copied whole "following", and a cluster one standby short "fine"

**At GA:** required. An operator sees a cluster built for high availability as
fine while a Storage standby is stopped and no copy of its writes exists, and a
standby still copying is called following.

Found 2026-11-22 on the Hyper-V environment, proving problem 95: a node
shows a standby being copied whole as "a standby following the primary",
the words it shows a ready standby by, and its record's mood stays fine
while a Storage node's standby is stopped and the cluster has no copy of
its writes. A standby copying is not yet a copy, and an operator should
see both apart.

## 108. A Storage node's stop drains for 150 to 264 ms

**At GA:** after GA. A planned Storage node stop drains for a quarter of a
second, a timing refinement that loses or misplaces nothing.

Found 2026-11-22 on the Hyper-V environment, proving problem 94: each stop
of a Storage node, standby or primary, ended in 0.41 to 0.61 s, its drain
alone 150 to 264 ms, with little load. By the millisecond rule anything
over a millisecond beyond load is a defect; what the drain waits for is not
looked into.

## 109. A roll's stop counts what was carried before it judges the last round

**At GA:** after GA. The System Tests' roll counts before it judges its last
round; the verdict is the estate's own, never a user's.

Found 2026-11-22 in the served rolls of the System Tests' cluster: a roll's
stop says *N of M carried* before it judges the last round's arrivals, so a
run whose every file arrived reads as some not carried: 953 of 960 on
2026-11-22, all 960 received. A count an operator reads must be the
verdict, not a count taken while the last round is still in flight.

## 110. A served roll under load publishes a fastest delivery of 0 ns

**At GA:** after GA. A figure of the System Tests' roll under load; no user's
delivery reads it.

Found 2026-11-22 in a served roll of the System Tests' cluster, the host at 0
to 2 % headroom: two Receive Locations published "0ns the fastest" from
drop to arrival, a time no whole file can take. The far end stamps its own
drop since the same day, which ended the 0 ns an earlier roll showed when
it timed a drop on hearing of it; what gives 0 ns under load is not
diagnosed.

## 111. From a Linux host no Windows machine is made

**At GA:** after GA. Making Windows machines from a Linux host goes beyond what
BizTalk or MuleSoft deploy; a user makes Windows nodes from Windows meanwhile.

Found 2026-11-22, bringing the libvirt example to the owner's node plan:
from a Linux host neither technology makes a Windows machine yet. Its
Administrator secret is read on Windows alone (`MachineSecret.ps1`),
PowerShell on Linux has no WinRM client for msdsc's session, and Ansible
writes no domain controller and no far end. The plan's Windows machines,
the standby Storage node among them, therefore wait. How a Linux host holds
the secret (suggested: `systemd-creds`, the platform's own encryption) and
reaches Windows (suggested: PowerShell remoting over SSH to Windows' own
OpenSSH server, where the alternative is a third party's WinRM library) is
the owner's choice.

## 112. On libvirt a Windows 11 machine's installation is never seen done

**At GA:** after GA. Windows 11 machines on libvirt are test machines, while
nodes run Windows Server, whose installation libvirt sees done.

Found 2026-11-22, bringing the libvirt example to the owner's node plan: on
libvirt a machine counts as installed once WinRM answers on port 5985.
Windows Server runs WinRM; Windows 11 does not by default, so the
developer's and operator's Windows 11 machines would never be seen
installed.

## 113. A libvirt machine is never compared with its environment file once made

**At GA:** after GA. A libvirt machine's later changes are applied by hand
meanwhile; Hyper-V machines are already kept to their environment file.

Found 2026-11-22, bringing the libvirt example to the owner's node plan: a
libvirt machine's domain is defined once, at installation, and never
compared with the environment file afterwards, so a changed memory,
processor count or TPM does not reach a machine already made, where the
Hyper-V machine resource finds and fixes a machine that differs.

## 114. A deploy from a module loaded before its templates changed fails in dsc's words

**At GA:** after GA. Only a console holding an older Xmip module after an
upgrade meets dsc's words; reloading the module clears it, and a clearer
refusal can follow.

Found 2026-11-23, the owner's first run of the node plan on Hyper-V: his
console had held the Xmip module since before the machine template took
`dynamicMemory`, and `Import-Module` without `-Force` keeps a loaded module,
so the run wrote no such parameter and dsc refused the machine step with
*Parser: Parameter 'dynamicMemory' not found in context*. Reloaded with
`-Force`, the same run went on. `Invoke-XmipDeployStep` passes the
parameters a document declares that its step gives, and leaves the rest to
dsc; a declared parameter with no default that the step does not give could
be refused before dsc runs, naming the document, the parameter and the
module's load as its likely cause.

## 116. A failed deploy step's log keeps dsc's words and not its resource's

**At GA:** after GA. A failed deploy step still refuses and names its step, and
the resource's own words are found by running it again by hand; keeping them in
the log can follow.

Found 2026-11-23 with problem 115: `run.log` keeps dsc's own error, *JSON:
expected value at line 1 column 1*, and none of what the resource itself
wrote, so the cause was not in the log and was found only by running the
resource again with its errors captured.

## 119. Every mutual-TLS connection to a Storage node is a full handshake

**At GA:** after GA. A node reconnecting at failover spends a few milliseconds
on a full TLS handshake, and nothing is lost.

Found 2026-11-23 building problem 92: Xmip's TLS client keeps no session
(`configuration.rs` keeps no TLS 1.3 ticket), so each new connection to a
Storage node costs a full handshake, 1.8 ms on Linux and 4 to 8 ms on
Windows. It is most of a writing node's wait across a primary's stop in
order, 4.2 to 4.8 ms where the successor is promoted in 0.2 to 0.5 ms. By
the millisecond rule that wait is a defect. Needed: resumption, or a
handshake under a millisecond.

## 120. A successor reads its primary's stop late while a new connection to it opens

**At GA:** after GA. A successor reads its primary's stop 3 ms late on Linux, a
timing refinement that loses or misplaces nothing.

Found 2026-11-23 building problem 92: on Linux, while a writing node opens
a new connection to the successor, the successor reads its primary's
`Stopped` frame 3.1 to 3.4 ms late, where it reads it in 9 µs otherwise.
Not diagnosed.

## 121. A Message whose hand-on was refused at a primary's stop waits for its claim to lapse

**At GA:** required. A send refused as its Storage primary stops, a planned
switchover routine for patching, waits 30 s for its claim to lapse and arrives
twice at the far end.

Found 2026-11-23 building problem 92, and older than it: a send whose
hand-on Xmip Storage refused as its primary stopped is sent again only
once its claim lapses, `send_lease`, 30 s by default, and arrives twice at
the far end, though its claim, the same token and fence, is still valid at
the successor. The service's failover test sets `send_lease = "5s"` in its
cluster so that its files in flight arrive within the test; the lease
stands in until the claim is carried on.

## 122. On Windows a timing test of a whole copy exceeds its bound before any change

**At GA:** after GA. On Windows a timing test of a whole copy runs a
millisecond over its bound before any change, and the copy completes.

Found 2026-11-23 building problem 92: persist's timing test
`stopped::a_primary_handing_on_a_whole_copy…` takes 1.75 to 2.40 ms on
Windows against its 1.07 ms bound, built from the commit before the change
as well; on Linux it takes 0.38 ms. A Windows run of persist's timing
program fails it.

## 123. With three or more Storage nodes a standby not named can race the named successor

**At GA:** required. With three or more Storage nodes a planned switchover can
promote no one, so Messages wait until the stopped primary returns, the outage
high availability exists to prevent.

Found 2026-11-23 building problem 92: a primary stopped in order names the
first standby handed every write its successor. With three or more Storage
nodes another standby can ask for the same epoch at the same moment;
neither is then promoted, and the cluster waits for the former primary to
return, as it did before the switchover.

Found 2026-12-06 by the estate code review, and not traced to its end:
the race can also promote the wrong standby. A primary stopping in order
answers that it is no primary from the moment it stops
(`persist/.src/storage/standby/served.rs`, line 36), so a standby not
named, finding no primary, may be promoted: the one promoted is the one
holding most of the latest epoch, the first listed of equals
(`finding.rs`, `promotes`, lines 162 to 180), and the check that it is
unrivalled before it is promoted reads epochs and primaries, never the
writes each holds (`unrivalled`, lines 109 to 134). A standby not named,
listed first and holding as many writes as the successor when it looks,
is promoted; the writes the stopping primary acknowledged while it
drained went to the named successor alone, and are lost when the
successor and the former primary are copied whole from the one
promoted. Needed beside the race's end: a standby not named never
promoted while a primary stopping in order hands over, and the writes
each holds compared again before a promotion.

## 124. On Windows a Storage node's console stop takes seconds

**At GA:** after GA. A Storage node's console stop takes seconds on Windows, a
timing refinement that loses or misplaces nothing.

Found 2026-11-23 building problem 92: in the service's failover test a
Storage node run in a console took 4.5 s to stop on Windows and 0.2 to
0.3 s on Linux. No earlier figure exists to compare with.

## 125. On Linux and macOS a detached run's log is empty once the pwsh that started it exits

**At GA:** after GA. Logs of the estate's detached test and build runs on Linux
and macOS; development tooling only.

Found 2026-11-23 running the internal tests on another computer: there
`Start-Process` copies a redirected stream through the process that
started it, so once that pwsh exits the log stays at 0 bytes. Every run on
another computer leaves an empty log, its record's verdict and failures
whole. The cause is the estate's one starter of background processes
(`Start-XmipHiddenProcess`), so the System Tests' rolls, the builds and the
demo lose their logs on Linux and macOS too. A start through
`sh -c 'exec "$@" >log 2>err'` there is one way.

## 126. Two callers of ssh

**At GA:** after GA. Two callers of ssh, in the deploy resources and the test
tooling, both work; making them one is consolidation.

Found 2026-11-23 the same day: the Microsoft DSC resources reach a machine
through `deploy/dsc/msdsc/environment/EnvironmentSsh.ps1` and the Xmip
module reaches a test computer through `Invoke-XmipTestComputerShell`. One
concern, two homes.

## 127. A run of the internal tests beside a landing overwrites the landing's logs

**At GA:** after GA. The internal tests and a landing on one computer share a
log folder; development tooling only.

Found 2026-11-23 the same day: `Xmip.Internal` and a landing on the same
computer both write their part logs and the runtime copy under
`.local-work/landing`, so running both at once overwrites the landing's.

## 129. The oauth2 and OPA technologies' reach off the machine is wired to nothing

**At GA:** after GA. Neither the oauth2 nor the OPA technology is linked into a
running node yet, so their unwired reach off the machine meets no user until
they are.

Found 2026-11-24 the same day: both technologies' builders carry an online
setting that nothing in production sets, before Node capabilities and
after. Their READMEs say they reach off the machine only where the node
declares the Node capability `online`; nothing passes it to them yet.

## 130. A `requires` word in the designer has no definition to go to

**At GA:** after GA. Going to a `requires` word's definition in the VS Code
designer is a convenience a moving user can do without at GA.

Found 2026-11-24 the same day: the VS Code designer offers `requires` on
work and `capabilities` on a node, but a required word has no
go-to-definition and no choices drawn from the words the nodes declare.

## 132. PowerShell lists a cluster's nodes in their names' order

**At GA:** after GA. The order a tester sees in the estate's PowerShell test
tooling, on which placement no longer depends.

Found 2026-11-24 the same day: `Get-XmipClusterNodeRole` sorts the nodes
by name, so a run's cluster file and the default `-Nodes` list come in
names' order, not the file's. Placement no longer depends on it (open
problem 104), but what the tester sees differs from the file.

## 133. The operator GUI's module cannot be verified on Linux

**At GA:** after GA. Verifying the operator GUI's module on a Linux developer's
computer; users install built packages.

Found 2026-11-24 running the internal tests on Linux: `Xmip.Operations`
targets Windows and phones through MAUI, and its build there stops at
NETSDK1147, the `maui-tizen` workload not installed, so `Xmip.Internal`
of `module/core/operation/gui` cannot pass on a Linux computer and the
module's other projects go unverified there.

## 144. A Storage handover leaves no record an operator can find

**At GA:** required. After a Storage failover no audit record, Event or surface
tells an operator it happened, where BizTalk operators read a failover in
Windows' event log and their monitoring.

Found 2026-11-24 by the same review: neither a hand-over nor a promotion
writes an audit record or raises an Event; one in-memory sentence, written
over by the next, and the epoch are all that say it happened. Readiness and
the switchover reach no ABI, CLI, PowerShell or GUI surface, and the
Resilience Report reads a cluster's file, never a handover that happened
(ADR-0072, amendment 2026-12-09).

## 150. A node opens no Promote unit a module library holds

**At GA:** required. A BizTalk user's custom C# pipeline component, rebuilt
from the .NET module template as a Promote unit, is refused by every node that
loads it.

Found 2026-11-24 building the packages for developers (ADR-0075): a
library holding a Promote unit is opened by the runtime's loader in a test
(`ffi/loaded_promotion.rs`), but a node refuses a `promote` claim
(`Libraries::open`) and runs no step entry (`configure::step::unrun`). A
loaded Promote unit is to become a unit a node opens beside the linked
standard units, its settings read from the module's declaration.

## 151. Only the Promote unit and the Work Process have a table across the module boundary

**At GA:** required. The custom C# decoders, disassemblers, encoders and map
helpers a BizTalk estate holds have no unit to cross the module boundary as;
only Promote and Work Process do.

Found 2026-11-24 the same day: Prepare, Demote, Transform, Validate as a
unit and Debatch have no table in `xmip_module.h` and no class in
`Xmip.Module`; a .NET Work Process unit needs the process's turn form
across the boundary; Rust has no export macro for a Promote unit.

## 152. No landing builds a .NET module or the template's content

**At GA:** after GA. Landing coverage of the .NET module template; its proof
runs on purpose and can gate the release a developer installs.

Found 2026-11-24 the same day: the proof that a module made from
`dotnet new xmip-module` promotes through the C ABI runs only on purpose
(an ignored test reading a library path from the environment), and no
landing builds the template's projects, so either can break unseen.

## 153. The PowerShell module and the GUIs reach a remote node through the native library

**At GA:** after GA. An operator's machine installs the native library with the
PowerShell module or Operation Desktop, as BizTalk's administration tools need
their own installation.

Found 2026-11-24 the same day: they reach another machine's node through
`xmip_operate.h`'s remote operator, so a machine with no installation
needs Xmip's native library, where ADR-0075 says code on another machine
reaches Xmip only over the operator API on HTTP/2 with no native library.

## 155. A Rust provider's module still compiles AGPL code into itself

**At GA:** after GA. Moving users write custom code in C#, whose module
boundary is Apache-2.0 already; the Rust route matters to Rust module authors
alone.

Found 2026-11-24 making the module boundary Apache-2.0 (ADR-0061,
amendment 2026-11-24): a Rust provider's contract compiles
`contract::export_contract!` from `xmip-core-contract`, which stays
AGPL-3.0-or-later, so a Rust module is not yet its author's to license as
a .NET one now is. Its permissive route is the crates.io `xmip-module`
crate ADR-0075 names, not built.

## 156. Eclipse and Visual Studio have no Xmip extension

**At GA:** after GA. Xmip's designer lives in VS Code, on which MuleSoft's own
Anypoint Code Builder is built, and a BizTalk developer runs it beside Visual
Studio.

The owner, 2026-11-24: *if possible include Eclipse and Visual Studio ...
If it is easy, do it.* It is not easy: Xmip's configuration rules live in
its language server, which speaks the Language Server Protocol, but each
editor needs a client extension of its own (Eclipse through LSP4E, in
Java; Visual Studio through a VSIX language client, in C#), and the
graphical designer is a VS Code webview with no counterpart in either.
Their text support is the cheaper half: one thin client each over the
same server.

## 157. A deployed switchover still spends milliseconds on a handshake and the key stores

**At GA:** after GA. A planned switchover spends milliseconds on a handshake
and on opening key stores; Messages wait that long and none is lost.

Found 2026-11-24 building open problems 134 to 143: a deployed-like
switchover on Windows (three Storage nodes, on-disk engines, the platform
key store, four writers) serves again 10.6 to 16.1 ms after the stop. Two
parts of that are not load: the third node's handshake, 2.7 to 4.5 ms
(open problem 119), and opening the key stores through DPAPI, 1.4 to
2.9 ms and 22 ms the first time. By the millisecond rule both are
defects.

## 158. A stop just after a node is told it follows still costs a handshake

**At GA:** after GA. A stop in the narrow window after a node is told it
follows costs a few milliseconds of handshake, a timing refinement.

Found 2026-11-24 the same day: a node opens its further connections to a
standby a few milliseconds after it learns the standby follows, so a stop
in that window costs a handshake, 6.0 ms in memory.

## 159. Giving up positions sometimes waits for a SQLite checkpoint

**At GA:** after GA. Giving up positions waits some 5 ms when SQLite
checkpoints during a primary's stop; timing only, nothing lost.

Found 2026-11-24 the same day: an unsynced SQLite commit can checkpoint
for 2.3 to 3.1 ms, so a stopping primary's giving up of its positions
takes about 5 ms where it takes 0.2 ms otherwise.

## 162. A test computer's folder can make a socket path too long

**At GA:** after GA. A socket path's length in the estate's test computer
tooling, which no user runs.

Found 2026-11-24 the same day: a test computer's folder named in its
computer file becomes part of a Unix socket path, and `w/switchover2`
pushed one past 107 bytes, so a run failed without saying why. The
tooling is to refuse or shorten such a path in words.

## 163. A test computer's answer is rebuilt by PowerShell's CLIXML reader

**At GA:** after GA. How the estate's test tooling reads a test computer's
answer; development tooling only.

Found 2026-11-24 building open problems 145 to 149: what a test computer
answers is still deserialized here as CLIXML, which rebuilds objects from
what the other computer wrote. Answering as JSON would leave nothing to
rehydrate.

## 164. The internal tests with every feature still unify features across crates

**At GA:** after GA. A check of crate features in the estate's internal tests;
users install built releases.

Found 2026-11-24 the same day: only the default build is checked for each
crate alone; the test run with every feature unifies the features of all
the crates named, so a crate that builds with every feature only through
another's is not caught.

## 165. A send to a test computer takes 11 to 25 seconds on a busy machine

**At GA:** after GA. How fast the estate is sent to a test computer;
development tooling only.

Found 2026-11-24 the same day: the walk takes 1.9 s idle and some 200
`git check-ignore` processes add about 2 s; under load the whole send
takes 11 to 25 s. The ssh sessions, the module import per remote command,
the walk itself and the 5 s slot poll are untouched.

## 166. A send runs whichever `tar` comes first on the path

**At GA:** after GA. Which `tar` the estate's test tooling runs; development
tooling only.

Found 2026-11-24 the same day, older than it: started from Git Bash, GNU
tar read `D:` in the archive's path as a host and the send failed.

## 167. A Pester failure of the internal tests is named only in its part's log

**At GA:** after GA. Where the estate's internal test record names a Pester
failure; development tooling only.

Found 2026-11-24 the same day: cargo and dotnet failures are recorded one
per crate or project and test, but a Pester failure, the root's or a
module's, is named only in the part's log, the run's record carrying its
last lines.

## 182. The domain controller as the network's way out has not run on a machine

**At GA:** after GA. Users put nodes on networks they already route; the domain
controller as the network's way out serves an isolated environment Xmip's
templates build.

Found 2026-11-24 building it (ADR-0015, amendment 2026-11-24): the
templates make the gateway machine's second adapter, its NAT and what
keeps that adapter out of DNS, NetBIOS and inbound traffic, tested with
mocks alone. Unknown until the first Hyper-V run: whether Netlogon
registers the uplink's address again every hour (`DnsAvoidRegisterRecords`
is not set; each later run finds and removes such a record), whether
`netsh routing ip nat` and its dump on Windows Server 2025 match the
2008 R2 reference the template reads, and whether answers coming back
through the NAT pass the uplink's inbound block rule. Needed: a run on
the Hyper-V environment with the machine of a node that declares `online` reaching
past the network, each of the three observed and recorded.

## 183. A deploy step's refusal is buried in terminal color codes

**At GA:** after GA. A deploy step's refusal already carries its reason, buried
among terminal color codes; an operator can find it, and plain text can follow.

Found 2026-11-25 in the owner's redeploy of the Hyper-V environment:
`Invoke-XmipDeployStep` refused EXTTX1 with *dsc set exit 2* followed by
what dsc and both pwsh hosts wrote to standard error, every PowerShell
error formatted for a terminal, so the words that said why, *Job for
xmip-EXTTX1.service failed because a timeout was exceeded*, sat between
hundreds of `\x1b[31;1m` and `\x1b[36;1m` escapes, each twice. Needed:
the resource scripts and the remote pwsh write plain text
(`$PSStyle.OutputRendering = 'PlainText'` where they start), the refusal
says each distinct line once, and a test that a refusal carries no escape.

## 184. Two Storage succession tests fail under a full parallel run and pass alone

**At GA:** after GA. Two Storage succession tests fail only under a loaded
parallel run, where the failure was the intended refusal to promote a standby
still copying.

Found 2026-11-25 by two workers' full runs: the runtime's
`storage::tests::a_node_reaches_the_storage_nodes_listed_and_reads_on_as_the_primary_stops_in_order`
failed once with *a Storage node finding its primary … copying, not
promoted until ready*, and a persist Storage succession test failed once;
each passed alone, the first 3 of 3 in 0.35 to 0.43 s. Needed: what each
waits on found, and the wait bounded by the event, never by more time
(the millisecond rule), so a loaded machine changes nothing.

## 186. A far end's SFTP port and `--slice --bind` to one far end are reached by no run

**At GA:** after GA. Code no run reaches and no user configures; whether to
delete or keep it can wait.

Found 2026-11-25: with every far end on a machine of its own or a process of
its own, the far end the rig served on the host is deleted, so
`configure::placed::FAR_END_PORT` and `xmip-service --slice --bind` to one
far end are left without a caller. Needed: the owner's choice, delete or
keep.

## 187. Ansible makes no far end's machine

**At GA:** after GA. A far end's machine is System Tests scaffolding that msdsc
already makes; a user's nodes are deployed by templates of their own.

Found 2026-11-25: `deploy/dsc/ansible` has no role for a System Tests far
end, where msdsc places and starts one. Needed: the role, or a refusal
naming msdsc.

## 189. How a run runs is not shown beyond PowerShell

**At GA:** after GA. Whether a test run ran as processes, machines or
containers matters to the estate's testers, not to an operator watching
Messages.

Found 2026-11-25: `[run] runs_as`, `Process`, `VirtualMachine` or `Container`, is
in the run's record and `Get-XmipTestStatus`, but not in operate's
`RunHeader`, the ABI or the operator views. Needed: the run line says it.

## 190. The account's own Xmip folder is found twice

**At GA:** after GA. Two spellings of where an account keeps its Xmip folder is
duplication inside the estate; nothing a user configures or sees changes.

Found 2026-11-25: `runtime::signed::own_folder` (Rust) and
`Get-XmipAccountFolder` (PowerShell) each spell where an account keeps its
Xmip state. Needed: one, the other asking it through the ABI.

## 196. No network Stream without TLS is received by the assembled service

**At GA:** required. A plain TCP, MLLP or UDP Receive Location refuses every
sender without a TLS client certificate, where BizTalk's MLLP adapter takes
such HL7 senders daily.

Found 2026-11-25 linking far ends: a node built with the `ip` identifier
refuses every Stream over a network transport not mutually authenticated by
TLS, because no authenticator verifies `ip`, so no UDP or plain TCP Receive
Location of xmip-service is proven receiving; only POP3 is. Needed: an
authenticator for `ip`, or the refusal said in words at the Location.

## 197. The serial technology opens every port 8N1

**At GA:** after GA. Serial parity matters for HART modems and M-Bus level
converters, lines neither BizTalk nor MuleSoft drives, and 8N1 serves every
other serial device.

Found 2026-11-25 with the pseudo-terminal far ends: a HART modem speaks odd
parity and an M-Bus level converter even, so neither works on a real line
until a Location can set parity. Needed: parity, data and stop bits on a
serial Location, each protocol's default its own.

## 202. A node's published Instances are current only for what it turned

**At GA:** required. In a cluster of several nodes the live view shows an
Instance another node turned as it was, a stale Waiting or Failed, where
BizTalk's console reads one MessageBox.

Found 2026-11-25 with 192: a node publishes the newest 20 Instances of each
Work Process, but only for Instances it read at start or turned itself, so
one turned by another node of the cluster is shown as it was. Needed: the
window read from the Ledger, or each node's turns published to the others.

## 203. The VS Code designer is not checked with data objects

**At GA:** after GA. The process and BPMN crates already read and test BPMN
data objects, so only a test in the VS Code designer is missing.

Found 2026-11-25 with 191: a Work Process design keeps an Instance's values
in BPMN data objects, which the process and bpmn crates read and test, but
no test opens such a design in the VS Code designer. Needed: that test.

## 205. A writer's first audit record still reads the file back to its chain

**At GA:** after GA. A writer's first audit record takes a read that grows with
the audit file; nothing is lost or misplaced, and the cost is paid once per
writer.

Found 2026-11-25 resolving 180: a writer's first record in a process finds
its chain's last record by searching the audit file back from its end, now
at the disk's reading speed but growing with the file. Needed: each
writer's chain head kept beside the file, so a first record costs the same
in any file.

## 206. A newly built program's first start on Windows waits before its first line

**At GA:** after GA. A wait of up to four seconds at the first start of a newly
built program on Windows is paid once per build, never per Message.

Found 2026-11-25 resolving 180: the first start of a newly built image took
0.4 to 4 s on Windows before its first line, the operating system's, paid
once per build, since each far end's image is a hard link to it. Needed:
what Windows does in that time measured and named, and whether a signed or
excluded image is spared it.

## 207. An Ethernet Receive Location takes every frame its interface carries

**At GA:** after GA. Raw Ethernet frames are neither a BizTalk adapter nor a
MuleSoft connector, and until a Location filters by EtherType it suits a
dedicated interface.

Found 2026-11-25 linking Ethernet on a kernel link: the raw socket is bound
to every EtherType (`ETH_P_ALL`, the only one nix's `SockProtocol` names for
it) and the transport takes whatever its link hands it, IP among it, each a
Stream; and the transport says a read of its link returns at once, which a
kernel link's does not. Needed: the Location's EtherType filtered, and the
waiting said per link.

## 209. Windows nodes run in Linux containers

**At GA:** after GA. Only the System Tests' container runs give Windows nodes
the Linux build, and BizTalk runs in no container, so a moving user loses
nothing.

Found 2026-11-25 resolving 188: a run in containers gives every node and
far end the Linux build; the Windows Server Core containers on containerd of
ADR-0015's amendment of 2026-11-23, with the isolation the owner chose on
2026-11-25, are not built. Needed: containerd and the Windows Containers
feature, Windows builds given to them, and a network where a Linux and a
Windows container find each other by name.

## 210. A roll in containers that ends on its own leaves its containers

**At GA:** after GA. Containers left after a roll that ends on its own belong
to the estate's test rig, which no user runs.

Found 2026-11-25 resolving 188: a roll that ends by `-Rounds` or `-Duration`
leaves its containers running until the cluster's next start, since
`Stop-XmipTest` refuses a run that has ended. Needed: the end of the run
takes them away.

## 211. Runs in containers are unproven on Podman

**At GA:** after GA. Proving runs in Podman's containers is work on the
estate's rig; how a user runs a node is the user's choice.

Found 2026-11-25 resolving 188: `-Container` ran in WSL containers on
Windows; the Linux test computer has no Podman, and installing it takes
root. Needed: Podman there, and a run in its containers.

## 212. WSL containers are made one after another

**At GA:** after GA. Making the test containers one after another costs minutes
before a roll, and only the estate's testers wait for it.

Found 2026-11-25 resolving 188: `wslc` makes, fills and starts one
container in about 12 s, so seventeen take some 3.5 minutes before the roll
starts. Needed: made side by side.

## 213. A Google Location's bearer token expires within the hour

**At GA:** required. A Google Location stops working within the hour as its
bearer token expires, until an operator sets the secret again by hand.

Found 2026-11-25 linking google-cloud-storage and google-pub-sub: they
present the bearer token the Location's secret holds, and a token Google
issues lives an hour at most, so an operator sets it again before then.
Needed: a service account's key exchanged for a token as the Location
connects (a signed JWT, RFC 7523).

## 215. A test computer's copy fails the Offline test until fetched

**At GA:** after GA. A test computer's offline check needs one fetch first; the
estate's rig alone.

Found 2026-11-26 on a newly made test computer folder: Cargo.lock is not
tracked, each start's copy removes it, and nothing fetches every
platform's packages there, so `cargo metadata --offline` fails until one
`cargo fetch` is run in the copy. Needed: the test computer's setup
(`Install-XmipTestComputerLibrary`) fetches.

## 216. A declaration's documentation links to code it is built without

**At GA:** after GA. Developer documentation that does not build without the
implementation is the estate's documentation gate; no Message or operator meets
it.

Found 2026-11-26 with the transports' and contracts' declarations: a
crate's root documentation names items behind its default feature, so
`cargo doc --no-default-features --features declaration` reports
unresolved links in declaring crates — file and http among the
transports, nine of the twenty contracts — and stops with an error on
http. No gate builds the documentation that way. Needed: a crate's root
documentation whole in either build, and a gate that builds it.

## 217. A technology takes part by a list, not by its library on the path

**At GA:** after GA. The editors cannot list the contracts a Validate step may
name, so an author types `xml-schema` or `csv` by hand meanwhile.

Found 2026-11-26 giving the contracts their declarations: a Validate
step names a contract by its `format`, the contract's
`declaration::NAME`, and the catalogue's `Carried` holds settings and
schemes alone, so no surface can offer a step's `format`; and no process
carries a contract at all — a node's start carries transports only, since
it refuses a Location naming a contract (arrival validation is decided,
not built), so a Location's contract settings are held to no
declaration.

The question asked then, how the catalogue carries a contract, the owner
overruled on 2026-11-27, recorded 2026-12-06 (ADR-0025 and ADR-0064,
amendments 2026-12-06): no list is the rule; a module takes part by its
library on the path fulfilling the C ABI, its interfaces and its
enumerations, and the VS Code designer caches the module libraries and
the language server asks them. Needed, after the demo of 2026-12-18:

1. Enumerating a path's module libraries, through the runtime's loader
   (`xmip_module_probe_v1` opens one by its path today).
2. The C ABI answering what a module provides beyond its descriptor: its
   name and settings, its recognition of a sample and its fit, and reading
   a sample (`xmip_module.h` section 12 answers a contract's `load`,
   `validate` and `implies` alone).
3. Whether the built-in technologies, linked into the program today,
   become libraries on the path, or the program answers those it links
   through the same enumeration: the owner's.
4. `xmip-lsp` caching the path's libraries when the designer starts and
   asking them, and the gathering crate's list and the catalogue replaced,
   not kept beside it (ADR-0064, amendment 2026-11-26, decisions 15 to 17).
5. The C ABIs, interfaces and enumerations that clear a module made
   outside Xmip, which differ from those that clear Xmip's own.

FFPD across security boundaries (ADR-0064). A team may share an
Integration design while keeping its binaries inside a restricted
environment. Let the author enter a resource name even when local
discovery cannot offer it. Save the reference in ordinary TOML and
keep checking everything that can be checked locally.

Implement the [FFPD resource verification indicators](../decision/ADR-0064-developers-design-in-vs-code.md#ffpd-resource-verification)
beside each reference. Check that successful verification with a mockup
leaves the actual resource unverified and that LSP errors remain visible
independently.

No checkbox or manual approval should mark a resource as verified.
The receiving team must be able to resolve and verify the same name
before Publish without sending the binary back to the author.

## 218. Wireless M-Bus is proven on no receiver stick

**At GA:** after GA. Wireless M-Bus receiver sticks are no BizTalk adapter or
MuleSoft connector, and proving one on real hardware can follow.

Found 2026-11-27 giving wireless M-Bus a receiver stick on a serial port
(ADR-0015, amendment 2026-11-27): the stick's protocol, IMST's Wireless
M-Bus Gateway host controller interface, is written from its document,
version 2.4, and proven only against Xmip's own stand-in, `stick::Stick`,
on a port in process and on a pseudo-terminal pair. What the document
leaves open is open here too: its table gives the send request as the
radio modules' alone, where its section names the iU891A-XL too; the
sticks' power range is "TBD"; and its document state is "wip". Not built:
the stick's encryption and decryption, its device list and keys, which an
encrypting meter's telegrams need. Needed: one iU891A-XL or iU893A-XL on
the test computer, and the transport driven through it.

## 219. A LoRaWAN Send Location reaches only a Class C device

**At GA:** after GA. LoRaWAN is neither platform's, and a Send Location that
reaches Class C devices alone can grow to Class A later.

Found 2026-11-27 giving LoRaWAN the packet forwarder protocol (ADR-0051,
amendment 2026-11-27): a Send Location sends each frame down at once, on
its `frequency` at its `data_rate`, where a Class C device listens between
its uplinks. A Class A device, most battery devices, listens only in the
two receive windows just after its own uplink, so a Stream sent to one is
transmitted when it hears nothing. Needed: a Send Location holding a
Stream for a Class A device until its next uplink, and sending it in that
uplink's first window, timed from its `tmst`, as a confirmed uplink's
answer already is; and a device's class a setting.

## 222. The System Tests do not run on a test computer

**At GA:** after GA. Starting the System Tests on a test computer is the
estate's rig, which users never run.

Found 2026-11-27 starting one node of every role on a macOS 15 test
computer: `Start-XmipTest -Suite Xmip.ReferenceEnvironment` with `-Cluster`,
`-Nodes` and `-ComputerName xmip-mac01` is REFUSED before anything is sent,
*-ComputerName belong to Xmip.Core and Xmip.Internal, not
Xmip.ReferenceEnvironment*, as `Get-XmipSuiteSwitchRefusal`'s table gives it
to the `pester` and `internal` kinds alone (and its sentence says belong for
belongs). So the node was started by hand: the estate sent by a Xmip.Core
run, then, over ssh, `pwsh` in the copy, the module imported and
`Start-XmipTest -Suite Xmip.ReferenceEnvironment` run there, with the
environment the copy's runs are given and outside the copy's lock, which the next send does not wait on. Needed: the
rolls taking `-ComputerName` as the internal tests do, sent, started,
observed and stopped by `Get-XmipTestStatus`, `Get-XmipTestResult` and
`Stop-XmipTest -ComputerName`.

## 223. A run's placement is refused only after its build

**At GA:** after GA. A run refused only after its build costs the estate's
testers time, never a user's Messages.

Found 2026-11-27 starting the System Tests with one node of every role on a
macOS 15 test computer: one node in `-Nodes`, its `-NodeRole`
'operational,monitoring,receiving,work-processing,sending,development,storage',
and no
`-NodeCapability`, passed every check `Start-XmipTest` makes, built for 22
minutes, and the roll ended before its first snapshot: *REFUSED: no node
satisfies work requiring serving Receive, firewall-party-e; considered* the
one node,
*(operational,monitoring,receiving,work-processing,sending,development,storage;
declares none)*, and the same for firewall-party-d, erp-direct and
order-approval-module, the Node capabilities the Reference Environment's
work is placed by. A node's
roles are refused before anything starts (`Get-XmipNodeRoleRefusal`,
ADR-0055); the placement of the cluster's work on its nodes' capabilities
is refused by the roll, after the build. Neither
`test/core/system-test/README.md` nor `Start-XmipTest`'s help names the capabilities a run of named nodes needs.
Needed: the placement asked before the build, as the roles are, and those
capabilities said where `-NodeCapability` is.

## 224. A System Tests node is its own Storage only under a Storage name the Reference Environment gives

**At GA:** after GA. The test roll's node file keeps the Reference
Environment's Storage names, while a user's own cluster file names its own
Storage nodes.

Found 2026-11-27 starting one node of every role on a macOS 15 test
computer. Each served node's file is sliced from the Reference Environment
compiled into the roll (`reference_environment::CLUSTER`, `include_str!`
of `configuration/Common Recommended Environment.xmip`), whose `[storage]
nodes` names its two Storage nodes; `served::given::cluster_text`
rewrites an entry to a loopback
address only where a run's Storage node has that name, and never reads the
`[storage]` `Write-XmipTestCluster` writes into the run's own file. So a node
of the tester's own naming with the storage role refused at accept-work,
*no Storage node answered*, each of the two named, *resolving the peer:
failed to lookup address information*; and a run of the first Storage node
alone still lists the second, so its one Storage node is one of several, stays *a standby Storage node,
epoch 0, ready*, and refuses the same way, where a node whose `[storage]`
lists none is the only one, embedded (`runtime/src/storage.rs`). Not
macOS's: it is in the code every system runs. Needed: the served file's
`[storage] nodes` taken from the run's nodes by their role, and none where
one node is the cluster's only Storage node.

## 226. The macOS keychain's round trip is run inside no login session

**At GA:** after GA. BizTalk never ran on macOS, and a macOS node takes the
file key store by default, the keychain only where its `[store]` names it.

Found 2026-11-27, as *a node's own Storage does not open on macOS outside a
login session*, on a macOS 15 test computer, over ssh, with nobody logged
in at its screen: a node of every role, its own Storage node, refused at
accept-work, *did not open: the store's data key: key store: keychain: User
interaction is not allowed.* A `[store]` naming no key store takes the
platform's, on macOS `xmip-core-secret-keychain`, whose key-encryption key
is an item of the login keychain, locked until its owner logs in at the
screen; `security show-keychain-info` over the same ssh is refused the
same way. With `[store] key_store = "xmip-core-secret-file"` the same node
started: its signed slice activated, RocksDB and SQLite opened, Storage
served over mutual TLS, *accepts work*, and stopped when its input ended,
drained in 21 ms. A node started by a test computer, over ssh or as a
launchd daemon has no login session; one started inside a developer's
login session was not tried. The keychain crate's README still says *Not
run on macOS*. Needed: the key store a macOS node takes by default opening
without a login session, or the node refusing it in words before it
starts; and the keychain crate's tests run on macOS.

Narrowed 2026-12-06: the node refuses it in words before it starts. A node
keeping its own Storage asks its key store at phase 3, before any host
service starts, whether it keeps and gives the Storage node's
key-encryption key (`KeyStore::reached`, the key read or made as the first
wrap would make it), and one that does not is refused there, the key stores
the node was built with named in its place (ADR-0063, amendment
2026-12-06). Over ssh the login keychain answers a key it does not hold as
not found and refuses the key's making with `errSecInteractionNotAllowed`,
which the keychain now says in words: *keychain: locked; the login keychain
opens only when its owner logs in at this Mac's screen, and a process
started over ssh or as a launchd daemon has no login session*. On the
macOS test computer the same day, over ssh with nobody logged in at its
screen, the keychain's tests said so in those words and skipped their round
trips, the key home's and the keychain's internal tests passing there; the
runtime's test of a key store that does not answer, refused at phase 3
naming the others, passed on the Linux test computer. A node of every role
with its own Storage was not started on the Mac again.

Narrowed again 2026-12-06: a node's own Storage opens on macOS outside a
login session. Where `[store]` names no key store, every Unix, macOS among
them, takes the file, `xmip-core-secret-file`, by one rule,
`configure::store::PLATFORM_KEY_STORE`, and the keychain is a node's where
`[store]` names it (ADR-0063, amendment 2026-12-06; agreed the same day as
recommended). Still needed: the keychain's round trip, a key
made, kept and read back, run on macOS where the login keychain is open,
which over ssh takes the account's password (`security unlock-keychain`)
or a login at the screen.

## 229. Bluetooth is proven on no radio and against no other RFCOMM stack

**At GA:** after GA. Bluetooth to phones and scanners is no BizTalk adapter or
MuleSoft connector; Xmip to Xmip on Linux works, and real radios and pairing
can follow.

Found 2026-11-27 giving Bluetooth the kernel's L2CAP sockets (ADR-0015,
amendment 2026-11-27): a Location reaches a controller through them on a
dynamic PSM, 4097 unless it names another, with Xmip's own RFCOMM above,
and it is proven only between two virtual controllers the crate makes over
`/dev/vhci`, Xmip at both ends. A phone, a barcode scanner or a laptop
serves RFCOMM on PSM 3 and names its server channels in SDP; on Linux PSM 3
is the kernel's RFCOMM's, so Xmip's never meets theirs, and no SDP record
is read or offered. The channel opens at the kernel's default security,
low, with no pairing and no encryption, and the virtual controllers have
no Secure Simple Pairing, so what a real controller with it asks of such a
channel is unproven. Needed: Xmip's RFCOMM reaching PSM 3 — through the
kernel's RFCOMM sockets, or PSM 3 itself with a privilege the owner grants
— and SDP; a Location's security and pairing through `bluetoothd`'s agent;
and a Stream carried both ways with an independent stack on a real radio:
Windows' on the owner's laptop, and a phone's, against the Linux test
computer's own controller.

## 230. A Bluetooth Location reaches a controller on Linux alone

**At GA:** after GA. Bluetooth on Windows and macOS extends what neither
platform offers, and Linux nodes carry it today.

Found 2026-11-27 with problem 229: off Linux a Location's device address
is refused as its transport is opened, saying so, and `xmip-service` links
bluetooth on Linux alone. Windows gives a program no L2CAP socket, only
RFCOMM's (Winsock's `AF_BTH`), and macOS reaches a controller through its
IOBluetooth framework, which the crate does not call. Needed: for each
target, whether Xmip's RFCOMM rides what the system gives or the target
speaks the system's RFCOMM, and the transport linked where it reaches a
controller.

## 231. Two Bluetooth Receive Locations on one controller need two PSMs

**At GA:** after GA. Until they share one listener, two Bluetooth Receive
Locations on one controller each take a PSM of their own, and no moving user
relies on Bluetooth.

Found 2026-11-27 with problem 229: each Receive Location binds a listener
of its own at its controller and PSM, and serves whichever server channel
a peer opens on it, so a second Location at the same controller and PSM is
refused as the node starts, the PSM taken. RFCOMM serves every server
channel on one channel to its PSM. Needed: the Locations of a node at one
controller and PSM sharing one listener through `transport::Sharing`, as a
serial port's do (ADR-0064, amendment 2026-11-15), each taking the data
links of its own server channel.

## 232. Thread, Zigbee and WirelessHART are proven on no radio but Linux's virtual pair

**At GA:** after GA. Thread, Zigbee and WirelessHART devices are no BizTalk or
MuleSoft integration, and proving them on real radios can follow.

Found 2026-11-27 giving the three an IEEE 802.15.4 interface of Linux's
kernel (ADR-0051, amendment 2026-11-27): each is proven only through the
two radios `mac802154_hwsim` makes, whose air loses nothing, between ends
that are both Xmip's own. A device of another maker is not reached: Thread
here is uncompressed IPv6 over 6LoWPAN with no header compression, no Mesh
Link Establishment, no commissioning and no MAC security, all of which a
Thread device requires; Zigbee has no network formation or joining, no
network or APS security and no route past one hop; WirelessHART's MICs
are zero, with no network or session key and no join. Needed: an 802.15.4
transceiver Linux's MAC drives on the test computer, and a device of each
technology on its air.

## 233. WirelessHART's time slots are not kept on an 802.15.4 interface

**At GA:** after GA. WirelessHART's time slots matter only for a mesh neither
platform reaches, and a gateway's own interface is the likelier way in.

Found 2026-11-27 (ADR-0051, amendment 2026-11-27): IEC 62591 is a
time-slotted, channel-hopping mesh — ten-millisecond slots on a clock the
network shares, each link in its slot on its channel — and the kernel's
MAC sends at once on one channel once the air is clear. The slots are the
device's own count (`tdma::Superframe`), stamped on its answers and shared
with no gateway, so a device that transmits and listens in its slots alone
is not reached and the timing is unproven. Needed: a MAC that keeps a
network's slots and channels, which an 802.15.4 interface's does not, or a
WirelessHART gateway's own interface to the mesh.

## 234. A node's Locations on one 802.15.4 interface each hear every frame

**At GA:** after GA. Several 802.15.4 Locations on one interface hear each
other's frames only on radios neither platform offers; one Location per
interface works meanwhile.

Found 2026-11-27 proving the three on one pair of radios (ADR-0015,
amendment 2026-11-27): the kernel hands every frame sent to an interface
to every socket bound to it, and each Location opens a socket of its own.
So a frame meant for one Location is read by every other too: a Thread
Receive Location takes a datagram for another port as a protocol error,
and a Zigbee Send Location waiting for its acknowledgement takes another's
frame as an acknowledgement of something else, so two Locations of a node
on one interface fail each other, and the service test carries the three
one at a time. Needed: the Locations of a node naming one interface
sharing its one socket, each taking its own frames and keeping the others'
for them, as LoRaWAN's Locations share the gateways' socket
(`transport::Sharing`; ADR-0051, amendment 2026-11-27).

## 235. A test computer's copy in a longer folder puts the service tests' endpoints past a Unix socket's path

**At GA:** after GA. A test computer's copy folder too long for a Unix socket
path affects the estate's rig; a deployed node keeps its sockets in its own
folder.

Found 2026-11-27 running the root's tests on a Linux test computer from a
copy in `w/xmiptest-reference`, the `folder` its
`.local-work/test-computer/<name>.toml` names: `door` and `failover`
refused their node at accept-work, since its local operate endpoint,
named for the test's folder and the node, would be a Unix domain socket at
a 115-byte path in the run folder beside the copy, where such a path holds
107. From `w/xmiptest`, ten bytes shorter, it is 105, and both tests pass
from the longer copy with `XMIP_RUNTIME_DIRECTORY` naming a shorter folder
only its owner writes. So the folder a test computer's copy takes has a
limit nobody is told of. Needed: the tests' endpoints named short enough
for any folder `Start-XmipTest -ComputerName` takes, or the folder refused
in words before a run.

## 236. The examples are built and tested by nothing

**At GA:** after GA. The C, Go, Java and Python examples are unproven, not
known broken, and the loader they show is tested in the runtime.

Found 2026-11-28 mounting them at `example/` (ADR-0016, amendment
2026-11-28; the owner, that day: *Mount them all*). The C and C++, Go, Java
and Python contracts were written against `xmip_module.h` as it stood in
September, and since their gate went on 2026-10-05 (ADR-0042, amendment
2026-10-05) nothing has compiled one, run its own tests (`go test`, the
plain Java checks, the standard-library Python checks) or opened its library
as a node would, so whether each still answers today's header is unproven
and an example can drift from the boundary it shows. C and C++ build with
the compiler Rust already requires; Java and Python are optional
prerequisites for the Event bindings; Go is in `prerequisite.toml` no more.
Needed: on a test computer, each example built as a shared library against
`module/foundation/abi/include`, its own tests run and its library opened
through the runtime's loader, SKIPPED in words where a toolchain is absent,
Go back as an optional prerequisite; and the owner's word on whether that
is the estate's work, since an external module handles its own compilation
(ADR-0042, amendment 2026-11-05).

Found 2026-12-06 by the estate code review: unbuilt, each of the four
holds faults a host would meet. The Python shim starts the interpreter
and never gives up its lock
(`example/contract-python/shim/xmip_python_shim.c`, line 56, no
`PyEval_SaveThread`), so a validation on any thread but the one that
started it waits for good at `PyGILState_Ensure` (lines 161 and 187),
where its README says a host may validate on any thread. The Java shim
deletes no local reference `call_string` makes, the class and the
answer (`example/contract-java/shim/xmip_java_shim.c`, lines 168 to
184), detaches no thread it attached (line 159), leaves the JVM's
exception pending after a failed `NewByteArray` (line 218) and uses
`NewStringUTF`'s answer unchecked (line 221). The C++ example lets
`std::bad_alloc` out of `load`, which builds its string outside any
`try` (`example/contract-c_cpp/src/contract.cpp`, lines 80 and 81), and
out of `validate`'s handler of it, which builds a string again (lines 97
and 98), against the boundary's rule that nothing unwinds across it
(specification, section 6). The Go example narrows a `size_t` to
`C.int` (`example/contract-go/contract.go`, lines 36 and 40), so a
Stream of 2 GiB or more panics in the exported function. And none asks
its host whether it was `cancelled`. The build and test this problem
needs find each, and each is fixed with them.

Redone 2026-12-09 by the bindings redo, with six of those faults fixed.
The Python shim gives the interpreter up after starting it and attaches
each call through a view of the main interpreter (PEP 788, Python 3.15);
the Java shim finds the contract class and its methods once at `start`,
deletes the answer's local reference and clears the exception a failed
`NewByteArray` leaves; the C++ example catches in `load` and keeps its
last error as a `std::string_view`, so `fail` allocates nothing; and the
Go example views the C bytes with `unsafe.Slice`, so no length passes
through a C `int`. The C and C++ examples, the Go example's `bridge.c`
with a stub in place of the Go export, and the Java shim against JDK 21
were built with GCC 13 and Clang 18, every warning an error, and driven
by `probe.go`'s probe on a test computer, by hand and not by the estate. Still open: the Java shim detaches no thread it
attached, uses `NewStringUTF`'s answer unchecked, and hands it and takes
from `GetStringUTFChars` the modified UTF-8 that JNI specifies, where the
module boundary carries standard UTF-8; it narrows a Stream's length to
`jsize`, so a Stream of 4 GiB or more may be judged by a part of it alone
(`xmip_java_shim.c`, `validate`, the `NewByteArray` call); both shims cut
an answer at their fixed buffer, where a UTF-8 sequence may be cut in
two; none asks whether it was `cancelled`; Go and the Python shim were
not built, the test computer having no Go and no Python 3.15 headers.

On 2026-12-23 the [C example](../../example/contract-c_cpp/README.md#run-the-c-demo)
passed the Rust runtime's five loaded Contract checks on Windows and Linux.
It reads a chunk at a time. This manual check covers the C library only.
Automated coverage, cancellation and live Location binding remain open.

## 237. The xrust engine reads XML with a parser of its own

**At GA:** after GA. Which XML reader the XSLT engine parses with is the
estate's rule of one reader per format, settled once the engine runs a moving
user's maps.

Found 2026-11-28 mounting `xmip-core-transform-xrust`: `xrust` parses the
stylesheet and the document it transforms with `xrust::parser::xml`, a
second reader beside the estate's one, `codec::xml` over `quick-xml`
(ADR-0044, amendment 2026-11-13). `sxd-document` is the one precedent, kept
as the XPath engine's evaluation model and filled from codec's reader.
`test/ThirdParty.Test.ps1` names no `xrust`, so it passes; adding it as the
technology's own backend would admit the second reader the gate exists to
keep out, so it was not added. Needed, with problem 53: `xrust`'s tree
filled from codec's reader, or the owner's word that an XSLT engine reads
XML its own way as the XPath engine evaluates its own model.

Found 2026-12-06 by the estate code review: the second reader also
expands what a document declares. `xrust`'s parser, which reads every
stylesheet the engine compiles and every document it transforms
(`transform/xrust/src/lib.rs`, `document`, lines 131 to 145, called at
line 103), expands the entities a document type declares and bounds only
how deeply they nest, at eight, never what they expand to: a few hundred
bytes of nested entities expand to gigabytes in the node's memory, where
codec's tree refuses a document type declaration. Nothing links the
engine yet (`unit/src/stylesheet.rs`, line 15, `ENGINES` empty), so no
node meets it; `xrust`'s tree filled from codec's reader ends it, and
the owner's other choice must bound what entities expand to before a
node links the engine.

## 238. Diagnosis and migration have their homes and no code

**At GA:** required. Without BizTalk's bindings, schemas and maps read into
Xmip, a moving BizTalk estate is rebuilt by hand, where Microsoft ships a
migration tool toward Logic Apps; diagnosis can follow.

Found 2026-11-28 mounting `xmip-core-diagnose` and `xmip-core-migrate`
again (ADR-0058, amendment 2026-11-28): searched that day, nothing in the
estate is plainly either. Nearest to diagnosis, each left where it is:
observe's advice on a step past its millisecond and on a backed-up Receive
Location (`.src/advice.rs`, `.src/advice/backlog.rs`), which says a cause
from published figures; the worst leaf and its evidence beneath a scope,
on every surface; the monitoring role's record of a node that did not
answer (`runtime::plane::gather`). Nearest to migration: nothing reads
another product's configuration. Migration mounts as a Capability, where
ADR-0058 had it, though no Message waits for it, the test that clause 4
asks first. Needed: the owner's word on whether observe's advice is
diagnosis, the first piece of each (BizTalk's bindings read into a Xmip
Application, in `ROADMAP.md`'s phase D, for migration), and
migration's domain.

Narrowed 2026-12-03: ADR-0076, proposed, makes the capacity advice
diagnosis's first code and moves observe's advice with it (problem 275);
the owner's word on that record answers the first question.

Migration scope expanded 2026-12-22. Make migration from other integration
platforms as complete and verifiable as possible. Start with BizTalk and
design the import process so other platforms can follow. Proposed checks
for each importer include the following.

- Inventory artifacts and dependencies offline. Link each source item to
  its Xmip equivalent or explain what requires a decision or manual work.
  Never silently discard an unsupported behaviour.
- Generate reviewable configuration and business Work Processes. Keep
  transport details on Ports and Locations and resolve credentials through
  Party and Secret references without copying secret material.
- Compare representative inputs on both platforms. Check transformations,
  routing to every destination, ordering, correlation, retries, recovery
  and unmatched Messages. Report differences before cutover.
- Make repeated imports safe for local edits. Rehearse cutover and rollback
  with in-flight work accounted for and no duplicate business effects.

## 241. The VS Code extension falls short of the UI rules

**At GA:** after GA. Developers design in the VS Code extension as they did in
Visual Studio or Anypoint Studio, and its missing tooltips, keyboard canvas and
help links can follow.

Found 2026-11-28 holding every surface with a user interface against
`doc/governance/ui-style.md`: its section 1, the tooltips, and the items of
its section 2, which the four problems 241 to 244 cite by number. The
extension's colors are VS Code's own tokens, so its themes follow the
editor's, high contrast included; its
edits undo with Ctrl+Z; its commands stand in the Command Palette; and the
language server's hover and completion explain each key. What is missing,
in `module/core/operation/gui/vscode/extension`:

- **Tooltips** (section 1): no button of either webview has one, the
  designer's kinds, Set, Remove and Add and the process designer's Connect
  and Compile among them (`webview/designer.ts`, `webview/process.ts`).
  Small.
- **Keyboard and names** (item 1): the Work Process canvas is mouse only,
  no shape or flow taking focus or a key (`webview/process.ts`), medium;
  the routes canvas is an `svg` of `role="img"`, so the nodes inside it
  never reach a screen reader (`webview/routes.ts`), small; a value input
  has no name of its own and every row's Set and Remove share one
  (`webview/designer.ts`), small; a focused route node loses its outline
  (`media/designer.css`), small.
- **200 % zoom** (item 3): fixed widths do not reflow in a narrow pane
  (`media/designer.css`, `media/process.css`). Small.
- **States, progress** (items 4 and 5): no loading state until the server
  answers, and *xmip-lsp is not running* says why but not what to set
  (`src/asking.ts`); Compile and Validate show no progress
  (`src/process.ts`). Small.
- **Confirming** (item 6): Delete, the designer's Remove and the process
  designer's Remove act at once, naming nothing (`src/commands.ts`). Small.
- **Lists** (item 7): the designer's kinds and entries have no filter,
  search or sort. Small.
- **Help, shortcuts** (items 8 and 9): no link to the documentation from
  either webview or command, no walkthrough, no keybinding
  (`package.json`). Small.
- **Resources, last view** (items 10 and 11): every word is a literal in the
  TypeScript and the manifest, with no `package.nls.json`; the chosen view
  and entry are not kept by the webview's state. Small.

Size: medium altogether, the process canvas's keyboard the largest part.

## 242. The Operation Desktop's own pages fall short of the UI rules

**At GA:** required. In the Operation Desktop, Revoke ends a certificate for
good on one click and both Keeps overwrite unasked, where
an operator's console confirms such acts first.

Found 2026-11-28 by the same audit, on what the Desktop draws beside the
shared views (problem 243): Authority and Certificate, in
`module/core/operation/gui/src/Xmip.Operations`. The Configure page the audit
also read is gone, its findings with it: a cluster's configuration is edited
outside Operations (ADR-0064, amendment 2026-12-16). The Desktop is aware of
each monitor's DPI. What is missing:

- **Tooltips** (section 1): Inspect, Set up, Revoke,
  Export, Back up and Sign (`Components/Pages/Authority.razor`), Make the
  request, Share, Keep the chain and Keep the authority
  (`Components/Pages/Certificate.razor`). Small.
- **Names** (item 1): the export format's select and the request's text
  have no label, and every Revoke is named *Revoke* alone. Small.
- **States** (item 4): Authority opens on
  a bare form that says nothing of what to do first. Small.
- **Progress** (item 5): the Authority's and the Certificate's acts only
  disable their buttons. Small.
- **Confirming** (item 6): Revoke acts at once, for good, naming no serial
  or subject; Keep the chain and
  Keep the authority overwrite their files unasked. Small.
- **Lists** (item 7): the Authority's issued certificates have no sort,
  filter or copy of a serial or fingerprint. Medium.
- **Shortcuts and a palette** (item 9): no keyboard accelerator, no menu
  and no command palette anywhere (`App.xaml.cs`). Large.
- **The window** (item 10): its size and place are not kept, and it opens
  on the first view, never the last. Small.

Size: large altogether, the command palette the largest part.

## 243. The web surface and the views it shares with the Desktop and the phone fall short of the UI rules

**At GA:** required. An operator watching a cluster that does not answer sees
it empty, and Replay, Remove and a secret's replacement act unconfirmed, unlike
the console a moving operator knows.

Found 2026-11-28 by the same audit, in the component library both hosts
render, `module/core/operation/gui/src/Xmip.Gui`, and the web host
`Xmip.Gui.Web`; every gap here is the Desktop's and the phone's too. Its
dark theme's text passes contrast throughout, reduced motion stills the
pulses, moods are said in words on the rows, Audit and the Subscriptions
lists sort and filter, and the bar's order and the theme are kept. The
cluster's short name and its tooltip are shown (ADR-0028, amendment
2026-11-28). What is missing:

- **Tooltips** (section 1): the view tabs (`Components/TopNav.razor`), the
  Monitor's acts and figures and their abbreviations
  (`Pages/Cluster.razor`), the Event subscriptions' acts, the filter box,
  the audit filters, the sort heads and the pager
  (`Components/SortHead.razor`), and every status bar fact but the role and
  the cluster. Medium.
- **WCAG 2.2 AA** (item 1): in the light theme `--muted`, the mood words and
  the hover text stand below 4.5:1 (the accent's deep cut, every link, reads
  at 4.5:1 or more in each color and theme since 2026-12-08,
  `AccentStylesheetTest`), and several
  focus borders below 3:1 (`wwwroot/xmip.css`); the Topology is an `svg`
  of `role="img"`, so its links and lines never reach a screen reader
  (`Components/TopologyGraph.razor`); no skip link, no `<main>` and no
  view's `h1`, so focus never moves on navigation
  (`Components/Frame.razor`); a row's link and a sort head lose their role
  to `row` and `columnheader` (`Components/AuditTable.razor`); a needs
  attention row's mood, a topology node's state and three link patterns
  are said by color alone; each row's act is named by its verb alone; the
  error banner's close takes no focus and has no name
  (`Xmip.Gui.Web/Components/Layout/MainLayout.razor`). Medium.
- **The theme** (item 2): no high contrast, the system's,
  light and dark alone (`Surface/Theme.cs`), the mood dots vanishing in a
  contrast theme; the web's reconnecting panel wears the accent.
  Medium.
- **200 % zoom** (item 3): the audit, Subscription, Event subscription and
  Dead Message Queue rows are fixed grids of 50 to 72 rem with no narrow
  layout and no box to scroll in, so they run past the window
  (`wwwroot/xmip.css`). Medium.
- **States** (item 4): no view has a loading state, a cluster not yet
  answered reading as one with nothing; Instances has no empty state
  (`Pages/Instances.razor`); *No … here matches* stands where no filter is
  set and says neither why nor what next; the error banner says *An
  unhandled error has occurred* alone. Medium.
- **Progress** (item 5): a Quest probes inside the view's read, and
  *verify chains* likewise, with no progress, though the last probe's time
  would give the ETA (`Pages/Reports.razor`). Medium.
- **Confirming** (item 6): setting a secret over one of its name
  (`Components/SecretSet.razor`) acts at once. Every object's action is
  previewed and confirmed in the action bar since 2026-12-09
  (`Components/ActionBar.razor`; ADR-0052, amendment 2026-12-09). Small.
- **Lists** (item 7): no value can be copied anywhere, ids, scopes or
  fingerprints; Instances, Secrets and Reports neither sort nor filter;
  Audit searches its locations alone. Medium.
- **Help** (item 8): no view has F1 or a link to its documentation.
  Medium.
- **Shortcuts** (item 9): none beyond Escape in Settings and Enter on a
  topology line. Medium.
- **The last view, resources, dates** (items 10 and 11): the bare address
  opens the first view, never the last (`Pages/Start.razor`,
  `Surface/IPreferenceStore.cs`; ADR-0052, amendment 2026-11-28; the
  Topology's movement is a choice kept in Settings since 2026-12-08), small;
  every word is a literal in the Razor or the C#, with
  no resources, large; dates follow four rules, the invariant UTC form,
  the machine's culture and zone (`Surface/PersonTime.cs`), Audit's own
  and the Authority's, and some counts are raw where the rest are the
  runtime's figures, small.

Size: large altogether, the resources the largest part.

## 244. The phone app falls short of the UI rules

**At GA:** after GA. Neither BizTalk nor MuleSoft gives operators a phone app,
so the phone's polish can follow.

Found 2026-11-28 by the same audit, on the Android build of
`module/core/operation/gui/src/Xmip.Operations`: an Observer following one
node, the shared views (problem 243) and the Certificate page. Its targets
are 44 pixels on the nav, the cog, the acts and the crumbs, its rows fall
to one column, and an Observer is offered no act. What is missing:

- **Zoom** (item 3): its page blocks pinch zoom, `user-scalable=no`
  (`wwwroot/index.html`); the shared wide rows (problem 243) hit it
  hardest. Small.
- **Targets** (item 1): Arrange's arrows, the audit's selects
  and times, the sort heads, the pager and the secrets' node links stand
  below 44 pixels. Small.
- **States** (item 4): a `gui.toml` missing or not saying the remote
  surface stops it at start or at the first render with the generic banner
  or nothing, never the reason (`MauiProgram.Phone.cs`); until the node
  answers it says *Loading...* and then an empty Monitor. Small.
- **Progress** (item 5): the Keystore request and the two Keeps only
  disable themselves, though the Keystore may take time
  (`Platforms/Android/AndroidKeeper.cs`). Small.
- **Copying** (item 7): the request can be shared and not copied, and its
  text has no label (`Components/Pages/Certificate.razor`). Small.
- Not yet held: whether the WebView follows the system's font scale and
  its dark theme, which needs a phone.

Size: small altogether.

## 245. One estate crate goes by up to four local names

**At GA:** after GA. Which local name an estate crate goes by in the workspace
is build hygiene nobody running Xmip sees.

Found 2026-11-28 giving the estate's crates their dependencies by path
(ADR-0005, amendment 2026-11-28): the root's `[workspace.dependencies]`
holds a key for every local name a member gives an estate crate, 483 keys
for 209 packages, and 161 packages are named under more than one, Kafka as
`kafka`, `transport-kafka`, `transport_kafka` and `xmip-transport-kafka`.
Each key is held to one package, and the two that named two (`shape`,
`sql`) were renamed, but which name a crate is used by is still each
member's choice, and a third party's crate of the same name cannot take a
key an estate crate holds (`toml`, `regex`, `csv`, `yaml` are contracts').
Needed: one local name per estate crate across the estate, its `use` sites
following, and the workspace's plan (`Get-XmipWorkspacePlan`) refusing a
second.

## 247. A crate published to crates.io cannot take an estate crate by path alone

**At GA:** after GA. A moving user's transports are Xmip's own at GA, and a
crates.io package for writing third-party modules can follow.

Found 2026-11-28 with problem 245: `cargo publish` refuses a dependency
with no version (*all dependencies must have a version requirement
specified when publishing*), and the root's `[workspace.dependencies]`
gives an estate crate a path alone. `xmip-core-abi`, the boundary, takes no
estate crate and packs (`cargo publish --dry-run -p xmip-core-abi`, exit
0); crates.io's `xmip-module` (ADR-0075 clause 2) is not built. Needed,
when it is: a `version` beside the path for every estate crate a published
crate depends on, written by the workspace's tooling from the crate's own,
and each of those crates published first, or `xmip-module` depending on
none but the boundary.

## 249. A roll rolls the Reference Environment alone, so two clusters at once cannot be rolled

**At GA:** after GA. Rolling two clusters at once is the System Tests rig's
need; a user's cluster runs from its own Cluster TOML.

Found 2026-11-28 with the owner's ruling that a cluster's file names the
cluster (*CT should not exist*; ADR-0028, amendment 2026-11-28). Until that
day two rolls under two names typed to `-Cluster` were two clusters side by
side, each with its own web view. Now a second
cluster is a second file, and the roll cannot take one: it compiles the
Reference Environment in (`reference_environment::CLUSTER`, `include_str!`),
its Parties, Xmip Applications, far ends and the text each served node is
sliced from, and the run's own file supplies only the nodes; a second file
naming another cluster is refused at the first slice, since the compiled
file names the cluster its own way (`configure::slice_named`). So
`Start-XmipTest` rolls the Reference Environment and takes no cluster file,
and `Stop-XmipTest` and `Get-XmipTestStatus` have no cluster to choose
among. Needed: the roll reading its run's cluster file whole where it reads
the compiled text today (problem 224 is the same gap for `[storage]`);
`Start-XmipTest` taking a cluster file's path, the Reference Environment
where none is given; and `Stop-XmipTest` and `Get-XmipTestStatus` choosing
among runs by that path, never by a typed name.

## 252. Identifying a Stream's format reads the whole Stream

**At GA:** after GA. Nothing in production identifies a Stream's format yet, so
no Message pays for the whole read; the bounded look lands before the first
caller.

Found 2026-11-28 from an outside review checked against the code: where no
media type decides it, `Contract::identify` in csv, hl7-v2, json-schema and
xml-schema loads the whole Stream (`Stream::load`) to look at its first
bytes, and fixed-width, regex, toml, toon and yaml decode all of it as text.
Nothing in production calls `identify` yet, so no Message pays for it
today; the first caller that does pays a large Message's whole size in
memory. `Stream` offers `reader()` and `load()` alone. Needed: a bounded
look at a Stream's start, used by every `identify`.

## 253. A landing leaves PowerShell's runtime library stale

**At GA:** after GA. A stale runtime library trips the estate's own PowerShell
checks in a developer's tree, never an operator's installed Xmip.

Found 2026-11-28 after the round landed as `a734bb3d`: rebuilding the
surfaces in the owner's tree rebuilt the language server, the extension,
Desktop, Android and the .NET GUI, but not `xmip_core_operate`, whose
library the PowerShell module loads (`Import-XmipOperatorModule` copies
`target/debug/xmip_core_operate.dll` under `.local-work/operator`). The one
there was from 2026-11-25, so `Start-XmipTest -Suite Xmip.ReferenceEnvironment` failed:
the library *does not export xmip_cluster_said_v1*. Needed: the library
PowerShell loads built by every landing with the surfaces, or the module
refusing a library older than its source in words, naming the command that
rebuilds it.

## 254. A web host's secure listener takes every connection, its handshake bounded read by read

**At GA:** required. Anyone reaching a web host's secure port can tie up a
thread per silent or trickling connection, a denial of service a moving user's
security review rejects.

Found 2026-12-02 while every other listener of Xmip's own parts was bounded
(the outside review of 2026-11-28, on unbounded accepts; ADR-0031, amendment
2026-12-02): `SecureListener` (`runtime/src/secure_listener.rs`,
`accept_all`) starts a thread for every connection's handshake with no
count, and `secured::proven` bounds that handshake by a read timeout of
`HANDSHAKE_WITHIN`, ten seconds, on each read, so a browser-facing host
holds a thread for every peer that connects and says nothing, for ten
seconds each, and for good for one sending a byte inside each read's wait
(ADR-0009, amendment 2026-11-07: *not built*). Its accept pauses after a
failure since 2026-11-07 (`net::accepting::each` since 2026-12-02). The
operate listener's, Xmip Storage's and the sync listener's mechanics fit
(`net::accepting::Counts`, `tls::bounded`), and two things more are needed:
counts the host hands its listener — a web host has no `[tuning]`, so
`xmip_operate.h` section 21's listen and `Xmip.Abi` take them, with
defaults — and the handshake bounded in all over the recording
`tls::possession::handshaken` makes of it, which reads the socket itself.

Found 2026-12-06 by the estate code review: a TCP Receive Location that
terminates TLS bounds its handshake read by read too. Its guard lets
each read of the handshake wait `HANDSHAKE`, five seconds
(`transport/.src/guard.rs`, line 43; `Guard::answer`, lines 92 to 113),
and drives `tls::peer::answered`, not `tls::bounded`, which bounds a
handshake in all; and the Location answers each connection's handshake
on its receive's own thread (`tcp/src/lib.rs`, lines 130 and 139 to
150), so one client sending a byte every four seconds holds the
Location, and nothing else arrives through it, for as long as it keeps
on. Needed besides: the guard's handshake through `tls::bounded`, and
off the thread that receives.

## 255. A probe does not judge a table that disagrees with its descriptor

**At GA:** after GA. A node still refuses at start, in words, a module whose
table disagrees with its descriptor; the probe's early "fine" misleads only a
module author's check.

Found 2026-12-02 while a node came to refuse such a module as it opens it,
before any call on its table, whatever its trait (the outside review of
2026-11-28, on table versions; ADR-0057, amendment 2026-12-02):
`runtime/src/ffi/probed.rs` says a module's trait and version without
judging them, as a probe has no capability asking, so a library whose
table's `trait_major` or `trait_minor` differs from its descriptor's is
said to be fine by every surface and refused by the node that loads it.
The judgment is `ffi::lifecycle::head`; it refuses a missing table too,
which a probe cannot (the ABI's conforming example carries none). Needed:
the probe judging the table's version against its descriptor wherever the
module carries a table, in the node's words.

## 256. A Location or Port says whether it takes large Messages

**At GA:** after GA. The switch is built and explained on every surface; the
owner's word on routing that reads content, and design acts beyond VS Code, can
follow.

Decided 2026-12-02, built once the rounds before it have landed (the owner,
2026-12-02: *What if we would have a switch, like Allow Large Message. Such
a switch would allow large messages*; *Put that change, with your
recommendations in the work queue. Do not forget to update all related
tools, operations, VS Code extension or what not*). Problems 38 and 50
leave a Message larger than the memory budget meeting a ceiling where a
step needs it whole — built 2026-12-02: the node's `[tuning]
whole_chunks`, each Receive Location's own as it starts
(`ReceiveGate::ceiling`), which this switch lifts for a Location, and a
gathering send's at the node's budget for sends (`NodeBudget::hold_send`).
A switch, `allow_large_message`, off by default, on a
Receive Location, a Receive Port and a Send Port, a Send Location taking its
Port's:

- **Off**: a Message over the node's ceiling is refused in words before its
  sender is acknowledged (problems 38 and 50).
- **On**: the Location or Port is refused at start unless every step it
  configures streams, its transport, Preparation Steps, Contract and paths,
  as `runtime-model.md` section 10 already asks of an outgoing Contract;
  Transfer and Light depth (section 7) fit as they are, Context only with
  streaming steps.
- **A lane of its own**: large Messages take a byte budget and a pool of
  their own on a node, so one never waits ahead of the small ones; each a
  `[tuning]` default, per cluster and per node.
- **Routing by capability**: a Message over the ceiling matches only a
  destination that takes large Messages, a Send Port with the switch, a
  Send Port Group whose every Port has it; otherwise it is a Dead Message
  saying why, never a send that fails halfway.
- **No latency switch**: latency stays the three stage roles declared together
  (ADR-0018 clause 10a, amendment 2026-10-01; ADR-0056, amendment
  2026-12-08), so a node doing all three on one computer still takes large
  Messages; the LowLatency System Test runs with large
  traffic beside it and holds its budget.
- **Every surface, with a tooltip**: the Cluster TOML's schema and the
  language server, the C ABI, the CLI, PowerShell, Desktop, Mobile and the
  web view, the VS Code extension's designers, the operator views
  showing which endpoints take large Messages; the System Tests: a large
  Message through a switched Location, a start refused, a Dead Message.

Built 2026-12-03, its Rust (ADR-0018 and ADR-0031, amendments
2026-12-03). The switch is configure's (`port.rs`, `binding.rs`;
`configure::takes_large`, the one rule every reader asks): a Receive
Location takes large Messages where it and its Port both say so, a Location
switched at a Port that is not being the Application's problem; a Group
where every Port it holds does; a Work Process never. Off, a Location reads
no more than its ceiling and a byte and refuses in words before its sender
is told (`Ceiling::refused_by`). On, the ceiling is lifted: a large Message
is promoted without reading its content (`route::Gathering::promote_large`),
a path into it left unread and saying why, so a Subscription filtering on
it declines in those words; a step that still holds one whole, a message
identifier reading its envelope, refuses it in the ceiling's words; and a
node refuses to start a Location, Port, Group or Send Location that takes
large Messages where a Correlation it names keys on content, or a Send
Location under a switched Port whose transport gathers
(`startup::large`). Depth asks nothing more: the runtime holds it and no gate reads by it yet, and a
Location naming a Contract is refused at start whatever its switch. Every
Message of a switched Location or Port takes the node's large lane
(`budget::Lane`; `[tuning] large_threads` and `large_chunks_per_thread`).
A large Message matches only a destination that takes it
(`sending::large_only`), at arrival, a Work Process's publication and a
Replay. The C ABI's route graph says `large` for each node
(`xmip_cluster_views_v1`), the design keys offer and explain the switch to
the language server and the designer, and health evidence says a Location
"takes large Messages", shown by the command line as it is. The timing
program holds LowLatency within budget beside a HeavyPayload of 16 MiB loads.
Departed from the decision, for the owner: a switched Location is not
refused at start for routing that reads content — every switched Location
of a node whose routing reads content anywhere, the Reference Environment's
EDI routing among them, would be — and a large Message declines that
routing instead, a Dead Message where nothing else matches. Left: problems
266 to 269.

Its surfaces built 2026-12-03. Every key a designer offers or a file
writes carries its meaning as its tooltip, from the declaration its offer
reads (`operate::design::field::Field::meaning`; `Xmip.Surface`'s
`ArtifactField.Meaning` and `OfferedKey.Meaning`): the switch, offered
where a Receive Port, Receive Location or Send Port does not write it, and
the large lane's `large_threads` and `large_chunks_per_thread`, in the VS
Code designer and, until ADR-0064's amendment of 2026-12-16 removed it, the
Configure page of Operations. The
designer's route graph says *takes large Messages* on a node that takes
them, with a heavier edge, and on a destination where a Subscription's is
chosen, the switch's meaning its tooltip (`Routes::large_meaning`). The
web, the Desktop and the phone show a Location's evidence as the node
published it, as the CLI and `Get-XmipHealth` do; each is proved by a test.
Not built, each for the owner: no PowerShell cmdlet designs a Location or
a Port, so none takes the switch as a parameter; *Put together* in the
designers is decided and not built (ADR-0064, amendment 2026-12-04); no
surface but VS Code
draws an Application's routes; and the live topology says it in the
evidence's words alone, with no mark of its own a view can draw.

## 258. An SMB Send Location refuses Windows' forbidden characters only at the server

**At GA:** after GA. An SMB name with a character Windows forbids still fails
its send, in the server's words rather than Xmip's; nothing is lost or
misplaced.

Found 2026-12-02 resolving 172: `transport::file_name` holds a name to one
file of its place — not empty, `.` or `..`, and no `/`, `\` or `:` — and an
SMB Send Location carries the name as it is (`smb/src/lib.rs`,
`SmbTransport::send_from`), so a name with a character Windows forbids in a
file name, `*`, `?`, `"`, `<`, `>` or `|`, reaches the server once a
session is set up, and the server refuses it in its own status, not in
Xmip's words. The estate has no check of a Windows file name. Needed: an
SMB name held to what a share takes and refused in words before anything
is sent, written once where a second technology writing to a Windows file
system can call it.

## 259. The System Tests roll no Message to a Send Location that names what it writes beyond SFTP

**At GA:** after GA. Far ends for the object store and file share Send
Locations are System Tests coverage; the service's own test holds each
technology's naming.

Found 2026-12-02 resolving 172: the System Test package stands far ends for
Send Ports over SFTP alone (`test/core/system-test/src/far_end.rs`), and
its rounds of aws-s3, azure-blob, google-cloud-storage, smb, nfs and webdav
(`src/exchange.rs`, `Looped`) send bytes they hold, named by the round
itself, so no roll carries a Message through a node to one of those Send
Locations and holds the name it lands under. The root's service test
(`.src/test/service/linked.rs`) does, one file per technology, which is
what holds the naming today. Needed: far ends for those Send Ports in the
System Tests, each Message judged by the name it lands under beside its
bytes.

## 260. A run on another computer builds the operator library on this one first

**At GA:** after GA. Where a run on another computer builds is the estate's
test tooling, which no user meets.

Found 2026-12-02 verifying 172 on a Linux test computer: `Start-XmipTest -Suite
Xmip.Internal -ComputerName <name>`, from a clone that had built nothing,
ran `cargo build --lib` of `xmip-core-operate` here, the library the
PowerShell module loads (open problem 253), for 5 min 39 s at normal
priority, before it sent the difference to the test computer, which builds everything
again. A run on another computer should build nothing on this one: the
owner works on it meanwhile. Needed: a remote run that builds nothing
here — what it needs of the operator library taken without a build on
this computer, or built on the test computer — and a test that a remote
run starts no cargo here.

## 261. Two clones sending to one folder of a test computer overwrite each other without a word

**At GA:** after GA. Two clones sending to one test computer's folder is the
estate's rig's hazard, touching no user's cluster.

Found 2026-12-02 verifying 172 on a Linux test computer: two clones whose test-computer
files (`.local-work/test-computer/<name>.toml`) name one `folder` share the
copy there. Each keeps its own list of what it last sent (`sent.tsv`) and
sends the difference against it (`Send-XmipTestComputerEstate`), so the
second clone's send overwrites the first's copy, and the first clone's
next send is taken against a base that is no longer there: a run built a
mix of the two, and failed on code neither clone had changed (a module
naming files the copy did not hold). Nothing said a send had found
another clone's copy. Needed: a send noticing a copy last sent by another
clone — the copy naming the clone that sent it — and sending whole, or
refusing in words.

## 263. A module's .gitignore says why no lock is committed in words no longer true

**At GA:** after GA. A stale comment in each module's .gitignore misleads only
those building the estate, and the lock is kept out either way.

Found 2026-12-02 resolving problem 246: 288 repositories' `.gitignore`, a
copy GitHub wrote from the Rust template as each was made (284 of them
still byte for byte), keep `Cargo.lock` out because *dependencies track
`branch = "main"` under ADR-0005* and say it is *reversed at first
release*. Neither holds: estate crates depend on each other by path, and
the root commits the workspace's lock (ADR-0016, amendment 2026-12-02).
The template's copy now points to the root's `.gitignore`; nothing writes a
module's again, as `Sync-XmipEstate -Workflow` writes its workflow from
the template (`Write-XmipWorkflow`). Needed: the owner's word on a writer
that keeps each Rust module's `.gitignore` its template's, a commit in
each of 288 repositories when it first runs, or on leaving the copies as
they are.

## 264. A test computer runs on a changed lock without the crates it names

**At GA:** after GA. A test computer missing crates after a lock change is the
estate's rig's chore, never met by a user running Xmip.

Found 2026-12-02 landing the committed workspace lock (problem 246): the
send to a test computer carries `Cargo.lock`, and a build there fetches
only what its own platform builds, so `test/Offline.Test.ps1`'s `cargo
metadata --offline` failed on the Linux test computer until `cargo fetch` was run there by
hand, every platform's crates of the new versions missing. Each landing's
`cargo update` changes the lock again. Needed: a send whose lock changed
fetching on the test computer before the suite starts, as it builds the
runtime library there (`Install-XmipTestComputerLibrary`).

## 265. A file sent to a test computer keeps a time older than the build there

**At GA:** after GA. Stale outputs on a test computer mislead the estate's own
checks; a user installs a built Xmip and never meets a send's file times.

Found 2026-12-02 streaming the HTTP technologies' sends (problem 38): a
file edited here while a run on a test computer was building is sent with
its own modification time, earlier than the end of that build, so cargo
there takes the crate as unchanged and repeats the old build's verdict,
clippy warnings already fixed among them, until the file is touched again.
The same holds for files copied between clones. Found again 2026-12-03
building problem 256: a file touched on the test computer is given its old
time back by the next send, so only a touch where it is edited mends it;
the workspace's tests saw the change while each crate checked alone
(`cargo check -p`) kept an output from before it, and failed.
Needed: a send giving each file it changes
the test computer's time of arrival, so a build there never trusts an older
output.

## 266. The System Tests' rolling run carries no large Message

**At GA:** after GA. The runtime's own tests carry a large Message through a
switched Location, a refused start and a Dead Message; the rolling run adding
them is rig coverage.

Found 2026-12-03 building problem 256: what the switch does is proved by the
runtime's own tests — a large Message through a switched Location
(`tests/ledger/large.rs`, `bounded.rs`), a start refused
(`startup::large`), a Dead Message saying why (`large.rs`) — and
LowLatency beside large traffic by the System Tests' timing program, but
no scenario of the
Reference Environment's rolling run sends a Message over a node's ceiling
through a Location that takes large Messages, starts a node whose switched
Location keys on content, or reads back the Dead Message a large one
becomes. The rig's route model decides what a Message reaches from its
content, read whole, which a large Message never is. Needed: the three as
rolling-run flows, the route model told which destinations take large
Messages and reading a large Message's routing as the node does.

## 267. A Receive Location's transport does not say whether it takes a Message whole

**At GA:** required. A user who switches large Messages on at an HTTP, AS2 or
queue Receive Location still has each held whole in memory, HTTP's up to 64
MiB, unwarned at start.

Found 2026-12-03 building problem 256: a send says whether its transport
gathers a Message (`transport::Sending::gathered`), and a node refuses to
start a Send Location that does under a Port that takes large Messages; a
receive says nothing of the kind. A technology that takes a message or frame
whole by its protocol — a datagram, a queue's message, a request read before
it is handed over — at a Location that takes large Messages is found only by
the memory it holds. Needed: a receive-side declaration beside `gathered`,
and the start refusal reading it.

## 268. A message identifier does not say whether it reads a Message whole

**At GA:** after GA. A large EDI interchange at a switched Location is refused
in the ceiling's words as it arrives, nothing lost; refusing the configuration
at start can follow.

Found 2026-12-03 building problem 256: a message identifier that reads a
Message's envelope through its whole Stream, as an interchange's does, at a
Location that takes large Messages refuses each large Message in the
ceiling's words as it arrives, and is not refused as the node starts, since
no identifier says what it reads. Needed: an identifier's declaration of
whether it reads a Message whole, and the start refusal reading it, as a
route technology's `Source::holds_whole` is read for a Correlation's keys.

## 269. A Replay of a large Message declines in other words than its arrival

**At GA:** after GA. A replayed large Dead Message still declines and stays in
its queue; only the reason's words differ from its arrival's.

Found 2026-12-03 building problem 256: a large Message's promoted set says
why each path into its content was left unread, and a Subscription filtering
on one declines in those words; the Dead Message Queue keeps the promoted
values alone, so a Replay of it declines the same Subscription as "nothing
promoted", the reason lost. It is a Dead Message still. Needed: the
unread reasons kept with the Dead Message and read back by a Replay.

## 270. Xmip has no manual for the people who run it

**At GA:** required. BizTalk documents its administration and development on
Microsoft Learn and MuleSoft on its documentation site, while a moving user's
operators have no manual to learn Xmip from.

Found 2026-12-03, the owner asking what a large Message is: *Get that
noted, we have to make a manual at one point.* The estate explains itself
to those who build it (`terminology.md`, the architecture, the ADRs, each
module's README) and to a cmdlet's caller through its help, but no one
document tells an operator or an Application's designer what Xmip does and
how to use it. What a manual must cover, as found:

- What a large Message is and when to switch `allow_large_message`: a
  Message over the node's ceiling (`[tuning] whole_chunks`) is refused at
  the Receive Location unless the Location and its Receive Port both say
  they take large Messages; one taken streams a chunk at a time in the
  node's large lane (`large_threads`, `large_chunks_per_thread`), is routed
  on what it carries beside its content, and becomes a Dead Message saying
  why where no Send Port, Send Port Group or Work Process takes it
  (`terminology.md`; ADR-0018, amendment 2026-12-03).

Needed: the manual's form and audience settled with the owner, then a
manual; until then each term an operator meets is added to the list above.

## 271. A test computer without TypeScript's compiler passes the VS Code extension uncompiled

**At GA:** after GA. Whether a test computer compiles the VS Code extension is
the estate's landing check, unseen by a user installing the built extension.

Found 2026-12-03 verifying problem 256's surfaces: Xmip.Internal of
`module/core/operation/gui/vscode` on a Linux test computer said *SKIPPED: extension not
compiled: TypeScript's native compiler is absent* and passed the module, so
no run there had ever compiled the extension's shell or webview; a change to
either reached a landing checked by nothing. The compiler is an optional
developer tool (`prerequisite.toml`, `[archive.typescript]`), kept per
folder under `.local-work/tool`, and was fetched into the test computer's `w/st` and
`w/xmiptest` by hand that day. Needed: a run on a test computer fetching the
archive as it fetches the RocksDB library, and a module whose part cannot be
checked failing its run rather than passing it.

## 272. A quick landing checks the modules it changes and not those that use them

**At GA:** after GA. Which modules a quick landing checks is the estate's
landing tool, and the daily full landing still builds every dependent.

Found 2026-12-03 by the first full Xmip.Internal after e03837fe: 1269b455
made the HTTP technologies take a request's body as `endpoint::Body`, read
a piece at a time, and checked the modules it changed;
`archive/azure-blob`, whose tests put bytes through the Azure Blob
technology's client, was not among them and no longer compiled, landed so.
Fixed the same day (its tests store through `Client::put_new`, which takes
bytes). Needed: a quick landing's check naming, beside each changed module,
every module that depends on one, as `architecture.toml` lists them.

## 274. Where Xmip lives at GA, its issues as issues and its changes as pull requests

**At GA:** required. BizTalk users report defects to Microsoft support and Mule
users to MuleSoft's help center, while Xmip names no public place to report
defects and vulnerabilities and get fixes.

Discussed 2026-12-03, nothing agreed. The owner: *When Xmip goes GA,
Released, where should it be? Issues should be handled as Issues, PR as
PR's*; and *We do not have any Issues or PR's yet*. Recommended: GitHub,
under an organization of Xmip's own rather than a person's account, a pull
request landing only when the test computers (a Linux one, the Mac, a Windows
computer) pass it as self-hosted runners, private vulnerability reporting
and security advisories for the reporting the Cyber Resilience Act asks
(problem 453). Weighed: Codeberg (EU, its hosted CI limited),
GitLab, a self-hosted Forgejo. Open: the estate is some 300 nested
repositories, so one change is a pull request in each and its parents' pins,
unless `Publish-XmipChange` opens and merges the chain or the estate becomes
one repository; and one tracker for the product, on the root, with this file
moved into it.

Narrowed 2026-12-04: the organization is
[xmip-io](https://github.com/xmip-io), every Xmip repository moved there and
said once as `architecture.toml`'s `owner`, `xmip-local` staying private with
the owner (ADR-0016, amendment 2026-12-04; the owner: *Xmip has found its
new home*). Still open: the self-hosted runners, private vulnerability
reporting and advisories, the pull request chain, and the one tracker.

## 275. Stressed and Exhausted are said from no load, and nothing explains or requests capacity

**At GA:** required. BizTalk shows host throttling in performance counters and
Anypoint Monitoring alerts on load, while Xmip says Stressed or Exhausted from
no measured load; the capacity request Event can follow.

Found 2026-12-03, on the owner's requirement: *Xmip should actively
identify when it needs more nodes or resources and request them*, the
organization keeping control of what is added. No mood comes from load: a
node publishes counts, and Stressed and Exhausted only for configuration,
certificates and reach. Nothing publishes pressure, observe's advice is
shown nowhere, `xmip-core-diagnose` holds no code, and there is no capacity
Event. ADR-0076, proposed the same day, is the design, landing in its
order: pressure figures, moods from sustained pressure, whether capacity
helps, the capacity advice in diagnose, every surface, the capacity
request. Its first step landed the same day: a member that does not answer
is Done, not Exhausted (ADR-0041, amendment 2026-12-03). Needed: the
owner's word on ADR-0076, then its defaults and the advice's form on each
surface.

*Narrowed 2026-12-03.* ADR-0076 accepted (the owner: *For the rest do as
you recommend*), its clauses 1 and 2 built: every resource a node bounds
publishes its pressure at `<node>/pressure/<resource>` as ten figures of
observe, exported and kept in history, and Working, Stressed and
Exhausted are said from pressure sustained across `[tuning]
pressure_window` (a minute), Exhausted at `exhausted_share` (ninety
percent), on every surface. Left: clauses 3 to 6 — whether capacity
helps, the capacity advice in `xmip-core-diagnose` and its form on each
surface, shown to the owner first, and the capacity request's Event —
and whether a node reads its machine's memory left.

## 277. A Kafka Location speaks no consumer groups, compression or idempotent producer

**At GA:** required. A Mule user's Kafka connector joins a consumer group,
reads a compressed batch and produces idempotently, where Xmip's Kafka
Location does none of that; its SASL and TLS are problem 278's.

Found 2026-12-03 marking the register for GA, and checked in the code. The
Kafka transport speaks Metadata v1, Produce v3 acknowledged by every
in-sync replica and Fetch v4, on the one partition a Location names
(`kafka://broker/orders/0`), and says so: *Consumer groups, SASL, TLS,
compression and idempotent producers are the next layers*
(`transport/kafka/src/lib.rs`). What that leaves:

- **no consumer group**: no broker shares a topic's partitions among nodes
  or keeps a committed offset for them; where a reader resumes, kept through
  Xmip Storage, is problem 60's (what each transport does with what it
  refuses, and where it resumes);
- **no SASL and no TLS**: moved to problem 278 on 2026-12-03, which holds
  every transport's wire and what it presents, Kafka's and Redpanda's
  among them;
- **no compression**: a batch is read as uncompressed (`records.rs`,
  `decode_batches`), so one a producer compressed with gzip, Snappy, LZ4 or
  zstd is not read; what Xmip writes is uncompressed, which every broker
  takes;
- **no idempotent producer**: a produce retried after a lost answer can
  append twice.

| option | effect |
|---|---|
| **A. Each layer written, after problem 278's TLS and SASL** | each proved on a broker |
| **B. A Kafka client library behind the transport** | every layer at once; a third party |

B puts a third party in the message path and brings an asynchronous runtime
the estate does not bring in (problem 30's QUIC was written by hand for
that reason).

**Lean: A, decompression first**, since a batch a producer compressed is
not read without it; TLS and SASL come before all of it, as problem 278
orders them. Whether partitions are shared by Kafka's group protocol or by
Xmip's own claims, with problem 60's offsets in Xmip Storage, is the
owner's.

Found 2026-12-06 by the estate code review: a fetch also fails on what a
broker sends as it should. A Fetch asks for at most 1 MiB
(`kafka/src/client.rs`, lines 241 and 248), and a broker may cut the
last batch of its answer at that size, which a client is to leave for
its next fetch; Xmip reads the cut batch as one that breaks off and
fails the receive for good (`kafka/src/records.rs`, `decode_batches`,
line 127), so once more than 1 MiB waits past the Location's offset it
stops. And a batch's attributes are skipped unread (line 138): a
transaction's control batch is handed up as Messages, and an aborted
transaction's records with it. Needed besides: a cut last batch left for
the next fetch; a batch's attributes read, a control batch skipped and
an aborted transaction's records left out, as a consumer reading what
was committed does.

## 278. Which transports protect their wire and present who they are

**At GA:** required. A user moving to Xmip meets far ends that demand what
their protocol's own standard defines, in both directions: the wire
protected, by TLS or the protocol's own means, and proof of who Xmip is;
57 of Xmip's 86 transports lack some of it, where BizTalk's adapters and
MuleSoft's connectors speak TLS and their far end's authentication.

Found 2026-12-03 marking the register for GA, when the owner asked whether
every transport has some kind of security, and checked in the code
transport by transport. The owner, 2026-12-03: *Xmip can offer its
credentials or a safe configured credential, aka Party*; *Hybrid TLS for
one*; *We can offer more than BizTalk and MuleSoft. Do not cut this project
short*. Recorded first the same day for IBM MQ alone, whose TLS and user are
its row below now; Kafka's SASL and TLS moved here from problem 277.

**What every transport has already: the three gates.** Every Stream any
transport hands over passes the same three gates before it is a Message,
whatever its transport (ADR-0019 clause 2): who is claimed, whether the
claim holds, and whether that proven identity may use this Receive
Location. A Receive Location takes a closed set of mechanisms and Parties
(`accept.mechanism`, `accept.party`; clause 1) and refuses the rest at
authentication, audited with the claim (ADR-0013 clause 1); each transport
says what its arrival carries to the first gate (`transport::ArrivalIdentity`,
problem 33); and every send is authorized again as it leaves
(`runtime/src/departure.rs`, `depart_one`). In the assembled service a
network receive that mutual TLS did not prove is refused today, since no
authenticator verifies `ip` (problem 196). The gates decide who may; they
neither keep a wire private nor prove Xmip to the far end. The table is
about those two.

**How to read the table.**

- **receive**: the wire a Receive Location takes a Stream over. One that
  polls or subscribes connects as a client, as a Send Location does; one
  that listens terminates the wire.
- **send**: the wire a Send Location connects over.
- `Xmip TLS`: `xmip-core-library-tls`, where the address's scheme or
  `tls = true` asks, the far end's certificate checked; its key exchange
  offers the hybrid X25519MLKEM768 first, then X25519, P-256 and P-384
  (`tls/src/lib.rs`, `KEY_EXCHANGE`). `Xmip mTLS`: the same, terminated with
  the node's `receive` certificate, a client's verified against the anchors
  the node was given before a byte of content is read
  (`transport/.src/guard.rs`). `Xmip SSH`: `xmip-core-library-ssh`.
  `LoRaWAN AES`: the frame's own encryption and integrity code, AES-128
  under the device's session keys. `unpaired`: a radio link no pairing
  encrypts. `clear`: nothing protects it. `host`: a local
  object, a line or a bus, protected by the host: its file permissions and
  accounts, or the line or bus it is wired to; *none in its standard* in
  the last column where its standard defines no protection. `—`: the
  transport does not take that side.
- **presents**: what a Location presents to the far end, on a send and on
  a receive that polls: the identity clause 3 of ADR-0019 resolves, the
  Location's own `secret` or the Party its `party` names, read as it
  connects (`transport/.src/secured.rs`), beside the user its address or
  settings name, said by that mechanism's own module (amendment 2026-12-04).
- **not spoken yet**: what the protocol's standard defines for protecting
  the wire or proving who Xmip is, and the transport does not speak. A
  number in parentheses is a problem here.

Each row is read from the transport's own account
(`transport/<name>/src/lib.rs`), its `Cargo.toml`, and the feature the
root's `Cargo.toml` links it into the service with (`transport-<name>`);
rows that needed more name their files below the table. `aws` and `azure`
are not transports: they hold the vendors' signing their technologies
share.

**No transport speaks another TLS.** None depends on `native-tls`,
OpenSSL, a vendor's SDK or the platform's TLS, and none builds a `rustls`
configuration of its own: every TLS in the table is `xmip-core-library-tls`,
so each brings the hybrid key exchange with it (each transport's
`Cargo.toml`; `rustls::` appears in no transport's source). SSH is Xmip's
own too, and classical (below).

| transport | receive | send | presents | not spoken yet |
|---|---|---|---|---|
| activemq | clear | clear | a user's password | STOMP over TLS |
| amqp | clear | clear | a user's password | TLS |
| as2 | clear | Xmip TLS | nothing | TLS on receive (68); S/MIME (52) |
| as4 | clear | Xmip TLS | nothing | TLS on receive (68); WS-Security |
| aws-kinesis | Xmip TLS | Xmip TLS | secret access key | — |
| aws-s3 | Xmip TLS | Xmip TLS | secret access key | — |
| aws-sns | clear | Xmip TLS | secret access key | TLS on its delivery endpoint |
| aws-sqs | Xmip TLS | Xmip TLS | secret access key | — |
| azure-blob | Xmip TLS | Xmip TLS | account key | — |
| azure-event-grid | clear | Xmip TLS | topic key | an HTTPS webhook, as Event Grid requires |
| azure-event-hubs | — | Xmip TLS | policy key, `key_name` | Microsoft Entra ID tokens |
| azure-service-bus | Xmip TLS | Xmip TLS | policy key, `key_name` | Microsoft Entra ID tokens |
| bacnet | clear | clear | nothing | BACnet Secure Connect |
| bluetooth | unpaired | unpaired | nothing | pairing and link encryption |
| can-bus | host | host | nothing | none in its standard |
| canopen | host | host | nothing | none in its standard |
| coap | clear | clear | nothing | DTLS (RFC 7252 section 9) |
| cotp | clear | clear | nothing | none in its standard |
| db2 | Xmip TLS | Xmip TLS | a user's password, a certificate | — |
| dds | clear | clear | nothing | DDS Security |
| dhcp | clear | clear | nothing | RFC 3118's authentication |
| dicom | clear | clear | AE titles, no secret | TLS (PS3.15 Annex B); User Identity Negotiation (PS3.7 Annex D.3.3.7) |
| dnp3 | clear | clear | nothing | Secure Authentication (IEEE 1815-2012) |
| dns | clear | clear | nothing | TSIG (RFC 8945) |
| ethercat | host | host | nothing | none in its standard |
| ethernet | host | host | nothing | none in its standard |
| ethernet-ip | clear | clear | nothing | CIP Security |
| file | host | host | nothing | none in its standard |
| ftp | Xmip TLS | Xmip TLS | a user's password, a certificate | — |
| google-cloud-storage | Xmip TLS | Xmip TLS | bearer token | — |
| google-pub-sub | Xmip TLS | Xmip TLS | bearer token | — |
| hart | host | host | nothing | none in its standard |
| http | clear | Xmip TLS | a user's password, Basic | TLS on receive (68) |
| ibm-mq | Xmip TLS | Xmip TLS | a certificate, the channel name as SNI; a user's password (MQCSP) | SSLPEER; AMS (52); channel exits |
| iec-60870-5-104 | clear | clear | nothing | IEC 62351 |
| iec-61850 | clear | clear | nothing | IEC 62351 |
| imap | clear | clear | a user's password | TLS, implicit or STARTTLS; SASL logins (`AUTHENTICATE`) |
| io-link | host | host | nothing | none in its standard |
| iso-tp | host | host | nothing | none in its standard |
| j1939 | host | host | nothing | none in J1939-21 |
| kafka | Xmip TLS | Xmip TLS | a certificate; SASL PLAIN, SCRAM-SHA-256 and SCRAM-SHA-512 | SASL GSSAPI (Kerberos); OAUTHBEARER and AWS_MSK_IAM, waiting for the owner |
| knx | clear | clear | nothing | KNX IP Secure; KNX Data Secure |
| lorawan | LoRaWAN AES | LoRaWAN AES | session keys | joining over the air |
| m-bus | host | host | nothing | EN 13757-7's security modes |
| mariadb | Xmip TLS | Xmip TLS | a user's password, a certificate | its other login plugins, `ed25519` and `parsec` |
| mdns | clear | clear | nothing | none in its standard |
| mllp | clear | clear | nothing | none in its standard |
| modbus | clear | clear | nothing | Modbus/TCP Security |
| mqtt | clear | clear | a user's password | TLS |
| msmq | clear | Xmip TLS | nothing | TLS on receive (68) |
| mssql | clear | clear | nothing: a password login is refused until its TLS is built | TLS, refused where required; Windows login |
| mysql | Xmip TLS | Xmip TLS | a user's password (caching_sha2 or native), a certificate | its other login plugins |
| named-pipe | host | host | nothing | none in its standard |
| nats | clear | clear | nothing | TLS; a token, a user's password or an NKey |
| nats-jetstream | clear | clear | nothing | TLS; a token, a user's password or an NKey |
| nfs | clear | clear | `AUTH_UNIX` ids, no secret | RPCSEC_GSS |
| obd-ii | host | host | nothing | none in its standard |
| opc-ua | clear | clear | anonymous | Sign, SignAndEncrypt; a user's token |
| oracle | clear | clear | a user's password | Oracle Net itself; TCPS |
| peppol | clear | Xmip TLS | nothing | TLS on receive (68); WS-Security |
| pop3 | clear | — | a user's password | TLS, implicit or STLS; SASL logins (`AUTH`, RFC 5034) |
| postgresql | clear | clear | nothing: a password login is refused until its TLS is built | TLS; SCRAM-SHA-256 |
| profinet | host | host | nothing | PROFINET's Security Classes |
| rabbitmq | clear | clear | a user's password | TLS |
| redis-streams | clear | clear | nothing | TLS; AUTH |
| redpanda | Xmip TLS | Xmip TLS | a certificate; SASL PLAIN, SCRAM-SHA-256 and SCRAM-SHA-512 | SASL GSSAPI (Kerberos); OAUTHBEARER, waiting for the owner |
| s7comm | clear | clear | nothing | none in its standard |
| secs-gem | clear | clear | nothing | none in its standard |
| serial | host | host | nothing | none in its standard |
| sftp | Xmip SSH | Xmip SSH | a user's password; a key, Ed25519, ECDSA P-256 or RSA | hybrid key exchange; a second cipher; host keys other than Ed25519; the unsigned key query (291) |
| smb | clear | clear | NTLMv2 of a user's password, its MIC where the server says its time | signing; SMB 3 encryption; Kerberos; the target name and channel binding (292) |
| smtp | clear | clear | nothing | STARTTLS; AUTH |
| snmp | clear | clear | a community its address names, no secret | USM authentication and privacy |
| sqlite | host | host | nothing | none in its standard |
| ssdp | clear | clear | nothing | none in its standard |
| syslog | clear | clear | nothing | TLS (RFC 5425) |
| tcp | Xmip mTLS | clear | nothing | TLS on send |
| thread | clear | clear | nothing | 802.15.4 frame security |
| udp | clear | clear | nothing | none in its standard |
| uds | host | host | nothing | SecurityAccess; Authentication |
| unix-socket | host | host | nothing | none in its standard |
| webdav | Xmip TLS | Xmip TLS | nothing | HTTP authentication |
| websocket | clear | clear | nothing | `wss://`, TLS |
| wireless-hart | clear | clear | nothing | its network and session keys |
| wireless-m-bus | clear | clear | nothing | EN 13757-7's security modes |
| zigbee | clear | clear | nothing | network security |

Read from more than the transport's own account:

- **activemq, mqtt, nats, nats-jetstream**: none links
  `xmip-core-library-tls` (each `Cargo.toml`), so none speaks TLS; their
  accounts said otherwise until 2026-12-05.
- **aws-sns, azure-event-grid**: a Receive Location binds in the clear
  (`socket::bind_tcp`, each crate's `bind`); Event Grid delivers only to an
  HTTPS webhook (Microsoft, *Webhook event handlers*,
  learn.microsoft.com/azure/event-grid/handler-webhooks), so no
  subscription of Azure's reaches one.
- **http, as2, as4, peppol, msmq**: refuse a secure scheme as they bind
  (`http/src/server.rs`, `listen`; problem 68).
- **as2, as4, peppol**: the one `Signer` is `Unsigned`
  (`as2/src/signer.rs`, `as4/src/signer.rs`; Peppol's wraps AS4's), and
  nothing in the runtime hands another; CMS has no engine (problem 52).
- **bluetooth**: its L2CAP sockets ask for no security level
  (`bluetooth/src/socket.rs`), so a channel opens at L2CAP's low security,
  unpaired and unencrypted, as `controller/hci.rs` says of its virtual
  controllers.
- **mssql**: its pre-login says `ENCRYPT_NOT_SUP`, and it refuses a server
  that requires encryption (`mssql/src/prelogin.rs`, `client.rs`). The
  protocol obscures a login's password and does not encrypt it, so the client
  refuses a password login until verified TLS is built (`client.rs`):
  password login does not work today.
- **nats, nats-jetstream**: `CONNECT` names no user, token or key
  (`nats/src/client.rs`).
- **nfs**: `AUTH_UNIX` is the one flavor (`nfs/src/rpc.rs`): a user and a
  group id a Location sets, no secret.
- **postgresql**: trust alone. A server asking for a cleartext password is
  refused until verified TLS is built (`src/client.rs` of
  `module/core/library/postgresql`), so password login does not work today;
  one asking for MD5 or SCRAM is told they are not spoken.
- **sftp**: its key exchange is `curve25519-sha256` alone
  (`ssh/src/kex.rs`), where OpenSSH has used the hybrid
  `mlkem768x25519-sha256` by default since 10.0 (openssh.org,
  `txt/release-10.0`); `aes256-ctr` is its one cipher.
- **snmp**: v3 at noAuthNoPriv alone (`snmp/src/v3.rs`); a v2c community
  is what a send target's query names, `?community=`, else none: neither a
  setting nor a secret (`snmp/src/settings.rs`, `target.rs`).
- **tcp**: a Send Location takes no `tls` (`tcp/src/lib.rs`,
  `tls_is_a_receive_setting_off_unless_said`).
- **websocket**: refuses `wss://` both ways, *this transport speaking no
  TLS* (`websocket/src/lib.rs`, `SCHEMES`).
- **wireless-hart**: carries the DLPDU's and the session's MICs and leaves
  them zero, holding no key (`wireless-hart/src/dlpdu.rs`, `npdu.rs`).
- **wireless-m-bus**: sends a telegram unencrypted and sets no key on its
  stick (`wireless-m-bus/src/hci.rs`, `SEND`).
- **thread, zigbee**: neither crate holds a key or writes a security
  header (their `src`, `transport/.src/ieee802154.rs`).

Counted from the table, 2026-12-05: 18 protect their receive, 16 of them by
Xmip's TLS; 25 their send, 23 by Xmip's TLS; 30 present a secret; 21 have
none in their standard; 57 lack some of what their standard defines; the 8
others lack none of it. What it came to on 2026-12-03, before the narrowing
below:

- **ADR-0019 clause 3 is resolved and applied by nothing.** A Send
  Location presents the first identity found on the Location, its Send
  Port, its Send Port Group, then the Sending Process, Xmip's own, and a
  Party holds its identities per direction and mechanism, a `send` one
  naming the secret Xmip presents (clause 4; `configure/src/party.rs`).
  The runtime builds every Send Location with an empty chain
  (`runtime/src/startup.rs`, `SendChain::default()`), and where a test's
  chain resolves a Party, the departure records the identity and says *the
  transport's `send` takes no identity, so a Location presents what its own
  settings give it* (`runtime/src/departure.rs`, `Departed::Sent`). So the
  27 that present read their own Location's `secret` alone
  (`runtime/src/startup.rs`, `open`), and a Party's `send` identity reaches
  none: a gap against clause 3 in every one. So is every transport that
  presents nothing where its protocol has a way: nats, nats-jetstream,
  kafka, redpanda, redis-streams, ibm-mq, smtp, webdav, opc-ua (anonymous),
  snmp (a community in its address) and dns (no TSIG). No transport presents
  a certificate (problem 33): no TLS client offers one, and AS2's and AS4's
  signatures are not built.
- **Clients in the clear where their protocol has TLS**: activemq, amqp,
  rabbitmq, mqtt, nats, nats-jetstream, kafka, redpanda, redis-streams,
  ibm-mq, imap, pop3, smtp, mssql, postgresql, oracle, websocket, syslog,
  tcp's send, and db2 as the service links it. The TLS client they need
  is there, `tls::ClientSettings`, and ftp takes it already, as db2,
  mariadb and mysql do, `transport::sql::client_tls` reading their `tls`
  and `tls_name`. A server that demands TLS refuses them, and one that does not
  reads a password off the wire: activemq's, amqp's, rabbitmq's, mqtt's,
  imap's and pop3's go in the clear. postgresql and mssql refuse a password
  login instead, until they take that client.
- **Receives that listen, in the clear but tcp's.** The node hands its
  guard to every transport it builds, and tcp alone keeps it
  (`Configured::guarded_by`, `transport/.src/configured.rs`;
  `tcp/src/lib.rs`). Every other receive that listens on TCP is in the
  clear: http, as2, as4, peppol and msmq (problem 68's), aws-sns,
  azure-event-grid, websocket, smtp, mllp, syslog, dicom, modbus, dnp3,
  iec-60870-5-104, secs-gem and cotp. Each needs the guard tcp has, and
  problem 196 is what a plain receive meets at the gates.
- **Each protocol's own, its standard's.** TLS under a protocol's own
  profile comes with the two above: BACnet Secure Connect, CIP Security,
  Modbus/TCP Security, DICOM's, syslog's, and IEC 62351 for IEC 104 and
  IEC 61850. The rest are each their protocol's own: DNP3's Secure
  Authentication, OPC UA's signed and encrypted channel and user tokens,
  CoAP's DTLS, SNMP's USM, DNS's TSIG, DDS Security, KNX IP Secure and
  Data Secure, PROFINET's Security Classes, UDS's SecurityAccess and
  Authentication, DHCP's RFC 3118; SASL for Kafka and Redpanda, SCRAM for
  PostgreSQL, Windows login for SQL Server, Redis's AUTH, NATS's tokens,
  RPCSEC_GSS for NFS, and SMB's signing, SMB 3's encryption and Kerberos
  (problem 33). A far end that demands one refuses Xmip until it is spoken.
- **Radios and meters keep their keys.** Zigbee's network security,
  Thread's 802.15.4 frame security, WirelessHART's network and session
  keys, Bluetooth's pairing and link encryption, and EN 13757-7's
  security modes for wired and wireless M-Bus are none of them spoken.
  LoRaWAN's frames are: AES-128 under session keys its Location's secret
  holds (`lorawan/src/configured.rs`), and joining over the air is not.
- **SSH is Xmip's own, and classical**: sftp's key exchange offers no
  hybrid, where Xmip's TLS offers one first, and `aes256-ctr` is its one
  cipher.
- **Another TLS stack: none.** Nothing to replace for the hybrid key
  exchange to reach a transport; it comes with each TLS above as it is
  built.
- **Beyond the wire**: AS2's S/MIME and AS4's and Peppol's WS-Security are
  the message's own (problems 52 and 279).

| option | effect |
|---|---|
| **A. One client and one server guard for every transport, placed once** | Xmip's TLS everywhere |
| **B. Each transport as it is next touched** | the guard written again per transport |
| **C. A TLS proxy beside the node** | a third party in the path, its key exchange not Xmip's |

A: the capability reads a Location's `tls` and `tls_name` once, as
`transport::sql::client_tls` does for the databases, and hands the client
guard to every technology that connects and the node's server guard to
every one that listens on TCP; each protocol keeps only how it starts TLS:
from the first byte, `STARTTLS`, `AUTH TLS`, PostgreSQL's SSLRequest or
TDS's pre-login. The identity clause 3 resolves is handed to the transport
in place of its Location's own `secret`, the Location first in the chain
as the clause has it. C leaves the gates no peer certificate to verify.

**Lean: A**, in this order: db2 linked with its TLS (one line in the root's
`Cargo.toml`); clause 3 applied, so a Party's `send` identity is what a
Location presents; the client guard for the brokers, mail and databases;
the server guard for every receive that listens on TCP, problem 68 its
HTTP part; SASL, SCRAM, Windows login, SMB's signing and IBM MQ's user;
the hybrid SSH key exchange; then each industrial and radio protocol's
own, in the order its users ask. Which first among the last is the
owner's.

Narrowed 2026-12-04 (the owner, 2026-12-03: *So mediate*; 2026-12-04:
*Each authentication should be in its module aka repo*; *outwards we
just have to present an identity. It is no joke*). db2 is linked with its
TLS. Clause 3 is applied: a Send Location presents the identity the chain
resolves, its own `secret` or its Party's. Kafka and Redpanda speak Xmip's
TLS, mutual TLS, SASL PLAIN and SCRAM-SHA-256 and -512 in both directions;
IBM MQ speaks Xmip's TLS with the channel name as SNI and the named
CipherSpec held, mutual TLS and MQCSP. FTPS, MySQL, MariaDB and db2 present
a certificate. Every sign-in mechanism is said by its own module under
`authenticate/` through one `Presenter` trait and proved inward by the same
module: SCRAM and PLAIN left `net::sasl`; AWS Signature Version 4, Azure
Shared Key and Shared Access Signature, and MySQL's native and
caching_sha2 passwords left their transports for modules of their own.
SFTP presents a key through `authenticate/ssh-key`'s presenter, an
`ssh-ed25519`, `ecdsa-sha2-nistp256` or `ssh-rsa` key, where until this day
it signed with an Ed25519 key itself; SMB presents its logon through
`authenticate/ntlm`'s, with the MIC and the key exchange MS-NLMP asks for
where the server says its time, where until this day it computed the
`NTLMv2` response itself; `ntlm` presents a `password` identity, as the
MySQL login plugins do, so a Party logs on over SMB by its `password`
identity as before (ADR-0019, amendment 2026-12-04).
Still not spoken: Kafka's SASL OAUTHBEARER and AWS_MSK_IAM, waiting for the
owner; IBM MQ's SSLPEER, AMS (problem 52) and channel exits; HTTP's client
certificate on send; SSH's unsigned key query (problem 291); NTLM's
workstation, target name and channel binding (problem 292). PostgreSQL's MD5 and
SCRAM logins are not built, and Oracle has no real O5LOGON: a real listener
refuses it.

Found 2026-12-06 by the estate code review: the archives that reach a
database server are in the clear too, beyond this table's transports.
The MariaDB archive connects with no TLS (`archive/mariadb/src/lib.rs`,
line 82, `guard: None`), nor do the PostgreSQL and SQL Server archives
(`archive/postgresql/src/lib.rs`, `archive/mssql/src/lib.rs`); so what a node
archives, Messages whole, crosses the network as it is. What an archive
presents is problem 286's; its wire needs the client guard option A places
once.

Corrected 2026-12-25: PostgreSQL's and SQL Server's clients, the transports'
and the archives' alike, refuse a password login until verified TLS is built,
so none sends a password in the clear and password login does not work today.
Building that TLS, PostgreSQL's `SSLRequest` and SQL Server's pre-login
encryption, is this problem's, the archives included.

## 279. EDI is validated, and neither acknowledged nor agreed per Party

**At GA:** required. A BizTalk user's agreements send 997, 999, TA1 and CONTRL
acknowledgements, number interchanges and keep each Party's envelope and
validation settings, where Xmip validates an interchange and does none of
the rest.

Found 2026-12-03 marking the register for GA: named in phase D since
2026-09-23 (`market-position.md` section 8, item 5) and recorded nowhere
until now. Checked in the code. What exists: the X12 and EDIFACT contracts
read an interchange as sound, its control numbers and counts matching from
envelope to set, and hold a set to its identifier and version where a
Location names them (`contract/edi-x12/src/lib.rs`, `contract/edi-edifact`);
both convert (problem 174, resolved). AS2 answers each message it receives
with a synchronous MDN, and refuses a send whose MDN is missing, says
anything but processed, or names another MIC (`transport/as2/src/lib.rs`).
A Party is an identifier and the identities it is recognized by and
presents (`[[parties]]`, `configure/src/party.rs`); `xmip-core-party` is
declared and scaffolded (`architecture.toml`). Not built:

- **acknowledgements**: 997 and 999 for X12's functional groups, TA1 for an
  interchange, CONTRL for EDIFACT, each made on receive and awaited on
  send, an overdue one said;
- **control numbers**: an outgoing interchange, group and set numbered per
  Party and kept in Xmip Storage, and an incoming one received twice found;
- **batching**: sets gathered per Party into one interchange on a schedule
  or a count; a Batch in a Work Process holds Messages together, not X12's
  envelopes;
- **agreements**: per pair of Parties, the envelope's identifiers and
  qualifiers, its separators and version, which acknowledgements, what is
  validated, and for AS2 signing, encryption, compression and whether an MDN
  is asked for synchronously, asynchronously or not at all; an asynchronous
  MDN is not built;
- **the interchange's sender as an identity**: X12's ISA06 and ISA08 and
  EDIFACT's UNB sender and recipient, read as a Party's identity on the
  Message layer; `contract/edi-x12` reads ISA06 and declares no mechanism.
  The `edi-x12-interchange` mechanism foundation/core declared was used by
  tests alone and left the core on 2026-12-04 (ADR-0068: the core holds
  types only); it returns declared by the module that reads it;
- **the MDN and the acknowledgement tied to their Message**: each kept with
  the sent Message's Journey as its proof of delivery, as BizTalk's EDI and
  AS2 status reports show them.

| option | effect |
|---|---|
| **A. Agreements in `xmip-core-party`, read by the EDI contracts and AS2; acknowledgements made by the contracts as Messages routed to the sending Party** | one home for what two Parties agreed, as BizTalk's Party agreements keep it |
| **B. Acknowledgements and numbering as Work Process units the user designs** | no new configuration; every estate builds the same EDI plumbing again, which is what a buyer pays not to do |
| **C. The settings per Location rather than per Party** | small; a Party's settings repeated on every Location it uses |

**Lean: A.** Whether an agreement is configuration in the Cluster TOML or
data in the Administration Database is the owner's.

## 280. No release is signed as a whole or carries an SBOM

**At GA:** required. A buyer's security review asks for a software bill of
materials and a release it can verify, and the Cyber Resilience Act asks
for an SBOM (problem 453), where no Xmip release carries one or a signature.

Found 2026-12-03 marking the register for GA: named in phase D since
2026-09-23 (`market-position.md` section 8, item 12) and recorded nowhere
until now. Checked in the estate. What exists: an `.rpm` and a Windows
archive built, the MSI and the macOS package written and not built, and no
package or program signed (problem 42, the setup packages); `SECURITY.md`
takes reports privately and supports `main` alone until the first Linear
release, and where reports go at GA is problem 274's (where Xmip lives at
GA). Not found: an SBOM in any form, CycloneDX or SPDX; a checksum or a
signature over a release's files; and a step in a landing or the root
workflow (`.github/workflows/rust.yml`) checking the crates against the
RustSec advisory database. What the Cyber Resilience Act asks of the SBOM
and of the rest is problem 453's.

Needed: an SBOM of every crate, .NET package and native library a release
ships, made by the landing that builds it; the release's files checksummed
and signed, the signature checked offline; the dependencies checked against
published advisories at every landing, a known vulnerability failing it or
recorded with its reason.

| option | effect |
|---|---|
| **A. The landing makes the SBOM and signs a checksum file of the release with a key the owner keeps** | checked offline, as an estate behind an air gap needs; the key is one more to keep |
| **B. A signing service with a public transparency log** | nothing to keep; checking it needs the network, which an air-gapped estate lacks |

**Lean: A.** Whose duties the Act lays on Xmip, a manufacturer's or an
open-source software steward's, is problem 453's first question.

## 281. A stored record that fails its tag is refused and audited nowhere

**At GA:** required. An operator whose store was altered at rest must see it
in the audit, as a security review and NIS2's incident handling expect; today
the read fails and nothing records why.

Found 2026-12-03 marking the register for GA, when problem 29 (storage,
encryption at rest and a home for keys) was resolved: its step 2 says a
record that fails its tag is audited as a failure. `persist`'s
`EncryptedStore::get` (`.src/encrypted_store.rs`) returns
`PersistError::Refused` for it and its documentation says *the caller audits
it as a failure with that scope and reason (ADR-0062)*; Xmip Storage's
client passes the refusal on (`.src/storage/client/expected.rs`). No caller
in the runtime or the audit capability matches `PersistError::Refused` to
audit it.

| option | effect |
|---|---|
| **A. `persist` audits the refusal where it detects it, through the audit trait handed in** | one place, every caller covered; `persist` takes an audit dependency it has no other use for |
| **B. Each caller audits the refusal it receives** | no new dependency; every caller must remember, which is how it was missed |

**Lean: A**, the rule placed once in the lowest layer that owns it.

## 282. `Start-XmipTest` tests the estate of the folder it is started in

**At GA:** after GA. The estate's own tooling, not what a user of Xmip
meets; it cost a run's result on 2026-12-03 and will again.

Found 2026-12-03: a worker imported the PowerShell module from its clone
(`Import-Module <clone>\Xmip\Xmip.psd1`) and started `Start-XmipTest -Suite
Xmip.Internal -ComputerName <name>` from another folder. The estate it sent
and tested was the one the current folder lay in, the owner's tree, not the
clone the module came from; the run took over that tree's copy on the test computer,
and the log of the full `Xmip.Internal` run started there at 21:51 was gone
afterwards, its result lost. Importing the module with
`XMIP_AUDIT_DIRECTORY` set also builds `Xmip.PowerShell` with dotnet on the
computer it is imported on, which a machine kept free of builds cannot have.
And on 2026-12-04, without that variable, workers starting runs from their
clones built on the owner's computer, one for about four minutes: every TOML
the module reads, a test computer's file first, goes through the operator
module (`Read-XmipConfiguration`, `Import-XmipOperatorModule`) of the estate
the current folder lies in, and that module is built with dotnet, after the
runtime library with cargo (`Build-XmipRuntimeLibrary`), wherever its inputs
changed since its last build, as a clone's do with every edit.

| option | effect |
|---|---|
| **A. The estate is the one the imported module belongs to; a current folder in another estate is refused in words** | one rule, no silent switch of estate |
| **B. The estate is the current folder's, and a module from another estate is refused in words** | the same safety; a worker must change folder first |

**Lean: A.** Also: a start must never remove an earlier run's log, and the
audit's build of the module and an import's build of the runtime library
run where builds are allowed, or not at all.

## 283. Xmip's TLS offers one of the three hybrid groups, and nothing signs post-quantum

**At GA:** after GA. Every TLS path already offers the hybrid X25519MLKEM768
first; what is missing protects against a later threat or serves a FIPS
estate, and waits until after the demo of 2026-12-18.

Found 2026-12-03 (the owner: *Hybrid TLS for one*). RFC 10024 (Proposed
Standard, August 2026) defines three hybrid key agreements for TLS 1.3:
X25519MLKEM768, SecP256r1MLKEM768 and SecP384r1MLKEM1024. Xmip's TLS offers
the first, then X25519, P-256 and P-384 (`library/tls/src/lib.rs`,
`KEY_EXCHANGE`); in FIPS mode it offers P-256 alone
(`library/tls/src/configuration.rs`). rustls 0.23 with aws-lc-rs provides
`SECP256R1MLKEM768`, not SecP384r1MLKEM1024. Both halves of
SecP256r1MLKEM768 are FIPS-approved (ML-KEM is FIPS 203), so a FIPS estate
could agree a hybrid where aws-lc-rs's FIPS module allows ML-KEM; whether
it does is to be checked against its validation. No certificate Xmip makes
or checks is signed post-quantum (ML-DSA, FIPS 204), and no browser or
public authority accepts one yet. Built for round 6 and taken out again
the same night, so it lands with the owner's agreement and this record.

| option | effect |
|---|---|
| **A. Offer SecP256r1MLKEM768 after X25519MLKEM768, and first in FIPS mode where the module allows; ask rustls for SecP384r1MLKEM1024** | the two groups rustls has, both offered; the third when upstream has it |
| **B. Keep X25519MLKEM768 alone until a peer needs another** | nothing to carry; a FIPS estate stays classical |

**Lean: A**, after the demo. ML-DSA certificates wait for the authorities.

## 284. A test computer's copy keeps the sender's modification times, so cargo builds stale

**At GA:** after GA. The estate's own tooling, not what a user of Xmip
meets; it cost a Mac run on 2026-12-03 and will again.

Found 2026-12-03 on XMIP-MAC01: a roll's build compiled
`xmip-core-transport-unix-socket` against the transport crate as it was
before the send (*expected `&TcpStream`, found `&UnixStream`*), though the
new `socket.rs` lay in the copy. `Receive-XmipTestComputerEstate` unpacks
what changed with `tar -xf`, and `Copy-XmipTestComputerTree` copies the
mirror with `rsync -a`; both keep each file's modification time from the
Windows computer it was edited on, here 22:49. A build begun at 22:23 on
the tree as sent before had compiled the transport crate after 22:49, so
cargo, which takes a crate as fresh where no source it read is newer than
its last build, kept it; a file new to the crate (`socket/connection.rs`)
is not among those it checks. Any change made while a test computer builds
the previous send reaches it older than that build. Touching the three
files built it right.

| option | effect |
|---|---|
| **A. The mirror takes the time a file arrives (`tar -xmf`), and the copy keeps the mirror's** | a changed file is newer than every build before its send; nothing unchanged rebuilds |
| **B. The copy compares content (`rsync --checksum`, no `--times`)** | the same, reading every file at every copy |

**Lean: A.**

## 286. An archive presents no identity a node hands it

**At GA:** required. A BizTalk user's tracking database and a Mule user's
object store ask a secret at sign-in; an archive that cannot present one
archives only where nothing is asked.

Found 2026-12-04 moving every sign-in mechanism into its own module. A node
hands its transports the presenters it links
(`.src/service/built/authenticate.rs`) and its archives none.
`archive/mariadb` logs in with no secret and refuses a configured password
in words, since no login plugin's presenter reaches it (`src/lib.rs`,
`NoSecret`). The S3 and Azure Blob archives sign with the `presenting` their
builder hands them, which the System Test's cabinets do
(`test/core/system-test/src/remote.rs`). Needed: the node hands each archive
the presenters it links and the identity clause 3 of ADR-0019 resolves for
it, as it does a Send Location.

## 288. Xmip cannot act for the sender toward a Kerberos service

**At GA:** after GA. BizTalk carries a Windows sender to its send side by an
Enterprise Single Sign-On ticket mapped to stored secrets, not by Kerberos
delegation; a moving user meets this only where a far end must see the
original user.

The owner, 2026-12-04, asked whether an identity can be carried through
Xmip: *Impersonation via kerberos UPN and SPN is something to look at.*
Today the sender's identity is carried as a record: the message's context
holds the transport and the message identity, each with its evidence and
Party, for the whole Journey (ADR-0019 clause 6), and outward a Send
Location presents its own configured identity (clause 3); the sender's
secret or ticket is never passed on. Inward Kerberos verifies an AP-REQ
with the node's keytab (`authenticate/kerberos`); nothing asks a KDC for a
ticket.

Kerberos defines acting for a user in Microsoft's Service for User
extensions (MS-SFU), which MIT Kerberos and Heimdal also speak: S4U2Self,
where a service asks a ticket to itself for a user named by UPN, without the
user's secret (protocol transition), and S4U2Proxy, where it uses that
ticket to ask one for a target SPN the directory allows (constrained
delegation, or resource-based on the target). To look at:

- the outward side of `authenticate/kerberos`: a TGS exchange of Xmip's own
  with the S4U extensions, presenting through the one `Presenter` trait;
- which identity is the user: the Journey's message identity, its transport
  identity, or a Party's mapping of either (clause 7);
- what may ask it: protocol transition lets a node mint tickets for any user
  to the SPNs it is allowed, so a Send Location asks it only where its
  Party is authorized to, each ticket audited;
- ADR-0022 clause 2: constrained and unconstrained delegation are distinct
  identity contexts and run in distinct Host Services.

## 291. The SFTP far end answers a key query with a refusal

**At GA:** after GA. The far end is the loopback's and the System Tests',
never a Location's (`sftp/src/server.rs`); a user moving to Xmip meets it
only signing in to the System Tests' drop box by key from OpenSSH's client.

Found 2026-12-04 moving SSH keys into `authenticate/ssh-key`. RFC 4252
section 7 lets a client ask, unsigned, whether a key would do before it
signs, and the server answers `SSH_MSG_USERAUTH_PK_OK` or a failure. Xmip's
server answers every unsigned request with a failure (`ssh/src/userauth.rs`,
`serve`). OpenSSH's client asks first for a key whose public half it holds,
every key in an agent and every key file beside its `.pub`, and signs only
after `PK_OK`, so it never signs in to the far end by such a key and falls
back to a password. Xmip's client sends its request signed at once
(`userauth::public_key`), which section 7 allows and a server answers as
it answers any signed request; it signs where a query would have said the
key is not taken. Needed: the server answers a query for a key the check
admits for the user with `PK_OK`, admitting nothing by it, with a test that
OpenSSH's order of query, then signature, signs in.

## 292. An NTLM logon names no workstation, no target service and no channel binding

**At GA:** required. A Windows file server set to require the client's
target name refuses the session (Microsoft, *Microsoft network server:
Server SPN target name validation level*, learn.microsoft.com,
`SmbServerNameHardeningLevel` 2), where BizTalk's File adapter logs on
through Windows, which sends it.

Found 2026-12-04 moving the NTLM logon into `authenticate/ntlm`'s
presenter. Its AUTHENTICATE names no workstation, its blob carries the
server's target information and no `MsvAvTargetName` and no
`MsvAvChannelBindings` (MS-NLMP 2.2.2.1, 3.1.5.1.2), since what a presenter
is handed about its channel, `authenticate::present::Channel`, says only
whether TLS protects it. The SMB transport named a `workstation` setting
until that day, and the setting is deleted: a setting of one transport
for what a mechanism's module writes, and SMB2 itself carries no
workstation. SMB2 over TCP has no TLS to
bind to; a binding matters where NTLM rides on TLS, which no transport
presents over yet. Needed: `Channel` carries the far end's service, `cifs/`
and the server's name for SMB, and the TLS channel's `tls-server-end-point`
hash where there is one, set by the transport as it frames the presentation;
`ntlm` writes both into its blob, each with a test against its own gate,
which holds a response to both (ADR-0054); and whether the workstation is
the node's host name or a setting again is the owner's.

Found 2026-12-06 by the estate code review: a user name Windows
uppercases otherwise fails the logon. The response key uppercases the
user by Rust's full Unicode mapping (`library/ntlm/src/response.rs`,
`response_key`, line 49), which writes `ß` as `SS` and changes the
name's length, where Windows uppercases each UTF-16 unit by itself and
leaves `ß` as it is; so a Party whose user name holds such a letter
answers with another NTLMv2 response than a Windows server computes and
is refused, while Xmip's own gate, reading the same library, agrees with
it. Needed besides: the user uppercased one unit for one as Windows
does, with a test of a name holding `ß`.

## 293. A file an SFTP or FTP send could not remove stays where no Receive Location of its node lists

**At GA:** after GA. Only a send whose connection broke between its write and
its removal leaves a file, under a name a Party's poller can be told to pass
over, and a node that also receives from that directory removes it as it
starts again.

Found 2026-12-05 resolving 276: a send that fails removes the file it wrote
beside its target (`transport::claim::Placing::discard`), but where its
connection broke first the file stays under the mark `.xmip-sending.`. The
file transport's Send Location removes its node's at the node's start
(`FileTransport::on_node`; ADR-0024, amendment 2026-10-19); an SFTP or FTP
Send Location never connects for it, and its node's Receive Location removes
it only in the directory it lists (`Claimant::recover`). Needed: an SFTP or
FTP Send Location removes its node's earlier starts' files beside its target
on its first send that reaches the server, as a receive returns its claims
on its first listing, with a test; or the owner's word that the Receive
Location's removal is enough.

## 294. An SFTP or FTP Send Location cannot write in a folder of its own and move the file in

**At GA:** after GA. A file written beside its target serves every poller told
to pass the mark over; a folder of the Location's own serves a Party whose
poller takes every name it lists.

Found 2026-12-05 resolving 276 by its option A. Its option B: the Location
names a folder on the target's file system, writes there and renames the
file across into the target directory, so a Party's poller sees nothing
until it is whole: one setting more, which every surface carries. Needed:
the owner's word on whether a moving user's Party needs it.

## 298. The .NET template's README says its SDK is a preview

**At GA:** after GA. The template is the one Xmip's own .NET repositories are
made from (ADR-0075 clause 5); a user moving from BizTalk or MuleSoft writes
a module from `dotnet new xmip-module` and never reads it.

Found 2026-12-05 writing the .NET template's shared workflow (problem 290):
`template/dotnet/README.md`, *Toolchain*, says `global.json` *pins the SDK
for the whole estate, including the preview build number*. The file names
11.0.100 with `allowPrerelease` false, the generally available SDK every
.NET repository has named since .NET 11's release (ADR-0014, amendment
2026-11-12; `test/Dotnet.Target.Test.ps1` holds the channel), and a
release candidate is below the floor (`prerequisite.toml`). Needed: the
sentence says what the file holds, the SDK and the channel
`architecture.toml` declares.

## 299. A file an SMB or NFS send could not remove stays for good

**At GA:** after GA. Only a send whose connection broke between its write and
its removal leaves a file, under a name a Party's poller can be told to pass
over and Xmip's receives pass over.

Found 2026-12-05 resolving 297: an SMB or NFS send writes beside its target
and removes what it wrote where it fails (`transport::claim::Placing::discard`;
`smb/src/placing.rs`, `nfs/src/placing.rs`), but where its connection broke
first the file stays under the mark `.xmip-sending.`. Unlike SFTP's and FTP's
(problem 293), no Location of the node removes it as the node starts again:
SMB and NFS claim nothing (`NoNativeClaim`), so neither their Receive
Location recovers in the directory it lists (`Claimant::recover`) nor their
Send Location removes its node's earlier starts' files
(`Claimant::remove_unfinished`), and it lies there for good. Needed: an SMB
or NFS Location removes its node's earlier starts' files on its first send or
listing that reaches the server, with a test, settled with 293.

## 300. HTTP/2 reads a field value with surrounding whitespace, and a connection field, as well-formed

**At GA:** after GA. The values that end a line, which split a request in two,
are refused since 295; what is left is what RFC 9113 calls malformed and a
conformance suite tests, read past rather than refused.

Found 2026-12-05 resolving 295: HTTP/2's check of a header list
(`net::http2::message::check`) holds a value to HTTP/1.1's rule
(`net::head::field`), which a value with leading or trailing whitespace
passes, since HTTP/1.1's reader trims it. RFC 9113 section 8.2.1 makes such
a value malformed in HTTP/2, and section 8.2.2 a connection-specific field —
`connection`, `keep-alive`, `proxy-connection`, `transfer-encoding`,
`upgrade`, a `te` other than `trailers` — which Xmip leaves out of what it
writes (`message::CONNECTION_SPECIFIC`) and passes in what it reads. Needed:
`check` refuses both as a stream error, with a test each.

## 301. The operate library's remote builds go to the working area, not to `.local-work`

**At GA:** after GA. A BizTalk or MuleSoft user installs a package and the
phone app; neither builds the operate library's remote build, so where the
estate's tooling puts it changes nothing they see.

Found 2026-12-05 revising `README.md`: `Build-XmipService -Remote` builds the
operate library's remote build into the working area, one target folder
under `.ai-interaction/` for each of Desktop, Android and iOS
(`Xmip/Build-XmipRemoteRuntime.ps1`), which `Xmip.Operate`'s tests load and
`Xmip.Operations` packages through `Xmip.Operate.Native.props`, and
`test/RemoteRuntime.Test.ps1` holds those paths. `CONTRIBUTING.md`, *The
working area*, keeps `.ai-interaction/` for what a working session writes,
its logs, run scripts and scratch, and `.local-work/` for device-local state
for building or running Xmip on this machine, where every other build the
tooling makes goes (`.local-work/package`, `.local-work/operator`). Needed:
the three builds go under `.local-work/`, the props, the tests and the help
with them, or the owner records why they stay.

## 302. A Receive Location cannot say how its two identities align

**At GA:** after GA. BizTalk resolves a sender's Party from one fact — its
signing certificate, its Windows account or its interchange's identifiers —
and compares none with another; a user moving to Xmip meets this only where
a relayed connection and an interchange's sender must name the same Party.

Found 2026-12-05 revising `authenticate/doc/identity-by-technology.md`:
ADR-0019 clause 7 has a Receive Location say `alignment` — `none`,
`relaxed` or `strict` — and `onMisalignment` — `accept`, `quarantine` or
`reject`. The runtime carries both (`receive::IdentityPolicy`), and
`authorize::authorize` refuses a misaligned arrival where `reject` is said,
but no configuration reads them: a Receive Location's gate takes its
`accept` minimum and every other field from the default, `none` and
`accept` (`module/platform/runtime/src/receiving/gate.rs`), so every node
records both identities and compares neither. Nothing acts on `quarantine`
either: no misaligned arrival goes to the Dead Message Queue with both
identities and the alignment result, as the clause has it. Needed: the two
settings read per Receive Location and carried by every surface, and
`quarantine` acted on, with a test each.

## 303. No surface can pause, resume or remove an Event subscription

**At GA:** after GA. Neither BizTalk nor MuleSoft has a standing Event
subscription an operator pauses; a user moving to Xmip sees each one listed
and its act refused in words, and its subscriber can still close it.

Found 2026-12-05 revising the operator surfaces' READMEs: ADR-0065,
amendment 2026-09-29, has an operator pause, resume and remove an Event
subscription from the Event subscriptions view, `xmip event-subscriptions`
and `Get-XmipEventSubscription`, the act applied by the hub of the process
that holds it (`xmip_event_subscription_act_v1`). Every surface asks the
act at a node's door instead (`ListenerOperator.Act` in `Xmip.Surface`, the
CLI's `noun::event_subscription`), and the node that takes it refuses every
one: *keeps no Event subscription hub; the Event subscription is another
process's* (`module/platform/runtime/src/applied.rs`); over a snapshot it is
declined. Needed: the act reaches the process whose hub holds the Event
subscription, or the record says where an operator takes it, with a test
over a live node.

## 305. A Kafka send goes to its address's broker, and a receive to partition 0's leader

**At GA:** required. A MuleSoft Kafka connector, as every Kafka client,
sends each record to its partition's leader; on a cluster where the
address's broker does not lead the Location's partition, every Xmip send is
refused, and a receive from any partition but 0 asks a broker that does not
lead it.

Found 2026-12-05 revising the kafka README: a Send Location produces on a
connection to the broker its address names and asks no leader
(`kafka/src/lib.rs`, `produce`), and the one leader lookup, which a Receive
Location connects by and redpanda shares, keeps the leader of partition 0
whatever partition the Location names (`kafka/src/client.rs`, `metadata`,
`to_leader`). A broker that does not lead a partition answers
`NOT_LEADER_OR_FOLLOWER`. Needed: both sides connect to the leader of the
Location's partition, and ask again when a broker says it no longer leads
it, with a test over a far end of two brokers.

Found 2026-12-06 by the estate code review: Redpanda's send is a copy
of Kafka's and does the same, producing on a connection to the broker
its address names (`redpanda/src/lib.rs`, `produce`, lines 272 to 283),
and its receive connects by the same lookup. A Redpanda broker being
drained hands its leadership away (the crate's account, lines 12 to
14), so on a cluster of Redpanda brokers a send fails while its broker
drains, even where that broker led the partition before.

## 306. A WebSocket message its client sends in fragments arrives as several Streams

**At GA:** required. A MuleSoft WebSocket connector hands on one message
however its client frames it; Xmip takes each fragment of one document as a
Message of its own, and the document is split without a word.

Found 2026-12-05 revising the websocket README: a frame is read without its
FIN bit, and a continuation frame, opcode 0, is read as data as a binary or
text frame is (`websocket/src/frame.rs`, `read`), each handed up as a Stream
of its own (`websocket/src/caller.rs`, `Caller::turn`). RFC 6455 section
5.4 makes one message of a first frame and its continuations up to the one
with FIN set. Needed: the frames of one message read as one Stream, and a
continuation with no first frame refused, with a test of a message in three
fragments.

Found 2026-12-06 by the estate code review: a frame is also taken
whether or not it is masked (`websocket/src/frame.rs`, `read`, lines 144
to 172), where RFC 6455 section 5.1 has a server close the connection on
a client's unmasked frame, and a client on a server's masked one.
Needed besides: the mask required of what a client sends and refused in
what a server sends, each with a test.

## 307. Rotate the trusted SNS delivery signing key

**At GA:** required. Since 2026-12-24 the SNS Receive Location requires its
topic ARN and a vetted signing public key. It checks the signature and topic
before accepting a notification or confirming a subscription. Confirmation
uses the configured endpoint and the signed token. No incoming URL is fetched.
This addresses the unsigned delivery and arbitrary outbound request found
on 2026-12-05 and 2026-12-06.

Rotation is manual. Provide a way to stage vetted replacement keys through
the site's trust configuration, including offline sites. Verify overlap,
expiry and removal without trusting certificates supplied by a delivery.

## 308. The oracle transport reaches no real Oracle Database

**At GA:** required. A BizTalk user reaches Oracle through the WCF-based
Oracle Database adapter and a MuleSoft user through the Database connector;
Xmip's oracle transport speaks only to the far end it carries, and a real
listener refuses it.

Found 2026-12-05 revising the oracle README: a session follows Oracle Net's
order, a TNS connect and accept and then the two-task layer's steps, but its
bodies are not Oracle's: no TTC function codes, no capability negotiation
and no O5LOGON with the 11g or 12c verifier (`oracle/src/lib.rs`, `ttc.rs`,
`tns.rs`); `architecture.toml` keeps it `scaffolded`. Problem 278 holds its
login alone. Needed: Oracle Net's own bodies, negotiation and O5LOGON,
proven against a real listener, TCPS with them (problem 278).

## 309. No Location receives from Azure Event Hubs

**At GA:** required. BizTalk's Event Hubs adapter and MuleSoft's Event Hubs
connector both receive from a hub; a user moving to Xmip can send to one and
read none.

Found 2026-12-05 revising the azure-event-hubs README: a Receive Location is
refused, *reading an Event Hub is AMQP 1.0, which the REST API does not
speak; this transport sends, and the amqp technology reads*
(`azure-event-hubs/src/lib.rs`, `receive_up_to`), and the amqp technology
speaks AMQP 0-9-1 without TLS, so nothing in the estate reads a hub.
Needed: AMQP 1.0 over Xmip's TLS with the hub's Shared Access Signature, so
a Location receives from a partition by its consumer group, and the
refusal's words true meanwhile.

## 310. Redpanda's Admin API is asked in the clear and with no login

**At GA:** required. A Redpanda cluster that secures its Admin API, with TLS
or `admin_api_require_auth`, refuses every receive of a Location naming
`admin`; a MuleSoft Kafka connector user takes no such step, and a user
moving to Xmip expects every wire it opens secured.

Found 2026-12-05 revising the redpanda README: a Receive Location naming
`admin` asks the Admin API over `http://` and presents nothing
(`redpanda/src/admin.rs`, `Admin::new`); problem 278's row for redpanda is
its Kafka connections alone. Needed: the Admin API asked over Xmip's TLS
where the Location says so, presenting the Location's identity, with a test
of a secured far end.

## 311. A CAN or WirelessHART Receive Location takes frames not meant for it

**At GA:** after GA. Neither BizTalk nor MuleSoft reaches a CAN bus or a
WirelessHART mesh; a user moving to Xmip loses nothing, and one Location on
a bus that carries only its traffic works meanwhile.

Found 2026-12-05 revising the transport READMEs: a CAN socket is opened with
no filter (`can-bus/src/bus.rs`), so an ISO-TP Receive Location takes every
identifier's frames and records its own `id` as the sender's
(`iso-tp/src/lib.rs`), and a J1939 one takes frames addressed to other
nodes and answers another node's request to send (`j1939/src/lib.rs`,
`read_frame`, `collect_transfer`); a WirelessHART Receive Location takes
every device's packets, though its `nickname` names the device it reads
(`wireless-hart/src/lib.rs`, `receive_one`). Problem 207 is Ethernet's, and
problem 234 several Locations on one 802.15.4 interface. Needed: each
Location takes only what is addressed to it, a CAN filter on its
identifiers, J1939's destination address, WirelessHART's nickname, and
records the sender the frame names.

## 312. IEC 61850's MMS rides COTP without session, presentation and ACSE

**At GA:** after GA. Neither BizTalk nor MuleSoft speaks IEC 61850; a user
moving to Xmip loses nothing, and the transport reaches the far end it
carries meanwhile.

Found 2026-12-05 revising the iec-61850 README: the standard stacks ISO
session, presentation and the Association Control Service Element (ACSE)
between COTP and MMS, and this crate carries the MMS PDU straight in the
COTP message (`iec-61850/src/lib.rs`, `Client::connect`), so a real relay
refuses the association. Needed: the three layers spoken as IEC 61850-8-1
stacks them, with a test against their encodings.

## 313. A KNX or SQLite Send Location's destination is not its declaration's

**At GA:** after GA. Neither platform's adapters reach KNX or use SQLite as
a queue; a user moving to Xmip meets this only where a Send Location leaves
its destination unsaid.

Found 2026-12-05 revising the transport READMEs: a KNX Send Location whose
target and `group` name no group writes to `1/2/3`, a default the code holds
and its declaration does not say (`knx/src/lib.rs`, `KnxTransport::new`),
where the capability's guide has a default written once, in the
declaration; and a SQLite Send Location writes its own file's path as every
row's `target`, since it keeps the address as its own target and `target`
is a receive setting alone (`sqlite/src/lib.rs`, `declaration.rs`), where a
destination on a server is a setting and the target `destination::OWN`
(ADR-0064, amendment 2026-11-10). Needed: KNX's default group declared, or
none, and SQLite's send target a setting, with a test each.

## 314. A serial Send Location splits a body holding its delimiter

**At GA:** after GA. Neither BizTalk nor MuleSoft drives a serial line; a
user moving to Xmip meets this only with a delimited line whose payloads may
hold the delimiter.

Found 2026-12-05 revising the serial README: a send writes the gathered body
with the line's framing, which appends the delimiter
(`serial/src/lib.rs`, `send_from`; `framing.rs`, `Framing::frame`), so a
body holding the delimiter reaches the far end as two frames or more; the
framing chosen for a body, `framing_for`, serves the loopback alone. Needed:
a body holding the delimiter refused in words, or framed as the line's
protocol escapes it, with a test.

## 316. The System Tests carry no TOML, TOON or YAML content

**At GA:** after GA. A BizTalk or MuleSoft integration moved to Xmip carries
XML, JSON, flat files and EDI, all in the matrix; TOML, TOON and YAML
content is rare between parties, and each contract is held by its own tests.

Found 2026-12-05 revising the contract READMEs: ADR-0028 clause 3 pairs
every transport the estate declares with every content contract it
declares, but the System Tests' `Contract`
(`test/core/system-test/src/verdict.rs`) covers seventeen of the twenty
contract technologies, and their `Cargo.toml`
links neither `xmip-core-contract-toml`, `xmip-core-contract-toon` nor
`xmip-core-contract-yaml`, so no round trip judges those three. Needed: the
three in `Contract`, each with its generated content and the estate's own
contract holding it, as the other seventeen are.

## 317. The pam and windows authenticate modules ask no host, so every logon is refused

**At GA:** required. A BizTalk user's Locations take the logons of Windows
accounts, and a Linux operator's the host's accounts through Pluggable
Authentication Modules (PAM); a user moving to Xmip finds a Location
accepting `windows` or `pam` refusing every logon.

Found 2026-12-05 revising the authenticate modules: `pam` asks its host
through the `Stack` trait and `windows` through the `Logon` trait, and
neither crate binds the system's interface, `libpam` or the Security Support
Provider Interface (SSPI) in Secur32, so an authenticator given no stack or
logon refuses every attempt (`pam/src/stack.rs`, `windows/src/logon.rs`,
`UNREACHABLE`). The refusal still gives the reason of 2026-09-16, that a
binding takes unsafe code the estate forbids; since ADR-0050's amendment of
2026-09-25 a crate calling a C interface allows unsafe code in one named
file (`rust-style.md` section 5a). Needed: each module's binding in its one
unsafe file, listed in `test/Unsafe.Test.ps1`, PAM on Linux and macOS and
Secur32 on Windows, the refusal's words true where the binding is absent,
and a test against each operating system's own accounts.

## 318. No Work Process asks whether a Party's work may run in it

**At GA:** after GA. A BizTalk orchestration runs what its subscription
hands it and a MuleSoft flow what its listener takes; a user moving to Xmip
has authorization at the Receive Location and at the send, as both platforms
give, and can wait for the third point.

Found 2026-12-05 revising the authorize modules: `authorize::Action` names
three points, `Receive`, `Process` (*may this Party's work run in this
Work Process*) and `Send`, and every policy technology answers
`Action::Process`, but the runtime asks at a Receive Location (`arrival.rs`)
and at a send (`departure.rs`, the cluster's `delivery/subscriber.rs`) alone,
so nothing asks at a Work Process. Needed: the owner's word whether the third
point is asked; where it is, the runtime asking it as a Work Process starts or
receives into an Instance, with a test; where it is not, `Action::Process`
deleted with every use.

## 319. No Location calls a Logic technology

**At GA:** required. A BizTalk user publishes and calls SOAP services
through WCF receive and send locations, and a MuleSoft user REST and SOAP
services through APIkit and the Web Service Consumer; a user moving to Xmip
finds the SOAP, HTTP API and gRPC technologies built and nothing running
them.

Found 2026-12-05 revising the Markdown: `xmip-core-logic` holds the trait in
both directions (ADR-0043) and `soap`, `http-api`, `grpc` and `matter`
implement it, each proven by its own tests, but no configuration names a
Logic technology, no Location calls one, and `xmip-service` links none
(`module/core/capability/logic/README.md`, *Where it is called*). Needed: a
Receive Location and a Send Location naming a Logic technology in the node's
TOML, the runtime reading an arrival into an invocation and writing the
reply on the same channel, each technology linked through a feature as a
transport is, and a node's test that answers a SOAP call and calls a SOAP
service.

## 320. The receive crate's `ReceivePort` is read by nothing

**At GA:** after GA. A BizTalk or MuleSoft user moving to Xmip meets nothing
of a type no code reads; it goes whenever the receive crate is next changed.

Found 2026-12-05 revising the Markdown: `xmip-core-receive` declares a
`ReceivePort` (`receive/src/lib.rs`), an identifier, a name and a version,
that no crate reads; a Receive Port is the configuration's,
`xmip-core-configure`'s `BoundReceivePort`, and the crate's own README says
so. Its opening comment and its `Cargo.toml` description still begin with
Receive Ports. Needed: the type deleted with every use, and the crate's
description said by what it holds, the identity policy and the
`ReceivedStream` (CONTRIBUTING, *Until the first release, nothing is
deprecated: it is deleted*).

## 322. The Operation Desktop runs on Windows alone

**At GA:** required. An operator on Linux or macOS meets no Operation
Desktop, only the web views, the CLI and PowerShell, though Xmip is the
Cross OS Integration and Messaging platform (the owner, 2026-12-05: *It is
named Xmip, Cross OS Integration and Messaging platform*).

Found 2026-12-05 checking the Reference Environment map against the estate.
The map's XMIP-OPn, like XMIP-DEVn, says Windows, Linux & macOS;
`Xmip.Operations.csproj` (`module/core/operation/gui/src/Xmip.Operations`)
builds Windows, Android and, on macOS, iOS, and says *macOS and Linux are not
targets of this file today* (ADR-0014, amendment 2026-10-13). The Reference
Environment (`test/core/system-test/configuration/Common Recommended Environment.xmip`)
runs OP1 on Windows 11, DEV01 on Windows 11 and DEV02 on AlmaLinux 10, so
no operator's machine on Linux or macOS, and no machine on macOS, is tested.

Options, as the technologies stood on 2026-12-05:

- **A. MAUI's own target where it reaches, a backend outside Microsoft where
  it does not.** macOS through Mac Catalyst, which .NET MAUI supports;
  Linux through a MAUI backend from another party, since Microsoft plans
  none ([The Register](https://theregister.com/2026/03/23/maui_linux_avalonia)):
  [Avalonia's](https://avaloniaui.net/blog/net-maui-is-coming-to-linux-and-the-browser-powered-by-avalonia),
  in preview since November 2025,
  [OpenMaui's](https://packages.nuget.org/packages/OpenMaui.Controls.Linux/10.0.90.1),
  or [`Platform.Maui.Linux.Gtk4`](https://www.nuget.org/packages/Platform.Maui.Linux.Gtk4.BlazorWebView),
  whose BlazorWebView hosts the same components in WebKitGTK and calls
  itself experimental. One host and one project
  compiled for the three desktops; Linux leans on a party
  outside Microsoft.
- **B. A second desktop host for Linux and macOS** around the system's web
  view, rendering the same `Xmip.Gui` components as ADR-0014's two hosts
  do. No new party, and a third host to keep in step.
- **C. The Desktop stays on Windows**; Linux and macOS operate through the
  web views. What the Desktop alone has, configuring a cluster from its
  file, stays on Windows, against the platform's name.

Lean: A, Mac Catalyst first and Linux on the backend furthest along at GA,
and the Reference Environment given an operator's machine on Linux and one
on macOS, the Mac itself as the deck has it for a developer on macOS.

Size: large.

## 323. A MySQL-family login under TLS once waited ten seconds for the far end's handshake

**At GA:** required. A MySQL or MariaDB send whose TLS handshake stalls
fails after ten seconds where it takes milliseconds, and until its cause is
known it counts as Xmip's.

Found 2026-12-05 in a Xmip.Internal gate run on a Linux test computer
(persist, runtime and system-test, every feature built): `system-test`'s
`login::mysql_family::a_full_login_under_tls_sends_the_password_inside_it`
failed when the far end's read of the TLS handshake waited its full ten
seconds and ended with `os error 11`, the read's timeout, on an idle
machine, so not load. It did not recur in 50 runs of the login tests alone
or in five runs of the whole binary. The test builds its own presenters, so
it is not the presenter links (problem 304), and it touches no standby
code. Needed: when it recurs, the handshake's two sides traced, which side
waits for which record, and the cause fixed, never the wait lengthened.

Size: unknown until it is caught.

## 324. Enforce scoped authorization on every administrative path

**At GA:** required. The owner chose cumulative roles on 2026-12-25.
The node checks actions, Audit and Secret access. A host restricts its
cluster session to the caller's grants. Installed infrastructure deployment
checks Administrator before dispatch and between DSC steps. Installed
hosted listeners use scoped directory grants. File and slice publication
recheck Developer at replacement. Operator certificate signing checks
Administrator. The [SSH receiver](../architecture/deployment-model.md#publish-a-file-over-ssh)
checks the target approval and membership on receipt and before replacement.
Verify forced commands and destination permissions with site identities
before production use. Direct OS access remains an administrator boundary.

Follow-up, 2026-12-15: the owner requested Service Users and Groups, coupled
with Party, to be defined before rights requests are delivered to the Xmip
Administrator Group. The Me menu shows the current identity and effective
gates; it does not implement group membership or grant rights. The shared
model must provide authenticated request delivery, administrator review and
audit (ADR-0077, follow-up 2026-12-15). Certificate provisioning keeps ACME support;
Let's Encrypt is one service provider using that protocol, not the protocol
or the only issuer.

Size: medium to large.

## 325. Nothing stands above a cluster

**At GA:** required. An organization running several clusters grants every
person in each one apart, shares nothing between them and has no change
authorized by another than its maker, where a MuleSoft user governs
business groups and environments from one organization.

Found 2026-12-05 designing the Xmip domain (ADR-0077, proposed). The cluster
is the top in about 1,150 tracked files: the scope root `xmip:///<cluster>`
(`module/foundation/node/src/scope.rs`), each cluster's authority with no
parent (`module/core/capability/provision/internal-ca`), the cluster file
with nothing above it (`module/platform/configure/src/cluster.rs`), Storage's
three databases per cluster, every surface's cluster chooser, and
`Deploy-XmipEnvironment`'s one cluster per environment. Needed, in this
order, each landing on its own after the demo:

1. **Roles**: open problem 324, grants with a level. 1 to 2 days.
2. **Addressing**: the Xmip domain in the URI's host, an omitted host the
   caller's own (`node::scope`, `xmip_scope_*`, .NET's `ScopeTree`). 1 day.
3. **Trust**: the directory proves the person, by Kerberos, LDAP or its
   certificate, in every cluster that refers to the Xmip domain; each
   cluster keeps its own authority for its nodes (ADR-0077 clause 11).
   2 days.
4. **Configuration**: the Xmip domain's file, each role's rights, who
   holds it and for which Xmip subdomain, the subdomains, the change authority; a cluster's file names the Xmip
   domain it refers to. 2 days.
5. **Sharing**: a resource's owning Xmip domain and the use it grants. 1 to
   2 days.
6. **Surfaces**: ABI, CLI, PowerShell, Desktop, web, phone and VS Code show
   the Xmip domain before the cluster. 2 days.
7. **Deploy and tests**: the Reference Environment in a Xmip domain with a
   second cluster; two clusters rolled at once (open problem 249). 2 days.

Each step touches many crates, so each lands with a full landing.

Size: large, two to three weeks.

## 326. DSC creates no VMware machines

**At GA:** required. The owner, 2026-12-05: *Local processes are the
easiest, Containers, Hyper-V or VMware is the same, container or not.
Environments are created by DSC*; *VMware ... It should be sorted by DSC*.
A VMware machine is the same to Xmip as a Hyper-V one, but
`Deploy-XmipEnvironment` takes `-Hypervisor hyperv` or `libvirt` alone, and
`deploy/dsc/machine` holds `hyperv` and `libvirt` templates, none for VMware.

Found 2026-12-05 bringing the presentations to the estate. Needed: VMware
Workstation Pro (free for every use) on a Windows host, `deploy/dsc/machine/vmware`
beside the other two, driven by its `vmrun` command line, `-Hypervisor vmware`,
and the Systems Tests run once on it. The install is the owner's, with
elevation.

Size: medium, two to three days once VMware Workstation Pro is installed.

## 330. No profile says where a Message's processor time goes, and its payload is copied along its path

**At GA:** required. A 1 KB file carried through the getting-started node
costs 0.77 ms of processor time with Storage in memory and a 100 KB file
1.56 ms, so each byte more costs some 8 ns, about 125 MB a second for a
core: slow enough that the payload is likely copied several times between
its read, its seal into the Ledger and its write. The platforms Xmip was
measured beside on 2026-12-05 spend 0.21 to 0.72 ms on a message, its
transports included.

The owner, 2026-12-05: *Can we make Xmip faster? I'm thinking .NET Span or
what not*; *Not that I want to bring .NET into Xmip core, but the idea*;
*Put it in the todo list, roadmap*. Span's idea in Rust is the slice: one
buffer for a Message's payload, read once, and every step handed a view of
it, never a copy; where a step must own it, a reference-counted buffer
shared rather than copied. The runtime holds 62 `.to_vec()` calls to read
for it.

Needed, as one round once the demo is ready (2026-12-10): a profile of the
node through a burst (`perf` on Linux, which `kernel.perf_event_paranoid`
must allow, a setting the owner makes); problems 85, 328 and 329, the
larger costs measured; then a Message's payload held to one buffer along
its path; and a measured test holding the processor time a byte.

*Profiled 2026-12-05*, the same node on the same laptop, its system calls
counted by `strace -f -c` (no privilege needed) and its processor time
split from `/proc`. With Storage in memory a 1 KB file costs 420 µs of user
time and 325 µs in the kernel, some 175 system calls a file:

- **56 futex calls**, threads waking each other and waiting on locks.
- **42 `getrandom` calls**, 27 of them a 12-byte AES-GCM nonce: each of
  some 27 seals a Message makes asks the kernel for its nonce. A nonce per
  data key from a counter, NIST SP 800-38D's deterministic construction,
  would ask nothing and lift the 2^32 seals a key that random nonces allow.
- **29 `statx` calls**, a file's stamp read again and again.
- **17 `clock_gettime` calls** for the processor clocks Xmip's own share is
  measured by, which the vDSO does not serve.
- **Two syncs a file that nothing shares**: the sent file's data and its
  directory after the rename into place
  (`module/core/capability/transport/file`). The Ledger's syncs are shared,
  six to eight files each; the send directory's could be shared the same
  way, halving a burst's syncs on a disk.
- **Four directory changes to claim a file on Linux**: the turn file
  created, the file renamed to its claimed name, the turn file removed,
  and the claimed file removed once sent. Windows holds the file open.
- **A 100 KB file is written in 14 calls** of about 7 KB.

On the NVMe disk the user time doubles, 855 µs a file side by side,
waiting costing work as in problem 328. A call-level profile (`perf`)
names the functions; it needs `kernel.perf_event_paranoid` at 1 or less.

*Narrowed 2026-12-05*, the speed round's first four items on the same
laptop and node: problem 328 is resolved, a file in order 0.90 to 0.95 ms
of processor time with Storage in memory against 5.6 to 6.6; problem 85
is narrowed to macOS and the BSDs; a listing on Linux asks a file's stamp
only as it needs it, 3.1 `statx` calls a file through a burst against 28.6
(ADR-0024, amendment 2026-12-05); and a notify with no thread waiting asks
the kernel nothing (`xcore::wake`), 50 futex calls a file side by side
against 55 and 76 in order against 94. A file side by side now makes 146
system calls against 174 and costs 0.74 to 0.76 ms (user 0.41, kernel
0.33). Open: the nonce asked of the kernel at each seal, a send's two
syncs, the processor clocks, a claim's four directory changes, the 14
writes of a 100 KB file, and the payload's copies.

*Narrowed 2026-12-06*: the sends into one directory share its sync
(ADR-0018, amendment 2026-12-06), a burst side by side on the NVMe disk
462 to 489 files a second against 443 to 454, its directory syncs some
430 for 2,000 files where there were 2,000; each file's own sync stays
one a file. The nonce is decided too: a key derived for each context a
data key draws, as XAES-256-GCM derives one, and an IV counted under it,
built in commits of their own that land after the demo (2026-12-18), since
every Storage database is made anew once; ADR-0063 records it with them.
Measured with it, a file side by side makes 116 system calls against
147.5, the `getrandom` calls left, some 9 a file, the `uuid` crate's
random bits for identifiers. Open: those identifiers' calls, the processor clocks, a
claim's four directory changes, the 14 writes of a 100 KB file, and the
payload's copies.

*Narrowed 2026-12-06, the cost of a byte*: what makes a byte dear is not
the payload's copies but RocksDB's checksums. RocksDB checksums what it
writes and reads with CRC32C, and compiled for cargo's x86-64 baseline it
computes each in software, 26.5% of the node's sampled processor time
through 1,000 files of 100 KB side by side, on the same laptop and node
with Storage in memory. Compiled with the processor's CRC32C, a 100 KB
file cost 1.40 ms of processor time against 1.53 to 1.56, 3,721 to 3,810
files a second against 2,727 to 2,796, the checksum 0.5% of the time; but
RocksDB chooses the instructions as it is compiled, not as it runs, so
that build runs on no x86-64 processor without them: open problem 336.

The payload's copies, profiled with the C library's frames kept on the
build checksumming in the processor, are a small share: Xmip's own copies
of a 100 KB file (`StreamChunk`'s bytes, the seal's copy of its plaintext,
a chunk read back with `to_vec`, the Ledger's read growing its buffer)
some 3% of the sampled processor time, allocations and frees, RocksDB's
among them, some 7%, and RocksDB's own copy into its memory table 5%, of
its 16% inserting there. A payload held to one buffer along its path, read
into the place its sealed record keeps it and sealed there, would spare at
most some 3 to 5% of a 100 KB file's processor time and less of a 1 KB
file's, and reaches across the runtime, persist and secret. Open: that
buffer, measured against this bound before it is built; the identifiers'
`getrandom` calls, the processor clocks, a claim's four directory changes
and the 14 writes of a 100 KB file.

Size: large, about four days with 329.

## 332. A Message kept in its sequence asks Xmip Storage more than one side by side

**At GA:** required. A Receive Location that names no Correlation sends one
Stream at a time end to end (ADR-0024, amendment 2026-10-22), and an ordered
backlog still makes more Storage reads than a parallel backlog. Each extra
request costs a round trip when the Storage node is across the network.

2026-12-20, shared hosts. On Pluto the in-memory loopback test
`send_drain` ran seven times after a warm-up. The ratio of processor time
per ordered Message to the side-by-side value was 1.52–1.62 (median 1.61).
Four warm runs confined to six physical cores gave 1.63–1.66, despite
lower absolute times. Each ratio uses the test's fastest of five for
each path. Neither the database disk nor the link to the Windows host
carries these Messages. The machines also run other workloads. Record
host load, affinity and warm-up with any comparison. The existing limit
remains 1.5. Combining ready claim replies into one write did not bring
the ratio below that limit and was discarded. The following change keeps the original claim and
durability checks.

On the same host, Send now defers a lane's next head check while a local
send is responsible for it. Settlement schedules another check, including
when a claim is refused. Across five instrumented drains of 2,000 Messages,
median ReadHeld calls fell from 9,516 to 5,645 and WaitQueues calls from
3,626 to 10. The instrumented runs count requests separately from timing.
After one warm-up, seven uninstrumented runs with ordinary host scheduling
gave ratios of 0.97–1.02 (median 1.00), with median ordered processor time
511 µs per Message. All seven met the 1.5 limit. Confirm on Windows and
investigate the remaining reads against the parallel control before closing.

A second change carries the immediate successor from a fresh head read
to the local send. Only a single matching sequence with that predecessor
still active can wait beside it. Settlement takes the waiting send under
the same lock. A new pass checks the head and the disk barrier before
sending. Median ReadHeld calls fell again to 4,118 per 2,000 Messages,
including the claimed reads. Median WaitQueues calls were six. A separate
warm-up and seven repeats gave CPU ratios of 0.87–1.04 (median 0.99).
This is a request reduction. The two sets of CPU timings overlap.

Two sets of ten standalone backlog tests each had one timeout. In two
diagnostic captures the next holder was missing from the waiting list,
no send was in flight and the dispatcher had no pending request. A scan
that passed a Message settled since its page was read could rewind the
cursor without scheduling a fresh read. It now requests one fresh read
per affected queue from the earliest skipped place. Retries keep their
own due time. All 32 consecutive repeats after this change completed
within the original timeout, five drains of 2,000 Messages per repeat.

The fresh read was also requested for already completed sends. In three
of 30 in-memory cross-node wake tests this caused a redundant due read.
The latest settlement now records whether it requested another read.
A stale page skips every settled entry and schedules a read only when
requested. All 30 wake repeats and 24 ordered backlog repeats passed.

The optimized Windows run at below-normal priority passed 23 of 26
timing tests. Ordered Send used 2.461 ms of processor time per Message
against 2.831 ms in parallel. Three 1 ms limits remain open. The next
ordered Send took 1.325 ms elapsed, the next Work Process in each of
four sequences took 2.060 ms and checking a new browser session took
3.974 ms of processor time. The cross-node wake added 0.528 ms with
the Ledger in memory. Full RocksDB delivery took 3.392 ms locally and
3.468 ms across nodes. Keep platform results separate.

Three subsequent Windows repeats passed both ordered Send checks. The
next Message took 0.915, 0.949 and 0.923 ms. The two other checks still
missed in isolation, at 1.328 ms for Work and 2.696 ms for the browser.
Pluto passed all 26 timing tests. After warm-up the ordered Send CPU
ratio ranged from 0.87 to 1.04 across seven repeats, median 1.01.

Found 2026-12-05 resolving problem 328, in the runtime's `measured` program
on a Linux laptop (`tests/measured/send_drain.rs`): 2,000 Streams of one
Location sent over Xmip Storage on loopback, the whole program's processor
time 781 µs a Message in order against 466 side by side, a next at the far
end in 290 µs. Counted by `fixture::Failing`: a Message in order asked 5.7
reads of a queue or a head against 1.0 side by side, and the send step's
watch waited 1.8 times a Message against none. Traced, the reads are the
head read as a Message is handed over (`sequence::Heads::handed`, about
1.6), its read by place (`send_step::handing`, 1), its head read again
before it goes (`sequence::may_go`, 1), and, where it is taken up beside
the send ahead of it, the head read twice more and the sequence's first
two read (`send_step::sent`, `SendStep::wait_beside`, about 1.6 together).
Needed: a head's read at the hand-over carried to the Message's pass, its
read by place answered from what was read of the queue before, the watch
asked only for what the node did not do itself, and `send_drain`'s bound
of twice tightened to half again.

Progress 2026-12-16: a send handed over by a sequence no longer reads its
queue place before claiming it. It admits from the bounded identifiers
already kept, then reads the current entry, Journey, Message and Stream
under its claim. The same combined read replaces the separate Journey,
Message and Stream reads of a Work Process turn; both use the current
entry's identity, due time and failure status. The sequence's durability
barrier remains. The read-elimination regression refuses separate
single-place reads while draining an ordered backlog. Carrying head proofs
and removing redundant local watches remain open; the whole problem is
not resolved by removing this one read.
The local Windows optimized run kept the same four timing failures as its
baseline. Ordered-send CPU was 3.159 ms before and 3.049 ms after per
Message, but parallel controls and elapsed figures varied too; this is
not evidence of an overall speedup. The four-sequence Work Process drain
remains above its millisecond bound, 2.057 ms a Message at best. The
Ledger suite passed all 116 tests, including the refused-read regression.

Progress 2026-12-17: Work hand-overs also admit from identifiers before their
claimed read. Cached head proofs retain pending disk barriers and evict failed
ones; observed Behind positions can be reused once for watch registration, never
to authorize progress. Locally owned Work turns and Send heads no longer need
Storage to echo their own progress. Independent heads are batched by `read_heads`,
preserving each barrier, and Instance correlation selection plus its record read
uses one `read_instance_for` request. These are request reductions, not permission
to weaken sequencing or a claim that the timing problem is resolved.

Further 2026-12-17 work: direct Send head checks retain the observed successor,
avoiding a second read without treating that hint as authority. Work completion
metadata is handed back to its dispatcher without workers taking the head-cache
lock across a network read. Work batches its durable claim, claimed records and
optional uncorrelated Instance into one `claim_read` packet. All primitive
permissions are checked before claiming, and dependent read errors and panics
return the successful claim for existing settlement. Disk-sync, ownership,
sequencing, version and key checks remain enforced.

Final 2026-12-17 optimized Windows run: 22 of 24 runtime timing gates pass.
The ordered Send drain is 884 microseconds per next Message and its CPU cost
is 2.765 ms against 1.997 ms independently, passing the tightened 1.5-times bound.
Four-sequence Work still takes 1.255 ms per sequence's next, above its unchanged
millisecond bound. On Pluto/Linux that Work figure is 1.158 ms, and the ordered
Send CPU ratio is 1.627 times, missing 1.5. Figures are the fastest of five;
the different platforms and the revised Work observer are not interchangeable
baselines. This problem remains open.

Lifecycle-history verification later on 2026-12-17 kept the same limits: the
Work Process turn gate passed (median 456 microseconds over 200 turns), and
independent backlog sequences passed at 253 microseconds per Message. Four
ordered sequences still failed at 1.449 ms per next Message. The new durable
lifecycle projection is included in those measurements; its incremental cost
has not been isolated from the earlier run. Functional lifecycle tests do not
resolve this timing failure.

Size: medium, a day or two.

## 333. A wake on the membership table costs nearly its millisecond

**At GA:** required. A node's membership row written wakes every wait on
the table, and the wake costs some 850 µs of processor time a round on a
laptop, so a machine a little busier passes the millisecond, and each
node of a cluster pays it at every start, stop and switchover.

Found 2026-12-06 in the speed round, persist's `measured` program on a
Linux laptop (`tests/measured/membership.rs`,
`a_wait_on_the_membership_is_woken_within_a_millisecond_of_a_row_s_write`):
the fastest of five 846 to 878 µs of wall clock and 832 to 857 µs of the
process's processor time a round, a plain wake beside it 69 to 91 µs, the
same before and after that round's change to persist's queue reads; once,
the machine busier, 1.20 ms, and the test failed. Writing a row costs 18
µs (`a_node_s_row_is_written_within_a_millisecond_beyond_storage_s_own_write`),
so the rest is the wake and what the woken wait reads. Needed: a profile of
one round, what the wait reads of the table once woken bounded by what
moved, and the test's figure well under its bound.

Size: small to medium, half a day to a day.

## 334. What a node favors moves none of RocksDB's memory, and Pressure does not name it

**At GA:** after GA. `[tuning] favor` (ADR-0031, amendment 2026-12-06)
moves the defaults of `[tuning]` keys, and `RocksDB`'s runtime database
has none: it runs at its own defaults, memory tables of 64 MiB, two while
one is flushed, and a block cache of 32 MiB, which neither Xmip nor a key
sets. Measured 2026-12-06 on one Linux laptop, the getting-started node
with Storage in memory and its files side by side: memory tables of 16
MiB held 4 to 11% less memory at the peak (95 MiB against 105 to 108
through 2,000 files of 1 KB, 247 to 250 against 270 to 277 through
20,000) and cost 100 KB files 8 to 16% more processor time; of 8 MiB, 9
to 16% less memory for 20 to 35% more processor time, 20,000 files a
quarter slower; a block cache of 8 MiB changed nothing through a burst,
which fills little of it. And a node's figures under Pressure (ADR-0076)
do not say which way `favor` would move them, which problem 331's
recommendation put beside its options.

Needed: the runtime database's memory tables a `[tuning]` key, opened
with it (`LinkedEngine`'s open handed the node's tuning, `RocksDb::open`
taking it), which `favor = "resources"` may move once a smaller table's
processor time is weighed; and Pressure's advice naming `favor` where a
resource the node bounds is Stressed.

Size: small to medium, a day.

## 335. An idle node spends 3.5 ms of processor time a second

**At GA:** after GA. Left idle, the getting-started node spends 3.5 to 3.7 ms
of processor time a second, its threads put on a processor some 28 times
a second (2026-12-06, one Linux laptop, `/proc/<pid>/task/*/schedstat`
over thirty seconds). Two threads are most of it, and no `[tuning]` key
paces either: the held work's loop (`runtime/src/held_work.rs`) wakes
every 50 ms to look whether the node is stopping, 20 times a second at
some 88 µs each, 1.8 ms a second; and the service publishes its snapshot
every 250 ms whether anything changed or not (`.src/service/publication.rs`,
`EVERY`), 4 times a second at some 370 µs each, 1.5 ms a second. The keys
that pace the rest do little: `receive_sweep` and `send_scan` at 10
seconds take 1 and 3 of the 28 off, and every scan and beat set long
together 7% of the processor time.

Needed: the held work woken by the node's stop as it is by a resume,
never looking every 50 ms; and the snapshot published when what it says
changed, or at a pace a `[tuning]` key sets and `favor` may move.

Size: small, half a day.

## 336. RocksDB checksums in software on x86-64, and chooses no instruction as it runs

**At GA:** after GA. RocksDB checksums what it writes and reads with
CRC32C. Compiled for cargo's x86-64 baseline, as Xmip compiles it, it
computes each in software: 26.5% of a node's sampled processor time
through 1,000 files of 100 KB side by side (2026-12-06, one Linux laptop,
the getting-started node with Storage in memory). Compiled with SSE 4.2
and carry-less multiply, a 100 KB file cost 1.40 ms of processor time
against 1.53 to 1.56, and the node took 3,721 to 3,810 such files a second
against 2,727 to 2,796; a 1 KB file cost the same. But RocksDB chooses its
checksum's instructions as it is compiled, never as it runs: `Choose_Extend`
in `util/crc32c.cc` decides by `__SSE4_2__` and `__PCLMUL__`, and its
HISTORY.md says so since 8.3.0 (PR #11419: *For x86, CPU features are no
longer detected at runtime nor in build scripts*). Built that way, Xmip
would run on no x86-64 processor without the two instructions; compiling
`crc32c.cc` alone with them moves that floor into one file rather than
lifting it, since with `__SSE4_2__` defined even its fallback uses the
instruction. Whether Xmip requires them is the owner's question, asked
2026-12-06.

Needed: a choice as it runs, patched into `librocksdb-sys`'s copy of
`util/crc32c.cc`: the hardware functions compiled for the two instructions
by a target attribute (MSVC's intrinsics need none), and `Choose_Extend`
asking the processor by CPUID. It is carried as a `[patch]` of the crate,
offered to RocksDB upstream, and held by a test that a node compiled for
the baseline checksums in the processor where it can.

Size: medium, a day, and the patch carried at each RocksDB release until
upstream takes it.

## 338. Items a receive leaves in place are received again at every poll

**At GA:** required. A BizTalk POP3 or file adapter set to leave what it
read remembers it read it; a Xmip Location set so hands the same mail,
file or row to its Subscriptions again at every poll, for good.

Found 2026-12-06 by the estate code review: a Location told to leave what
it accepted consumes nothing and remembers nothing it accepted, since
only a refusal is remembered (`transport::Refused`), and that in the node
process alone. IMAP with `delete_after_fetch = false` fetches with
`BODY.PEEK[]`, which leaves a message unseen, and its next
`UID SEARCH UNDELETED` finds it again
(`module/core/capability/transport/imap/src/connection.rs`, lines 77 to
79; `imap/src/client.rs`, line 100). NFS and POP3 with
`delete_after_retrieve = false` and SMB with `leave_files`
(`nfs/src/connection.rs`, lines 65 to 78; `pop3/src/maildrop.rs`, lines
97 to 99; `smb/src/connection.rs`, lines 64 to 67) list the same file or
message again, unchanged. A SQL Receive Location with no `accept`
statement consumes nothing from its first poll
(`module/core/capability/transport/.src/sql/accept.rs`, lines 56 to 58),
and its setting's meaning says only that the query decides. The setting
has three names in two senses across four technologies.

Extended 2026-12-25 by the review: SMB now names a file it leaves in place by
its path, last write time and length, and the Ledger keeps that as its
receipt, so it is not received again after a restart. That is all the file is
known by (`smb/src/connection.rs`). A file rewritten with another content of
the same length and time is either left out of the listing or, after a
restart, refused as a conflict with the receipt, never received.

- **A. The server's own file identifier and change time in the key**, where
  the share gives them.
- **B. A digest of the content**, which reads every file left in place again.
- **C. As it is**, and the setting's meaning says that a left file is known by
  its path, time and length.

**Lean:** A, with C where a share gives no identifier.

Needed: an item accepted and left remembered as a refused one is, by its
name and stamp, written once in the transport capability and kept where a
restart and another node find it, in Xmip Storage; one setting, one name,
one sense; and a SQL Receive Location with no `accept` refused unless its
configuration says its query consumes what it reads.

Size: medium, two days.

## 339. A PostgreSQL literal is safe only under `standard_conforming_strings`

**At GA:** required. A PostgreSQL server run with
`standard_conforming_strings` off, as older applications still ask, lets
a backslash in a value end Xmip's literal: a row's text or an archived
item's identifier becomes SQL the server runs.

Found 2026-12-06 by the estate code review: Xmip writes a PostgreSQL text
literal by doubling its quotes and leaving backslashes as they are
(`module/core/library/sql/src/postgresql.rs`, lines 1 to 6 and 28 to 40),
which is right only while the setting is on. The server reports the
setting at login and the client keeps it
(`module/core/library/postgresql/src/client.rs`, lines 80 and 81,
`parameter` at line 95), but nothing reads it: the PostgreSQL transport
speaks the one fixed dialect
(`module/core/capability/transport/postgresql/src/lib.rs`, lines 89 to
91) and answers no `session_dialect`, which MariaDB and MySQL answer from
`NO_BACKSLASH_ESCAPES` (`transport/.src/sql/wire.rs`, line 81;
`mariadb/src/lib.rs`, line 173), and the PostgreSQL archive speaks it too
(`module/core/operation/archive/postgresql/src/lib.rs`, line 40, through
`archive/.src/sql.rs`, lines 73 and 142 to 152). With the setting off, a
value `x\'); DROP TABLE inbox; --` is written `'x\''); …'`: the backslash
escapes the first quote, the second ends the literal, and what follows
runs. Bytes in the `bytea` hex form, `'\x…'`, are read as an escape there
and stored corrupted.

Needed: the dialect chosen from the setting the session reported, as
MariaDB's is from its mode, once in `xmip-core-library-sql`, or a session
with the setting off refused at login; and a test against a server with
it off.

Size: small, half a day.

## 340. An IPv4 address carried in IPv6 escapes rules written for IPv4

**At GA:** required. A Location listening on both families sees an IPv4
caller as `::ffff:10.1.2.3`, so a rule denying `10.0.0.0/8` or a trusted
proxy named by its IPv4 address never matches it: the network rules an
administrator moving from BizTalk or MuleSoft writes in IPv4 are passed
over without a word.

Found 2026-12-06 by the estate code review: `Network::contains` answers
false for an address of the other family
(`module/core/library/net/src/network.rs`, lines 51 to 76), a test holds
it so (line 104), and `net::address::parse` keeps the mapped form. So the
transport authorization's network rules
(`module/core/capability/authorize/transport/src/lib.rs`, lines 112 to
117) and the ip identifier's trusted proxies
(`module/core/capability/identify/ip/src/lib.rs`, lines 87 to 91) miss a
mapped caller on a dual-stack `[::]` listener. And the rule reads the
address by the mechanism's name: the identity's value where the mechanism
is named `"ip"`, else its `peer.address` evidence
(`authorize/transport/src/lib.rs`, lines 128 to 142). An identity proved
by mutual TLS or a JWT that carries no such evidence makes a network rule
not apply at all, so a rule denying a network admits it.

Needed: an IPv4-mapped address compared as the IPv4 address it carries,
once in `net`; every identity a transport admits carrying its peer
address as evidence, read for what it is, never by a mechanism's name;
and a rule naming a network that cannot read an address refusing rather
than passing.

Size: small to medium, a day.

## 341. Locks held across a read, a write or a wait on another thread

**At GA:** required. A slow far end, a Storage read or an audit write
holds a lock others need: a far end down at a Message's last retry stalls
every receive's hand-on, one slow node holds every surface's reading, and
a node's stop can wait on it.

Found 2026-12-06 by the estate code review:

- The send step writes a failed Message's audit record, settled and
  written to its sink at once, while it holds the step's state lock
  (`module/platform/runtime/src/send_step/dispatch.rs`, lines 287 to 303,
  `failed` at lines 331 to 335;
  `module/core/operation/audit/src/keeper.rs`).
  Every hand-on, the dispatcher, the claims' renewal and `holds()` wait on
  that lock meanwhile; the branches for a lost and an untried Message let
  it go first, these two do not.
- A shared Stream read keeps its source's lock while it reads the next
  chunk from Xmip Storage (`runtime/src/stream_share/one_read.rs`, lines
  144 and 169), and a departure joining a read holds the list of reads
  while it takes each source's lock in turn
  (`runtime/src/stream_share.rs`, lines 161 to 186), so a join waits out
  another read's Storage round trip.
- Pausing or resuming a Subscription writes its standing to Xmip Storage
  under the pickup's state lock (`runtime/src/pickup.rs`, lines 257 to
  293).
- Operate's publication listener holds its reading lock across the
  network fetch of a node's publication
  (`module/core/operation/operate/src/surface/listener.rs`, lines 168 to
  180). **GUI impact mitigated 2026-12-15:** the .NET hosts adopt complete
  readings off the renderer through `WatchReadingsAsync`; rendering uses the
  existing held model while adoption is pending. The native fetch gate and
  the other locks in this problem remain open.
- The sync plane removes a member that left while it holds the upstreams'
  lock, and the removal joins the link's thread
  (`module/platform/cluster/src/sync/plane.rs`, lines 190 to 199;
  `sync/upstream.rs`, lines 145 to 152): a link whose handshake dribbles
  bytes blocks `members()`, `follow()` and the stop for each read's bound.
- TLS's duplex holds the session's lock while it writes to the socket
  (`module/core/library/tls/src/duplex.rs`, lines 157 to 167 and 195 to
  205), so a peer that stops reading keeps this side's reader from
  decrypting what already arrived; the sync plane and the secure listener
  read and write through it.

Needed: each lock let go before the I/O or the wait and taken again after,
as the lost and untried branches already do; what is written under it
prepared under it and written after; and a test of each that a slow far
end stalls nothing else.

Size: medium, two to three days.

## 342. A node and its surfaces poll where a signal belongs

**At GA:** required. Each poll stands in for a wake: an operator closing a
view waits up to some 300 ms, a node's stop and its listeners' ends wait
out a sleep, and part of what an idle node spends (problem 335) is these.

Found 2026-12-06 by the estate code review:

- Four joins sleep 200 µs at a time until a thread `is_finished`, bounded
  at a second: `module/platform/runtime/src/plane/monitoring.rs`, lines
  137 to 140; `plane/workers.rs`, lines 111 to 114; `plane/remote.rs`,
  lines 320 to 327; `plane/listener/accepting.rs`, line 71.
- Every operate connection reads with a 50 ms timeout to see its listener
  stop (`runtime/src/plane/call.rs`, line 15, `WATCH`; `plane/served.rs`,
  lines 80 and 108; `plane/line.rs`, lines 169 and 259); problem 100
  records the same watch for a standby Storage node alone.
- The held work's loop looks every 50 ms whether the node stops
  (`runtime/src/held_work.rs`, lines 37 and 46 to 48), which problem 335
  records with its cost.
- Closing a surface waits on its follow: the .NET `HeldSurface` waits on
  the runtime in turns of 200 ms
  (`module/core/operation/operate/dotnet/Xmip.Surface/HeldSurface.cs`,
  lines 26 and 258), section 28.2 of the operate header exports no wake
  for it, and `SurfaceNode` spins until that call returns before it frees
  the surface (`dotnet/Xmip.Operate/SurfaceNode.cs`, lines 311 to 323). On
  the Rust side the follow sleeps 100 ms between looks
  (`operate/src/surface/listener/follow.rs`, lines 22 and 34) and the
  snapshot watch waits in turns of 100 ms
  (`src/surface/snapshot_watch.rs`, lines 17 and 93). Disposing a listener
  when a GUI circuit ends or a view changes blocks up to some 300 ms.
- A snapshot that cannot be read notifies itself again every 25 ms for as
  long as it cannot (`snapshot_watch.rs`, lines 20 and 60 to 66).
- The Prometheus endpoint accepts on a loop of its own, sleeping 10 ms
  after a failed accept, and is woken to close by a connection of its own
  bounded at a second
  (`module/core/operation/observe/prometheus/src/scrape.rs`, lines 96 to
  119 and 130 to 141), beside `net::accepting`, which the other listeners
  use.
- The SDK's simulators: a serial bus's `receive(timeout)` answers `None`
  at once when nothing is queued, whatever the timeout, so its caller
  polls (`sdk/src/serial.rs`, lines 167 to 187); a broadcast node's
  `receive` sleeps 1 ms between looks (`sdk/src/broadcast.rs`, lines 28
  and 130 to 139).

Needed: each wait woken by what it waits for — a join by the thread's own
end, a listener's stop by shutting its sockets as problem 100 proposes for
the standby, a surface's close by a wake in section 28 of the operate
header, the endpoint through `net::accepting`, the simulators by a
condition variable — each timed by a test held to the millisecond rule.

Size: medium, two to three days.

## 343. The System Tests wait by polling for what they could be told

**At GA:** after GA. A moving user runs neither the System Tests nor their
roll; what the polling costs is the estate's time and a brutal roll's
evidence, never a node's behavior.

Found 2026-12-06 by the estate code review: a roll's node looks for the
stop file between rounds (`test/core/system-test/src/bin/node.rs`, lines
182 to 189), and the cluster process the same (`src/bin/cluster.rs`,
lines 167 to 194). A stop waits for its nodes in 25 ms sleeps, 5 s for a
cluster's nodes and 10 s for the cluster process, then kills
(`src/cluster.rs`, lines 279 to 291; `src/cluster/spawned.rs`, lines 134
to 147). A round waits for every node to publish anew in 25 ms sleeps for
up to 2 s (`src/cluster.rs`, lines 195 to 207; `cluster/spawned.rs`,
lines 107 to 117), and a child's exit is asked every 100 ms
(`src/served.rs`, lines 189 to 200). In a brutal roll a slow node is
killed before it writes its audit record of the stop, and every round in
which nothing changed costs 2 s.

Needed: a node told to stop through what it already reads, its console
input or a signal, and a publication waited on through the directory
watch the operate surfaces use, never a sleep.

Size: small to medium, a day.

## 344. Memory or work taken on a sender's word before its bytes

**At GA:** required. A few bytes from a client, a received file or a
server Xmip logs into make a node hold gigabytes or a thread spin for an
hour, where BizTalk's and MuleSoft's adapters bound what they take.

Found 2026-12-06 by the estate code review:

- An HTTP chunked body grows its buffer to the size line's claim before a
  byte of the chunk arrives (`module/core/library/net/src/http/body.rs`,
  lines 137 to 140): a size line claiming 64 MiB and some fifty bytes
  cost 64 MiB of zeroed memory a connection. `net::read::exact`
  (`net/src/read.rs`, lines 151 to 174) reads as the bytes arrive and is
  unused beside it; the syslog octet count was moved onto it in this
  landing.
- The `rpgp` Preparation Step decompresses an OpenPGP message with no
  ceiling and no ratio
  (`module/core/capability/prepare/rpgp/src/lib.rs`, lines 157 to 161),
  though the prepare capability holds every other decompression to both
  (`prepare/.src/limit.rs`): a compressed kilobyte inflates to what memory
  allows.
- An Avro object container's block count is the sender's and is walked as
  given (`module/core/capability/contract/avro/src/container.rs`, lines
  114 to 128): under a `"null"` schema each datum is zero bytes, so a
  count of `i64::MAX` holds the validating thread for good; `start + size`
  is added unchecked beside it (line 120).
- A SCRAM client hashes its password with whatever iteration count the
  server names above the floor, up to `u32::MAX`
  (`module/core/capability/authenticate/scram/src/client.rs`, lines 96 to
  105): a hostile or mistaken server pins a send's thread for about an
  hour.

Needed: each count bounded before it is trusted: the chunk read through
`read::exact`, the OpenPGP output through the prepare capability's limit,
the container's count by the bytes left, the iteration count by a ceiling
the Location may raise; and a test of each hostile input.

Size: small to medium, a day.

## 345. Frames and lines gathered without a bound

**At GA:** required. A peer that never sends a message's last segment,
its delimiter or the end of a listing has a node gather what it sends
until memory runs out: one misbehaving device or server takes a node down.

Found 2026-12-06 by the estate code review: a multi-frame message is
appended to for the whole turn with no `ceiling::within`: a DNP3 fragment
(`module/core/capability/transport/dnp3/src/outstation.rs`, line 95), a
COTP message (`cotp/src/connection.rs`, line 238), a DICOM command
(`dicom/src/data_set.rs`, line 96), a KNX tunnel's telegrams from any UDP
peer (`knx/src/interface.rs`, lines 108 to 115) and PROFINET's cycles,
whose deadline is looked at only while none arrives
(`profinet/src/lib.rs`, lines 212 to 234). A serial line's delimited and
SLIP frames are read with `read_until`, which gathers to the delimiter or
the line's end before `MAX_FRAME` is looked at
(`serial/src/framing.rs`, lines 124 to 139 and 148 to 165). FTP reads its
`MLSD` and `NLST` listings with `BufReader::lines`, a line without a
bound (`ftp/src/client.rs`, lines 203 to 205 and 234 to 236), where
`net::read::line` replaced it elsewhere. And a Work Process unit's answer
room grows to whatever length the module says it wrote, with no ceiling
(`module/platform/runtime/src/ffi/loaded_work_process.rs`, lines 143 to
171).

*Narrowed 2026-12-09* (the transport redo, problems 651 and 654): DICOM's
command set is gathered within `net::MAX_BODY` (`dicom/src/data_set.rs`,
line 97), and PROFINET's wait for cycles ends at its deadline on a busy
link (`profinet/src/lib.rs`,
`a_busy_link_ends_identify_and_a_wait_for_cycles_at_the_deadline`), its
cycles gathered without a ceiling until then.

Needed: every gathering bounded as it grows, by `net::MAX_BODY` or the
technology's own ceiling, through `ceiling::within`; the serial reads and
the FTP listing through `net::read`'s bounded reads; a unit's answer
bounded by the node's ceiling.

Size: small to medium, a day.

## 346. Fragments put together without checking the Message is whole

**At GA:** required. A Stream that arrives in fragments may reach its
Subscriptions with another sender's pieces in it, a hole of zeros or its
middle missing, and is processed as whole: a corrupted reading or order
delivered as a good one.

Found 2026-12-06 by the estate code review:

- DDS keeps one reassembly a read, keyed by the sample's sequence number
  alone and counting bytes, never which fragments came
  (`module/core/capability/transport/dds/src/lib.rs`, line 169;
  `dds/src/rtps.rs`, lines 334 to 354): two writers' samples of one
  sequence number merge, and a duplicated UDP fragment completes a sample
  with a hole of zeros.
- LoRaWAN, KNX and HART put a Stream together from fragments flagged first
  and last, with no sequence number and no total length
  (`lorawan/src/fragment.rs`, lines 74 to 82; `knx/src/interface.rs`,
  lines 108 to 117; `hart/src/device.rs`, lines 186 to 190): a lost
  middle fragment yields a shorter Stream taken as whole.
- Wireless M-Bus hands on what it gathered as a whole Stream when the air
  goes quiet before the last telegram (`wireless-m-bus/src/lib.rs`, lines
  194 to 205), and takes each telegram's address as the sender's, so two
  meters' telegrams can join.

*Narrowed 2026-12-09* (the transport redo, problem 652): DDS counts the
fragments that came, so a repeated one counts once, and refuses a
fragment numbered 0 (`dds/src/rtps.rs`,
`a_sample_is_whole_only_when_each_fragment_arrived`); its reassembly is
still keyed by the sequence number alone. Found the same day: Thread
counts bytes as DDS did
(`module/core/capability/transport/thread/src/datagram.rs`,
`Reassembly::place`, lines 251 to 268), so a repeated or overlapping
fragment completes a datagram with a hole, which its checksum then
refuses: a retry, never a wrong delivery.

Needed: each fragment's index and the total carried, in the protocol's
own field where it has one (DDS's fragment number and sample size), and
the reassembly keyed by its sender, refusing a gap or a repeat; a Stream
cut by a timeout failed, never taken; the first-and-last chunking written
once in the transport capability for the technologies that use it.

Size: medium, two days.

## 347. A send counted delivered before the far end keeps it

**At GA:** required. BizTalk counts a message sent when the broker or the
database holds it durably; Xmip counts it so when a broker holds it in
memory or a row is not committed, so a broker's restart or a session's end
loses Messages Xmip reported delivered.

Found 2026-12-06 by the estate code review:

- AMQP publishes a Message transient, delivery mode 1
  (`module/core/capability/transport/amqp/src/lib.rs`, line 267): the
  broker's confirm says it took it, not that it is on disk, though Xmip's
  own Events go persistent (`amqp/src/event_wire.rs`, line 178).
- ActiveMQ's STOMP `SEND` carries no `persistent:true` header
  (`activemq/src/client.rs`, lines 104 to 115), so the receipt is for a
  message the broker keeps in memory.
- IBM MQ's message descriptor asks for the queue's default persistence
  (`ibm-mq/src/descriptor.rs`, line 144), and a queue's default is not
  persistent unless its owner made it so.
- MariaDB and MySQL run an insert and neither commit nor ask whether the
  session is in autocommit (`mariadb/src/lib.rs`, lines 234 to 237;
  `mysql/src/lib.rs`, line 221): a server or user set to `autocommit=0`
  rolls the row back when the session ends, and an `accept` statement run
  so is never committed, so its row is received again.
- Redis Streams counts an `XADD` sent on its answer
  (`redis-streams/src/client.rs`, lines 79 to 86), before the server has
  it in its append-only file or on a replica.

Needed: persistence asked for on every broker send, with a setting that
turns it off by name; every SQL send and `accept` committed, or the
session's autocommit confirmed at login; Redis's durability a Location's
choice (`WAIT` for replicas); each held by a test of the far end
restarted.

Size: small to medium, a day.

## 348. A name or payload a sender chose reaches a protocol's commands

**At GA:** required. Text that arrives with a Message, a file name another
system chose, a value in a URL template, the body of a mail, is written
into a protocol's command or path unchecked, so whoever chooses it can
make Xmip delete a file, send another mail or call another resource on
its own logged-in session.

Found 2026-12-06 by the estate code review:

- FTP writes a file name into `RNTO`, `DELE` and the others as
  `{command}\r\n` (`module/core/capability/transport/ftp/src/placing.rs`,
  lines 62 to 70; `ftp/src/client.rs`, lines 130 to 133), and the
  capability's name check refuses only `/`, `\` and `:`
  (`module/core/capability/transport/.src/file_name.rs`, lines 141 to
  147). A name received from a file system that allows CR and LF, or from
  an SFTP server's listing, such as `a\r\nDELE orders.edi`, deletes
  `orders.edi` on the target. Problem 287 fixed the same for HTTP's
  writer alone.
- SMTP's dot-stuffing doubles a period only after CR LF
  (`.src/stuffed.rs`, lines 79 to 89, as `smtp/src/client.rs`, line 163,
  writes the DATA): a body holding a bare LF, then `.` and CR LF and
  `MAIL FROM:…`, ends the message early at a server that takes a bare LF
  for a line's end (RFC 5321 section 4.5.2), and the rest is read as
  commands on Xmip's authenticated session.
- The HTTP API Logic technology fills a path template with query values
  as they are (`module/core/capability/logic/http-api/src/lib.rs`, lines
  123 to 129): a value `../../admin` changes the resource called.
- An object store archive keeps an item's identifier as its key, `..`
  segments and all (`module/core/operation/archive/.src/named.rs`, lines
  69 to 75).
- MSMQ composes every message under one fixed MIME boundary
  (`msmq/src/lib.rs`, line 96), which a payload may hold.

Needed: one rule in the transport capability that refuses CR, LF and NUL
in anything written into a line protocol's command, the file name check
holding it for the whole file family; stuffing that takes a bare LF for a
line's end, or SMTP refusing a bare LF in DATA; a template's values
percent-encoded as path segments; `..` segments refused in a key; and a
boundary drawn anew for each message.

Size: small to medium, a day.

## 349. A receive's listing read in part, or a folder taken for a file

**At GA:** required. A drop location with more files than one listing
answer, a subfolder in it or a file with an unusual name stops a Receive
Location, or leaves files never received and never said: what a BizTalk
file or FTP adapter user expects to work.

Found 2026-12-06 by the estate code review:

- The object store receives read a listing's first page alone, with no
  continuation token: S3
  (`module/core/capability/transport/aws-s3/src/client.rs`, lines 95 to
  100), Azure Blob (`azure-blob/src/client.rs`, line 89) and Cloud
  Storage (`google-cloud-storage/src/client.rs`, line 83). Objects refused
  and left, and claim objects, fill the page, so newer objects past it
  are never received.
- NFS refuses a directory longer than one `READDIR` reply
  (`nfs/src/procedure.rs`, lines 377 to 395), so the Location fails for
  good once its directory grows past one. SMB asks for one
  `QUERY_DIRECTORY` answer of 64 KiB (`smb/src/client.rs`, lines 249 to
  262; `smb/src/directory.rs`, line 80) and never for the rest.
- FTP stops its listing at the first name that is not UTF-8
  (`ftp/src/client.rs`, lines 203 to 205 and 234 to 236, `map_while`):
  every name after it is never received, and nothing says so. SFTP fails
  the whole listing on one such name (`sftp/src/subsystem.rs`, lines 335
  to 345 and 392 to 395).
- SMB and SFTP take a subdirectory for a file: SMB reads no entry's
  attributes (`smb/src/directory.rs`, lines 133 to 156) and may delete an
  empty subdirectory as a file accepted; SFTP reads past the permissions
  that say directory (`sftp/src/subsystem.rs`, line 361), so its claim
  renames the folder back and forth (`sftp/src/site.rs`, line 147).

Needed: each listing followed to its end, continuation tokens and further
`READDIR` and `QUERY_DIRECTORY` calls; a name that is not UTF-8 passed
over and said, never ending the listing; directories left out by their
attributes; each held by a test of a listing longer than one answer, a
subfolder and such a name.

Size: medium, two days.

## 350. SMB, NFS and POP3 receive without a claim or a stability check

**At GA:** required. Two nodes polling one share both take the same file,
and a file still being written is taken half and deleted: BizTalk users
run several hosts on one share and expect each file once, and whole.

Found 2026-12-06 by the estate code review: the file family's claim and
stability check (ADR-0024, amendments 2026-09-26 and 2026-10-13) are
built for file, FTP, FTPS and SFTP. SMB and NFS list and hand on every
file as it lies, with no claim
(`module/core/capability/transport/smb/src/lib.rs`, lines 298 to 319;
`nfs/src/lib.rs`, lines 243 to 280), so a file a producer is still
writing is read as far as it got and removed on `Accepted`, and two
nodes each read and remove it. POP3 holds the server's maildrop lock for
one session and nothing beyond it (`pop3/src/lib.rs`, lines 63 to 121):
a session cut after its Messages were written to the Ledger and before
`QUIT` commits no delete, so the next session, on any node, takes them
again. ADR-0024's amendment of 2026-10-13 records each as the next step,
and no problem held it.

Needed: SMB and NFS onto the file family's claim through `ClaimSite`, as
SFTP is; POP3's accepted messages remembered through Xmip Storage until
their delete is committed.

Size: medium, two to three days.

## 351. SMB and NFS are proven only against Xmip's own far ends

**At GA:** required. Against a Windows file server or a NAS, an SMB or
NFS Location may fail where Xmip's own far end succeeds, and a BizTalk
user's shares are Windows servers and NAS appliances.

Found 2026-12-06 by the estate code review: the SMB client discards the
negotiate answer (`module/core/capability/transport/smb/src/client.rs`,
lines 89 to 93) and reads and writes 1 MiB a request (line 31) whatever
the server's `MaxReadSize` and `MaxWriteSize`, asking no credits for it;
and it takes the first answer to a request as final (lines 295 to 314),
where a server answers a slow operation first with an interim
`STATUS_PENDING`. NFS creates a file `UNCHECKED` with no size set
(`nfs/src/procedure.rs`, lines 115 to 124), so writing over a file that
is there keeps its old tail past what was written; and it asks the mount
protocol on the NFS port alone, never the portmapper
(`nfs/src/client.rs`, lines 1 to 8 and 202), where most servers run
`mountd` on a port of its own. Each was proven against Xmip's own far
end, which does as Xmip asks.

Needed: the negotiated sizes and credits kept, an interim answer waited
past; a `GUARDED` creation, or the size set to zero; the portmapper
asked; and a System Test against Samba and a Linux NFS server.

Size: medium, two to three days.

## 352. ISO-TP keeps its own pace and takes a first frame of any length

**At GA:** after GA. ISO-TP carries diagnostics over CAN, which BizTalk
and MuleSoft users rarely move; an ECU that paces otherwise can wait.

Found 2026-12-06 by the estate code review: a sender reads the receiver's
flow control and drops its block size and minimum separation time
(`module/core/capability/transport/iso-tp/src/lib.rs`, lines 275 to
279), then paces its consecutive frames by its own receive settings
(lines 194 to 227): a real ECU asking for a smaller block or a longer
separation overflows or times out. A receiver answers a first frame with
Continue without comparing its length to its ceiling (lines 232 to 258),
so an escaped first frame claiming up to 4 GiB is let go on.

Needed: the flow control's block size and separation obeyed as the
receiver sent them; a first frame over `ceiling()` answered with
Overflow.

Size: small, half a day.

## 353. CoAP remembers its last 64 answers whatever their age

**At GA:** after GA. A CoAP client retransmitting a confirmable request
after more than 64 others has it received twice; CoAP traffic is rare
among moving users, and the Message is duplicated, never lost.

Found 2026-12-06 by the estate code review: a CoAP Receive Location's
de-duplication keeps its last 64 answers
(`module/core/capability/transport/coap/src/receiving.rs`, lines 38 and
63), not those within the exchange lifetime RFC 7252 section 4.8.2 sets,
247 s: above some 32 confirmable requests a second, a retransmission
arrives after its answer was let go.

Needed: answers kept by message id and endpoint for the exchange
lifetime, bounded in number by what that rate allows.

Size: small, half a day.

## 354. A lease a receive holds is never extended

**At GA:** after GA. A Message whose receive cycle outlasts its queue's
lease is delivered again by SQS, Service Bus or Pub/Sub; the user sees it
twice, never loses it, and a cycle seldom outlasts the default lease.

Found 2026-12-06 by the estate code review: SQS's visibility timeout and
Pub/Sub's acknowledgement deadline are changed only to zero, to give a
message back on a refusal
(`module/core/capability/transport/aws-sqs/src/client.rs`, lines 172 to
183; `google-pub-sub/src/client.rs`, lines 133 to 136), and Service Bus's
peek-lock is never renewed (`azure-service-bus/src/lib.rs`, lines 8 to
12): none is extended while a cycle runs, and Pub/Sub ignores an
acknowledgement that comes after its deadline.

Needed: each lease renewed while the cycle that holds it runs, at a
fraction of its length, as the runtime renews a Journey's claim.

Size: small to medium, a day.

## 355. FTP and object store receives keep no file name

**At GA:** required. A file received over FTP, or an object from S3, Blob
Storage or Cloud Storage, relayed to a file Send Location is named by its
Message's identifier rather than the name it arrived under, which
BizTalk's `%SourceFileName%` keeps; a system downstream that reads the
name finds another.

Found 2026-12-06 by the estate code review: the file transport and SFTP
observe a received file's name as `file.name`
(`module/core/capability/transport/file/src/lib.rs`, line 154;
`sftp/src/connection.rs`, line 161), which every file family Send
Location names what it writes by
(`module/core/capability/transport/.src/file_name.rs`, lines 123 to
140). FTP's arrival (`ftp/src/control.rs`, lines 87 to 101) and the
object stores' (`.src/listed/claims.rs`, lines 166 to 180) observe none,
so the send falls back to its `name` pattern or the identifier.

Needed: each arrival observing its name as listed, once for the object
stores in `listed::claims`, with a relay test of each.

Size: small, half a day.

## 356. Logins checked beside `net::login::Check`

**At GA:** required. A login Xmip checks tells an attacker which user names
exist, or compares a password its own way, where problem 59 made one
check for SSH and FTP.

Found 2026-12-06 by the estate code review: DB2's far end compares the
password with `!=` and answers an unknown user, code `0x13`, apart from a
wrong password, `0x0F`
(`module/core/capability/transport/db2/src/admission.rs`, lines 53 to
73), and ActiveMQ's STOMP far end checks the user and password itself
(`activemq/src/session.rs`, lines 86 to 101), both beside the one check
a server is handed (`module/core/library/net/src/login.rs`, lines 1 to
15 and 59). And SCRAM's server answers an unknown user with the store's
iteration count, 600,000 by default
(`module/core/capability/authenticate/.src/store.rs`, lines 40 and 219),
and a known user with its verifier's own
(`authenticate/scram/src/server.rs`, lines 145 to 153): a user imported
with 4,096 iterations, as Kafka and PostgreSQL keep them, is told from an
unknown one by the count alone.

Needed: every login Xmip checks through `net::login::Check`; the decoy's
count drawn from the counts the store holds.

Size: small, half a day.

## 357. A pooled receive waits for most of its room, or for good

**At GA:** required. An MQTT, NATS or RabbitMQ Location configured as its
README shows holds a lone message until another arrives or the broker
closes, and a node's stop waits on it: a BizTalk user expects a message on
a quiet topic to be processed at once.

Found 2026-12-06 by the estate code review: a kept subscription's receive
reads delivery after delivery until it has as many as the room the
runtime offers, or nothing comes within the session's timeout
(`module/core/capability/transport/.src/pool.rs`, lines 239 to 272,
`delivered`; NATS JetStream's fetch the same), and the runtime offers the
whole room it has (`module/platform/runtime/src/receiving.rs`, lines 184
to 192). MQTT's, NATS's and RabbitMQ's `timeout` is unset by default
(`mqtt/src/declaration.rs`, lines 45 to 49), so the read after the last
message waits for good; with a timeout set, every receive that finds
fewer than its room costs the whole timeout.

Needed: what has arrived handed on once the next read would wait, through
a read that does not block or a wait the millisecond rule allows, and a
stop that ends the wait.

Size: small to medium, a day.

## 358. LoRaWAN frame counters live in memory

**At GA:** after GA. LoRaWAN is new ground for BizTalk and MuleSoft
users; after a restart a node may take a recorded uplink again, and its
downlinks are discarded for a while.

Found 2026-12-06 by the estate code review: a LoRaWAN network server's
uplink and downlink frame counters are held in the node process alone
(`module/core/capability/transport/lorawan/src/server.rs`, lines 48 to
59). After a restart an uplink recorded earlier is taken as new, the
check that refuses a replay starting from nothing, and the downlink
counter starts at zero, so the device discards every downlink until the
count passes its own, while each send reports success.

The review of 2026-12-25 found it unchanged: a recorded uplink is accepted
after a restart.

- **A. Both counters kept in Xmip Storage** per device session, written
  before a frame goes out or is handed on.
- **B. Counters written ahead in steps**, one write reserving many frames; a
  restart skips the rest of a step.
- **C. A new session after a restart**, which needs the device to join again.

**Lean:** A, and B where a write for each frame costs too much.

Size: small, half a day.

## 359. One MQTT client identifier shared by every connection

**At GA:** required. Two nodes running one MQTT Receive Location, or one
node opening a second connection for it, present one client identifier,
and the broker drops the earlier connection each time the other connects:
the Location connects and is dropped in turn while messages wait.

Found 2026-12-06 by the estate code review: where `client_id` is not set,
the identifier is derived from the broker address and the topic alone,
the same on every node and across restarts by design
(`module/core/capability/transport/mqtt/src/client_id.rs`, lines 11 to
19 and 39 to 50), and every connection the pool opens for the Location
presents it. A broker closes the connection holding an identifier when
another presents it (MQTT 3.1.1 section 3.1.4).

Needed: an identifier for each connection, the session kept for a
Receive Location's subscription held by one node at a time, or several
nodes on one topic through MQTT 5's shared subscriptions
(`$share/<group>/<topic>`).

Size: small to medium, a day.

## 360. A panic on a number or byte a peer or a file chooses

**At GA:** required. A value a peer, a file or a far end chooses ends a
node's thread in a panic, an abort where the build checks overflow, as the
`measured` build the System Tests and the demo run does: a moving user's
node must turn such input away in words.

Found 2026-12-06 by the estate code review:

- A certificate time of `1é010100000Z`, thirteen bytes, is sliced inside
  the `é` (`module/core/library/tls/src/certificate/part.rs`, lines 110 to
  116); it is read where a certificate's possession is proved and where
  provisioning imports one.
- The Parquet archive panics on an item over 2 GiB, more than its
  `BinaryArray`'s offsets hold
  (`module/core/operation/archive/parquet/src/lib.rs`, line 160), and
  indexes a restored file's columns and first row unchecked (lines 168 to
  195), so a foreign or an empty file panics.
- The cluster's Event delivery adds a peer's missed count to its own
  unchecked (`module/platform/cluster/src/delivery/queue.rs`, lines 77 to
  79, from `sync/link/carriers.rs`, lines 169 to 174): a count near
  `u64::MAX` panics the reading thread, the link stays made, and Events
  stop without a word.
- Storage standbys sum a peer's write numbers unchecked
  (`module/platform/persist/.src/storage/standby/shipped.rs`, lines 43 to
  45; `standby/followers.rs`, lines 154 to 157) and take one from each
  (`standby/served.rs`, line 160); a listed Storage node's certificate is
  needed to send them.
- SECS/GEM answers function 255 with function `255 + 1`
  (`module/core/capability/transport/secs-gem/src/hsms.rs`, line 122).
- A watched file's time in nanoseconds is multiplied unchecked
  (`module/platform/runtime/src/directory_watch.rs`, lines 85 and 86),
  which overflows for a time past the year 2554, as a file's time may be
  set.

*Narrowed 2026-12-09* (the transport redo, problem 647): SECS/GEM refuses
in words to reply to function 255, which has no function above it
(`secs-gem/src/hsms.rs`, line 126).

Needed: checked or saturating arithmetic and a refusal in words for each,
`get` for every slice and index; a time's text refused where it is not
ASCII; and a test of each input.

Size: small, a day.

## 361. A claimed file whose turn could not be dropped is stranded

**At GA:** after GA. A file the claim renamed and could not finish with
lies under its claimed name until its node starts again; it is received
then, never lost.

Found 2026-12-06 by the estate code review: the claim renames a file to
its claimed name, then drops its turn, and where the rename succeeded and
the drop failed it answers the drop's error
(`module/core/capability/transport/.src/claim/claimant.rs`, lines 130 to
140). The receive fails, the renamed file is handed to nobody, and the
turn left behind keeps every newer file of the same name from being taken
until the node's recovery at its next start.

Needed: a rename that succeeded handed on whatever the drop answered, and
the turn dropped again at the next listing.

Size: small, half a day.

## 362. A receive with no timeout blocks in accept on macOS

**At GA:** after GA. On macOS a listening Location with no `timeout` can
stop serving its open connections until the next client connects; Linux
and Windows keep a reset connection in the queue, and a timeout set
avoids it.

Found 2026-12-06 by the estate code review: with no timeout, a listening
receive waits for readiness and then accepts blocking
(`module/core/capability/transport/.src/serving/wait.rs`, lines 74 to
81; `.src/socket.rs`, lines 220 to 230). A client that resets between the
two leaves macOS's accept queue empty, and the blocking accept waits for
the next connection while the data on its open connections waits too.

Needed: the accept after readiness never blocking, a `WouldBlock` another
wait, as the timed path already has it (`socket.rs`, lines 231 to 239).

Size: small, half a day.

## 363. Transport details: J1939, S7, named pipes, SQL rows, a pool's retry

**At GA:** after GA. Each is narrow, a technology seldom moved, a size
seldom reached or a duplicate in a rare failure, and none loses a Message
in the cases a moving user meets first.

Found 2026-12-06 by the estate code review:

- J1939: a send whose clear-to-send comes after the timeout fails for
  good, a permanent `protocol_error`, where the next attempt would
  succeed (`module/core/capability/transport/j1939/src/lib.rs`, lines 320
  to 331).
- S7: an address's bit offset is written in three bytes
  (`s7comm/src/item.rs`, lines 141 to 158), so a byte offset of 2 MiB or
  more loses its high bits and reads or writes elsewhere, without a word.
- Named pipes: on Unix a FIFO joins two writers that overlap into one
  Stream (`named-pipe/src/lib.rs`, lines 326 to 328), so two sends to one
  pipe at once arrive as one.
- SQL: a receive reads every row its query returns, then takes as many as
  there is room for (`.src/sql/accept.rs`, lines 81 to 116;
  `.src/sql/sql_transport.rs`, lines 306 to 309): a table of a million
  rows is read whole at every poll.
- The pool: an exchange that fails on a kept session is run again on a
  new one whatever the failure (`.src/pool.rs`, lines 105 to 116), so a
  permanent refusal is asked twice, and a send the far end took before it
  failed to answer is sent twice.

*Narrowed 2026-12-09* (the transport redo, problem 648): S7 refuses a
start or a count past what its field holds (`s7comm/src/item.rs`,
`a_start_or_a_count_past_what_its_field_holds_is_refused_not_cut`).

Needed: J1939's late clear-to-send retryable; S7's offset refused past
what the pointer carries; a FIFO send written whole under `PIPE_BUF` or
one writer at a time; the SQL query limited to the room (`LIMIT`,
`FETCH FIRST`); the pool going again on a new session only for a failure
that says the session broke.

Size: small to medium, a day.

## 365. The ACME service's own certificate is never renewed

**At GA:** required. A cluster whose authority runs longer than one
certificate's lifetime without a restart stops renewing every node's
certificate, and a moving user meets nodes refusing each other weeks after
the install.

Found 2026-12-06 by the estate code review: `Serving::start` issues the
ACME server's TLS certificate once, as it starts, for the lifetime its
policy gives every certificate, and the server configuration it builds
holds it for as long as the server runs
(`module/core/capability/provision/internal-ca/src/server.rs`, lines 45 to
59). Nothing issues it again: once it ends, every node's renewal fails its
handshake with the authority until the authority's process restarts, and
the nodes' own certificates then run out one after the other. Needed: the
server's certificate renewed as a node renews its own, the TLS
configuration swapped under the listener without a restart; a test on a
Clock moved past the lifetime.

Size: small to medium, a day.

## 366. The Prometheus listener serves one connection at a time

**At GA:** required. One slow or silent client holds a node's metrics, and
its stop, for as long as it likes, which a moving user's security review
rejects as it rejects the web host's listener (problem 254).

*The ACME and revocation list listeners resolved 2026-12-06:* both answer
through `acme::Listening`, which takes its connections by `net::accepting`,
each on a thread of its own, at most 64 at once, each bounded whole to ten
seconds from the moment it is taken (`tls::bounded::deadline`,
`handshaken_by`, `Bounded`, `Exchange`), so an http-01 check stalls only
the connection that asked it. The Prometheus endpoint below is what is
left.

Found 2026-12-06 by the estate code review: the ACME server and the
authority's plain-HTTP publication of its revocation list each answer
their connections on one thread, one after the other
(`module/core/capability/provision/acme/src/listening.rs`, lines 58 to 69;
`module/core/capability/provision/internal-ca/src/server.rs`, lines 97 to
111 and 151 to 165), each connection bounded read by read, ten seconds a
read (`PATIENCE`, line 22), so a client sending a byte every nine seconds
holds the thread without end. The http-01 check the authority makes of a
name runs on that same thread, inside the request
(`internal-ca/src/orders.rs`, line 106; `internal-ca/src/validation.rs`,
lines 29 to 49), up to ten seconds to connect, so one slow challenge
stalls every other node's order. The Prometheus scrape endpoint, not yet
linked into the service (problem 25), is the same: one thread answers
scrapes in turn, each bounded read by read
(`module/core/operation/observe/prometheus/src/scrape.rs`, lines 130 to
164), with an accept loop of its own that sleeps 10 ms after a refused
accept, and a wake connection bounded at a second to stop it (lines 96 to
119), beside `net::accepting`, which the estate's other listeners use; a
trickling client blocks every scrape and the endpoint's close, so a node's
stop waits on it. Needed: each served as the estate's other listeners are,
through `net::accepting`, a connection on a thread of its own up to a
count, each bounded whole as `tls::bounded` bounds a handshake; the http-01
check off the listener's thread.

Size: medium, one to two days.

## 367. A waiting transport's receive rests not at all after a failure it may mend

**At GA:** required. With its broker down, a Receive Location on any
transport whose receive waits by itself reconnects in a tight loop and
spends a whole processor core until the broker is back, where BizTalk and
MuleSoft back off.

Found 2026-12-06 by the estate code review: the rest before a Location's
next receive is zero for a transport whose receive waits by itself,
whatever ended the last receive, a failure included
(`module/core/capability/schedule/src/pace.rs`, lines 92 to 106,
`(_, Asking::Waits) => return Duration::ZERO`), and the runtime takes that
rest after every receive (`module/platform/runtime/src/receiving.rs`, lines
203 to 219). The reasoning holds for a wait that ran out, which such a
transport tells as a failure asking again may mend; but a refused
connection is one too (`module/core/capability/transport/.src/error.rs`,
line 65), so a broker refusing connections is asked again at once, without
end, and the Location's backoff (`RECEIVE_BACKOFF`) is never taken.
Needed: a waiting receive's wait that ran out told apart from a failure,
and the backoff taken after a failure, doubling to its most; a test that a
refused connection rests its backoff.

Size: small, half a day.

## 368. A Work Process flow's turn that never finishes

**At GA:** required. A designed Work Process whose catch-all error boundary
leads back into its own scope spins a processor for good, and one whose
forked branches meet at one timer never ends, where a BizTalk
orchestration of the same shape completes or fails.

Found 2026-12-06 by the estate code review: past `MOST_STEPS`, a turn
throws its loop error at the flow that ran too long
(`module/core/capability/process/.src/flow/turn.rs`, lines 187 to 199).
Caught by a catch-all boundary whose catch leads back into the same scope,
the scope is interrupted and one flow added at the catch
(`.src/flow/turn/scopes.rs`, lines 42 to 56), which is ready at once,
passes the bound at its first step and is thrown again: the loop never
ends and the turn's thread spins. Nothing refuses a catch that leads into
its own scope as the program is compiled. And a timer step holds one timer
for its node: a second flow reaching a timer while another waits there
starts none (`scopes.rs`, lines 115 to 118), and the timer, once due, moves
only the first flow standing at it (`turn.rs`, lines 162 to 173), so with
two branches of a fork through one intermediate timer the second waits for
good, the Join after it never completes and the Instance never ends.
Needed: the loop error thrown past the scope that caught it, or a catch
leading into its own scope refused as the program is compiled; every flow
at a timer woken by it; a test of each shape.

Size: small to medium, a day.

## 369. A token, password or key presented over a channel in the clear

**At GA:** required. A Send Location addressed `http://` sends a Party's
bearer token, password or API key where anyone on the path can read it,
which a moving user's security review refuses, and RFC 6750 forbids for a
bearer token.

Found 2026-12-06 by the estate code review: the bearer, basic and API key
presenters are handed the channel the transport speaks and never read it
(`module/core/capability/authenticate/bearer/src/present.rs`, lines 31 to
42; `authenticate/basic/src/present.rs` and
`authenticate/api-key/src/present.rs`, line 35, `_channel`), so a token, a
password or a key goes out over plain HTTP as it would over TLS; Azure's
Shared Access Signature presenter makes its token whatever protects the
channel too (`authenticate/azure-sas/src/present.rs`, lines 9 to 11 and
40). The password presenter refuses a clear channel
(`authenticate/password/src/present.rs`, lines 53 and 54,
`clear_refused`), the rule the others lack (RFC 6750 section 5.3). The
Google Cloud Storage archive takes its authorization already said and
sends it to whatever endpoint it is given, `http://` included, with no
channel asked at all
(`module/core/operation/archive/google-cloud-storage/src/lib.rs`, lines 47
to 65 and 83 to 94; its token's lifetime is problem 213, its identity
problem 286). Needed: each presenter whose secret travels as it is held
refusing a clear channel by `clear_refused`, as the password presenter
does, and the archive's endpoint judged as a channel; a test of each.

Size: small, half a day.

## 370. A read-only SQL contract passes a statement that writes

**At GA:** required. A Location or Send Port whose contract says its SQL is
read-only lets through a statement that deletes or drops, so a moving user
relying on it as a guard, as on a read-only database role, loses data.

Found 2026-12-06 by the estate code review: a statement beginning with
`WITH` is classed by the first `SELECT`, `INSERT`, `UPDATE`, `DELETE`,
`MERGE` or `VALUES` at parenthesis depth zero after it
(`module/core/capability/contract/sql/src/statement.rs`, lines 189 to 226),
so `WITH d AS (DELETE FROM orders RETURNING *) SELECT * FROM d`, whose
`DELETE` stands inside the parentheses, is classed a `SELECT` and passes as
read-only, on PostgreSQL a write. And the lexer drops every `/* */` comment
(`contract/sql/src/lexer.rs`, line 84), MySQL's and MariaDB's executable
`/*! ... */` among them, so `SELECT 1; /*!50000 DROP TABLE orders */` reads
as a `SELECT` and nothing, where those servers run the `DROP`. Needed: a
common table expression's bodies classed too, a statement read-only only
where all of them are; an executable comment read as the statement it
holds, or refused where a contract names a class; a test of each.

Size: small, half a day.

## 371. A Cedar policy that errors is skipped on Allow

**At GA:** required. A Cedar `forbid` that fails to evaluate, on an
attribute the request lacks say, lets through what it was written to stop,
where a moving user's policy review expects an authorization that cannot
decide to refuse.

Found 2026-12-06 by the estate code review: the Cedar authorizer answers
Allowed whenever Cedar's decision is Allow, before it reads the
evaluation's errors (`module/core/capability/authorize/cedar/src/lib.rs`,
lines 69 to 72); the errors are read only where the decision is Deny and
no policy forbade (lines 93 to 99). Cedar skips a policy whose evaluation
errors, so a `forbid` that errors on one request leaves a `permit` to
decide it, and the request is allowed. Needed: any evaluation error
refusing the attempt, naming the policy and its error, whatever the
decision; a test of a `forbid` that reads an attribute the request lacks.

Size: small, a few hours.

## 372. Two processes creating the keychain's key at once lose a store

**At GA:** after GA. On the Mac the window is two node processes started
for the first time at the same moment under one account; a moving user
starts one node a machine, and on Windows or Linux first.

Found 2026-12-06 by the estate code review: the keychain key store's
`create` reads whether the key-encryption key exists and then writes it
with `set_generic_password`
(`module/core/capability/secret/keychain/src/lib.rs`, lines 64 to 75),
which replaces an item that exists. Two processes that each find none each
make a key, the second's replacing the first's, and what the first sealed
under its key cannot be opened again. Needed: the item added so that one
already there is refused, the Security framework's add rather than its
set, and the process that lost reading the key that won; a test of two
creates at once.

Size: small, a few hours on the Mac.

## 373. A guard refused before its attempt strands the guards before it

**At GA:** after GA. No node runs the bulkhead or the circuit breaker yet
(problem 399), so no moving user meets a stranded slot or trial.

Found 2026-12-06 by the estate code review: `resilience::execute` asks the
guards before an attempt in order and returns at the first that refuses or
falls back (`module/core/capability/resilience/.src/guard.rs`, lines 94 to
100 and 124 to 134), and asks none after the attempt that never happens.
What a guard ahead of it took is never given back: the bulkhead's slot, so
a refusal behind a bulkhead holds one of its slots for good, which the
bulkhead's own documentation answers by asking to be put last
(`resilience/bulkhead/src/lib.rs`, lines 10 to 17); and a half-open circuit
breaker's trial, marked in flight before the attempt
(`resilience/circuit-breaker/src/lib.rs`, lines 117 to 123), so the
breaker refuses every attempt after it as a trial in flight. And `execute`
waits a guard's delay by `thread::sleep` (`guard.rs`, lines 97 and 113).
Needed: every guard asked before an attempt that did not happen told so,
in reverse order, a bulkhead giving back its slot and a breaker its trial,
so the order is no longer the configuration's to get right; a test of a
refusal behind each.

Size: small, half a day.

## 374. The authorize modules read evidence each its own way

**At GA:** required. A policy written over an identity's evidence decides
one way under attribute-based rules and another under Cedar or OPA, and a
claim or Location rule admits more than it says, so a moving user's
authorization does not mean what its configuration reads.

Found 2026-12-06 by the estate code review: evidence holding several
values under one name, a token's groups say, is read in three ways.
Attribute-based authorization takes the first value found across every
identity the caller holds
(`module/core/capability/authorize/abac/src/attribute.rs`, lines 169 to
171); Cedar and OPA take the first value under the name and no other
(`authorize/cedar/src/request.rs`, lines 119 to 126;
`authorize/opa/src/input.rs`, lines 50 to 57), one function written twice,
so a policy asking whether a group is among the caller's sees only the
first. The claim authorizer allows every Message where its policy requires
nothing (`authorize/claim/src/lib.rs`, lines 157 to 165), where an empty
policy is more likely a mistake than a choice. And a Location admits a
caller whose value it lists, by whichever mechanism the value was
established (`authorize/location/src/lib.rs`, lines 124 to 130), so a
value a mechanism that only identifies took from a header passes as the
authenticated identity of that name. Needed: the evidence read by one
function in `authorize`, every value kept, which each technology calls; an
empty claim policy refused as it is configured; a Location's identities
named with their mechanism, or held to those that authenticate.

Size: medium, one to two days.

## 375. The cluster's own ACME and provisioning slip at their edges

**At GA:** required. Each is small; together they decide whether a moving
user's nodes keep renewing their certificates through an abandoned order,
a crash, a server's wrong answer, a DNS reply from elsewhere on the
network and a damaged account file.

Found 2026-12-06 by the estate code review:

- A new order's `replaces` (RFC 9773) marks its certificate replaced as the
  order is made, and the mark is never let go, whether the order is issued
  or abandoned; and any account may mark any certificate
  (`module/core/capability/provision/internal-ca/src/renewals.rs`, lines
  51 to 78). One abandoned order, or another account's, leaves the
  certificate refused with `alreadyReplaced` at its next renewal.
- A host's fresh key is written over its old one before its certificate is
  (`module/core/capability/provision/.src/host.rs`, lines 130 to 133): a
  crash between the two leaves a key that matches no certificate.
- The ACME client takes the chain the server sends and never checks that
  its leaf holds the key it generated
  (`provision/acme/src/source.rs`, lines 188 to 205), so a certificate for
  another key is found only at the node's first handshake.
- The dns-01 lookup sends from an unconnected socket and takes the first
  datagram any sender returns to its port
  (`internal-ca/src/resolver.rs`, lines 49 to 66), its 16-bit identifier
  the only check.
- The authority reads its accounts in order and stops at the first that
  does not read (`internal-ca/src/books.rs`, lines 358 to 373), where its
  comment says that place is left empty: every account after a damaged one
  is dropped, and its nodes' orders refused.

Needed: the replacement marked as the order is issued, and only by the
account that ordered the certificate; the certificate written before the
key, or both written and renamed together; the leaf's key checked; the
resolver's socket connected to its server; an account that does not read
leaving its place empty, as said. A test of each.

Size: medium, one to two days.

## 376. Conversions write what is not well-formed

**At GA:** required. A moving user's conversions between JSON, XML and CSV
yield documents the next system refuses, XML with an attribute given twice
or a control character and JSON with a member given twice, and an XML
Schema passes a value its type cannot hold.

Found 2026-12-06 by the estate code review:

- JSON to XML writes each `@` member as an attribute with no check that one
  of that name was written already
  (`module/core/capability/transform/.src/json_xml.rs`, lines 187 to 203),
  so `{"a": {"@x": 1, "@x": 2}}` becomes `<a x="1" x="2">`; and it escapes
  text by `codec::xml::escape`, which passes every character but the
  markup ones (`module/core/library/codec/src/xml.rs`, lines 51 to 63), so
  a JSON string holding U+0001 becomes XML no reader takes (XML 1.0
  section 2.2).
- CSV to JSON names each field by its header, a header naming one field
  twice included (`transform/.src/csv_json.rs`, lines 98 to 122), so a
  record becomes an object with a member given twice, which RFC 8259
  leaves to each reader.
- XML Schema checks `xs:int`, `xs:short` and `xs:byte` as 64-bit integers
  (`module/core/capability/contract/xml-schema/src/check.rs`, line 261), so
  `300` passes as an `xs:byte`.
- The CSV contract records an issue for every record of the wrong field
  count, with no cap (`contract/csv/src/lib.rs`, lines 136 to 143), so a
  file of a million short records carries a million issues.
- TOON trims the whitespace before each delimited value, a tab included
  (`contract/toon/src/token.rs`, line 151), so in a tab-delimited row an
  empty field is read as no field.

Needed: each conversion writing only what is well-formed, and refusing in
words what it cannot write; the schema's integer types held to their
ranges; a contract's issues capped, the count of the rest said; TOON's
empty tab-delimited fields kept.

Size: small to medium, a day.

## 377. SOAP, gRPC and an exported Work Process read their answers short

**At GA:** after GA. No Location calls a Logic technology yet (problem 319),
and each is fixed as its technology is wired to one.

Found 2026-12-06 by the estate code review:

- SOAP hands on the operation element as the bytes it spans in the text
  (`module/core/capability/logic/soap/src/lib.rs`, lines 99 to 112), so an
  operation whose prefix is declared on the Envelope, as most toolkits
  write it, is handed on without the declaration and is not
  namespace-well-formed.
- gRPC reads a reply with no `grpc-status` as status 0, success
  (`logic/grpc/src/lib.rs`, line 163), so a proxy's cut answer or a plain
  HTTP server's 200 is a result; and it drops the compressed flag of the
  reply's frame (line 170), handing on compressed bytes as the message.
- A Work Process unit exported through the module boundary keeps a
  `last_error` it never writes
  (`module/core/capability/process/.src/export.rs`, lines 54, 97 and 244
  to 253), so every failure it reports says nothing of why.

Needed: the SOAP operation handed on with the namespaces in scope declared
on it; a reply without a status a failure, and a compressed frame
decompressed or refused; the export saying why a call failed.

Size: small, half a day.

## 378. net's HTTP reads a cut message as whole and keeps a connection it was told to close

**At GA:** required. A request or an answer cut by the network is taken as
complete, so a sender retries what Xmip took or Xmip records an empty
Message; and a connection kept after its far end closes it fails the next
request.

Found 2026-12-06 by the estate code review:

- `read_head` ends a head at the connection's end as at a blank line
  (`module/core/library/net/src/head.rs`, lines 24 to 50), so a head cut
  before its blank line reads as whole: a POST cut before its
  `Content-Length` arrived reads as a complete request with an empty body,
  and an answer cut after its status line as a `200` with none.
- A kept connection is let go only where the answer's `Connection` is the
  one word `close` (`net/src/http.rs`, lines 87 to 99), so
  `Connection: keep-alive, close` is kept; and an HTTP/1.0 answer,
  persistent only where it says `keep-alive`, is kept as an HTTP/1.1 one
  is, its version read and dropped (`status_line`, lines 218 to 230).
- HTTP/2 gives back the connection's window only as a whole body is taken
  off its stream (`net/src/http2/flow.rs`, lines 1 to 10 and 25 to 35;
  `net/src/http2/server.rs`, lines 108 to 110), so two uploads sent side
  by side, each larger than half the connection's window, hold all of it
  between them, and both stall until they time out.

Needed: a head that ends without its blank line refused as cut;
`Connection` read as a list of tokens, and an HTTP/1.0 answer kept only
where it says `keep-alive`; the connection's window given back as a body
is held, bounded by what a connection holds (`Limits::buffered`); a test
of each.

Size: small to medium, a day.

## 380. Work that grows with the square of its input

**At GA:** required. One large document stalls the thread that checks it
for minutes, and a large cluster's configuration is checked at every start
in time that grows with its square, where the millisecond rule calls
anything past a millisecond beyond the load a defect.

Found 2026-12-06 by the estate code review:

- XML's rule that an attribute is given once compares each attribute with
  every one before it (`module/core/library/codec/src/xml/namespaces.rs`,
  lines 86 to 104, called by `xml/well_formed.rs` and `xml/tree/build.rs`),
  with no cap on how many an element holds, so one element of 100,000
  attributes costs some 10^10 comparisons.
- The streamed record walk looks for the last whole record from the start
  of what it holds at every 64 KiB piece
  (`module/foundation/message/.src/record/streamed.rs`, lines 33 to 52 and
  79 to 83). Where no line break outside quotes arrives, a quote never
  closed or a file whose lines end in CR alone, what it holds grows and
  each piece reads all of it again; problem 50's table says CSV holds a
  piece and the record that straddles it, which this input breaks.
- Schematron places each issue by a path from the document's root, and
  each step of the path collects every sibling of the same name
  (`module/core/capability/path/xpath/src/expression.rs`, lines 199 to
  221, from `contract/schematron/src/rules.rs`, line 159): 100,000 failing
  siblings cost some 10^10 steps.
- XML to JSON checks each child's name against every child before it
  (`module/core/capability/transform/.src/xml_json.rs`, line 231).
- The configuration's check of correlation sets taken in crossing order
  builds every path from each Receive Location, through each Work Process
  or none, to each Send Port, each with a name formatted
  (`module/platform/configure/src/correlation/crossing.rs`, lines 75 to
  93): 200 Locations, 50 Work Processes and 200 Send Ports make some two
  million, at every validation and every start.
- The Topology draws each Party's line to each node by walking every drawn
  node (`module/core/operation/observe/.src/topology/party.rs`, lines 208
  to 232), and each endpoint's worst record is the first of its records
  sorted (`topology/draw.rs`, lines 91 to 93), four times a second;
  estimated, not measured, at millions of checks a drawing for 1,000 edge
  nodes.

Needed: each made linear or bounded: the attributes' names in a set; the
walk resuming where it stopped; a sibling's ordinal counted once per
parent; the children's names in a set; the crossing check over pairs of
sets rather than every path; the Topology's nodes found by stage. A test
of each at a size that would show the square.

Size: medium, two days.

## 381. A secret quoted in an error, a record or a Debug form

**At GA:** required. A password, a key or a token written into a log, an
Event or a Journey is read by whoever reads those, which a moving user's
security review refuses and GDPR and NIS2 weigh against.

Found 2026-12-06 by the estate code review:

- A Storage database's connection string that is refused is quoted whole
  (`module/platform/persist/.src/storage/database.rs`, line 154), a
  `Password=` in it included, though the reader takes no password.
- Base 64 that is refused is quoted where it is 80 characters or fewer
  (`module/core/library/codec/src/base64.rs`, lines 114 to 123), and PEM
  passes that on (`codec/src/pem.rs`, lines 74 to 78): an Ed25519 private
  key's body is 64 characters, so a key with one bad character is written
  whole into the error.
- A target address that is refused is quoted whole
  (`module/core/library/net/src/target.rs`, lines 67, 172 and 208), a
  password in its user information included.
- An `Authorization` header of a scheme the header identifier does not
  know is recorded whole as the identity's value
  (`module/core/capability/identify/header/src/authorization.rs`, line
  30), so a Shared Access Signature lands in the Journey; and the endpoint
  and Party identifiers record the source address whole
  (`identify/endpoint/src/lib.rs`, line 92;
  `identify/party/src/lib.rs`, line 98), an API key carried in its query
  included.
- The credential store and its verifiers derive `Debug`
  (`module/core/capability/authenticate/.src/store.rs`, lines 91 and 189),
  which prints Digest's stored hash, enough to log in as its user, and
  SCRAM's stored and server keys; and the SQL archives' server derives
  `Debug` over its plain password
  (`module/core/operation/archive/.src/sql.rs`, lines 44 to 52).

Needed: every refusal naming what is wrong without quoting a value that
may hold a secret: a connection string by its keys, base 64 by its length,
an address without its user information; the identifiers recording a
scheme and a redacted form; `Debug` written by hand wherever a type holds
a secret, as `Secret`'s is; a test of each.

Size: small to medium, a day.

## 382. A distinguished name's text does not survive a round trip

**At GA:** after GA. A moving user names a node's accepted issuers by the
names their authorities have, which seldom hold a backslash, a plus or a
space at either end of a value.

Found 2026-12-06 by the estate code review: a name is written with only
its commas escaped (`module/core/library/tls/src/name.rs`, lines 111 to
122) and read back with each value trimmed and its attributes sorted
(lines 125 to 135), so a backslash, a `+` joining a multi-valued part or a
space at a value's edge is not what was written once read again (RFC
4514). The mutual TLS authenticator compares the issuer the transport
reported as text, read again, with the issuers it takes
(`module/core/capability/authenticate/mutual-tls/src/lib.rs`, lines 63 to
77), so an authority named `CN= Party CA` passes as `CN=Party CA`, and one
with a backslash in its name matches none. Needed: names compared as their
DER, or written and read as RFC 4514 says; a test of each special
character.

Size: small, half a day.

## 383. Smaller foundation and library findings

**At GA:** after GA. Each is narrow: a module in another language failing
on two threads at once, a key set holding two keys under one name, an
Event written with a null, an XML reference written with a plus, a file
renamed in the instant it is removed.

Found 2026-12-06 by the estate code review:

- The module boundary says a module's `last_error` is valid until the next
  call (`module/foundation/abi/include/xmip_module.h`, lines 284 to 286),
  while its calls may come from any thread at once (lines 477 and 523),
  and the .NET module frees the last error under a lock and hands its
  pointer out unlocked (`abi/dotnet/Xmip.Module/ModuleState.cs`, lines 94
  to 103): a failure on one thread frees what another is reading.
- A JWK set takes the first key of a token's `kid` and refuses the token
  where that key serves another algorithm, though a second key under the
  same `kid` serves it (`module/core/library/jose/src/jwk/key_set.rs`,
  lines 92 to 109).
- An Event in JSON with `"data": null` beside `data_base64` is refused as
  holding both (`module/foundation/event/src/json_format.rs`, lines 118 to
  120), where a null member is no member.
- An XML character reference with a leading plus, `&#+65;`, is read as `A`
  (`module/core/library/codec/src/xml.rs`, lines 98 to 119, through
  `u32::from_str_radix`), where XML's grammar allows digits alone.
- `held::remove_unheld` locks the file it opened and then removes it by its
  name (`module/core/library/file/src/held.rs`, lines 58 to 73), so a file
  renamed into that name in between is removed unlocked.

Needed: each with its test: `last_error` kept per thread, or freed only by
the next call on the same thread; every key of a `kid` tried; a null
member read as absent; a reference's digits alone; the file removed by
what was locked, where the system allows.

Size: small, a day for all.

## 384. The web host relays a browser's certificate unchecked against revocation

**At GA:** required. An operator whose certificate the cluster's authority
revoked still acts on the cluster through a web host, for as long as the
certificate would have lasted, where a moving user expects a revocation to
end their access at once.

Found 2026-12-06 by the estate code review: a browser's certificate a web
host relays is verified with no revocation list
(`module/platform/runtime/src/plane/vouched.rs`, line 149, `None`) and the
verification kept until the end of the certificate's path (lines 109 to
124 and 155), where the operate listener a surface reaches directly checks
the authority's list at every handshake
(`module/platform/runtime/src/presented.rs`, lines 37 to 41). Related:
problem 27, identity tested once. Needed: the relayed chain verified
against the list the node holds, and what is kept let go as the list
changes; a test that a revoked operator is refused through a web host.

Size: small, half a day.

## 386. A stop that waits on a thread for good

**At GA:** after GA. Each needs a panic on a send thread or a member that
stops answering in the middle of a connect, both rare, and a node whose
stop hangs is ended by its service manager.

Found 2026-12-06 by the estate code review, traced and not run:

- A departure waiting beside one whose send thread unwinds is handed back
  to the pool even where the send step has closed
  (`module/platform/runtime/src/send_step/beside.rs`, lines 195 to 201),
  where `passed_on` lets such a one go (lines 181 to 190). Nothing takes
  it after the close, so the step still owns it, its claim's renewal runs
  until nothing is owned (`send_step/renewal.rs`, lines 110 to 116), and
  the node's stop waits for good.
- Stopping an Event link does not join its thread while it connects
  (`module/platform/cluster/src/sync/upstream.rs`, lines 141 to 154); when
  the connect ends, the thread marks its member heard as it leaves (line
  184), though another link may follow that member by then.

Needed: a hand back after the close letting the departure go, as
`passed_on` does; a stopped link saying nothing more of its member; a test
that each stop ends.

Size: small, half a day.

## 387. The act watch answers "asked" before its act

**At GA:** after GA. An operator told an act is still asked sees it taken
a moment later; nothing is lost, and the act is audited where it is taken.

Found 2026-12-06 by the estate code review, traced and not run: the door
waits on Xmip Storage for an act's decision for at most `[tuning]
operate_act`, then reads the act and answers `asked` where it is
undecided (`module/platform/runtime/src/act_watch/door.rs`, lines 138 to
158), never looking at how the wait ended (line 147). Where Storage holds
a wait for less than `operate_act`, its answer comes early and the door
says `asked` of an act the node is about to decide; and the listener's
stop does not end the wait, so its close waits out the bound. Needed: the
wait asked again until the door's own bound has passed, and ended by the
listener's stop; a test with a Storage wait shorter than the bound.

Size: small, a few hours.

## 388. Memory that grows without a bound

**At GA:** after GA. Each grows with what changes over a node's life,
members, validations or an outage, never with its traffic, and a node
restarted now and then never meets it.

Found 2026-12-06 by the estate code review:

- **Repaired 2026-12-20.** Cluster monitoring held every operate address
  it had followed. The gatherer now follows the exact membership it
  compared. Successive gatherers share the same live surface by address
  within one node and identity. The address index holds weak references,
  so it cannot keep a removed member connected. A test moves through
  100 addresses and checks release, reuse, a failed open and rejoining.
- Each validation of a module's settings leaks the shapes it builds
  (`module/platform/configure/src/modules.rs`, lines 193 to 202 and 225,
  `Box::leak`), before it knows the list is good, so every
  `xmip_validate_v1` and every validation the language server asks for
  grows the process.
- An Event subscription's forwarder keeps every Event that has not crossed
  its wire, with no bound, while the wire is down
  (`module/platform/cluster/src/delivery/forward.rs`, lines 64 to 82);
  only tests call it today.

Needed: the shapes held for the validation's own life, or made once,
and the forwarder's pending
bounded, the oldest given up and counted as a subscription's refused are.

Size: small, a day.

## 389. A hand-on past a missing Journey waits its lease unaudited

**At GA:** after GA. It needs a Publication whose claimed Journey is
missing from the Journeys handed with it, which the runtime's own paths do
not make, and the Message is taken again once its lease lapses.

Found 2026-12-06 by the estate code review, traced and not run: the send
step hands each claimed Journey of a Publication to the Send pool, and
passes over one it does not find among the Journeys it was given
(`module/platform/runtime/src/send_step.rs`, lines 583 to 586): its claim
is neither used nor released, nothing is audited, and the Message waits
out the lease before another take. Needed: such a claim released at once
and the gap audited as a fault, in words; a test.

Size: small, a few hours.

## 390. Tests that sleep for what they assert

**At GA:** after GA. A moving user never runs Xmip's tests; what is lost is
their worth as evidence, and their time.

Found 2026-12-06 by the estate code review: tests sleep a fixed time and
assert what the sleep was to give, or nothing of it: the operate board's
two waits of 20 ms, whose *not before* is never asserted
(`module/platform/runtime/src/plane/board.rs`, lines 105 and 124); the
cluster's act tests' 20 ms (`module/platform/cluster/tests/act.rs`, line
132; `cluster/tests/measured/delivery/act.rs`, line 68); persist's client
tests' 50 ms for *not answered yet*
(`module/platform/persist/.src/storage/client/ahead.rs`, line 148;
`storage/client/held.rs`, line 71); and the s7comm, SECS/GEM and named
pipe tests' 20 to 200 ms
(`module/core/capability/transport/s7comm/src/lib.rs`, line 541;
`transport/secs-gem/src/connection.rs`, line 400, and `src/lib.rs`, line
654; `transport/named-pipe/src/lib.rs`, lines 488 and 491). Each passes on
a busy machine for the wrong reason, or fails for none. Needed: each test
told what it waits for through the code's own signal, and asserting it.

Size: small to medium, a day.

## 391. Each write to a watched file queues one inotify event

**At GA:** after GA. A file written in many small pieces into a drop
directory on Linux is still taken whole, only later: nothing is lost or
taken early, and a user meets the delay only with files of gigabytes.

Found 2026-12-06 by the estate code review: a directory watch that hears
each file by name adds `IN_MODIFY` to what it watches and keeps one
`Heard::Begun`, the file's name as a `String`, for every event the kernel
sends (`module/platform/runtime/src/directory_watch/inotify.rs`, lines 39
to 43 and 122 to 148). A file of 2 GiB written in 8 KiB pieces is 262,144
events: past the 65,536 kept, the watch lets everything it kept go for one
`Heard::Missed` (lines 19 to 21 and 143 to 146), so the files it had heard
finished are forgotten with them and wait for the stability check, as a
file nobody heard does. Needed: a file's writes kept once, as its name
begun, however often it is written to, so what is kept grows with the
files and not with their writes.

Size: small, half a day.

## 392. A signed configuration's signature can be split anew

**At GA:** required. A node runs only the slice its cluster signed
(ADR-0031); whoever can write a node's slice could cut tables out of it,
its Storage nodes or its Work Processes, and the node would run the rest
as signed, where a BizTalk or MuleSoft user expects a signed configuration
to be taken whole or refused.

Found 2026-12-06 by the estate code review: the cluster's authority signs
a slice's text and then its save, node, serial and time, each after a bare
newline (`module/platform/configure/src/signed.rs`, `message`, lines 142
to 155), and a slice is taken apart at the first line that opens
`[signature]`, nothing checking that the save its `cluster` names is
`sha256:` and 64 hexadecimal digits (`split`, lines 123 to 140). So a slice
cut at a blank line after its `[service]` table, its `cluster` value made
the text cut away, a newline and the save it named, as one TOML string, is
signed over the same bytes and verifies: the node runs without its
`[storage]` nodes or its Work Processes. And a slice whose text does not
end in a newline never verifies, since `joined` adds one the signature was
not made over (lines 157 to 164). Needed: each part the signature covers
framed by its length, or each value of the table held to its form before
the signature is checked; and the text signed as it is written.

Size: small, half a day.

## 393. A configuration Xmip should refuse is taken

**At GA:** required. A misspelled table in a node's configuration is passed
over in silence, and two Xmip Applications of one name, or two Locations
whose names fold alike, share what should be apart: a BizTalk user whose
binding file misspells a section is told so, never given a node that runs
without it.

Found 2026-12-06 by the estate code review:

- A node's document refuses no table it does not know:
  `XmipConfigurationDocument` takes no `deny_unknown_fields`
  (`module/platform/configure/src/lib.rs`, lines 101 to 206), so
  `[storge]`, `[tunning]` or `[[send_location]]` reads as nothing and the
  node runs with its defaults, no Send Location and no Storage nodes. The
  tables inside it refuse a key they do not know, as `[service]` has since
  problem 131 was resolved. The cluster's file is read with the same
  struct first, its `[nodes]` among its keys, which a refusal allows for.
- Two `[[xmip_applications]]` of one name are refused nowhere: a binding
  binds the first of its name (`binding.rs`, `section`, lines 154 to 164,
  and `bind`, line 227), so the second's Subscriptions and Send Port
  Groups never run, and nothing says so.
- A placement's folder and far end user are its name folded, lower case
  and every other character a dash (`placed.rs`, `Placement::folded`,
  lines 102 to 117), so a Receive Location named `Orders In` and another
  named `orders-in` share one folder, one far end user and one secret.

Needed: the document refusing a table it does not know, in words naming
it, the cluster file's own tables allowed where that file is read; two
Applications of one name refused; and two placements whose names fold
alike refused or folded apart.

Size: small, a day.

## 394. A turn asked again after its answer was lost is refused

**At GA:** after GA. A Work Process turn whose answer from Xmip Storage was
lost on the way is told it was refused though it was written, and its
claim is released; what the turn wrote stays, so nothing is lost and the
next turn goes on from it.

Found 2026-12-06 by the estate code review: Storage decides a turn by
checking first that each Instance it moves still stands where the turn
read it, and only then whether the claim's hand-on is the same request
asked again (`module/platform/persist/.src/storage/instance.rs`, `turn`,
lines 250 to 268; `claim.rs` answers a request asked again for what was
done). A turn asked again after its first answer was lost finds its
Instances moved by its own first write, so it answers `false`, and the
runtime releases the claim it holds
(`module/platform/runtime/src/work_step/turning.rs`, line 163). The claim's
promise, that asking again is safe, is broken for turns alone. Needed: the
asked-again check before the Instances' check, so a turn asked again is
answered for what it did.

Size: small, half a day.

## 395. The web host's secure connection bridge ends on one bad connection

**At GA:** required. One browser presenting a large certificate, or one
connection failing at the wrong moment, can end the web monitor's HTTPS
listener or its whole process, where a BizTalk or MuleSoft user expects an
administration console to stay up for everyone else.

Found 2026-12-06 by the estate code review, in the bridge between the
runtime's TLS and Kestrel
(`module/core/operation/operate/dotnet/Xmip.Surface.Relay`):

- A connection's two pumps run on threads of their own with a `try` and a
  `finally` and no `catch` (`SecureConnection.cs`, `Pumped`, lines 109 to
  127). A pipe Kestrel completes with an exception makes `FlushAsync` or
  `ReadAsync` throw on that thread (lines 146 and 169), and an exception
  unhandled on a thread ends the web host's process.
- A browser's certificate is read into 16 KB and cut there
  (`Xmip.Operate/SecureSurfaceSession.cs`, lines 25 to 36). A longer one
  fails `LoadCertificate` in the connection's constructor
  (`SecureConnection.cs`, line 52), which `AcceptAsync` lets out, catching
  `ChannelClosedException` alone (`SecureListener.cs`, lines 45 to 61): the
  session is never disposed, and Kestrel's accept loop for the listener
  may end. Any client the anchors accept, an Observer's among them,
  presenting a leaf over 16 KB reaches it.

Problem 254 holds what the listener takes before a handshake; these are
what the bridge does after one. Needed: each pump catching what its pipe
throws and closing its own connection; the certificate read whole, however
long; and a connection that cannot be made refused alone, its session
disposed and the accept going on.

Size: small, a day.

## 396. An error dropped where it should be said

**At GA:** required. An operator looking at a node whose publication does
not read is shown an empty, connected node and no reason, and a document
cut short is read as whole; a BizTalk or MuleSoft user expects a reason in
words wherever something could not be read.

Found 2026-12-06 by the estate code review:

- A publication the reader refuses, malformed or of a newer form, is read
  as nothing published
  (`module/core/operation/operate/src/surface/publication_reading.rs`,
  `of`, lines 60 to 67): every surface shows the node connected and empty,
  and nothing says why.
- The publisher writes an empty file where its document does not serialize
  (`module/core/operation/observe/.src/publication.rs`, line 170,
  `toml::to_string(&document).unwrap_or_default()`), and the write is
  answered as done.
- The XML scan that finds a document's elements stops at its first error
  as if the document had ended
  (`module/core/library/codec/src/xml/scan.rs`, lines 99 and 123,
  `read_event().ok()?`): a document cut short or broken gives the elements
  before the break, and whoever asked reads them as all there are.

Needed: each reason kept and said: a publication that does not read shown
as unreadable, with its reason; a document that does not serialize not
written; and the scan's error handed to its caller.

Size: small, a day.

## 397. A file written whole without its directory synced

**At GA:** required. On Linux a cluster file, a node's slice or a
publication written just before a power cut can come back as the old file
or as none, though it was reported written; a BizTalk or MuleSoft user
expects a saved configuration to stay saved.

Found 2026-12-06 by the estate code review: two writers replace a file
whole and sync no directory after the rename, so the rename itself may not
survive a crash.

- The operator surfaces' `WholeFile.Replace`
  (`module/core/operation/operate/dotnet/Xmip.Surface/WholeFile.cs`, lines
  14 to 32) flushes the file and moves it over its target, and nothing
  syncs the directory. The cluster file the designer saves
  (`ClusterConfiguration.cs`, line 170), a node's slice and its
  authority's certificate (`SliceDelivery.cs`, lines 144 and 145) go
  through it. It is a second writer beside `provision::operator::keep`
  (`module/core/capability/provision/.src/operator.rs`, lines 156 to 184),
  which syncs.
- The publisher's `write_atomic`
  (`module/core/operation/observe/.src/publication.rs`, lines 291 to 318)
  syncs the file, renames it and syncs no directory, and leaves its
  `.xmip.writing-<pid>` file behind where the write or the rename fails.

`file::synced::directory` (`module/core/library/file/src/synced.rs`, line
42) syncs a directory, and `secret::private_file::replace_readable`
(`module/core/capability/secret/.src/private_file.rs`, lines 97 and 312 to
322) replaces a file whole and syncs its directory with a copy of its own.
Needed: one writer of a file replaced whole, in the lowest layer, that
each of these calls, the .NET surfaces across the C ABI, and its temporary
file removed on failure.

Size: small, a day.

## 398. A pause admitted at a scope is audited as Execute though declined

**At GA:** after GA. The audit says an operator paused a scope that was
never paused; nothing runs differently, and the record misleads only where
a surface declines the pause: a snapshot, or a scope above every node.

Found 2026-12-06 by the estate code review: the surfaces' gate audits a
pause or a resume of a scope it admits at Execute, before the act
(`module/core/operation/operate/dotnet/Xmip.Surface/GatedOperator.cs`,
`Control`, lines 273 to 281, and `Admits`, lines 293 to 321), and a
snapshot behind it declines the act: a snapshot cannot be paused
(`module/core/operation/operate/src/surface/snapshot.rs`, line 206). The
decline comes back as the act's answer and is audited nowhere. Since
2026-12-09 a node's operate listener takes a scope's pause at its door and
the owning node audits what came of it, a refusal among them (ADR-0014,
amendment 2026-12-09); a scope above every node is still declined before
any door, audited nowhere. Needed: the act audited for what came of it, a
decline as a Failure with its reason, as the gate audits a refusal.

Size: small, half a day.

## 399. Code nothing calls

**At GA:** after GA. Code with no caller is untested in use and misleads
whoever reads it for what Xmip does; a moving user meets none of it.

Found 2026-12-06 by the estate code review:

- `RemoteNode` (`module/core/operation/operate/dotnet/Xmip.Operate/
  RemoteNode.cs`, line 22), which holds a native handle and has no
  finalizer, is made only by `RuntimeRemotes.Open`, `Local` and
  `OpenKept` (`RuntimeRemotes.cs`, lines 193, 239 and 329), which only
  `Xmip.Operate.Test/RuntimeRemotesTest.cs` calls.
- `English.Bytes`, `English.Paused` and `English.Resumed`
  (`Xmip.Surface/English.cs`, lines 245, 282 and 290) are called by their
  tests alone.
- `RuntimeEventSubscriptions.Act`, which acts on an Event subscription for
  a named who, is called by its tests alone; problem 67 holds the act's
  missing role check.

The operation redo deleted on 2026-12-09 what it proved unneeded by a
build and a test without it: the report
capability's `ReportRecord` and `ReportDataSink`, which only its own test
implemented; action's `ReceiveLocationObject` and `CrossingObject`; the
command line's `Json::decimal`, `Json::raw` and their helper; observe's
`History::health_since`; and the System Tests' `Step::RECEIVE`.

The crates no node links are held where their work is: the Logic
technologies, Matter among them, by problem 319; the bulkhead and circuit
breaker guards by problem 438; the xrust engine by problem 53; a unit step
by problem 430; and the receive crate's `ReceivePort` by problem 320.
Needed: each item above deleted, or wired where the work it was written
for is built, in the same change.

Size: small, half a day.

## 400. Pausing a paused scope saves its placeholder over the kept record

**At GA:** required. An operator who pauses a scope twice and resumes it
sees Paused as its state from then on, its last true state lost; a
BizTalk user expects a resume to put a port back as it was.

Found 2026-12-06 by the estate code review: a pause keeps each record it
covers for the resume and puts a Paused record in its place
(`module/core/operation/observe/.src/snapshot.rs`, `pause`, lines 265 to
295). A scope already paused is covered again, so its Paused placeholder
is kept over the record the first pause kept (lines 278 to 281); the
resume puts the placeholder back as the live record, and the scope's
state before the first pause is gone. It is reached through the operate
table's `pause` and `resume`
(`module/core/operation/operate/src/ffi/table.rs`, lines 173 to 216),
which `xmip_operate.h` hands every surface. Needed: a pause of what is
paused leaving the kept record as it is, and a test of two pauses and one
resume.

Size: small, an hour or two.

## 401. Ctrl+C stops only `--follow`

**At GA:** after GA. An operator who presses Ctrl+C on a long
`xmip report` or `xmip audit --verify` waits for it to finish instead;
nothing is lost, and Ctrl+C still ends a follow at once.

Found 2026-12-06 by the estate code review: the command line installs its
Ctrl+C handler for every command (`module/core/operation/cli/src/main.rs`,
line 70; `system/interrupt.rs`, lines 15 to 21), and the handler only sets
a flag, restarting the call it interrupted on Unix (`SA_RESTART`, lines 47
to 65). Only a follow reads the flag (`command/health.rs`, line 35;
`command/measure.rs`, line 39), so `report`, `audit --verify` and
`certificate` cannot be interrupted, and `secret --set` waiting for its
value on standard input passes Ctrl+C over. Needed: the handler installed
for a follow alone, and every other command ended by Ctrl+C as a console
program is, its audit record of the interruption written where it can be.

Size: small, half a day.

## 402. The SQL script archive loses or refuses what it kept

**At GA:** required. An item archived to a SQL script may be missing after
a crash though its receipt was given, and one bad line makes every item of
its data type unrestorable; a BizTalk or MuleSoft user expects an archive
to give back what it acknowledged.

Found 2026-12-06 by the estate code review, in
`module/core/operation/archive`:

- The SQL script archive appends a statement to its script and answers
  with the receipt, never syncing the file (`sql/src/lib.rs`, lines 90 to
  99), so the receipt comes before the item is kept. Two archives writing
  one script at once may interleave their lines, and a crash may leave
  half of one.
- Its restore reads the script line by line and fails at the first line
  that does not parse (lines 102 to 116). A line a crash cut, two lines
  interleaved, or a newline in an identifier or a metadata value, which
  the ISO SQL literal writes as it is (`sql/src/statement.rs`, lines 26 to
  37), makes every item of the script fail to restore.
- The last statement for an identifier wins (lines 113 to 115, and the
  test `the_last_statement_for_an_identifier_wins`), where ADR-0040,
  amendment 2026-11-19, writes no archived item over. Two data types whose
  names sanitize alike, `text/plain` and `text_plain`, share one script;
  and an empty data type writes `.sql`, which `target_of` refuses (lines 64
  to 70 and 80), so its receipt never restores.
- The column archives' `archive` closes the connection after the insert
  and fails where the close does (`.src/sql.rs`, lines 267 to 282): the
  row is kept, the caller is told it was not, and archiving it again keeps
  it twice, with nothing to tell the two apart. Their restore creates the
  table a receipt names (lines 284 to 299), and SQLite's the file and its
  directory (`sqlite/src/lib.rs`, lines 63 to 92), where it should find
  nothing.

Needed: the script written and synced before the receipt, one writer at a
time, each line framed so no value breaks it and a bad line refused alone;
no item written over and data types kept apart; the column archives
answering for the insert, an item kept once by its identifier; and a
restore that creates nothing.

Size: medium, two days.

## 403. The archive's metadata does not escape its own separators

**At GA:** required. An item whose metadata holds barcode data in an
ISO/IEC 15434 envelope, as GS1's does, comes back from every column
archive with the value cut, where a BizTalk or MuleSoft user expects an
archive to give back what it kept.

Found 2026-12-06 by the estate code review: the column archives and the
SQL script keep an item's metadata as one text, its pairs between record
separators (U+001E) and each key from its value by a unit separator
(U+001F) (`module/core/operation/archive/.src/metadata.rs`, lines 19 to
45), and a key or a value holding either is written as it is. The module
says the two appear in no key or value an integration writes, yet an
ISO/IEC 15434 envelope ends each of its formats with U+001E: such a value
is split on restore and its remainder dropped, in Parquet, SQLite, the SQL
script, PostgreSQL, SQL Server and MariaDB alike. Needed: the encoding
escaping its separators and its own escape, or each pair kept in a column
or a structure of its own, with a test of a value holding both.

Size: small, half a day.

## 405. The VS Code extension's executable and library settings are not machine-scoped

**At GA:** required. A developer who opens a cloned repository in VS Code
runs the executable its workspace settings name, workspace trust the only
gate; a MuleSoft developer expects a project they open never to choose the
program their editor starts.

Found 2026-12-06 by the estate code review: `xmip.server.path`, the
language server's executable, and `xmip.runtime.library`, the native
library it loads, are declared with no scope
(`module/core/operation/gui/vscode/extension/package.json`, lines 84 to
98), so a workspace's `.vscode/settings.json` sets them, and the server
loads the library it is given (`.src/runtime.rs`, lines 83 to 117). And on
Linux the library's copy is made in the shared temporary directory under a
name another user can foresee (`runtime.rs`, lines 330 to 341). Needed:
both settings `"scope": "machine"`, as VS Code's own `git.path` is, and the
copy made in a directory of the user's own.

Size: small, an hour.

## 406. OTLP exports a window's figure as a cumulative sum

**At GA:** required. A count Xmip exports over OpenTelemetry reads to a
collector as a counter that restarts at every export, so a MuleSoft or
BizTalk user's dashboards show rates and totals that are wrong.

Found 2026-12-06 by the estate code review: a figure of a window, what was
counted in the last measuring window, is exported as an OTLP Sum,
cumulative and monotonic
(`module/core/operation/observe/otlp/src/metrics.rs`, lines 128 to 134),
its start the window's start (line 144), and the runtime publishes every
such count with its window starting and ending at the moment it publishes
(`module/platform/runtime/src/running/publication.rs`, lines 315 and 316).
A cumulative point whose start moves with every export is, by
OpenTelemetry's data model, a counter reset each time. And the exporter's
`close` joins its sender, whose send is bounded at each read and not as a
whole (`exporter.rs`, lines 160 to 175), so a stop may wait on a slow
collector. Problem 25 holds that no service links the exporter yet; this
is what it would export once one does. Needed: a window's figure exported
as a delta Sum over its true window, or as a Gauge; and the close bounded
as a whole.

Size: small, half a day.

## 407. The Audit page queries and verifies the whole file each publication

**At GA:** required. An Observer who leaves the Audit page open with its
chains verified makes the web host read and hash the whole audit file
several times a second, and a few such tabs load the machine; a BizTalk
administrator expects a console page left open to cost nothing.

Found 2026-12-06 by the estate code review: a page of the web host and the
Desktop reads its view again at each change its surface is told of
(`module/core/operation/gui/src/Xmip.Gui/Surface/ClusterView.cs`, lines
120 to 131), and the Audit page's read is a fresh query of the audit
(`Pages/Audit.razor`, `Read`, lines 143 to 177). With `?verify=yes` the
query walks and hashes every chain in the file. A publication comes
several times a second while Messages flow, so the file is read and
verified as often, for each tab, by any role that may read the audit.
Problem 243 holds the web views' other gaps. Needed: the audit read again
only when it changed, and a verify asked once, its answer kept until the
file grows.

Size: small, half a day.

## 408. An audit record cut by its fallback sink is reported kept

**At GA:** after GA. A record that falls back to the system's log is cut
there without a word; it is the fallback's fallback, and the head of the
record, which says what happened, is kept.

Found 2026-12-06 by the estate code review: where the audit's own sink
cannot take a record, it is written to the operating system's log, and
both writers cut it and answer that it was kept: syslog at 8 KiB
(`module/core/operation/audit/syslog/src/lib.rs`, lines 30 to 59), the
Windows Event Log at 31,000 characters
(`audit/windows-event-log/src/lib.rs`, lines 35, 36 and 55). And a record
holding a NUL is not written to the Event Log at all (`system.rs`, lines
52 to 54), where the character could have been written escaped. Needed: a
record that is cut saying so in what is written, its whole length and
that more was there, and a NUL written as a visible escape.

Size: small, an hour or two.

## 409. The System Tests' result shows a previous roll's verdicts as current

**At GA:** after GA. A developer can read an earlier roll's verdicts as a
new roll's in the seconds before it publishes; a moving user never runs
the System Tests.

Found 2026-12-06 by the estate code review: `Get-XmipTestResult` given a
directory reads the latest roll's snapshot as it finds it
(`Xmip/Get-XmipTestResult.ps1`, lines 187 to 199), while
`Get-XmipTestStatus` first asks whether the snapshot is newer than the
roll (`Xmip/Get-XmipTestStatus.ps1`, lines 231 to 234,
`Test-XmipSnapshotPublished`). So while a new roll of a cluster builds and
before its first round, the result shows the previous roll's verdicts,
perhaps all Fine, as the new one's. The rule of age sits in one caller
rather than in the reader both call. Problem 175 resolved how a directory
is read; this is what it left. Needed: the age checked where a roll's
snapshot is found (`Get-XmipLatestRollSnapshot`), so every caller is told
a roll has not published yet.

Size: small, an hour or two.

## 410. Deploy leaves a node's key and a machine's answer readable

**At GA:** required. A Windows machine a Xmip environment is deployed to
keeps the node's TLS key, a secret, where every local user reads it, and a
Hyper-V machine whose installation failed keeps its Administrator password
or its SSH host key beside it; a BizTalk administrator expects a
deployment to leave no secret readable.

Found 2026-12-06 by the estate code review:

- On Windows the staging folder is `C:\ProgramData\Xmip\environment`
  (`deploy/dsc/msdsc/environment/EnvironmentMachine.ps1`, lines 31 to
  33), and what a node is given, `node.key` and a far end's key among it,
  is copied into its `files` with no access rules and never removed (lines
  260 to 280); `C:\ProgramData` lets every local user read what is made in
  it. `deploy/dsc/README.md` (lines 277 to 284) says the folder is the
  login's alone and the files removed once `dsc` has run, which is true of
  Linux and not of Windows.
- The Hyper-V answer medium, `answer.iso`, holding the Administrator
  password Base64-encoded or the Linux machine's SSH host private key, is
  written into the VM's folder with that folder's access
  (`deploy/dsc/msdsc/hyperv/HyperVInstallation.ps1`, lines 86 and 87;
  `deploy/dsc/machine/MachineAnswer.ps1`, lines 397 to 440, its files
  staged in plain beside it while it is made), and deleted only when the
  installation completes (`Complete-HyperVInstallation`): one that fails
  leaves it there.

Needed: the Windows staging folder the login's alone, as the Linux one is,
and what a node is given removed once `dsc` has run; the answer medium
and its staging readable by the deploying account alone, and removed
whether the installation completes or fails.

Size: small, a day, proved on a Windows and a Hyper-V environment.

## 411. The firewall resource's test and set disagree

**At GA:** required. DSC can report a node's firewall openings in their
desired state while a rule is disabled, blocks, or was never loaded, so a
deployment says the node is reachable when it is not; a BizTalk
administrator expects a configuration check to see what the firewall does.

Found 2026-12-06 by the estate code review: `Xmip.Node/Opening` tests
what is opened (`deploy/dsc/msdsc/environment/NodeOpening.ps1`,
`Get-NodeOpened`, lines 35 to 65) otherwise than its set opens it
(`Set-NodeOpened`, lines 67 to 129). On Windows the test compares the
rules' names alone, `xmip-<node>-<port>-<protocol>`, never whether each is
enabled, allows, is inbound or names its port; on Linux it reads the ports
of the permanent service `xmip-<node>`, never whether the zone holds the
service or the running firewall was reloaded with it. A rule disabled or
set to block by hand, or a reload that failed, is reported in its desired
state. Needed: the test reading what the set writes, every property of
each rule on Windows and the running zone on Linux, so `test` and `set`
agree.

Size: small, a day.

## 412. Deploy retries a failed install for good

**At GA:** required. A machine whose installation fails keeps
`Deploy-XmipEnvironment` waiting for good, trying again every thirty
seconds; a BizTalk administrator expects a deployment that cannot succeed
to say so and stop.

Found 2026-12-06 by the estate code review: a step that installs a machine
is applied again every thirty seconds until it is in its desired state,
with no bound and no reason read (`Xmip/Deploy-XmipEnvironment.ps1`, lines
229 to 235). An installation that failed for good, a refused image or a
full disk, is tried again until someone stops the command. Needed: what
the installation answers read, a failure that cannot mend reported at
once, and the wait ended by the machine's own signal that it is
installed, never polled without end.

Size: small, half a day.

## 413. A roll never sees its cluster's process end

**At GA:** after GA. A System Tests roll whose cluster process died goes on
showing the cluster's last snapshot, perhaps all Fine, and leaves its
nodes running when it stops; a moving user never runs a roll.

Found 2026-12-06 by the estate code review
(`test/core/system-test/src/cluster/spawned.rs`): a roll's round reaps
the cluster process once it has exited (`reap`, lines 168 to 174), and
nothing records that it did. `tick` answers with the last snapshot the
cluster published (lines 105 to 117), so the board keeps a dead cluster's
verdicts; and `stop` returns at once when the process is gone (lines 132
to 138), never writing the stop file the cluster's nodes watch, so a
cluster that died leaves its nodes running, and a roll of `--rounds 0`
leaves them for good. Needed: the cluster's end recorded and said, its
snapshot marked as a process's that ended, and the stop file written
whether the cluster lives or not.

Size: small, half a day.

## 414. Headroom counts the run's own nodes as others' load

**At GA:** after GA. A brutal System Tests roll of ten or more nodes reads
its own nodes as another program's load and throttles itself to one
worker; a moving user never runs a roll.

Found 2026-12-06 by the estate code review: the System Tests size their
workers by the processor others leave free
(`test/core/system-test/src/headroom.rs`). On Linux the roll's own share
is the roll's process's ticks alone (`own_ticks`, lines 215 to 224),
never its cluster's or its nodes', which are other processes; on Windows
the processes named `xmip-system-test-*` (`is_ours`, lines 166 to 174),
never the served `xmip-service`. Under a brutal roll the nodes' load is
counted as others', and the level's workers fall to one (`stress.rs`,
`workers`, line 100). Needed: the roll's whole process tree counted as its
own, by the processes it started and theirs, never by a name.

Size: small, half a day.

## 415. The System Tests' budgets and settles let a regression pass and a busy machine fail

**At GA:** after GA. The System Tests' latency verdicts pass a regression
of tens of milliseconds, and their claim test can fail on a busy machine
for want of two seconds; a moving user never runs them, but a defect they
should catch gets through.

Development follow-up, 2026-12-21. Compare Audit outcomes and resource
measurements across revisions and installations. See the
[observability model](../architecture/observability-model.md#comparing-development-builds-and-installations-proposed)
for selectable stdout, file and database outputs. The paged writer now charges record preparation
and sealing to `Spent` while excluding the engine page writes.
Earlier paged-write baselines understated CPU cost. Re-run them before
comparing with small writes or attributing a regression to a new engine.

Found 2026-12-06 by the estate code review, in
`test/core/system-test/src`:

- The low-latency test's budgets are 100 ms for file, UDP and TCP, 120 for
  WebSocket and HTTP and 160 for the rest (`low_latency.rs`,
  `budget_micros`, lines 75 to 88), raised fourfold on 2026-09-10 for a
  shared machine, while its own comment has loopback well under a
  millisecond: a round trip grown from 0.5 ms to 90 ms stays Fine. The
  storm's tick budget is three timeouts a pair shared over the workers
  (`storm.rs`, `budget`, lines 102 to 110). Both stand against the
  millisecond rule.
- The exclusive claim test settles for at most two seconds
  (`exclusive_claim.rs`, `DRAIN_WAIT`, line 62; `settle`, lines 203 to
  216), then calls every item not finished never claimed (lines 265 to
  270), so under saturation an item claimed and still in work fails the
  round.

Needed: budgets set from what loopback measures, a few times its median,
so a regression shows; and the claim test told when each item is claimed
and when finished, judging what was claimed, never what finished within a
settle.

Size: small to medium, a day.

## 416. A gate that does not see what it guards

**At GA:** after GA. The estate's own tests pass code their rules would
refuse; a moving user meets none of it, but the rules stop holding where
nobody looks.

Found 2026-12-06 by the estate code review:

- A Rust file's production ends at its first test-only attribute
  (`Xmip/Find-XmipRustTestLine.ps1`, lines 59 to 66), so a
  `#[cfg(test)] mod fixture;` early in a file hides everything after it
  from the 400-line gate, the bounded wait gate, the clock gate and the
  foundation gate:
  `module/core/capability/transport/sftp/src/lib.rs`, 887 lines, its
  first test-only line 81; `smb/src/lib.rs`, 907 lines, line 71; and
  `peppol/src/lib.rs`, 700 lines, line 141.
- The line count reads `.rs`, `.cs` and `.ps1` alone
  (`Xmip/Get-XmipSourceFile.ps1`, lines 19 to 25), so files over 400 lines
  go unseen: `module/core/operation/gui/src/Xmip.Gui/Pages/Cluster.razor`
  (450), `Xmip.Operations/Components/Pages/Configure.razor` (437),
  `Xmip.Gui/Components/TopologyGraph.razor` (409) and
  `gui/vscode/extension/webview/routes.ts` (494).
- The PowerShell style gate reads `Xmip/` and `test/` alone
  (`test/Xmip.Style.Test.ps1`, lines 81 and 82), so
  `deploy/dsc/machine/MachineAnswer.ps1` (475 lines) passes, and
  `GetTempFileName` is called where the gate's section 5 refuses it
  (`EnvironmentMachine.ps1`, line 59; `EnvironmentSsh.ps1`, lines 78 and
  240; `deploy/dsc/machine/LibvirtInstallation.ps1`, line 63).
- `test/Offline.Test.ps1` finds a socket only written
  `std::net::TcpStream` in full (line 58), so `use std::net::{TcpStream}`
  passes; `test/BoundedWait.Test.ps1` finds an accept only on a variable
  named `listener` or on a line opening `.accept()` (line 37).
- Two tests assert nothing: the style report's `Count >= 0`
  (`test/Xmip.Style.Test.ps1`, line 724) and the retain capability's
  `there_are_two_actions_and_no_third`
  (`module/core/capability/retain/src/lib.rs`, lines 65 to 76), whose
  `assert_ne!(name, "")` cannot fail.

Needed: production told from tests by what each item is compiled for,
never by where the first test-only line stands; every language the estate
writes counted; the deploy's PowerShell under the style gate; each
pattern matching every way the code can be written; and each test
asserting what it is named for. A file the gates missed is split, or its
length agreed with the owner first, as CONTRIBUTING requires.

Size: medium, two days, the splits beside.

## 417. A person's name in tracked files

**At GA:** required. Packages Xmip publishes name a person as their author,
and the VS Code extension a person as its publisher, where a BizTalk or
MuleSoft buyer expects a product's packages to name the product or its
organization; no person's name belongs in a tracked file.

Found 2026-12-06 by the estate code review. The stream round replaced the
name in the tests and in the command line's help; what is left is
package metadata:

- NuGet's `<Authors>` in the root `Directory.Build.props` (line 72),
  where the .NET redo of 2026-12-10 gathered the four modules' copies,
  stamped into every package built in the estate.
- The PowerShell manifests' `Author` and `Copyright`: `Xmip.PowerShell.psd1`
  (`module/core/operation/powershell/src/Xmip.PowerShell`, lines 13 and
  15) and `Xmip/Xmip.psd1` (lines 15 and 17).
- The VS Code extension's `publisher`
  (`module/core/operation/gui/vscode/extension/package.json`, line 6),
  which is also its identity in the Marketplace.

Authorship may be meant, and is the owner's to judge. Needed: each field
naming Xmip, or `xmip-io` as `architecture.toml` names the estate's
owner, and the extension published under a Xmip publisher; or the
owner's ruling that authorship stays, recorded beside the rule.

Size: small, an hour once decided.

## 418. Nodes of the Topology's combined lane can stand on one another

**At GA:** after GA. A cluster with three or more nodes that each serve
several stages can draw them on one spot in the Topology; nothing runs
differently, and a moving user's operators read the nodes in the views
beside it.

Found 2026-12-06 by the estate code review, and still so in the Topology
laid out as the Reference Environment map: a node declaring more than one
stage role stands in the combined lane at the mean of its stages'
columns (`module/core/operation/observe/.src/topology/layout/grid.rs`,
`by_roles`, lines 155 to 178), and every such node is of one group,
spread about its own mean by its place in the group (lines 61 to 77;
`spread`, lines 196 to 202). The place follows the names, not the means:
three nodes in name order, one serving process and send (0.65), one all
three stages (0.5) and one receive and process (0.35), are moved by
-0.15, 0 and +0.15, and all three stand at 0.5. Seven or more push the
first past the map's left edge, where `spread` promises its row never
leaves the unit square. Needed: the combined lane ordered by its nodes'
means before it is spread, and the spread held to the map.

Size: small, an hour or two.

## 419. Every audited command builds the operator module and the runtime library on a fresh clone

**At GA:** after GA. The estate's own commands compile Rust and .NET
before they audit, on whatever computer they run; a moving user runs a
built node and its surfaces, never the estate's tooling.

Found 2026-12-06 by the workers sending a landing's checks to a Linux
test computer. Every command of the estate's module that audits does so
through the operator module: `Start-XmipTest` audits its start before
anything else (`Xmip/Start-XmipTest.ps1`, lines 363 and 364), the audit
reaches xmip-core-audit through the operator module
(`Xmip/Write-XmipAudit.ps1`, lines 102 to 115), and the operator module,
where no build of its key is there, is built, the runtime library first
(`Xmip/Import-XmipOperatorModule.ps1`, lines 189 to 197 and 279 and 280;
`Build-XmipRuntimeLibrary`, `cargo build --lib`). The key counts every
source of the operator module and the runtime library's files, so on a
clone that never built, or after a change to either, the first audited
command compiles both. `Start-XmipTest -ComputerName` is one of them: it
compiles on the computer that sends, the one the estate keeps free of
builds, before the suite is sent, and the test computer then builds it
all again. A worker had to call the module's private
`Read-XmipTestComputer`, `Send-XmipTestComputerEstate` and
`Invoke-XmipTestComputer` directly to send without it. Needed: an audited
command compiling nothing to audit; a run sent to another computer
compiling nothing where it is sent from, its start and end audited by the
test computer, which builds anyway, and the record brought back with the
results; elsewhere, the record written through an operator module already
built, and kept until there is one.

Size: small to medium, a day.

## 420. From Git Bash, `Start-XmipTest -ComputerName` runs Git Bash's own tar and ssh

**At GA:** after GA. Only the estate's own suites send to a test
computer; a moving user never runs them.

Found 2026-12-06 by the workers: started from PowerShell inside Git Bash
on Windows, a suite sent to a test computer works only where Windows' own
`tar` and `ssh` stand ahead of Git Bash's on `PATH`. The estate calls
both by name: `tar` packs what is sent
(`Xmip/Send-XmipTestComputerEstate.ps1`, line 104) and unpacks what comes
back (`Xmip/Receive-XmipTestComputerEstate.ps1`, line 61), and `ssh` runs
every command there (`Xmip/Invoke-XmipTestComputer.ps1`, line 215). Git
Bash puts its own GNU tar and OpenSSH first, and GNU tar reads a path with
a drive letter's colon as a remote host's. Needed: each tool the sending
computer runs resolved to the one the estate expects and named when it is
another, or the paths handed to it in the form any tar takes, with a test
under Git Bash's `PATH`.

Size: small, half a day.

## 421. `Get-XmipTestStatus -ComputerName` exits with code 7 and says nothing in a non-interactive host

**At GA:** after GA. Only the estate's own suites run on a test computer;
a moving user never asks their status.

Found 2026-12-06 by the workers: asked from a PowerShell host that is not
interactive, as a worker's tool runs one, `Get-XmipTestStatus
-ComputerName` writes nothing and the process exits with code 7, where an
interactive console shows each run and its verdict. The remote path is
`Read-XmipTestComputer`, then `Invoke-XmipTestComputer` and
`ConvertFrom-XmipTestComputerStatus` (`Xmip/Get-XmipTestStatus.ps1`, lines
97 to 102); where the code comes from is not yet known. Needed: the cause
found, the status written and its exit code zero in any host, a run that
could not be read said in words, and a test that asks the status from a
host started with `-NonInteractive`.

Size: small, half a day.

## 441. `Install-XmipPrerequisite` on Ubuntu 24.04 installs a git below the estate's floor

**At GA:** after GA. A moving user runs nodes, which need no git; a
developer of the estate on Ubuntu 24.04 adds the git-core PPA or builds
git for the account meanwhile.

Found 2026-12-06 raising the Linux test computer's git for problem 220:
Ubuntu 24.04's own git is 2.43.0, below `prerequisite.toml`'s floor of
2.56, and `Install-XmipPrerequisite` installs it through apt
(`[prerequisite.git.linux] apt = "git"`), where a test computer's probe now
refuses it in words. The Linux test computer has 2.56.1 for its account,
built under `~/.local` against Ubuntu's own zlib and libcurl, their headers
taken from Ubuntu's archive by `apt-get download`, with no administrator.
Needed: on a Linux whose distribution's git is below the floor,
`Install-XmipPrerequisite` says so and prints how to reach the floor — the
git-core PPA where an administrator adds it, or the account's own build as
on macOS — rather than install a git the probe refuses.

Size: small, half a day.

## 442. RoundTrip's rounds over one in-process bus take each other's frames

**At GA:** after GA. The fault is the System Test's own, in its loopbacks;
no Location on a real line or bus shares its medium with a round of
another.

Found 2026-12-06 looking for what is left of problem 273 on the Mac, where
serial's sends said *sent, but what was taken back differs*. Linux says the
same: a roll of RoundTrip at brutal on the Linux test computer, one node of
every role but storage, gave that fault on 19 of serial's send leaves, and
on zigbee's, CAN's, M-Bus's, HART's and their wireless kinds', EtherCAT's,
PROFINET's, IO-Link's and Thread's leaves, 109 leaves in one run and 84 in
another. Each of those technologies' `loopback()` stands one medium for
every round, a line, a radio, a bus session or a device
(`serial/src/lib.rs`, an in-memory `Wire`; `zigbee`, a `LoopbackRadio`;
`can-bus`, a `Session`), and the relay drives a round's pairs from
`stress.workers()` threads at once (`relay.rs`), so two rounds over one
technology write to one medium and each reads whichever frame comes first.
`exchange.rs` says an adapter *holds a directory or nothing, never a live
socket*; these hold a live medium. The socket technologies bind a far end
of their own each round and do not meet it. The macOS test computer's roll
of the same day, 424 rounds, said the same over the same technologies
(problem 273). Needed: each round on a medium of its own, or the rounds
over one medium taken in turn, as one master takes a real line; the faults
the roll injects then the only ones these leaves show.

Size: medium, about a day.

## 446. No Receive Location, Send Port or Party names whom to ask

**At GA:** required. Finding out who has the answers about an endpoint is a
time-consuming part of integration work; an operator facing a failing
Receive Location or Send Port today finds no person, group or address in
Xmip to turn to.

The owner, 2026-12-08: *Every Send or Receive (Location) should have the
option for a Contact Individual, Group or Person. It is a time consuming
part of work. Finding out who has the answers.* He named the sources as a
directory, a name or an e-mail address.

Needed: an optional **Contact** on every Receive Location, Send Port and
Party: a person or a group. Where a directory is present (ADR-0009,
amendment 2026-12-08), the cluster file names the directory's entry and the
directory gives the name and address; with none, the TOML directory file of
problem 444 holds them. A plain name or e-mail address is accepted where no
entry exists. The contact reaches every surface in surface order: the ABI,
the command line, PowerShell and the GUI, where a failing Location, the
Dead Message Queue, an Instance and the Firewall & Proxy Report show it with its
tooltip. A contact is personal data (GDPR): the cluster file names it, the
directory keeps it, and Audit records who looked it up. ITIL's
configuration item owner is the nearest standard.

Size: medium, about a day; after the demo (the owner, 2026-12-08).

## 447. A Location names its own secret instead of its Party

**At GA:** required. The same Party reached by three Send Locations has
its secret named three times, and changing it means finding every Location
that names it.

The owner, 2026-12-08: *Good manners would be to declare a Party and use
that instead of using specific credentials on Receive and Send Locations.
One does not specify credentials on Locations, one does it with Party.*
And, the same evening: *have Party save its external, shared secrets, to
be reused within Xmip.*

Today a Party holds the identities it is recognized by and the ones Xmip
presents when reaching it (`[[parties]]`, ADR-0031, amendment 2026-10-01),
but the secret a Location presents is named on the Location,
`secret = "<name>"` (ADR-0019, amendment 2026-10-29).

Needed: a Party keeps the secrets shared with it, and every Location that
reaches it or receives from it reuses them. A Receive Location and a Send
Location name their Party, never a secret. The Party's `send` identity,
one per mechanism, names the secret Xmip presents to it, and its `receive`
identity says how it is recognized.
A system of one's own, the ERP among them, is a Party too. `secret` leaves
the Locations with every use, in the cluster file, the Reference
Environment, the designers and every surface. ADR-0019 and ADR-0031 are
amended when it is built.

Size: medium, about a day; after the demo, with 446 (the owner's Party
contact).

## 448. The System Tests' authority may sign for any name, and a tester trusts it

**At GA:** required. An authority a tester must trust signs for nothing
but the names a roll uses, a secure default (problem 453).

The owner, 2026-12-08, after trusting the System Tests' authority in his
own Windows store so that Edge would open the web tool: *That worked,
secure?*

The authority Initialize-XmipSystemTestAuthority keeps carries no name
constraints, and its key is kept unencrypted in
`.local-work/system-test/authority`, readable by the tester and the
system. A tester who trusts it, as the web tool needs, trusts a
certificate it signs for any site, not only the host on loopback.

Needed: the authority constrains what it may sign (RFC 5280, name
constraints) to the names a roll uses — loopback (`localhost`,
`127.0.0.1`, `::1`) for processes, and a roll's own names and addresses on
machines — so its key signs nothing a browser trusts for anyone else. It
is signed anew under the constraint for the key kept, as
`Issuer::named_or_made` signs it anew under its name (ADR-0009, amendment
2026-12-08), and a tester trusts it once more. Defect 90 of the surface
survey (one act that prepares the tester) prints that one trust step.

Size: small, a few hours; after the demo.

## 449. The Desktop check cannot follow a roll on another computer

**At GA:** after GA. The check is the estate's own suite's; a roll started on
the Windows computer, as processes or on machines, gives the Desktop its
snapshot, and no user runs the suite.

Found 2026-12-08 folding the suites that rolled the Reference Environment
into `Xmip.ReferenceEnvironment` (ADR-0028, amendment 2026-12-08). The
Desktop operations app is built for Windows alone, so the Desktop check runs
on the Windows computer at Idle priority and is SKIPPED, saying so, on
Linux and macOS; the Extension check runs there at Idle priority too. The
checks read the snapshot of the roll the same `Start-XmipTest` started, and
a roll as processes listens on the loopback address of the computer it
runs on, so a roll on the Linux test computer is out of the Windows
computer's reach; the roll takes no `-ComputerName` either (problem 222).
Needed: the checks on the Windows computer pointed at a roll on the test
computer, its snapshot read across the two over Xmip's own mutual
Transport Layer Security.

Size: medium, about a day.

## 450. No Location, Party or node says whose jurisdiction it is under

**At GA:** after GA. The Regulation Quest shows where Messages are sent as a
gap whose action is outside Xmip: record, for each Send Location, who runs
its destination and under which jurisdiction, from the agreement with that
Party (ADR-0072, amendment 2026-12-09).

Found 2026-12-08 adding the CLOUD Act, e-Evidence and the Data Act to the
Regulation Quest (ADR-0072, amendment 2026-12-08). Each asks who may order
a provider to produce or disclose what it holds, and a Send Location's
destination is run by someone: under which jurisdiction is not said
anywhere in a configuration, and Xmip never reads it from an address or a
name (nothing at runtime reads meaning from a name). A database server
someone else runs, and the machines a node runs on, are the same question.

Widened 2026-12-09 (ADR-0072, amendment 2026-12-09). The foreign laws that
reach what a provider holds — FISA 702, FISA, Executive Order 12333,
National Security Letters, the Investigatory Powers Act, the National
Intelligence Law, the Yarovaya Law, the Assistance and Access Act and the
IT Act — ask the same of each jurisdiction. And the country matters as
well as the jurisdiction: Bokföringslagen keeps accounting records in
Sweden, or where 7 kap. 3 a § allows once Skatteverket is told (7 kap. 2
och 3 a §§), and Yarovaya Law, 152-FZ Article 18(5), asks a Russian
citizen's personal data in Russia. In which country a Storage node or a
database server keeps its data cannot be declared either.

Needed: a declared jurisdiction, on a Party (beside problem 446, whom to
ask on Locations and Parties) or on the Location, Storage node or database
server itself, which the exposure requirements read: a destination under
a declared jurisdiction evidence or a gap by what the installation
declares, never by guess. Beside it the country a Storage node or a
database server keeps its data in, which Bokföringslagen's *Kept in
Sweden, or where 3 a § allows* reads.

Size: medium, about a day, with 446.

## 451. No Location says that it reaches an AI system or carries its output

**At GA:** after GA. The AI Act's deployer duties fall on the organization,
and the Quest shows which flows reach an AI system as a gap not yet
available in Xmip.

Found 2026-12-08 adding the AI Act to the Regulation Quest (ADR-0072,
amendment 2026-12-08). Whether a Location's far end is an AI system
(Article 3, points (1) and (4)), and whether a Send Location carries
content an AI system generated (Article 50(4)), cannot be declared; human
oversight (Article 26(2)) has no way to hold a Message for a person's
review before a flow sends it on.

Needed: a declaration on the Location that its far end is an AI system,
which the Quest reads for Article 3 and Article 26; a declaration on a
Send Location that it carries generated content, with a marking the Send
Port may add; and a hold for review, a Message waiting on a person's act as
a suspended Message waits on a Resume.

Size: medium, a few days.

## 452. No Stream says the personal or patient data it carries

**At GA:** after GA. GDPR's right of access, erasure and records of
processing, and PDL's access logged by patient, show as gaps not yet
available in Xmip.

Found 2026-12-08 adding PDL to the Regulation Quest (ADR-0072, amendment
2026-12-08). Which Streams carry personal data, or patient data, and which
field names the person or the patient, cannot be declared, so no record
of the audit names the patient whose data was read (4 kap. 9 a §
HSLF-FS 2016:40), nobody can be told who accessed their data (8 kap. 5 §
PDL), one data subject's data cannot be found (GDPR Article 15), and the
flows carrying personal data cannot be listed (Article 30). ADR-0072's
*Erasure is of the identity* (decided 2026-11-08, not built) rests on the
same declaration: a Stream declares its identifying fields, which are
sealed under the person's own key.

Needed: a Stream declares that it carries personal or patient data and
the fields that identify the person, as Promote declares what it reads;
the audit records the identity a reading concerned; the Quest reads the
declaration for every requirement above.

Size: large, a week with the per-subject keys.

## 453. Xmip conformant as a product: the Cyber Resilience Act's duties

**At GA:** required. Placed on the market, Xmip owes the reporting of
Article 14 from that day, and its other duties from 2027-12-11; which
duties, a manufacturer's or an open-source software steward's, is decided
before.

Gathered 2026-12-08 from problems 274, 280 and 448, which point here
(ADR-0072, amendment 2026-12-08). The owner, 2026-12-08: *If Xmip is going
anywhere it has to be conformant and help end users to be conformant.*
The Regulation Quest helps an installation; this is Xmip itself, as a
product with digital elements under Regulation (EU) 2024/2847, the Cyber
Resilience Act. In force since 2024-12-10; Article 14 applies from
2026-09-11, Chapter IV from 2026-06-11 and the rest from 2027-12-11
(Article 71). On 2026-12-08 EUR-Lex lists it amended by Regulation (EU)
2025/327 from 2027-03-26 (Articles 13(4), 31(3) and 32(5a), on electronic
health record systems), completed by Commission Regulations (EU) 2025/1535
and 2026/881, and an amendment proposed, COM(2026) 590.

First, for the owner: whether Xmip is placed on the market by a
manufacturer, or is free software an open-source software steward looks
after (Article 24), which the Act treats differently and which decides the
duties below. And its class: Xmip's core function is integration, not one
of Annex III; its cluster authority issues certificates, as Annex III,
class I, point 9 names, and Article 7(1) says integrating such a function
does not in itself make the product important. Unless the owner reads it
otherwise, the manufacturer's own assessment (Article 32(1)) applies.

| Duty | Article | What Xmip has | What is missing |
| --- | --- | --- | --- |
| Designed to the essential requirements, on a documented risk assessment kept through the support period | 13(1) to (4); Annex I, Part I | Encryption of its own traffic and storage (ADR-0063), operator identity and roles (ADR-0009), an audit chained record to record (ADR-0062, ADR-0070), offline by default (ADR-0045) | The cybersecurity risk assessment, written and kept |
| Secure by default | Annex I, Part I, (2)(b) | Offline by default; a node's slice signed and a hand edit refused | Problem 448, the System Tests' authority; problem 410, a node's key left readable by deploy |
| Confidentiality and data minimization | Annex I, Part I, (2)(e) and (g) | Records sealed at rest; Xmip's own TLS | Masking personal data in logs and traces (ADR-0072's GDPR row) |
| Permanent removal of data and settings | Annex I, Part I, (2)(m) | Retention and archiving built (ADR-0040) | Retention not in the node; erasure of the identity (problem 452) |
| Due diligence on third-party components; a component's vulnerability reported to its maintainer | 13(5) and (6) | — | The diligence recorded per component, and a way of reporting upstream |
| An SBOM; dependencies checked against advisories | Annex I, Part II, (1) | — | Problem 280 |
| Vulnerabilities handled for a support period of at least five years, a coordinated disclosure policy | 13(8); Annex I, Part II, (2) and (5) | `SECURITY.md`: private reports through GitHub, coordinated disclosure | The support period set; problem 274, advisories at GA |
| Security updates distributed securely, kept available ten years | 13(9); Annex I, Part II, (7) and (8) | — | Problems 42 and 280, signed packages and a signed release |
| Identification, contact, a single point of contact, instructions, the support period's end | 13(15) to (19); Annex II | `README.md` names a Linear release's support end (`release-model.md`); the organization xmip-io | Problem 270, the manual; the single point of contact |
| Technical documentation, conformity assessment, EU declaration of conformity, CE marking | 13(12) and (13); 28; 30; 31; 32; Annex VII | — | All of it |
| Reporting an actively exploited vulnerability and a severe incident: early warning in 24 hours, notification in 72 hours, final report | 14 | — | The procedure, to the coordinating CSIRT and ENISA through the single reporting platform |

The AI Act lays no provider duty on Xmip: neither Forgiving Floating
Predictive Design nor the Xmip MCP Server is an AI system under Article 3,
point (1) (ADR-0072, amendment 2026-12-08).

The Product Liability Directive, added 2026-12-09 (ADR-0072, amendment
2026-12-09): Directive (EU) 2024/2853 on liability for defective products.
Software is a product (Article 4(1)). It applies to products placed on the
market or put into service after 2026-12-08 (Article 2(1), as the
corrigendum of 2026-05-07 reads it), Directive 85/374/EEC repealed from
2026-12-09 and still applying to earlier products (Article 21); the member
states transpose it by 2026-12-09 (Article 22(1)). Sweden's new
produktansvarslag, prop. 2026/27:12, adopted by the Riksdag on 2026-11-25
(rskr. 2026/27:32), applies from 2027-01-01; its SFS number was not found
on 2026-12-09. It asks nothing to be done: it makes the manufacturer
liable, without fault, for the damage a defective product causes (Article
8). A product is defective where it lacks the safety a person is entitled
to expect, safety-relevant cybersecurity requirements among what is
weighed (Article 7(1) and (2)(f)), and a manufacturer is not exempt where
the defect is due to a lack of software updates or upgrades necessary to
maintain safety, within its control (Article 11(2)). A claim is limited to
three years (Article 16(1)) and expires ten years after the product was
placed on the market, twenty-five for a latent personal injury (Article
17). Free and open-source software developed or supplied outside a
commercial activity is outside it (Article 2(2)): the first question
above decides this Directive too. What keeps Xmip from a defect is what
the Cyber Resilience Act asks above, security updates through the support
period first; nothing more is built for it.

Needed: the owner's answer to the first question; then each missing duty,
most of it in the problems named, the rest — the risk assessment, the
support period, the single point of contact, the technical documentation
and declaration, the Article 14 procedure — written once, beside
`SECURITY.md`.

Size: large, a week of records once the first question is answered.

## 462. No Location says that it signs, seals or validates what crosses it

**At GA:** after GA. eIDAS shows advanced seals and their validation as
gaps whose action says what closes them outside Xmip, and an AS2, AS4 or
Peppol user signs and validates as the technology configures it meanwhile.

Found 2026-12-09 adding eIDAS to the Regulation Quest (ADR-0072, amendment
2026-12-09). What crosses a Location may carry an electronic signature or
seal: an AS2 Message an S/MIME signature and a signed receipt (RFC 4130),
an AS4 Message a signature. Whether a Send Location's technology signs or
seals what it sends, with a key under the organization's sole control
(Regulation (EU) No 910/2014, Articles 35(1) and 36), and whether a
Receive Location's validates the signature or seal on what it receives,
against which certificates (Articles 32, 32a and 40), is set inside each
technology's own settings, if at all, and no Location says it in a form
the Quest reads. Xmip never reads it from an address or a name.

Needed: each technology that signs, seals or validates says so through a
capability the Quest reads — the key, its holder and whether a qualified
certificate on a qualified device stands behind it — so the two eIDAS
requirements are evidence or a gap by what the installation configures.

Size: medium, a day or two across AS2, AS4 and Peppol.

## 463. A node reads no retention window

**At GA:** after GA. Every regulation asking how long something is kept
shows a gap, and the installation keeps its audit and archive as asked
outside Xmip meanwhile.

Found 2026-12-09 adding NIS2, EHDS and Bokföringslagen to the Regulation
Quest (ADR-0072, amendment 2026-12-09); PDL (five years, 4 kap. 9 b §
HSLF-FS 2016:40) and the AI Act (six months, Article 26(6)) showed the
same gap on 2026-12-08. Retention and archiving are built (ADR-0040), and
not in the node: a node's configuration says nothing of how long what it
keeps is kept, so the Quest cannot read it. NIS2 asks logs kept for a
period set in advance (4 kap. 21 § MCFFS 2026:11; Implementing Regulation
(EU) 2024/2690, Annex, point 3.2), EHDS the information on each access at
least three years (Article 9(2)), and Bokföringslagen accounting records
through the seventh year (7 kap. 2 §).

Needed: a retention window per data domain in the node's configuration,
the audit's among them, which the node keeps to (ADR-0040's retain, then
archive) and the requirements read: a window at least as long as a
regulation asks evidence, a shorter one or none a gap.

Size: medium, a day or two with the archive's wiring.

## 464. No operator is asked for a second factor

**At GA:** after GA. A BizTalk Server user signs in as Windows lets them,
and an organization asking a second factor puts it in front of the
operator's computer meanwhile.

Found 2026-12-09 adding NIS2, DORA and KSF to the Regulation Quest
(ADR-0072, amendment 2026-12-09); PDL asked it on 2026-12-08 (3 kap. 15 §
2 HSLF-FS 2016:40). An operator reaches a node by the operator certificate
issued to them (ADR-0034) or the account its process runs as (ADR-0009),
and Xmip asks no second factor. NIS2 asks multifactor authentication where
appropriate (Article 21(2)(j)), DORA strong authentication (Article
9(4)(d)), KSF SFBK_AUT in its higher components.

Needed: a second factor an operator gives at sign-in, by a standard —
a certificate on a hardware token or a platform authenticator — so the
Quest's *Multifactor authentication* reads it from the node's
configuration; with problem 433, a role granted by a directory group, a
directory that asks one already counts.

Size: medium, a few days.

## 465. An inbound attempt the machine's firewall drops is counted nowhere

**At GA:** required. The Firewall & Proxy Report says what Xmip attempted on
both sides of the firewall, as the owner asked it to.

The owner, 2026-12-08: *The firewall report has to be done. Open and
closed, what are Xmip banging*. The Firewall & Proxy Report counts what a node
attempts, and what reached it, at the transport (ADR-0072, amendment
2026-12-08, clause 4): a send refused on its way is counted refused, and a
Stream that arrived was let through. A far end's attempt that the
machine's own firewall drops before it reaches the node is never seen by
Xmip, so a closed inbound crossing reads *closed* however often a far end
knocks on it.

Needed: on machines, the node reads the drops its machine's firewall logs
for the ports and paths the firewall file declares — Windows Defender
Firewall's log of dropped packets, nftables' or firewalld's logged drops on
Linux, the packet filter's log on macOS — and counts each at its crossing
as an inbound attempt refused, carried and published as the rest are
(`runtime::crossed`). A run as local processes has no firewall to log; the
far ends' own guard, which refuses a forbidden pair before it writes
(ADR-0028, amendment 2026-12-08), records the attempt in its stead.

Size: about three hours; after the demo.

## 470. Xmip speaks no TLS to a proxy itself

**At GA:** after GA. A proxy a BizTalk Server or MuleSoft user names is
almost always `http://`, the tunnel inside it carrying the far end's TLS;
an `https://` proxy is refused in words until this is built.

Filed 2026-12-09 with ADR-0079. `[proxy] reach`
and `HTTPS_PROXY` naming an `https://` proxy are refused as the node
starts (`proxy::Kind::of`). Needed: Xmip's own TLS to the proxy, the
tunnel's TLS to the far end inside it, and the proxy's certificate held
to the node's anchors. Size: medium, a day.

## 471. No proxy auto-configuration: PAC files and WPAD

**At GA:** after GA. A server's proxy is set statically by IT (WinHTTP,
the environment); a PAC file is a desktop's, and a node that cannot read
one reaches through the static setting, which the Firewall & Proxy Report shows.

Filed 2026-12-09 with ADR-0079. WinHTTP's
auto-detect flag and a PAC URL in its setting are read as no proxy, and
so is macOS's `ProxyAutoConfigEnable`. A PAC file is JavaScript, and
evaluating it is an engine Xmip does not carry. Options: (A) read the
common PAC forms — a `FindProxyForURL` returning one `PROXY` for every
host but a `shExpMatch`/`isInNet` list — without an engine; (B) ask the
platform (WinHTTP's `WinHttpGetProxyForUrl`) on Windows alone. Lean: B on
Windows, A elsewhere. Size: medium, two days.

## 472. A proxy login by Negotiate or NTLM

**At GA:** after GA. A proxy asking a Windows login of a service is met
by a proxy exception for its machine account in most estates; Basic and
SOCKS5's user and password are built.

Filed 2026-12-09 with ADR-0079. A `407` asking
`Negotiate` or `NTLM` is refused naming the proxy. Needed: the CONNECT
handshake in two rounds, `xmip-core-library-ntlm`'s messages and the
Kerberos mechanism's ticket, held to one connection. Size: medium, two
days.

## 473. Datagrams through a SOCKS5 proxy

**At GA:** after GA. The UDP transports (syslog, SNMP, CoAP) reach a far
end on the network they are on; no BizTalk Server adapter tunnels UDP.

Filed 2026-12-09 with ADR-0079. SOCKS5's UDP
ASSOCIATE (RFC 1928 section 7) would carry them; `net::reach` is TCP's.
Size: small, half a day, once a datagram seam exists in `net`.

## 474. A node does not publish its own reach

**At GA:** after GA. The Firewall & Proxy Report probes from where it is
composed; what each node met reaching through its proxy is in its audit,
not yet in the Report.

Filed 2026-12-09 with ADR-0079. The Report counts what the nodes attempted
from their publication (`observe::Crossing`); a node could publish, beside
each attempt, the route it took (through, bypassing, direct) and who said
it (node, environment, platform), so the Report sets the node's own reach
beside the infrastructure's settings. Size: medium, a day.

## 475. macOS's proxy setting is read by `scutil`

**At GA:** after GA. A macOS node is a developer's; the setting read is
the same one SystemConfiguration answers.

Filed 2026-12-09 with ADR-0079. The proxy
library runs `/usr/sbin/scutil --proxy` and reads its print
(`proxy::platform::scutil`). SystemConfiguration's
`SCDynamicStoreCopyProxies` answers the same without a process, and needs
an unsafe file of its own (ADR-0050). Size: small, half a day on the Mac.

## 476. The PROXY protocol v1, its text form

**At GA:** after GA. HAProxy, NGINX, Azure's and AWS's load balancers all
write v2; v1 is an older HAProxy's.

Filed 2026-12-09 with ADR-0079. A trusted proxy
writing `PROXY TCP4 …` is refused as one whose header is not there. Size:
small, an hour.

## 477. Reaches outside the transports dial directly

**At GA:** required. A node behind a proxy whose LDAP directory, OAuth2
introspection, OPA or ACME authority is outside the network reaches none
of them, where a BizTalk Server or MuleSoft user's integration reaches its
far ends.

Filed 2026-12-09 with ADR-0079. The transports
and the SQL clients reach through `net::reach`; the LDAP directory
(`channel.rs`), OAuth2 token introspection (`introspection.rs`), the OPA
client and the ACME client still call `net::connect`. Each is a crossing
and moves to `net::reach`, its tests with it. Size: small, half a day.

## 479. The root's service and measured tests do not compile with every feature

**At GA:** required. What a user is told the service and its figures do is
proved by these tests, and they prove nothing while they do not compile.

Found 2026-12-10 landing the Firewall and Proxy round. Built with
`--all-features`, the root's test targets `xmip-service` and `measured`
import `xmip_observe::Act`, which is gone, and call `Remote::act` the way
it was asked before it changed (`.src/test/service/main.rs`,
`started.rs`, `door.rs`, `operate.rs`; `.src/test/measured/main.rs`).

Needed: each test asks an act as `Remote::act` takes it now; the fix
waits in the redo now under way, and lands with it.

Size: small, an hour once the redo lands.

## 480. A Linux test computer's copy of the estate has no TypeScript, so the roll's Extension check fails there

**At GA:** not needed. The System Tests' own check on the Linux test
computer, which no user runs.

Found 2026-12-10 landing the Firewall and Proxy round. The roll's
Extension check builds the VS Code extension with TypeScript's native
compiler, 7.0.2, as `prerequisite.toml`'s `[archive.typescript]` names it
(`Build-XmipExtension`); the Linux test computer's copy of the estate has
none, so every roll there fails the check before it reads the extension.

Needed: that copy is given the compiler as the estate's computer is,
`Install-XmipPrerequisite -Install -IncludeOptional`, or the check says
the tool is missing and is skipped where no extension is built.

Size: small, under an hour.

## 484. Xmip.Internal's format step and `cargo fmt --check` order one file's imports apart

**At GA:** not needed. The landing's own format check, which no user runs.

Found 2026-12-10 landing the Firewall and Proxy round: in
`xmip-core-transport-nfs`, the format step `Start-XmipTest -Suite
Xmip.Internal` runs and `cargo fmt --check` disagreed on the order of one
file's imports, so one passed what the other refused.

Needed: the two read one configuration, so a file either formats passes
the other.

Size: small, an hour.

## 485. A Storage node started before the other refuses to accept work

**At GA:** required. A deploy starts a cluster's Storage nodes one at a
time, and the first refuses to start.

Found 2026-12-10 landing the Firewall and Proxy round, with the fix of
problem 479 tried: `xmip-service`'s test
`failover::every_file_dropped_arrives_once_when_the_primary_storage_node_stops_in_order_and_returns`
starts the test cluster's first Storage node alone, and it exits at
accept-work: *what is paused on `xmip:///<cluster>/node/<first Storage node>`
could not be read: Xmip Storage: no Storage node answered*. Since 2026-12-09 a node reads
what is paused on it from Xmip Storage as it starts (`scope_pause`), and a
Storage node is promoted only once every one listed answers (`persist`'s
`standby`), so the first started has no primary to read from. The other
19 tests of `xmip-service` pass.

Needed: a node started before Xmip Storage has a primary waits for one
before it reads what is paused on it, or a Storage node reads it from its
own copy.

Progress, 2026-12-15: the service failover fixture now launches both Storage
processes before awaiting either's acceptance, as the runtime's Storage
fixtures already do. Its failover and whole-file assertions are unchanged.
This removes a bootstrap ordering deadlock from that test; it does not change
the production refusal when a peer arrives after the settlement bound. That
behavior remains open here.

Size: small, a day.

## 640. A file a broken receive held lies claimed until its node starts again

**At GA:** after GA. An SFTP file whose receive broke is received when its
node starts again, as problem 361's is, never lost; the file transport
strands one only where a turn's write and its removal both fail.

Found 2026-12-09 by the transport redo, under
`module/core/capability/transport`:

- An SFTP arrival let go without a verdict is returned through a request
  on the receive's channel (`sftp/src/connection.rs:156`). Where the
  harvest broke, that channel is closed: `Claiming::told` never runs, the
  file is not held, and it lies claimed until its node starts again,
  though the claim says a return never waits for a restart.
- A harvest that breaks after its listing went out drops its error
  (`sftp/src/connection.rs:225`): the arrivals say only that the
  receive's channel closed.
- The file transport removes a turn whose write failed; where the removal
  fails too, the turn is left naming no whole claimant
  (`file/src/directory.rs:70`). A node's start removes only its own
  earlier starts' turns, so that file is never claimed again.

Needed: an arrival a broken harvest let go returned through the claim
rather than the closed channel, and the harvest's error handed to each
arrival; a turn that names no whole claimant removed at the next listing;
a test of each.

Size: small, a day.

## 641. Transport details: Service Bus, Redpanda, IO-Link, CAN, a SQL Server row, a type's name, two README forms

**At GA:** after GA. Each is narrow: an answer without a field Azure
Service Bus and Redpanda always send, an IO-Link device stricter than
Xmip's own, a CAN read asked not to wait, the SQL Server far end Xmip's
tests stand up, and the words of one type and two examples.

Found 2026-12-09 by the transport redo, under
`module/core/capability/transport`:

- Azure Service Bus reads a peek-lock answer without `SequenceNumber` as
  sequence 0, without a word (`azure-service-bus/src/client.rs:137` to
  `:140`, `unwrap_or(0)`). Refusing it refuses an answer taken today, so
  the redo left it.
- Redpanda reads a broker its Admin API lists without `node_id` as node
  -1 (`redpanda/src/admin.rs:104` and `:131`); a refusal changes what a
  Location sees, so the redo left it.
- IO-Link's ISDU transfer counts its writes' FlowCTRL from 1 after
  `START` (`io-link/src/lib.rs:224`) and its reads' from 0 (`:243`). The
  two disagree, and Xmip's own device ignores the count, so no test sees
  which one a device refuses.
- A SocketCAN read asked to wait zero blocks for good
  (`can-bus/src/bus.rs:94` to `:97`): `socket2` 0.6.5 turns
  `Some(Duration::ZERO)` into a `timeval` of zero, which `SO_RCVTIMEO`
  reads as no timeout.
- The SQL Server far end writes a row beside its column metadata with
  `zip` (`mssql/src/token.rs:166`), so a row shorter than its COLMETADATA
  makes a malformed frame and a longer one is cut without a word.
- AMQP's public login type (`amqp/src/client/login.rs:10`) carries in its
  name the word the estate says as *secret* or *login*; RabbitMQ and the
  declaration crate's feature use it.
- Configuration examples in two forms: the READMEs of file, ftp and
  Google's object storage write `[[applications.send_ports]]`, those of
  aws-s3, azure-blob, nfs, smb and webdav `[[send_locations]]`.

Needed: Service Bus's and Redpanda's answers refused in words where the
field is missing; IO-Link's two counts one rule, checked against the
specification; a CAN read of zero through the read that does not block;
the SQL Server row's length checked against its metadata and refused; the
AMQP type renamed with its users; one form in every README, the owner's to
choose.

Size: small, a day for all.

## 642. Kafka keeps two copies of each produced record

**At GA:** after GA. A producer writing straight into a node costs one
more copy of each record's value: time, never a failure a moving user
meets.

Found 2026-12-09 by the transport redo: the Kafka session, the far end a
test stands up and what a Location runs that lets a producer write
straight into Xmip, appends each produced record to its log and hands up
a `Taken` with a copy of its value
(`module/core/capability/transport/kafka/src/session/log.rs:165`,
`record.value.clone()`; line 147 before the redo). The log keeps the
record for a Fetch, and `Taken`'s bytes are a `Vec<u8>` of its own, so an
`Arc<[u8]>` in the log alone would still copy once. AMQP's and ActiveMQ's
sessions keep the same two owners (`amqp/src/session.rs`,
`activemq/src/session.rs`).

Needed: the parent's `Taken` holding shared bytes, `Arc<[u8]>`, so the log
and the arrival share one allocation; the three sessions moved onto it.

Size: small, half a day.

## 643. A transport error keeps its cause as text alone

**At GA:** after GA. An operator reads why a send or a receive failed in
words either way; what is lost is the cause as a value a caller can ask,
which a module's author misses, never a moving user.

Found 2026-12-09 by the transport redo, which gave every private function
of the transport crates its crate's error type (problem 650) and left the
public error types for the round after it, layer by layer from the
bottom, so that no owner breaks another's crate. `classify` turns an
`io::Error` into text
(`module/core/capability/transport/.src/error.rs`), so `source()` is
lost, and the transport tree calls it 315 times. Keeping the cause takes,
in `xcore::declare_retryable_error!`, a cause field
(`Option<Arc<dyn Error + Send + Sync>>`, since `io::Error` is not
`Clone`) with `PartialEq` and `Eq` written by hand, `source()` and a
constructor; `From<TransportError> for xcore::Failure` carrying the cause
or dropping it; and `Display` no longer repeating the cause, which
changes the text an operator reads. Four struct literals in the parent
and some 42 in 28 leaves break.

Needed: the cause kept as a value through `declare_retryable_error!` and
`classify`, said once in `Display`, and handed on by `xcore::Failure`.

Size: medium, two days.

## 644. A setting is read by its name, so a misspelled name compiles

**At GA:** after GA. A misspelled name is a slip in Xmip's own code,
which the declaration tests catch where they cover it; a moving user
meets it only as a defect that escaped them.

Found 2026-12-09 by the transport redo: a technology reads each setting by
its name as text, `settings.text("topic")`
(`module/core/capability/transport/kafka/src/lib.rs:256`), and a
misspelled name compiles, then panics as the Location opens
(`module/foundation/core/src/settings/read.rs:314`), or reads as absent
through the `optional_*` forms. Some 150 reads by name in 40 transport
files. Not built in the redo.

Needed: a settings struct for each technology,
`#[derive(Deserialize)]`, from which its declaration is made, so each
name is written once and the compiler holds every read of it.

Size: large, a week across the transports.

## 645. Test addresses outside the documentation ranges

**At GA:** after GA. Test values and one module's documentation, which no
moving user configures.

Found 2026-12-09 by the transport redo, which moved the transports' test
addresses into the ranges RFC 5737 keeps for documentation (KNX's and
mDNS's into 192.0.2.0/24) and left these in 10.0.0.0/8, a private range
real networks use, under `module/core/capability/transport`:
`dds/src/lib.rs:369`; `dhcp/src/lib.rs`, its module documentation
(line 29) and tests (lines 390 to 446); `dhcp/src/message.rs:352` to
`:385`; `modbus/src/lib.rs:444`; `snmp/src/lines.rs:109`;
`snmp/src/pdu.rs:373`; `ssdp/src/lib.rs:322` to `:502`.

Needed: each moved into 192.0.2.0/24, 198.51.100.0/24 or 203.0.113.0/24.

Size: small, an hour.

## 646. The Unix socket loopback names its socket in the system's temporary directory

**At GA:** after GA. The loopback is the round a technology's tests and
checks run, never a user's Stream.

Found 2026-12-09 by the transport redo: the unix-socket loopback names its
socket under `std::env::temp_dir`
(`module/core/capability/transport/unix-socket/src/lib.rs:304`,
`fresh_path`). The proposed `clippy.toml` disallows `std::env::temp_dir`
in favor of `file::temporary::Folder`, a folder of the caller's own,
removed when dropped; but `Folder` is compiled under the file library's
`test-support` feature alone (`module/core/library/file/src/lib.rs`,
line 31), and the loopback with the leaf's default feature, so the leaf
cannot take it.

Needed: one of three: `Folder` compiled outside `test-support`, the
loopback behind `test-support`, or the call kept with
`#[expect(clippy::disallowed_methods, reason = "...")]`, chosen with the
lint list.

Size: small, an hour.

# Decided in a record, not built

Recorded 2026-12-06, when the register became the one place for what is
to be done (`ROADMAP.md` the order): each holds a decision an ADR records
as decided and not built, which no problem held. Numbered from 430: 332
to 429 are kept for the problems recorded in work waiting to land.

## 430. A node refuses every Port and Location that attaches a Preparation Step, Promotion, Demotion or Transformation

**At GA:** required. A BizTalk user's pipelines and port maps, and a Mule
user's DataWeave, are refused by every node.

Decided 2026-10-22 (ADR-0066, amendment 2026-10-22): a node runs compiled
units for Preparation, Promotion, Demotion, Transformation and Debatch,
attached to Ports and Locations. Not built: every attachment is refused at
start (`configure::step::unrun`, called from the runtime's
`src/running/starting.rs`). Pieces are held apart — a Promote unit from a
module (150), the other tables across the module boundary (151), Debatch
(47), the CMS and XSLT engines (52, 53); this problem holds the whole, a
node that runs what is attached.

## 433. Refresh and verify provisioned directory membership

**At GA:** required. Installed Operations uses the administrator-provisioned
[offline snapshot](../architecture/deployment-model.md#offline-directory-membership).
Group identifiers, validity, directory and cluster scope are checked.
Administrators provision the baseline and approve each update. The
[native distribution tool](../architecture/deployment-model.md#provision-and-distribute-membership)
automates delivery over authenticated SSH. Each authorization checks the
locked checkpoint on an administrator-protected volume outside the host
restore set. Fresh processes test restored membership and legacy state,
conflicting contents, expiry and clock rollback. [Directory export and host setup](../architecture/deployment-model.md#export-directory-membership)
now support AD security groups, Linux NSS rosters and existing service
identities. Processes tests remain file-based. The AD tests use fixtures.
Before closing, verify a deployed VM or container against a live directory,
including managed service accounts, directory-backed NSS, the restricted
SSH login, remote identity mapping and backup isolation during recovery.
Runtime authorization stays offline.

## 434. A Peppol Send Location finds an access point only in its own directory, never through the SML and SMP

**At GA:** required. A user sending e-invoices reaches only the receivers
typed in by hand.

From the order of 2026-09-05, item 2, held by no problem until 2026-12-06:
peppol's SMP lookup. `xmip-core-transport-peppol` says the SMP lookup is
not written (`src/lib.rs`).

## 435. A channel binding is checked only as `tls-server-end-point`

**At GA:** after GA. The peers a BizTalk or MuleSoft user meets bind to
`tls-server-end-point`, which is built; `tls-exporter`, TLS 1.3's binding,
can follow.

From the order of 2026-09-05, item 2, which named `tls-unique` (ADR-0054:
`tls-server-end-point` is the only channel type built). TLS 1.3 defines no
`tls-unique`; RFC 9266 gives it `tls-exporter` instead, so what is needed
is `tls-exporter`, not `tls-unique`.

## 437. Nothing spawns a Xmip Host Subprocess, so no work runs apart from its Host Service

**At GA:** after GA. Work a BizTalk user keeps in a host instance of its own
runs in the node's one Host Service meanwhile.

Decided 2026-10-06 (ADR-0018 and ADR-0053, amendments 2026-10-06): a Xmip
Host Subprocess, named `<parent>-<short word>`. Not built: nothing in the
runtime spawns one.

## 438. A Send Port configures retry alone, and no other resilience guard

**At GA:** after GA. A BizTalk Send Port's retry and backup transport are
there (`retry`, `failover = "next"`); circuit breakers and rate limits can
follow.

Decided 2026-11-14 (ADR-0048, amendment 2026-11-14): a Send Port Group, a
Send Port and a Send Location each configure guards as Polly's are —
timeout, circuit breaker, fallback, rate and concurrency limits, hedging.
Built: a Send Port's `retry` (`xmip-core-configure`'s `port.rs`). Not
built: the other guards, and a refusal by how a send completes. Problem 58
holds making resilience pluggable, not these.

## 439. The web host runs on the operator's computer, never on a node declaring the monitoring role

**At GA:** after GA. A BizTalk operator runs the Administration Console from
their own computer too.

Decided 2026-11-13 (ADR-0056, amendment 2026-11-13): the monitoring role
gathers the cluster, and the web host runs on the monitoring node itself.
Built: a monitoring node reads the others over the operate plane. Not
built: `Start-XmipOperationWeb` starts the web host on the operator's
computer, and no deploy hosts it on a node.

## 440. A node serves no alive listener, so no heartbeat passes between nodes

**At GA:** after GA. Membership through Xmip Storage already says which
nodes are up, as BizTalk reads its host instances from the MessageBox.

Decided 2026-10-13 (ADR-0067, amendment 2026-10-13): a listener per
purpose — operate, alive, Storage and sync. Built: operate, and Storage
(2026-10-22). Not built: nothing reads `[alive]`; `[sync]` is problem 19's.
Open, the owner's: whether an alive listener is still wanted now that
membership runs through Xmip Storage.

## 444. Where no directory is present, no TOML directory file signs the current user in

**At GA:** required. A BizTalk Server administrator works as the Windows
user signed on, granted by Windows groups; with no directory, a Xmip
operator holds only a role the run states for every caller, or none.

Decided 2026-12-08 (ADR-0009, amendment 2026-12-08; ADR-0077, amendment
2026-12-08): sign-in is by the current user; where a directory is present
the current user is matched against it, always; where none is, a TOML
directory file defines users, groups and permissions. The 2026-12-24 amendment restricts
`*` to explicit Development and Test of Xmip itself. VM deployment can
resolve it for an explicit Operator. Not built: a surface's role
comes from `RoleAssignment` in `Xmip.Surface` — a role the run states, else
the System Tests' `TesterDirectory` where the configuration says
`Directory = "tester"`, else Observer — and a node's from its `[operate]`
lists, where the System Tests list the account their run runs as by its
name (`served::given`). Problem 433 holds the directory's side: which
directory group means which role.

Needed: the directory file read once, beneath every surface and node, its
`*` honored only in explicit Development or Test of Xmip itself where
no directory is present; then `TesterDirectory`, `Directory = "tester"`, `Xmip:Tester` and
`Start-XmipOperationWeb -Tester` deleted with every use. It waits on the
record's questions: the file's name and place, its tables,
a node's `[operate]` lists and a role the run states.
What a permission grants is problem 324's set of roles.

Asked of the owner 2026-12-08: build before the demo of 2026-12-18 or
after.

Size: medium, about two days once the questions are answered.

## 454. No install in one step: the first node takes a build and three commands

**At GA:** required. A BizTalk user runs one setup and a Mule user one
download; a Xmip newcomer builds from source, or unpacks the archive and
runs `xmip-service --install`, then edits and signs on their own.

Decided 2026-12-09 (ADR-0078 clauses 1 and 7): one package per system runs
the command line's `install`, which creates the cluster's authority in the
person's own
Xmip folder, makes the installing account the first Administrator with an
operator certificate, writes a starter `cluster.xmip` in a folder of the
person's own, signs the first node's slice and places it with the
authority's certificate, registers and starts the service, writes
`cli.toml`, and installs the VS Code extension where VS Code is present.
The logic is one module, `xmip-core-install`, behind the C ABI, mounted
among the operation modules as its first code lands (ADR-0078 clause 7);
its callers are
the packages, the command line's `install`, `Install-Xmip` and the extension's
`xmip-lsp`, in the surface order.

Not built: no module, no command, no cmdlet; `xmip-service --install`
(`.src/service/install.rs`) does the layout and the service and signs with
an authority beside the node's configuration (`signed::signed_beside`).
Needed: the module and its four callers, then `xmip-service --install` and
`--uninstall` deleted with every use. The first Administrator waits on
problems 324 and 444; the packages are problem 42; the authority's one
place is problem 455.

## 455. The cluster's authority is kept in three places

**At GA:** required. A BizTalk group keeps its master secret on one server;
a Xmip cluster's signing authority may sit beside a one-node install's
configuration, in the account's own Xmip folder, or in an environment's
private state, and a slice signed in one place is refused by a node that
pinned another.

Decided 2026-12-09 (ADR-0078 clauses 1 and 4; ADR-0031, amendment
2026-12-09): slicing, signing and issuing a node's certificate happen only
where the authority is held, `authority/<cluster>` in the operator's own
Xmip folder (`signed::own_authority`). Not built: `xmip-service --install`
keeps one beside the node's configuration (`signed::signed_beside`), and
`Deploy-XmipEnvironment` keeps one in the environment's private state
(`deploy/dsc/README.md`). Needed: both moved to the account's own, and
`signed_beside` deleted with every use. Open (ADR-0078, *Not decided*):
where the key is for a node that serves the authority over ACME (ADR-0034,
amendment 2026-10-22).

## 456. No node is added to a machine that exists, or from the extension

**At GA:** required. BizTalk's configuration joins a server to a group,
and Mule's Runtime Manager registers a server it is given; a Xmip node is
added only to a virtual machine `Deploy-XmipEnvironment` makes on Hyper-V
or libvirt.

Decided 2026-12-09 (ADR-0078 clause 3; ADR-0015, amendment 2026-12-09):
in the extension a node is resolved by naming where it runs — a machine
that exists, physical or made by any hypervisor, by its address and a
login over the Secure Shell or Windows Remote Management, or a hypervisor
whose machine the templates make — and the deploy templates, Microsoft DSC
v3 or Ansible, install the package, give the node its slice, the
authority's certificate and its node certificate, and start it. Existing
machines are the first kind of target. A machine's address and login are
kept with the authority, never in `cluster.xmip`. Not built: no template
reaches a machine that exists, and the extension adds no node. A template
that makes VMware's machines stays problem 326. Open (ADR-0078, *Not
decided*): how a login's secret is held between runs.

## 457. No node is removed: out of the cluster's file, uninstalled and archived

**At GA:** required. BizTalk's configuration takes a server out of its
group; a Xmip node is only stopped, `xmip-service --uninstall` removing the
service and nothing else (ADR-0040).

Decided 2026-12-09 (ADR-0078 clause 6): the extension takes the node out
of `cluster.xmip` and distributes the new slices to the rest, a Storage
node handing over first (ADR-0056, amendment 2026-11-23); the templates
uninstall Xmip from the node's machine, its drain waited for; the node's
certificate is revoked at the authority; and what the node held, its
configuration, data and audit, is archived, deleting nothing. Not built:
all of it. Waits on problems 31 and 456.

## 530. Text compares differently on each database server

**At GA:** required. Before the first release the schema changes in place;
after it, a comparison changed is an upgrade every installation on a
database server runs over every text column it keeps.

Found 2026-12-09 by the deploy worker reading the generated scripts.
MariaDB's databases are made `utf8mb4_bin`, compared byte for byte, as Xmip
compares text (`storage::schema::dialect`). PostgreSQL's take the server's
locale: `CREATE DATABASE ... TEMPLATE template0` names none. SQL Server's
take the instance's collation, usually case-insensitive
(`SQL_Latin1_General_CP1_CI_AS`). So `secret.name`,
`audit_chain_head.writer` and `administration.kind` compare unlike Xmip:
the unique constraint on `secret.name` takes `Orders.sftp` and
`orders.sftp` as one secret on SQL Server and as two elsewhere, and an
index over a text column is ordered by locale on PostgreSQL and byte for
byte on MariaDB and the embedded engines.

Options: (a) every text column compared byte for byte on every server: on
PostgreSQL 17 and later the database made `LOCALE_PROVIDER builtin LOCALE
'C.UTF-8'`, a binary collation on SQL Server (`Latin1_General_100_BIN2`),
as MariaDB already is; (b) declared per column: a name a person types
compared without case, the rest byte for byte. Lean (a): one comparison,
Xmip's own, on every engine.

Size: small, half a day with the scripts regenerated and a test per server.

## 531. The administration database keeps five kinds of data in one table

**At GA:** required. Before the first release a kind moves to a table of
its own in place; after it, each move is an upgrade every installation runs
over its rows.

Found 2026-12-09 by the deploy worker. `administration (kind, id, body)`
holds registration, Modules, Handlers, deployment and operator state
(`AdministrationKind`, `storage/record.rs`), each `body` bytes no server
reads a column of. That is against the owner's rule of 2026-10-10: *every
type of data goes into dedicated tables, dedicated columns*. ADR-0056 gave
membership its own table by it, ADR-0014 operator acts and ADR-0015
secrets.

Needed: each kind its own table, every value its own column, in the
administration database's schema at version 1; the embedded engines'
entries filed under each table; `AdministrationKind` deleted with its last
use.

Size: medium, one to two days, with what reads each kind.

## 532. Drops that still wait on a thread

**At GA:** required. A value dropped rather than stopped still waits,
within a bound, for its thread to end, so a node's stop can take that bound
longer than an operator is told.

Found 2026-12-09 by the platform worker's final pass. A destructor neither
fails nor blocks (rust-style.md section 7c, C-DTOR-BLOCK); a value whose
thread is joined offers `stop` returning `Result`, and its drop only asks
the thread to end. These drops still join or wait, each bounded, because a
caller outside the platform's crates drops the value rather than stopping
it:

- runtime: `plane::remote` (the follow, up to `FOLLOW_ENDS`; operate's C
  ABI), `plane::listener::Listener` (operate `ffi/served.rs`, the root's
  `.src/service/opened.rs`), `plane::monitoring::Monitoring`,
  `plane::gather::Gatherer` (monitoring, `test/core/system-test`),
  `running`'s serving thread, `SecureListener` (`secure_listener.rs`),
  `storage::reached::Reached`, `ActWatching` and `DirectoryWatch` (within
  a bound), `receiving::telling::Telling`, `receiving::turn::Ticket`,
  `send_step::sent::Sending`;
- cluster: `delivery::listener::Listener` (operate `ffi/event/hub.rs`,
  `test/core/system-test` `src/eventing.rs`);
- persist: `storage::commit::syncer` (its Writer, Committer and Embedded
  callers), `StorageServer` (the runtime's `reached.rs`, the root's storage
  test).

Needed: each gains `stop(self) -> Result<...>`, every caller stops it, and
its drop only asks the thread to end; xcore's `ending::Ends` is the one way
a thread is joined within a bound.

Size: medium, a day, with operate's and the System Tests' callers.

## 533. The 400-line gate does not count what stands below an early test module

**At GA:** after GA. No user meets it: the gate is the estate's own measure
of a file's length, and a file it lets pass runs the same.

Found 2026-12-09 by the platform worker's final pass.
`Find-XmipRustTestLine` counts a file's production lines down to its first
`#[cfg(test)]`, so a `#[cfg(test)] mod fixture;` or `mod tests;` declared
near the top hides everything below it: `send_step.rs` held about 750
production lines and `scope_pause.rs` about 360 behind one (both split
now), and persist's `commit.rs` (442 to the gate's 137), `server.rs` (431
to 77) and `storage.rs` (620 to 42) pass only so.

Needed: the gate counts every line outside a `#[cfg(test)]` item, wherever
it stands, and the three persist files are split by it.

Size: small, hours, with the splits.

## 534. A length written as a u32 count caps without saying so

**At GA:** required. A list longer than a `u32` can count would be read
back with a wrong count, taken as whole; no record is that large today, but
a reader must never take a wrong count as true.

Found 2026-12-09 by the platform worker's final pass: ten sites in persist
and codec's `form.rs:106` write a collection's length as `u32` with a cast
that saturates or truncates past `u32::MAX`.

Needed: `u32::try_from(len)` and a refusal, in codec's one writer every
site calls.

Size: small, hours.

## 657. The VS Code extension is loaded as many small files, not one bundle

**At GA:** after GA. A user meets the same extension; it activates a little
slower than a bundled one would, and the package carries the language
client's files beside its own.

Found 2026-12-09 by the redo of the extension's TypeScript
(`doc/governance/typescript-style.md`, section 7). VS Code's guide,
*Bundling Extensions*, recommends one bundled file: *Loading 100 small files
is much slower than loading one large file*. The extension is built without
Node.js (ADR-0014, amendment 2026-10-22), and the bundlers the guide names
are run by Node.js, so `Build-XmipExtension` compiles each file and packs
the runtime packages its lock names as they are.

Options: (a) a bundler that runs as a native program, fetched and checked
by its digest as TypeScript's native compiler is (`prerequisite.toml`),
run by `Build-XmipExtension` after the compiler; (b) keep the files as
they are. Recommendation: (a), once such a bundler is found to keep the
extension's ES modules as they run now.

## 660. Some of the extension's requests answer an expected refusal as an error

**At GA:** after GA. A user sees the same words; the extension learns an
expected outcome by catching an exception, which the owner asked to avoid.

Found 2026-12-09 by the redo of the extension's TypeScript. Since then a
designer's request the server refuses is answered as its result,
`{ "refused": "<why>" }` (`module/core/operation/gui/vscode/.src/server.rs`),
and the extension reads it as an answer (the owner, 2026-12-09: *.NET
Exceptions might be expensive, try to avoid them*). `xmip/validate` still
answers a runtime it cannot reach as the error `RUNTIME_UNAVAILABLE`, which
ADR-0028 (amendment of the System Test's extension part) and
`test/ReferenceCheck.Test.ps1` record, so the *Validate* command catches one
to print *REFUSED*; and `xmip/places` and `xmip/entries` answer a refusal as
an error.

Options: (a) the three answer a refusal as their result, as the designers'
requests do, ADR-0028 amended and `Test-XmipLanguageServer` reading the
result; (b) keep the errors. Recommendation: (a).

## 661. Publish-XmipChange does not push a repository that has no main on origin yet

**At GA:** not needed. The estate's own landing command, which no user runs.

Found 2026-12-10 integrating the redo with main: the landing of the
Firewall and Proxy round could not push a repository created that round,
whose origin has no `main` yet; `xmip-core-library-proxy` and
`xmip-core-proxy` were pushed by hand.

Needed: a repository whose origin has no `main` is pushed as its first
push, its `main` set there, before its parent's pin moves to it; a test
that lands a module whose origin is empty.

Size: small, an hour.

## 662. Two checks format PowerShell, at two analyzer versions

**At GA:** not needed. The landing's own checks, which no user runs.

Found 2026-12-10 integrating the redo with main: main's Format part
(`Format-XmipSource`; ADR-0021, amendment 2026-12-09, Format Document)
formats PowerShell with PSScriptAnalyzer 1.25.0's `Invoke-Formatter`, and
the PowerShell redo's part (`Test-XmipPowerShellChange`, the amendment of
the same day on the PowerShell tools) formats it with 1.24.0, the version
the VS Code extension bundles, both by `PSScriptAnalyzerSettings.psd1`.
The two disagreed on one file, a hashtable mixing `;`-joined lines with
single-key lines, which 1.25.0 aligns and 1.24.0 does not; written one key
a line, every file passes both.

Options: (a) one check, at the editor's version, the Format part calling
the PowerShell part's; (b) both at the latest, the editor's formatting
followed when the extension moves. Recommendation: (a), the amendment's
reason: a file is formatted by the editor.

Size: small, an hour, with ADR-0021's two amendments made one.

## 664. A MySQL-family login under TLS timed out its handshake under load

**At GA:** required. Over a millisecond beyond load is a defect, never a
longer timeout.

Found 2026-12-10 integrating the redo with main: in the second Xmip.Internal
run on the Linux test computer, `login::mysql_family::a_full_login_under_tls_sends_the_password_inside_it`
failed once with *the tls handshake: Resource temporarily unavailable (os
error 11)*: its 10-second read timeout ran out while the computer was loaded.
Run alone it passed 30 times in 30, and it passed in the final run.

Needed: where the handshake waits, and why under load it waits seconds, not
milliseconds; the test kept at its bound.

Size: small, a day.

## 672. Recent Operations changes leave the broader regression checks out of step

**At GA:** required. Changes to operator behaviour need a regression suite
that verifies the accepted behaviour reliably across the shared surfaces.

Follow-up requested 2026-12-24. Finalize all reports. Inventory every
report and verify results, selected cluster scope and presentation across
the supported Operations surfaces, including empty and unavailable data.

Recorded by the 2026-12-16 review of the working tree:

- Two `runtime::plane::gather` tests still expect handoff links inferred
  from roles. Their fixtures need explicit routes and subscriptions to
  exercise the configured-route-only rule.
- The Operations ABI cluster-word test expects the old filename-only
  tooltip, while the accepted rule now includes the filename and path.
- `StylesheetTest.NoRuleGivesAMoodAColorToken` fails on `.done` topology
  selectors assigning red directly in `xmip.css`, bypassing the shared
  mood/color contract.
- `AuditContextTest` failed before entering its blocked read in the full
  GUI run, then passed alone. Investigate test scheduling and setup; this
  result does not establish a cross-cluster audit-data leak.
- `EstateMap.Test.ps1` detects stale generated source-line counts and
  ordering after the code changes. Repository composition counts pass.
- The 2026-12-16 database cleanup check finds the Rust source-length gate
  exceeded by `observe/.src/topology/party/tests.rs` (403 lines) and
  `runtime/tests/ledger/send.rs` (402). These are outside the changed
  database-access paths; preserve their coverage while bringing them
  within the existing limit.
- Both optimized database baseline and cleanup runs fail the monitoring
  Cluster-answer, gathered-view assembly and browser-proof timing checks,
  as well as the four-sequence Work Process bound recorded in problem
  332. These are timing failures, separate from the stale topology
  assertions above; preserve their limits while profiling the costs.

2026-12-20. The Windows source walk now recognizes named .NET build
outputs with both bin and obj under a bin directory. The 636 matches
were copied fixtures. The focused SourceFile, NodeName and XmipTest
run passed all 121 tests. Keep checking handwritten Rust src/bin files.

Lean: align fixtures with the accepted route and tooltip rules, restore
the runtime-owned color mapping, diagnose the audit test at its existing
bound, and regenerate the map through `New-XmipEstateMap`. Keep broad
suite runs alongside focused checks. Do not recover green tests by
restoring inferred routes, shortening the tooltip or weakening assertions.

Progress 2026-12-17: the two gatherer fixtures now publish explicit Subscription
destination bindings and assert configured routes independently of traffic. Both
pass. The two overlength Rust tests retain their assertions within the limit,
and the regenerated map and Rust style gates pass all 28 checks. Publication
answers reuse their revision's encoding; topology assembly shares its scope index
and reuses configuration bindings while reading live health and evidence. On the
local Windows optimized run, 176 drawn things assembled in 691 microseconds of
CPU time and the Cluster answer used 727 microseconds; both millisecond checks
passed. The ABI tooltip, shared color mapping and audit-test scheduling findings
above remain separate work.

The browser-proof timing failure includes actual P-384 cryptographic work: one
optimized run measured 3.259 ms for the possession proof, 1.944 ms for the chain
and gate, and 5.327 ms for the complete node check, each the fastest of five.
Certificate parsing alone was about 10 microseconds. A native signature probe
also exceeded a millisecond with both AWS-LC and ring; substituting ring would
both miss the target and contradict ADR-0033's provider decision. Keep signature
and certificate verification intact while investigating the native backend and
platform build. Changing the certificate curve or raising the limit would not
prove this check fast enough.

Upstream AWS-LC [PR 3772](https://github.com/aws/aws-lc/pull/3772) identifies
portable C implementations for P-384 on Windows x86-64 and proposes optimized
assembly through clang-cl. At the 2026-12-17 review it was unmerged; the estate
already uses the released aws-lc-rs 1.20.0. This is a concrete backend lead,
not an adopted cryptographic change or evidence that the Windows gate passes.

The final 2026-12-17 Windows run passes the Cluster-answer and gathered-view gates
at 495 and 767 microseconds CPU respectively; the browser identity check still
takes 6.745 ms. Pluto/Linux also misses that complete check at 1.791 ms, so the
Windows backend lead alone does not explain the whole failure. Its disk-backed
eight-sender post acknowledgement also misses the 5 ms gate at 38.697 ms, with
roughly 37 ms waiting for sync reported separately. Investigate that target's I/O
and measurement environment before attributing it to Xmip CPU overhead; preserve
the database's durable acknowledgement boundary. Neither platform's timing run
is wholly green. The targeted checks pass 275 persistence, 428 Windows runtime,
120 Ledger and 131 Observe tests; all 28 Rust style and estate-map checks pass.

Windows follow-up, 2026-12-19. The eight-sender timing test now prints the
processor and sync measurements before checking the post limit. The sync
worker reuses its batch vector across durable writes. With the Reference Environment stopped, three
initial runs in the default temporary folder missed the 5 ms post gate
(6.52–7.41 ms). Three runs in the repository work folder passed (3.84–4.36 ms).
Alternating the two folders then passed all six runs (3.78–4.58 ms by the
fastest-of-five rule, medians 4.75–5.90 ms, p99 9.75–18.49 ms). The location
alone does not explain the variance. Neither a speedup nor resolution of the
Linux failure follows. Keep the durable acknowledgement and timing gate intact.

During the repeated Reference Environment storage drill, overlapping standby connection refreshes
could each refill the pool, and idle connections affected the next target.
Each client now refreshes a store once at a time and sizes its preparation by
peak concurrent requests. Nine consecutive handovers were confirmed with both
stores recovered. This does not isolate the cause of the earlier aborted startup
read or establish a bound on election time.

## 673. Complete managed distribution and activation of reviewed software

**At GA:** after GA. A user can carry a reviewed, self-contained package
into an offline estate; automated acquisition and internal distribution
through designated online nodes can follow that installation path.

ADR-0045's 2026-09-20 amendment already decides the model: an explicitly
online node fetches software for the estate, and offline nodes take it
from inside. Being online does not cause a fetch automatically. The owner
reaffirmed the model on 2026-12-16: fetched software is vetted before
internal distribution, and cloud hosting is optional placement rather
than Xmip's origin. Managed rollout remains separate from the manual
distribution step below and from the module-update action in problem 51,
packages in 42, signed releases/SBOM in 280 and first-node installation
in 454; those remain the owners of their respective work.

Options: a cluster-managed intake and approved artifact store, or an
explicitly configured internal repository populated through the same
review process. In either case, acquisition, approval and activation
must be distinguishable and auditable; an approved artifact's exact
digest, version, provenance and compatibility must survive distribution.

**Local preparation, 2026-12-25.** The estate can now
[stage local deployment media and verify a transfer](../../deploy/dsc/offline.md).
The inventory binds the saved design and each artifact to a digest. A site
can include versioned database, cache and other prerequisite archives.
The primary intake is an air-gapped local drop. An authorized node can
optionally fetch pinned files on explicit request. An administrator can
publish either set to an internal folder using a separately approved digest.
A Deployment Node can now direct sequential activation of approved Xmip
packages over SSH. Each installed service host requires its own protected
approval file and access to the release. Automated approval distribution,
container replacement, and wider platform updates remain open.
Local verification cannot establish vendor provenance or
compatibility. This step does not close 42, 51, 280, 454 or 673.

**Privileged service checks, 2026-12-25.** A temporary Storage node on
Windows Services and one under systemd on a Debian-family host each ran
two different builds. Authenticated loopback SSH checked and activated
the package, verified readiness and left the running service unchanged
on repeat. Each test used a dedicated key and a restricted SSH test
listener. The RPM path remains unverified here.

PowerShell remoting over SSH from Windows to Linux ran a process-mode
upgrade with real binaries and a test service manager. Readiness passed
before and after the restart. Repeating the operation kept the same PID.
The installed rollout command refused a remote identity without cluster
Administrator rights.

The original Linux service could not write to the interactive user's
temporary directory. Nodes with a systemd runtime directory now write
their declarations under it. Default discovery reads the service folders
and the interactive folder. Explicit discovery paths remain isolated.
A Windows Deployment Node upgraded the Debian package on a Linux systemd
host over authenticated SSH through a restricted receiver. The old build
reproduced the declaration failure. With the new build, a separate
interactive account found the service PID and Runtime purpose through
`Get-XmipProcess`. The first activation reported Ready and changed, the
repeat Ready and unchanged. Both preflights and both activations succeeded.
The test removed the service, package and temporary receiver.

Lean: build on the existing packaging and trust mechanisms. Verification
should cover tampering, unapproved artifacts, interrupted distribution,
rollback, loss of an online node and an offline target with no public
route. The standard-unit offline dependency gate does not by itself prove
this provisioning workflow. Building and development may use online
resources as ADR-0045 allows; runtime independence remains the default.

Owner clarification, 2026-12-16: many organizations have limited internet access.
The optional intake node may obtain approved software for itself as well as other
nodes; permitted sources and update timing follow the organization's security
rules. The alternative is screened transfer media carrying every prerequisite.
Online capability is neither blanket internet permission nor update approval.
Verification must include a blocked or redirected source, missing local media
without an internet fallback, and an intake node updating itself without removing
the recipients' ability to use already approved artifacts.

Implementation progress, 2026-12-16: the developer prerequisite command no longer
checks the gallery or rustup online without `-Online`; online acquisition also
needs that switch. It can verify and unpack screened local release archives with
`-ArchiveDirectory`, and offline native-library builds pass Cargo `--offline`.
These are tooling changes, not resolution of this problem: complete prerequisite
bundling, approval provenance, node authorization, allowed-source enforcement,
auditable distribution and activation are still required. A digest check proves
integrity against the supplied manifest, not organizational approval.

---

## 674. Work Process monitoring needs lifecycle counts and a completion outlook

**At GA:** required. Provide accurate lifecycle counts. The history-period defaults
and forecasting contract remain a design question, not an implemented promise.

Owner direction, 2026-12-17: the Monitor's Work Process card must not present
subscription Journeys as Work Process throughput. The relevant overview is the
number of active Work Process instances, including those waiting, and a count of
completed Work Process instances without a rate denominator. Completion counts
need a stated historical period; no default period has been settled. The owner
then asked to consider history, the current active population and when running
Work Processes are expected to finish together.

Before this change the card used routing Journey counters. Published Work Process instance
lists are bounded recent windows, read on startup and updated by the node's own
turns. Counting those visible rows would not establish full-population totals:
an older waiting instance may have fallen outside that window. Do not relabel
Journeys, processing turns or visible-row counts as lifecycle totals.

Requirements to work through:

- Current active population: unfinished instances of the selected configuration,
  with running, waiting and suspended states distinguishable. A timer or a pause
  does not finish a Work Process. A definition or deployed replica is not an
  instance; replicas must not duplicate shared instance counts.
- Historical completed population: a plain count with a visible, selectable
  history period. Decide explicitly whether it counts retained instances or
  historical completion events, and how cleanup affects the answer. Preserve
  database durability and derive totals from the full relevant population,
  independently of the bounded list shown on screen.
- Operator reads must remain off the execution path (ADR-0027). Full-population
  totals must not require every Monitor refresh to scan all Instance bodies or
  block the Work pool. Database-backed aggregates and their update, recovery and
  retention behavior need to be verified across supported storage engines.
- Historical duration: compare the same definition and version, and distinguish
  execution from waits. Mean, median and a tail percentile answer different
  questions; the period and sample count must be visible.
- Completion outlook: consider the current step and path, known timers,
  dependencies, current queues and comparable historical instances. A deadline
  is not an expected completion. An external or human wait may have no reliable
  estimate. Show uncertainty or unavailability rather than a fabricated finish
  time; an average duration minus elapsed time is insufficient.

Implementation started 2026-12-17: conditional turns capture compact lifecycle
facts, materialized populations and independent UTC-day completion statistics.
The additive publication/Instance JSON carries full-population facts and shared
native presentation. Desktop and Web replace the Work Process Journey rate with
active counts and explicit history-period selection, with historical elapsed mean,
sample count and range. Unsupported predictions say no reliable estimate. Storage
stamps completion after the finishing turn rather than using its earlier Message
timestamp. Calendar periods predating capture explicitly show lower-bound counts
(`At least`); an empty retained index does not prove complete earlier history.
Historical means describe recorded samples. Population and calendar reads use a
consistent database view during writes. Storage
regressions cover populations beyond the recent window, duplicate turns, suspended
and dismissed states, atomic refusal and detailed-body cleanup. Verification on
2026-12-17 passed 1,105 affected Rust library tests (two ignored), 120 Ledger
integration tests, 365 shared .NET Surface tests and 317 GUI tests. All 54 source,
decision, estate-map and documentation checks passed; Desktop built without warnings.
The live Web check then found a history-selector binding error, corrected with a
regression assertion. That assertion passed in both later GUI runs; the latest
whole-suite run passed 316 of 317 tests, with an existing Topology selection wait
timing out. The earlier complete pass does not erase that later failure.
Timing and live-roll verification are recorded separately and are not established
by those functional checks.

The owner explicitly requires completion history to survive detailed Instance
cleanup. Background backfill recovers retained Instances through version-checked
metadata writes, without changing business state. A recorded processing hop must
prove the configured cluster; an unqualified Work Process name is insufficient.
Coverage stays incomplete where that evidence is absent. Already-cleaned-up older
completion history cannot be recovered; that limitation remains explicit even
after current-population recovery. Backfill currently enumerates the retained
definition index once; very large populations also need bounded index paging.
Remaining work includes those provenance gaps, history-query flexibility beyond
the initial UTC-day choices, and version/path provenance and validation for a useful
completion predictor. Older stores are not erased or inferred from recent rows.
The live Chaos check also exposed an availability gap. Implementation on
2026-12-18 adds independent Storage/monitoring publication of configured
Work Process populations, scoped to the selected configuration and deduplicated across
replicas. Failed reads withdraw facts. Verification on 2026-12-18 passed 1,357
affected Rust library tests (two ignored), 120 Ledger integration tests, 365 shared
.NET Surface tests (one Windows-only test skipped on Linux), and all 317 GUI tests
on both Pluto/Linux and Windows. The topology selection regression passed with
its existing timeout. All 76 source, style, decision, estate-map and documentation
checks passed. The isolated Pluto ordered-drain gate passed at 550 microseconds
per sequence's next Message and the independent drain at 113 microseconds per
Message, with the original one-millisecond limits unchanged. These timing results
do not establish the Windows timing gate or a production throughput guarantee.
A first remaining-path completion model covers only terminal timers, with explicit
availability assumptions and recent-window coverage. Unsupported paths stay
unknown; this does not establish a general historical/cohort predictor.
This problem remains open until those gaps are resolved.

Keep identity rooted in the selected configuration and live data, including
nodes occurring in multiple configurations. Receive and Send keep their actual
streams, messages and payload rates. The Work Process view's lifecycle counts
and proposed forecasts are separate from transport throughput.

## 676. Arrange Topology nodes inside valid areas

**At GA:** after GA. Automatic layout remains available.

Requested 2026-12-19 for later work in Operations Desktop and Web. Allow
dragging a node to another valid position within its area. Derive the
permitted area from the selected configuration and the current layout.
Keep storage, internal nodes and external machines in their respective areas.
Moving a box must leave its roles, routes and deployment unchanged.

Prefer showing the permitted region while dragging and keeping the last
valid position on an invalid drop. Reattach lines as the node moves. Verify
that zoom, resizing, fresh traffic, outages and storage failover preserve the
arrangement. Two loaded configurations can share node names, so keep each
arrangement local to its configuration. Whether positions should persist
across sessions remains open.

---

## 677. Put the Topology cluster filename and path on separate lines

**At GA:** after GA. Requested for later work in Desktop and Web.

For each loaded configuration, show two lines in its selector tooltip.
The first reads `Cluster: Common Recommended Environment` for a file named
`Common Recommended Environment.xmip`. Remove only the final extension.
The second shows the full path including the filename and extension.
Use the configuration's own file even when two clusters share a short name.
Keep the existing fallback when the source path is unavailable.

## 678. Default Work Process completion history to Today in Monitor

**At GA:** after GA. Requested for later work in Operations Desktop and Web.

In Monitor's Work Processes card, remove the "Choose history period…"
placeholder from Completion history. Select "Today" by default and show
today's completed count immediately, including when it is zero. Move
"All captured history" to the end of the list. Remove the trailing
"(UTC)" from every period label. Use the local calendar boundaries in
problem 679 for every calendar period.

Verify in both clients that selecting another period updates the completed
count and that live refreshes preserve the selection. The active count
still includes unfinished instances of any age.

## 679. Use UTC throughout Xmip and local dates and times in all user interfaces

**At GA:** after GA. Requested for later work across Xmip.

Xmip uses UTC for internal processing, storage and timestamps exchanged
between components. Every user interface uses the user's local date and
time for display and input. This applies to all graphical interfaces,
including Desktop, Web and designers, as well as the CLI and PowerShell.
It covers reports, history, filters, charts, tooltips, schedules and
diagnostic output wherever users see or enter dates and times.

Use the user's time zone and regional date and time formats. A remote
server's time zone must not determine what a user sees. Convert local
calendar boundaries to UTC for queries. Apply the offset for the instant
in question, including daylight saving changes. Preserve elapsed durations.

Verify the same event across clients in different time zones, including
events near midnight and local days of 23 or 25 hours. Check that local
input round-trips to the intended UTC instant and that ambiguous or
nonexistent local times are handled explicitly.

## 680. Review and update Xmip dependencies and offline build tools

**At GA:** after GA. Schedule routine upgrades separately from runtime fixes.

Check current stable releases against the estate and the tools installed on
Windows, Pluto Linux, AlmaLinux in WSL and macOS. Review PowerShell, Python,
TypeScript and dprint first. Check Rust and .NET again at the time of the
update. Keep prerequisites as minimum versions or newer within supported
ranges. Raise a minimum only when compatibility or security requires it.
Refresh the offline archives and checksums and verify an offline build.

Evaluate RocksDB with its Rust binding separately. Verify recovery of existing
databases, durable writes, replication and failover before adopting a release.
Compare throughput, tail latency and total close and reopen time on Windows
and Linux. Keep disk timing separate from Xmip's own performance budget.

## 681. Make throughput figures between Topology nodes easier to read

**At GA:** after GA. Requested for later work in Operations Desktop and Web.

The owner finds throughput figures difficult to read on some links. Check
contrast, label placement and overlap where routes cross or run close
together. Each rate and its unit should be legible and clearly associated
with its link as values change. Verify fit, zoom and resizing with sparse
and dense configurations, including SRE, the Reference Environment and MRE, with traffic and
storage failover. Preserve the actual rates and configured routes.

## 682. Bring the Topology legend up to date

**At GA:** after GA. Requested for later work in Operations Desktop and Web.

The owner reports that the legend no longer explains the current map.
Compare each legend entry with the rendered Topology. Remove obsolete
symbols and explain the current node indicators, storage role ribbons,
link colours, traffic dots and rate units. Distinguish external streams
from internal journeys. Verify the explanations during normal traffic,
idle periods and failover, with visualisation both enabled and disabled.

## 683. Redesign the Topology status bar to fit the available width

**At GA:** after GA. Requested for later work in Operations Desktop and Web.

The owner reports that the status bar runs past the end of the line.
Rework how the bar allocates space as the view changes width or the live
status changes. Keep status text and controls accessible without clipping,
overlap or horizontal overflow. Check narrow windows, display scaling,
long cluster and node names, and changes between healthy and failed states.
Verify that updates leave the map position stable.

## 684. Give traffic lines more room in Topology

**At GA:** after GA. Requested for later work in Operations Desktop and Web.

The owner reports that traffic lines have become cramped. Review how links
share space near nodes and along crowded paths as the view scales. Make
each configured route easy to trace from end to end. Preserve configured
links during idle periods and outages. Check that traffic dots, endpoints
and throughput labels remain distinct at different window sizes and zoom
levels across SRE, the Reference Environment, MRE and other layouts. Verify alongside problem 681.

## 685. Verify stress bars on every Topology node

**At GA:** after GA. Requested for later work in Operations Desktop and Web.

The owner cannot tell whether the node stress bars display correctly.
Trace the selected cluster's peak resource pressure between publications
through to the rendered bar on every node, including storage. Compare
fill with the measured pressure and colour with the round stress indicator.
Keep node borders independent. Verify zero, rising and falling load, short
peaks and unavailable measurements. Check at fit and different zoom levels
and during failover. Record any discrepancy with the measured value and
what each client displayed.

Separate build finding, 2026-12-20. Pluto's dependency-inclusive Clippy
check stops at `module/core/library/net/src/accepting/counts.rs` in
`peak_share`. Both conversions from `usize` to `f64` trigger precision
warnings. Verify the supported limits when addressing the warnings.
This finding alone does not establish a visible error in the bar.

## 686. Show every Send Port's effective Send Locations in the VS Code environment designer

**At GA:** after GA. Requested for later work on the environment designer.

The owner sees Send Ports without Send Locations. Every runnable Send Port
needs at least one bound Send Location. Trace what the designer shows against
DesignedSendPort::leaves_by in module/platform/configure/src/port.rs and the
actual bindings. An omitted list denotes one location with the port's name.
Show that location as well as explicitly named locations in failover order.
Distinguish a missing binding from an implicit name. Avoid writing duplicate
locations to the source just to make them visible.

Verify with the Reference Environment's Sales orders to ERP and Invoices to Party-A, which has
two explicit locations. Cover an unbound location and a user-defined
configuration. Check that the design matches what the test runtime binds.

## 687. Review the Clusters list in the VS Code environment designer

**At GA:** after GA. Requested for later work on the environment designer.

The owner sees nine Clusters entries and cannot tell how they relate to
the open design. Trace the source and purpose of each entry. Check whether
they represent cluster configurations, sections of the current file or
other items. Verify against the active document and a workspace with
multiple configurations. Explain the list if it supports a real design task,
otherwise propose removing or relabelling it. Do not assume a fixed number
of clusters or change the configuration files to match the list.

## 688. Consolidate related repositories across the Xmip estate

**At GA:** after GA. Review the remaining repository boundaries.

Resilience now owns six guard crates and its host crate (ADR-0048,
2026-12-20). The original histories remain reachable. All 37 package tests
passed offline on Windows and Linux. Route now owns its seven source crates
under the same rule (ADR-0046, 2026-12-20). Path shares six base language
crates with its engine. FHIRPath, EDI and HL7 v2 retain independent
repositories (ADR-0016, 2026-12-20).
Promote, Assign and Demote share the Context Operations repository as
three independent packages (ADR-0016). Work Process and Transform remain
separate consumers.

Identify other groups that change and ship together. Check which need
separate ownership, release cycles or access controls before proposing
merges. Plan how to preserve Git history, update module references and
verify that a fresh checkout can build and run the same tests offline.

## 689. Run MRE with two Active and two Passive storage nodes

**At GA:** after GA. Requested for later testing of concurrent active storage and standby capacity.

The Maximum Recommended Environment should have four Data Storage nodes,
two Active and two Passive at the same time. Leave the failover relationships
open. Verify the roles against live storage state in Operations Desktop and
Web. Each active node should have its own traffic line, including when idle.

## 690. Assign execution priority and fail work over by role

**At GA:** after GA. Operators need to choose which eligible node normally runs work and which can take over during an outage.

Subscriptions that form a route must specify required capabilities and
must not name individual nodes. Resolve those requirements within the
selected cluster at execution time. A node must have the right role and
all required capabilities before its priority is considered.

Let the cluster configuration assign execution priority to each node.
Among available nodes eligible for the work, prefer the highest priority.
A lower priority node with a matching role can take over when the preferred
node becomes unavailable. Priority must never grant a role, permission or
access to a resource the node lacks.

Verify that adding a capable node needs no subscription change and that
a higher-priority node missing a capability cannot take the work.
Keep the configured route intact. Verify takeover during a failure and
after a network partition, including work already claimed. Use the existing
claim and fencing rules to prevent two owners from committing the same work.
Define how equal priorities are handled and whether recovery automatically
returns work to the preferred node. Test both waiting and in-flight work.

The local implementation adds `requires` to a Subscription and optional
`execution_priority` to a node. Each Send Port or Work Process queue needs
the union of its own requirements and those of all Subscriptions reaching it,
including through Send Port Groups. A claimant can receive any item in that queue.
The highest available eligible priority takes new work. Equal priorities share
claims. An omitted priority ranks as zero in a ranked pool. An unranked pool
keeps its existing placement. Receive Locations keep their listener placement.

Competing executors publish membership at the slower scan interval, at least
one second apart. A standby can compete after three missed intervals or an
observed stop. Recovery affects new claims only. Storage still fences each
Journey. A runtime test cuts the preferred membership worker's TLS connection
to Storage, keeps the standby connected and verifies takeover and recovery
on restart. Verify uninterrupted delivery across a full process failure and
a partition with in-flight traffic before closing this item.

## 691. Deploy all nodes without a GUI by default

**At GA:** after GA. Requested for later work on node deployment.

Every node role must install, start and run without a graphical desktop
or an interactive sign-in. Apply the same default to processes, containers,
virtual machines and physical servers, including Windows. Where the
deployment provisions the OS, use a headless installation by default.
Leave existing host desktops intact.

Installing or launching a GUI on a node requires an explicit opt-in for
that node. Choosing Windows or using Operations Desktop on an operator's
computer does not opt any node in. Test unattended startup, restart and
remote management without a desktop, plus explicit GUI selection where
supported.

## 692. Investigate Web Monitor response time during Chaos

**At GA:** required. Operators need to see the cluster during a failure.

On 2026-12-20 a local Windows request to /monitor timed out after 15 seconds
during a three-minute Chaos run. A subsequent request returned HTTP 200
in 1.3 seconds. Desktop remained responsive when sampled. Windows Core tests
were also running and the load controller reported no spare CPU capacity.
The observation does not isolate a cause.

Repeat with the same client and measure responses before, during and after
a node outage, with and without competing work. Check whether waiting for
one node delays rendering data already available from the others.

## 693. Rehearse installation, configuration and deployment at an air-gapped site

**At GA:** required. Verify the offline path on clean machines with no
internet access, package cache or preinstalled Xmip tools.

Prepare Xmip, prerequisites, installation media and verification material
outside the site. Screen and transfer the bundle under the site's rules.
Inside the site, verify it, install the tools, configure the cluster and
deploy headless nodes. Check remote Operations, CLI and PowerShell from
an authorized workstation and send a document through a configured route.
Record missing prerequisites and any attempted external access. Repeat
with a missing package and verify the operator can correct it offline.
The optional connected update path in problem 673 is independent.

## 695. Receive XML, wait for several approvals and deliver CSV to several destinations

**At GA:** after GA. A team can model this flow today but needs a worked
example showing how to resume approvals and confirm each delivery.

Receive an XML file and correlate each person's decision to the right
request. Keep the Work Process waiting until the required people approve.
Confirm that duplicate replies and restarts neither lose decisions nor
release the file early. Define the rejection path with the business owner.

After approval, transform the approved data to CSV. Route to a Send Port
for each required destination. Multiple Locations on one Port provide
failover for that destination. Verify the CSV and its Journey at every
destination. Recover a failed delivery without repeating successful ones.
Exercise the same integration across different cluster sizes and boundaries.

## 696. Wait for input from multiple sources before calling an API

**At GA:** after GA. A worked example should show how a team combines
related inputs from different sources before sending one API request.

Correlate the incoming Messages by business key. Keep each case waiting
until its required inputs have arrived, in any order. Keep different cases
separate. Assemble the request and route it to a Send Port whose Location
calls the API. Trace the contributing Messages through to the result.

Test duplicate and late inputs, a missing source, a restart while waiting
and a lost acknowledgement after the API accepts the request. Define the
missing-input policy and the API's support for idempotent retries when
designing the scenario.

## 698. Identified Receives refuse every new input once a Ledger holds 1,000,000 receipts

**At GA:** required. With no replay window by default, a Ledger that has taken
its 1,000,000th identified input receives nothing more from any transport that
names its records, until an administrator raises a limit.

Found 2026-12-25 by the review. `ReceiptPolicy::DEFAULT`
(`module/platform/persist/.src/storage/source.rs`) keeps 1,000,000 receipts
and no window, so a receipt never expires. At capacity a new identified input
fails its Receive cycle and stays at its source (runtime model, *Receive
receipt capacity*). `[tuning] storage_receipt_limit` and
`storage_replay_window` change both, and only a configuration that sets the
window ever frees a place.

- **A. A default window**, which retires the oldest receipts once they are
  past it. A replay later than the window opens a second Journey.
- **B. A higher default limit.** It moves the day and costs storage and
  memory for every receipt.
- **C. The default as it is, said early:** health Stressed as the limit comes
  near, naming both settings.

**Lean:** A with C. The default window is open: the owner is deciding it.

## 699. A node whose local endpoint is renamed is refused by local Operations on Windows

**At GA:** after GA. A node keeping its default endpoint is reached; a renamed
one is reached at its operate address until this is built.

Found 2026-12-25 by the review. A surface takes the owner of the node's pipe
where it is the caller, SYSTEM, Administrators or the account of the Windows
service named as the endpoint is, `xmip-<node>` (ADR-0014, amendment
2026-12-25). `[operate] local` may name the endpoint otherwise. No service has
that name, so a node under its own virtual account is refused as an
*untrusted Operations pipe owner*.

- **A. The surface is told the service's name** beside the endpoint's, and
  asks Windows about that one.
- **B. The endpoint's name stays `xmip-<node>` on Windows**, and a
  configuration naming another is refused as it is validated.
- **C. The node's service registers an endpoint's name** where only an
  administrator writes, and the surface reads it there.

**Lean:** A. It adds one setting and no second registration.

## 700. A send claimed as the primary dies blocks its ordered queue until the lease lapses

**At GA:** after GA. The Messages wait, in order, and none is lost; the wait
is `[tuning] send_lease`, 30 s by default.

Found 2026-12-25 by the review. A Send Step asks for its claim with a new
token at every try (`module/platform/runtime/src/send_step/claimed.rs`). Where
the primary wrote the claim and died before it answered, the successor holds a
claim no sender knows. The sender's next try, under another token, is passed
over, and an ordered queue gives out nothing behind it until the lease lapses.
Problem 121 is the same wait after an orderly stop.

- **A. A claim is asked again under the same token** until it is answered, so
  the successor returns the claim it already holds.
- **B. A successor releases** the claims of a node that asks it anew.
- **C. A shorter default lease.** It shortens the wait and sends twice where
  a far end is slower than the lease.

**Lean:** A, together with problem 121.

## 701. An Event Grid batch with one failed event delivers the others twice

**At GA:** after GA. Event Grid itself delivers at least once, and a receiver
of it must already accept a repeat.

Found 2026-12-25 by the review. Event Grid takes one status for a whole batch.
Where any event failed the batch is answered with a failure (`status` in
`module/core/capability/transport/azure-event-grid/src/batch.rs`), so Event
Grid sends all of it again, and the events already published open a second
Journey.

- **A. The whole batch in one Publication**, taken or failed together.
- **B. Each event's identifier as its record**, so only the failed one runs.
  The publisher chooses that identifier and can repeat it, and a second event
  under one was acknowledged and lost until 2026-12-25 (runtime model, *The
  Ledger*), so it needs the content compared as well.
- **C. Batches of one**, asked of the subscription's settings.

**Lean:** A. It trusts no identifier Xmip did not choose.

## 702. An SQS refusal without a redrive policy returns at once and forever

**At GA:** required. One Message a Receive Location refuses is received,
refused and audited again without pause until the queue's retention ends, and
each round is paid for.

Found 2026-12-25 by the review. A refused Message is released with a
visibility timeout of zero, as a failed one is
(`module/core/capability/transport/aws-sqs/src/lib.rs`). With a redrive policy
SQS moves it to the dead-letter queue after the count the policy sets. Without
one it is visible again at once.

- **A. A refused Message keeps its visibility timeout**, with a growing wait
  at each further receive, and its refusal is retained as others are
  (ADR-0013).
- **B. A refused Message is deleted** once its original is retained in
  Storage.
- **C. A queue without a redrive policy is refused at start**, naming the
  policy it lacks.

**Lean:** A. It deletes nothing the owner of the queue did not ask to have
deleted, and needs no further permission on the queue.

## 703. A Xmip SSH server fails when its client starts a rekey

**At GA:** after GA. No node serves SSH; the server is the far end the System
Tests stand (problem 291).

Found 2026-12-25 by the review. A key exchange started by the peer is handled
only on the client's side (`module/core/library/ssh/src/packet.rs`: a
`KEXINIT` where `client_exchange` is set). The server hands it on as a packet
it does not know and the session fails. RFC 4253, section 9, lets either side
start one.

- **A. The server answers a rekey** through the exchange it opened the
  session with.
- **B. The server says it does not rekey** and ends the session in words.

**Lean:** A.

## 704. Storage's wire and schema versions were not raised when their layouts changed

**At GA:** required. From the first release two builds that differ in a layout
must refuse each other in words, and today they read each other's bytes as
their own.

Found 2026-12-25 by the review. The wire a node and Storage speak is still
`xmip-storage/1` (`ALPN` in `module/platform/persist/.src/storage/server.rs`)
and the schema still version 1 (`VERSION` in its `schema/version.rs`), though
the layouts of both changed in December. The code says why for the schema:
until the first release it is version 1 and changes in place. Nothing says it
for the wire, and nothing would notice a change after the release.

- **A. A number for both, raised with each change from the first release**,
  and a test holding the recorded layout to the number.
- **B. The number raised from now on**, before the release too.
- **C. A digest of the layout in the handshake and the database**, so no one
  has to remember to raise it.

**Lean:** A. Until then Storage and its clients are upgraded together.

## 705. An orderly stop waits out the witness lease

**At GA:** after GA. A planned stop costs the takeover a crash costs, and
nothing is lost.

Found 2026-12-25 by the review. A primary that stops forgets its grant itself
(`fence` in `module/platform/persist/.src/storage/standby/witness.rs`) and
tells the witness nothing. The successor's claim is answered busy until the
grant ends.

- **A. The primary gives its claim back** as the last act of an orderly stop,
  once its writes are fenced and its standby holds them.
- **B. The primary names its successor** to the witness, which grants it at
  once.

**Lean:** A. The witness stays ignorant of who should follow.

## 707. The System Test's delivery drain has no total limit

**At GA:** after GA. It is a test's own; a run that delivers a little at a time
ends late and never says so.

Found 2026-12-25 by the review. Once the producers stop, the drain waits for
the rest with an idle budget that every verified delivery renews
(`test/core/system-test/src/carried/drain.rs`). A cluster delivering one
Message just inside each budget is waited for as long as it goes on.

- **A. A total limit beside the idle one**, from what was left at the start
  and the rate measured before it, failing with the count that remains.
- **B. A fixed total** for each level.

**Lean:** A.

## 708. Path, Route and Resilience have no CI workflow of their own

**At GA:** after GA. The estate's own workflow builds the workspace they are
part of.

Found 2026-12-25 by the review. The repositories of
`module/core/capability/path`, `route` and `resilience` hold no workflow, so a
change pushed to one alone is checked by nothing until the estate pins it.
They are not alone in it: ADR-0016 records that the Rust repositories without
a workflow are given none, and `Sync-XmipEstate -Workflow` writes the others
from their template.

- **A. A workflow for these three**, from that template.
- **B. A workflow for every repository that has none**, and ADR-0016 amended.
- **C. None**, as ADR-0016 says, and this closed.

**Lean:** A, as the three hold routing and failover rules.

## 713. A transport's login password is not wiped from memory

**At GA:** required. The password a transport logs in with stays in freed
memory after its Location is gone.

Found 2026-12-25 by a review of the transports, and checked in the code
2026-12-26. `Login.password` in `module/core/capability/transport/.src/login.rs`
is a plain `String`. `Debug` does not print it, but nothing zeroes it, where
the Secret store and the authenticators keep theirs in `Zeroizing`.

- **A. `Zeroizing<String>` on the field**, and every transport that copies it
  keeps the copy in one too.

**Lean:** A.

## 714. Routing copies text for every Subscription a Message is asked of

**At GA:** after GA. The cost of a publication grows with the number of
Subscriptions, matching or not, which tells only at hundreds of them.

Found 2026-12-25 by a review of the hot paths, and checked in the code
2026-12-26. `publish` in `module/core/capability/route/.src/routing.rs` clones
the identifier and the destination of every Subscription for every Message,
and writes a reason for each that declines. That every Subscription is asked
is the design, for the declines are the diagnosis. The copies are not needed
for it. `Promoted` also allocates every property's name per Message.

- **A. Borrow or share** the identifier and the destination.
- **B. Write a decline's reason only where it is kept**, as the expression
  engine already can.
- **C. Index the filters by the properties they name**, for hundreds of
  Subscriptions.

**Lean:** A, then measure 1, 50 and 500 Subscriptions before B or C.

## 716. A File send with receipts fails on Windows while a program reads its stage

**At GA:** required. A Message that could be sent fails for good, and its
Send Port stays Done until an operator resumes it.

Found 2026-12-26 on the running Common Recommended Environment, after the
owner saw red dashed lines on the Topology. Eight Messages had failed at seven
Send Ports in three and a half hours, each with `File delivery receipt: Access
is denied. (os error 5)`.

`install` in `module/core/capability/transport/file/src/receipts.rs` writes
`stream` and `proof` into a folder of its own and renames the folder. Windows
refuses to rename a folder while any program has a file in it open, even one
that shares reading, writing and deleting. This was confirmed 2026-12-26 with
a reader held open: the folder's rename was refused with error 5, a file's own
rename was not, and the folder's succeeded once the reader closed. Which
program read the files is not known; a virus scanner is likely. Every retry
writes new files, which can be read again.

The roll reported none of the eight. The delivery records said `1 lost` and
Done, and the roll still said HOLDING.

- **A. Elect the Journey by a file's rename or link**, which a reader does not
  refuse, in place of the folder's, with the same proof and recovery.
- **B. Ask again for a moment** when the folder's rename is refused. It leaves
  the send at the mercy of the reader.
- **With either:** a delivery record that is Done fails the System Test, and a
  test on Windows sends while a reader holds the staged file.

**Lean:** A.

# Left as written by Format Document

Recorded 2026-12-09 when every language of the estate was formatted as
Visual Studio's and VS Code's Format Document formats it, and the landing's
Format part began refusing a file that is not (ADR-0021, amendment
2026-12-09). Each language below has no formatter the landing runs, so its
files stay as written and nothing checks them.

## 459. Razor is not formatted

**At GA:** after GA. A moving user works in the GUI the markup draws and
never reads the markup; only those who change the GUI meet its layout by
hand.

The GUI's 67 `.razor` files (`module/core/operation/gui`) are laid out by
hand. Visual Studio and VS Code format Razor in the editor, through their
Razor support; `dotnet format` formats C# and Visual Basic, not Razor, and
on 2026-12-09 no Microsoft tool formats it from a command line. NuGet lists
third-party tools that do, each with a check mode: BlazorLore.Format.Cli,
PinguApps.RazorStyle and curb-cli.

| option | effect | cost |
|---|---|---|
| **A. Take a third-party tool, pinned as dprint is** | the landing checks Razor | a party more; its layout may not be Visual Studio's |
| **B. Wait for Microsoft's formatter outside the editor** | one formatter, the editors' own | nothing until it ships |

**Lean: B**, while none of A's lays out the GUI's files as Visual Studio
does, which is the test to run on each before taking it.

## 460. SQL is not formatted

**At GA:** after GA. A database created from the scripts is the same however
the scripts are laid out.

The 21 scripts creating Xmip's databases, seven each for MariaDB, Microsoft
SQL Server and PostgreSQL (`deploy/database`), are laid out by hand. An
editor formats SQL through a dialect's own extension, and the three dialects
are one layout only if one formatter takes all three. dprint's organization
keeps dprint-plugin-sql, over sqlformat-rs; its latest release, 0.2.0, is
of 2023-07-18.

| option | effect | cost |
|---|---|---|
| **A. dprint-plugin-sql** | the landing checks SQL through the dprint it runs | a plugin unreleased since 2023; T-SQL's batches and PL/pgSQL's bodies to be tried |
| **B. One formatter per dialect** | each script as its dialect's tools lay it out | three parties |

**Lean: A**, if it keeps the 21 scripts' meaning, read back by each
database, which is the test to run before taking it.

## 461. XML project files are not formatted

**At GA:** after GA. A user never opens a project file; only those who
change a C# project meet its layout by hand.

The 28 `.csproj`, `.props` and `.targets` files of the C# modules are laid
out by hand. Visual Studio formats XML in the editor; `dotnet format`
formats no project file. CSharpier says it formats C# and XML, with a
parser of its own since its release 1.2.0, and a format of the estate's
project files is to be tried before it is taken.

**Lean:** try CSharpier on the 28 files; take it if it keeps what MSBuild
reads and lays them out as Visual Studio does.

---

# Found by the redo of the capabilities and libraries

What the redo of every line under `module/core/capability` (transport
aside) and `module/core/library` found on 2026-12-09 and did not fix: a fix
that changes behavior or a signature others call, or that is not one line.
What it fixed is in its commits.

## 560. A Unix named pipe's timed-out open can wait forever

**At GA:** required. A Location over a named pipe on Linux or macOS whose
path is removed while it waits for its peer hangs a thread for good, where
a BizTalk or MuleSoft user expects a timeout.

Found in `module/core/library/net/src/pipe/unix.rs:146`. A FIFO's open
blocks until its other end opens, so the open runs on an opener thread and
the caller waits `within` for it. On a timeout the caller opens the other
end itself, so that the opener's open returns, and joins the opener. That
releasing open's result is dropped: where it fails, because the path was
removed or its mode changed, nothing meets the opener's open, and the join
waits forever.

Options: (a) where the releasing open fails, the timeout is answered and
the opener left to end when a peer comes or the process does; (b) the FIFO
opened without blocking and its peer awaited another way. Lean: (a), which
changes one arm.

Size: small, with a test that removes the path during the wait.

## 561. A named pipe's server thread keeps its client's identity when the revert fails

**At GA:** required. On Windows a node that impersonated a pipe's client to
learn its account goes on as that client where reverting fails, with that
account's rights instead of its own.

Found in `module/core/library/net/src/system/pipe/instance.rs:172`. The
instance impersonates with `ImpersonateNamedPipeClient`, runs what it was
given and calls `RevertToSelf`, whose result is ignored. An impersonation
lasts until the thread exits or reverts (Microsoft's documentation of
`ImpersonateLoggedOnUser`), so a failed revert leaves the thread as the
client for whatever it runs next.

Options: (a) a failed revert ends the process, said in the audit; (b) the
impersonation runs on a thread made for it, which ends either way. Lean:
(a), one line and an audit record.

Size: small. Windows only, built on Windows.

## 562. Accepting a connection polls every 200 microseconds

**At GA:** after GA. A listener answers within 200 microseconds and spends a
little processor while idle; a moving user meets no difference at GA.

Found in `module/core/library/net/src/accepting.rs:103`. The accept loop
sleeps 200 microseconds between non-blocking accepts so that it sees its
stop. Wanted: its caller hands it a handle that wakes it, so the loop
blocks until a connection or a stop.

Size: medium, every listener's caller.

## 563. A build's icon read takes any failure for a missing icon

**At GA:** after GA. A build whose icon cannot be read for a reason other than
its absence links no icon and says nothing; the operator sees a plain icon.

Found in `module/core/library/file/src/linked.rs:47`: `icons` answers
`std::fs::read(..).ok()`, so a permission or input/output failure reads as
an icon not there. Wanted: `None` for `NotFound` alone, and the build's
failure for the rest.

Size: small.

## 564. The directory sync catches a panic inside the library

**At GA:** after GA. Nothing a user meets: a panicking sync fails its callers
as it should. The estate's rule places a caught panic at the export edge
only, and this is the one place in the share that catches one elsewhere.

Found in `module/core/library/file/src/synced.rs:146`. The round's runner
catches the sync's panic so that the callers waiting on the round are
failed, not left waiting. Options: (a) keep it and record it in the rule as
the one place a panic must not strand its waiters; (b) a guard whose drop
wakes the waiters with a failure, with no catch. Lean: (b).

Size: small.

## 565. Five wire writers cut or panic on a value past their length field

**At GA:** after GA. Each needs a value past what its protocol carries in
use: an NTLM field over 64 KiB, an SSH string over 4 GiB, a form of over
four billion items.

Found in:

- `module/core/library/codec/src/form.rs:108`: a list of more than
  `u32::MAX` items writes `u32::MAX` as its count, a form read back short.
- `module/core/library/ntlm/src/field.rs:97` and
  `src/client_challenge.rs:232`: a value over 65,535 bytes is cut to
  65,535 without a word.
- `module/core/library/tls/src/possession/bound.rs:77`: a nonce over 65,535
  bytes is bound with its length held at 65,535.
- `module/core/library/ssh/src/write.rs:44`, `:54` and `:78`: `SshWrite`
  panics on a string over 4 GiB, said under `# Panics`.
- `module/core/library/postgresql/src/backend.rs:62`: `encode_backend`
  panics on a message past the wire's 16-bit counts or 32-bit lengths, said
  under `# Panics`.

Wanted: each refuses with the size, a `Result` its callers pass on, as
net's frame and HTTP/2 encoders do since this round.

Size: small each; the signatures change for their callers.

## 566. Secrets lie unwiped in memory in eight places

**At GA:** required. A node's memory, dumped or swapped, holds passwords and
keys after their use; a buyer's security review looks for exactly this.

The round wiped those in authenticate and its technologies, each through
`authenticate::zeroed` (`module/core/capability/authenticate/.src/zeroed.rs`,
one zeroed buffer of the length needed). Left:

- `module/core/capability/authenticate/scram/src/client.rs:27`: the
  client's password is a plain `String`.
- `module/core/capability/identify/.src/authorization.rs:47`: `basic`
  answers the password as a plain `String`, and `Presented` keeps its
  proofs as plain `String`s.
- `module/core/library/net/src/http/request.rs:43`: a request's headers,
  `Authorization` among them, are plain `String`s.
- `module/core/library/codec/src/digest.rs`: `HmacSha256`'s pads, derived
  from its key, are not wiped.
- `module/core/library/codec/src/base64.rs:45`: `encode` may reallocate
  while it pads, leaving a copy of what it encodes.
- `module/core/capability/authenticate/ldap/src/bind.rs:98`: the password
  goes into asn1 buffers that grow by reallocation.
- `module/core/capability/authenticate/ntlm/src/binding.rs:243`: RC4's
  output is not wiped.
- `module/core/capability/authenticate/kerberos/src/crypto.rs:127`:
  `n_fold`'s blocks on the stack are not wiped.

Lean: each through `authenticate::zeroed`, or codec's own wiping for the
libraries beneath it; the pads through an HMAC that wipes, the crate's own
where it offers one.

Size: medium.

## 567. Authorization by transport tells an address by a mechanism's name

**At GA:** required. Xmip reads no meaning from a name: a mechanism other than
`ip` that carries a client's address is judged to carry none, and a
transport policy refuses or admits by the name alone.

Found in `module/core/capability/authorize/transport/src/lib.rs:131`:
`address_of` asks `identity.mechanism.name() == "ip"`. `xcore::Mechanism`
records its class, layer and assurance, and ip, mac and dns share all
three, so no declared fact says that a value is an address.

Options: (a) a mechanism declares that its value is a network address, and
identify's ip technology declares it; (b) the ip technology records the
address under an evidence name the policy reads, which changes its claim.
Lean: (a).

Size: small: xcore, identify's ip and authorize's transport.

## 568. internal-ca's renewal tells a revoked certificate by its refusal's words

**At GA:** after GA. A refusal reworded makes the renewal of a revoked
certificate fail loudly, not wrongly; nothing reaches a user unseen.

Found in `module/core/capability/provision/internal-ca/src/renewals.rs:131`:
`refused.message.contains("revoked already")`. Wanted: provision's
`Issuer::revoke` answers a typed outcome that says the certificate was
revoked already.

Size: small.

## 569. A contract's type refusal lowercases its path and names

**At GA:** after GA. The refusal still says what is wrong; only its case is.

Found in `module/core/capability/contract/.src/layout.rs:75`:
`Required::mismatched` lowercases the whole message, the path, the
notation's own name for the type and the layout's kind included, so
`Order/ShipTo` reads `order/shipto`. Wanted: the message as written.

Size: small, with the technologies' tests that read the message.

## 570. An XML Schema's unreadable minOccurs or maxOccurs is taken as 1

**At GA:** required. A schema whose `minOccurs` or `maxOccurs` does not read
loads, and validates against one occurrence, admitting or refusing
Messages its author did not mean to; BizTalk refuses such a schema when it
is deployed.

Found in
`module/core/capability/contract/xml-schema/src/schema.rs:233`: `occurs`
answers `text.parse().unwrap_or(1)`. Wanted: the schema refused at load,
naming the attribute and its text.

Size: small.

## 571. An HL7 v2 acknowledgement breaks on a separator in its text

**At GA:** required. An `ACK` whose reason holds a `|` or a `^` splits MSA-3,
and the Party reads a malformed acknowledgement.

Found in `module/core/capability/contract/hl7-v2/src/lib.rs:212` and
`:220`: `acknowledge` writes `text` into MSA-3 unescaped, with the
original's encoding characters and with the default ones where the
original does not parse. Wanted: MSA-3 escaped by the encoding characters
the `ACK` itself declares, through er7's escape.

Size: small.

## 572. A COBOL copybook's OCCURS has no ceiling

**At GA:** after GA. A copybook is a developer's, not a Party's, and a
copybook asking for a billion occurrences is a mistake its author sees at
once.

Found in `module/core/capability/contract/fixed-width/src/copybook.rs:118`:
each occurrence of an `OCCURS n TIMES` item is a field of its own, so a
large `n`, whose offsets this round checks for overflow, still makes `n`
fields. Wanted: a ceiling on occurrences, said where the copybook is
bound.

Size: small.

## 573. zstd compression panics on a Stream that fails

**At GA:** required. A Preparation Step compressing with zstd over a Stream
that fails to read or write panics, where every other path answers a
refusal the node records.

Found in `module/core/capability/prepare/.src/compression.rs:156`:
ruzstd 0.9's `compress`, the version prepare takes, unwraps every read and
`write_all` it makes. Options: (a) the Stream read whole first and
compressed from memory into memory, so no input or output happens inside
the compressor; (b) a report upstream, signed Xmip, and the release that
answers it. Lean: both, (a) at once.

Size: small.

## 574. A Work Process unit's refused turn says no reason

**At GA:** after GA. The operator sees the status, `MALFORMED`, without why;
the unit's own tests say why.

Found in `module/core/capability/process/.src/export.rs`, `advance`: a turn
that does not read answers `MALFORMED` alone, and `last_error` is always
empty. `create` writes its refusal into the host's log since this round,
but `advance` runs on many threads at once (header section 13), so no
single error is the last. Options: (a) the reason into the host's log, as
`create` does; (b) the reason written into the turn's answer. The header's
owner decides.

Size: small.

## 575. Three helpers placed more than once

**At GA:** after GA. Nothing a user meets; a fix lands in one place instead
of several.

- A lock that recovers a poisoned guard: net (`src/lib.rs`, `Locked` and
  `ReadWriteLocked`) and file (`src/lib.rs`, `Locked`) each place one,
  because xcore's is not reachable from a library. Wanted: one home at the
  library level.
- `request_into`, nearly the same in
  `module/core/capability/provision/.src/carried.rs:97` and
  `.src/operator.rs:131`.
- The `Again` test guard, copied in resilience's bulkhead, circuit-breaker,
  fallback, rate-limit and timeout.

Size: small.

## 576. OpenPGP session keys come from a generator the process seeds

**At GA:** after GA. rand's `thread_rng` is a cryptographic generator seeded
from the operating system, so nothing is weak; the estate's own rule is
broken.

Found in `module/core/capability/prepare/rpgp/src/lib.rs:29`: rpgp's session
keys are drawn from `thread_rng`, while codec's `random` says a secret never
comes from a generator this process seeds
(`module/core/library/codec/src/random.rs`). Wanted: a rand 0.8 `RngCore`
over `codec::random::fill`, handed to rpgp.

Size: small.

## 510. The command line and the language server answer three edges wrongly

**At GA:** after GA. Each is an edge an operator rarely meets: an argument
that is not UTF-8, a build that writes beside its output, and a version
asked of the language server.

Found 2026-12-09 by the operation redo:

- `xmip` reads its line with `std::env::args()`
  (`module/core/operation/cli/src/main.rs:21`), which panics on an argument
  that is not UTF-8, where the line could be refused in words.
- The command line's build writes its document beside the target folder,
  outside `OUT_DIR` (`module/core/operation/cli/build.rs`), which cargo
  asks a build script never to do.
- The language server answers `--version` as a failure to start
  (`module/core/operation/gui/vscode/.src/main.rs:197`,
  `Unstarted::Version`): the version is said on standard error, audited as
  a failed `start`, and the process exits 2.

Needed: the line read with `std::env::args_os()` and a word for an argument
that is not UTF-8; the document written into `OUT_DIR` and copied by the
step that installs it; `--version` said on standard output with exit 0 and
no failure audited; a test of each.

Size: small, half a day.

## 511. The operating library loses or blurs the words of a refusal

**At GA:** after GA. The refusal still reaches the operator as a status;
what is lost is why, which an operator reading a surface misses and a
moving user meets only where a node's queue or certificate is broken.

Found 2026-12-09 by the operation redo, under
`module/core/operation/operate/src/ffi`:

- `dead_message.rs:74` drops each pickup's read error (`.ok()` in a
  `filter_map`): a node whose queue does not read is left out of the list
  without a word.
- `remote/act.rs` (`xmip_secret_v1`, `xmip_secrets_v1`) chooses its status
  from the outcome the node answered before its words are read.
- `secure_listener/session.rs` loses an error's words on read and write;
  the header gives them no room.
- A certificate that does not read is `XMIP_E_IO` at serve (`served.rs`)
  and `XMIP_E_INVALID` at remote open, as the header says of each.
- The runtime's `declared::standing` answers an empty list for a folder it
  cannot read (`module/platform/runtime/src/declared.rs`), the platform's
  to change.

Needed: a field or a status for a pickup that did not read; the status
chosen from the words; room in the header for a session's words; one
status for a certificate that does not read; a test of each.

Size: small, a day with the header.

## 512. The operating library reads twice, and its header leaves two promises unsaid

**At GA:** after GA. Each costs time or a reader's certainty, never a
failure a moving user meets.

Found 2026-12-09 by the operation redo, under
`module/core/operation/operate`:

- `surface::asked` (`src/surface.rs:313`) reads its JSON twice.
- `InstanceQuery::apply` (`src/surface/instance_query.rs:96`) runs
  `ordered` again for lists already ordered.
- The table's context is reborrowed `&mut` on each call
  (`src/ffi/table.rs`): the header's section 5 says what a call lends is
  valid until the next call, not that calls on one table are serial.
- The order of the keys in operate's JSON depends on the build:
  `cedar-policy-core` turns on `serde_json`'s `preserve_order`, so operate
  writes keys in insertion order where cedar is in the graph and sorted
  where it is not.

Needed: one read of the asked JSON; `apply` taking what is ordered; the
header saying calls on one table are serial; one key order written
whatever the graph holds; a test of each.

Size: small, half a day.

## 513. The System Tests fall back to the system's temporary directory

**At GA:** after GA. It is the System Tests' own folder, never a node's;
a moving user never meets it.

Found 2026-12-09 by the operation redo: `publish_area`
(`test/core/system-test/src/environment.rs:307`) falls back to
`std::env::temp_dir` where no area is named, which `rust-style.md` 5f
allows only in `bin/roll.rs`; and `test/Rust.Style.Test.ps1`, which looks
for `temp_dir(`, never sees `temp_dir` passed as a function value.
`Start-XmipTest` relies on the fallback when no area is named, so the
redo kept it, said with an `#[expect]` whose reason records it.

Needed: `Start-XmipTest` naming the area always, the fallback gone, and
the style test finding `temp_dir` however it is named.

Size: small, two hours.

## 514. Ctrl+C ends a command-line follow over a listener only at the node's next turn

**At GA:** after GA. The follow ends within a second either way; a moving
user meets a pause, never a failure.

Found 2026-12-09 by the operation redo: a follow's stop is now a raise
that wakes every wait on it at once (`operate::surface::stopped`), but a
listener's follow waits on the node itself for up to a turn, a second
(`module/core/operation/operate/src/surface/listener/follow.rs`,
`TURN`). The operating library ends that wait at once through
`ListenerSurface::end`; Ctrl+C in `xmip --follow` raises the stop alone,
so the follow hears it at the end of the node's turn.

Needed: the stop's raise reaching the listener's node wait, so Ctrl+C ends
a follow over a listener at once; a test timing it.

Size: small, two hours.

---

# Resolved

Kept because a problem and its answer are one document. Each says what resolved
it and when. Nothing below is work.

## 715. The Topology moves a Party when a node beside it restarts — **Resolved**

Found 2026-12-26 by the owner in Operations Desktop, over a cluster at chaos.
A Party stands at the mean height of the nodes its lines reach. A node that
stopped lost its stage and with it the line, so its Parties moved, and moved
back when it started.

Resolved 2026-12-26 by option A, at the one place that gathers the cluster.
The gatherer remembers what each member last drew of itself. One that says
nothing is drawn as that, still: its stages, its Parties and their lines stand
where they stood, in the mood it was found in (ADR-0052, amendment
2026-12-26). A node a gatherer has never heard has nothing to be remembered
by, and its Parties take their place when it first answers.

## 712. A name Windows reserves passes the check of what a send writes — **Resolved**

Found 2026-12-25 by a review of the transports. A Message received as
`CON.xml` or `report.` was written on Windows to a device, or under another
name than the one said.

Resolved 2026-12-26 by option A. `file_name` refuses for good, on every
platform, a device's name in any case and with any extension, and a name
ending in a dot or a space, saying why (ADR-0024, amendment 2026-12-26).

## 706. A forward clock jump locks a host out of its directory checkpoint — **Resolved**

Found 2026-12-25 by the review. The checkpoint keeps the latest time it saw
and refuses an earlier one, so that a clock set back never revives an expired
grant. A clock that jumped ahead and was then corrected left a time in the
future, and every directory login at the host was refused until that time
came.

Resolved 2026-12-26 by option A. An administrator says the clock is right with
`xmip-service --configuration <path> --membership <directory.toml>
--clock-corrected`, which sets the recorded time back to the clock and is
audited with how far ahead it was. The snapshot accepted and its order are
kept, and a clock before that snapshot was issued is refused. The processes
running on the host follow the correction at their next check. The refusal
says that the clock was ahead and names the act, at the node, the CLI and
`xmip-directory verify` (ADR-0009, amendment 2026-12-26).

## 709. A runtime panic in the middle of an act reads as refused — **Resolved**

Found 2026-12-25 by the review. A panic inside a call across the operator
boundary is answered `XMIP_E_PANIC`, and every status but three read as
refused. An operator told that an act was refused does it again, and it may
have been done.

Resolved 2026-12-26 by option A. `ActOutcome::of_status` reads
`XMIP_E_PANIC` as uncertain, and so does the one way .NET makes a call that
acts (`NativeOnce`), so an act, a pause, a resume and a secret set are told
as what may have been done, on every surface (ADR-0014, amendment
2026-12-25).

## 711. A node installed by hand as an account of its own does not start — **Resolved**

Found 2026-12-26 while problem 710 was tried on AlmaLinux 10, and in Windows'
code the same day. Where no slice is in place, `xmip-service --install` makes
the cluster's authority in `config/authority` and signs the starter with it.
That folder and both files in it were their maker's alone, so a service
running as `--account` could not read the certificate it checks its slice by
and refused to start: *no cluster authority's certificate at
/opt/xmip/config/authority/authority.pem: Permission denied*.

Resolved 2026-12-26 by option A. `--install --account` gives the account the
folder and the certificate to read (`.src/service/account.rs`), and the key
stays its maker's alone. The account's group is asked of the system by its
number, for macOS's `chown` leaves the group as it was where a name ends in a
colon, which the membership of problem 710 relied on.

## 710. A node desired state installs grants no one a role — **Resolved**

Found 2026-12-26 by the service tests. An installed node takes its callers'
roles from the administrators' directory snapshot alone and ignores the
`[operate]` lists of its slice. Both environment templates still listed the
operators in the slice, and neither put a snapshot, its identifier or its
checkpoint on the machine, so every node they made refused its operator and
the System Test's rig.

Resolved 2026-12-26 by option A, the templates provision a snapshot
(ADR-0009, amendment 2026-12-26). `Write-XmipDeployMembership` writes it on
the machine deploying: this host's own where it has a provisioned directory,
else, for a Development or Test environment, one made from the certificate the
deployment issued, an Administrator of the cluster, and each account
`-Operator` names, an Operator. Microsoft DSC (`Xmip.Node/Membership`) and
Ansible (`xmip_node`) place it before the package. `xmip-service --install`
puts the first in place and tells the service where it is, and
`xmip-service --membership` a later one, with no restart. A container of the
System Tests is given the same. `xmip-service --slice --operators`, which
listed names no installed node reads, is gone.

## 697. SMTP drops the final line ending from an external message — **Resolved**

Resolved 2026-12-25. Python's smtplib sent a message ending in
`.hello\r\n`. The shared SMTP and POP3 reader stripped the last CRLF
along with the dot line. Two Xmip endpoints hid this because the writer
always added an extra CRLF.

Standard mail retains the final line ending and completes an unfinished
line once. Empty mail stays empty. See [SMTP](https://www.rfc-editor.org/rfc/rfc5321.html#section-4.1.1.4)
and [POP3](https://www.rfc-editor.org/rfc/rfc1939.html#section-3).
Xmip peers can explicitly negotiate `X-XMIP-OCTETS` for exact Streams.
The shared reader enforces the limit on decoded bytes. The SMTP writer
still streams one piece at a time.

The SMTP and POP3 `tests/mail.rs` fixtures reproduced the defect in
both directions before the fix. Both suites, single-byte reads, the
bounded send and the original smtplib exchange passed on Windows and Linux.

## 337. Many-to-many hand-overs lacked measured traffic — **Resolved**

Found 2026-12-05. A Subscription total cannot tell which of several
eligible nodes took each Journey. Storage IO totals cannot identify
the other end either.

Resolved 2026-12-25. The consuming node records a hand-over from the
publisher when Storage accepts the first Send or Work Process step.
Topology applies the resulting Journey and byte counts to configured
pairs. The regression test has two publishers, two consumers and an
idle link. The live business test compares publisher pickups,
consumer reports and the gathered drawing (ADR-0052, amendment
2026-12-25).

## 250. The Reference Environment's operation lines passed unrelated nodes — **Resolved**

Found 2026-11-28. Moving the operation band alone left lines closer than
0.05 to unrelated nodes on the Reference Environment map (ADR-0052).

Resolved 2026-12-25. Observe keeps the role columns fixed and adjusts
spacing on an obstructed grid. It accepts a change only when every line
clears unrelated nodes and the bands and boxes remain in order. The
bounded search keeps the original grid if it cannot find a clear one.
`no_line_runs_through_a_node_it_does_not_join` runs again with numbered
Parties and with one, two and three shared Parties per side. The same
links in reverse order must yield identical positions.

## 458. A Receive Location cannot name the Party it takes without narrowing its authentication — **Resolved**

Resolved 2026-12-25. [Receive source names](../architecture/deployment-model.md#receive-source-names)
use `from_party` on a Receive Port or Location. Configured and running
views share the same source and retain external machine names. The Parties
report distinguishes a declared source from caller verification. The
designer resolves the reference independently of `accept.party`. The
running TCP test delivers a Stream through a circumstance-only Location
and measures traffic on the named link. No identity is inferred from it.

## 404. The VS Code language server fails on ordinary input — **Resolved**

Resolved 2026-12-24.
Completion handles empty documents and out-of-range positions. A failed
load now drops its copy guard. Regression tests cover both cases.

## 436. The MCP server says what Xmip holds, never how to talk to it — **Resolved**

Resolved 2026-12-24.
The server advertises `prompts/list` and `prompts/get`. Health and crossing
questions require a scope published by the selected installation. Prompt
retrieval does not run a probe.

## 478. The Firewall & Proxy Quest probes a crossing at its protocol's port — **Resolved**

Resolved 2026-12-24.
The crossing keeps its path and carries the bound Send Location port
separately. Bypass matching and tunnel probing share the port selector.
The full report row names the explicit port.

## 257. A standby is said ready only at the frame after its last write — **Resolved**

Found 2026-12-02. A standby that had replayed its last missing write
could wait for another frame to trigger a sync. With an idle primary,
it could report zero writes to go until the next heartbeat.

Resolved 2026-12-22. Finishing replay syncs before reporting ready.
A primary now also sends the existing beat frame at the end of each
nonempty shipping turn. A full batch triggers a local sync even if an
older primary keeps streaming. No fixed 10 ms sync interval remains.
The stepped-clock tests in `standby/tests/synced.rs` check completion
without elapsed time. The loopback test in `standby/tests/costs.rs`
checks that one small write becomes durable before a long idle beat.

## 86. A post among eight senders is answered in 14 ms on Linux, beside a bound of 5 ms — **Resolved**

Found 2026-11-20 on the Linux build machine in the runtime's `measured`
program, and measured again on 2026-11-21 in two runs of two:
`side_by_side::eight_senders_at_once_are_carried_side_by_side`
(`module/platform/runtime/tests/measured/side_by_side.rs:237`) fails
`answered.fastest_of_five < 5 ms`: `a Message of eight senders at once, its
post answered: the fastest of five 13.919526ms; median 14.535945ms, p99
15.34154ms, worst 22.031374ms over 400` (14.349411ms in the other run). On
Windows the same test passed the same day with 4.8023ms, a thin margin. A
post is answered once its Message is durable, so the bound holds the disk's
sync as well as Xmip's work: that machine's disk took 7.5 ms for each
synced write of 4 KiB (200 written with `dd oflag=dsync` in 1.504 s). The
disk's time is never Xmip's and never held to a bound (ADR-0018, amendment
2026-11-09); whether this bound measures Xmip's share apart from the disk's,
as the carried file's does, is open.

Resolved 2026-12-19 by ADR-0018's eight-sender amendment. The in-memory
post check measured 1.21–1.31 ms across five runs on Pluto, fastest of
five in each. The separate RocksDB run still reports durable latency.
In five alternating pairs of 400 posts each, grouping the next burst after
a slow flush reduced the median of run medians from 18.02 to 11.20 ms.
The 99th percentile varied from 20.08 to 28.82 ms before and 22.67 to
33.45 ms after. There is no consistent improvement in the tail.

## 658. The cluster designer chooses its declaring forms by a view's name — **Resolved**

Found 2026-12-09 by the redo of the extension's TypeScript. The webview
holds two lists the server owns: the Node view draws *Declare a node* where
a view's kind is `node` (`extension/webview/designer.ts`), and the Route
view's *Declare* bar lists Receive Location, Work Process and Send Port with
the edit each is declared by (`extension/webview/routes.ts`). What may be
declared, and by which edit, is `xmip-core-configure`'s, whose edits are
named by their own type.

*Resolved 2026-12-18:* The Rust design views supply named declaration templates from the actual
ClusterEdit and ApplicationEdit variants. The Node view offers a declaration
through its Nodes capability. Each Application supplies the titles and edit
templates for its Route view. Both use the same webview form. A new named
declaration uses that form without adding a TypeScript edit tag or kind test.

## 659. The Work Process designer draws a step by its kind's name — **Resolved**

Found 2026-12-09 by the redo of the extension's TypeScript. The webview
decides from a kind's name whether a step is round (an event, a boundary), a
diamond (a name ending in `Gateway`) or a box, and which glyph a task takes
(`extension/webview/diagram.ts`), and which properties the panel offers
(`extension/webview/properties.ts`): a
service task's call, a receive task's batch, a Correlation on three kinds,
a duration on the two timers. `xmip-core-process-bpmn` already classifies
the kinds the same way for the size it draws each at (`diagram::size`).

*Resolved 2026-12-18:* The BPMN component owns the palette, figures, default sizes, glyphs,
attachment choices and editable properties. The language server serializes
that description with the design. The webview renders those capabilities
without classifying a step by its name. New kinds using existing controls
need no matching webview list.

## 500. A secret printed in a Debug form, or copied out of its keeping — **Resolved**

*Resolved 2026-12-09* (the operation redo), problem 381's kind: the SQL
archive's `Server` and the Cloud Storage archive show a `Debug` written by
hand, the password `<secret>` where one is set and the bearer token never
(`module/core/operation/archive/.src/sql.rs`,
`module/core/operation/archive/google-cloud-storage/src/lib.rs`); the
System Tests' far-end `User` shows its account and its Send Port only
(`test/core/system-test/src/external/serving.rs`); and the drop box's far
ends keep their key in `Zeroizing` (`test/core/system-test/src/drop_box/far_ends.rs`).

Found 2026-12-09 by the operation redo:

- The SQL archive's `Server` derived `Debug`, printing the database
  password in any `{:?}` of it and of a `SqlArchive`.
- The Cloud Storage archive had no `Debug`; a derived one would have
  printed its token.
- The System Tests' `User` derived `Debug`, printing the password.
- The drop box's far ends copied their key out of `Zeroizing` into a plain
  `String`.

## 501. A failure written over the last good file, or lost without a word — **Resolved**

*Resolved 2026-12-09* (the operation redo): observe's `to_toml`
(`publication.rs`, `curve.rs`, `recent.rs`) answers `Result`, and
`Publication::write` returns its error, so every publisher — operate, the
runtime and the System Tests — audits it or returns it and the last good
file stays; the audit keeper tells the operating system's log when keeping
a record panicked (`module/core/operation/audit/src/keeper.rs`); the
command line's build says a failed copy as a cargo warning
(`module/core/operation/cli/build.rs`); and the System Tests report each
thread that panicked, the heartbeat's included, and audit the far ends'
end as the failure `far-ends` (`test/core/system-test/src/roll.rs`).

Found 2026-12-09 by the operation redo:

- `to_toml` wrote an empty text where serialization failed
  (`unwrap_or_default()`), and `Publication::write` put it over the last
  good file; the System Tests' `node_toml` dropped the hand-overs the same
  way.
- A record whose keeping panicked was lost in silence
  (`keeper.rs:88`, `let _ = catch_unwind`).
- The command line's build lost a failed copy of its document without a
  word (`build.rs:43`).
- Five thread panics in the System Tests were dropped unread, a heartbeat
  that panicked in `bin/node.rs` was never said, and two tests hid a failed
  write behind `.ok()` (`tests/spawned/liveness.rs`, `nodes.rs`).

## 502. A reader that panicked, or refused what it could read — **Resolved**

*Resolved 2026-12-09* (the operation redo): the audit reader takes an
identifier's first characters by bytes it has checked, held by a test with
a multi-byte character among them
(`module/core/operation/audit/src/audit_lookup.rs`); the audit store and
the System Tests' database read through a poisoned lock (`xcore::lock::Locked`).

Found 2026-12-09 by the operation redo:

- `audit_lookup.rs:54` sliced `&hex[..12]` by byte after taking thirteen
  characters, so an identifier with a multi-byte character among its first
  thirteen (`aaaaaaaaaaaé7`) panicked the reader.
- `audit_store.rs` refused every read after a panic poisoned its index
  lock ("the audit reader's index was poisoned").
- The System Tests' `held_row` failed on a poisoned lock
  (`test/core/system-test/src/database.rs`).

## 503. A follow that looked again and again, a lock held through slow work, a drop that waited — **Resolved**

*Resolved 2026-12-09* (the operation redo): a follow's stop is an
`xcore::wake::Revision` raised once, which wakes every wait on it at once
(`OperatorSurface::watch`, `operate::surface::stopped`); a snapshot's
follow waits on that stop, woken by the operating system's watch of its
directory and settled on it too
(`module/core/operation/operate/src/surface/snapshot_watch.rs`); the
operating library's surface counts what its follow told with a
`Revision` in place of its own count and condition variable
(`src/ffi/surface.rs`); Ctrl+C in `xmip --follow` raises the stop, through
a pipe on Unix since a signal handler may take no lock
(`module/core/operation/cli/src/system/interrupt.rs`); a listener's follow
refused for good rests until its end; and in the System Tests a lock is
let go before a measure or a directory read, a drop only signals and a
`stop` waits, and a stop both kills and waits.

Found 2026-12-09 by the operation redo:

- Every follow looked at its stop every 50 ms (the default watch), 100 ms
  (a snapshot's and a listener's with no node), so ending a follow waited
  up to a look and an idle follow woke ten to twenty times a second
  (`module/core/operation/operate/src/surface.rs:188`, found by the
  performance hunt).
- A listener's follow refused for good (`node.follow` answering `Err`)
  asked again at once, spinning a core until its stop
  (`surface/listener/follow.rs:43`).
- The System Tests' `headroom.rs` held its lock through a two-second
  measure and `carried/spot.rs` through a directory read; five drops waited
  (joins, a ten-second wait, a kill and wait); and `cluster/spawned.rs`
  skipped the wait where the kill failed for a process already gone.

## 504. Words that said what had not happened, and checks that no longer held — **Resolved**

*Resolved 2026-12-09* (the operation redo).

Found 2026-12-09 by the operation redo, each fixed:

- A far end that had ended was said to have "said nothing within 5s"
  (`test/core/system-test/src/external.rs`, `dropped`); it says
  "{name} has ended".
- A refusal of the real identification gate read as "no identity was
  presented" (`test/core/system-test/src/identity/gates.rs`); it has its
  own words.
- The operating library's listen answered `XMIP_E_CAPACITY` with no words
  (`src/ffi/event/hub.rs`); it says why.
- The OTLP and Prometheus tests' lists of figures stopped at eighteen when
  observe added `latency_us`, `stored_bytes` and `growth_bytes_per_hour`, so
  both failed; the Prometheus counts read `FIGURES.len()`.
- The library's entry point on Windows expected a `non_snake_case` lint
  the compiler never raises on a foreign-ABI `no_mangle` function
  (rust-lang/rust issue 31924), so a Windows build with warnings denied
  stopped on the unfulfilled expectation (`src/ffi/resident.rs`).
- The System Tests read the time outside `xcore::Clock`
  (`src/drop_box.rs`, rule 5e), a doc paragraph described a function no
  longer there (`src/stress.rs`), and the designer's tests named a Party
  by the word kept for those who invest in Xmip (`design/offered.rs`,
  `references.rs`, `view_edit.rs`); it is `example`.

## 1. Eight orphaned tests hold the build red — **Resolved**

*Resolved by option A before 2026-08-30, recorded here 2026-09-03.*

`test/` holds no `.rs` file. The eight went with the crate move of 2026-08-26
that emptied `src/`, and the Suggested order recorded them gone on 2026-08-30.
This entry did not move with it, so the register went on opening with a red
build for four days after the build was green.

Every `.rs` file in `test/` imports `xmip_linear_kernel`, the crate's pre-narrowing name.
They reference modules `src/lib.rs` does not publish. One, `xmip_message_model`, names a
module that no longer exists in `src/` at all.

| option | effect | cost |
|---|---|---|
| **A. Delete all eight** | build green today | loses nothing that currently runs; git keeps the history |
| **B. Move to `attic/`** | build green, files stay visible | a folder of code that compiles against nothing |
| **C. Restore them** | keeps the coverage | must publish ~40 modules from `lib.rs`; one test is unfixable regardless |

**Lean: A.** Eleven unit tests inside `journey_model`, `transport_technology` and
`vertical_slice` still run and cover the live architecture. B only makes sense if you want to
read the old design without `git log`.

## 2. Roughly forty files in `src/` are published by nothing — **Resolved**

*Resolved 2026-08-26 by neither option, recorded here 2026-09-03.*

`src/` holds one file. The forty went to the repositories that own them rather
than to `attic/`, and `src/lib.rs` names every destination in its own header.
The command this problem opens with cannot be run: `src/main.rs` is deleted,
which answers the question it was meant to ask.

`src/lib.rs` exposes four modules — `contracts`, `journey_model`, `transport_technology`,
`vertical_slice`. `src/` holds about forty-five files.

**First, one command**, because it decides everything:

```powershell
Select-String -Path src\main.rs -Pattern '^\s*(pub )?mod ' | ForEach-Object { $_.Line }
```

| if main.rs... | then | option |
|---|---|---|
| declares them | they are live, owned by the binary | leave, or move the shared ones into the library |
| does not | forty files compile in nothing | **A.** delete · **B.** move to `attic/` · **C.** publish incrementally from `lib.rs`, fixing as you go |

**Lean: B if orphaned.** Deleting forty files of design work outright is harsher than parking
them. Moving them out of `src/` stops them reading as live code, which is the actual harm.

## 3. Edition mismatch — **Resolved**

*Resolved by option B, recorded here 2026-09-03.*

`architecture.toml` and the workspace `Cargo.toml` both say edition 2021. The
manifest key is `[crate]`; `cratePolicy` appears nowhere in its history, so the
name below was already wrong when it was written.

Option A — the migration to 2024 — is undone and unfiled. It is a migration
rather than a mismatch, and it needs its own entry the day someone wants it.

`cratePolicy` says edition 2024. The workspace `Cargo.toml` says 2021. Toolchain is 1.94.1,
so both are available.

| option | effect |
|---|---|
| **A. Move the workspace to 2024** | matches stated policy; a real migration with borrow-checker and prelude changes |
| **B. Change `cratePolicy` to 2021** | one-line honesty fix; policy follows reality |

**Lean: B now, A later.** Do not attempt an edition migration while the build is red. Make
the manifest tell the truth today, migrate deliberately once green.

## 11. `xmip-module-api` and `xmip-module-abi` still exist — **Resolved**

*Resolved by option A, recorded here 2026-09-03.*

`crates/` does not exist. Both crates are gone and `xmip-core-abi` is real —
seven files at `module/foundation/abi`, with the specification beside them.
What remains are citations inside ADR-0012 and ADR-0016, and those are correct
as they stand: a record says what was true when it was written.

`xmip-module-api` re-exports `xmip_core::contracts::*`, which is what pulls implementers into
Rust and into AGPL by linkage. `xmip-module-abi` still carries `ModuleAbiKind`, removed by
clause 5 of ADR-0012. Its package is named `xmip-abi`, disagreeing with its directory and
with `cratePolicy.primaryCrateMatchesRepository`.

| option | effect |
|---|---|
| **A. Consolidate into `xmip-core-abi` now** | one crate, correct name, boundary matches the header |
| **B. Wait for the first real module** | avoids churn, but the contradiction stays in the tree |

**Lean: A, once the build is green.** Blast radius is small — two consumers,
`xmip-handler-file` and `xmip-host`. And you can now verify it with `cargo build`, which you
could not before.

## 6. `logic` has three implementations and an unclear trait — **Resolved**

*Resolved 2026-09-08 by ADR-0043, option B: the sentence was written and it
names process nowhere.*

A Logic technology turns a Stream that arrived on a transport into a named
operation with typed arguments, and an operation's result back into a Stream,
using a contract to type both. `xmip-core-logic` holds the trait, four methods
in both directions; `soap`, `http-api` and `grpc` implement it, each its own
repository under it.

The question as it was recorded: state the trait in one sentence; if it cannot
be stated without describing `process`, fold it into `process`. Options were A,
fold, and B, keep and define. The lean was to run the test first; it was run.

## 18. Where does a Cluster-scope exclusiveness lease live? — **Resolved**

*Resolved 2026-08-27 by ADR-0024, and by dissolving the question rather than
answering it.*

There is no cluster-scope lease to place because there is no lease.
`xmip-core-exclusiveness` is retired and `ResourceClaim` in
`xmip-core-transport` replaces it: the endpoint's own atomic claim is
cluster-wide already, because the endpoint is one thing however many nodes are
asking, and the shared write path it needs is the Party's storage rather than
Xmip's.

All four options recorded here shared one assumption — that Xmip had to keep
the fact. It did not; the fact already had an owner.

What remained was two nodes on a protocol with no claim of its own. ADR-0024's
amendment of 2026-10-13 answers it by the owner's principle — every Receive
Location has one winner per artifact, regardless of protocol — and builds the
file family's: FTP, FTPS and SFTP claim by the turn and the rename, as the
file transport does. The rest is recorded there as the next step: the
brokers' one-consumer delivery declared, the object stores' and databases'
own exclusive steps, SMB, NFS and WebDAV onto the file family's claim, and the
claim through Xmip Storage for IMAP, POP3 and the polled reads.
The four options as they were recorded:

| option | effect |
|---|---|
| **A. One node holds the cluster lease store** | simple; that node is now a single point of failure and a shared write path for exactly the thing that must not have one |
| **B. Consensus among nodes** | correct and honest about the problem. It is also a distributed-consensus implementation, which the exclusiveness record ADR-0024 replaced spent its entire argument avoiding |
| **C. Cluster scope requires an external store, declared as such** | the five coordinators that record removed, readmitted for one narrow purpose and only when Cluster scope is actually used |
| **D. Cluster scope is not offered** | Node scope and resource-native claims cover more than expected — the file case is already handled by claiming the artifact itself |

**Lean: D first, C as the escape hatch.** The exclusiveness record ADR-0024
replaced already said a transport addressing a discrete claimable artifact
claims the artifact, and that claim is cluster-wide without any lease at all.
The remaining need for true Cluster scope may be small enough to make B's cost
absurd. Worth counting the real cases before building anything.

## 43. A Message waiting for a retry holds a place every Port shares — **Resolved**

*Resolved 2026-10-16 by the owner's decision of that day, built the same
day; recorded here 2026-10-16. What it left is problem 40 and the store
encoding below, which no release carries yet.*

Raised by the outside review of 2026-10-16. Admission counts every Journey
the node owns against one node-wide number of places
(`runtime/src/send_step/admission.rs`), a Message waiting for its retry's
due time included: `dispatch.rs` keeps it owned until its next pass ends.
That holds memory to the pool, as intended, and it lets one failing Send
Port fill every place with Journeys that only wait, so a scan finds no room
and the healthy Ports send nothing until the failing one's retries end.
Decided by the owner, 2026-10-16: a waiting Journey holds no place. Its
claim and place are released, Xmip Storage keeps its due time in its queue,
and a scan takes it again once it is due, so what waits stays in the Ledger
and a far end that fails cannot stop the others.

Built 2026-10-16. The hand-on that writes a Journey Recovering names its
queue and its backoff (`HandOn::waits`), and Xmip Storage keeps its due
time at its place in that queue — the `held` table's `due_at`, on Xmip
Storage's clock — and releases the claim, in that one write; nothing stays
owned, so its place in the Send pool frees with it. A read of a queue
answers with Xmip Storage's clock beside its entries
(`HeldQueue::read_unix_nanos`, `HeldQueue::due_in`), so a node tells how long
one still waits as a duration and never compares two clocks. A scan passes
over an entry not yet due without claiming it — on a Sequential Port
reading it, so its sequence waits behind it — and claims it once due, on
any node, its tries counted on from its `attempts`. The node keeps per
queue only the earliest due time and how many wait (`send_step::due`), as
the queue's last read showed and as each hand-on Xmip Storage took since
that read began noted, and wakes for that time; until that evening a read
of the whole queue that passed a Journey's place before its hand-on landed
dropped the due time the hand-on had noted, and a short backoff waited up
to a `send_scan`, a second by default, past its due time
(`send_step::due`'s tests hold the race); the list of every
waiting Journey in memory is gone, and with it the resume path and its
renewal. A pass whose claim was not surely the node's when it began now
tries nothing and writes nothing (`Ended::Untried`): it had been written
Recovering, a send entry and a backoff for a try never made, which a node
under load showed as one entry too many in
`send::a_retry_due_is_tried_again_on_the_active_location_and_sent`.
`tests/ledger/send_waiting.rs` proves a healthy Port sending all its
Journeys while three times as many as the pool has places wait on a far end
that always fails, no claim held by a waiting Journey, every due time kept
across a restart, and a pass that tried nothing leaving no entry. Releasing
the waiting claim brought in a race, found 2026-10-17 as that test failing
about one run in twelve: a scan that had read the queue before a Journey's
Recovering hand-on landed took the claim nobody held any more and sent it
again at once. Every claim a scan takes now reads the place again under it,
its due time with it (`send_step::scan`, `runtime-model.md` section 10,
corrected 2026-10-17), and
`send_waiting::a_scan_that_read_its_queue_before_a_retry_was_handed_on_never_sends_it_again`
holds the race open with `fixture::Failing::after`. What it left: an embedded store made before it reads no held entry, and before the
first release nothing migrates it; a scan still reads every waiting entry
of a queue at each `send_scan`, as it reads every entry, which is problem
40's, and problem 44's, resolved 2026-10-21.

## 39. A send the process did not finish leaves its file behind — **Resolved**

*Resolved 2026-10-19 by the owner's decision of that day, built the same
day (ADR-0024, amendment 2026-10-19).*

Found 2026-10-12, making the file transport's send atomic: a send wrote
`<target>.xmip-sending.<pid>.<count>.<nanos>` beside its target and
renamed it into place, so a reader sees the old file or the whole new one.
A process that died between the two left that file in the directory for
good. Receive never took it, and nothing removed it. Removing them at a
node's start, as it recovers its claims, needed a decision on whose they
are: the name carried the process, not the node.

Decided by the owner, 2026-10-19: the temporary file's name carries the
node's identity, not the process's, and at its start the node removes its
own leftovers while it recovers its claims. It removes no other node's
file.

Built 2026-10-19. The name is
`<target>.xmip-sending.<the node's location, percent-encoded>.<count>.<nanos>`,
the node's identity as a claimed name carries it, written once in
`xmip-core-transport`'s `claim/unfinished.rs` (`Claimant::sending`) and never
an arrival (`claim::may_arrive`). A starting node's recovery removes the
ones its own name records (`Claimant::remove_unfinished`, from
`Claimant::recover`), never one a send of the same process is still writing
(`claim::Unfinished` holds it in the process's set of sends in flight). The
file transport is the family's one technology that writes beside its
target; a Receive Location removes its node's in its drop directory, a Send
Location, whose address names the file it writes, beside that file — it
learns its side as it is built (`transport::Configured::sided`). Building it
found that a file Send Location's start had read its address as a drop
directory, so a node whose file Send Location had sent once could not start
again; it no longer does.

## 40. A queue's gap between two held entries is read place by place — **Resolved**

*Resolved 2026-10-19 by the owner's agreement that day to the proposal
below, built the same day (ADR-0013, amendment 2026-10-19).*

Found by the performance review of 2026-10-12, and repaired in part the
same day: a queue whose oldest entry is all it holds paged in two reads,
and taking its last entry out read none of the gap. What remained: a gap
with held entries on both sides was read one place at a time, by a page
and by the move of the queue's first place inside the one commit writer,
because an entry's key in the encrypted store is a keyed hash and so has no
order to scan. Proposed, and agreed by the owner on 2026-10-19 as written:
an index on (queue, sequence) in the held and dead-message tables, written
with the record like every other index; a page one ordered index scan from
its place; the first place found when a read asks for it, so no gap is
walked in the commit writer. An embedded store made before it lacks the
index, and before the first release nothing migrates it.

Built 2026-10-19. The schema definition (`persist::storage::schema`)
indexes each kind of queue on `(queue, sequence)`: `held_place`,
`dead_message_place`, and `failed_message_place` — the index of failed
Journeys is numbered and read by the same mechanics, so its gap was the
same (problem 34), and its record now carries its queue. On a database
server each is the table's primary key, so the scripts under
`deploy/database/<server>/` make no second index and are unchanged. The
embedded engines keep it as entries of their own, written and taken out
with each entry by the one writer (`storage/columns.rs`). A page is one
ordered range of the index from its place and a read of each entry found
(`queue::page`, `Columns::find_from`, `EncryptedStore::scan_index_keyed`);
the writer keeps as the first a place no entry is held before, moved only
when the queue empties, and the read finds the first. Over a gap of a
million places (`storage/queue.rs`'s tests, counted and timed in memory, a
debug build, the fastest of five rounds): a page of the two entries either
side of it is three key reads and one range, 16 µs; the writer's part of
taking out the first, three key reads and no range, 20 µs. An index entry's
key is in the clear as every index entry's is: it shows each entry's place,
the order of a queue and the size of its gaps, beyond what `held_time`,
`dead_message_time` and `journey_state` showed already.

What it left: on RocksDB a removed index entry is a tombstone until
compaction, so a range across a gap just emptied steps over its tombstones
inside the engine — no record read, none decrypted — and that was not
measured on RocksDB here; and a scan still reads every entry its queue
holds at each `send_scan`, waiting or not (problem 43's remainder), which
an index does not change. Both are problem 44's, resolved 2026-10-21.

## 41. A released database schema has no way to change — **Resolved**

*Resolved 2026-10-19 by the owner's agreement that day to the proposal
below, built 2026-10-20 (ADR-0015, amendment 2026-10-20).*

The owner, 2026-10-12: *The database creation scripts are very static,
that might be good since we have not published. But when we have they have
to alter databases and schema objects.* Until the first release nothing is
migrated (CONTRIBUTING: deleted, never deprecated), and
`deploy/database/<server>/` created each data domain's database whole from
the one schema definition (`persist::storage::schema`). Once a release is
installed, the next one has to alter what it made. Proposed: each database
records the schema version it was made or last altered to, and a Storage
node refuses one whose version it does not know, naming both; the upgrade
scripts are generated from the one schema definition as the difference
between two releases, `04-<domain>-upgrade-<from>-<to>.sql` for each
server, run in order; an upgrade only adds — a table, a column, an index.
The embedded engines need the same version and step, run by the Storage
node itself. Agreed by the owner on 2026-10-19 as written: *each database
records its schema version, and the upgrade scripts are generated as the
difference between releases, adding only*.

Built 2026-10-20. **Every database records its version** in a table of its
own, `schema_version` — `version` and `recorded_at`, a row for each version
it has held — in the runtime, the administration and the audit databases
alike; it holds the highest. `schema::VERSION` is the build's, 1 until the
first release. **The difference is what was added**: every table, column and
index of the definition says the version that added it (`since`), so the
schema at a version is what was added at or before it, and an upgrade from
one release to a later one makes the tables, adds the columns and makes the
indexes added between them, then records each version reached
(`schema::upgrade`, `schema/upgrade.rs`). The definition has no way to say
a drop or a rename, and what it may say is held by a test: a version from 1
to the build's, nothing older than its table, a column added to a table
already made one that may hold nothing, a key the table's from the first,
and each released schema's fingerprint unchanged (`RELEASED`, empty until
the first release). `03-<domain>-schema.sql` makes `schema_version` and
records the version it made; `scripts` writes one
`04-<domain>-upgrade-<from>-<to>.sql` for each release after the first, and
`cargo test --test database` holds `deploy/database/<server>/` to them.
**The embedded Storage node** reads each database's version as it opens,
records each version after it, and refuses a database newer than its build
in words naming both (`Embedded::over`, `embedded/versioned.rs`,
`PersistError::Schema`); a step needs nothing else there, since a table is a
kind of record and a column a value of the sealed body. **A node publishes**
each database it keeps at `<node>/storage/<domain>`, its evidence `schema
version <n> on <engine>`, so `xmip health`, `Get-XmipHealth`, the GUI's
tree and the publication itself show it, and the service says it as it
starts. **The tool act** is `xmip database <server> --from <version>
[--to <version>] [--out <folder>]` and `Get-XmipDatabaseScript -Server
-From [-To] [-Path]`, over `xmip_database_upgrade_v1` (`xmip_operate.h`
section 20); before the first release every upgrade is none and is refused
in those words.

Drafted 2026-10-20, each marked so in ADR-0015's amendment, and **decided
by the owner, 2026-10-21**, as drafted:
an index added to a table already made is refused by the definition's test
until the embedded engines can write its entries for the records they keep;
a database that recorded no version is recorded at the build's, since
before this every store was made at version 1 and none is released; on a
database server, whose login may not alter the schema, a Storage node will
refuse a database older than its build too, naming the scripts to run, once
that backend is built; and version 1's fingerprint is recorded at the first
release.

## 44. A send scan reads every entry its queue holds — **Resolved**

*Resolved 2026-10-21 by the owner's decision of 2026-10-19, built the
same day (ADR-0013, amendment 2026-10-21).*

What problems 40 and 43 left: at every `[tuning] send_scan` a scan read
every entry its Send Port's queue held to find what was due, so a far end
that failed for an hour made every scan read every Message waiting on it,
and a Journey that failed was read at every scan to be passed over.
Decided by the owner, 2026-10-19: *a send scan reads only what is due*,
through an ordered index on when each entry is due, written and removed
with the entry, as problem 40's index on queue and place is.

Built 2026-10-21. The schema definition (`persist::storage::schema`)
indexes `held` on `(queue, failed, due_at, sequence)`, `held_due`, at
version 1, and `held.due_at` holds a value in every row: a retry's due
time, or the epoch for a Journey due since it was held. What is due now is
one range of it; what waits for a retry and what failed are parts of their
own. Xmip Storage reads a part (`XmipStorage::read_due`, `DuePart`,
`DueQueue`, wire operation 28) and says beside it how many keep a retry's
due time and when the earliest not yet due is, which a table of its own
keeps with where each part's first is (`held_due_places`), so nothing
waiting is read to count it. A Journey marked failed waits for no retry:
its due time goes with the mark. The send step reads only what is due on a
Port that is not Sequential, a page at a time, in the order it fell due
(`send_step/reading.rs`); a Sequential Port's scan reads beside it what
waits for a retry and, where a failure blocks, what failed, since each
holds a sequence behind it, and keeps the queue's order; it reads what is
due first and again last, so a Journey that moves between the parts while
they are read — a send's verdict, an operator's Resume, the clock — is read
in one of them and its sequence never goes on without it (corrected
2026-10-21, `tests/ledger/message_act.rs`). On a database
server `held_due` is an index of its own, in the scripts under
`deploy/database/<server>/`.

Measured, in memory, a debug build, the fastest of five rounds
(`storage::due`'s tests): of 11,003 held — 10,000 waiting an hour, 1,000
failed, three due — a read of what is due reads four keys and two ranges,
finding four index entries, in 91 µs; a read of the whole queue, as a scan
read it, 11,176 keys.

**`RocksDB`'s marks, measured.** Problem 40 left them unmeasured: on
`RocksDB` an entry taken out of an index is a mark the engine steps over
until a compaction drops it, and a queue being sent takes out each entry it
sends, ahead of what it still holds. Measured 2026-10-21 (a release build:
100,000 marks before three entries, 8.5 ms a read in the memory table and
8.3 ms once flushed; `xmip-core-persist-rocksdb`'s test, a debug build:
199,997 marks, 15-20 ms through them, 5-8 µs from the first kept), about
85 ns a mark, which costs. Fixed two ways: a read of what is due starts
where each part's first is, which the one writer keeps — once a batch is
decided, each queue it wrote a held Journey of finds its first again by
one range of the index from where it was, stepping over each mark once
(`storage::due::settle`) — and `RocksDB`'s ranges are bounded at both
ends, so none steps past its end over what was taken out beyond it.

What it leaves: the place index (`held_place`, `dead_message_place`,
`failed_message_place`) still keeps its first only as a place no entry is
held before, moved when the queue empties, as problem 40 decided, so a page
of it from the first steps over the marks of what was taken out ahead of
the oldest entry; the pickup and the window on failed Journeys read it so.
Marks between two entries still held — a Journey slow to send while those
after it are sent — are stepped over until `RocksDB` compacts them. And
the index's keys show, in the clear, whether an entry failed and when its
retry is due, beyond what `held_place` showed.

## 35. Loopback proves where a caller is, not who — **Resolved**

*Resolved 2026-10-21 by the owner's decision of 2026-10-19, built the
same day (ADR-0009 and ADR-0014, amendments 2026-10-21).*

Raised by the outside review of 2026-10-08 as a decision to reconsider:
ADR-0009's exception (the owner's *Go with A* of 2026-10-03) made every
certificate-free caller over this machine's loopback the operating system
user the host runs as (`GatedOperator.Proven`). With a role stated for the
run, or a System Tests host's tester directory, another local user acted as
that account, and a reverse proxy forwarding to loopback extended the same
trust to remote callers; the audit named the host's account. Decided by
the owner, 2026-10-19: *local callers are proven by the operating system*,
through a named pipe or a Unix socket's peer account, and *tcp loopback is
no longer trusted by itself*.

Built 2026-10-21. **The loopback trust is deleted**: `GatedOperator.Proven`
takes a client certificate's subject alone, and a browser or a remote
surface over loopback presents one like any other caller, or is no one.
**Every local surface reaches a node at its local endpoint** — xmip, the
PowerShell module and both GUIs, through the runtime's one connecting end;
the VS Code extension's language server reaches no node. **On Windows**
every surface opens the node's pipe lent for identification alone
(`net::pipe::connect`), and the node reads the caller's account
from its token; the pipe's security descriptor admits the node's account,
`SYSTEM`, the machine's administrators and whom `[operate] admit` names,
the admitted only to read and write it (`plane::local::windows::openers`).
**On Unix** the kernel names the peer (`SO_PEERCRED`, `getpeereid`) and the
node admits its own account, the superuser and whom `admit` names
(`plane::local::unix::Admitted`), in a folder only the node's account or
the superuser may write (`unix::guarded`). The account is what
authorization judges, by the role `[operate] observers`, `operators` or
`developers` lists it with (ADR-0009, amendment 2026-11-07).

Measured, Windows, a debug build: a surface's connection from nothing to
its first answer, the caller proven, about 0.28 to 0.45 ms the fastest of
five and 0.30 to 0.49 ms the median (`tests/plane/local.rs`), after four
costs were taken out on the way: a name Windows took 0.35 ms to give,
now kept by the identifier the token proved; a deadline thread per
surface, now one for the process (`plane::deadline`); a thread started
and ended per connection, now kept for the next (`plane::workers`); and
HTTP/2 compiled unoptimized in the runtime's tests, now asked where `net`
compiled it (`net::http2::BoxedClient`, `BoxedServer`; ADR-0014,
amendment 2026-10-21). On Linux, the AlmaLinux 10 guest under WSL, 0.70
to 0.82 ms the fastest of five and 0.78 to 0.97 ms the median.

Decided by the owner, 2026-10-21, and built the same day: *a Unix socket
0660 with a group, not 0666* — where `admit` names anyone the socket
belongs to `[operate] group`, the node's own group where it is left out,
and is `0660`, the node's peer check staying the second gate
(`plane::local::unix`; proved in the AlmaLinux 10 guest); an account's name
is kept until the node restarts; and *the [System Tests] tester in the web GUI
acts with an operator certificate* — the roll's host serves https on
127.0.0.1 under the roll's authority, in Xmip's own TLS, the tester
presents a certificate from `New-XmipCertificate -Operator`, and the tester
directory knows that certificate's subject (ADR-0009 and ADR-0014,
amendments 2026-10-21). Still drafted: the key `[operate] admit` and its
reach; a surface stating no wait of its own, which lists the node
declarations to learn the node's (`deadline::declared`, 0.4 to 0.6 ms of
processor time on this machine's temporary folder).

## 49. A file kept whole on Windows is refused while another process holds it — **Resolved**

*Resolved 2026-10-23, the day it was found, in the same change.*

Found landing the Parties' far end (ADR-0028, amendment 2026-10-22): the
runtime's
`ffi::certificate::tests::a_request_is_written_for_a_person_and_a_distinguished_name_is_refused`
failed twice in a row under `xgit`, *Access is denied (os error 5)*, at its
second keep of `operator.pem` over the one it had just written, and passed
eight times run alone; `%TEMP%\xmip-ffi-request-43908` held another run's
`.operator.pem.<hex>.new`, left by the same failure. `secret::private_file`
keeps every key, certificate and chain by writing it beside its place and
renaming it over (`replace`, `replace_readable`), and on Windows another
process — a virus scanner reading a file just written — can hold either
file for a moment. A defect on every end user's machine, not only in tests.

The fix: a holder of the target with delete sharing, as a scanner reads,
is no obstacle — where the plain rename is refused, the standard library
renames again with POSIX semantics (`SetFileInformationByHandle`,
`FileRenameInfoEx`, `FILE_RENAME_FLAG_POSIX_SEMANTICS |
FILE_RENAME_FLAG_REPLACE_IF_EXISTS`), so it is not written a second time
here. A holder of the file just written, which no rename gets past, is
waited out: the switch and the removal of what it leaves are tried again a
millisecond apart while Windows says the file is held (`ERROR_ACCESS_DENIED`,
`ERROR_SHARING_VIOLATION`), five times at most, and a switch that fails
still removes the written file (`private_file::held_out`). Unix renames
over a reader and is unchanged. Held by
`a_file_another_process_holds_as_a_scanner_does_is_replaced_whole`,
`a_written_file_held_a_moment_is_waited_out_and_left_nowhere` (which fails
with one try) and `a_switch_that_fails_leaves_nothing_beside_its_target`.

## 69. One caller that stops mid-exchange holds a Receive Location's turn — **Resolved**

*Resolved 2026-11-14 by the owner's decision of the same day, built the
same day (ADR-0018, amendment 2026-11-14).*

Found carrying the review's fix of 2026-11-10 (ADR-0018, amendment
2026-11-13). A Receive Location takes its callers' turns one after another
on one thread (`transport::serving`), and a read in a turn waited as long
as the Location's `timeout`, or for good where it sets none. A caller that
sent half a request head and stopped held the turn, and every other caller
waited behind it; one that sent a byte inside each read's timeout held it
as long as it liked. Decided by the owner, 2026-11-14: a deadline for the
whole turn, its default in `[tuning]`, set per cluster and per node in the
Cluster TOML.

Built the same day. **Every connection a Receive Location serves is read
through `transport::deadline::Within`**: `Serving` hands each one it
accepts to its technology as one, and gives it a deadline before each
turn, the turn's span from then. A read of the turn waits at most what is
left of it where that ends before the Location's own wait would, and a read
past the deadline answers `TimedOut` without reading: the caller is turned
away and audited as any breach is, and the others are served. The
Location's `timeout` still bounds each read; between turns the socket waits
as it says. Every technology that serves through `Serving` reads through
it — HTTP, and AS2, AS4, MSMQ, Peppol, SNS's subscription and Event Grid's
webhook riding on it, MLLP, SMTP, syslog over TCP, WebSocket, Modbus, DNP3,
IEC 60870-5-104 and SECS/GEM — and each hands its `Serving` the node's span
(`Configured::turning_within`). **DICOM, COTP and DNS over TCP moved onto
`Serving`** the same day, decided so that one serving rule bounds every
listening caller: until then each accepted one connection per receive and
read it on the Location's own thread. A DICOM association's opening is its
one turn, its data set read off it outside the turn; a COTP connection is
kept between its messages, its CR one turn and each message one more; a
DNS client's TCP connection is kept between its updates, each one turn,
taking no next message until it is answered. **The span is `[tuning] receive_turn`**,
`transport::serving::TURN` by default: a minute, enough for `net::MAX_BODY`
at ten megabits a second, the assistant's drafting; the span is the
owner's to set.

Held by `transport::serving`'s
`a_caller_that_stops_partway_is_cut_at_its_turn_and_the_next_is_served`
(a hundred bytes twenty milliseconds apart, cut at a turn of 200 ms, the
next caller served) and `a_caller_sending_steadily_within_its_turn_is_served`,
`transport::deadline`'s tests (a read past the turn is cut and reads
nothing; the Location's wait put back between turns, and left alone where
it ends a read first), `http::inbound`'s
`a_head_sent_in_part_is_cut_at_its_turn_and_the_next_caller_served`,
DICOM's, COTP's and DNS's tests of a caller that stops partway (half a
request, a CR or an update sent, cut at a turn of 200 ms and the next
caller served), and
the runtime's `tuning` tests (`receive_turn` read from the Cluster TOML, the
node's own winning, defaulted, refused out of bounds). Measured in
transport's timing program (`tests/measured/serving.rs`): a thousand
exchanges whose every read the turn shortens, one `setsockopt` each, within
a second, as a thousand whose reads it leaves alone are.

Not carried, and still true: a deadline bounds one caller's hold, and many
slow callers still take their turns one after another. Reading a turn only
once its exchange is whole in this side's buffers, as `Open::waiting`
already does for a pipelined one, would hold nobody. And raw TCP and a
Unix domain socket stay outside `Serving`, decided the same day: each
hands its connection to the runtime as the body it reads on a carry
thread, so a slow sender holds that carry, not the Location.

## 70. Two nodes on one machine under different accounts take each other's endpoint folder — **Resolved**

*Resolved 2026-11-15 by the owner's decision of the same day, built the
same day (ADR-0014, amendment 2026-11-15).*

Found by the survey of the local endpoint's folder, 2026-11-14. The systemd
unit `xmip-service --install` wrote (`registration.rs`) made the folder of
the local endpoints with `RuntimeDirectory=xmip`. systemd hands that folder
to the unit's account (`User=`, which `XMIP_ACCOUNT` names), and where it
already belongs to another account, it hands over the folder and
everything in it, recursively (systemd.exec, `RuntimeDirectory=`). So when
two nodes on one machine ran under different accounts, each one's start
took `/run/xmip` and the other node's socket in it, and the other node's
next start refused the folder. On macOS each node's `xmip-<node>.run`
daemon handed `/var/run/xmip` to its own account at boot in the same way.
Not seen: every node so far ran as root. The choice was one account per
machine or a folder per node.

Decided by the owner, 2026-11-15: a folder per node. `/run/xmip` stays the
root-owned parent, each node gets its own folder beneath it, owned by its
account, and its socket moves into it, the folder named as the endpoint
is: `/run/xmip/xmip-<node>/xmip-<node>.sock`. The unit says
`RuntimeDirectory=xmip/<name>`, the endpoint the node's configuration names
at install, which systemd makes the unit's account's, `/run/xmip` above it
the service manager's, so the recursive hand-over reaches the node's own
folder alone; on macOS the daemon makes and hands over
`/var/run/xmip/<name>` alone. Every node binds, every surface connects and
the registration names the folder by the one rule (`plane::local::place`,
`own_folder`), and the node holds both
levels as it binds: its folder its account's, the one above its account's
or the superuser's, neither written by anyone else
(`plane::local::folders::guarded`). Held by `registration`'s
`two_nodes_under_two_accounts_are_given_two_folders` and
`plane::local`'s `two_nodes_are_placed_in_two_folders`. Not proved: two
nodes installed under two accounts in the AlmaLinux 10 guest, which needs
root there.

## 71. A node says it started before its listening Receive Locations listen — **Resolved**

*Resolved 2026-11-16 by the owner's decision of the same day, "Bind at
open", built the same day (ADR-0018, amendment 2026-11-16).*

Found by the timing program on 2026-11-14. A Receive Location whose
receive waits on a listener bound it on its first receive, on the
Location's own thread, after the node had started and been activated —
HTTP through `inbound.next(|| self.bind())` — so a caller that connected
the moment `started()` returned could be refused. Windows had asked a
refused connect again for about two seconds by itself, which hid it, until
`net::connect` answered a refusal at once (ADR-0044, amendment
2026-11-14); the timing program's eight senders were then refused in three
runs of four, and every test that sent to a node it had just started asked
again through `fixture::until_listening`. The choice was binding as the
transport is opened, a taken port refusing the start at phase 9, or
binding as before and saying the Location does not listen until its first
receive.

Decided by the owner, 2026-11-16: bind at open. Each listening Receive
Location binds its listener as phase 9 opens its transport, through the
transport's one seam, `Configured::listening`, which the runtime calls for
Receive Locations alone (`linked::built_on`); a receive takes what it bound
and binds nothing. Thirty technologies listen, and all thirty bound on
their first receive. A port that is taken refuses the start at phase 9,
naming the Location, the address and the port. `fixture::until_listening`
is deleted, and every test that sends to a node it just started connects
once. Held by the runtime's `tests/running/listening.rs` over TCP and HTTP,
on Windows and in the AlmaLinux 10 guest.

## 57. Cloud technologies named without their vendor — **Resolved**

*Resolved 2026-11-17 by the owner's go-ahead of the same day, "Go ahead",
on his decision of 2026-10-27, built the same day (ADR-0011, amendment
2026-11-17).*

Decided by the owner, 2026-10-27, resolving problem 8: option A, always
name the vendor. `s3` and `gcs` named none. Renamed, with every use and no
alias: the repository `xmip-core-transport-s3` to
`xmip-core-transport-aws-s3`, `xmip-core-archive-s3` to
`xmip-core-archive-aws-s3` and `xmip-core-archive-gcs` to
`xmip-core-archive-google-cloud-storage`, named as the transport it rides
on already was, each remounted under its new name in its capability and
its crate's package its repository's name; the reserved `retain.s3` and
`retain.gcs` to `retain.aws-s3` and `retain.google-cloud-storage` in
`architecture.toml`; and what an operator writes: the transport's name and
its scheme, `aws-s3://`, the archives' receipts, `aws-s3://` and
`google-cloud-storage://`, and the System Tests' filing cabinet, `aws-s3`.
Every crate, site, document and test naming the old words was changed with
them. *S3* stays where it names Amazon's service or its interface, and
Signature Version 4's `s3` service scope is unchanged.
On 2026-11-19 the three transport schemes that still named no vendor became their technologies' names, `aws-kinesis://`, `google-cloud-storage://` and `google-pub-sub://`, and Pub/Sub's header namespace `google-pub-sub`, each with every use and no alias (ADR-0011, amendment 2026-11-19).

## 4. `assign`, `promote`, `demote` sit in Capabilities with zero implementations — **Resolved**

Resolved by the owner, 2026-10-27: they are capabilities with units
(ADR-0066, amendments 2026-10-22 and 2026-10-27). Promote runs on receive
only and Demote on send only; Prepare runs at receive, process and send;
and assign is called by a
Work Process. Each is a capability a Module's compiled units declare, called
from the configuration's step entries.

## 5. `transport` carries 44 of the 246 implementations — **Resolved**

Resolved by the owner, 2026-10-27: *each transport should be in its each
repo, in its own loadable module. There might be shared code, so stick that
in a shared repo module. If the shared code is stable.* One repository and
one loadable module per transport; code they share goes to a shared
module of its own once it is stable (ADR-0010, amendment 2026-10-27).

## 7. The Operations tier is five near-identical modules — **Resolved**

Resolved by the owner, 2026-10-27: *Why not use the ABI, there shall not be
any duplication of code unless it is modulewise.* A store capability with
its own module ABI section; each store technology is one loadable module;
audit, report, observe, retain and archive stay five modules with their own
policy and tables. Building the section is open problem 56.

## 8. Cloud vendor prefixes are inconsistent — **Resolved**

Resolved by the owner, 2026-10-27: option A, always name the vendor. The
renaming was problem 57, resolved 2026-11-17 (ADR-0011, amendment
2026-11-17).

## 9. `resilience` and `exclusiveness` are alone in the Platform tier — **Resolved**

Resolved by the owner, 2026-10-27: *I thought we left exclusiveness behind
us* — ADR-0024 replaced it with the claim through Xmip Storage, and the
Correlations are how Xmip does exclusiveness (ADR-0024 and ADR-0066,
amendments 2026-10-27) — and *There might be someone else who wants to do
better on 'resilience' and 'exclusiveness'.* Both become pluggable
capabilities, each with an ABI section and Xmip's own the built-in default;
building them is open problem 58.

## 10. Three modules declared with no repository — **Resolved**

Stale, the owner, 2026-10-27: `xmip-core-abi` and `xmip-core-transport` have
their repositories, and `logic` was resolved under problem 6.

## 79. Signing a person's certificate reads `[provision.operator]` around the trust — **Resolved**

*Resolved 2026-11-19 by the owner's decision of the same day, option A,
"Go with that", built the same day (ADR-0009 and ADR-0031, amendments
2026-11-19).*

Found 2026-11-19. `runtime::operator_certificate::sign` read `node.xmip`
raw, not through the signed-slice check (ADR-0031), so a hand edit changed
the certificate's lifetime (any duration) and which kept authority signed
(any folder, an absolute path included); the names were not affected. The
System Tests' and the deployment environment's `operator.xmip` (ADR-0009,
amendment 2026-10-21) were unsigned. The options were (A)
`[provision.operator]` becomes part of the node's signed slice, or (B)
signing reads no node configuration and each surface names the authority
folder and the lifetime.

Decided by the owner: A, on the reasons that every setting a node acts on
is signed and that the limit stays with the node rather than with each
surface that asks for a certificate. `sign` reads through `start::read`, so
a hand-edited or unsigned slice is refused or the active slice signs;
`signed::sliced_signed` is the one slice-and-sign; the System Tests declare
`[nodes.OP1.provision.operator]` in the cluster file and write
`operator.xmip` as that node's signed slice, finding the node by its table,
never by its name.

## 74. A process a script starts holds the Script runtime's standard error open past the runtime — **Resolved**

*Resolved 2026-11-20 (ADR-0066, amendment 2026-11-20).*

Found 2026-11-19 with the drain of Script's standard error (ADR-0066,
amendment 2026-11-19). A process the script starts inherited the runtime's
standard error. Killing and reaping the runtime left that process running
and the pipe open, so the drain waited until it ended, and so did the
step's last words and its drop.

Script's runtime now runs as the root of a process tree of its own
(`script::process_tree` in `xmip-core-transform`). On Windows it is a job
object the runtime is placed in while still suspended, killing what is left
when it closes and allowing no breakaway, terminated as one. On Unix it is
a process group of its own, killed as one before the root is reaped. A test
holds that the drop and its drain return within 5 s while the script's
child sleeps two minutes, and that the child is gone. What stays open: on
Unix a process that leaves the group for a session of its own (`setsid`)
leaves the tree, and holds the standard error if it keeps it.

## 76. An interrupted file or Parquet archive leaves its unlinked file behind — **Resolved**

*Resolved 2026-11-20 (ADR-0040, amendment 2026-11-20).*

A file or Parquet archive whose process died between writing a file and
linking it to its name (ADR-0040, amendment 2026-11-19) left
`<name>.xmip-archiving.<pid>.<n>` beside it, and nothing removed it.

A file being written is now held by its process from its making until it
is closed (`file::held` in `xmip-core-library-file`: `flock` on Unix,
sharing that refuses its removal on Windows), and a process's first write
into a directory starts a sweep of it on a thread of its own, beside the
write, which removes every file there under the mark that no process
holds: the operating system, not the name, says its writer is dead, so a
file a live archive writes is never removed, and no write waits for the
listing. The archive's `measured` program holds the first write into a
directory of 50,000 items to the own share of any other. What stays: a
leftover in a directory no process writes into again, or on a file system
that takes no lock at all, stays under its mark.

## 78. The Parquet archive's receipt carries no checksum — **Resolved**

*Resolved 2026-11-20 (ADR-0040, amendment 2026-11-20).*

Its receipt was a bare path, unlike the file archive's `file://` URI and
the SHA-256 its sidecar holds (ADR-0040, amendment 2026-11-19). It is now
the file archive's, `file:///<root>/<data_type>/<identifier>.parquet` and
the SHA-256 of the bytes, through `archive::directory::Directory`, moved
there from the file archive; its restore refuses bytes whose checksum is
not the receipt's through `archive::checksum::verify`, which
`named::restore` and the SQL script archive's restore call too.

## 80. An audit record written after a test's folder is dropped makes the folder again — **Resolved**

*Resolved 2026-11-20 (ADR-0065, amendment 2026-11-20).*

Found 2026-11-19 with the one temporary folder a Rust test makes
(`file::temporary::Folder` in `xmip-core-library-file`, under
`test-support`; ADR-0021, amendment 2026-11-19), which is removed when the
test drops it. A record an audit writer appended after that, a cluster
subscription's close record, created the folder and the audit file again,
so the folder outlived its test.

It was the tests' order, not a stop that returns early: no subscription,
listener or sync plane returns before its records are handed over, and a
program's stop settles the keeper. A test whose audit takes records
through the keeper makes its folder with `xmip-core-audit-file`'s
`temporary::Folder`, which wraps the library's and is removed once the
keeper has kept them; a node process a test kills has the cluster's folder
as its temporary directory. The one stop that hands over late is open
problem 81.

## 81. A Listener dropped inside its own callback hands over its close record late — **Resolved**

*Resolved 2026-11-20 (ADR-0065, amendment 2026-11-20, a listener closed in
its own callback).*

Found 2026-11-20 with open problem 80. Every stop handed its records over
before it returned, except one: a `Listener` dropped inside its own
callback is not joined, by design, so its close record was handed over
only when the callback returned, and a program recording its stop at that
moment had the close record land after the stop record.

`Slot::unsubscribe` in `xmip-core-cluster` is now the one place a
subscription is closed and its close record handed to audit's keeper, once,
by whichever drop comes first; a `Listener` dropped inside its own callback
calls it on that thread, so the close record is kept before the drop
returns, a program's stop is kept after it and an exit loses nothing. The
thread calls back nothing more and ends once the callback returns, so no
binding is called through a callback it has released.

## 73. A start whose first write lands after its successor's registration takes the node from it — **Resolved**

*Resolved 2026-11-20 (ADR-0056, amendment 2026-11-20).*

Since 2026-11-19 a process's first `write_member` registers it and every
later write updates its own row alone (ADR-0056, amendment 2026-11-19), so
an earlier start's stop no longer takes its node from its successor. But a
start whose first write reached Xmip Storage only after its successor's
registration (its earlier tries unanswered, or their answers lost) still
registered then: its row became the node's latest, and once it stopped the
members said the node stopped while its successor ran.

Each start of a node is now numbered by the node, above the number it kept
last in `<stem>.start.toml` and never below its clock
(`xcore::clock::serial`, the one rule the slice serial and the revocation
list's number also follow), kept before its first write. Xmip Storage
registers a start only above its node's latest, so a start whose first
write lands after its successor's registration is refused as superseded,
says so at `<node>/membership`, keeps serving and leaves its successor the
member.

Still open: two machines running one node at once with data directories of
their own are ordered by their clocks, and a registration lost with a
killed primary's writes (open problem 45) is a member again only at its
next write.

## 88. The System Tests do not start on Linux: a hidden window is asked for everywhere — **Resolved**

*Resolved 2026-11-21:* `Start-XmipHiddenProcess` is the one way the tooling
starts a process in the background, a hidden window on Windows alone; the
roll, a test's nodes, the web host, the detached shells and the tests that
start a process of their own call it, and nothing else asks for a window.

Found 2026-11-21, the first served System Tests run on the Linux build
machine: `Start-XmipTest -Suite Xmip.ReferenceEnvironment` built for eight minutes and
then FAILED, *The parameter '-WindowStyle' is not supported for the cmdlet
'Start-Process' on this edition of PowerShell.* Where a process is started
detached, one rule says a hidden window is asked for on Windows alone, and
it is written four times: `Start-XmipDetachedShell` asks only on Windows,
while `Start-XmipSystemTestRollProcess` (the roll), `Start-XmipTestNode` and
`Start-XmipOperationWeb` ask on every system. One way to start a detached
process, used by all four, is the fix; until it is made, no System Tests run,
served or simulated, starts off Windows.

## 94. A standby Storage node does not stop when its service manager asks — **Resolved**

*Resolved 2026-11-22:* a Storage node stopped ends at once — a standby's
stop shuts the socket it follows on (on Windows its read looks at the stop
each 50 ms, open problem 100) and its whole copy's wipe looks at the stop
between pages, each on from the last key removed where each page scanned
again from the first, walking every RocksDB tombstone; a primary's stop
wakes its shipping and cuts a whole copy it hands on short, its standby
copying still; measured on Linux at 36 µs following, 38 µs mid-copy and
370 µs for a primary handing on a copy. Still open: a standby killed while
copied whole is copied whole again; a primary writing to a standby that
does not read waits up to the 30 s write bound.

Found 2026-11-22 on the Hyper-V environment: `systemctl stop` of DS2, a
standby of DS1 copying from it whole, waited systemd's 90 s for the node to
end after SIGTERM, then killed it and the Storage process it had started,
the unit ending `failed` with result `timeout`.
Stopped as the primary a few minutes earlier, the same node stopped at
once. The unit says it "drains it when the service manager stops it";
whether a standby's copy or its following holds the drain, and how long
the drain may take by the millisecond rule, is not looked into. A node
killed while copying is copied whole again once it starts.

## 95. A node shows a stopped standby Storage node as ready — **Resolved**

*Resolved 2026-11-22 (the owner's option a; ADR-0056, amendment
2026-11-22):* every node shows each standby from its primary's list of who
follows it, told through the waits it already asks (`Watched::Standbys`)
and matched by the place each standby says asking to follow, so a standby
stopped is said not following as soon as the primary knows — within a beat
or two of a stop, or up to the 30 s write bound for one gone without a
word.

Found 2026-11-22 stopping DS2 on the Hyper-V environment while it was a
standby: for the whole minute it was down, WP1's `<node>/storage` said
"DS2:7443 a standby Storage node, epoch 6, ready". What a node shows of
each Storage node is what it last came to with it (`client::Reached`), and
a node asks a standby nothing once it knows it is one, so a standby that
stopped stays as it was last seen. An operator reads the wrong standing at
the one moment it matters, the cluster one standby short. How often a
node asks a standby what it is, or whether the primary's own count of its
standbys (`followers`) is what every node should show, is open.

## 96. A Location's first receive deletes another live Location's claims on its node — **Resolved**

*Resolved 2026-11-22 (the owner: "Do them all", option a; ADR-0024,
amendment 2026-11-22):* a claim names its node and that start of it, the
process its membership row is keyed by, handed to every Location of the
start through `Configured::on_node` (`transport::NodeStart`), and a
Location's recovery lets go only of what an earlier start of its node left
(`claim::Claimant::is_earlier_start`), so two Locations of one node over one
prefix or directory, or one built again while its node runs, leave what the
other holds.

Found 2026-11-22 by a review of the estate (its finding 3), confirmed in
the source: an object store's claim names its node alone
(`claim::Claimant::of`), and each transport instance deletes every claim
in its node's name by its first receive (`listed::Claims::recover`;
ADR-0024, amendment 2026-11-20), S3, Azure Blob and Google Cloud Storage
alike. Two Receive Locations of one node over the same or overlapping
prefix, or one Location built again while its node runs, delete claims a
live receive holds, and the object is taken again beside it. The
conditional delete keeps a changed claim; it does not tell a claim of an
earlier start of the node from a live one. Needed: the start of the node
in the claim, or one recovery per node and store. Untested: one
Location's arrival held unacknowledged while another of the same node
starts over the prefix.

## 97. The shared HTTP reader accepts framing two parsers can read apart — **Resolved**

*Resolved 2026-11-22:* the shared reader refuses what two readers can frame
apart before a body is read, a server answering it 400, the writer the only
author of Content-Length and Transfer-Encoding. A chunk's size line is open
problem 99.

Found 2026-11-22 by a review of the estate (its finding 4), confirmed in
the source: `net::head::header` takes the first field of a name, so two
`Content-Length` fields that disagree are not refused; `http::body::read`
takes `Transfer-Encoding: chunked` beside a `Content-Length`; and a field
name is trimmed, so whitespace before its colon passes, where RFC 9112
section 5.1 has a server refuse it with 400 and section 6.3 treats lengths
that disagree as an error. Behind an intermediary that frames a request
otherwise, a connection kept open can carry a request smuggled into the
next. The writer copies framing fields it was given and adds its own. Not
exploited; whether a deployment has such an intermediary decides the
risk. Needed: framing checked once, before a body is read, and the writer
the only author of framing fields.

## 98. An HTTP client takes an interim answer for the final one — **Resolved**

*Resolved 2026-11-22:* an HTTP client reads past interim answers to the
final one, a 101 final, through the one reader a kept connection holds for
its life.

Found 2026-11-22 by a review of the estate (its finding 6), confirmed in
the source: `net::http::read_response` reads one head and returns it, so a
100 Continue or a 103 Early Hints is taken for the exchange's answer, and
the final answer stays unread on the connection. `exchange_kept` reads
each answer through a `BufReader` of its own, dropped with whatever it
read past that answer, so on a kept connection an interim and a final
answer that arrive together lose the final one, and the next exchange
reads what belongs to this one. Needed: interim answers read past until
the final one, 101 apart, and one reader for the connection's life;
tested with the two answers sent together and apart, another exchange
after them on the connection.

## 174. EDIFACT and X12 convert to nothing — **Resolved**

*Resolved 2026-11-24, ADR-0047, amendment 2026-11-24:* no conversion is
needed to work on a format. A Stream is realized beside itself by its
shape, as far as Promote, Work or Demote needs, and the EDIFACT, X12 and
TRADACOMS shapes realize an interchange as segments named by their tag,
which the `edi` path reads; Convert gains no EDIFACT or X12 form.

Found 2026-11-24: Convert does XML to JSON, JSON to XML, CSV to JSON and
JSON to CSV, and no unit turns an EDIFACT or X12 interchange into JSON or
XML or back.

## 176. `Build-XmipService -Remote Android -Package apk` publishes a framework the app no longer targets — **Resolved**

*Resolved 2026-11-24:* `Xmip.Operations.csproj` names `net11.0-android`
again, beside Windows on Windows and iOS on macOS (the owner, 2026-11-24:
*of course Android is a Phone App*), and `Build-XmipService -Remote Android
-Package apk` makes the APK; its texts say a landing builds the phone host
for Android from the libraries `-Remote Android` last made.

Found 2026-11-24 bringing the installed surfaces current: the runtime's
Android build passes, then `dotnet publish` of Xmip.Operations fails
NETSDK1005, its assets having no target for `net11.0-android`, because
`Xmip.Operations.csproj` has named only the Windows framework since
2026-11-02 while `New-XmipApk.ps1` still publishes `--framework
net11.0-android`. The newest phone app built is from 2026-10-19. The gui
README and `Build-XmipService`'s help still say a landing builds Android.
Needed: the owner's word on whether Android is a build target now; then
either the framework back in the project, or the APK route and its texts
saying Android is not built.

## 178. A landing packages the phone app with the last Android libraries built by hand — **Resolved**

*Resolved 2026-11-24:* a landing that verifies the gui module builds the
runtime's Android libraries first, through `Build-XmipRemoteRuntime` as
`Build-XmipService -Remote Android` does, and where the Android NDK is
absent it skips that module, in one line (`Get-XmipLandingSkipReason`).

Found 2026-11-24 putting Android back into the phone app: a landing of the
gui module builds Xmip.Operations for Android, since its build names no
framework, but builds no Android library of the runtime first; it packages
what `Build-XmipService -Remote Android` last made, so an APK can carry a
runtime older than the commit, and the build stops where none was ever
made. Before 2026-11-02 the landing built them first and skipped the phone
host without the NDK (`Test-XmipChangeTree`, taken out by 875c161; the
landing's library builds are `Build-XmipLandingLibrary.ps1` now). On a
Linux test computer the project names Android alone, so the gui module's
internal tests there need the Android workload, a JDK and the libraries.
Needed: the landing builds the Android libraries before the gui module
where the NDK is, and says it skipped them where it is not.

## 179. Eight texts say the estate's CI builds iOS on macOS — **Resolved**

*Resolved 2026-11-24:* each says iOS is built by hand on macOS alone,
`Build-XmipService -Remote iOS` there, and so does a ninth, the comment on
the iOS `MainApplication.cs` in the gui module; no CI job came back.

Found 2026-11-24 the same day: the CI job `phone-ios` was deleted on
2026-11-02, while `Build-XmipService.ps1`, `Build-XmipRemoteRuntime.ps1`
(its help and `Assert-XmipMacOS`'s message), the README, ADR-0014, the
gui README, `test/RemoteRuntime.Test.ps1` and
`Xmip.Operate.Native.props` still say the CI builds the runtime and
Xmip.Operations for iOS on macOS. Needed: each says iOS is built by hand
on macOS alone, or the job back.

## 115. A warning from a Windows machine over PowerShell Remoting breaks the environment resource's answer — **Resolved**

*Resolved 2026-11-24:* every command the Xmip.Environment resource runs on
a Windows machine goes through `Invoke-EnvironmentCommand`, which runs it
there with its warnings, verbose, debug and host streams made output and
writes them back here as its own, so they reach standard error and the
answer stays the JSON alone; a domain join and the Started step run as DSC
runs them against a Windows PowerShell session of the test's computer
prove it (`test/MsdscEnvironment.Test.ps1`).

Found 2026-11-23, the owner's run of the node plan on Hyper-V: a warning
raised on a Windows machine over PowerShell Remoting, PowerShell Direct
too, goes to the console's standard output, which no redirect or
`-WarningAction` catches, so the Xmip.Environment resource answered no JSON
and dsc stopped the run with *JSON: expected value at line 1 column 1*.
`Add-Computer`'s "takes effect after you restart" stopped it at the first
member's domain join although the join had worked, and `Start-Service`'s
"Waiting for service" would stop the Started step the same way. A fix,
every remote call of the resource made through one helper that keeps its
warnings out of the answer, was written and tested on that environment
(three members joined through it) and is not landed: the owner ended the
Hyper-V run the same day before it landed.

## 175. A finished System Tests roll leaves `Get-XmipTestStatus` — **Resolved**

*Resolved 2026-11-24:* a roll whose process is gone is listed from the run
record it left, State ended, Worst its last snapshot's worst result in
words, or Fault that it ended before it published one, a snapshot older
than the roll being an earlier roll's; the record stays until its cluster
is started again, where any start cleared every ended roll's.
`Get-XmipTestResult` given a directory reads the snapshot of the roll
started last there, and refuses between clusters only where no record
names one; `Stop-XmipTest` refuses an ended roll, whose pid may since be
another process's (`test/XmipTest.Test.ps1`).

Found 2026-11-24 running the System Tests: `Get-XmipTestStatus` lists a
roll only while its process lives, so a roll that ended FINE shows
nothing, where a Xmip.Core or Xmip.Internal run stays listed with OK or
FAILED and its tally. The roll's record is still there,
and the verdict only in its log and its snapshot through
`Get-XmipTestResult -Path`, which refuses without `-Path` while an older
cluster's snapshot shares the folder. Needed: a finished roll listed from
its record, as an estate run is, its state and its worst result in words.

## 181. Slicing without `--authority` writes a private key beside the cluster file — **Resolved**

*Resolved 2026-11-25:* a slice that names no folder for its cluster's
authority signs with the one kept in `authority/<cluster>` of the
account's own Xmip folder on the machine slicing, `%LOCALAPPDATA%\Xmip` on
Windows and `~/.local/state/xmip` elsewhere, made there where none is,
and never beside the cluster's file; a cluster with no name is refused
there. `xmip-service --slice` and `xmip_cluster_signed_slice_v1` reach it
through `runtime::signed::sliced_signed`, which answers the folder that
signed; the entry point and `RuntimeDesign.TrySignedSlice` no longer take
the cluster's path, and `SliceDelivery` takes the folder, which its tests
name so none writes to the account's (ADR-0031, amendment 2026-11-25; the
owner, 2026-11-25: *Yes*). Proven by `runtime::signed`'s tests and
`SliceDeliveryTest`, which finds nothing beside the cluster's file.

Found 2026-11-24 checking that a fresh `xmip-service` slices the System
Tests' cluster file: `--slice` with no `--authority` made a self-signed
authority, its private key among it, in an `authority` folder beside
`test/core/system-test/configuration/Common Recommended Environment.xmip`, where the file's
`[nodes.OP1.provision.operator] authority = "authority"` points. That
folder is tracked and nothing ignores it, so the next landing would have
committed the key; it was moved out by hand before one ran. Needed: a
slice that makes an authority writes it only to a device-local folder,
or refuses without `--authority`, and a test that slicing leaves the
configuration's folder as it found it.

## 118. A Pester test of hidden runs reads this computer's run area — **Resolved**

*Resolved 2026-11-25:* the hidden runs' Pester file is deleted with the hidden
run itself (ADR-0028 and ADR-0052, amendments 2026-11-25; the owner,
2026-11-25: "So remove your test cluster and the checkbox to show it or
not").

Found 2026-11-23 landing the same split: on Windows `HiddenRun.Test.ps1`
counted a record left in `.local-work/demo` by an earlier run, a CL1 row
the test had not made, and failed; on Linux, with no such record, it
passed. A test that reads the computer's own run area passes or fails by
what ran there before.

## 168. The Systems Tests could take their nodes from the environment file — **Resolved**

*Resolved 2026-11-25:* there is no environment file: the cluster file's `[environment]` says where the plan runs, `Deploy-XmipEnvironment -Path -Cluster` records each node's and far end's virtual machine and address in `deployed.toml`, and `Start-XmipTest -VirtualMachine` runs from it, the Systems Tests taking their node list and operator certificate from it and resolving no name (ADR-0015 and ADR-0028, amendments 2026-11-25; the owner, 2026-11-25: "I still don't get why there is a need for two files?").

Found 2026-11-24 the same day: the Systems Tests resolve the nodes the
System Tests' cluster file names and refuse every unmapped one, where the
environment file already says which nodes its machines run.

## 149. The Systems Tests without `-Nodes` are refused for both example environments — **Resolved**

*Resolved 2026-11-25:* superseded: there are no example environments; one virtual machine runs each node of the cluster file, OP1 on the plan's operator machine (ADR-0028, amendment 2026-11-25).

Found 2026-11-24 by the same review: the System Tests' cluster file
declares OP1, which no machine of either example environment maps, and
the roll on machines refuses a node that does not answer.

Built 2026-11-24 (ADR-0028, amendment 2026-11-24): the rig resolves every
node of the run before it asks any, and refuses every one that does not
resolve in one sentence, naming the `-Nodes` that run those that do
(`real::mapped`). OP1 stays without a machine in both example
environments: the owner's node plan gives the operator's machine no node,
and mapping one is his to choose. Held by `real.rs`'s tests.

## 170. Five transports cannot take a node's single send — **Resolved**

*Resolved 2026-11-25:* CoAP, DHCP and mDNS send to their whole address, CoAP's and BACnet/IP's far ends close on a POST or NPDU shorter than a full one, and mDNS, SSDP and DHCP are proven against a browser, a control point and a client that hear their one datagram (ADR-0015, amendment 2026-11-25).

Found 2026-11-24 the same day: CoAP, DHCP and mDNS lose the scheme their
sends need, and their far ends want more than one send: CoAP waits for an
empty closing POST, DHCP expects a request where a node sends a reply,
mDNS and SSDP query the sender back, and BACnet waits for an empty closing
message.

## 191. A Work Process Instance keeps no values across Messages — **Resolved**

*Resolved 2026-11-25:* an Instance keeps values of its own across every Message it takes, in the Ledger with it: a design declares them as BPMN data objects and sets them in a task whose data output targets one, computed in Xmip's expression language (`path::expression::Computed`, `process::Step::Keep`), and a decision reads a declared name from them and any other from the current Message (ADR-0066, amendment 2026-11-25; the owner, 2026-11-25: *A Work Process is like an Orchestration in BizTalk. So it is aware via subscriptions, even when running or not*).

Found 2026-11-25 drafting the deck's order story: each Message a wait takes
replaces the values its decisions read (`process` `flow/turn.rs`,
`current`), so a Work Process cannot count what is ordered against what is
delivered and accepted, as an orchestration's variables do in BizTalk (the
owner, 2026-11-25: *A Work Process is like an Orchestration in BizTalk*).
Needed: an Instance's own values, kept in the Ledger with it.

## 192. No operator surface shows Work Process Instances — **Resolved**

*Resolved 2026-11-25:* every surface lists each Work Process's Instances — running, waiting for a Message of its key until its deadline, failed with its code and why, dismissed or completed, its values and its history of Messages — and the Messages that failed in its queue: the Ledger's Process Instance table searched by Work Process (`Ask::InstancesOf`), each node publishing the newest it knows, `xmip_operate.h` section 29, `xmip instances`, `Get-XmipInstance` and the Instances view of the Web and the Desktop (ADR-0066, amendment 2026-11-25).

Found 2026-11-25 with 191: no view, command or cmdlet reads the Ledger's
Process Instance table, so an operator cannot see an order's Instance,
whether it runs, waits or failed, its deadline, or its parts. Needed: the
Instances in every surface, as BizTalk's console shows running, dehydrated
and suspended instances.

## 193. A failed Work Process Journey cannot be retried or dismissed — **Resolved**

*Resolved 2026-11-25:* a Message that failed at a Work Process takes the operator's Retry and Dismiss, noun `message`, applied by the node that runs the Work Process (`work_step::message_act`): an error no scope caught now keeps its Instance as it stood before that turn, failed, holding its keys, with nothing the turn made published, Retry takes that turn again from there while every other Message of its key waits, and Dismiss ends the Instance (ADR-0066, amendment 2026-11-25).

Found 2026-11-25 with 191: Retry and Dismiss act only through the node that
sends a Send Port (`runtime` `send_step/message_act.rs`), where
runtime-model section 22, *Process outcome*, says such a Journey is kept in
its Work Process's queue for an operator's Retry or Dismiss. Needed: the
acts on a Work Process Journey.

## 194. No test runs a Work Process that loops back to a wait — **Resolved**

*Resolved 2026-11-25:* an order delivered in parts — Correlation on the order, a deadline on the whole, the client's accept, refuse and return — loops back to its wait until every line is delivered and accepted, in the BPMN technology's `tests/order_in_parts.rs` over `design/order-in-parts.bpmn` and through the Ledger in the runtime's `tests/ledger/work_instances.rs` (ADR-0066, amendment 2026-11-25).

Found 2026-11-25 with 191: a flow leading back to an earlier wait passes the
program check and runs under the engine's loop guard, but no test runs one,
as an order shipped in parts needs. Needed: that test.

## 177. The operator web view renders its head statically under interactive pages — **Resolved**

*Resolved 2026-11-25:* `App.razor` renders `<HeadOutlet
@rendermode="InteractiveServer" />` as it renders `<Routes>`, Blazor's own
render mode, so the head is a component of the one circuit over its SignalR
connection and each view's `PageTitle` sets the tab's title as the operator
moves (the owner, 2026-11-25: "The web view is .NET Blazor. Just use it.
SignalR if you need it."). Proven by `WebHeadTest` in `Xmip.Gui.Test`: the
web host started as ASP.NET Core tests one, its own `Program` over an
in-memory server (`Microsoft.AspNetCore.Mvc.Testing` 11.0.0), serves the
Monitor with the circuit's marker before the title in its head and logs no
section warning, both failing before; and bUnit draws the head beside the
host's routes and finds the title following the Monitor, the Topology and
the Configuration.

Found 2026-11-24 starting the operator web view: its host logs, four times
a start, that a section's outlet renders as static server-side rendering
while its content renders interactive, because `App.razor` gives
`<HeadOutlet />` no render mode where `<Routes>` is `InteractiveServer`. A
tab's title then likely stops following in-page navigation. Needed: the
head rendered as the routes are, and a test that the host starts without
the warning.

## 180. A System Tests far end can take over five seconds to say it is ready — **Resolved**

*Resolved 2026-11-25:* measured, the time went to the far end's first audit
record, not to its declaration: to go on with its writer's audit chain, the
file sink read the audit file back from its end and parsed every window, so
a far end whose writer the file had not met for megabytes, or ever, as no
CL1 far end had in `.local-work/audit`, took 1.5 to 3 s in a 7 MB file, and
longer under load, until the roll killed it before the record was on the
disk. The sink now finds the writer's last record by the line that names
it (`audit_record::writer_line`, the record's own, searched with memchr,
already in every program through quick-xml) and parses that one table: a
first record 4 MB back went from 360 ms to 4.4 ms on Windows and from 133
ms to 7.8 ms on Linux (fastest of five), within a millisecond of the disk's
own reading of the file and durable write, held by the file sink's timing
program. A declaration writes its file and makes the directory only where
the write finds none, one call to the file system for two (0.8 ms on
Windows, 0.05 ms on Linux). The far end says where its start went: what
declaring itself took in its start record (`declared_ms`), and the time
from its first line to its start on the disk in its stop record
(`started_ms`). The roll waits for a far end to say it is ready, or anything
else, or end, never for a time, and a refusal says how the far end ended
and its last words. From launch to ready over a 7 MB audit its writer had
not met, a median of 731 ms before and 53 ms after on Windows under 70%
load, and 161 ms and 18 ms on Linux; over an empty audit 27 and 25 ms, and
10 and 10 ms. What is left is the operating system's: a newly built image's
first start spent 0.4 to 4 s before its first line on Windows, paid once
per build, since each far end's image is a hard link to it. Proven by the
chain's window tests and timing program, `declared`'s test, the readiness
tests in `running.rs`, one of them, a far end ready after five seconds,
failing before, and the spawned far end tests: its audit says where its
start went, and one that ends unready is refused naming its last words.

Found 2026-11-24 when the owner started the System Tests while two builds
ran here: the far end EXTTX1 declared itself and said nothing within the
roll's five seconds, so the roll was refused, "never said it is ready,
said nothing; its audit says why", and no audit of the far end says why.
Run again nine minutes later, it rolled FINE. Alone, the same far end says
ready in 63 ms without a process directory and 200 to 420 ms with one, so
declaring itself costs it hundreds of milliseconds (the millisecond rule).
Needed: the far end's audit of where its start went, its declaration
measured and cut to the millisecond, and the roll's refusal naming what
the far end last did.

## 198. CAN, CANopen, ISO-TP, J1939, OBD-II and UDS have no far end — **Resolved**

*Resolved 2026-11-25:* with no root: the service test runs itself again in a user and network namespace of its own (`unshare --user --map-root-user --net`), makes a virtual CAN interface there for each of CAN, CANopen, ISO-TP, J1939, OBD-II and UDS, and a node's one send reaches each one's far end; all six are linked on Linux (ADR-0015, amendment 2026-11-25).

Found 2026-11-25: each needs a kernel CAN interface, and making one needs
root, so none is proven through a node. ISO-TP, UDS and OBD-II share the
identifiers 0x7e0 and 0x7e8, so each needs an interface of its own. Needed:
six virtual CAN interfaces on the Linux test computer, made by the owner,
then the far ends.

## 199. Ethernet, EtherCAT and PROFINET have no kernel link — **Resolved**

*Resolved 2026-11-25:* ethernet's `packet` link is an `AF_PACKET` socket bound through nix 0.31's safe calls, its address the interface's own from `getifaddrs`, with no `unsafe` and no new dependency; rustix 1.1 and socket2 0.6 reach a link-layer address only through `unsafe`. Ethernet, EtherCAT and PROFINET are proven on veth pairs in the same kind of namespace and linked on Linux (ADR-0015, amendment 2026-11-25).

Found 2026-11-25: no technology of the estate opens a raw link-layer socket,
which needs `unsafe` (ADR-0050) or a new dependency, and `CAP_NET_RAW`.
Needed: the owner's choice of binding, then a veth pair as the far end.

## 208. A suite run on another computer loads the runtime it built before — **Resolved**

*Resolved 2026-11-25:* a start on a test computer builds the runtime library from the copy before the suite, after RocksDB's, cargo deciding whether anything changed (`Install-XmipTestComputerLibrary`, `Build-XmipRuntimeLibrary -Fresh`); held by `TestComputer.Test.ps1` and `OperatorModule.Test.ps1`.

Found 2026-11-25 landing ADR-0015's isolation amendment: `Start-XmipTest
-ComputerName` sends the estate's change but builds no runtime there, so
the Linux test computer's Xmip.Core loaded the operate library its morning run had built,
without that day's `xmip_publication_instances_v1`, and 391 tests failed
before testing anything; the operator module's key, counting a target that
had not changed, kept the stale copy, and `Get-XmipTestStatus` and
`Stop-XmipTest` failed the same way, so the run could not be stopped by its
own command. Needed: a run on another computer builds the runtime its parts
load, as a landing does, or refuses in words, naming what is stale.

## 188. The tests and the demo do not run in containers — **Resolved**

*Resolved 2026-11-25:* `Start-XmipTest -Container` (`-C`) runs the roll of the Reference Environment with every node and far end in a Linux container of its own the run makes, WSL containers on Windows and rootless Podman on Linux, and `Stop-XmipTest` takes them away (ADR-0015 and ADR-0028, amendments 2026-11-25); a roll in seventeen WSL containers proved it.

Recorded 2026-11-25 with `Start-XmipTest -Container` (the owner: *We missed a
switch -As Container*, *Aliased as C*), which refuses naming this: WSL
containers or containerd on Windows, Podman on Linux, one container per node
and far end, made from the same cluster file (ADR-0015, amendment
2026-11-24). Needed: that way, built.

## 169. The cloud transports take their key from nothing a Location gives them — **Resolved**

*Resolved 2026-11-25 (ADR-0015, amendment 2026-11-25; the owner: "Go ahead with bigger things"):* each of the ten presents the secret its Location names, a `password` secret read at each request through `transport::secured::presented`, the four AWS technologies beside the Location's `access_key_id` (`aws::access_key`), Event Hubs and Service Bus beside its `key_name` (`azure::key_name`), Blob beside its `account`, a secret named without one refused as the node starts (`transport::secured::without_holder`); all ten are linked into `xmip-service` and carried through a node by the service test `linked.rs`, whose far ends check a value the test draws and sets through the node. The object an S3, Azure Blob or Google Cloud Storage Send Location names after its endpoint is problem 172.

Found 2026-11-24 linking the transports into the assembled service: the
ten cloud transports (AWS Kinesis, S3, SNS and SQS; Azure Blob, Event Grid,
Event Hubs and Service Bus; Google Cloud Storage and Pub/Sub) take their
credential only in code and refuse a Location's `secret`, so none is
linked. Each is to read its key or token from its Location's secret, as
MQTT, IMAP and the SQL transports read a password. An S3, Azure Blob or
Google Cloud Storage Send Location also names its object after its whole
endpoint.

## 195. Root Xmip.Internal fails its .NET part on the test computer — **Resolved**

*Resolved 2026-11-27:* a module reads the runtime's remote builds of every module it holds as its own (`Get-XmipRemoteBuildRead`, `Test-XmipOwnFolder`), so the root of a test computer's copy has the Desktop and Android builds made before its parts, and where the Android NDK is absent Xmip.Operations' Android target is skipped in one line by the landing's own rule (`Get-XmipProjectFramework`, `Get-XmipLandingSkipReason`); the NDK r30, 30.0.16248370, is on the Linux test computer per user (prerequisite.toml, android-ndk.linux), where `Xmip.Internal -Test .` passed, its .NET part included, Xmip.Operate.Test 108 of 108; held by `RemoteRuntime.Test.ps1`.

Found 2026-11-25: Xmip.Operations' build there stops NETSDK1147, the
maui-android workload not installed. Needed: the workload installed there,
or the Android target skipped in words where it is absent, as the landing
does without the NDK.

Wider 2026-11-25: on a test computer, `Xmip.Internal -Test .` builds every module's .NET projects, because the copy holds no submodule `.git`; on the Linux test computer Xmip.Operations needs the same workload and Xmip.Operate.Test fails 8 of 106, which stops the root's Rust part.

*Workload installed 2026-11-27 on the Linux test computer, per user and without sudo
(prerequisite.toml, maui.linux, android-sdk.linux, android-jdk.linux), and
the root's Rust part passes there.* What is left: the build now stops at
Xmip.Operate.Native.props: the runtime's Android build, which
Build-XmipRemoteRuntime writes, is not there. A
landing builds it only when the phone host's module lands
(Build-XmipLandingLibrary), and skips that module in one line where the
Android NDK is absent; the root's .NET part on a test computer builds
Xmip.Operations with neither. Needed: the root's .NET part builds the Android
library first where the NDK is present and skips Xmip.Operations' Android
target in one line where it is not, and the NDK on the Linux test computer.

## 239. An example is AGPL-3.0-or-later, the boundary it shows Apache-2.0 — **Resolved**

*Resolved 2026-11-28:* every repository the manifest's domain names an Example is Apache-2.0, with the license's text and a NOTICE, as the boundary is (ADR-0023, amendment 2026-11-28; the owner, 2026-11-28: *Yes, license the examples Apache-2.0*); held by `test/License.Test.ps1`.

Found 2026-11-28 mounting the examples: each carries the AGPL's text, so a
developer who copies an example's code into a module of their own takes AGPL
code into it, while the boundary the module compiles in is Apache-2.0 so a
module stays its author's (ADR-0075 clause 6; ADR-0061, amendment
2026-11-24). Needed: the owner's word on an example's license.

## 240. xmip-core-contract-cpp is on GitHub and declared nowhere — **Resolved**

*Resolved 2026-12-02:* the repository is deleted from GitHub, its last commit, 4384f297, being in `xmip-core-contract-c_cpp`'s history (the owner, 2026-12-02: *Deleting the emptied xmip-core-contract-cpp from GitHub*).

Found 2026-11-28: its C++ contract and history are merged into
`xmip-core-contract-c_cpp`, and the repository stays on GitHub as it was,
the owner deciding on it later, so `Sync-XmipEstate` reports it unexpected.
Needed: the owner's word, kept or deleted on GitHub.

## 160. A follow from an unknown certificate makes the primary handshake with every listed node — **Resolved**

*Resolved 2026-12-02 (ADR-0056, amendment 2026-12-02; the owner, 2026-12-02: "Yes, go ahead"):* only a caller that proved a node is looked for among the Storage nodes listed (`storage/server/admitted.rs`): a certificate of another authority is refused by its handshake and a person's in words, neither asking anyone; and a node whose leaf none presented has them asked again one round at a time and none within `[tuning] storage_silence` of the last (`standby/proven.rs`, `AskedAgain`), a `follow` refused meanwhile refused as not listed, asking none; held by persist's `standby/tests/admitted.rs`, which counts the rounds.

Found 2026-11-24 the same day: refusing a follow whose certificate matches
no listed Storage node, the primary refreshes what it has seen by a
handshake with each listed node, multiplying a caller's effort by the
number of listed nodes. It is to be bounded.

Wider 2026-11-28, from an outside review checked against the code: the
Storage server asks whether the caller is listed (`listed_as`,
`persist/.src/storage/server/admitted.rs`) before it checks that the caller
is a node at all, so any refused certificate starts the round of handshakes
(`standby/proven.rs`, `standby/finding.rs`), with no bound on how often.
The node check is to come first.

## 172. An SMB, NFS or object store Send Location names every file after its server — **Resolved**

*Resolved 2026-12-02:* aws-s3, google-cloud-storage, azure-blob, SMB, NFS and WebDAV name what they write as the file family does, through the one naming (`transport::file_name::Naming::placed`): the Message's `file.name`, else the Send Location's `name` pattern, the one setting declared in the capability (`transport::file_name::PATTERN`) and taken by file and the six, else the identifier; each Send Location names the empty target, its bucket, container, share, export or collection, the object stores' `prefix` now a Send Location's too, and an object key or a WebDAV member's path is percent-encoded on the wire (`codec::percent`) (ADR-0024, amendment 2026-12-02; the owner, 2026-12-02: *Yes, go ahead*). FTP and SFTP name by the same `Naming` since the same day, taking the same `name` pattern, their own splits deleted and a folder a target names kept, so the file family has one naming and one split. Held by each technology's tests — two Messages to one Location land under their own names, one carrying none under the pattern, and for FTP and SFTP a folder a target names kept — and by the service test `linked.rs`, whose far ends of ftp and the six are held to the name the file was dropped as, not just the bytes. Found beside it and open: 258 to 262.

Found 2026-11-24 the same day: neither uses the name the Message carries,
as file and SFTP do, so each file lands under one name, the server's
address, over the last. Wider 2026-11-25, once aws-s3, azure-blob and
google-cloud-storage were linked: each puts its object under its
endpoint's URL as its key, the same way. Needed: each names it as the file
family does, by the Message's `file.name` or the Location's pattern
(`transport::file_name`); the service test's far ends take the bytes whole
whatever the key, so they do not catch it.

Wider 2026-11-28, from an outside review checked against the code: WebDAV
does the same, so six Send Locations write every Message to one fixed
target (aws-s3, google-cloud-storage, azure-blob, SMB, NFS and WebDAV);
`transport::file_name` (`transport/.src/file_name.rs`) is called by file,
FTP and SFTP alone. Each later Message overwrites the one before.

## 171. No feature turns on TLS for HTTP in the assembled service — **Resolved**

*Resolved 2026-12-02:* ADR-0015, amendment 2026-12-02; the owner, 2026-12-02: *Yes, go ahead*. Each of the sixteen root features for HTTP and what rides on it — http, as2, as4, peppol, msmq, webdav and the ten vendors' — turns on its crate's `tls`, and through http's `xmip-core-library-tls`, Xmip's own TLS, so `xmip-service` sends to `https://`, `as2s://`, `as4s://`, `msmqs://`, `webdavs://` and a vendor's `https://` endpoint, each Location choosing by its address; a Receive Location riding on HTTP still terminates none (ADR-0033, amendment 2026-11-13). Held by the root's service test `encrypted.rs`: an `https://` Send Location carries a file through a node to a far end speaking HTTP inside Xmip's TLS with the test authority's certificate, which the node trusts alone.

Found 2026-11-24 the same day: HTTP and what rides on it (AS2, AS4, Peppol,
MSMQ, WebDAV) are linked without TLS, as HTTP was, and turning TLS on for
one turns it on for all, so https, as2s, as4s, msmqs and webdavs are
refused in the service. Real AS4 and Peppol access points use HTTPS.
Since 2026-11-25 the ten vendors' transports ride on HTTP too and are
linked without TLS, so an `https://` endpoint, which every vendor's own
service is, is refused until this is solved (ADR-0015, amendment
2026-11-25).

## 246. The reason the estate commits no Cargo.lock is retired — **Resolved**

*Resolved 2026-12-02:* ADR-0016, amendment 2026-12-02; the owner, 2026-12-02: *Yes, go ahead*. The root commits the workspace's `Cargo.lock`, its `.gitignore` saying why once and the Rust template's pointing there; every landing that verifies moves it to the latest releases (`cargo update`, `Update-XmipGeneratedDocument -Lock`) before it reads what changed, so its checks build the lock the pin commits with the root, and `-Pin` and `-NoVerify` leave it; the root's workflow builds it with `--locked`; the workspace's lock is no build output to the landing (`Test-XmipBuildOutput`), and a test computer is sent it as Git holds it. Held by `test/WorkspaceLock.Test.ps1`, `test/Publish-XmipChange.Test.ps1` and `test/TestComputer.Test.ps1`. The modules' copies of the old reason are problem 263.

Found 2026-11-28 with problem 245: the root's `.gitignore` and the copy of
it in 285 module repositories keep `Cargo.lock` out because *dependencies
track `branch = "main"` under ADR-0005*, which no longer holds: estate
crates depend on each other by path. The other reason given, that a
library's lock is read by nothing that depends on it, holds for a module,
which builds only in the estate, and not for the root, whose workspace has
one lock. Measured the same day on a copy of the tree with no lock and an
empty `CARGO_HOME`: it resolves (60 s) and checks (8 min), RocksDB at the
version `.cargo/config.toml` keeps, 11.8.1, so `test/NativeLibrary.Test.ps1`
holds; and 68 third parties at versions the landed lock does not hold, 2
packages it does not hold at all. Needed: the owner's word on committing
the workspace's lock, and the reason written once, in the root's
`.gitignore`, the modules' copies following it.

## 248. A Work Process unit compiled from a design names its crate by a git URL that does not resolve — **Resolved**

*Resolved 2026-12-05:* ADR-0066, amendment 2026-12-05, under ADR-0005's of 2026-11-28 (the owner: *Do as recommended*). The crate `process::generate` writes takes `xmip-core-process` by path alone, `process = { package = "xmip-core-process", path = "<folder>" }`, the process capability's own folder in the estate's working tree the generator was built from (`CARGO_MANIFEST_DIR`), so cargo reads its manifest through the estate's root and the unit is built against the engine that compiled the design; the crate stays a workspace of its own. The language server and the VS Code extension are unchanged: the extension passes the design and the module's name, and nothing more. Held by two tests in `process::generate`: the dependency is a package and a path alone, at the folder the estate's root resolves `xmip-core-process` to; and `cargo metadata --offline`, run by the cargo running the tests on the generated crate written outside the estate, resolves it, every id naming `xmip-core-process` a path source's and none a git source's. The library it builds is built already as the runtime's example `approval_unit` and the System Tests' `order_approval`. What it costs: the crate builds on a machine holding that working tree; a language server built elsewhere names a folder the developer lacks, and a published crate is then the dependency (problem 247).

Found 2026-11-28 with problem 245: the crate the process capability
generates for a design, which the VS Code extension writes into a
developer's folder (`process::generate`, `extension/src/process.ts`), has a
workspace of its own and depends on `xmip-core-process` by its git URL on
`main`. Since every estate crate inherits from the estate's root (ADR-0016,
amendment 2026-11-27) that manifest does not resolve alone, so the
developer's build fails at cargo's first step; no test builds the
generated crate. Needed: a dependency a developer's crate can resolve
outside the estate, a published crate (problem 247) or the estate's
working tree named by path where the developer has one, and a test that
builds what is generated.

## 251. A Work Process unit generated from a design writes names into TOML and Rust unescaped — **Resolved**

*Resolved 2026-12-02:* the owner, 2026-12-02: *Yes, go ahead*. `process::generate` writes every value of `Cargo.toml` and the module entry through the TOML codec's basic string (`codec::toml::quote`), the unit's name into its Rust literal by Rust's debug quoting, and a value in a comment of either the same way, a backtick in the library's doc comment as `\u{60}`, so no character a developer typed ends a string or a comment; a crate is named by the module's ASCII letters and digits, lowercase, each run of anything else between them one hyphen and none at either end (`generate::crate_name`: `Order "flow"` is `order-flow`); `generate::unit` refuses, in words and before anything is generated, a module name whose crate `cargo new` refuses (`generate::refusal`: blank, holding no letter or digit, beginning with a digit, a Rust keyword, `test`, or a name Windows keeps for a device, measured against cargo 1.100), and the language server and the VS Code extension rely on it, checking nothing of their own. Held by the generator's tests, which read every TOML file back through `toml` and the design's file through the codec from names with spaces, quotes, backslashes, line breaks, controls, a direction override and characters beyond ASCII; by the runtime's example unit `approval_unit`, generated from a design, file and module so named and built by cargo; and by `process_design.rs`'s and `process.test.ts`'s refusals.

Found 2026-11-28 from an outside review checked against the code:
`process::generate` (`process/.src/generate.rs`) writes the module name
into `Cargo.toml` and the unit's TOML as typed, the BPMN process id into a
Rust string literal, the TOML and a doc comment, and the design's file name
into a comment, each unescaped. The only check is that the name is not
blank (`gui/vscode/.src/process_design.rs`, `extension/src/process.ts`), so
a quote or a newline in a name breaks the generated crate or changes what
it says, and a name cargo refuses passes. Needed: every value written
through the TOML codec's quoting and Rust's debug quoting, a name cargo
refuses refused in words before anything is written, and a test that
generates from such names.

## 87. No test a landing runs carries a Message through a loaded unit in a running node — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* built by d6c74fbb (*open problem 87 is built*): `.src/test/service/approved.rs` and the root's `order_approval_unit` carry a Message through a loaded unit in a running node.

Found 2026-11-21, making a Work Process run in the System Tests (ADR-0066,
amendment 2026-11-21). A unit generated from a design is opened through the
C ABI and turned in the runtime's own test, and the Ledger's tests run a
Work Process compiled in memory, but no test a landing runs starts a node,
gives it a Receive Location, a Work Process whose unit is a library, and a
Send Port, and sees a Message through all three. The System Tests do so in
a served run (`Start-XmipTest -Suite Xmip.ReferenceEnvironment`), which a landing
does not run. The root's service tests start `xmip-service` but have no unit
library to give it: a root example would be a second copy of a generated
unit, and the runtime's `approval_unit` waits for a second Message of its
Instance, which no Correlation keys. Which test it is, and where its unit
comes from, is open.

Built 2026-11-24 (the owner: "go through each item and sort it or ask me";
ADR-0066, amendment 2026-11-24): the root builds the System Tests' unit from
their one source as its example `order_approval_unit`, a wrapper and no
second generated copy, and its service test `approved.rs` starts
`xmip-service` with a file Receive Location, the Work Process *Order
approval* and a file Send Port to the ERP, the module, the Work Process and
its Subscriptions read from the System Tests' cluster file: a sales order
dropped in passes the unit and reaches the ERP's folder whole, as every
landing now sees.

## 92. Two Storage nodes restarted one after the other end as standbys of each other — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* the owner's *both*, built (ADR-0056, amendment 2026-11-23): a stop in order names its successor (persist `standby/follow.rs`, `Shipped::Stopped`), and both deploys wait for readiness (`NodeService.ps1`, `Wait-NodeReadiness`; Ansible's `xmip_ready_window`); the double restart went with 138.

Found 2026-11-21 on the Hyper-V environment, its two AlmaLinux Storage
nodes upgraded by the deploy one after the other (rpm's upgrade restarts
the node). DS1 restarted first and came back "a standby Storage node of the
primary at DS2:7443, epoch 4, copying, not promoted until ready"; DS2
restarted a minute later and came back "a standby Storage node of the
primary at DS1:7443, epoch 5". Neither was primary, and every node's
writes failed: "no Storage node answered". Stopping DS2, restarting DS1
alone and then starting DS2 settled it, DS2 the primary at epoch 6. A
rolling restart, the way every upgrade goes, must never leave a cluster
without its primary; how the two decide while one of them restarts is not
looked into, and whether the deploy should restart Storage nodes one at a
time and wait for each to settle is a question for the cluster design
(ADR-0056, amendment 2026-10-22).

Looked into 2026-11-22: the Storage nodes' election ends a rolling restart
with one primary in either order, whatever the first node is doing when the
second restarts (persist's `standby/tests/rolling.rs`, passing before any
change), and the two quoted states were never current together, one an old
view as open problem 95 describes; the one gap the restart met in the
election, two nodes promoted in one epoch as one turns ready while the
other comes back, is closed (ADR-0056, amendment 2026-11-22). What held
this cluster without a primary is outside the election and still open: a
start whose two attempts are refused exiting with a status systemd does
not restart (not yet confirmed on the environment), and the deploy
restarting each node twice, the second time while it is copied whole. A
primary's stop that lasted as long as the whole copy it handed on, a third,
ends at once since open problem 94. Closing it waits on the owner's choice:
a switchover on a stop in order, which reverses ADR-0056's amendment of
2026-11-08, the deploy waiting for each Storage node to be ready before it
restarts the next, or both.

Proved 2026-11-22 on the Hyper-V environment: no Storage node's service
exited with status 2 on 2026-11-21, every stop of either that day ending in
order, so the start refused twice is not what held the cluster. The deploy's
rolling restart of 2026-11-22 ended with one primary, never two and never
none beyond a node's own restart, writes failing for 2.5 s and 5.2 s; but
each primary restarted handed over to its standby and was copied whole on
its return, and a standby of the new build could not finish a whole copy
from a primary of the earlier build (open problem 106).

Decided 2026-11-23 (the owner: "That has to be sorted, nothing can be
left"): both. A ready standby takes over when its primary stops in order,
and the deploy restarts the next Storage node only once the one before is
ready.

Built 2026-11-23 (ADR-0056, amendment 2026-11-23): a primary stopped in
order hands every write on, names the first standby handed every one its
successor (`Shipped::Stopped`), and its stop waits for that standby to keep
the next epoch; the standby is promoted at once, the primary that handed
over not asked, and the former primary keeps its positions, so it follows
its successor on, never copied whole. One that vanishes is still waited
for. A standby is following only once its primary has handed it a frame.
`xmip-service --readiness --within <seconds>` says a node ready where it
runs its slice and its Xmip Storage stands Fine, and both deploy
technologies ask it after restarting a node that ran, before the next
(Ansible's handlers, `xmip_ready_window`; Microsoft DSC's
`Wait-NodeReadiness`, the node document's `ready`). Measured in the
optimized build over 25 stops, the fastest of five: the standby serves
0.49 ms after the stop begins on Windows and 0.20 ms on Linux, where the
rolling restart of 2026-11-22 failed writes for 2.5 s and 5.2 s; a node
writing all along waits 4.2 ms on Windows and 4.8 ms on Linux, most of it
a new connection's handshake (open problems 119 and 120). Found and fixed
on the way: a stop waited out a beat when it came between the shipping's
two reads, and each write handed on was written and flushed alone. Found
and recorded: 121 to 124.

## 104. Placement goes round a cluster's nodes in the order of their names, not the file's — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* `configure` reads `[nodes]` in the file's order through `document::keys` (`src/cluster.rs`, its test there), and `placed.rs` places in that order (ADR-0056, amendment 2026-11-24).

Found 2026-11-22, bringing the System Tests' cluster to the owner's node
plan: configure reads `[nodes]` into a TOML table sorted by name, since the
workspace's `toml` keeps no order. Renaming a node can therefore move a
Receive Location or Send Port to another node, though placement says it
follows the file's order and nothing reads a name (`configure::placed`,
`configure::cluster::capabilities`).

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): `configure::cluster`
reads the order of `[nodes]` from the document itself
(`configure::document::keys`, through `toml_edit`), so `cluster::nodes`,
`roles`, `capabilities`, the slices and the observers a slice lists follow
the file, and `placed::placements` goes round the nodes in the file's order
whatever order it is handed them in. The workspace's `toml` keeps no order
still: `preserve_order` would differ by which crates a build holds. The
test fixture keeps its places in the order of their names, which every test
counts by. Held by configure's tests, which failed before the fix with the
nodes in their names' order where the file wrote another.

## 131. A node's service configuration ignores a key it does not know — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* `configure`'s `src/service.rs` refuses a key it does not know, by name (`deny_unknown_fields`, its test there; configure bf85726, 2026-11-28).

Found 2026-11-24 the same day: `ServiceConfiguration` refuses no unknown
key, so a `[service] online = true` left in a file from before Node
capabilities is ignored in silence, where a key Xmip no longer reads should
be refused in words naming it.

## 134. Two Storage nodes can be primaries in one epoch after a stop in order — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* a stopping primary steps down only on its successor's acknowledgement (persist `standby/shipped.rs`, `Acknowledged`; test `standby/tests/handover.rs`), 4fe87824 (ADR-0056, amendment 2026-11-24).

Found 2026-11-24 by the review of the switchover, twice, by two reviewers
apart; not yet proven by a test. A primary stopped in order waits for its
successor's `Kept` only up to the silence bound (1 s) and stops whatever
it heard (`standby/succession.rs`). With two Storage nodes the successor
asks nobody, its former primary excused (`standby/finding.rs`). Where the
successor keeps the next epoch later than that, the former primary can
restart, win the tie and be promoted in that epoch first; the successor is
then promoted in it too, neither steps down, and nodes write to both. A
third frame closes it: the former primary acknowledges `Kept`, and the
successor excuses it only once it has read that, asking as usual
otherwise.

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): the stopping primary
answers its successor's `Kept` with `Shipped::Acknowledged(epoch)`, and the
successor excuses it from its question only once it read that; without it
the successor asks it as every other Storage node listed. Held by persist's
`standby/tests/handover.rs`, the successor's durable writes held past the
silence while the former primary came back and was promoted in the epoch:
before, *two primaries of epoch 2*; after, the successor follows the one
back.

## 135. Any node's certificate may follow a Storage primary and be named its successor — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* only a proven Storage node follows a primary and is named its successor (persist `standby/proven.rs`, `server/admitted.rs`; test `standby/tests/handover.rs`), in the same landing.

Found 2026-11-24 by the same review: the Storage plane admits every read
and write to a node's certificate whatever its roles
(`server/admitted.rs`), `Follow` among them, and a stopping primary names
as successor the place a follower says it holds (`standby/succession.rs`).
A node of another role following names itself, every standby defers to
it, and the cluster waits seconds for a primary as before the switchover;
the same admission hands it whole copies. Needed: `follow` admitted only
to a listed Storage node by its proven identity, its place worked out by
the primary, and `place` gone from `Follow`.

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): each Storage node keeps
the leaf certificate every one listed presented as it asked it its
standing, its host checked by the TLS client (`standby::proven`); the
Storage plane admits `follow` to a Storage node's standing alone, a caller
whose leaf is one of those, each listed asked again once where none
matches; its place is that one's, worked out by the primary, and `place` is
gone from `Follow`. Held by `handover.rs`: a certificate of the same
authority and host that no Storage node listed presents is refused, *REFUSED
… it is none of the Storage nodes listed, by the certificate it proved*,
where before it was handed frames.

## 136. A stop in order that did not drain still names a successor — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* a stop in order that did not drain closes its copies and names no successor (persist `standby/copies.rs`, `succession.rs`; test `standby/tests/handover.rs`), in the same landing.

Found 2026-11-24 by the same review; not yet proven by a test: an
operation lent longer than the Storage timeout (5 s) can write after
`Stopped` is sent and be acknowledged to its node, while the former
primary keeps no positions and is copied whole on its return, so that
acknowledged write is lost. A primary hands over only where its stop
drained and synced.

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): a stop whose bound an
operation outlasted closes its databases to writes, each refused under its
database's lock (`Copies::close`), and names no successor; one that drained
and synced names it as before. Not naming one alone would not have saved
the write: the former primary, keeping no positions, is copied whole on its
return. Held by `handover.rs`: an operation lent past the bound writes
after the stop and is refused, where before it was acknowledged and the
successor named.

## 137. `--readiness` takes a snapshot the previous process left for the running one's — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* `--readiness` reads the publication of the node that runs (runtime `src/running/activation/published.rs`; test `tests/running/ready.rs`).

Found 2026-11-24 by the same review, three reviewers: the runtime's
`readiness` reads the node's last publication with no start number and no
age (`running/activation/readiness.rs`). After a kill, a crash or a forced
stop the old snapshot still says Storage Fine, the deploy restarts the
next Storage node at once, and the outage open problem 92 closed comes
back.

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): a start is numbered as
its process's first act, before any attempt can refuse it, and readiness
and activation take a publication only where its records were observed at
or after the start its node's start file keeps (`running::activation`,
`published`). Held by the runtime's `tests/running/ready.rs`: a
publication left before a later start numbered is not ready, *published
before its start now*; before, it was.

## 138. The Microsoft DSC deploy waits for a node before it installs its program — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* the deploy installs before it waits, a pending install marked (`NodeService.ps1`, `deploy.pending`; Ansible's `windows.yml` with `MajorUpgrade`; test `test/MsdscEnvironment.Test.ps1`).

Found 2026-11-24 by the same review: the Slice step restarts a running
node and waits for its readiness (`NodeMachine.ps1`), and it runs before
the Certificate, Key, Anchors and Package steps (`node.dsc.yaml`). A node
on a build from before `--readiness` refuses the argument and the deploy
stops before the step that would upgrade it; a node on the new build is
restarted twice. Ansible on Windows never upgrades an installed node's
package. One restart and one wait per node, after the last step that
changes what it runs.

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): Microsoft DSC's Slice
and the certificate's, key's and anchors' File steps only place, leaving a
running node `restart` in `deploy.pending` beside its configuration; the
Package step's install leaves a node that ran `ready`; the Service step,
last, restarts once a node left `restart` and waits once for one this
deploy restarted, on the program the package installed. Ansible's restart
handler skips a node its package's upgrade restarted, and on Windows a
package whose own product code is not installed is installed over the one
there, the MSI's `MajorUpgrade` taking the same version again. Held by
`test/MsdscEnvironment.Test.ps1`.

## 139. A stopping primary refuses every wait while its successor is still a standby — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* a write asked while the primary drains is answered by its successor (test persist `standby/tests/handover.rs`).

Found 2026-11-24 by the same review: the primary refuses waits as its stop
begins (`standby/succession.rs`), so every Send and Work Process step's
watch rests its whole 1 s bound and writes fail through the drain, 150 to
264 ms on Hyper-V (open problem 108). The successor can hold them on its
`settled` signal from its `Kept` until it serves, the refusal naming it.

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): the stopping primary
holds an operation until it handed over, then refuses it naming its
successor, and refuses the waits on its queues then, not as its stop
begins; the successor holds operations, and the standing a node asks on a
kept connection, from its `Kept` until it serves; and a node whose every
Storage node refused asks once more those that said they are standbys, so
the order it asked them in never fails it. Held by `handover.rs`: a write
asked while the primary drains is answered, where before *no Storage node
answered*.

## 140. `--readiness` asks again every 250 ms where it could be told — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* `--readiness` waits on the directory watch (runtime `readiness.rs`), and the service publishes at once (`.src/service/opened.rs`, `Told::Storage`; test persist `standby/tests/costs.rs`).

Found 2026-11-24 by the same review: `xmip-service --readiness` sleeps
between looks (`.src/service/ready.rs`), the node publishes every 250 ms,
and an idle primary sends a new follower its first frame after a 100 ms
beat: up to about 600 ms a restarted node, each look admitting and parsing
the configuration again, where the amendment says "never a sleep". A beat
at once to a new follower, a publication at once on a Storage standing
change, and the wait following the node's board.

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): a primary hands a new
follower a beat at once; a Storage node tells its node each change of what
it is (`StorageNode::telling`), and `xmip-service` publishes at once
(`Told::Storage`); `--readiness --within` reads the node's file, trust and
place once, and its publication again as the operating system says the
folder it publishes in changed (`running::activation::awaited`,
`directory_watch`), not the node's board, which only a node with
`[operate]` has. Held by `standby/tests/costs.rs`: a standby following an
idle primary on is following, and its node told, within a second of a
ten-second beat, where before it was handed nothing for the beat.

## 141. A successor syncs every database again and writes three times before it serves — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* a successor writes once, durably, before it serves (test persist `standby/tests/costs.rs`).

Found 2026-11-24 by the same review: after it has synced, the successor
syncs all three databases again and makes three durable writes one after
another before serving. One sync and one durable write.

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): the successor syncs
each database it wrote once and keeps its epoch in one durable write;
following no longer syncs every database again as it ends, and promotion
gives up the positions by writes not synced on their own, durable in order
with its first sync as the primary. Held by `costs.rs`: one durable write
between the stop and serving, where before four.

## 142. A node keeps one connection to each standby, so a switchover costs others a handshake — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* a node keeps as many connections to a standby as to the primary (test persist `standby/tests/costs.rs`).

Found 2026-11-24 by the same review: every thread of a node but the one
holding the kept connection opens a new one to the successor at a
switchover, a full handshake each (open problem 119).

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): a client keeps as many
connections to each following standby as it held to the primary at once,
those kept asked again and new ones opened on a thread of their own, never
the wait's. TLS session resumption stays off (ADR-0033, amendment
2026-11-10), so open problem 119 stays open. Held by `costs.rs`: three or
more kept where four threads ask the primary, where before one.

## 143. The switchover's figures are of in-memory Storage — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* its figure is of three nodes on storage, with the platform's key store and writers under load (`.src/test/measured/switchover.rs`, 4fe87824; ADR-0056); the milliseconds still left are problem 157.

Found 2026-11-24 by the same review: the 0.49 ms and 0.20 ms were measured
on in-memory engines and key store with two nodes and no load, leaving out
every fsync, every key-encryption key read and a third node's handshake;
the writer's 4.2 to 4.8 ms is the test's own retry pace, where the
runtime's callers rest a second. A figure of a deployed node is needed
before either is quoted.

Built 2026-11-24 (ADR-0056, amendment 2026-11-24): the root's timing
program measures a deployed-like switchover (`.src/test/measured/
switchover.rs`): three Storage nodes, RocksDB and SQLite on disk, the
platform's key store, certificates kept across restarts, four threads of a
node writing all along and one waiting, six stops in order. On Windows,
before the change: the successor served 25.0 ms after the stop began
(median 30.5 ms), the writers waited at most 28.1 ms (32.8 ms), and 733
writes and 180 waits were refused across the six stops; after it, in two
runs, 10.6 to 16.1 ms (14.3 to 19.1 ms), 13.3 to 18.7 ms (17.8 to 20.1 ms),
and none refused. Persist's own program measures the hand-over in memory;
its writer now asks again at once where refused and is never refused, so
its wait is no retry pace: 0.70 to 1.02 ms, where 6.34 ms before. A
technology depends on its parent, never the reverse, so the deployed-like
figure is the root's, where every engine is linked.

## 145. A send to a test computer ignores `.gitignore` — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* `Get-XmipEstateSent` sends what git tracks (`ls-files --recurse-submodules`) and leaves what `.gitignore` ignores (`check-ignore --stdin`), for `Send-XmipTestComputerEstate`.

Found 2026-11-24 by the same review: the walk skips a few folder names and
reads no `.gitignore` (`Send-XmipTestComputerEstate.ps1`,
`Get-XmipSourceFile.ps1`), so what Git ignores, `.claude/` with its local
settings among it today and `.env`, `*.db` or `logs/` where they appear, is
sent and kept there. It sends what Git would hold: tracked files and
untracked ones not ignored.

Built 2026-11-24 (ADR-0028, amendment 2026-11-24): a send lists what Git
would hold (`Get-XmipEstateSent`), every tracked file by one `git ls-files
--recurse-submodules` and every untracked one its repository's `git
check-ignore` does not exclude, asked of the repositories side by side,
and the workspace's own `Cargo.lock`, so the computer builds what this one
resolved; here 413 files are no longer sent, 282 submodules' ignored
`Cargo.lock`, the logs and build output, in 11 s where the walk alone took
2 to 9 s. A receive takes
away what is gone and the folders left empty before it unpacks, a failed
one makes the next send whole, and the folder's lock refuses a second
start and a send while a run holds the copy. `user` and `host` are refused
unless names, ssh and scp read nothing after `--` as an option, the far
lines lose their control characters, and the probe refuses a computer that
is not Linux, naming what it lacks. `test/NativeLibrary.Test.ps1` reads the
workspace's lock, where it read the submodules' ignored ones, which no
longer travel. Held by `test/TestComputer.Test.ps1`, nine of whose tests
failed on the code before.

## 146. A failed run of the internal tests names only its part — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* a failed part names its tool's failure (`Get-XmipToolFailure`, `Xmip.PartFailure`), and `Get-XmipTestResult -ComputerName` reads it from the test computer.

Found 2026-11-24 by the same review: `Xmip.Internal` records "Rust" or
".NET" failed with 0 passed (`Test-XmipChangeTree.ps1`), never the crate
or the test, and with `-ComputerName` the logs that say it stay on the
other computer with no cmdlet to bring them back.

Built 2026-11-24 (ADR-0028, amendment 2026-11-24): `Invoke-XmipTool` keeps
what cargo or dotnet said and reads what failed in it
(`Get-XmipToolFailure`): a crate that did not compile or warned, with the
first error and its place, each test that failed, with what it panicked
at, a file the formatter would change, a project's error and each failing
test. The parts return each as `Xmip.PartFailure`, read back to the
crate's folder; Xmip.Internal runs every step and part to its end and
records one failure for each, its module, test and those words, so
`Get-XmipTestResult -ComputerName` brings them back; the modules no failure
names count as passed. The part's log stays on the computer that ran it.

## 147. The internal tests run cargo once for each crate — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* one cargo command per mode over the crates named, then `check --all-targets` per crate (`Test-XmipRustChange.ps1`); whether the per-crate checks stay is the owner's.

Found 2026-11-24 by the same review: `Test-XmipRustChange.ps1` runs test,
clippy and test with every feature for each of 281 members, each call
loading the whole workspace: some 560 to 840 calls, 5 to 14 minutes before
any compiling (not measured). One call for each mode over the members
named.

Built 2026-11-24 (ADR-0028, amendment 2026-11-24): `Test-XmipRustChange`
runs one cargo for each mode over the crates named, the landing's and
Xmip.Internal's alike, then `cargo check --all-targets` of each crate alone,
which keeps a crate that compiles only through another's features caught; a
crate with a cargo configuration of its own is run in its folder. Measured
on the Linux test computer, Xmip.Internal of the transports' 89 crates:
before, 673 s on a cold build and 86 s warm; after, 549 s on the first
build with the crates' features unified and 81 s warm, of which the 89
checks alone take some 29 s (52 s without them). One cargo costs about
0.3 s there, so the 5 to 14 minutes were not; the checks are the owner's
to keep or drop.

## 148. The System Tests' retired name is left in 81 tracked files of the submodules — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* `test/Terminology.Test.ps1` reads the submodules too (`--recurse-submodules`); MAUI's package name is the one exception.

Found 2026-11-24 by the same review: the rename to the System Tests did
not reach the transports' and operation's submodules, mostly their
rustdoc and READMEs and once a metadata value of a test's Message source
that still names the rig by its retired name. The terminology test reads
only the root's `doc/`.

Built 2026-11-24 (ADR-0028, amendment 2026-11-24): the prose of 79 files in
the capability and operation submodules says the System Tests, or the
Systems Tests where it spoke of machines of their own, and the fixtures the
rig's own words: the EDI interchanges `SYSTEM-TEST`, the archive metadata
and an MSSQL login's application `system-test`, their assertions with
them. `test/Terminology.Test.ps1` reads every file the estate and its
submodules track (`git grep --recurse-submodules`), ADR-0028's ruling and
MAUI's own package name excepted.

## 154. The template's `Xmip.Module` version is written by hand apart from the package's — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* one version, `XmipPackageVersion` (`abi/dotnet/Directory.Build.props`), written into the template as `XMIP_MODULE_VERSION` (`Xmip.Templates.csproj`) and held by `test/DeveloperPackage.Test.ps1`.

Found 2026-11-24 the same day: the template names `Xmip.Module` 0.1.0 in
another repository than `Xmip.Module.csproj`, and nothing holds the two
equal.

Built 2026-11-24: `Xmip.Templates` moved beside `Xmip.Module` in
xmip-core-abi (`dotnet/Xmip.Templates`), both packages taking one version,
`XmipPackageVersion` in `dotnet/Directory.Build.props`, and the template's
module naming `Xmip.Module` at `XMIP_MODULE_VERSION`, which the pack writes
as that version; `test/DeveloperPackage.Test.ps1` holds it (ADR-0075; the
owner, 2026-11-24: *Ok*).

## 204. Operate's remote build test needs a build made by hand first — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* a run builds the Desktop's remote library before its .NET part (`Build-XmipLandingLibrary.ps1`, `Get-XmipRemoteBuildRead`, 13f30383), and `RemoteBuildTest` says in words where it is absent.

Found 2026-11-25 with 192: `RemoteBuildTest` needs operate's remote native
library built first, `cargo build --lib -p xmip-core-operate
--no-default-features --features remote`, which no test run makes. Needed:
the run builds it, or the test says in words that it is absent.

## 214. A serial test fails under load — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* serial 1c1b9f1, in 1269b455: the cause is named (`shared_port.rs`) and the test waits for an event (`Bench::found_silent`), not longer.

Found 2026-11-26 giving serial its declaration:
`two_receives_waiting_on_one_port_each_read_a_frame` failed once at "then
the other" while the machine built other crates, and passed five reruns.
The code under it did not change. Under the millisecond rule a late frame
is a defect to find, not a wait to lengthen. Needed: what holds the second
receive past its frame.

It failed once more on 2026-11-28, in the full `cargo test --workspace` run of
the merged round, and passed alone and with its crate (25 of 25).

## 17. How does work reach another node? — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* work reaches another node
through Xmip Storage over the wire
(`module/platform/persist/.src/storage/client.rs`); a claim a node no longer
renews lapses and another node takes the work up under a larger fence
(`.src/storage/claim.rs`; `module/platform/runtime/tests/ledger/send_killed.rs`
and `fenced.rs`); and embedded Storage nodes run as a primary and its standbys
(`.src/storage/standby/`). The database server behind Xmip Storage, the one
part not built, is open problem 33's, the assembled service's authentication
and credentials.

**Answered 2026-10-01.** The owner, validated part by part with the
assistant: *There is nothing local about either RocksDB or SQLite, they are
cluster services running on one or more nodes*, and *All DB records have to
be central and clusterable, if one node fails another one should be able to
pick up*. The work store, renamed the Ledger, belongs to the cluster: every
node reaches it through Xmip Storage, the nodes declaring the Storage role,
round robin, and behind them is a database server IT runs (option A, chosen)
or, on a single machine, an embedded Storage node; work moves by a
time-limited claim in that database (`runtime-model.md` section 3,
`deployment-model.md` sections 7 and 9). Of the options below it is nearest
B — a shared write path — with the difference that no node writes the
database directly, only Xmip Storage's operations do. The database server's
failover and the balancing of incoming traffic are IT's. Built since: a
node's work reaching another node through Xmip Storage over the wire in the
assembled service, a Message a receiving node published sent by a sending node, and
embedded Storage nodes as a primary and its standbys (2026-10-22; problems
45 and 46); the database server is not. The question as it
stood before the ruling:

The work store was per node and written only by its owner, which was meant to
remove the shared write path BizTalk's MessageBox never escaped. The cost was
that a Message in node A's store was node A's work, and nothing moved it.

That is fine for an estate where each node owns its own Receive Locations. It is
not fine when a Receive node should hand processing to a node serving every
stage, which `deployment-model.md` node capabilities explicitly anticipate.

| option | effect |
|---|---|
| **A. Nodes hand off over the Xmip node-to-node protocol** | explicit, auditable, and the Journey records the hop. Needs that protocol to exist — see problem 18 |
| **B. Receive nodes write directly into the target node's store** | fewest moving parts, and it reintroduces the shared write path this design exists to avoid |
| **C. Work stays where it lands; placement decides at receive time** | no movement at all. Requires the receive-side configuration to know the whole topology, and a saturated node cannot shed load |

**Lean: A.** B is the BizTalk shape wearing a different name. C is defensible
for edge estates where the device that receives is the device that processes,
and it is probably right for the purpose-compiled runtime — but it cannot be the
only answer for a server cluster.

2026-09-26: ADR-0067 gives a node one address with operate, sync and alive as
listeners on it; option A's protocol is the sync listener.

2026-09-19: the System Tests hand work R -> P -> S between node processes through
per-node inboxes in the cluster's shared directory, each hop recorded. This is
option A rehearsed in the rig only; it rules nothing for the runtime, which stays
the owner's to decide.

## 23. Recovery is decided but undemonstrated, and unbuilt below the contracts — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* the backends exist,
`module/platform/persist/rocksdb` and `module/platform/persist/sqlite`, and
recovery is shown by kills: a receive killed before its Publication leaves
nothing, and every Message acknowledged before a kill is there after it
(`module/platform/runtime/tests/ledger/killed.rs`); a send killed at each of
its steps is taken up by another node once its claim lapses (`send_killed.rs`,
`fenced.rs`); a node killed mid-process starts again and finishes its Instance
from the Ledger (`work_process.rs`); and a Storage node killed hard keeps every
write it acknowledged and every hand-on whole or not at all (the root's
`.src/test/storage/kill.rs`). What a kill does not prove, a machine losing
power, the test says in its own words; a device mount that vanishes mid-claim
is not shown.

A power cut during a System Tests run on 2026-09-06 asked the plain question: what
survives a shutdown, a network drop, or an attached device going away. The model
is decided and recorded; almost none of it is built, and nothing demonstrates it.

**Decided (recorded, coherent).** *Durability precedes execution*
(`runtime-model.md`): nothing runs on arrival, every Stream, Message and Journey
is written to the Ledger, synced, before anything acts on it, so an accepted
Message cannot be lost to a crash: a write counts only once the database
behind Xmip Storage has it durably (2026-10-01). A Message not yet delivered resumes from its last
checkpoint, position and Message generation together (ADR-0013). Exactly-once is
internal — one runtime owns a unit of work by the durable claim (ADR-0024),
checkpoints bound reprocessing — so delivery is at-least-once and edge effects
must be idempotent (`DeduplicationRecord`). A dropped connection is a transport
error over already-durable state, retried under `resilience`. An inbound claim is
an atomic rename, so a schedule finds an artifact claimed-or-gone and moves on.

**Built (thin).** `xmip-core-persist` is types and a trait only —
`DurableRecordIdentity`, `DurableExecutionCheckpoint`, `DurableJourneyState`,
`RecoveryLease`, `DeduplicationRecord`, the `RuntimeStore` trait — with **no
backend implementing it**. `schedule` was a stub — unmounted 2026-09-19, the
repository kept on GitHub, and mounted again on 2026-11-13 with the
runtime's receive rest and retry due times, its first code (ADR-0058,
amendments of both days); `resilience` is types. So
recovery is not executable today: the contracts exist, the durable store behind
them does not.

**Open (recorded as open).** Cross-node Journey recovery is left open by ADR-0024
— a Journey mid-flight in node A's store is node A's work, and moving it to node B
when A dies ("work does not move by itself", Problem 17) is undesigned.
*Decided 2026-10-01, not built:* the Ledger is the cluster's, and a dead node's
time-limited claims lapse so another node resumes (ADR-0024, amendment
2026-10-01); a kill test at each step and the failover tests are the proofs
owed (`runtime-model.md` section 3). A device
mount that vanishes after a claim-rename but before completion is the same gap in
the attached-device case. Single-node restart recovers; failover does not.

**Undemonstrated.** The System Tests are a harness — in-memory scenario state,
temp dirs rebuilt each run — so a power cut just re-rolls them and they prove
nothing about recovery. A **blackout** scenario (kill a node mid-Journey,
restart, assert resume from checkpoint with no loss and no double-effect) is the
missing proof, and it only becomes real once a `RuntimeStore` backend exists.

| option | effect |
|---|---|
| **A. Build a minimal file-backed `RuntimeStore`, then the blackout scenario** | makes recovery executable and demonstrable at the smallest cost; the file backend is also the on-device default |
| **B. Blackout scenario against an in-memory store first** | proves the resume *logic* now, but not durability across a real process death — the thing the power cut actually tested |
| **C. Leave until the runtime queue reaches persistence** | honest sequencing, but recovery stays prose until then |

**Lean: A**, small and it unblocks the demonstration.

**Disaster & Recovery is a separate, later concern** — this problem is *runtime*
recovery (a node coming back to its own durable state). D&R is *host* recovery:
standing a node's operating system, dependencies and configuration back up on
new hardware, to be done with **DSC and Ansible** as the provisioning surface,
not by anything inside the runtime. Parked deliberately; recorded here so the two
are not conflated when D&R is taken up.

Filed 2026-09-06, prompted by a power cut mid-test.

## 29. Xmip stores nothing, encrypts nothing at rest, and has no home for keys — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* every step is built: the
key home, `module/core/capability/secret` with `dpapi`, `file` and `keychain`;
persist's encryption layer (`module/platform/persist/.src/encrypted_store.rs`);
the RocksDB and SQLite engines (`persist/rocksdb`, `persist/sqlite`); and the
.NET programs' TLS through `xmip-core-library-tls`, the web host's browser
connections over `xmip_listener_open_v1` and the remote surfaces over
`xmip_remote_open_v1`
(`module/core/operation/operate/src/ffi/secure_listener.rs`, `remote.rs`;
`Xmip.Surface.Relay/SecureConnection.cs`). Left as technologies reserved:
`pkcs11`, `vault`, `azure-key-vault` and `aws-kms`; `keychain` is built and not
run on macOS. A record that fails its tag reaches the node as
`PersistError::Refused` (`.src/storage/client/expected.rs`); an audit of it
there, step 2's caller, was not found: recorded as problem 281.

The owner, 2026-09-25, chose RocksDB for the runtime store and SQLite for
management (ADR-0015, amendment) and required Xmip's own traffic and storage
encrypted (ADR-0063). Since 2026-08-20 `xmip-core-persist` has held the types
and no engine.

| step | what |
|---|---|
| 1 | the key home, **decided 2026-09-25** (ADR-0063 clause 4): `xmip-core-secret`, a new capability, created and declared; the platform key store its first technology per platform (DPAPI/CNG, the kernel keyring or a service-only file, the keychain), PKCS#11 and vaults after. **Built 2026-09-25:** `KeyStore`, `DataKey` (the one AES-256-GCM, HKDF and HMAC), `dpapi` tested on Windows, `file` on AlmaLinux, `keychain` built and not run on macOS; `pkcs11`, `vault`, `azure-key-vault`, `aws-kms` reserved; `keyring` reserved, because the kernel keyring forgets a key at a restart — the owner decides what it is for |
| 2 | `persist` gains its encryption layer: AES-256-GCM per record, lookup keys by keyed hash, a record that fails its tag audited as a failure. **Built 2026-09-25:** `EncryptedStore` over the `Engine` trait, and a `RuntimeStore`; a failed tag is `PersistError::Refused` with scope and reason, audited by the caller — wiring that caller to `xmip-core-audit` is open |
| 3 | `persist-rocksdb`, a technology under `persist`, the runtime store; the C++ toolchain and libclang in `prerequisite.toml`; built and tested on the AlmaLinux guest. **Built 2026-09-25**, Windows and AlmaLinux |
| 4 | `persist-sqlite`, the management store. **Built 2026-09-25**, Windows and AlmaLinux |
| 5 | the web host and the remote surfaces over TLS; the node-to-node protocol (problems 17, 18) mutual TLS from its first line. **Web host and remote surfaces built 2026-09-25:** `SecureSurface` in `Xmip.Surface` (PEM certificate, key and anchors; HTTPS always, plain HTTP on loopback only), `SurfaceBinding` in `Xmip.Surface.Relay` (plain HTTP beyond loopback refused before listening, the loopback binding logged and audited, a client certificate checked and required at the hub), `RemoteOperator` presenting and checking; `Start-XmipOperationWeb -Certificate -PrivateKey -TrustAnchor`; proved over mutual TLS on a loopback port, wrong certificates refused. The TLS is the platform's through Kestrel, not `xmip-core-library-tls`; the node-to-node protocol is open |
| 6 | the .NET programs' TLS through `xmip-core-library-tls`, not the platform's (the owner, 2026-09-26; ADR-0063, amendment): the web host's and the remote surface's connections terminate in the Rust library — through the runtime's library as a stream the .NET side reads and writes, or a Rust front in the web host's process — so the hybrid exchange holds on every Xmip connection |

## 34. The failure backlog lives in the node's memory — **Resolved**

*Resolved 2026-12-03, found by the register's audit:* the failed Messages are
indexed in the Ledger beside their queue
(`module/platform/persist/.src/storage/failed.rs`), the node keeps the count
and the oldest `[tuning] failed_window`
(`module/platform/runtime/src/send_step/figures.rs`, `FAILED_WINDOW`), and
`xmip_failed_messages_v1` pages the rest from the index. What it left, a
publication's list paging by the place in the queue where a node's own pages by
the place in the index, is said in words on every surface.

Found by the outside review of 2026-10-08. The send step keeps every
Journey that failed waiting in a queue it sends, with its reason
(`send_step::figures`), so a Port's failed count and its oldest hundred
can be published; admission bounds what is in flight, not this. Repaired the
same day: a Journey read Failed again is found by its Journey at once, not
by looking through all of them, and a whole read of a queue forgets every
place passed over that has left it. What remained: memory still grew with
the number of failed Messages kept. Needed: the count, and an index of
the failed Journeys of each queue, kept by Xmip Storage in the Ledger and
read from it, with the node keeping a bounded window of the oldest.

Repaired 2026-10-16. The hand-on that writes a Journey Failed names its
queue and why (`HandOn::failed`), and Xmip Storage enters it at the end of
that queue's index of failed Messages — the `failed_message` and
`failed_message_places` tables, numbered as every queue is — and marks its
place in the queue failed (`held.failed`), in that one write; an operator's
Resume or Dismiss takes it out in its own (`HandOn::cleared`). How many wait
is one read of the index's places (`XmipStorage::read_failed`). The node
keeps per Send Port that count and the oldest `[tuning] failed_window` (a
hundred by default), read again only where the index's places moved, and
publishes them; `xmip_failed_messages_v1` pages the rest from the index,
each page one read, its `next` a place in the index. A scan passes over a
place marked failed without reading its Journey, except where it blocks a
Sequential Port's sequence (`runtime-model.md` section 10, corrected
2026-10-16; `tests/ledger/send_bounded.rs`). What remains: a Journey
written Failed before this change, or by a writer that does not name its
queue, is in no index — before the first release nothing migrates it; and
a publication's list (`SnapshotOperator`,
`PublicationReading.FailedMessagesWithin`) still pages by the place in the
Send Port's queue while a node's own list pages by the place in the index:
a publication carries no index places. Said so precisely, the same day, in
`IOperatorSurface.FailedMessages`, `xmip message --offset` and
`Get-XmipScope -Offset`; making the two one would mean publishing each
Journey's place in the index.

## 99. A chunk's size line ends at a bare LF, and its extension is passed over unread — **Resolved**

*Resolved 2026-12-05:* a chunk's size line is read by RFC 9112 section 7.1's grammar (`net::http::chunk::size`): ended at its CRLF alone (`net::read::crlf_line`), a bare LF or the connection's end refused; the size its hexadecimal digits with nothing before them; each extension after a `;` a token, with `=` and a token or a quoted string after it or none, and the whitespace the grammar allows around both. Anything else, a bare CR in an extension among it, is refused as the peer's failure, which a server answers `400` (`http::refuse`). Refused, never repaired, as problem 97's framing is; whether to refuse both was open, and refusing both is the assistant's, 2026-12-05, for the owner to strike. Held by `net`'s tests: a size line two readers can end apart — a bare LF, after a size and after an extension, a bare CR in an extension, an unclosed quoted string, a space before the size — refused in a request, a last chunk ended at a bare LF refused, a quoted string holding a `;` read past (`http/body.rs`, `http/chunk.rs`), and a CRLF line ended nowhere else (`read.rs`).

Found 2026-11-22 by the round's workers, building problem 97: the shared
HTTP reader reads a chunked body's size line as any line, ended at a bare
LF (`net::read::line`), and passes over the chunk extension after its `;`
unread, a bare CR in it included (`net::http::body::unchunk`). RFC 9112
section 7.1 ends the size line at CRLF and gives the extension a grammar,
and a stricter reader in front of Xmip ends the line elsewhere: a place two
readers can still frame a body apart now that problem 97 is built. Whether
to refuse both, as such readers do, is open.

## 173. `--listening` reports a UDP Location's port as TCP — **Resolved**

*Resolved 2026-12-05:* each technology says what its Receive Location listens over (`Transport::listens_over`, `transport::Carrier`), TCP unless it says otherwise: UDP, DDS, CoAP, SNMP, BACnet/IP, DHCP, KNX, mDNS, LoRaWAN and SSDP say UDP, and DNS and syslog the carrier their settings chose. `xmip-service --listening` prints `<port>/tcp` or `<port>/udp`, once for each port and protocol, so a TCP and a UDP Location on one port are two lines, and the System Tests' container reader keeps the `/udp` lines and publishes them over UDP (ADR-0015 and ADR-0028, amendments 2026-12-05). Held by the root's `listening.rs` tests (a UDP Location said over UDP beside a TCP one on its port) and `test/SystemTestContainer.Test.ps1` (each port published over TCP or UDP, each once). Found beside it and open: 296.

Found 2026-11-24 the same day, older than it: noted in `listening.rs` and
wider now that DDS, DNS, KNX, SNMP, syslog and UDP are linked, so an
environment opens TCP where they listen on UDP.

Wider 2026-11-25: BACnet/IP, CoAP, DHCP, mDNS and SSDP are linked and listen on UDP too.

Wider 2026-11-28, from an outside review checked against the code:
`listening.rs` also keeps one entry per port number, so a TCP and a UDP
Location on the same port become one, and the System Test's container
reader (`Xmip/New-XmipSystemTestContainer.ps1`) keeps only `/tcp` lines.
The DSC and Ansible templates already read `/udp`.

## 262. An SFTP Location does not follow the directory its address names — **Resolved**

*Resolved 2026-12-05:* an SFTP Location works in the directory its address names, a path from where its login lands (`SftpTransport::directory`): a receive lists it, claims and reads in it, and its arrivals' origins name it, `sftp://host:22/in/order.edi`; a send to its own server puts its file there, as FTP changes to its own, and a folder a target names is a path from it. SFTP has no current directory, so the session joins each name a request carries to it (`Sftp::at`, `subsystem::joined`). Xmip's own far end lists the files directly in the folder a listing opens, each by its name there (ADR-0024, amendment 2026-12-05). Held by SFTP's tests: a Location over `in` takes `in/a.edi` alone, neither the login's own `a.edi` nor `in/old/a.edi`, its origin naming `in`, and puts what it sends, by name and by its server's address, under `in`; and the far end's listing of a folder.

Found 2026-12-02 resolving 172: an SFTP Location's address names a
directory, `sftp://user@host:22/dir`, which its declaration calls where a
Receive Location takes files from and a Send Location puts them, but only
the address's authority is read (`SftpTransport::authority`): a receive
lists `.` and a send opens its name where the login lands
(`sftp/src/subsystem.rs`, `Sftp::list` and `Sftp::put`). The README says
so; nothing else does. Needed: the directory followed on both sides, as
FTP changes to its own (`CWD`), and a test with a directory under the
login's.

## 276. An SFTP or FTP send writes straight to its target name — **Resolved**

*Resolved 2026-12-05 by option A:* an SFTP or FTP send writes its file beside its target under the name no receive takes, `<name>.xmip-sending.<node location, percent-encoded>~<start>.<count>.<nanoseconds>`, and renames it over the target once whole and kept in the Ledger, as the file transport does. The sequence is written once in the transport capability (`transport::claim::Claimant::place`), each technology saying its steps (`claim::Placing`), and the file transport's own is deleted. SFTP opens the file with `EXCL` and renames by OpenSSH's `posix-rename@openssh.com` where the server offers it, else by `RENAME`; FTP stores it and renames by `RNFR` and `RNTO`; a rename refused onto a target lying there removes the target and renames again, a moment with no file under its name. A failed send removes what it wrote, an FTP store reading its completion either way so the control connection stays in step. Both say `holds_back`, so the runtime overlaps their sends with the Ledger's sync. Xmip's far ends hand a sent file up as it is renamed into place, never under the name it was written as: SFTP's tells its owner, FTP's session reports it stored (ADR-0024, amendment 2026-12-05). Held by the capability's test (a send placed whole or not at all, a failure at each step leaving the target), the file transport's, SFTP's (renamed into place over either rename, a file lying there replaced, a short body leaving the target and nothing beside it) and FTP's (the same, the target deleted where the server refuses the rename). Found beside it and open: 293, a file a send could not remove; 294, option B; and 297, SMB's and NFS's sends, which it left unchecked.

Found 2026-12-03 marking the register for GA, and checked in the code. An
SFTP Send Location opens the name it writes and writes the body into it as
it is read (`transport/sftp/src/lib.rs`, `send_from`, `client::put`); an FTP
one `STOR`s it under that name (`transport/ftp/src/lib.rs`, `send_from`,
`client::store`). Since 0d6eaaf7 both name what they write through
`transport::file_name::Naming`: the name the Message was received under, or
the Location's pattern. A Party's poller at the far end can list and take
the file while it grows, and a send that fails midway leaves a part under
the real name. A Xmip receive cannot take it early: it takes a file only
once its stamp is unchanged since the last listing, and still so once its
turn is held (`transport::claim::Claiming::take`), ADR-0024 clause 5's second
way. The file Send Location
does not: it writes beside its target, renames into place once whole and
says so (`Transport::holds_back`, `file/src/lib.rs`), so the runtime also
overlaps its send with the Ledger's sync. ADR-0024 clause 5 already asks it
of a producer: *a producer writes to a temporary name and renames, or a
Location waits for a listing to stop changing*. SMB, NFS and WebDAV sends
were not checked here.

What a temporary name and a rename need:

- **a name no receive takes**: beside the target under a mark the file
  family's receives pass over, as they pass over a claimed name
  (`transport::claim`, `.xmip-claim.`), or in a folder the Location names;
- **the rename**: SFTP's `RENAME`, which version 3 refuses onto a name that
  exists (draft-ietf-secsh-filexfer-02, section 6.5, as `sftp/src/site.rs`
  says), so a target already there is removed first, a moment with no file,
  or replaced at once where the server offers OpenSSH's
  `posix-rename@openssh.com`; FTP's `RNFR` and `RNTO`, whose result onto a
  name that exists each server decides;
- **a part a failed send left** removed by the send, or by the next one to
  that name;
- **`holds_back`** said by both, so the runtime overlaps their sends with the
  sync as it does the file's.

| option | effect |
|---|---|
| **A. A temporary name beside the target, renamed once whole** | no new setting; Xmip's receives pass over the mark, and a Party's poller must be told to by its own mask |
| **B. A temporary folder the Location names, renamed across** | a Party's poller sees nothing until it is whole; the folder must be on the target's file system, one setting more |
| **C. Leave it; a reader waits for a listing to stop changing** | ADR-0024 clause 5's other way, put on every Party; a failed send still leaves a part |

**Lean: A by default, B where a Location names a folder.** A is what the
file Send Location does already; B serves a Party whose poller cannot be
told to pass a name over.

## 287. The HTTP writer takes a CR or LF inside a header — **Resolved**

*Resolved 2026-12-05:* the head's writer refuses, in words and before it writes anything, a field name that is not a token and a value holding a CR, an LF or a NUL (`net::head::write_fields`), by the one check the reader holds a field to (`net::head::field`). HTTP's writer refuses a first line holding one too, so a request, an answer and their trailers, signed or not, and SSDP's messages are written whole or not at all; the refusal is permanent, since saying it again writes the same. Held by `net`'s tests (CR, LF and NUL each in a value, CRLF and a space in a name and an empty name refused and nothing written; a request's header, an answer's trailer and a request line refused with nothing written) and SSDP's (a `LOCATION` that would end its line refused). Found beside it and open: 295, HTTP/2's fields.

Found 2026-12-04 by the round that moved the sign-in mechanisms.
`net::head::write_fields` (`library/net/src/head.rs`) writes each name and
value as handed, and every HTTP request and answer Xmip writes passes
through it (`http/message.rs`, `framed`). The reader refuses a bare CR in a
field already (`http/body.rs`), the writer does not: a value from a
Message's context, a configured header or a secret holding CR, LF or NUL
writes a header of its own. RFC 9110 section 5.5 allows none of the three in
a field value. Needed: the writer refuses such a name or value in words, in
the one place headers are written, with a test for each of the three.

## 289. A runtime test of Messages held whole fails by timing — **Resolved**

*Resolved 2026-12-05:* the order is the runtime's to promise, and it is held.
A receive's ordered arrivals told their far ends in turn, but each sent its
Location's settling, what `Receiving::serve` hands `each`, only once its
turn had passed (`receiving/telling.rs`), so on a loaded machine the second
arrival's settling could come first: the far ends were told in order, the
test's `told` held that, and the Location heard the refused one before the
routed one. Both are now told in the arrival's turn, and `each` hears a
receive's ordered arrivals in the order their far ends were told. The test
is unchanged.

Found 2026-12-04, Xmip.Internal on the Linux test computer, in a round that
changed no code in the runtime: `tests/ledger/held_whole.rs`, the tests that a
Message over the ceiling is refused before its sender is told
(`…_is_refused_before_it_is_told`), read the over-ceiling Message's record
before the one at the ceiling, and failed; run alone, the module passed.
The test assumes the order two arrivals are recorded in. Needed: the test
waits for what it asserts, or the order is the runtime's to promise and is
held.

## 220. macOS's own git is below the estate's floor — **Resolved**

*Resolved 2026-12-06:* a test computer's probe refuses a git below the floor
in words, and `prerequisite.toml` installs git on macOS with no
administrator (ADR-0028, amendment 2026-12-06). The probe is sent git's
floor from `prerequisite.toml` and holds the first git on the path of the
account ssh logs in to to it by the floor's one rule, `Test-XmipFloor`:
*REFUSED. Darwin here runs git version 2.39.5, below git 2.56, the
estate's floor; a test computer runs git at its floor, first on the path of
the account ssh logs in to. Install-XmipPrerequisite there says how*, exit
code 6. On macOS `Install-XmipPrerequisite` prints, in place of
Homebrew, the command that builds kernel.org's 2.56.1, its SHA-256 checked,
under `~/.local` with the command-line tools and puts `~/.local/bin` first
on every shell's path, the steps the macOS test computer's own git was
built by. Held by `test/TestComputer.Test.ps1`. On the macOS test computer
the same day, its probe passing its own git, `test/TestComputer.Test.ps1`,
`test/Invoke-XmipGit.Test.ps1` and `test/Publish-XmipChange.Test.ps1`
passed, none failing. The Linux test computer's
git, Ubuntu 24.04's own 2.43.0, was below the floor too: it has 2.56.1 for
its account the same way, under `~/.local` with no administrator, linked
against Ubuntu's own zlib and libcurl, their headers taken from Ubuntu's
archive by `apt-get download`. `Install-XmipPrerequisite` on Ubuntu 24.04
still installs the distribution's git, below the floor; an administrator
adds the git-core PPA, or the account builds its own as here.

Found 2026-11-27 running Xmip.Core on a macOS 15 test computer (ADR-0028,
amendment 2026-11-27): its git is Apple's, 2.39.5 of the Xcode command-line
tools, where `prerequisite.toml` sets 2.56 and the estate needs 2.41's
`for-each-ref --format=%(ahead-behind:HEAD)`, which `Get-XmipStatus` counts
commits ahead and behind with. Five tests fail there on it, one of
`test/Invoke-XmipGit.Test.ps1` and four of `test/Publish-XmipChange.Test.ps1`,
each with git's *fatal: unknown field name: ahead-behind:HEAD*.
`prerequisite.toml` installs git on macOS through Homebrew, which that
computer has not, and which an administrator installs. Needed: a git at the
floor on a macOS test computer, for its account alone, or the probe refusing
a git below it.

2026-12-03: XMIP-MAC01 has git 2.56.1 for its account, built from
kernel.org's release under `~/.local` and first on its `PATH`, its digest
checked against kernel.org's list, with no administrator (the device-local
`install-user-git.sh` beside its other scripts). Left: `prerequisite.toml`
still installs git on macOS through Homebrew alone, and the probe does not
refuse a git below the floor.

## 221. The deployment's tests fail on macOS before what they test — **Resolved**

*Resolved 2026-12-06:* the tests that run a deployment are given the
environment's own hypervisor. `Invoke-Deploy`, through which msdsc's tests
run, and the two tests that refuse a second run of the environment mock
`Get-XmipDeployHypervisor` with the hypervisor `New-XmipTestEnvironment`
gives the environment, so a run on a host that makes no virtual machine,
macOS among them, reaches the lock and the steps they test. The command is
unchanged: a macOS host is refused in words (ADR-0015, amendment
2026-11-25), which `test/DeployHost.Test.ps1` holds. On the macOS test
computer the same day `test/DeployEnvironment.Test.ps1` and
`test/DeployHost.Test.ps1` passed, none failing.

Found 2026-11-27 running Xmip.Core on a macOS 15 test computer: five tests
of `test/DeployEnvironment.Test.ps1` — a second run of the environment
refused, twice, and three of msdsc's — reach `Get-XmipDeployHypervisor`,
which refuses a host making no virtual machine Xmip deploys, as macOS makes
none (ADR-0015, amendment 2026-11-25), before the lock and the steps they
test. Needed: those tests given a host's hypervisor, or said SKIPPED where
the host makes none.

## 285. On the Mac, files dropped into the ftps drop box are never taken — **Resolved**

*Resolved 2026-12-06:* the files were taken, late, and the fault was the
roll's, not a Receive Location's (ADR-0028, amendment 2026-12-06). A
receiving node of the roll read every Party's directories once a round,
after its round trip, FTP and FTPS every second round, and a file is taken
at the second listing that finds it, so on a test computer of four
processors a burst waited past its ten seconds; the roll judged each file
at its grace and cleared its records, so a signature written later was
judged by nothing and its file said never taken. The signatures left
behind matched the never-taken counts on the macOS test computer, and the
same roll on the Linux test computer left 311 behind by its 121st round. A
receiving node now reads each Party's directory over each protocol on a
thread of its own at a node's pace (`drop_box/taker.rs`, `schedule::pace`),
and a file is judged by when it was signed: in time, late and how late, or,
a minute after its drop, never. Rolled on the Linux test computer for 197
rounds: 12,480 files, each taken once within its grace, the slowest 2.2
seconds after its drop. Rolled on the macOS test computer as on 2026-12-04
for 424 rounds: 26,979 files, 3,379 of them over FTPS, each taken once
within its grace, the slowest 2.6 seconds after its drop.

Found 2026-12-04 on XMIP-MAC01, one node of every role but storage rolling
RoundTrip at brutal (problem 273's run) for 127 rounds. The roll judges each
file a Party drops into the drop box the receiving nodes share: taken by
exactly one node within its grace (`drop_box/judged.rs`). Over file, ftp
and sftp, files of the first bursts were never taken and the counts stopped
there: file 24 of 4,265 by round 111, ftp 80 of 880, sftp 7. Over ftps they
kept growing: 79 never taken of 400 by round 50, 114 of 880 by round 111,
MC1 taking the rest once each. No Linux run since 2026-11-25 holds a drop
box to compare. Not looked into: whether the node took them after the grace,
a slow ftps listing or handshake on the Mac, or never, which the node's audit
of the ftps Receive Location's arrivals tells. Needed: that answer, and the
same run on Linux.

## 273. RoundTrip on the Mac's one node faults every leaf on a contract — **Resolved**

*Resolved 2026-12-06:* nothing left of it is macOS's. With this round's
sources the Mac's one node of every role but storage rolled RoundTrip at
brutal for 424 rounds, from a shell that waited on the roll (problem 225):
every unix-socket send and receive was fine, and the drop box took every
file once within its grace over every protocol (problem 285). The leaves
that were not fine said the faults the roll injects, contract, transport,
addressing and identity faults, or what the Linux test computer's roll of
the same day said over the same technologies: *sent, but what was taken
back differs* and answers out of turn over serial, CANopen, EtherCAT,
M-Bus, Bluetooth and other loopbacks, where rounds over one in-process
medium take each other's frames (problem 442). The keychain's
and the key home's internal tests ran on the Mac in the same round
(problem 226).

Found 2026-11-27 running one node with all roles on XMIP-MAC01 by hand,
recorded 2026-12-03: after one round every RoundTrip leaf was done with a
contract fault there, where the same scenarios pass on Linux and Windows. Not
investigated. The Mac has not run a check since that day: 1269b455,
e03837fe and this round landed verified on the Linux test computer alone. Needed: the fault's
cause found, and a check on the Mac in a landing's round.

Narrowed 2026-12-03: not every leaf faulted. The line read so was the
worst leaf's, an injected fault; what failed every time was the unix-socket
technology's receive, 20 of 20 leaves, each `setting the read timeout:
Invalid argument`. Its sender writes and closes before the accept, and
macOS refuses every option on a socket whose peer has gone (`EINVAL`, which
POSIX allows for a socket shut down), where Linux and Windows set it. The
one place a connection's reads are bounded, `transport::socket::settle`,
takes that refusal as no failure where the system says the peer has hung
up, for TCP and Unix domain sockets alike; held by its tests and
unix-socket's, which bind on macOS now too: a test's name in their folder's
label had made a socket's path longer than the 104 bytes macOS gives it.
The Mac's one node then rolled 127 rounds of RoundTrip, started from a
shell that waited on the roll (problem 225), and every unix-socket leaf
was fine. What failed there beside the injected faults is not known to be
macOS's: serial's sends, *what was taken back differs*, as on 2026-11-27,
and the ftps drop box's files never taken, still growing at the end.
Still needed: a check on the Mac in a landing's round.

## 295. HTTP/2 takes a field value holding a CR, an LF or a NUL — **Resolved**

*Resolved 2026-12-05:* the rule that no field value holds a CR, an LF or a NUL is written once, in `net::head::one_line`, and every head calls it: HTTP/1.1's field check (`head::field`) and first line, a signing challenge's scope, and HTTP/2's header list both ways. HTTP/2 holds every regular field it reads to `head::field` and every pseudo-field's value to `one_line` (`http2::message::check`), so such a request is a stream error, `RST_STREAM` with `PROTOCOL_ERROR`, and the connection and its header table go on; the client refuses such a request in words before it takes a stream (`Client::send_from`), and the server resets an answer holding one, its header or its trailers, with `INTERNAL_ERROR` before any of it is written (`Server::respond`). The two checks HTTP/1.1 carried inline, its first line's and the signing scope's, are deleted for the one. No ADR holds HTTP's field rules, as none did for 287. Held by `net`'s tests: `http2::message`'s (CR, LF and NUL in a regular value and CRLF in `:path` malformed), `http2::hostile`'s (five smuggled header blocks each reset, a good request after them answered) and `http2`'s (a client's refused requests taking no stream, a server's refused header and trailer each resetting its stream). Found beside it and open: 300, a value's surrounding whitespace and the connection fields.

Found 2026-12-05 resolving 287: HTTP/2's check of a header list
(`net::http2::message::check`) refuses a name empty or not lowercase and a
pseudo-field after a regular one, and passes every value; what Xmip writes
it writes as the request or the answer holds it
(`message::request_fields`). RFC 9113 section 8.2.1 makes a field value
holding a CR, an LF or a NUL malformed. Needed: both hold a value to the
one check HTTP/1.1's head holds it to (`net::head::field`), a malformed
request a stream error, with a test each way.

## 296. A syslog Receive Location addressed `syslog+tcp://` listens over UDP — **Resolved**

*Resolved 2026-12-05:* one rule reads a syslog address and a send's target (`addressed`, `syslog/src/lib.rs`): `syslog+tcp://` is TCP and `syslog://` UDP, and a bare `host:port` is what the `carrier` setting chose, UDP when left out. Syslog keeps its address whole (`Configured::own_terms`), so the rule sees the scheme through the runtime too: until now the scheme was taken off before the technology saw it, and a Send Location addressed `syslog+tcp://` sent over UDP as well. A `carrier` setting the scheme disagrees with refuses the Location in words naming both; one that agrees is taken. The setting's meaning says so (`syslog/src/declaration.rs`), and ADR-0015's amendment of 2026-12-05 strikes *nothing reads it from a scheme* for syslog. Held by syslog's `the_address_says_the_carrier_on_both_sides_and_a_setting_against_it_is_refused` (a Receive Location addressed `syslog+tcp://` listening over TCP, a Send Location so addressed reaching it, both built as the runtime builds them; each disagreement refused; an agreeing setting taken).

Found 2026-12-05 resolving 173: a syslog Send Location reads
`syslog+tcp://` as TCP (`syslog/src/lib.rs`, `send_from`), and a Receive
Location's carrier is its `carrier` setting alone (`syslog/src/settings.rs`,
`configured`), so one addressed `syslog+tcp://` with no setting binds UDP,
and `--listening` says so. Needed: the address's scheme chooses the carrier
on both sides, a `carrier` setting that disagrees with it refused, with a
test.

## 297. An SMB or NFS send writes straight to its target name — **Resolved**

*Resolved 2026-12-05:* an SMB or NFS send puts its file in place by the file family's one sequence (`transport::claim::Claimant::place`), each step in its own words (`claim::Placing`; `smb/src/placing.rs`, `nfs/src/placing.rs`): written beside its target under the name no receive takes, then renamed over the target once whole and kept in the Ledger. SMB creates it new (`FILE_CREATE`), writes and closes it, then opens it and renames it with `SET_INFO`, `FileRenameInformation` and `ReplaceIfExists`, and closes it; NFS creates, writes and commits it, then `RENAME`s it. Both replace the target at once, so neither removes it first; a failed send removes what it wrote. Both say `holds_back`, name a send's file for their node once given its start (`Configured::on_node`), and their receives pass over a file a send is still writing (`claim::may_arrive`). Xmip's far ends hand a sent file up once in place, never under the name it was written as: SMB's session as the handle that renamed it is closed, NFS's as it is renamed, never as it is committed; NFS's far end gives each file a numbered handle (`nfs/src/session/handles.rs`), since a sent file's name is longer than the sixty-four bytes a handle may be (ADR-0024, amendment 2026-12-05). Held by SMB's and NFS's `placing` tests (a file renamed into place over the file lying there, a short body leaving the target and nothing beside it, a receive passing over a file being written), SMB's `message` test (a rename read back, any other `SET_INFO` refused) and NFS's `procedure` and `session::handles` tests (a `RENAME` read back, its failure's length; a handle short, following a rename and going stale). Found beside it and open: 299, a file a send could not remove.

Found 2026-12-05 resolving 276, which left them unchecked: an SMB Send
Location creates its target's name and writes the body into it, and an NFS
one creates and writes it (`smb/src/lib.rs` and `nfs/src/lib.rs`,
`send_from`), as the amendment of 2026-10-19 to ADR-0024 says; neither
renames nor says `holds_back`. Needed: both put a sent file in place by the
file family's sequence (`transport::claim::Claimant::place`) in their own
words — SMB2's rename by `SET_INFO` with `FileRenameInformation` and
`ReplaceIfExists`, NFS's `RENAME`, which replaces — with a test each.

## 161. A failover test lost files once under the whole parallel run on Linux — **Resolved**

*Resolved 2026-12-05 (ADR-0056, amendment 2026-12-05; the owner, 2026-12-05: "Yes, keep waiting while the successor works"):* a primary stopped in order waits for its successor's answer for as long as it hears the successor say it is keeping the next epoch still. The successor says so on the hand-over's connection each `[tuning] storage_beat`, `Succeeding::Keeping`, from a thread beside the one that syncs what it took and keeps the epoch, durable, which then says the answer itself, nothing said after it (`standby/succession.rs`, `kept_saying_so`). The primary's hand-over reads on past each, the silence counted again from each, and its stop and an operation asked of it meanwhile wait as long (`standby/role.rs`, `settle_while_heard`): a slow disk lengthens the stop rather than leaving the cluster without a primary, its time never held to a bound (ADR-0018, amendment 2026-11-09), and only the successor's silence ends the wait, as before. Held by persist's `standby/tests/handover.rs`: a successor whose disk stalls for three silences, heard each beat, holds its primary's stop that long, is acknowledged and promoted with its former primary gone, and the former primary, back, follows it in the new epoch; one heard less often than its primary's silence ends the stop unacknowledged and leaves one primary of the epoch as its former primary comes back first (`a_successor_silent_past_the_silence_as_it_keeps_its_epoch_…`, named `a_successor_keeping_its_epoch_past_the_silence_…` until this day, when it held that outcome for every slow successor). The root crate's failover test, run five times alone on Linux the same day, passed each time, its stop in order taking 224 to 268 ms; the amendment holds the verdict lines.

Found 2026-11-24 the same day: `failover::every_file_dropped_arrives_once…`
missed files 20 to 23 and 25 to 39 once in a full Linux run of the
internal tests and passed in every rerun, alone and whole.

*Narrowed 2026-12-05.* Late, not lost, and by the switchover's design. A
primary stopped in order waits for its successor's answer, that it kept
the next epoch, only within the silence (`[tuning] storage_silence`, 500
ms in this test, a second by default; `standby/succession.rs`,
`hand_over`, and `StorageNode::stop`), and the successor answers only
once it has synced what it took and kept that epoch durable, disk syncs a
loaded machine stalls past it. The primary then ends without
acknowledging the epoch, and a successor not acknowledged is promoted
only where every Storage node listed answers again, the stopped primary
among them (`standby/finding.rs`, `unrivalled`; ADR-0056, amendment
2026-11-24, open problem 134), so the cluster has no primary until the
former one returns; the test starts it again only after its 30 s. Every
write waits meanwhile, so everything after file 24 waited. persist's
`standby/tests/handover.rs`,
`a_successor_keeping_its_epoch_past_the_silence_leaves_one_primary_of_the_epoch`,
shows the same on purpose. The failover test now says, when files are
missing, what lies in the drop directory, what each node still running
publishes — a successor not promoted says why — and what each node
audited. Needed: the owner's word on whether the primary waits for its
successor's answer for as long as it hears the successor, which says it
is there while its disk syncs, so a slow disk lengthens the stop rather
than leaving the cluster without a primary; the disk's time is never held
to a bound (ADR-0018, amendment 2026-11-09).

## 290. The .NET template calls a verification workflow that does not exist — **Resolved**

*Resolved 2026-12-05 (ADR-0016, amendment 2026-12-05; the owner, 2026-12-05: "Yes, push it and move v1"):* `dotnet-verify.yml` is on GitHub beside `rust-verify.yml`, in the `.github` repository of the organization `xmip-io`, commit 5ebe56c on `main`, and `v1` was moved to it, so the .NET template's `uses:` at `@v1` finds it. It checks out the estate with every submodule, puts the calling commit at its mount, installs the SDK the module's `global.json` names, the estate's one (`test/Dotnet.Target.Test.ps1`), and restores from the lock, builds and tests every project the module's repository tracks, none inside a `dotnet new` template's content. It takes no input, as the template's call passes none.

Found 2026-12-04 moving the repositories to the organization:
`template/dotnet/.github/workflows/verify.yml` calls
`xmip-io/.github/.github/workflows/dotnet-verify.yml@v1`, and the `.github`
repository holds only `rust-verify.yml`, so a repository made from the .NET
template fails its manual verification. Needed: a `dotnet-verify.yml` beside
the Rust one, or the template calling what exists.

## 304. A Party's password reaches ten login transports only where the build links its presenter — **Resolved**

*Resolved 2026-12-05 (ADR-0019, amendment 2026-12-05; the owner, 2026-12-05: "Yes, link them all"):* every root feature `transport-<name>` whose technology carries a frame the password's presenter says one in, a login or SASL, turns `authenticate-password` on, so `xmip-service` presents a Party's `password` identity over it as it presents a Location's own secret. The ten named here link it, and so do Oracle Database and PostgreSQL, which carry the SQL family's default frame, a login (`transport::sql::Wire::FRAMES`), and were missed; kafka, redpanda and sftp already did. Held by `test/Deploy.Test.ps1`, *Every transport links the presenter of each secret it presents*: it reads each presenter module's forms and each linked technology's own `Configured::FRAMES` and `Configured::OWN`, and fails on a transport feature carrying a presenter's form without that presenter, the password's among them (generalized the same day for 321). What goes out is held where it is made: the presenter's login by its module's test, and a Party's password in a login, for the user its identity names, by the transport capability's `presenting::tests::a_partys_login_goes_out_for_the_user_it_names`, through `transport::presenting::logged_in`, the one way each of them logs in. Not built: a node sending to each far end as a Party, end to end.

Found 2026-12-05 revising the transport READMEs: activemq, amqp, db2, ftp,
ibm-mq, imap, mqtt, mssql, pop3 and rabbitmq each carry a login
(`Frame::Login`), and none of their features in the root's `Cargo.toml`,
`transport-<name>`, links `authenticate-password`, as kafka's, redpanda's
and sftp's do. The runtime hands a Location a Party's `send` identity only
where a linked module declares its mechanism and a linked presenter says it
in one of the technology's frames, and passes over the rest
(`module/platform/runtime/src/presenting.rs`, `sending`): a Send Location
naming such a Party is refused as its node starts, and one whose Send Port
or Send Port Group names it sends presenting nothing. A Location's own
`secret` still logs in, read as held (`transport::presenting::logged_in`).
Needed: each of the ten features links `authenticate-password`, with a test
that a Party's password logs in over each (ADR-0019 clause 3; ADR-0068).

## 321. Seven transports present no client certificate, and Event Grid no Party's key, where the build links no presenter — **Resolved**

*Resolved 2026-12-05 (ADR-0019, amendment 2026-12-05; the owner, 2026-12-05, of 304: "Yes, link them all"):* `transport-ftp`, `transport-db2`, `transport-ibm-mq`, `transport-kafka`, `transport-redpanda`, `transport-mysql` and `transport-mariadb` turn `authenticate-mutual-tls` on, and `transport-azure-event-grid` turns `authenticate-api-key` on, so `xmip-service`, built for any site, presents a Party's certificate and Xmip's own over the seven, and a Party's key to Event Grid, as each presents a Location's own secret. The presentation is the transport's, not the site's: the runtime presents Xmip's own certificate only where a presenter of one is linked (`runtime::presenting`, `xmip`), whatever the site names. No other transport lacks a presenter of a form it carries. Held by `test/Deploy.Test.ps1`, *Every transport links the presenter of each secret it presents*, 304's check generalized to every presenter module: a technology carries each frame it declares in the forms its own secret goes out in where it names them, `Configured::OWN`, and in any form of the frame where not; each presenter's forms are read from its code, and a form's name where its constant is written. Dropping five links at once, one per way the test reads (Event Grid's api-key, MySQL's mutual TLS, MariaDB's caching_sha2, aws-s3's Signature Version 4, HTTP's Basic), failed it naming exactly those five. Not built: a node sending to each far end as a Party, end to end, as for 304.

Found 2026-12-05 resolving 304: the runtime hands a Location a Party's
identity only where a linked presenter says it in a frame the technology
carries, and Xmip's own certificate only where a presenter of one is
linked. FTP, Db2, IBM MQ, Kafka, Redpanda, MySQL and MariaDB carry a TLS
client certificate (`Frame::Certificate`) and their features link no
`authenticate-mutual-tls`, and Azure Event Grid carries a key
(`Frame::Key`) and its feature links no `authenticate-api-key`. A build
whose site names no `mutual-tls`, then, presented no certificate over the
seven, Xmip's own included, and a Party's key never reached Event Grid.
Needed: each feature links the presenter of what its technology carries,
with the check of 304 made general, so every presenter module is held to
every transport carrying one of its forms.

## 328. Files waiting their turn behind a Receive Location's sequence burn the processor — **Resolved**

*Resolved 2026-12-05* (ADR-0018 and ADR-0066, amendments 2026-12-05): the
send step reads each queue on from where its reads have gone, and what
waits behind the head of a sequence its Stream holds end to end is kept by
the head, as the Work Process step's is (`sequence::Heads`), never claimed
or read again, and handed over the moment the head moves. A queue's first
is kept where it is (`persist::storage::queue::take_out`), so a read of
its head no longer steps over every entry taken out since the queue was
last empty. On the same laptop and node, 2,000 files of 1 KB in order went
at 3,310 to 3,526 a second with Storage in memory, 0.90 to 0.95 ms of
processor time a file, against 345 to 413 and 5.6 to 6.6 ms before, and
at 29 a second and 2.3 ms on the NVMe disk against 18 and 39 ms, what the
syncs of the hand-on ahead allow; side by side, 0.74 to 0.76 ms. Held by
the runtime's `measured` program (`send_drain`: 2,000 Streams behind one
Location's sequence over Xmip Storage on loopback, each next at the far
end under a millisecond, and a Message in order under twice the processor
time of one side by side), its ledger suite (`stream_order`: 300 Streams
handed over one by one past a page) and the `sequence::heads` and
persist's `storage::queue` tests. Found beside it and open: 332, what a
Message in order still asks Xmip Storage more than one side by side, and
101, a Message behind a Send Port's or a Group's sequence claimed again at
each scan.

Found 2026-12-05 measuring Xmip beside other integration platforms on a
Linux laptop (Intel Core i7-12700H, NVMe, ext4): the getting-started node of
`.src/test/measured/carried.rs` (a file Receive Location, the Loopback
Application's Subscription onward, a file Send Port, roles receiving,
work-processing, sending and storage) and 2,000 files of 1 KB renamed into
its drop directory at once, three rounds each. In order they went at 18 a
second on the disk and 480 in memory, whatever their size, while the node
held about 0.7 of a core; with the Location naming a Correlation keyed by
`journey:origin` the same burst went at 446 and 5,794 a second. Profiled the same evening (problem 330):
the time is the node's own work, 4.3 ms of user time a file in order
against 0.42 ms side by side, while its kernel time barely moves (0.45 ms
against 0.33) and its system calls rise only from 175 to some 240 a file,
so something loops in Xmip's own code rather than asking the system.
Needed: find the step that spends it, keep what waits behind a head unread
as the Work Process step does since 2026-11-22, and a measured test
holding an ordered burst's processor time a file to a side-by-side one's.

## 329. A larger burst costs more processor a file — **Resolved**

*Resolved 2026-12-06* (ADR-0024 and ADR-0018, amendments 2026-12-06): a
listing serves the takes after it — what a listing left undecided because
the take was full is decided on by the takes that follow, each as that
listing would have decided on it, before the drop directory is listed
again, where each take listed all of it — and a Message read at its own
place is read there, wherever in its queue, with no range from the
queue's kept first stepping over the marks of every Message taken out of
turn since. On the same laptop and node, 20,000 files of 1 KB side by side
went at 5,401 to 5,551 a second with Storage in memory, 0.78 to 0.80 ms of
processor time a file, against 3,396 and 0.89 ms after the round's first
items (2,427 and 1.02 ms when recorded); 2,000 at 6,202 to 6,357 and 0.74
to 0.75 ms; 40,000 at 5,304 and 0.81 ms. On the NVMe disk 20,000 cost 1.45
ms a file against 3.44, at 470 to 478 a second either way, what the disk's
syncs allow. Held by the transport capability's `measured` program (a file
of a burst of 20,000 taken a pool's room at a time costs, beyond the far
end's own work, under one and a half times one of 2,000: 0.75 µs against
0.66; before, 36.4 against 3.75), its `claim` tests and persist's
`storage::queue` tests (one entry past the first read where it lies, no
range). Found beside it and taken into 331: the node's peak resident
memory grows with the burst.

Dropped at once into a Receive Location going side by side, 20,000 files
of 1 KB cost 1.02 ms of processor time a file with Storage in memory and
3.06 ms on an NVMe disk, against 0.77 ms and 1.57 ms for 2,000; in memory
the rate halved, 2,427 a second against 5,794, and the node's peak
resident memory rose from about 100 MiB to 260 in memory and 290 on the
disk. On the disk the rate held at about 480 a second, which the disk's
own sync of some 10 ms bounds.

Found 2026-12-05 with problem 328, the same node and Correlation, three
rounds each. Something done for each file grows with what waits beside it:
a listing of the drop directory, a Ledger queue read, or the claims and
their turns. Needed: sample the node through a 20,000-file burst, find
what grows, and a measured test holding the processor time a file of the
larger burst near the smaller one's.

## 331. Speed against resource usage is no choice an operator makes — **Resolved**

*Resolved 2026-12-06* (ADR-0031, amendment 2026-12-06): `[tuning] favor`,
`"speed"` (the default) or `"resources"`, per cluster and per node, the
node's own winning, moves only the defaults of the keys whose meaning says
so (`tuning::favor::SPARING`), a key set by hand winning over either:
today a Receive Location's pool, one thread a hardware thread against two.
It moves no key that changes what the node takes: the node's carries at
once and the chunks held for each spare as much memory, but they make the
node's ceiling, which would fall from 41 MB to between 5 and 21 on the
same laptop. Each key that trades one for the other is measured, a value
either side of its default, and documented in `deployment-model.md`
section 8. Measured on one Linux laptop of 20 hardware threads, the
getting-started node with Storage in memory and its files side by side,
`resources` against `speed`: 2,000 files of 1 KB with 77 to 78 MiB at the
peak against 104 to 108, 2.5% fewer a second; 20,000 with 209 MiB against
278, 4% fewer; 1,000 of 100 KB with 127 MiB against 144, as fast; and 3
to 4% less processor time a file throughout. Held by the runtime's
`tuning::favor` tests (`resources` moving only the defaults it names, the
node's ceiling unchanged, a key set by hand winning, another word refused;
the cluster's `favor` and a node's own; every key it moves saying so in its
meaning). Found beside it and open: 334, `RocksDB`'s memory tables and
block cache no key `favor` moves, and Pressure not naming `favor`; 335, an
idle node's 3.5 ms of processor time a second, which no key paces.

The owner, 2026-12-05: *Speed vs resource usage, put it in the list,
roadmap.* A node trades one for the other in many of its 54 `[tuning]`
keys (`module/platform/runtime/src/tuning.rs`): threads per hardware
thread for receive, send and work, chunks per thread, the large pool, byte
budgets, scans and polls. Each is set apart, none says what it costs, and
no one setting says which a node should favor. Measured 2026-12-05 on one
laptop: 2,000 files at once went at 5,794 a second with about 4.4 cores
busy and 102 MiB at peak; 20,000 at 2,427 a second with about 2.5 cores
and 260 MiB.

Options: (a) one setting per node and per cluster naming what it favors,
speed or resources, which moves only the defaults of the `[tuning]` keys,
any key set by hand still winning; (b) each key documented with what it
costs and gains, measured, and no setting above them; (c) both.
Recommended: (c), a node's figures under Pressure (ADR-0076) saying which
way the setting would move it. Decided 2026-12-05: (c), both (the owner,
asked which, said *Do it*); both ends measured by the speed round's tests
(330).

Found 2026-12-06 resolving 329: a node's peak resident memory grows with
a burst, on the same laptop and node 104 to 108 MiB through 2,000 files
side by side, 272 to 308 through 20,000 and 357 through 40,000 with
Storage in memory, 407 on the NVMe disk. `RocksDB`'s runtime database
runs at its defaults, which neither Xmip nor a `[tuning]` key sets: memory
tables of 64 MiB, two while one is flushed, and a block cache of 32 MiB,
up to some 160 MiB of it; the rest is not yet attributed. Its options are
the setting's first resources beside the keys.

## 364. A revocation asked with a certificate nobody checked — **Resolved**

*Resolved 2026-12-06:* the certificate a revocation presents is held byte
for byte to the one the register keeps under its serial
(`provision::Register::issued`), and refused in words where they differ,
whether the request is signed by the account the certificate was issued to
or by the certificate's own key (`internal-ca/src/renewals.rs`); a
certificate carrying a node's serial and another key revokes nothing, held
by `a_certificate_under_a_serial_this_authority_signed_is_revoked_only_as_it_was_signed`.

Found 2026-12-06 by the estate code review: the cluster authority's ACME
`revokeCert`, signed by the certificate's own key, checked that the request
was signed by the key it names and that the certificate it carries holds
that key, and never that the certificate was one this authority issued
(`module/core/capability/provision/internal-ca/src/renewals.rs`, lines 93
to 105). The register then revoked by the serial alone
(`module/core/capability/provision/.src/register.rs`, lines 237 to 261). A
certificate anyone makes and signs, carrying the serial of a node's real
certificate and the maker's own key, so revoked the real one; the serial is
in every certificate a node presents.

## 225. A roll dies at its first line once the pwsh that started it ends — **Resolved**

*Resolved 2026-12-06:* off Windows, `Start-XmipHiddenProcess` opens the
files a launch redirects to and hands them to the process as its own
standard output and error (.NET 11's `ProcessStartInfo`
`StandardOutputHandle` and `StandardErrorHandle`), so whatever the tooling
starts in the background writes its own files and outlives the pwsh that
started it; on Windows `Start-Process` hands over the files itself and
still starts it there. A launch naming what the tooling cannot give a
process on every system is refused, and each argument reaches the process
whole. Held by `test/SystemTestBuild.Test.ps1`, a process that says its line
once its starter has ended, which failed on the Linux test computer before
the change. The same day a roll of the Reference Environment at brutal
rolled there for 7 minutes 38 seconds until stopped, 287 rounds, none
failed, its log and the detached build's, both empty until then, written
as they went.

Found 2026-11-27 on a macOS 15 test computer: the roll ended seconds after
it started, its log and errors empty, and the audit holds *panicked at
.../std/src/io/stdio.rs:1209:9: failed printing to stderr: Broken pipe (os
error 32)*. `Start-XmipSystemTestRollProcess` starts the roll through
`Start-XmipHiddenProcess`, `Start-Process` with `-RedirectStandardOutput`
and `-RedirectStandardError`, from the detached build's pwsh, which then
ends. Off Windows, PowerShell gives the child pipes, not the files (`lsof`
lists its descriptors 0 to 2 as PIPE), and copies them into the files while
it lives: a probe started that way wrote both lines while its starter
lived, and once its starter had ended each write failed with exit code 1.
So the roll's first line after its build has ended ends it, and what it
was about to say is lost; started from a pwsh that waited on it, its
refusal reached its log. Tried on macOS; Linux's PowerShell starts
processes the same way. The same holds for whatever else
`Start-XmipHiddenProcess` starts with its output redirected and outliving
its starter. Needed: a process that outlives its starter given the files
themselves, on every system.

Seen on Linux 2026-12-04, on the Linux test computer: a roll of the
Reference Environment started every node, each *accepts work*, and ended a
second later, its log and errors empty, whether the ssh session that
started it had ended or not; a probe started by `Start-Process
-RedirectStandardOutput` from a pwsh that then ended failed its first
`echo` with *I/O error*. And again 2026-12-06, twice, started from a test
computer's send and start: the roll's audit said *failed printing to
stdout: Broken pipe (os error 32)*, and `/proc` showed a process started
that way holding pipes as its descriptors 1 and 2.

## 443. Under load, a burst behind one sequence leaves Streams waiting for the send scan — **Resolved**

*Resolved 2026-12-07:* a Message a node claims in its Publication is its
send step's own from before that write is readable (`SendStep::line_up`),
not only once the receive cycle hands it over after the write
(`SendStep::handed`). A read of its queue between the two passes it as
one this node holds and keeps its place (`send_step::scan::offer`), so its
pass, ended behind its Stream's head, reads the queue again from there and
the step's heads hand it over as that head moves (`sequence::Heads`).
Until then such a read took it up as no one's, the first met of its
sequence; its claim, refused because the Publication held it, was given
back as another's and the heads let go of it, while its pass, met by no
read it knew of, read the queue on from where the reads had gone, past
it. Nothing held it until the scan of every queue, and every Stream
behind it waited too; a loaded computer opened the gap between the write
and the hand-over. Problem 328's hand-over stands: the Message was lost
before it reached it. Held by the runtime's ledger suite (`stream_order`:
`a_stream_read_before_its_publication_is_handed_on_is_handed_over_all_the_same`,
a read of `Out`'s queue made between the third Stream's Publication and
its hand-over, which failed five runs of five before the change and passes
in milliseconds after). On the Linux test computer, the whole ledger suite
under twenty busy loops on its twenty hardware threads failed
`a_burst_behind_one_sequence_is_handed_over_one_by_one_past_a_page` in 4
of 31 runs before the change, with 2, 6, 91 and 223 of 300 sent, and in
none of 60 after, its bound unchanged.

Found 2026-12-06 and again 2026-12-07 running the runtime's Xmip.Internal
on the Linux test computer while other runs used it, the second time at a
load average of 15: `tests/ledger/stream_order.rs`'s
`a_burst_behind_one_sequence_is_handed_over_one_by_one_past_a_page`, 300
Streams of one Receive Location sent in order with the send scan set to
ten minutes, had 30 of the 300 taken within its 30 seconds the first time
and 293 the second. The rest waited for a scan: the hand-over as the head
of the sequence moves (`sequence::Heads`; ADR-0018, amendment 2026-12-05)
did not reach them. Run on the same tree with the computer idle, it passes
in under 3 seconds. Not problem 390's: the test waits for what it asserts.
Not looked into: whether the runtime misses the hand-over under load, or
the test's far end or threads do. Needed: the cause found, and a Stream
behind a sequence handed over as the one ahead ends whatever the load, the
test passing on a busy computer with its bound unchanged.

## 117. A Systems Tests result is labeled as the System Tests' — **Resolved**

*Resolved 2026-12-08:* one suite rolls the Reference Environment,
`Xmip.ReferenceEnvironment` (ADR-0028 and ADR-0059, amendments
2026-12-08), so the suite a snapshot's results are labeled with is the one
that rolled it.

Found 2026-11-23 with the split of the System Tests and the Systems Tests
(ADR-0028, amendment 2026-11-23): `Get-XmipTestResult` labeled every result
of a snapshot with the System Tests' suite, a Systems Tests run's too,
since the snapshot did not say which suite rolled it.

## 185. The System Tests' and the Systems Tests' suites run the same roll — **Resolved**

*Resolved 2026-12-08:* the two fold into `Xmip.ReferenceEnvironment`, the
Reference Environment run in full (ADR-0028, amendment 2026-12-08): one
roll through every node, Receive Location, Send Port and transport its file
declares, as processes or on machines by `-Process`, `-VirtualMachine` or
`-Container`, its Coverage check failing where any of them is left
unexercised (`test/ReferenceCheck.Test.ps1`).

Found 2026-11-25 building the switch: the owner, *System Tests tests the
internals, Systems Tests tests how nodes interact*, and both suites stayed,
each taking `-Process`, `-VirtualMachine` or `-Container`; but nothing
differed in what the roll ran, only the suite's name in records and status.

## 445. An Instance shows how many turns it took, never the path its Messages took — **Resolved**

*Resolved 2026-12-09:* each step a Message takes is kept as a hop in the
Ledger's Journey Hop table, in the write that takes it: received at a
Receive Location, work-processed by a Work Process, sent through a Send
Location of a Send Port, each naming the node that took it, the Definition
and when, a sent hop the Send Location that sent it after any failover and
its Send Port beside it (`persist::storage::hop`). Each Instance says its
path, every hop of the Messages its history names, oldest first
(`runtime::work_step::path`), and a Receive Location and a Send Location
list Instances of their own, each headed by its Location
(`runtime::work_step::located`). `operate::surface::instance_path` says
each hop in words and the path by its nodes' names, `RX1 › WP1 › TX3`; the
count of turns left `xmip_operate.h` section 29 and every surface, and
`xmip instances`, `Get-XmipInstance` and the Instances view show the path
with its tooltip and choose Instances by kind (ADR-0066, amendment
2026-12-09; `runtime-model.md` section 22). Held by the runtime's ledger
suite (`work_instances`: an order's path, each delivery received at its
Location, then work-processed; `send_claim`: the hop of a send that failed
over names the Location that sent it and its Send Port), and by the tests
of operate, the command line, PowerShell and the GUI.

Found 2026-12-08: the owner, on the Instances view: *It has to be more
instructive for the operator, jumps between processes or nodes is
instructive. The number presented now is uninformative* — the number being
an Instance's turns. Today an Instance's history entry holds a time, what
happened, the Message and the Journey (`process`'s `Handled`), and reaches
the surfaces with the count of turns through observe's
`work_process_instance` and `xmip_operate.h` section 29
(`xmip_instances_v1`). No node is recorded: a Journey keeps its Receive
Location, its Receive Port and its Send Port, and none of its entries a
node (`journey`'s `lib.rs` and `received.rs`).

Needed: *turns* leaves every surface and stays inside the runtime as the
write guard; an Instance shows its path instead — for each Message it
handled, the hops: received (Receive Location, Receive Port, node, time),
work-processed (node, Work Process, time) and published (its destination;
the sending node and time read when one Instance is opened, through
persist's `JourneysAfter`). The list shows a compact path such as
RX1 › WP1 › TX3, the whole path in its tooltip; the detail shows each hop,
each a link. In surface order:

1. Runtime and persist: the hops kept with each history entry.
2. Observe, operate and the ABI: the hops in `xmip_instances_v1`, the
   count of turns out of it.
3. The command line (`cli`'s `instance.rs`), PowerShell
   (`InstanceCommands.cs`) and the GUI (`InstanceTable`, `InstanceDetail`).
4. `runtime-model.md` section 22 and an ADR-0066 amendment.

## 432. A reading names its artifact by stage word, not by kind and name — **Resolved**

*Resolved 2026-12-09* (the owner: *Let the rules go. As long as Xmip works
on 2026-12-16*; ADR-0027, amendment 2026-12-09): every scope names its
artifact by kind and name, each name percent-encoded (`node::artifact`), a
Location beneath its Port, a Subscription at `…/Subscription/<name>`
beside the Work Processes; a scope's stage is its kind's (`Stage::kinds`),
a stage begins at each kind beneath its node (`Stage::begins`) and counts
what it configures (`XMIP_SCOPE_LIST_CONFIGURED`); the Topology draws each
stage box where its stage begins first, every endpoint at its own scope;
the System Tests take the kind configured at their stage. The stage words
stay in an Event's type, a unit's declaration and a node role. Not taken
on here, and said as not built in `estate-map.md`'s `artifact-scope`: a
scope that leaves the node out, and a reading that shows the Party
involved.

Decided 2026-10-06 (ADR-0027, amendment 2026-10-06): a scope names an
artifact by kind and name — `ReceivePort/<name>/ReceiveLocation/<name>`,
`WorkProcess`, `SendPortGroup`, `SendPort/<name>/SendLocation/<name>` —
the node's segment optional. Until 2026-12-09 `xmip-core-node`'s
`stage.rs` wrote `receive`, `process` and `send`, as ADR-0027's amendment
of 2026-11-11 said. A BizTalk operator finds a failing Receive Location
beneath its Receive Port, as the Administration Console shows it.

## 379. SSH key exchange takes an all-zero X25519 shared secret — **Resolved**

*Resolved 2026-12-09* (the owner, 2026-12-09: *Go ahead with 379*): both
ends of the key exchange take the shared secret one way, `kex::agree`, which
asks `x25519-dalek`'s `SharedSecret::was_contributory` and refuses in words
a secret that is not, all zeros as a public key of small order makes it,
and a peer's ephemeral key that is not 32 bytes. Either aborts the exchange
as RFC 8731 section 3 defines it: the peer is told in an
`SSH_MSG_DISCONNECT` of reason `SSH_DISCONNECT_KEY_EXCHANGE_FAILED`
(`packet::Conn::disconnect`), and the end that aborts says why, before any
key is derived or the server signs anything. Held by
`a_client_aborts_where_the_server_key_is_of_small_order` and
`a_server_aborts_where_the_client_key_is_of_small_order_and_replies_nothing`
(`module/core/library/ssh/src/kex.rs`), each against three points of small
order: zero, one of order eight, and p - 1.

Found 2026-12-06 by the estate code review: both sides of Xmip's
`curve25519-sha256` key exchange compute the shared secret and use it
whatever it is (`module/core/library/ssh/src/kex.rs`, lines 147 and 189),
never asking `x25519-dalek`'s `SharedSecret::was_contributory`. A peer
sending a public key of small order makes the secret all zeros, known to
anyone, and the session's keys are derived from it (RFC 8731 section 3).
Needed: the exchange aborted in words where the secret is not
contributory, on both sides; a test with a point of small order.

## 647. A number a Party sends, or a setting gives, could panic a node's thread — **Resolved**

*Resolved 2026-12-09* (the transport redo): arithmetic on a number read
off the wire, or taken from a setting, is checked (`checked_add`,
`checked_mul`, `try_from`, `get`) and refused in words as a
`protocol_error`, under `module/core/capability/transport`; held by
`an_offset_past_what_an_int64_holds_is_refused` (`kafka/src/records.rs`)
and
`a_record_at_the_last_offset_an_int64_holds_is_refused_and_nothing_handed_up`
(`kafka/src/reading.rs`), and in the other leaves by a test of each
refusal where one fits. SMB's write offset is bounded by `net::MAX_BODY`,
and Kafka's correlation id wraps. This narrows problem 360.

Found 2026-12-09 by the transport redo. Each panicked; an overflow did so
where the build checks overflow, as every correctness build and the
`measured` profile do, and wrapped in release:

- `kafka/src/records.rs:151`, `base_offset + offset_delta`, both read off
  the wire and reached from a client's Produce: a `base_offset` of
  `i64::MAX` overflowed. The same in `kafka/src/reading.rs`, `offset + 1`
  after the last record, and `kafka/src/client.rs`'s correlation id after
  2^31 calls.
- LoRaWAN: the counter after the last one read off the air was `n + 1`
  (`lorawan/src/device.rs:145`, `lorawan/src/server.rs:75`), and the
  session's own counters at their last value the same (`next_fcnt_up`,
  `sealed`); AES's block index wrapped past 255 blocks
  (`lorawan/src/aes.rs`, `counter`).
- S7 (`s7comm/src/item.rs`): a start past 2^29 overflowed in
  `encode_item`, and a wire count of 0x8000 words overflowed a `u16` in
  `decode_item`; an address whose first letter is not ASCII, `ÄM0`,
  panicked in `split_at`; `s7comm/src/client.rs`'s `slices` overflowed
  near `u32::MAX`.
- SMB: `smb/src/session.rs`'s `on_write` added `data.len()` to a `start`
  off the wire, which panicked or resized to any size;
  `smb/src/directory.rs`'s `names` added `next`
  unchecked, and `smb/src/wire.rs`'s `region` its length. NFS's
  `record.len() + length` could overflow (`nfs/src/rpc.rs`,
  `read_record`).
- NATS JetStream's `deliver` held an `expect` on state the wire set
  (`nats-jetstream/src/session.rs`).
- HART: a `Device` with `chunking(0)` panicked in `chunks(0)` answering
  `READ_STREAM` (`hart/src/device.rs:133`).
- SECS/GEM answered function 255 with function `255 + 1`
  (`secs-gem/src/hsms.rs`, line 122; problem 360).
- The parent's `Instant::now() + timeout` (`.src/serving/wait.rs:49`,
  `.src/socket.rs:234`) overflowed on a configured timeout:
  `xcore::settings::read::duration` has no ceiling, so
  `18446744073709551615s` reached it.

## 648. A length or an address its field cannot say was written cut or saturated — **Resolved**

*Resolved 2026-12-09* (the transport redo): a length, count or address
written into a field too small for it is refused in words, a
`protocol_error`, and nothing is written, where it was saturated to the
field's maximum or cut, under `module/core/capability/transport`. Each
writer returns a `Result` and says so under `# Errors`; held by
`a_length_more_than_its_prefix_holds_is_refused_and_nothing_written`
(`kafka/src/wire.rs`, `amqp/src/wire.rs`),
`a_name_longer_than_a_short_string_holds_is_refused_never_cut`
(`amqp/src/method.rs`),
`a_start_or_a_count_past_what_its_field_holds_is_refused_not_cut`
(`s7comm/src/item.rs`), and in the other leaves by a test of each
refusal where one fits. DB2 writes a length past four bytes in DDM's
extended form, which it already read, and Bluetooth refuses an RFCOMM
channel past 30. This narrows problem 363.

Found 2026-12-09 by the transport redo; each wrote a frame whose length
disagreed with its bytes, or a value other than the one given:

- Kafka: `i16::try_from(text.len()).unwrap_or(i16::MAX)`, then the whole
  text (`kafka/src/wire.rs:96`), and the same at `wire.rs:105`, `:112`,
  `:145` and `kafka/src/records.rs:75`, `:84`, `:106`. AMQP saturated its
  lengths too, and cut a short string at 255 bytes without a word.
- SQL: SQL Server's tokens, LOGIN7 and PRELOGIN (`mssql/src/token.rs`,
  `login.rs`, `prelogin.rs`), DB2's statement and DDM length
  (`db2/src/statement.rs`, `ddm.rs`) and Oracle's TNS packet
  (`oracle/src/tns.rs`) saturated their lengths and offsets: a
  40,000-character error message or a 70,000-character database name
  wrote a malformed frame.
- Serial lines: M-Bus's long frame and record (`m-bus/src/frame.rs`,
  `record.rs`), KNX's telegram and tunnelling service (`knx/src/cemi.rs`,
  `tunnelling.rs`) and its sequence counter (`knx/src/lib.rs`, `write`),
  IO-Link's ISDU (`io-link/src/isdu.rs`), and HART's and WirelessHART's
  frames (`hart/src/frame.rs`, `wireless-hart/src/npdu.rs`); the serial
  line's measured frame took a length shorter than what was read by
  `saturating_sub` (`serial/src/framing.rs`).
- Web and business-to-business: HTTP's signed body length,
  `u64::try_from(len).unwrap_or(u64::MAX)` (`http/src/signed.rs:123`); a
  WebSocket frame's 64-bit length, saturated to `usize::MAX`
  (`websocket/src/frame.rs:186`); four DICOM lengths saturated to their
  field's maximum (`dicom/src/dimse.rs:100`, `:181`;
  `dicom/src/pdu.rs:249`, `:286`), so a `sop_class` over 65,535 bytes
  wrote a corrupt A-ASSOCIATE-RQ.
- Grid and PLC: COTP cut a TSAP over 255 bytes and saturated a header
  over 255 bytes in its length indicator (`cotp/src/tpdu.rs`,
  `encode_connect`); S7 truncated a start past byte 2,097,151 to 24 bits
  (`s7comm/src/item.rs`, `encode_item`; problem 363), and saturated a
  data length past 8,191 bytes (`encode_data`) and a parameter or data
  part over 65,535 bytes (`s7comm/src/header.rs`); IEC 61850 saturated
  GOOSE's length field (`iec-61850/src/goose.rs`); OPC UA sent a value
  over 2 GiB with its count saturated (`opc-ua/src/wire.rs`,
  `client.rs`).
- Fieldbus: ISO-TP saturated a payload over 4 GiB into the escape
  (`iso-tp/src/frame.rs`); CANopen saturated an upload over a `u32`
  (`canopen/src/server.rs`).
- Radio: LoRaWAN saturated the length in the MIC block of a frame over
  255 bytes (`lorawan/src/frame.rs`, `covered`); Bluetooth's RFCOMM DLCI,
  `server << 1`, dropped the top bit of a channel of 128 or more
  (`bluetooth/src/session.rs`), and
  `SocketAddrLen::try_from(..).unwrap_or(MAX)` would have handed the
  kernel a length longer than the address (`bluetooth/src/system.rs`).
- DNS saturated its framed length (`dns/src/lib.rs`, `write_framed`).
- IBM MQ saturated lengths at `u32::MAX`
  (`ibm-mq/src/descriptor.rs:198`, `:221`;
  `security_parameters.rs:34`; `segment.rs:164`) and on a GET's reply
  (`ibm-mq/src/manager.rs`).
- SMB's direct TCP length, `u32::try_from(length).unwrap_or(u32::MAX)`,
  was never held to its 16 MiB (`smb/src/wire.rs`, `Message::to_bytes`),
  so a message over 16 MiB set the length's high byte and broke the
  framing; a listing's entry over 4 GiB,
  `u32::try_from(next).unwrap_or(0)`, ended the listing.

## 649. Every HTTP/1.1 answer was copied whole, body included, to add one header — **Resolved**

*Resolved 2026-12-09* (the transport redo): the http transport answers
with the response it is given, `answer(self, Response)`
(`module/core/capability/transport/http/src/inbound.rs:186`), and adds
its header to that one; nothing is copied.

Found 2026-12-09 by the transport redo: every HTTP/1.1 answer cloned the
whole `Response`, its body included, to add one header
(`http/src/inbound.rs:220`), a copy of each answer on a Message's path.
Kafka's copy of each produced record, found beside it, is problem 642.

## 650. A transport's error was text, and a result was dropped without a reason — **Resolved**

*Resolved 2026-12-09* (the transport redo): every private function of the
transport crates returns its crate's error type, the parent's
`TransportError` or a leaf's own, never a `String`: none is left under
`module/core/capability/transport`, and NATS JetStream's `ApiError`
converts by `From`. Every `let _ =` on a value that must be used says why,
`#[expect(clippy::let_underscore_must_use, reason = "...")]`, or the
value is used: DNS's loopback far end reads both carriers' joins, a
carrier that panicked failing its round as
`transport::loopback::both_ends` fails one (`dns/src/loopback.rs`); SMB's
negotiate keeps no answer it never reads (`smb/src/client.rs`); the
parent's in-memory write needs none (`.src/stuffed.rs`). The lint holds
each where it runs: in the redo's lint set, and in the root's
`[workspace.lints.clippy]` once that lists it. The public error types
follow in the round after the redo, problem 643.

Found 2026-12-09 by the transport redo, measuring the transport crates
against two rules proposed for the estate's Rust style: a function's
error is a type of its crate that keeps its cause, never a `String`; and a
`Result` dropped with `let _ =` says why. DNS's loopback far end dropped
both carriers' `join()` unread (`dns/src/loopback.rs`, `far_end`), so a
carrier that panicked passed its round.

## 651. Memory reserved on a Party's word before its bytes arrived — **Resolved**

*Resolved 2026-12-09* (the transport redo), problem 344's kind, under
`module/core/capability/transport`: MQTT, NATS and Redis Streams read a
claimed length as its bytes arrive, through `net::read::exact`; DICOM
gathers a command set within `net::MAX_BODY`, `ceiling::within`
(`dicom/src/data_set.rs`, line 97); Google Pub/Sub holds an outgoing
Message to its 10 MiB ceiling before it gathers it, as aws-sns, aws-sqs
and aws-kinesis do; Kafka's session reserves nothing for the count a
client names. This narrows problem 345.

Found 2026-12-09 by the transport redo:

- MQTT's packet (`mqtt/src/packet.rs`), NATS's wire (`nats/src/wire.rs`)
  and Redis Streams' RESP (`redis-streams/src/resp.rs`) reserved a peer's
  claimed length, up to `net::MAX_BODY`, before a byte of it arrived.
- DICOM gathered a command set across PDUs with no ceiling
  (`dicom/src/data_set.rs:98`; problem 345).
- Google Pub/Sub's `send_from` gathered the whole Message before it
  checked its 10 MiB ceiling (`google-pub-sub/src/lib.rs:295` to `:300`),
  so an oversized one was held in full to be refused.
- Kafka's session took `Vec::with_capacity(count)` from the topic count a
  client sent (`kafka/src/session/log.rs`).

## 652. A value read or written as another, without a word — **Resolved**

*Resolved 2026-12-09* (the transport redo): each is read or written as its
protocol says, or refused in words, under
`module/core/capability/transport`; held by `uptime_wraps_as_time_ticks_do`
(`snmp/src/lib.rs`), `a_sample_is_whole_only_when_each_fragment_arrived`
(`dds/src/rtps.rs`), and in the other leaves by a test of each where one
fits. A setting out of range is refused as an error no second attempt
passes, and EtherNet/IP answers an instance past 255 with *path
destination unknown*. This narrows problem 346.

Found 2026-12-09 by the transport redo:

- ISO-TP read a first frame of one byte as a length of its first byte's
  low nibble times 256 (`iso-tp/src/frame.rs`).
- J1939's and ISO-TP's settings out of range were read as 0 or saturated
  (`j1939/src/configured.rs`, `iso-tp/src/configured.rs`), and Kafka's
  configured partition past an INT32 became partition 0
  (`kafka/src/lib.rs`, `unwrap_or(0)`).
- EtherNet/IP served an instance over 255 from the wire as assembly 255
  (`ethernet-ip/src/adapter.rs`, `explicit`).
- SMB's parsers read a field past the end as zero, so a short `WRITE`
  response read as *wrote 0*.
- AS4 stripped `cid:` from a reference again and again
  (`as4/src/envelope.rs:189`, `trim_start_matches`), where a `cid:` URL
  names one content id (RFC 2392).
- IO-Link put an address unmasked, a public field, over its channel and
  read bits (`io-link/src/m_sequence.rs:157`, `MasterMessage::encode`).
- DDS counted a sample's bytes, not its fragments, so a repeated fragment
  counted twice and completed a sample with a hole of zeros
  (`dds/src/rtps.rs:376`, `Reassembly`; problem 346), and wrote fragment
  number 0, which RTPS never sends, as fragment 1 (`dds/src/rtps.rs:369`,
  `starting.saturating_sub(1)`).
- SNMP wrote its uptime, a `u64`, as TimeTicks (`snmp/src/lib.rs:230`,
  `:353`), so past 2^32 hundredths of a second, 497 days, it was encoded
  over 32 bits, where RFC 2578's TimeTicks wrap modulo 2^32.

## 653. A secret printed in a Debug form, or compared in time that tells it — **Resolved**

*Resolved 2026-12-09* (the transport redo), problem 381's kind: LoRaWAN's
session keys and ActiveMQ's CONNECT passcode are shown by a `Debug`
written by hand without their value, held by
`a_frame_shown_never_shows_its_passcode`
(`module/core/capability/transport/activemq/src/frame.rs`); DB2's far end
compares a password in constant time, `codec::constant_time::equal`, as
SQL Server's and Oracle's do (`db2/src/admission.rs`).

Found 2026-12-09 by the transport redo:

- LoRaWAN's `Keys` derived `Debug` (`lorawan/src/frame.rs`), printing
  both session keys wherever a `Keys`, a `Device` or an error showed one.
- ActiveMQ's derived `Debug` printed a CONNECT frame's `passcode`
  (`activemq/src/frame.rs`).
- DB2's far end compared passwords with `!=` (`db2/src/admission.rs:62`),
  in time that tells how much of a guess was right.

## 654. A wait that never ended, or a lock that held up other calls — **Resolved**

*Resolved 2026-12-09* (the transport redo), under
`module/core/capability/transport`: a wait on a link checks its deadline
after every frame, matched or not (`dyn Link::awaiting`), so PROFINET's
`identify` and its wait for cycles end at their deadline on a busy link,
held by `a_busy_link_ends_identify_and_a_wait_for_cycles_at_the_deadline`
(`profinet/src/lib.rs`); an Ethernet wait under one microsecond waits
one microsecond; CANopen checks its deadline on another node's frame too;
and the parent's pool lets go of the sessions that can no longer carry an
exchange after its lock is released (`.src/pool.rs`,
`let_go_unusable`), held by
`a_session_let_go_with_a_slow_goodbye_never_holds_up_another_call`.

Found 2026-12-09 by the transport redo:

- PROFINET's `identify` and `cycle_in` waited for good on a busy link
  (`profinet/src/lib.rs`; problem 345).
- An Ethernet wait under one microsecond made a `timeval` of zero, which
  the socket reads as no timeout, and blocked for good
  (`ethernet/src/packet.rs`).
- CANopen let another node's frame pass its deadline test
  (`canopen/src/lib.rs`).
- The parent's pool dropped the sessions it let go while it held its lock
  (`.src/pool.rs:162` to `:167`, `Pool::let_go_unusable`), so a session
  whose drop says goodbye on the wire, a SECS/GEM host's Separate.req,
  held up every other call on the pool.

## 655. A far end listening on every address could not be stopped on Windows — **Resolved**

*Resolved 2026-12-09* (the transport redo): `transport::concurrent::Concurrent`
records the loopback of its listener's family where the listener is on
every address (`reached`), so the wake its stop sends connects where
Windows takes it; held by
`a_listener_on_every_address_is_reached_on_the_loopback`
(`module/core/capability/transport/.src/concurrent.rs`). Dropped, it is
told to stop and not waited on. The System Tests stop their far ends and
wait for them, so the next session binds its port: `FarEnds::stop`
(`test/core/system-test/src/drop_box/far_ends.rs`), `Dropping::end`
(`src/drop_box.rs`), the roll's `leave` (`src/roll.rs`) and the external
far end's session (`src/external/serving.rs`), where before a drop only
told them to stop.

Found 2026-12-09 by the transport redo: `Concurrent` recorded a listener
bound to every address, `0.0.0.0`, as its own address, so its stop's wake
connected to `0.0.0.0`. Windows refuses that connect
(`WSAEADDRNOTAVAIL`), so `Concurrent::stop` on the System Tests' SFTP far
end (`test/core/system-test/src/external/serving.rs`) would have waited
for good. Its `Drop` joined the accepting thread after the wake
(`.src/concurrent.rs`), so a wake that failed left the drop waiting until
another client connected.

## 656. Words from another technology, a wrong answer documented, a test that did not compile — **Resolved**

*Resolved 2026-12-09* (the transport redo), under
`module/core/capability/transport`: Azure Blob's loopback says *a blob*
in *the container* (`azure-blob`, `arrival_identity`); DNP3's
`receive_up_to` names the answer it gives for a refusal
(`dnp3/src/lib.rs`); RabbitMQ's measured tests compile
(`rabbitmq/tests/measured/main.rs`).

Found 2026-12-09 by the transport redo: Azure Blob's loopback said *an
object* in *the bucket*, copied from Google's object storage; DNP3's
`receive_up_to` named the wrong answer for a refusal; RabbitMQ's measured
tests did not compile, their imports and `Login` out of date.

## 620. The estate's PowerShell held defects a read of every file found — **Resolved**

*Resolved 2026-12-09* by the PowerShell redo, which read every PowerShell file
of the estate against `doc/governance/powershell-style.md` (section 5a) and
fixed what it found:

- A run on a test computer built the runtime library and the operator module
  on the computer that started it, 148 minutes on a Windows computer, for an
  audit record nothing sent used; it builds nothing there now (ADR-0052,
  amendment 2026-12-09), held by `test/OperatorModule.Test.ps1`.
- Prerequisites: archive tools read their role, Rust components install
  beside an outdated toolchain, and a failed install is reported as failed.
- Every native call whose exit code is an answer reads it in its own scope;
  `Write-XmipWholeFile` honors `-WhatIf`; a stopped landing reports one error.
- `Get-XmipUserModulePath` read `$home`, which is `$HOME`; `Resolve-XmipSite`
  failed under strict mode; `Write-XmipManifestText` asked nothing before
  writing; `Stop-XmipDetachedRun`, `Stop-XmipTestCluster` and
  `Test-XmipWebPart` caught every error where one was expected, and catch it
  by type.
- Deploy: `EnvironmentDomain` read a refusal as a domain that did not answer,
  `NodeAccess` applied its steps out of order, `MachineSecret` depended on the
  culture, and `Test-NodeRegistered` was written twice.
- Tests: Allocation's null check, Declaration's backtick continuations, and the
  landing test's tree check mocked without the `Stopped` the landing reads,
  beside a fixture here-string never closed.
- Pester 6.3 throughout, its version 5 syntax off (ADR-0021, amendment
  2026-12-09), and the line ratchet emptied.

The landing runs its PowerShell part since: Format Document at the analyzer
the VS Code extension bundles, and the finding check at the latest, split so
the analyzer's race (PowerShell/PSScriptAnalyzer#2229) cannot drop a finding
(`powershell-style.md` section 6). `Invoke-Formatter` 1.24.0 flips the case
of a `-ScriptBlock` in two places on every pass, so no spelling of it stays
formatted; both are splatted.

## 481. Start-XmipTest builds the runtime library here when the tests run on another computer — **Resolved**

*Resolved 2026-12-10* when the PowerShell redo met main: a start whose
tests run on another computer builds nothing here, and that computer builds
the runtime library from the copy sent and records the start itself
(`Start-XmipTest`, `-ComputerName`; ADR-0052, amendment 2026-12-09), as
problem 620 records.

Found 2026-12-10 landing the Firewall and Proxy round. A start built the
runtime library first where a clone had none (`Initialize-XmipRuntimeLibrary`,
called from `Start-XmipTest`), because its audit was written through it; it
did so on the Windows computer even when `-ComputerName` ran every test on
another one, so a quick check of a clone on a Linux test computer built the
whole runtime library on the computer the owner works on.

## 482. A restore treating advisories as errors fails on WinHttpHandler 11.0.0 — **Resolved**

*Resolved 2026-12-10* when the .NET redo met main: `Directory.Packages.props`
pins `System.Net.Http.WinHttpHandler` at 11.0.1, the release that fixes
CVE-2026-133287 (GHSA-8965-ccpx-x224), and transitive pinning holds it
wherever `Microsoft.PowerShell.SDK` 7.7.0 brings 11.0.0;
`Xmip.PowerShell`'s `packages.lock.json` takes 11.0.1.

Found 2026-12-10 landing the Firewall and Proxy round. `Xmip.PowerShell.csproj`
took `System.Net.Http.WinHttpHandler` 11.0.0 through
`Microsoft.PowerShell.SDK` 7.7.0 (`packages.lock.json`), which NuGet's
audit names in advisory NU1902; the module's `Directory.Build.props` treats
every warning as an error, so the restore failed.

## 663. Test-XmipPowerShellFile fails on Windows when given many files — **Resolved**

*Resolved 2026-12-11*: `Invoke-XmipAnalyzerProcess` sends paths as CLIXML
on standard input instead of encoded command arguments. Its regression
checks a path list longer than 32,767 characters, preserving spaces,
apostrophes and brackets, and receives one finding per path.

Found 2026-12-10 integrating the redo with main: all 251 PowerShell files
under `Xmip/` and `deploy/` exceeded Windows' command-line capacity in
one analyzer call. The whole-estate `Xmip.Internal` launch met the same
limit on 2026-12-11: its encoded script includes every module's name.
`Start-XmipDetachedShell` now encodes a fixed loader which reads its
script from a temporary file and removes it before execution. Tests hold
a script beyond that limit and cleanup when the process cannot start.

## 483. The tests of what a run says read the computer's own check runs — **Resolved**

*Resolved 2026-12-11*: `test/XmipTest.Test.ps1` gives its fixture layout
a check directory under `$TestDrive`, keeping every other layout value.
All eleven snapshot and ended-roll tests pass beside the computer's
failed Extension check.

Found 2026-12-10 landing the Firewall and Proxy round. The tests under
`What a run says` listed the runs the computer held under
`.local-work/check`, beside their own snapshots, so a finished check run
failed nine of them.

## 665. The Extension check rebuilds the language server an editor holds open — **Resolved**

*Resolved 2026-12-11*: `Build-XmipLanguageServer` builds in the System
Tests' own target directory and still reads the executable's path from
cargo's artifact. The editor's server is left running in the estate's
target directory. `test/ReferenceCheck.Test.ps1` holds the build directory.

Found 2026-12-11 resuming the estate-wide redo. Coverage, Web and Desktop
passed, but the Extension check failed removing
`target/debug/xmip-lsp.exe` while VS Code ran that executable. A test
rebuild must not depend on closing the editor.

## 666. Runtime copy cleanup removes unrelated temporary folders — **Resolved**

*Resolved 2026-12-11*: `NativeRuntime` marks its copied-library folders
while the copy is held open. The Windows sweep removes marked folders,
keeps their marker while a library is held, and tolerates another process
having removed a folder first. Existing unmarked folders are left in place.

Found by the whole-estate Windows verification after the redo: the sweep
took every nonempty temporary folder beginning `xmip-operate`, including
the caller's source copy, a bogus-library fixture and a declaration
fixture. Three Operate tests failed after their files disappeared.
All 147 Operate .NET tests pass with ownership checked; the source-file
tests explicitly hold the caller's files to being kept.

## 667. The C++ Event binding's minimum call expands a Windows macro — **Resolved**

*Resolved 2026-12-11*: `include/xmip_event.hpp` calls `(std::min)(...)`,
so Windows' function-like `min` macro does not expand the standard
library's name. The Windows C++ Event binding builds and all its checks
pass.

Found by the whole-estate Windows verification after the redo: MSVC
reported C2589 at the refusal buffer's length, where `std::min(...)`
followed the Windows headers.

## 128. A topology test of the operator GUI fails under full parallelism — **Resolved**

*Resolved 2026-12-11*: the topology publication test awaits its keyboard
interaction and bUnit assertions asynchronously, leaving workers free to
process the publication and render. Its timeout is unchanged. All 219 GUI
tests pass together, including both publication changes and selection
clearing.

Found 2026-11-24 building Node capabilities: on Windows
`TopologySelectionTest.ASelectedLinkIsReadAgainFromEachPublicationAndClearedOnlyWhenItIsGone`
failed when xUnit ran every test at once, with the old evidence still
shown. It passed alone and with two threads.

## 327. The Desktop's Monitor scrolls itself sideways while it settles — **Resolved**

*Resolved 2026-12-14*: the shared Monitor's stage cards and observation
rows use tracks that can shrink below their contents' intrinsic width.
Long scopes, evidence and counters wrap inside those tracks, and the
filter input can shrink. An 820-pixel view previously grew to 923 pixels;
it now stays within the window. Browser checks at 320, 600, 820 and 1066
pixels found no horizontal page overflow. Replacing the live snapshot
with long unbroken evidence kept the page at horizontal position zero.

Found 2026-12-05 taking the overview's screenshot: the Desktop Monitor at
1600 physical pixels and 150 percent scaling moved sideways while its
publication settled, cutting off the logo, filter label and health line.

## 668. The Topology shrinks its map to make room for its information — **Resolved**

*Resolved 2026-12-14*: the shared Topology starts with a readable drawing
in its own scrollable viewport, with Zoom out, Zoom in and an explicit Fit.
Details open over the drawing without resizing it, automatically when a
line is selected; the legend expands at the foot. The phone retains its
text inspector. All 223 GUI tests pass, including the new view controls,
and browser checks confirm zoom, Fit, details and responsive containment.

The owner reported the operation views' layout on 2026-12-14. At 1066 by
700 pixels, the old diagram was squeezed beside a permanent inspector
and above a full legend; its 860-unit height was drawn in 428 pixels,
making its labels too small to read.

## 669. Operation navigation mixes tasks and personal preferences — **Resolved**

*Resolved 2026-12-14*, after the owner's review: Monitor, DMQ, Topology,
Instances, Subscriptions, Event subscriptions and Reports are direct links.
Reports opens all reports, including Audit, without a catalog submenu.
Administration holds the less frequent tools separately; the cog
contains only personal settings and navigation preferences. View
configuration and Edit cluster distinguished the viewer from the Desktop's
editor, which ADR-0064's amendment of 2026-12-16 has since removed. One shared catalog keeps names, targets and order, with the host's
existing role and platform gates. Saved view orders keep direct links individually.
Disclosure panels support the keyboard, close on selection or outside
press, and fit narrow windows. See ADR-0052's dated navigation amendment.

The owner reported the menu structure as illogical after the operation
views' layout corrections. Administration had been hidden among appearance
preferences. The first proposed grouping hid frequent views behind menus;
the owner rejected that and retained Administration as the useful addition.

## 675. Environment decks and executable firewall crossings have drifted apart — **Resolved**

Resolved 2026-12-20. The owner chose the existing firewall as the source for
the two drawings. Slide 1 of `Xmip-reference-environment.pptx` and slide 7 of
`Xmip-overview_en-US.pptx` now show the two revised inbound connections and
the additional outbound connection for ERP. The editable connectors retain
their links to the machines. All five tests in
`ReferenceEnvironmentFirewall.Test.ps1` passed on Linux. No firewall rule,
machine name or Subscription changed.

## 315. A DNS Send Location over TCP connects for every update — **Resolved**

Found 2026-12-05. A DNS Send Location opened a new connection for each
update even though its two-byte length already separates messages.

Resolved 2026-12-20. The sender uses `Pool::exchange_once` per server
and timeout. It discards a failed connection without repeating a write
whose reply may have been lost. The next update can open a fresh one.
On Windows and Pluto a loopback receiver saw 100 distinct source ports
for 100 sequential updates before this change and one afterward. A second
test drops the reply to an update on a reused connection and verifies
that only the next update reaches the new connection.

## 670. A returning publisher's history is counted as new Monitor traffic — **Resolved**

Found by the 2026-12-16 review. The gatherer merges only publications that
answered (`runtime/src/plane/gather/gathered.rs`, `stated`).
`IOperatorSurface.Stage` sums their cumulative figures before Monitor's
`FigureWatch` calls `FigureFlow.Between`. A disappearing contributor makes
the aggregate fall; its return adds its old history to the next delta.
Checking only for falling counters does not protect the returning edge.

Reproduced through the real shared calculation at one-second intervals:
A advances 100,110,120 and B advances 1000,1010,1020, but B's middle
publication is unavailable. Observed totals are 1100,110,1140. The return
is reported as 1030 Streams/s while the two publishers advance at 20/s.
The reproduction uses constructed observations, not invented Reference Environment traffic.

Progress 2026-12-19. Monitor now checks contributor scopes per counter before
calculating a stage rate. A scope joining, leaving or resetting makes the affected
interval unavailable. The next comparable publication resumes the rate.
`FigureFlowTest.ReturningHistoryAndMaskedResetsAreNeverNewThroughput` covers the
reproduction above.

Resolved 2026-12-20. Each runtime publishes its counter start time.
Monitor and PowerShell check the contributing node lifetimes, including
for cluster failures. A replacement with higher totals invalidates one
interval, leaving unaffected measurements available. The Surface and GUI
tests cover a missed publication, a return and a restart without a gap.
The guarantee requires updated publishers. Source timing across Monitor
and Topology remains under problem 63.

## 671. A retry backlog is displayed as a retry-attempt rate — **Resolved**

Found by the 2026-12-16 review. `running/publication/drawn.rs` publishes
`PortFigures.waiting` as `Counted::Retrying`. This is a current queue level.
`Xmip.Surface.FigureFlow.Between` differentiates it as though it were a
cumulative event counter, and Monitor displays the result as retrying/s.
Ten still-waiting retries therefore read as zero per second; a drain from
ten to nine gives an unknown rate instead of saying nine remain.

Progress 2026-12-19. Monitor and the PowerShell prompt show the published
queue depth directly, including on the first observation. `FigureFlow.Between`
no longer differentiates that gauge. The tests cover growing, unchanged,
draining and empty queues.

Resolved 2026-12-20. Send Ports count actual retry passes and successes
separately. Monitor and the prompt show their rates alongside pending
work and the oldest observed backoff. Age remains unavailable where
the local timers cannot account for the queue. See the observability
model, section 6. Ledger tests cover retry disabled, a waiting Message,
successful redelivery and a restart with tries retained in Storage.
The Monitor test checks the displayed values and a sender restart.

## 694. Receivers can see a Stream again during recovery under load — **Resolved**

Resolved 2026-12-23 for the System Tests and File destinations with
Journey receipts. A Party could act twice on a dispatch advice
even when Operations showed no unfinished Journeys.

The [business recovery test](../../test/core/system-test/processes/README.md)
on Pluto recorded 3,945 receipts for 3,943 expected in the Common
Recommended Environment. Dispatch
advices to Party-A had at least 90 completed Send Journeys for 89 expected.
MRE recorded 4,208 receipts for 4,201 expected, including a repeated
`order-13-52.edi`, although every Send Port's completed count matched.
These runs included several interruptions. They do not isolate which
event caused a repeat.

Pluto traced an MRE repeat of `order-2-45.edi` to TX2. The same Journey
was sent before and after a restart. Its first completion write lost
contact with Storage. Pending confirmations now survive a restart on the
same data (runtime model section 15). The File destination stays unchanged.
An ordered, polled Location now uses its retry backoff after a failed
carry. Returning the input to the folder was waking its own file watch
and causing over a thousand claims of some inputs during one outage.

In a forced SRE run on Pluto one process lost its completion write and
a different process recovered the confirmation for the same Journey.
All 2,997 external receipts matched. A later MRE run still had 6,519
receipts for 6,514 expected and one failed Journey. Two starts of RX1
claimed eight of the same inputs, including the repeated `order-1-2155.edi`.
A receipt for the first Send cannot guard a fresh publication of that input.
An isolated SRE test interrupted acknowledgement of one accepted input.
The next restart returned the file and produced 47 receipts for 46 expected.

File Receive now reserves a Message ID in the temporary claim (ADR-0024,
2026-12-23). A restart checks Storage before returning the input. On Pluto
the forced SRE acknowledgement failure then gave 46 receipts for 46 after
blackout and 680 for 680 after sustained traffic. The Common Recommended
Environment completed 5,051
Send Journeys with matching receipts over 96 seconds of sustained traffic
and the recovery checkpoints. A 12-second trial of it missed Lot Release
progress and did not hit the order filename trigger. Interrupting the
first claimed input regardless of name caught a dispatch advice on RX1.
The 48-second run finished with 2,959 matching receipts and 248 completed
business Instances across all nine scenarios.

In a separate MRE run the interrupted
claim for `order-13-16.edi` was present on RX5 before blackout and gone
after recovery. Pluto logged one Send for that file, 877 distinct Journey
keys and 877 receipts.

In MRE the Ledger recorded 6,733 completed Send Journeys and 325 completed
business Instances. The receivers counted 6,734 files. EXTRX7 saw
`order-7-84.edi` twice. Pluto reproduced the gap by pausing TX5 immediately
after the file rename and before completion, then interrupting the cluster.
The next TX5 process sent the same Message on the same Journey. The plain
drop produced 2,341 external receipts for 2,340 completed Send Journeys.

The generated File Send bindings now select `receipts = "journey"`
(ADR-0024). The same forced interruption produced 6,008 Send attempts,
6,006 Journey keys, 6,006 delivery proofs and 6,006 raw external receipts.
Both TX5 processes attempted the affected Journey. EXTRX7 took the file
once. All 312 business Instances completed. The receiver still counts
every arrival and reports a repeat as a failure.

A separate run of the regular service on Pluto completed 3,943 Send
Journeys with 3,943 proofs and 3,943 external receipts. All 201 business
Instances finished. Both runs covered a worker restart, primary loss,
blackout and a further Storage handover during sustained traffic.

This covers a shared receipt directory maintained through retries.
Independent destinations and plain file drops remain at-least-once
under the delivery contract in runtime model section 15.

The review of 2026-12-25 found what was still missing when this was resolved
on 2026-12-23, and corrected it (ADR-0024, amendment 2026-12-25). A
Publication whose reply was lost gave its claim back at once, so the file was
received again. A step that makes a new Message, Promote, Transform or
Demote, published under an ID of its own, so the ID reserved in the claim
read as never published. The claim now goes back only once the Ledger says
the reserved Message was not published, and the Ledger keeps that ID as a key
naming the Message published for it. One interval remains: a reply lost while
the Publication still waits in the Ledger's queue can be answered *not
published* before it lands.

## 385. A Message resumed in its sequence can wait forever — **Resolved**

A failed send with `on_failure = "skip"` gave up its sequence place.
Resume moved the Message in the Send Port queue alone. A different
sender could wait for a place the Message no longer held. The original
sender could still remember the Message at the head.

Resume now restores the released places at the ends of their sequences
in the write that reactivates the Journey. Each sender checks the new
position against the Ledger. A changed key leaves the Message failed
for the operator to resolve.

The Ledger tests in `module/platform/runtime/tests/ledger/message_act/skipped.rs`
hold order 2 in flight, resume order 1, then publish order 3. They check
the stored order and delivery order on the original node and in a new
process on another node. Both cases reproduced the missing place before
the fix. A third test changes the sequence and checks refusal and Dismiss.

## 200. A Journey resumed after its turn failed on a timer is written Active — **Resolved**

A refused or panicked timer turn now records the event on its Journey
even if the Instance did not change. Resume restores Waiting and makes
the timer due in the same Ledger write. The replacement worker handles
the deadline once. Existing failed Instances still use their history.

## 201. A resumed Journey goes to the end of its Work Process's queue — **Resolved**

Resume keeps the original queue position. Queue order alone still let
a second worker start an order from its delivery. Where no failed
Instance or configured sequence orders the turns, the resumed arrival
reserves its keys in the Ledger until its turn commits or it is dismissed.
Other customers continue.

The tests for both problems in
`module/platform/runtime/tests/ledger/work_resume.rs` kill a worker
after Resume and reopen its Ledger. They check the deadline history,
the ordered and delivered quantities and progress on an unrelated key
while another worker holds the resumed order.

## 431. Receive format and Contract checks before publication — **Resolved**

After identity checks, Receive checks a supplied media type for syntax and
ambiguity. The declaration is metadata. A valid header never selects a
validator, even if a matching technology is linked. Without a configured
content step, Xmip carries the original bytes. A malformed declaration
or a failed configured check causes an audited refusal before publication.

Every assigned Contract applies even to Raw input. The Location checks
the external format and the Port checks its shared format. Contracts check
structure and values. A Work Process can consult another system when a
decision depends on its current records.

`module/platform/runtime/tests/running/acceptance.rs` exercises a signed
HTTP Receive Location at all three processing depths with a TCP destination.
It checks each reply, the delivered bytes and one Audit record per refusal.
The arrival tests cover pushed, detected and scheduled input, both Contract
levels, and a bad child in a batch. Refusal precedes Routing, so no Journey
or DMQ entry is created. The authorized original may remain as evidence
under ADR-0013. Transport acknowledgements retain their own guarantees.
