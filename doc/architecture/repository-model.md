# Xmip repository model

Why the estate is shaped the way it is.

`architecture.toml` is the answer to **what** the estate contains. It is
generated from, and reconciled against, the live repositories, and any document
that lists repositories is a second source of truth that will be wrong within a
week. This document holds only what the manifest cannot: the reasoning.

## 1. Classification

Six architectural domains hold Xmip, and `Example` holds what shows how a
module is built on it (ADR-0016, amendment 2026-11-28); `architecture.toml`'s
`[classification]` names them. The domain
**explains** a repository and does not **name** it —
`xmip-core-transport-ftp`, never `xmip-technology-transport-ftp`, per
ADR-0011.

It does place it on disk, and that is not a contradiction. The name is one
thing, the navigable tree is another: `Sync-XmipEstate -Compose` mounts a module
at `module/<domain>/<leaf>` when it starts a node and at
`module/<provider>/<domain>/<leaf>` otherwise, so `xmip-core-journey` appears at
`module/foundation/journey` and `xmip-core-transport` at
`module/core/capability/transport`. Section 7 has the shape.

**A leaf is not unique across the estate, and does not need to be.** The estate
declares `file` four times — under transport, audit, retain and archive — and
`sql` and `party` four times each. They do not collide because **a depth-three
module mounts inside its parent capability's repository, not inside Xmip**:

```text
xmip-core-transport-file  ->  module/file   a submodule of xmip-core-transport
xmip-core-audit-file      ->  module/file   a submodule of xmip-core-audit
```

Two paths in two repositories. The leaf namespace is per-parent, so it is the
parent that makes it unique, and a parent has no two children with one name.
The property is invisible from the tree, so `Sync-XmipEstate.Test.ps1`
asserts that no two repositories resolve to one mount: the next name that
would break it fails a test rather than a clone.

That layout is for human navigation. Cargo dependencies define the technical
graph, and **no runtime behavior reads a folder name**. Two tests do —
`Rust.Style.Test.ps1` takes a file's crate from its path, and the mount test
above — because both are about names and have nothing else to read.

| Domain | What it holds | Examples |
| --- | --- | --- |
| **Foundation** | things Xmip *is* | `xmip-core`, `xmip-core-abi`, `xmip-core-stream`, `xmip-core-message`, `xmip-core-context`, `xmip-core-journey`, `xmip-core-node`, `xmip-core-party`, `xmip-core-event` |
| **Library** | what capabilities are built out of: the estate's own third-party code, holding no noun of Xmip's (ADR-0058, amendment 2026-11-13) | `xmip-core-library-tls`, `xmip-core-library-net`, `xmip-core-library-codec` |
| **Capability** | things Xmip *does* | `xmip-core-receive`, `xmip-core-send`, `xmip-core-transport`, `xmip-core-logic`, `xmip-core-prepare`, `xmip-core-identity`, `xmip-core-contract`, `xmip-core-path`, `xmip-core-expression`, `xmip-core-assign`, `xmip-core-transform`, `xmip-core-route`, `xmip-core-process`, `xmip-core-resilience`, `xmip-core-sdk` |
| **Technology** | how a capability is implemented | `xmip-core-transport-ftp`, `xmip-core-path-xpath` |
| **Operation** | running and governing Xmip | audit, observe, report, archive, CLI, PowerShell, GUI |
| **Platform** | what a running node needs to keep the rest alive | `xmip-core-runtime`, `xmip-core-configure`, `xmip-core-persist`, `xmip-core-cluster` |
| **Example** | what shows how a module is built on Xmip, and is no part of it (section 7) | `xmip-core-contract-c_cpp`, `xmip-core-contract-go`, `xmip-core-contract-java`, `xmip-core-contract-python` |

**The test between Foundation and Platform is the lifecycle** (ADR-0058).
Foundation is what Xmip *is* — a noun that is true of a Message, a Journey or
a Node whether or not anything is running, and that a reader can understand
without knowing a node exists. Platform is what a running node needs to keep
those nouns alive — something that is started, supervised and stopped, and
whose subject is the node rather than the traffic. `xmip-core-persist` is
Platform because a store is opened and closed; `xmip-core-journey` is
Foundation because a Journey's state is true of the Journey.

**The test between Capability and Operation is the message path.** If a
Message waits for it, it is a Capability. `xmip-core-retain` is one:
`disposition.rs` calls it at a gate — *"Stream, by xmip-core-retain"* when
Message creation is refused, *"Message, by xmip-core-retain"* when validation
fails — so nothing proceeds until retention has taken it.

`audit`, `observe` and `report` stay in Operation because ADR-0014 clause 4
says observation never sits in the message path. `archive` stays too: it moves
*already-retained* data on a schedule, and no Message waits for it.

`xmip-core-resilience` is a Capability by both tests at once. A Message waits
for a retry and for a timeout — the guard runs inside the attempt, and nothing
proceeds until it decides (ADR-0048) — so the message-path test makes it a
Capability; nothing starts, supervises or stops it, so the lifecycle test
keeps it out of Platform.

Resilience owns six guard crates and Route owns seven routing source
crates (ADR-0048, ADR-0046 and ADR-0016, amendments of 2026-12-20).
Each of these child crates declares
`inParentRepository = true`. Module selection, dependencies and tests use
the individual package names. Git operations use the parent once.

Promote, Assign and Demote declare `hostedBy = "xmip-core-context-operation"`.
This Capability repository has the role `crate-group` and an explicit
mount. Each peer lives under its own name (`promote`, `assign`, `demote`).
The repository has no root package. Verify all three before publishing
the single Git revision. Foundation owns the context model.

For an existing checkout, save any local work first. Before pulling the
new composition, run the first command below from the estate root. Then
pull and initialise the new mount. A fresh recursive clone needs no migration.

```sh
git submodule deinit -- module/core/capability/assign module/core/capability/demote module/core/capability/promote
git pull --ff-only
git submodule update --init --recursive
```

Path keeps the engine and six base languages in `xmip-core-path`.
Dot, Index, JSON Pointer, JSONPath, Regex and XPath share the parent's
revision. FHIRPath, EDI and HL7 v2 remain independent repositories with
their own pins. Industry bodies maintain their specifications, so each
implementation can follow its own release schedule (ADR-0016).

### Updating an existing Resilience, Route or Path checkout

A fresh recursive checkout needs no special handling. Before updating an
older checkout, save any local work in the child repositories and back up
ignored files you need. For each capability that still has the old nested
submodules, run the matching command from its directory.

- In Resilience, run
  `git submodule deinit -- bulkhead circuit-breaker fallback rate-limit retry timeout`.
- In Route, run
  `git submodule deinit -- content context contract header metadata party regex`.
- In Path, run
  `git submodule deinit -- dot index json-pointer jsonpath regex xpath`.
  Leave FHIRPath, EDI and HL7 v2 initialized.

If Git refuses, resolve local changes before continuing. From the Xmip root,
update main and run `git submodule update --init --recursive`. To revisit an
older revision, use a separate recursive checkout. Historical pins still
refer to the original child repositories.

`xmip-core-cluster` is Platform, by the lifecycle test: it runs the sync
plane — the listener,
the link to each member, the following of who they are — which is started,
supervised and stopped, and whose subject is the node (the owner,
2026-11-07; ADR-0058, amendment 2026-11-13), behind its default feature
`sync`. Event delivery is its feature `delivery`, which `sync` includes:
the hub, its subscribers and their gate, an operator's acts, the forwarder
and the Event link's conversation are started, held and stopped for a node,
and they take the audit, identity, observe and resilience crates that
Foundation may not (ADR-0058 clause 3; ADR-0065, amendment 2026-11-13).
`event` keeps what an Event is — the Event, its taxonomy, its filter and
its wire form — and depends on Foundation and Library alone. The
cluster's pure part — the members, placement, the one rotation and the
plane's timing — opens nothing, and `configure` and `persist` take it with
`default-features = false`.

`xmip-core-sdk` is a Capability, by the message-path test asked first
(ADR-0058 clause 4; ADR-0058 and ADR-0061, amendments 2026-11-13). Its
simulated media are not only what a module is tested on: every CAN
technology opens its bus on `sdk::broadcast` where the build has no kernel
CAN interface, and HART its `loopback` line on `sdk::serial`, so a Message
waits for them. It mounts at `sdk/`, which its manifest entry declares, so
the domain does not compute its place (ADR-0061 decision 3), and its
dependency on `xmip-core-transport`, whose `Line` a simulated bus is, is a
Capability's on a Capability.

Every Technology repository is a direct child of exactly one parent
repository: a Capability's, or the Foundation, Library, Operation or Platform
module it implements — `xmip-core-message-json`, `xmip-core-library-tls`,
`xmip-core-audit-file`, `xmip-core-persist-rocksdb`. That is what makes the
name computable from the tree, and the tree computable from the name.

Report-specific collection and probing belong to each Report's technology
repository beneath `xmip-core-report`; the shared capability supplies its
contracts and answer shapes. The combined Firewall & Proxy collector lives
in `xmip-core-report-firewall`, using the existing firewall and proxy
capabilities. Operator surfaces schedule and present reports, without
implementing their collection (ADR-0072, amendment 2026-12-15).

Two things are not repositories. **Service and Host are not separate
platform repositories** — ADR-0018 folded both into `xmip-core-runtime`, which
already owns `ExecutionTree`, `HostServicePlan` and `HostBitness`; ten
kilobytes that always change together do not need three repositories, three CI
pipelines and three submodule mounts. **Tracking is not an Operation
repository** — it is Audit under BizTalk vocabulary, and ADR-0014 names four
observation capabilities where a fifth would contradict it.

## 2. Naming

ADR-0011 governs. A module is a noun, in the shortest singular form, and what it
does is a feature of it, named by the verb (amendment 2026-12-30; those still
named by a verb, such as `prepare` and `route`, keep it until the owner has ruled
on each). A technology has its recognized standard name, normalized to lowercase
and hyphenated. No file extensions, no informal abbreviations where a
standard name exists.

The path in `architecture.toml` **is** the name. Dots become hyphens and
nothing else happens:

```toml
[xmip.core.transport.ftp]   ->   xmip-core-transport-ftp
[xmip.core.path.xpath]      ->   xmip-core-path-xpath
```

`handler` is not a repository-name segment. It remains correct as the name of
the runtime role — a Module declares Handlers — and the repository that ships
the FTP Handler is `xmip-core-transport-ftp`. These two rules are constantly
misread as if they were one rule contradicting itself.

### The grammar of a name

The whole namespace as one tree — the grammar, not the inventory.

```text
xmip
│
├── Xmip                                   the platform itself — outside the pattern
├── .github                                organization defaults — outside the pattern
│
├── xmip-<single token>                    PLATFORM LEVEL
│   └── xmip-core                          foundation contracts, identifiers, shared types
│                                          no provider, implements nothing
│
├── xmip-template-<language>               scaffolding, one per language a module
│                                          can be written in — rust, dotnet
│
└── xmip-<provider>-<module>[-<standard>]  THE MODULE NAMESPACE
    │
    ├── provider = core ─────────────────  Xmip ships, hosts and supports it
    │   │
    │   ├── <module>                       xmip-core-path            the module itself
    │   │
    │   └── <module>-<standard>            xmip-core-path-xpath      Xmip's implementation
    │
    └── provider = anyone else ──────────  their license, their support, no approval needed
        │
        ├── surface module                 xmip-<provider>-abi
        │   (abi, cli, powershell)         xmip-<provider>-cli
        │                                  nothing external to name — stops here
        │
        └── standard-keyed module          xmip-saxon-transform-xslt
            (everything else)              xmip-bosch-transport-can-bus
                                           standard is REQUIRED
```

Two things the tree states that prose keeps losing. A provider's surface
modules stop at the module because there is no external standard to name —
ADR-0012 clause 11. Everyone else's modules *must* carry the standard, because
`xmip-<provider>-transform` claims a capability while
`xmip-<provider>-transform-xslt`
claims an implementation of something nameable, and only the second can be
held to anything.

## 3. Maturity

Repository existence is independent of implementation maturity. The manifest
uses three words today — `planned`, `reserved`, for a repository that is named
and nothing more, and `scaffolded` — and a repository that is gone is simply
not declared. The full vocabulary the estate module validates, from `planned`
through `supported`, is declared once in `Xmip/Xmip.psm1`, and what each word
means is defined once in ADR-0060, amendment 2026-09-19.

**Every repository states its own maturity; none is defaulted**, so *nobody
said* never reads as *deliberately reserved*. `test/Sync-XmipEstate.Test.ps1`
fails on a declaration that does not state one.

The complete taxonomy is declared from the beginning. Maturity describes
implementation and support state, not whether the repository belongs in the
architecture. That is why repositories the manifest names may be reserved:
the manifest is the design, and creation follows need. How many are
declared and how many exist is the manifest's answer, and any number written
here would be wrong within a week.

## 4. Dependency rules

The graph must be acyclic, and every dependency points down the layers:
Library, then Foundation, which depends only on Foundation and Library
(ADR-0058 clause 3), then the rest. `test/Layer.Test.ps1` holds both,
over what each mounted repository's build uses, and lists by name the
breaches it found the day it was written, which may only shrink (ADR-0058,
amendment 2026-11-13). Beyond that:

- Foundation must not depend on Technology.
- A Capability must not depend on its own Technology children.
- A Technology repository may depend on its parent Capability.
- Technology sibling dependencies require explicit architectural
  justification, and must be declared in the manifest. AS2 on HTTP and J1939
  on CAN bus are real and are declared; they are not inferred.
- A Capability's or Foundation module's technology depends on another
  module's technology only as a contract technology on the shape technology
  of its own standard, both declaring the `standard` in the manifest, or on
  a Library's: the EDIFACT, X12 and HL7 v2 contracts read their standard's
  head by the shape's one reader. `test/Layer.Test.ps1` holds it, the edges
  standing on 2026-11-15 listed there (ADR-0044, amendment 2026-11-15).
- Operation repositories consume public contracts and events, never implementation
  internals.
- Platform services must not depend on specific technology implementations.
- A third-party backend the estate reads a format through is named by the
  one crate that owns that reading and by no other: `quick-xml` by
  `xmip-core-library-codec`. An engine that evaluates over what is read is
  named by the crates it serves. `test/ThirdParty.Test.ps1` holds the list
  (ADR-0044, amendments 2026-11-13 and 2026-12-29).

The technology tree is a dependency graph, not a directory hierarchy. Transport,
content and Contract stay independent and are composed by configuration:

```text
AS2   depends on HTTP
J1939 depends on CAN bus
SOAP  request/response logic uses HTTP
FHIR  instances may travel over HTTP, FILE or any other transport
JSON  instances may travel over HTTP, FILE, FTP, MQ or any other transport
```

Presenting a secret or an identity is security functionality, not a transport
technology. That distinction is why `xmip-core-identity-kerberos` is not
`xmip-core-transport-kerberos`.

## 5. Boundaries between the capabilities that overlap

Seven capabilities look similar from a distance and are constantly confused:

- `xmip-core-receive` owns Receive Ports, Receive Locations and inbound
  orchestration.
- `xmip-core-send` owns Send Ports, Send Port Groups, Send Locations and outbound
  orchestration.
- `xmip-core-transport` owns direction-neutral transport contracts, per
  ADR-0010. `xmip-core-transport-<technology>` implements one technology and
  declares whether it can receive, send or both.
- `xmip-core-message-<representation>` implements serialization,
  deserialization and materialization.
- `xmip-core-contract-<technology>` implements Contract implication or
  evaluation.
- `xmip-core-path-<language>` implements an addressing language.
- `xmip-core-logic-<technology>` implements method and operation semantics:
  SOAP, HTTP API, gRPC.

`xmip-core-contract` does not own representation parsing, serialization or Path
execution. Representation implementations materialize or serialize content.
Path implementations address materialized content. Contract implementations
evaluate the applicable Stream, Message or materialized structure without
absorbing either of the other two.

### Split on a base protocol, not on a resemblance

A repository is a protocol. **Depend on another protocol only where that other
protocol independently exists and more than one thing builds on it.**

TCP qualifies: HTTP, FTP, MLLP, AMQP and SMTP all sit on it, and it was
specified, implemented and standardized without reference to any of them. So do
UDP, HTTP and CAN bus. Those dependencies are real: the sockets every network
transport opens are the Library's, `xmip-core-library-net`, and a transport
built on another declares it — AS2, AS4 and WebDAV on HTTP, DDS on UDP,
CANopen and J1939 on CAN bus.

What does not qualify is a layer extracted because two protocols resemble each
other. Modbus RTU and Modbus TCP share function codes — but there is no
standalone Modbus application layer that anyone specifies or implements on its
own, and nothing outside Modbus would ever consume one. The same is true of
DICOM's DIMSE, of BACnet's services, and of most industrial protocols, which
are internally layered without any of those layers being reusable.

**Extracting a shared layer that only one family consumes is code reuse wearing
architecture's clothes.** It buys a saving for exactly one consumer and pays a
repository, a release cadence, a version-negotiation surface and a boundary to
maintain. ADR-0012 rejected per-module ABIs on the same arithmetic.

The consequence when two things genuinely diverge: they become **sibling
protocols, not one protocol plus an extracted core.** If DICOMweb is wanted, it
is `xmip-core-transport-dicomweb` depending on `xmip-core-transport-http` — a
separate protocol that happens to speak HTTP, which is what it actually is. If
Modbus RTU and Modbus TCP ever need separating, they separate into two
protocols, neither of them a base for the other.

`xmip-core-logic-*` is not a counterexample. A Logic repository exists where the
operation model is genuinely portable across wires that were not designed for
it — HTTP APIs over HTTP/1.1, /2 and /3; Matter over Thread, Wi-Fi or Ethernet.
That is a different situation from one protocol being tidy inside itself.

Recorded 2026-08-26. The assistant proposed splitting DICOM, Modbus and BACnet
into transport and logic pairs on the test *"the same operations appear over
more than one wire"*. The owner rejected it: that test asks whether reuse is
possible, not whether a base protocol exists, and the two are not the same
question.

### What a Stream carries does not decide which capability moves it

A transport moves Streams. **The subject matter of those Streams is a message
and contract concern, never a transport one.**

`xmip-core-transport-modbus` carries device register values.
`xmip-core-transport-dhcp` carries address leases.
`xmip-core-transport-mdns` carries service announcements. None of them carries
an invoice, and all three are transports, because moving the bytes is the same
job regardless of what the bytes mean.

This is worth stating because the wrong instinct is strong and sounds
principled: *"nobody receives a business message over DHCP, so DHCP is not a
transport."* The premise smuggles in that a Message must be a business
document. It need not. On an industrial edge node, *a new device appeared with
this vendor class* is the event the estate exists to react to — and it arrives
as a Stream over a transport, like everything else.

The test is mechanical: **does it move bytes between Xmip and an endpoint?**
If yes, it is a transport, and what those bytes mean is decided further along
by the representation, Contract and Path technologies.

Recorded 2026-08-26 after the assistant argued the wrong way on it, and the
owner overruled. The reasoning is here rather than in the commit message
because the same instinct will recur every time a protocol arrives whose
payload is not obviously business data.

There is a real distinction nearby, and it is not this one: a runtime that
*uses* a discovery protocol to locate an endpoint and bind a Receive Location
to it is doing self-configuration, not transport. Same protocol, different
feature. See `doc/planning/open-problems.md`, problem 16.

## 5b. What a technology repository implements

A technology repository implements somebody else's specification, and the
manifest says which:

```toml
[xmip.core.transport.tcp]
specification = "IETF RFC 9293"

[xmip.core.transport.http]
specification = "IETF RFC 9110; HTTP/1.1 (RFC 9112) and HTTP/2 (RFC 9113, HPACK RFC 7541) built, HTTP/3 (RFC 9114) open problem 30"
```

It sits beside `dependency` because it answers the neighboring question. The
dependency says what a technology is built on; the specification says which
standard it is — which HTTP.
Together they are what somebody picking up an unimplemented repository needs
before they write a line — and the alternative is that each implementer decides
privately which document they are working from, which is how two transports end
up disagreeing about framing.

**Compliance is claimed only after conformance evidence exists.** Naming a
specification here is a statement of intent, not a claim of conformance. The
distinction matters because integration buyers read compliance claims as
warranties, and a half-implemented RFC that says it implements the RFC is worse
than one that says nothing.

Most repositories have no `specification`, and that is correct: a capability
implements a Xmip contract rather than an external standard, and vendor
technologies have documentation rather than specifications. The field is for
where a normative external document exists.

## 6. Crates

Every Rust repository has one primary crate whose Cargo package name matches
the repository name. The first-party provider segment remains part of that
package identity:

```text
xmip-core-message     repository and Cargo package
xmip-core-transport   repository and Cargo package
```

A dependent crate may use a shorter local dependency key without changing the
package identity. The key is the root's: an estate crate depends on another
by path, its working tree, through the root `Cargo.toml`'s
`[workspace.dependencies]`, whose entry names the package and its mount
(ADR-0005, amendment 2026-11-28):

```toml
# The root's Cargo.toml.
[workspace.dependencies]
xmip-message = { package = "xmip-core-message", path = "module/foundation/message" }

# The dependent crate's.
[dependencies]
xmip-message = { workspace = true }
```

Beside `workspace = true` the dependent crate says only what is its own:
`features`, `optional` and `default-features = false`. One key names one
package. `Sync-XmipEstate -Cargo` writes the root's entries from the
members: a key the root does not hold yet is written once in the crate's
repository form, `xmip-message = { package = "xmip-core-message", git =
"https://github.com/xmip-io/xmip-core-message" }`, and the run writes
the entry at the crate's mount and turns the line into `{ workspace = true
}`. No member is left naming a git source (`test/Sync-XmipEstate.Test.ps1`).

That keeps imports readable while repository, package, diagnostics and release
metadata still name the same owned component. The manifest's
`primaryCrateMatchesRepository = true` rule is therefore literal; there is no
first-party naming exception.

Repositories whose declared `primaryLanguage` is not Rust do not invent a
Cargo package. ADR-0014 clause 14 governs those surfaces:
`xmip-core-gui` is .NET 11 and `xmip-core-powershell` is PowerShell. The
command line, `xmip-core-cli`, is Rust on the runtime's traits and is a
Cargo package (ADR-0014, amendments 2026-10-12 and 2026-11-17).

Platform foundation stays together while the architecture is settling.
Loadable modules can separate later precisely because they depend on published
contracts rather than on internal implementation — that is what ADR-0012's C
ABI buys, and the reason to pay for it.

## 7. Composition

ADR-0016 governs, and `Sync-XmipEstate -Compose` performs it. **The filesystem
hierarchy and the submodules are one thing** — wiring the submodules is what
produces the tree, and `git clone --recursive` reproduces it for everyone else.

Two levels. Depth two mounts under `Xmip`: what starts a node by its domain
alone, everything else by its provider and then its domain — provider before
purpose (the owner, 2026-09-23):

```text
Xmip/
├── sdk/                      the home for developers: what a module is built, tested
│                             and tried with, simulators and emulators first
│                             (ADR-0061)
├── example/                  what shows a module built on Xmip, no part of it
│   └── contract-c_cpp   contract-go   contract-java   contract-python
├── module/
│   ├── foundation/           what starts a node, no provider
│   │   ├── core   abi   stream   message   context   journey
│   │   └── node   party   event
│   ├── platform/             what starts a node, no provider
│   │   └── runtime   configure   persist   cluster
│   └── core/                 the provider core: everything else it ships
│       ├── library/
│       │   ├── asn1   codec   file   jose   mariadb   net
│       │   └── ntlm   postgresql   sql   ssh   tls
│       ├── capability/
│       │   ├── receive   send   transport   logic   prepare   identity
│       │   ├── contract   path   expression   assign
│       │   ├── promote   demote   transform   route   process   retain   resilience
│       │   └── secret   schedule   migrate   provision   unit
│       └── operation/
│           ├── audit   observe   report   archive   diagnose
│           └── cli   powershell   gui   operate   declaration
├── test/
│   └── core/
│       ├── system-test       the Xmip System Tests, ADR-0028
│       └── module            an external module the runtime's loader is tested against
└── template/
    ├── rust     what a Rust module repository is generated from
    └── dotnet   what a .NET one is
```

The manifest wins where the drawing differs: `Sync-XmipEstate -Compose`
mounts what the manifest declares, at the provider and domain the manifest
gives it, and a drawing rots as clause 5 of ADR-0020 predicts. The owner,
2026-11-28: *Mount the rest, they should have code*, and *If a repo is a
sample it should be mounted under Xmip/example* (ADR-0058 and ADR-0016,
amendments 2026-11-28).

**What starts Xmip carries no provider; everything else does, provider
before purpose.** The owner, 2026-09-23, reading the estate map: *there is no
room for third parties*. The System Tests were `xmip-test-system-test` at
`test/system-test`, which put `test` in the provider's place — the second
segment of a name, where `core` belongs — and left a second provider nowhere to
stand. His rule, the same day: *what is needed to start Xmip on a node does not
need to be mounted with provider; everything else has to be* — and then
*provider before purpose*, so it is `module/core/capability/transport`, never
`module/capability/core/transport`. The two were read as one rule for a day
and `foundation` and `platform` moved under `core`; the owner, 2026-09-24: *Do
you think core is not needed to start Xmip?* They hold together:

```text
xmip-core                        ->  module/foundation/core
xmip-core-runtime                ->  module/platform/runtime
xmip-core-transport              ->  module/core/capability/transport
xmip-core-test-system-test        ->  test/core/system-test
xmip-<provider>-transport        ->  module/<provider>/capability/transport
xmip-<provider>-transport-kafka  ->  kafka, inside that
xmip-<provider>-test-system-test  ->  test/<provider>/system-test
```

`Get-XmipMountPath` computes it, and `test/Sync-XmipEstate.Test.ps1` holds it
to that.

**A folder says a module's purpose, never its language.** The owner,
2026-11-17: *Do it, so folders per purpose.* `module/core/operation` holds
what operates Xmip in Rust and .NET alike — xmip-core-operate's exports and
its surface library, audit, observe, the command line — and a repository's
language is its own `primaryLanguage` in `architecture.toml` (ADR-0058,
amendment 2026-11-17).

**This tree is where things mount, and it is two levels deep.** The estate is
larger than that: no technology appears above. [`estate-map.md`](estate-map.md)
is the whole of it — every declared repository, grouped by domain and under the
repository that hosts it, with its maturity and whether it is composed in this
working tree. It is generated by `New-XmipEstateMap` from `architecture.toml`
and the `.gitmodules` files, which is why it does not rot the way a drawing
does (ADR-0060; ADR-0020 clause 5).

**The templates are submodules of the estate, not neighbors of it**, so
cloning the estate gets them and a rename cannot break repository creation
unnoticed. Under `template/` they are surveyed by `Get-XmipStatus`, landed by
`Publish-XmipChange` and measured by the Rust style rule like anything else.

They are **not** under `module/`: `module/` is what a provider ships, and a
template belongs to no provider — its name has none, `xmip-template-rust` —
and is never loaded by anything. `crate.template` in
`architecture.toml` names them by `owner/name` for the GitHub API; the path is
`template/<language>`.

**The examples are not under `module/` either.** An example shows how a
module is built on Xmip in a language Xmip itself does not run, and no part of
Xmip links, loads or builds it. Its domain in `architecture.toml` is
`Example`, and by that domain `Get-XmipMountPath` mounts it at
`example/<leaf>`, its name without the provider, beside `module/`, `sdk/` and
`template/`: `xmip-core-contract-go` at `example/contract-go`, owned by no
capability its name begins with. The owner, 2026-11-28: *If a repo is a
sample it should be mounted under Xmip/example, I think the word example is
more used than sample* (ADR-0016, amendment 2026-11-28).

Depth three mounts directly inside its own parent capability, because at that
level the parent *is* the grouping, and inside a module repository everything
is the module — a `module/` directory there would say nothing (ADR-0016,
amended 2026-09-07):

```text
xmip-core-path/
├── .src/
├── xpath/
├── json-pointer/
└── index/
```

The mount name is the last segment of the repository name and the owner is the
name minus that segment, so both are computed from the manifest rather than
configured. Grouping exists at depth two only: `capability/` has more than
twenty entries and would be a wall without it, while `xmip-core-transport` has one kind
of child and needs none.

A fresh `git clone` of `Xmip` gets source and manifest and no submodules.
`git submodule update --init` is an explicit act and `--recursive` reaches the
implementations. Parent repositories pin submodule commits; reconciliation must
never use uncontrolled `git submodule update --remote`.

Depth three is populated as technologies are written: each is its own
repository (ADR-0010), mounted inside its capability, and the manifest's
maturity says which exist.

Earlier drafts proposed a flat integration checkout —
`submodules/platform/`, `handlers/`, `content/`, `stores/`. That is rejected:
it puts the root in charge of what a module contains, which is exactly the
coupling the tree removes, and it makes a clone of any single module
repository useless on its own.

## 8. Reconciliation

`Sync-XmipEstate` reconciles the estate against `architecture.toml`, on GitHub
and on disk:

```powershell
Sync-XmipEstate -Create      # remote: create what the manifest names and GitHub lacks
Sync-XmipEstate -Configure   # remote: description, topics, features
Sync-XmipEstate -Compose     # local: wire the submodule hierarchy of section 7
Sync-XmipEstate -Cargo       # local: the one workspace's members and dependencies
Sync-XmipEstate -Solution    # local: Xmip.slnx, every .NET project of the estate
Sync-XmipEstate -Workflow    # local: each module's verify.yml from its template
Sync-XmipEstate -Brand       # local: the brand carried to every surface's assets
```

**A reserved repository that does not exist is not drift.** It is section 3
working — the manifest is the design and creation follows need. The report
counts only what is missing *and* declared beyond `reserved`, and summarizes the
rest in one line. Reporting all of them printed a warning per reserved
repository — hundreds of them — to surface one action, which is a report
nobody reads.

**Unexpected repositories are reported, and are not automatically wrong.** A
repository in the `xmip-` namespace that the manifest does not declare is
usually one of two things: something created deliberately and not yet declared,
or something left behind under a name the manifest has since changed. The report
names it and stops — deciding which it is needs a person, and the two responses
are opposites.

Repositories outside the `xmip-` namespace are not the estate's business and
are never reported.

An operation switch means do it. `-WhatIf` means do not. There is no `-Apply`
and no plan mode — git does not work that way and neither should this. With no
operation switch at all it reports and stops, which is the safe default and
needs no ceremony to reach.

It reports missing repositories, unexpected repositories, repository setting
drift, and missing or unexpected submodules.

**It never deletes a repository.** Nothing in the tooling does.

`Sync-XmipRepository` owns the local working copies: clone, pull, status, branch, push,
and `-Distribute`, which executes `doc/planning/allocation.toml` to put every
document and source file in the repository that owns it.

## 9. Source layout inside a repository

Organize by **capability**, never by technical layer. The repository is the
first level: `architecture.toml` gives each capability and each technology a
repository of its own. Inside one, the same principle is a file per subject,
named for what it defines in the estate's own words, and a subject grown past
one file is a folder of that name, as the runtime's `work_step.rs` and
`work_step/` are: [rust-style.md](../governance/rust-style.md), sections 1
and 5, and for PowerShell, a file named for the command it defines
([powershell-style.md](../governance/powershell-style.md), section 1).

Do not organize around `controllers`, `services`, `repositories`, `models`,
`utils` or `helpers` unless one of those genuinely names a capability. Those
names describe how a framework thinks, not what Xmip does, and a `utils`
directory is where cohesion goes to die.

The outcome to aim at: opening any repository answers, without asking anyone,
what capability it provides, and its file names say where each subject lives.

## 10. Sequence

One component at a time, and the order is not arbitrary:

1. Stabilize the public purpose and contract of the component.
2. Create its repository with an initial commit.
3. Move or rebuild the component there.
4. Build and test it in the estate, never alone: composed in the working
   tree (`Sync-XmipEstate -Compose`), it is a member of the one Cargo
   workspace and takes what every crate shares from the root (ADR-0016,
   amendment 2026-11-27).
5. Mount it in `Xmip` as a submodule.

`xmip-core` goes first, because every other repository depends on its shared
domain contracts, and a contract that changes after its dependents exist is
paid for by all of them.

Step 2 is the owner's act. A repository is created on origin in the
organization `architecture.toml` names as its owner, `xmip-io` (ADR-0016,
amendment 2026-12-04) — `Sync-XmipEstate -Create` from the manifest, or
`gh repo create` by hand — and an assistant declares, scaffolds and
implements but does not create. Step 3 starts from the template of section 7 for the language, never
from a copy of a sibling repository: a sibling carries its own dialect, and a
copied file is the defect ADR-0044 exists to remove.

Step 5 is `Publish-XmipChange` (alias `xgit`), which is nesting-aware. It
tests and lands the technology, records the moved gitlink in the capability
that mounts it, then pins the superproject — technology, capability,
superproject, in that order, because a parent's gitlink must name a commit
origin already has, or a clone cannot check the estate out (CONTRIBUTING,
*Submodules*).

A repository is created, not merely named, when all of this holds: it exists
on origin; its README states its responsibility and its exclusions; its crate
or project is named for the repository and declares its dependencies; it is
registered in `architecture.toml` and, where it is mounted, in `Xmip`; and a
clean recursive clone builds and tests. Until then it is a declaration, and
`architecture.toml` says so through its maturity.
