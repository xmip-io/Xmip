# Xmip deployment model

Where Xmip runs, what it runs as, how it is installed, and how it recovers.

## 1. The deployment range

Xmip runs from a microcontroller to a provider's virtual machines, and the
range is said as **five targets**, each a profile under
`deploy/profile/target` (ADR-0015, amendment 2026-10-01):

| Target | What it is | Key store |
| --- | --- | --- |
| `device` | a Meadow-class microcontroller: bare metal, no_std, no TLS server | none: it keeps no store |
| `edge` | a Raspberry Pi, industrial PC or gateway under systemd, headless | the file key store |
| `computer` | a person's own Windows or Mac machine, one node of its own | DPAPI or the keychain |
| `server` | an on-premises Windows or Linux machine running the service | DPAPI or the file key store |
| `hosted` | a virtual machine or container at a hosting provider, headless | the file key store |

**No target's nodes open a database of their own**: every node calls Xmip
Storage, the nodes declaring the Storage role (sections 3 and 7). Behind
them is a database server IT runs, or, on a single machine or an edge site,
one embedded Storage node keeping both RocksDB, for the runtime database,
and SQLite, for the administration database (ADR-0015, amendment
2026-10-01).

**A cluster and a hybrid are arrangements of nodes, not targets.** An
on-premises cluster is servers; a hybrid deployment is servers on one side
and hosted nodes on the other, joined as one cluster or as Parties to each
other. Each node in either is built for its own target.

**The runtime semantics are identical on all of them.** What varies is which
Modules are linked and loaded, which persistence and observability providers
are configured, and which capabilities exist across the cluster — the union
of what its nodes declare, in ADR-0056's terms: the stages its roles serve and
the Node capabilities whoever runs a node names for its
environment, `online` among them (amendment 2026-11-24). A target is a
packaging and configuration
choice, never a different product.

The laws that hold everywhere:

- A Receive Location is where Xmip starts working.
- A Receive Port binds incoming Streams into the topology and creates Messages.
- Format detection precedes deserialization; deserialization precedes promotion.
- Promoted properties drive publication and Subscription matching.
- Work Process and delivery paths are Subscription-driven.
- A Send Port resolves to Send Locations.
- Preservation, lineage, checkpoints and recovery span the runtime.

`runtime-model.md` owns those; they are repeated here because the targets
are where people expect them to be negotiable, and they are not.

### Build targets

Each target names the Rust triples it is built for. Across them, this is
what Xmip is compiled for:

| Platform | Notes |
| --- | --- |
| Windows x64 | `computer`, `server` |
| Linux x64 | `edge`, `server`, `hosted` |
| macOS, Apple silicon and x64 | `computer`; developer machines primarily |
| Linux ARM64 | `edge`, `server`, `hosted`: Raspberry Pi class and upward, and most edge hardware |
| Cortex-M, `thumbv7em-none-eabihf` | `device`: `xmip-core` alone, no_std |
| Industrial and defense hardware | the constrained case; see below |

ARM and the industrial targets are the two that change decisions rather than
just adding a build. Both push toward the purpose-compiled runtime of section 2
rather than the dynamic one: an edge device with 512 MB of RAM does not want a
Module loader and a TOML parser it will never use, and a defense deployment
frequently cannot accept a runtime that loads code at all.

**This is a breadth statement, not a currency one.** ADR-0021 governs which
*versions* of a platform Xmip tracks and says to track the current one.
Nothing here reopens that: an ARM64 build is a current Rust stable build for a
different architecture, and Xmip integrating with hardware from the 1970s over
Modbus still does not mean Xmip runs on it.

**The code and its tests are as operating-system agnostic as they can be**
(the owner, 2026-10-01: *it has to be as OS agnostic as it can*). The
internal tests run on Windows and on a Linux or macOS test computer
(ADR-0028, amendments 2026-11-23 and 2026-11-27); the continuous
integration builds on Windows alone. Which target runs what is
`doc/planning/compatibility.md`.

## 2. Two ways to build the runtime

**Server runtime** — the full runtime. Dynamic Modules, TOML configuration,
receive and send, process execution, Subscription matching, audit, tracing,
persistence, clustering, management, updates and deployment tooling. It
discovers and loads Modules on demand.

What `xmip-service` is today is a purpose-compiled runtime in this sense:
every technology it runs is linked by feature, so adding one — a transport,
a contract, a key store — is a rebuild with `Build-XmipService`, and the
node's TOML then names it. Its Module loader drives the contract and work
process tables, and the service is built with it
([built, in the assembled service](estate-map.md#module-loading)); Work Process
execution is [built, in the assembled service](estate-map.md#process-execution): a
Work Process unit ships apart from Xmip, a library a node opens as it starts.

**Purpose-compiled runtime** — a smaller build for one target: an endpoint
collector, an industrial gateway, a CAN bus bridge, a telemetry forwarder, a
field-site agent, a locked-down appliance, an air-gapped node. It may **link
selected Modules statically** instead of loading them.

That is allowed where the target benefits from a smaller footprint, fewer
files, simpler installation, stricter security, constrained hardware, offline
deployment or deterministic behavior.

**A purpose-compiled runtime is a site's build.** A site,
`deploy/site/<name>.xmip`, picks one target, the node roles it serves
(`deploy/profile/role`, one per `NodeRole` word; a site naming receiving,
work-processing and sending runs the three in one process) and the
technologies its user
chose, by repository name: which technologies a node carries is every end
user's choice, and every built technology is built and tested (ADR-0015,
amendment 2026-10-19). `Build-XmipService -Site` turns it into one
`cargo build` of `xmip-service`: the target's features, every role's, each
chosen technology the build can link, and the program's own. The archive
targets are technologies the site chooses like every other; the roles that
archive bring only the `archive` feature (amendment 2026-10-20). The target vetoes:
a role or a technology needing a feature the target refuses is refused in
words, with the target's reason, and a device
site is refused because `xmip-service` needs the standard library — what
builds for a device is `xmip-core` alone.

```text
The build sets what is possible: the site's target, roles and technologies.
The node's TOML picks from it at run time: what a node starts.
Sites are files, not git branches.
```

A purpose-compiled runtime still behaves according to Xmip Definitions and
runtime contracts. **Purpose compilation is a packaging strategy, not an
alternative to modularity** — and a small device must never be forced to carry
the full server footprint to get correct semantics.

The Rust rules a purpose-compiled runtime still obeys — stages pass owned
work, blocking Handler work never blocks a latency-sensitive loop — are
`module-model.md` section 12, and hold on every build.

### TLS is built in or it is not there

**A guarded connection needs the `tls` feature at build time.** TLS is
`xmip-core-library-tls` (ADR-0033, amendment 2026-09-23): the hybrid key exchange, the
node's certificate and the trust store. A transport that can guard a
connection — `http` and the technologies riding on it, and every technology
that takes the feature as they are wired up — carries a `tls` feature that
pulls it in, off by default, because a forwarder on an edge device should not
carry a TLS stack it never opens.

So a package either has it or it does not, and this is a packaging decision
like any other in this section:

```text
cargo build --features tls        a node that may speak https, ldaps, STARTTLS
cargo build                       a node on plain sockets only
```

Without the feature an `https://` endpoint is refused with a message saying
so, rather than sent in the clear. The node configuration `deploy/` writes
names no feature and no module: a node loads what its configuration names
from what its program was built with, so a package built without `tls` and a
Location configured for `https` is the operator's error the node reports at
once.

## 3. Node roles

A node declares its roles, and they are the one vocabulary for what a node is
for — at run time, in a deployment, and in what its program is built with
(`node::NodeRole`; ADR-0056, amendments 2026-10-01 and 2026-12-08). Seven:

| Role | Serves | May | Examples |
| --- | --- | --- | --- |
| **Receiving** | the receive stage | take Streams in and make Messages | a Receive Location, deserialize, promote, publish |
| **Work Processing** | the process stage | route and transform by Subscription | a Subscription, a Work Process, transform |
| **Sending** | the send stage | deliver Messages out | a Send Port, demote, serialize, send |
| **Operational** | no stage | change runtime state or operational outcome | claim work, checkpoint, preserve, acknowledge, retry, resume, suspend, terminate, move a Message |
| **Monitoring** | no stage | inspect runtime state | Message Context, lineage, logs, metrics, health, publication history; the web GUI (ADR-0056, amendment 2026-11-05) |
| **Development** | no stage | exercise Xmip from outside | the System Tests (ADR-0028) |
| **Storage** | no stage | be the doorway to all storage | Xmip Storage: write a Stream chunk, write a Message, claim a Message, hand it on, write an audit record |

**A node declaring all three stage roles runs a whole Journey in one
process**, and has no name of its own (the owner, 2026-12-08: *So let's
retire Executing and introduce Work Processing to be clear, other roles are
Receiving and Sending*; ADR-0056, amendment 2026-12-08, which quotes the
ruling of 2026-10-01 it replaces). Declaring the three is what buys
latency — a Journey whose receive, process and send run in one process
crosses no process boundary — per ADR-0018 clause 10a. A node declaring one
of the three hands every Journey on, and pays the hop.

Roles combine per deployment:

```text
Edge node          Receiving + Work Processing + Sending + Monitoring + Operational
Monitor component  Monitoring
Recovery component Monitoring + Operational + Receiving + Work Processing + Sending
Hosted worker      Receiving + Operational, or Work Processing + Sending
```

These are deployment choices, not separate runtime models.

**Work is placed by the stages a node's roles serve, and by its Node
capabilities** (the owner, 2026-11-07 and 2026-11-24; ADR-0056,
amendments 2026-11-13 and 2026-11-24). A Receive Location requires the
receive stage served and a Send Port the send stage, and any of them, a
Work Process too, may require Node capabilities in its `requires` — words
naming what a node's environment gives it, a firewall opening, software
installed, `online` for a route off the machine (`node::Requirement`); a
node satisfies it where one of its roles serves that stage, and it
declares each of those words in its
`[nodes.<name>] capabilities` (`Capability::satisfies`). Among the nodes
that satisfy it, in the file's order, the next in turn takes it
(`cluster::place`), work requiring more taking its turns apart; where none
does, it is refused, naming the requirement and every node considered,
never left unplaced. A Work Process requires the process stage and runs on
every node that satisfies it (`cluster::every`), its turns shared through
Xmip Storage. A Subscription filters on what a Message holds, never on a
node. A cluster's
file is placed so, its Receive Locations and Send Ports round the nodes
an environment has and its Work Processes on each node serving their
stage, by the System Tests' run and `xmip-service --slice --bind` alike
(`configure::placed`; ADR-0056, amendment 2026-11-13, *a cluster's file
places its work through `place`*). **One rotation turns for every round
robin** (`cluster::Rotation`, the same amendment): Xmip Storage's over
the Storage nodes, one turn a statement, and placement's over the nodes
that can take a piece of work, both built on it: Xmip Storage's client
takes each turn from it and keeps only its own ranking after it, a
Storage node that did not answer lately last and a standby after those
that are not (`persist::storage::client`).

**Storage is the doorway to all storage** (the owner, 2026-10-01: *to have
one or more Xmip Nodes with role Storage would be a safety… Xmip could just
do a round robin over Xmip Nodes roled Storage*). Every other node calls the
Storage nodes' operations — **Xmip Storage** — and never a database directly,
reaching them round robin, one Storage node for the whole of a statement —
a receive cycle's chunks, Publication and Journeys (the owner, 2026-10-03;
`runtime-model.md` section 3); more than one Storage node is the safety. Whether
a Storage node also carries the database is IT's question (section 7). A
one-node deployment is its own Storage node. **Only a node with the Storage
role stores application data** (the owner, 2026-10-20): every other node calls a Storage node
through `[storage] nodes`, a one-machine node and a development node carry
the role. A witness alone keeps grants locally without serving application
data. Any other node declaring neither the role nor `[storage] nodes` is
refused as it starts, in words naming both (ADR-0056, amendment
2026-10-20). A node declares its roles in `cluster.xmip`,
`[nodes.<name>] roles`, which the slice gives its own configuration.
`node::NodeRole::Storage` is
the role, and `xmip-core-persist`'s `storage` is Xmip Storage: its
operations, the embedded Storage node, the wire over Xmip's TLS and the
round robin (ADR-0056, amendment 2026-10-01, the Storage role). A node as
its own embedded Storage node is
[built, in the assembled service](estate-map.md#embedded-storage); Storage nodes
reached over the wire are
[built, in the assembled service](estate-map.md#storage-nodes), and embedded
Storage nodes as a primary and its standbys
[built, in the assembled service](estate-map.md#storage-standby).

**No role per capability**, but for the three stages, which the owner's
ruling above makes roles: preservation host, recovery coordinator and
cluster coordinator are capabilities or operational responsibilities,
implemented by Artifact Instances, Modules or profiles, and they do not
extend the role model.

**A role also picks what is built.** `deploy/profile/role/<role>.toml`, one
per role, says which capabilities a deployment's program carries for it,
and a site names its roles beside its target and its technologies, archive
targets among them (ADR-0015, amendments 2026-10-01, 2026-10-19 and
2026-10-20).

Runtime roles are also **not human roles**. Observer, Operator, Developer,
Administrator and Architect are people. A scoped human role such as Edge
Operator is a scoped Operator, not a new universal role. ADR-0009 is the general
statement of this; here it applies to deployment.

## 4. Trust and isolation

Roles alone do not contain a compromised Module. Three questions, three
different answers:

```text
runtime role       what may this component do?
trust boundary     what may it touch?
isolation boundary what can it infect if compromised?
```

> Serving the message path is not one trust level. A node serving it —
> receiving, work-processing, sending, or all three — is scoped by isolation
> boundary.

The rules:

1. A monitoring node cannot execute artifact behavior.
2. An operational node cannot load arbitrary Module code.
3. A node serving the message path cannot automatically affect another.
4. Untrusted Modules run isolated — separate process, container or sandbox.
5. Artifact Instances share process memory only inside an explicit trust
   boundary.
6. Inbound and outbound permissions are explicit.
7. Edge deployments use the smallest practical permission and isolation
   footprint.

### The operate listener

The **Xmip Operations Port** is the TCP port in `[operate] listen`.
The supplied environments use TCP 7401 across operating systems. Keep it separate
from application traffic and Storage. Allow the configured port between
cluster nodes and from authorized Operations hosts to each managed node.
Network reachability alone grants no role.

Prefer remote administration through SSH, PowerShell or the Operations GUI.
Run Operations Desktop or the Web host off the managed nodes. The browser
connects to the Web host, which contacts the nodes. An administrator can
also use the CLI or PowerShell remotely, or run them locally through SSH.
SSH uses its own listener. None of these paths requires a node desktop.

**Every surface operates a node over its operate listener** (ADR-0067;
ADR-0014, amendment 2026-10-13): its health, figures and scopes, its
Journeys, Dead Messages and Subscriptions, the acts on them and the follow
go over gRPC, from the node's own machine and another alike. The C ABI is
called directly only for what has no node behind it — validating, editing
and slicing configuration, the language server's design exports, module
probing, the audit file and Modules.

**On the node's own machine** a surface reaches its local endpoint: a named
pipe on Windows, a Unix domain socket elsewhere (ADR-0052, amendment
2026-10-05: *gRPC over net pipe*), without TLS — the one exception inside
one machine ADR-0063 clause 1 allows, recorded in the node's audit where it
is made (`operate.local`). **Local callers are proven by the operating
system** — decided by the owner, 2026-10-19 (open problem 35) — and every
surface on the machine reaches the node here: xmip, the PowerShell module
and both GUIs. The operating system is the gate: on Windows the pipe's
security descriptor admits the account that made it — the node's — `SYSTEM`
and the machine's administrators, each account or group `[operate] admit`
names to read and write it, and no caller from another machine; on Unix the
kernel names the peer (`SO_PEERCRED`, `getpeereid`) and the node admits its
own account, the superuser and whom `admit` names, the socket file `0600`
where `admit` names nobody and `0660` where it names anyone, belonging to
`[operate] group` — the node's own group where it is left out — so the file
system lets only that group's members connect before the node judges them
(the owner, 2026-10-21), in a folder no one else may write. Who acts is
the account the operating system says the connecting process runs as —
`DOMAIN\user` on Windows, lent for identification alone, the user name
elsewhere — never a name the caller gives, and its role is the one
`[operate] observers`, `operators` or `developers` lists that account
under, none where none does. A tcp connection over loopback is trusted for
nothing: it presents a certificate like any caller from another machine.
**The local endpoint always starts** — decided by the owner, 2026-10-13:
*the local endpoint always starts, named `xmip-<node>` unless the
configuration names it* — at `\\.\pipe\xmip-<node>` on Windows,
`/run/xmip/xmip-<node>.sock` on Linux and `/var/run/xmip/xmip-<node>.sock`
on macOS: *created by systemd / launchd for the node's account; a name may
change, the folder may not* — since 2026-11-15 in a folder per node, named
as the endpoint is, `/run/xmip/xmip-<node>/xmip-<node>.sock` and
`/var/run/xmip/xmip-<node>/xmip-<node>.sock`, the node's folder its
account's and the one above root's, so two nodes under two accounts never
take each other's socket, and in the folder `XMIP_RUNTIME_DIRECTORY` names
for a node no service manager started (ADR-0014, amendment 2026-11-15). A
name that would leave its folder, or a socket's path longer than the system
holds, is refused as the node starts. **A local call waits at most `[tuning] local_timeout`**,
two seconds by default, then the surface says the node did not answer
within it and shows it unreachable until the follow hears it again; the
node declares that wait beside its endpoint (ADR-0053), where a surface on
the machine reads it (ADR-0014, amendment 2026-10-13, *the owner's
answers*).

**From another machine** a node is operated in two ways, and only two
(ADR-0014, amendment 2026-10-12). **A command runs there over shell
remoting** — `ssh <host> xmip …`, PowerShell Remoting over WinRM or
SSH — and brings that remoting's own authentication. **A surface reads,
follows and acts on the node over its operate listener**: gRPC on
TCP at the node's one address, on the operate plane's own port, inside
Xmip's mutual TLS (ADR-0063). The node's configuration names both:

```toml
[operate]
local = "xmip-node1"                # the local endpoint's name; xmip-<node> if left out
listen = "0.0.0.0:7401"             # the node's address, the plane's port
certificate = "tls/node.pem"
key = "tls/node.key"
anchors = "tls/cluster-anchor.pem"  # what a surface's certificate reaches
operators = ['EXAMPLE\an-operator', "CN=an-operator@example.org"]  # who acts; observers, developers alike
admit = ['EXAMPLE\xmip-operators']  # who else may open the local endpoint
group = "xmip-operators"            # on Unix, the socket's group; the node's own if left out
```

`listen` takes `certificate`, `key` and `anchors`, and adds the network
listener to the local endpoint. Every caller on the network presents a certificate reaching
`anchors`, and its subject is who acts — never a name the caller gives.
Which role each caller holds is its own: `observers`, `operators` and
`developers` list who holds which, by a certificate's subject or an
alternative name it carries and by an account's name, on either endpoint;
a caller no list names holds none and is refused every call, and an act a
role may not take is refused in words and audited (ADR-0009, amendment
2026-11-07). A node with no `[operate]` serves its local endpoint,
`xmip-<node>`, to no one, and no network listener. Each listener answers
at most `[tuning] operate_connections` at once, `operate_handshakes` of
them in their handshake, each handshake done within `operate_handshake` in
all. SignalR is only between a web host and the browser it serves.

**Every purpose has a listener of its own** — decided by the owner,
2026-10-13 (ADR-0067, amendment of that date): IT operators on the
operating system's own (SSH, PowerShell Remoting, Remote Desktop), Xmip
operators on operate, the heartbeat on alive, Xmip Storage, node to node on
sync, and the Receive and Send Locations; *separate addresses where the
network allows; separate listeners always*. By default they share the
node's one address on a port each — *for a beginner setup we can't demand
multiple IP addresses, port segmentation have to due* — and `[sync]`,
`[alive]` and `[storage]` are shaped as `[operate]` is
([decided, not built](estate-map.md#node-listeners)). Xmip Storage's
listener and the sync listener are bounded as an operate listener is, by
the same implementation (`net::accepting`, `tls::bounded`): `[tuning]
storage_connections`, `storage_handshakes` and `storage_handshake`, and
`sync_connections`, `sync_handshakes` and `sync_handshake` (ADR-0031,
amendment 2026-12-02).

**An act is written to Xmip Storage** — decided by the owner, 2026-10-13:
*pause, resume, retry, dismiss and replay are written to Storage with who
and when, and every node honors them; reading live state from a node over
gRPC stays. Order files are deleted with every use.* The node a surface
reaches is the act's door: it admits the operator by the operator's own
role and writes the act to Xmip Storage, asked of the node that owns what
it acts on, which its act watch takes, judges again by its own lists and
decides once; a door carries an act to a node outside its own process only
where it declares the operational role (ADR-0014, amendment 2026-11-13;
[built, in the assembled service](estate-map.md#operator-acts-through-storage)).

### Security profiles

The seven rules above describe mechanisms. A **security profile** says how
strictly an estate applies them, and is declared once per cluster.
Profiles are [decided, not built](estate-map.md#security-profile): no configuration
key names one yet, and nothing checks identity isolation at start.

| Profile | For | Means |
| --- | --- | --- |
| `standard` | small estates, internal traffic | process isolation per identity context; violations block startup |
| `enterprise` | multi-tenant or party-facing | the above, plus mandatory Service Identity separation per runtime role |
| `regulated` | government, defense, healthcare, finance | the above, plus node-level isolation for `highAssurance` identity contexts, fail-closed everywhere, and mandatory compliance reporting |

Three properties are worth stating plainly, because each is a place a profile
system usually goes soft:

**A profile only tightens.** There is no profile that relaxes a rule, and no
setting that switches one off. `standard` is the floor and it already blocks
startup on an identity-isolation violation (ADR-0022 clause 5). The profiles
above it add constraints; none removes one.

**Fail-closed is what `regulated` buys.** Where a lower profile may degrade —
an unreachable audit sink, a certificate that cannot be checked right now — the
regulated profile stops. An estate that selects `regulated` has decided that not
running is preferable to running unobserved, and the runtime must be able to act
on that decision rather than log its regret.

**The profile is declared, not inferred.** Xmip does not guess that an estate is
regulated because it sees Kerberos: an inferred security posture is one nobody
has agreed to.

## 5. Service Identity

Xmip needs a platform-neutral name for the non-human identities its components
run as. Windows Managed Service Accounts are a good model and are not portable,
so the architectural term is **Service Identity**.

A Service Identity answers two questions:

```text
what identity is this runtime component running as?
what is it allowed to access?
```

**Xmip does not impose one account model.** Each platform realizes Service
Identity natively:

| Platform | Realization |
| --- | --- |
| Windows | Managed Service Account, group MSA (supported wherever it exists: ADR-0019, amendment 2026-09-25), domain or local service account |
| Linux | dedicated service user, systemd user, LDAP-backed identity, Kerberos principal |
| Containers, Kubernetes | container runtime identity, service account, workload identity, mounted token |
| Hosting provider | managed identity, service principal, an identity and access management (IAM) role |
| Edge, embedded | device identity or provisioned certificate |

This is the operator-facing half of ADR-0019: a Service Identity is what Xmip
*is* when it acts, and a Party identity is what Xmip presents when it reaches a
counterparty. They are configured separately and confusing them grants a
transport handler the runtime's own permissions.

### Directory identities

Run `Get-XmipDirectoryMap -Path $configuration` for the provisioning plan.
Group and account proposals use the short name when available. Cluster
bindings use the cluster name read by the runtime, falling back to the
short name if it is the only name declared.
Each directory group applies to all clusters in that directory. A cluster
group applies only to its own cluster.

| Role | Directory | One cluster | Rights within scope |
| --- | --- | --- | --- |
| Administrator | `xmip-admins` | `xmip-<cluster>-admins` | All Xmip rights, including access management |
| Developer | `xmip-developer` | `xmip-<cluster>-developers` | Operate and change configuration and binaries |
| Operator | `xmip-operators` | `xmip-<cluster>-operators` | Observe and take operational actions such as pause and resume |
| Observer | `xmip-observers` | `xmip-<cluster>-observers` | Monitor only |

Each role includes the preceding rights, starting with Observer. All may
read Audit and Secret metadata. Only Administrator can replace a Party
Secret. A directory Observer who also belongs to `xmip-<cluster>-admins` can
administer that cluster and observe the others in that directory.

### Offline directory membership

An administrator provisions a protected TOML file on each node and Operations
host. Set `XMIP_DIRECTORY_ID` to the trusted directory identifier and
`XMIP_DIRECTORY_SNAPSHOT` to the absolute path in the service or host
environment. Set `XMIP_DIRECTORY_CHECKPOINT` to an absolute file path on a
protected volume outside the host backup. Keep all three settings and files
outside editable designs. Grant membership write access only to directory
administrators and read access to the service identity. A cluster
administrator must not edit a directory snapshot.
The file is trusted through local administrative permissions. It has no
embedded signature. Distribute it over an authenticated administrative path.

Example for an illustrative validity interval in Unix seconds UTC, with
opaque group IDs from that directory. Use the full service cluster name
for binding. The short name is for proposing group names only.

```toml
directory_id = "directory-17"
issued = 1798156800
expires = 1798243200

[[bindings]]
group_id = "id-100"
scope = "Directory"
role = "Observer"

[[bindings]]
group_id = "id-101"
scope = "Cluster"
cluster = "Orders"
role = "Operator"

[[members]]
account = 'CORP\alice'
groups = ["id-100", "id-101"]

[[members]]
certificate_sha256 = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
groups = ["id-100"]
```

Use one exact OS peer account or the SHA-256 of a verified DER leaf per
entry. Use a separate entry for a renewed certificate. Do not copy bare
local account names between unrelated hosts. The service does no live
directory lookup. Set the trusted environment before launching the process.
Changing the directory ID or file path requires a restart.

### Export directory membership

Processes tests use the generated test file. They need no domain controller
or directory export. For installed containers and VMs, prepare the complete
membership file on an administration host with directory access. A disconnected
target can receive an approved file offline.

Use `Get-XmipDirectoryMap` for each selected cluster and map the proposed
group names to the immutable identifiers approved by the administrator.
Include every grant that should survive this refresh. Omitted groups lose
their grants. The two examples are alternative sources for a single export.

```powershell
$site = @{
    Path        = $clusterFiles
    DirectoryId = $directoryId
    GroupId     = $approvedGroupIds
    Expires     = $expiryWithOffset
    OutputPath  = $newPrivateFile
    Tool        = $directoryExecutable
}
Export-XmipDirectorySnapshot @site -Server $domainController
# On Linux with NSS, use this invocation instead
Export-XmipDirectorySnapshot @site -Account $approvedRoster
```

- On Windows install the ActiveDirectory PowerShell module. Pin security
  group SIDs. Recursive membership must resolve to users. Disabled and
  expired users are excluded. Shorten the requested lifetime if it would
  outlast a user's account. Check the returned domain-qualified names.
- On Linux pin numeric GIDs. Supply canonical login names, including
  directory-backed accounts. The exporter checks each login through
  `getent` and `id`, including primary and supplementary groups.
  Review the roster for account status and recycled IDs before each export.
- Optionally use `-Certificate` with exact account names and independently
  verified leaf SHA-256 fingerprints. Verify names and certificates against
  the identities reported by each target. Keep runtime accounts separate.
- Inspect the TOML, approve the digest independently and retain the
  approved bytes. Re-export and distribute before expiry and when access
  changes. An offline host can continue to grant the previous rights until
  its file expires or is replaced.

### Membership a deployment gives

`Deploy-XmipEnvironment` gives each node it makes a membership, so nothing
below is done by hand for one of them. Where the deploying host has the three
directory settings, the nodes are given that host's own snapshot. An isolated
Development or Test host makes one, whose Administrator is the certificate the
deployment issued for the current user. Deploy again to renew it before it
expires or to change who is in it. A node running reads it at the next call.

Both templates place two files beside the programs, and `xmip-service
--install` does the rest: it puts the snapshot in place, starts the
checkpoint, sets the permissions and tells the service the three settings.

```text
/opt/xmip/membership/directory.toml    directory_id, snapshot, checkpoint
/opt/xmip/membership/approved.toml     the snapshot as approved
/opt/xmip/membership/members.toml      the snapshot in place
/opt/xmip/checkpoint/membership.state  the checkpoint
```

On Windows the root is `C:\Program Files\Xmip`. To replace a snapshot on one
node, write `approved.toml` and run, as an administrator:

```text
xmip-service --configuration /opt/xmip/config/node.xmip --membership /opt/xmip/membership/directory.toml
```

The checkpoint starts on the machine's own disk. Where machines are restored
from backup, move it to a volume the backup leaves out before the first
restore, name that path in `directory.toml` and install the node again. The
templates write `directory.toml` with the default path, so carry the change in
the template too.

### Provision and distribute membership

Install the native `xmip-directory` utility on the distribution computer and
receiving hosts. Build it from the workspace with
`cargo build --locked --release -p xmip-core-configure --bin xmip-directory`.
No online directory lookup is needed. The administrator approves the complete
TOML file before distribution. The SSH account authorized to replace it
effectively controls all directory grants on the receiving host.

For a **new host**, the following installer step prepares the local files
and permissions. Use existing installer-selected runtime identities, including
domain-qualified managed service accounts where available. Use a separate
receiver login. No account, service login or SSH policy is changed.

```powershell
$installation = @{
    Approved        = $approvedFile
    SHA256          = $independentlyApprovedDigest
    DirectoryId     = $directoryId
    Root            = $newHostFolder
    CheckpointRoot  = $newProtectedVolumeFolder
    ServiceAccount  = $runtimeAccounts
    ReceiverAccount = $receiverLogin
    PublicKey       = $distributionPublicKeyFile
    Tool            = $directoryExecutable
}
$hostFiles = Initialize-XmipDirectoryHost @installation
& $directoryExecutable verify $hostFiles.Settings
```

Run as the host administrator. Use absolute paths under trusted parents,
a protected executable and a separate backup boundary for the checkpoint.
Provide `ssh-keygen` and, on Linux, `setfacl` and an ACL-capable filesystem.
Configure the service launcher with the returned `Environment` settings.
The service can read membership and advance its checkpoint. The receiver
can replace membership. Review the generated `AuthorizedKeys` entry and
install it in the dedicated login's administrator-controlled key store.
It forces `xmip-directory receive` with a fixed local settings file.
Check permissions and the effective forced command as the selected accounts
before enabling distribution. Keep other login methods disabled for this
receiver. Do not initialize again on upgrade, restore or partial failure.

For manual setup, follow steps 1–3. With the installer above, continue
at step 4 after configuring SSH.

1. On each host, provision the approved baseline under the protected absolute
   path named by `XMIP_DIRECTORY_SNAPSHOT`. Set `XMIP_DIRECTORY_ID` independently
   to the trusted directory ID. Keep the parent directory under administrator
   control. Never put credentials or the trust settings in the cluster design.
2. Provide one dedicated checkpoint per host and membership file. Verify
   the protected volume is mounted and remains independent during a restore.
   Xmip rejects paths in or below the membership folder. A different folder
   alone does not establish a separate backup boundary. The volume must
   support exclusive file locks and durable writes. Keep it available offline.
   Run `xmip-directory init` **once** on the host before granting access.
   It verifies the baseline and exclusively creates the checkpoint.
   Do not initialize over an existing record.
   Grant the trusted service identity read and write on that state file alone.
   It needs read access to membership. Deny untrusted users the ability to write,
   replace or delete either file. Missing or damaged state denies access.
3. Authorize a dedicated SSH key on the receiver. Restrict its account to
   running `xmip-directory apply` with the host's own three settings. Disable
   forwarding and interactive login. Provision the host key independently.
   On Unix, use a private directory, an owner matching the receiver and
   mode 0600 or 0640 for membership. Ensure new files have that same group.
   On Windows, use a protected directory whose inherited permissions are
   suitable for the replacement file.
4. On the distribution computer set `XMIP_DIRECTORY_ID` and configure SSH
   aliases with their user and key. Use the normal SSH configuration or
   set `XMIP_DIRECTORY_SSH_CONFIG` to an administrator-owned SSH configuration
   file. The optional `XMIP_DIRECTORY_RECEIVER` names a receiver wrapper
   relative to the SSH home, for example `bin/receive-membership`. It receives
   the argument `apply`. The sender supplies no target file path.
5. Issue a new file with a strictly later `issued` instant in Unix seconds.
   Run the following command after approval, replacing the example aliases.

   ```text
   xmip-directory push approved.toml node-a node-b operations-host
   ```

The command runs unattended with strict host-key checking. It sends exactly
the approved bytes over SSH and checks the receiving host's SHA-256 receipt.
The digest checks transfer integrity. SSH authentication and OS permissions
establish trust. A failed or unconfirmed host gives a nonzero exit status.
The command still attempts the other hosts. Retry the identical file after
reconnection. Each host applies independently, so a disconnected host keeps
its current grants through expiry or until it receives an update.

### Rollback protection and recovery

The locked checkpoint records the directory, last accepted issue time,
snapshot digest and greatest observed authorization time. An older version
or different content at the same issue time is refused. The receiver syncs
the proposed checkpoint before replacing the membership file. After an
interruption between those operations, replay the identical approved bytes
to finish the replacement. Do not remove the checkpoint to retry.

Authorization checks read the file on demand, reuse parsed membership when
unchanged and persist advances of observed time before granting access.
Validity includes issue and excludes expiry. Monotonic elapsed time provides
a lower bound during the process lifetime. After restart a clock behind the
saved time denies access. Restore trustworthy UTC before retrying. An
already dispatched action can finish. No live directory call or timer is
required.

A clock that jumped ahead leaves a saved time in the future, and every login
at the host is refused after the clock is right again. The refusal says how
far ahead the clock was. Make sure the clock is right, then run on the host,
as an administrator:

```text
xmip-service --configuration /opt/xmip/config/node.xmip --membership /opt/xmip/membership/directory.toml --clock-corrected
```

It sets the saved time back to the clock and is audited. The accepted snapshot
stays, and an older one is still refused. It is refused itself while the clock
is before that snapshot was issued. Nothing restarts: the node and the other
programs on the host follow it at their next check. It reads any host's
settings file, so on a host prepared by `Initialize-XmipDirectoryHost` name
the returned `Settings`. Judge first whether a grant may have expired: the
saved time is what stops a clock set back from reviving it.

After restoring a host disk, reconnect the original protected volume and
verify the service settings and UTC before admitting users. Never run
`init` as a restore step. A stale snapshot cannot restore a revoked right.
Push the exact latest approved bytes again or issue a newer approved file.
Missing or damaged state denies access. Recover it independently under
administrator control. A checksum detects accidental damage only.

The protection assumes the checkpoint, service settings and running
binary remain trusted. Rolling back the checkpoint volume together with
the host defeats it. Exclude that volume from host snapshots and VM
reverts. A saved time cannot measure downtime while the host was off.

### Deployment access

Publishing configuration and binaries requires Developer or Administrator.
Infrastructure provisioning through `Deploy-XmipEnvironment` requires
Administrator for the selected cluster or directory. This includes
`-WhatIf`, which can prepare credentials and private state. The command
checks the verified process account before preparing state, before identity
provisioning, before the Ansible play and between DSC steps and retries.
An Ansible play in progress is a single dispatch.

A provisioned directory or a host explicitly marked Installed overrides
Development and Test shortcuts. Protect the launcher, service environment,
tools, signing authority and target host credentials with OS permissions.
A check inside a PowerShell command cannot protect a host from someone
who can bypass that command or replace its runtime library.

In installed mode the node ignores the human name lists in `[operate]`.
Slicing derives monitoring certificate names from declared capabilities.
A monitor can gather publications without receiving a human role.
The isolated process test harness sets `XMIP_INSTALLATION_MODE=Test`.
For direct Cargo and .NET test runs that use isolated listeners or issue
fixture certificates, set that mode in the test process only. Leave installed
service settings untouched.

Hosts using the v2 Operations listener ABI must pin `XMIP_HOSTED_CLUSTER`
to the full cluster name on the host. A client cannot supply the scope
through the first publication. A local account or verified client certificate
is checked against the directory on each request. Signing an operator
certificate from an installed node's trusted slice requires Administrator.
Signing alone grants no membership.

Operations checks Developer on the original and proposed cluster when
renaming a design. The file writer checks again after flushing staged bytes
and before replacement. Each installed slice requires the matching authority
certificate already provisioned at that destination. A publication cannot
replace that trust anchor.

### Publish a file over SSH

Build `cargo build --locked --release -p xmip-core-runtime --bin xmip-publish`.
An administrator provisions the destination file, SSH restrictions and one
protected approval TOML per allowed target. Obtain the length and SHA-256
independently from the approved release. Replace all illustrative values.

```toml
cluster = "Orders"
destination = "/opt/xmip/modules/order.so"
bytes = 123456
sha256 = "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
```

On the receiver, force the SSH command to execute the absolute path of
`xmip-publish` with that fixed absolute approval path as its only argument.
Set the three trusted directory settings in the host launcher. Use one
restricted OS identity per publisher and map that exact account in the
snapshot. A shared login would authorize the shared identity. Disable
shell, other commands, forwarding, PTY, user startup scripts, environment
overrides and alternate file access. Keep the receiver, parent directories,
approval and directory settings under administrator control. Grant only the
file operations needed for staging, replacement and checkpoint updates.
Never approve a directory policy, authority, privileged executable or
service settings as a Developer destination. Keep host and directory
administration on separate keys.

On Unix the staged file must match the existing owner and group. Special
permissions and group or other write access are refused. On Windows protect
the inherited ACL of the destination directory. Verify these permissions
before use. Select an inactive target for a binary locked by a running OS.
The receiver does not restart a service.

Use a pinned SSH host key and a binary-safe stream. For example, from a
POSIX shell with a dedicated SSH alias, run
`ssh -T -o BatchMode=yes -o StrictHostKeyChecking=yes orders-publish < order.so`.
Check exit status and compare the returned digest with the approved release.
The receiver ignores client command text. It checks Developer before staging,
streams exactly the approved bytes, verifies the digest, rereads the approval
and rechecks membership before replacing the file. A missing acknowledgement
requires checking the destination. A successful response confirms the file
replacement only. DSC and node activation remain separate steps.
A test host requires explicit `[Xmip]` Mode and tester directory. Never
configure these exceptions on an installed service.

### Runtime service accounts

Run `Get-XmipDirectoryMap -Path $configuration -Runtime` for the
proposed accounts. Provision only the identities the deployment needs.

| Purpose | Directory account | Cluster account |
| --- | --- | --- |
| Runtime | `xmip-runtime` | `xmip-<cluster>-runtime` |
| Receive | `xmip-runtime-receive` | `xmip-<cluster>-runtime-receive` |
| Process | `xmip-runtime-process` | `xmip-<cluster>-runtime-process` |
| Send | `xmip-runtime-send` | `xmip-<cluster>-runtime-send` |

These are proposed names. The installer chooses the account for each
service process. Prefer cluster-specific accounts for isolation. Distinct
identities require separate processes. Grant only the OS and database
permissions each needs. Keep them out of human membership snapshots.
The plan creates no accounts and changes no running services. A Windows
virtual account follows its registered service name. Managed service
account support remains open under problem 28. Receive and Send Locations
identify counterparties separately through Party identities.

### Receive source names

Use `from_party` to identify a configured source in Operations. The name
must match a declared Party. A Receive Location inherits its Receive Port's
source unless it supplies its own. For example, two file drops may share a
Port while their senders have different names.

```toml
[[xmip_applications.receive_ports]]
name = "Orders"
from_party = "Supplier A"

[[xmip_applications.receive_locations]]
name = "Daily orders"
receive_port = "Orders"

[[xmip_applications.receive_locations]]
name = "Priority orders"
receive_port = "Orders"
from_party = "Supplier B"
```

The example requires both Parties in the target environment. A direct
Receive Location can also set `from_party`. A binding that contradicts
the design is refused. The Parties report distinguishes the configured
source from an authenticated identity. A file drop can still accept
`circumstance`. To restrict callers, set `accept.party` independently.
If that list is nonempty it must include the declared source. When there
is no source label, a single allowed Party supplies the display name.
Several allowed Parties do not identify which one sent a particular Stream.

Topology keeps the external machine name where configured and shows
associated Parties beneath it. Otherwise it uses the source name, falling
back to a numbered Party when the source is unknown. A polling Location
can use a different Party's outgoing credentials to reach the source.

### Connection identities

A polling Receive Location and a Send Location open external connections.
Use `party` to present an Outgoing or Both identity. A Receive Location
uses `accept.party` for Incoming or Both caller identities. The runtime
service account remains the local OS identity. Keep reusable endpoint
bindings in `[[parties.connections]]`. Locations name the Party and
`connection`. See [ADR-0019](../decision/ADR-0019-identity-parties-and-direction.md#party-owned-connections)
for the binding rules and a polling example.

## 6. Installation

The installer chooses the mode (ADR-0015, amendment 2026-12-24).
`Installed` is the default and grants the installer no role. A literal
`*` grants nothing at runtime. Development and Test may resolve that
shortcut for an explicitly requested role before issuing a node's slice.
For a VM test, use `Deploy-XmipEnvironment -Path <file> -Mode Test -Operator '*'`.
This choice does not modify directory membership. Development and Test
here mean developing or testing Xmip itself. A customer's development,
acceptance and production environments all use Installed and real directory
groups. Receive and Send Locations resolve their identities through Parties.

**Offline first, with optional limited internet access.** The organization owns
the servers and security rules (ADR-0045, amendment 2026-12-16). One path carries
Xmip and every prerequisite through screened media into the air-gapped network.
The optional connected path authorizes a designated node to obtain software from
allowed sources for itself and other nodes, with vetting and approval before
activation. Internet capability neither authorizes an update nor triggers one.
The approved-node acquisition and distribution workflow is not built (problem
673); it must remain distinct from the existing developer prerequisite tools.

`Install-XmipPrerequisite` reports against installed versions and declared floors
without online gallery or rustup checks unless `-Online` is passed. With
`-Install -ArchiveDirectory <folder>` it verifies screened release archives
against `prerequisite.toml` before unpacking them. Missing local archives are
refused without fetching. Other prerequisites need prepared local installation;
this is not yet a complete air-gap package or the cluster's update mechanism.

**Package managers first.** Windows package manager, Linux distribution
packages, macOS package manager, container image flow. Manual archive
installation may exist; it is not the preferred path.

The installer places the programs, the default TOML configuration and the
service definitions where the platform has them:

```text
xmip/
    bin/
    config/
        cluster.xmip
        node.xmip
    modules/
    data/
        storage/
        audit/
    logs/
```

`data/` is where the node's configuration says, beside `config/` where it
says nothing; an embedded Storage node keeps its three databases under
`data/storage` unless its configuration names another place (section 7),
each brought to the build's schema version as it opens.

**Every package lays the node out by running one command**, `xmip-service --install`
(ADR-0015, amendment 2026-10-13; `deploy/package`): it lays the node out,
writes a starter cluster `cluster.xmip` where there is none — one node,
offline, operated at its local endpoint `xmip-<node>`, which always starts,
by the account that installed it, its one operator — slices the node's
`node.xmip` from it, makes `data/audit`, and
registers and starts the Xmip Service as `registration.rs` defines it, to
start with the machine: a Windows service, a systemd unit that makes
`/run/xmip/xmip-<node>` for the node's account, a launchd daemon beside one
that makes `/var/run/xmip/xmip-<node>` at every boot.
`--uninstall` stops and removes the service and deletes nothing else
(ADR-0040). The packages are an MSI per architecture with its winget
manifest, a `.deb` and an `.rpm`, a macOS `.pkg`, and the portable archive:
the zip is built on Windows and the `.rpm` and the `.deb` on Linux; the MSI
waits on WiX 7's terms, the owner's decision, and the `.pkg` is written and
not built. On a platform with no service manager `--install` is
refused in words (open problem 22).

**From nothing to a Xmip cluster** (ADR-0078, 2026-12-09) is
[decided, not built](estate-map.md#first-node-install). One package per
system — MSIX through winget on Windows in place of the MSI (ADR-0015,
amendment 2026-12-09), `.deb` and `.rpm` from Xmip's apt and dnf
repositories, brew on macOS — runs the command line's `install`, one module,
`xmip-core-install`, behind the C ABI, which takes over from
`xmip-service --install` and `--uninstall`. It creates the cluster's
authority in the installing person's own Xmip folder, the one place it is
held; makes that account the first Administrator; writes the starter
`cluster.xmip` in a folder of the person's own, not in `config/`; signs the
first node's slice and places it with the authority's certificate in
`config/`; registers and starts the service; and installs the VS Code
extension where VS Code is present, which takes over from there. A node's
`config/` then holds its `node.xmip` and the authority's certificate,
never `cluster.xmip`. Open problems 454, 455 and 42.

**Every package carries the command line** (ADR-0015, amendment
2026-11-19): three programs in `bin`, `xmip-service`, the runtime library
the .NET surfaces load, and `xmip`, the Rust command line, which links the
runtime and needs neither the library nor .NET. An installer puts `xmip` on
`PATH`: the MSI adds `bin` to the machine's `PATH` while Xmip is installed,
the `.deb` and `.rpm` own the link `/usr/bin/xmip`, the `.pkg` makes
`/usr/local/bin/xmip`; the archive leaves `PATH` to the person. No package
ships `cli.toml`, the command line's document beside it: `--install`
writes one, `Surface = "local"` at the node's local endpoint, where there
is none, and removal keeps it.

**Only an embedded Storage node keeps the stores in its `data/`** (section
7). A node without the Storage role keeps neither and reaches Xmip Storage
over Xmip's TLS (ADR-0063, amendment 2026-10-01); a Storage node in front of
a database server keeps none either, the server's files being IT's. A
one-node deployment is its own embedded Storage node, declaring the Storage
role, so its layout is the one above.

## 7. Three databases, and why — behind Xmip Storage

Decided by the owner, 2026-10-01, validated part by part with the assistant,
and re-decided later the same day.

**Xmip Storage is the doorway.** The nodes declaring the Storage role
(section 3) serve every storage operation — write a Stream chunk, write a
Message, claim a Message, hand it on, write an audit record — and every
other node calls them, never a database directly,
round robin over the Storage nodes (the owner: *to have one or more Xmip
Nodes with role Storage would be a safety… Xmip could just do a round robin
over Xmip Nodes roled Storage*). The records are the cluster's, not a node's
(the owner: *There is nothing local about either RocksDB or SQLite, they are
cluster services running on one or more nodes*; *All DB records have to be
central and clusterable, if one node fails another one should be able to
pick up*).

**Xmip Storage always keeps three databases, one to each data domain,
whatever the backend.** The ruling of 2026-10-01 kept two (the owner: *We
still need the distinction between runtime and administration databases,
regardless of backend database technology*). It is extended, not
contradicted: audit leaves the administration database for a third, the
audit database (the owner, 2026-10-10: *The audit part might be better off
in its own database so it can be hosted on a different set of nodes,
different storage*; ADR-0070, amendment 2026-10-10):

| | The runtime database | The administration database | The audit database |
| --- | --- | --- | --- |
| Holds | the Ledger: Streams in chunks, Messages, Journeys, claims; the state of each Work Process; retry, failure and replay state; the Messages a paused Subscription holds; audit records as first written | administration; operator state; operators' acts, a row for each act asked, with who and when (ADR-0014, amendment 2026-11-13); the cluster's membership, a row for each start of each node (ADR-0056, amendment 2026-11-13); the Subscriptions each Host Service writes from its TOML as it starts ([decided, not built](estate-map.md#shared-subscriptions)) | audit kept over time: each record, its body and the bytes of every Stream it carries, in its writer's chain |
| Optimized for | high write volume, read by key, replay from a known state | what is kept and queried over time | what is kept and queried over time |
| On an embedded Storage node | RocksDB, `xmip-core-persist-rocksdb`, always | SQLite, `xmip-core-persist-sqlite` | SQLite, a store of its own |
| Behind a database server | a database of its own on IT's server | a separate database, which IT may place on another server | a separate database, which IT may place on another server and storage |

**Runtime matter is central** in the runtime database — the Ledger, its
claims and its state — so another node with matching node roles can pick up.

**The administration database holds what must be shared and kept over
time:**

- administration: node registration, cluster membership, installed Modules,
  available Handlers and Extensions, configuration versions and deployment
  state;
- the Subscriptions, written from each Host Service's TOML as it starts and
  never edited there (ADR-0031, amendment 2026-10-02;
  [decided, not built](estate-map.md#shared-subscriptions));
- operator state: what is paused, by whom and when — every node honors a
  pause, a scope's paused on a node kept as one record of the node's, read
  back as it starts (ADR-0014, amendment 2026-12-09); every act an operator takes — pause, resume, retry, dismiss,
  replay — with who and when, each in the table of its own, `operator_act`
  (the owner, 2026-10-13; ADR-0014, amendment 2026-11-13;
  [built, in the assembled service](estate-map.md#operator-acts-through-storage));
- the secrets Locations present, each by name in a table of its own,
  `secret`, each value sealed by Xmip before any store keeps it, so a
  database server holds ciphertext alone, and never read back out (ADR-0019, amendment 2026-10-29);
- no audit: since 2026-10-10 the audit keeper moves audit from the runtime
  database to the audit database, on every backend (the owner, of
  2026-10-01: *RocksDB is the first storage for audit records, then
  transferred to SQLite, RocksDB for speed, SQLite for persistence over
  time* — so the audit database is SQLite on an embedded Storage node). The
  `audit.toml` file sink is to be replaced by this, for the
  tools outside a node as well — the cmdlets, the operation web and
  `xmip` writing to the cluster's Storage nodes (ADR-0062, amendment
  2026-10-01; [decided, not built](estate-map.md#audit-through-storage)); the records
  of a Publication, a Replay and a send are moved so today, by the primary,
  256 at a time ([built, in the assembled service](estate-map.md#audit-keeper);
  ADR-0070, amendment 2026-12-27), and until the rest is built
  every program appends to its `audit.toml`
  ([built, in the assembled service](estate-map.md#program-audit)), and the operating
  system's log stays the fallback (ADR-0062 clause 3).

**They are separate databases and stay separate, whatever engine holds
them.** What follows was said of the first two, and holds for the audit
database as for the administration database. Their access patterns are opposites — one is written constantly and
read by key, the other is written rarely and queried arbitrarily — and one
database serving both serves neither. That holds for RocksDB and SQLite on an
embedded Storage node and for the databases on a server alike.

**What is behind Xmip Storage is IT's to design** (the owner: *The storage
node may or may not carry the SQL storage, it is an IT-infrastructure
question… How IT-infrastructure designs their Database servers is their
concern*). Two forms are decided:

| | A shared database server (option A) | One embedded Storage node |
| --- | --- | --- |
| For | a cluster | a single machine, an edge site |
| What | database servers IT runs on the internal network — PostgreSQL first, through `xmip-core-persist-postgresql`; SQL Server and MariaDB later | RocksDB and SQLite through `xmip-core-persist`, in the node's `data/` |
| Clustering, failover, backup | IT's | **none**: no failover, stated plainly |
| A claim | a conditional update: set the owner where the owner is empty or lapsed | the same condition, in RocksDB on the one node |
| A write counts | once the runtime database has committed it | once it is synced to disk; group commit shares one sync among concurrent writes |

**PostgreSQL is the first database server Xmip Storage supports** (the
owner, 2026-10-01: *Don't leave out the elephant, Postgres*), as a persist
technology, `xmip-core-persist-postgresql`, reusing the PostgreSQL wire
protocol the estate already speaks, `xmip-core-library-postgresql`, which
the PostgreSQL transport and archive target use too — one implementation,
no async runtime (ADR-0011, amendment 2026-11-13). SQL Server follows later, and MariaDB
beside them (the owner, 2026-10-12: *Can MariaDB be a contender to
PostgreSQL and MSSQL so make it a provider for Storage nodes and create
scripts for it*; ADR-0070, amendment 2026-10-12). All three are
[decided, not built](estate-map.md#database-server).

**A node finds its Storage nodes from its TOML** (the owner, 2026-10-01,
asked whether a node should find them from a list of their addresses in its
TOML, tried round robin: *Yes*): the node's configuration lists their
addresses, for example
`[storage] nodes = ["storage-1.example:7443", "storage-2.example:7443"]`, and
the node tries them round robin. It presents its own certificate, from the
cluster's authority, and trusts that authority — `[storage] certificate`,
`key` and `anchors` — and a Storage node serves at `[storage] listen`, the
table shaped as `[operate]` is (ADR-0067, amendment 2026-10-22).

**Each data domain names where it is kept, in a table of its own** (the
owner, 2026-10-10: *I would do it like runtime, storage, connection string.
Same for audit and administration*, and *Yes, better*; ADR-0070, amendment
2026-10-10): `[runtime]`, `[administration]` and `[audit]`, each with
`storage` — `rocksdb`, `sqlite`, `postgresql`, `mssql` or `mariadb` — and
`connection`, the store's path on an embedded engine or the server's own
connection string, for example
`[runtime] storage = "postgresql"`,
`connection = "host=db-1.example port=5432 dbname=xmip_runtime"`. Each
domain may be on another technology and another server; a table left out
is the embedded Storage node's own, under `<data>/storage`;
`[storage.database]` names the secret a server's password is kept under.

Option A is chosen (the owner: *Go ahead*). **Every write counts only once the
database has it durably** (the owner: *Safe way*), the hand-ons between steps
included.

**A Storage node under test** (the owner, 2026-10-01: *for testing purposes
the Xmip Nodes of Storage type can use SQLite in memory for administration
and RocksDB for runtime*) keeps its administration and audit databases in
SQLite in memory and its runtime database in RocksDB, on disk in the test's directory,
so a kill test still proves the runtime database durable.

**The engine is not a node's choice**: an embedded Storage node's runtime
database is always RocksDB (ADR-0015 and ADR-0018, amendments 2026-10-01).

**Configuration is TOML, read as a Host Service starts; the Subscriptions
are shared through Xmip Storage** (the owner, 2026-10-02: *Routes are
defined in TOML, read into Storage at Xmip Host Service startup, read from
Storage when needed and kept in memory until "not used for a while"*, and
*They are shared*; [decided, not built](estate-map.md#shared-subscriptions): a node
routes by the Subscriptions it binds,
[built, in the assembled service](estate-map.md#subscription-routing)). Each node reads its TOML configuration as it starts and
holds its Locations, Work Processes and Send Ports as its **execution
tree**, which `build_execution_tree` in `xmip-core-runtime` builds. Its
Subscriptions it writes into Xmip Storage's administration database, so any
node with a routing role routes a Message another node received; routing
reads them from Xmip Storage when it needs them, compiles their filters and
keeps them in memory until they have not been used for a while. The
operation tools and editors change the TOML file, never a database, and a
changed TOML file takes effect when the Host Service that reads it is
started again, never mid-flight (ADR-0031, amendments 2026-10-01 and
2026-10-02).

**Beyond option A:**

- **Option C** — an embedded engine on each Storage node, Xmip copying from a
  claimed primary to standbys asynchronously, and a witness holding the
  claim on which node is primary. It would bring into Xmip what A leaves to
  IT: ordered replication, a promote command, epoch fencing (each promotion
  raising an epoch, and a write carrying an older one refused), and a loss
  window — writes not yet copied when the primary dies.
- **Option D** — C for the hot runtime database, A for the administration
  database and its history.

**C is built for embedded Storage nodes, drafted on 2026-10-22** (ADR-0056,
amendment 2026-10-22), since A is not built and embedded Storage nodes
round robin alone each keep a Ledger of their own. The Storage nodes listed
settle the primary among themselves; each standby copies the primary's
engine writes in order. If a returning standby cannot resume replay,
it compares sealed records with the primary and requests missing or
changed values. An empty standby receives a full copy. Each keeps the
primary's data keys under its own key-encryption key (ADR-0063,
amendment 2026-10-22). A standby cannot be promoted during a copy
or after an interruption until recovery completes (ADR-0056, amendment
2026-11-04); each promotion raises the epoch, and
a primary of an earlier one is not asked. The default crash election requires every
listed node to answer. An embedded pair with `[storage.witness]` requires
a current grant from a third, independent Xmip endpoint. It waits for
both disks before acknowledging a write (ADR-0056, amendment 2026-12-22).
A primary stopped in order hands
over: every write handed on, its stop drained, it names a standby holding
every one its successor, which keeps the next epoch and is promoted at
once, the former primary not asked once it acknowledged that epoch, which
its stop waits for as long as the successor says it is keeping it, a slow
disk lengthening the stop (ADR-0056, amendment 2026-12-05), and
the former primary follows it on from where it stopped once it is back;
only a Storage node listed follows, by the certificate it proves (the
owner, 2026-11-23 and 2026-11-24; ADR-0056, amendments 2026-11-23 and
2026-11-24), a caller looked for among them only once it proved a node,
and those listed asked again for one none presented at most once at a
time and once a `[tuning] storage_silence` (the owner, 2026-12-02; ADR-0056,
amendment 2026-12-02). A stays the choice for a database server.

**Repeating the mixed Windows and Linux test.** Use the same checkout on
both hosts, including the same test protocol. On Linux, run the following
from the repository with the normal Xmip build environment.

```sh
cargo test --locked -p xmip-core-runtime --features node --test ledger --no-run
```

Use the absolute path of the Ledger test executable printed by Cargo.
Choose an SSH destination already trusted by the Windows host. It must
allow loopback port forwarding in both directions. In a fresh PowerShell
session in the Windows checkout, substitute that destination and path.

```powershell
$env:XMIP_TEST_LINUX = 'builder@example.org'
$env:XMIP_TEST_LEDGER = '/absolute/path/to/ledger-executable'
cargo test --locked -p xmip-core-runtime --features node --test ledger -- `
    blackout::witnessed::the_witness --nocapture --test-threads=1
```

Optionally set `XMIP_TEST_IDENTITY` to an SSH key path. An unset
`XMIP_TEST_LINUX` selects the local process test only. In the mixed run,
the first data disk starts as writer. Run one puts that disk on Windows
and run two puts it on Linux. Each process uses its own platform key
store. The test stops the writer after acknowledging a direct Journey,
waits for the other peer to become primary, checks that a lone disk
refuses a write, restores the writer as standby and verifies delivery.
The reported takeover interval ends at observed primary status. A primary
with a pending receipt still counts as a primary in every exclusivity
check. The test declares the pair ready for writes only when both durable
positions match and the primary has confirmed its standby in that epoch.

By default the witness has its own authenticated Storage listener and
database in the Windows test supervisor. To rotate the two Storage roles
with a third environment arbitrating, set `XMIP_TEST_WITNESS_LEDGER` to
the matching Linux test executable and choose `XMIP_TEST_WITNESS_WSL`
(distribution name) or `XMIP_TEST_WITNESS_HOST` (SSH destination).
Leave `XMIP_TEST_HOST_LOSS` unset for the two writer placements. The
same settings apply to `blackout::witnessed::sustained_traffic_survives_writer_loss`.
The verifier reads witness activity from the selected process. Tunnels
carry the mutual TLS connections. This test kills processes. A whole-host outage needs a
third physical host for the witness. The separate witness-loss test runs
with the local Ledger suite and restores the same witness database.

**Incremental standby recovery.** Run the Ledger test
`blackout::witnessed::a_new_history_after_blackout` locally. It seeds
64 matching chunks, restarts both processes on the same disks, checks
the snapshot entry count and reads back every chunk. For a missed
replay window, the persistence tests under `standby::tests::catch_up`
check value transfers, deletions, concurrent writes and interruption.
The mixed sustained traffic test reports snapshot entries on rejoin.
Zero entries still involves exchanging comparison metadata.

**One-way network failures.** With the same binaries and environment,
run the following from the controller.

```powershell
cargo test --locked -p xmip-core-runtime --features node --test ledger -- `
    blackout::witnessed::partition::one_way_loss --nocapture --test-threads=1
```

Both processes stay alive. Test relays delay encrypted bytes in one
direction on existing and new connections. The control channel and
single-endpoint clients bypass the relays. Each run checks both primary
flags, requires fencing before takeover, and races distinct writes against
both stores. During a replication split neither disk can acknowledge a
write. After recovery exactly one must succeed and the previously
acknowledged Message must still be readable.

On one host both stores share the witness path. Blocking it must leave
neither authorized. With two hosts each store has its own path to the
same witness. Run both writer placements with requests and replies
delayed in turn. The mixed test also isolates only the writer's witness
path while replication remains connected. The new primary must resume
writes before that path is restored and retain ownership when delayed
traffic returns. Status samples and write probes cover these fault
sequences under the clock and witness assumptions in ADR-0056.

**Clock disturbances.** Use the same Ledger binaries and SSH settings.
Run once with the witness continuously open, then reopen its durable
database at the changed time. Run locally on each OS without the SSH
settings as well. The injected wall clocks affect only test instances.
Elapsed time, TLS validation and the machines' clocks continue normally.

```powershell
$filter = 'blackout::witnessed::partition::clocks::'
cargo test --locked -p xmip-core-runtime --test ledger -- $filter --nocapture --test-threads=1
$env:XMIP_TEST_REOPEN_WITNESS = '1'
try {
    cargo test --locked -p xmip-core-runtime --test ledger -- $filter --nocapture --test-threads=1
} finally {
    Remove-Item Env:XMIP_TEST_REOPEN_WITNESS
}
```

The Storage test moves the two clocks by opposite offsets of one
minute, reverses them and restores normal time. The witness tests
compare a stable clock with one-minute steps in both directions during
a replication split. The mixed test cuts only the incumbent's access
to the witness and requires the other store to take over. When the
workers share one relay, either may win after fencing. A primary
waiting for its standby still counts for exclusivity. The separate
write probes require both isolated disks to refuse acknowledgement.

**Witness restart.** Each embedded witness grant and renewal records the
current opening identifier and remaining term with its token and fence.
The term follows the configured or calculated renewal interval. A shorter
renewal preserves any longer outstanding deadline. Ordinary Journey
claims retain their previous format.

When the witness reopens, it counts the stored term from the new opening
using elapsed time. It refuses to renew the previous grant. Even a retry
with the same token must wait for expiry. Each further restart starts
that safety interval again. Time offline earns no credit. This can add
one full term after a long outage, but a wall-clock correction adds
nothing to it. ADR-0056 still requires bounded elapsed-clock drift and
one authoritative witness database per set.

**Upgrading an existing witness.** Earlier held grants identify the
Storage process but contain no duration. The witness refuses them
because their old wall deadline cannot establish safe expiry. Plan a
coordinated outage for such a set. Stop and fence both stores, disable
automatic restart of old configurations and verify no writer remains.
Assign the same unused nonzero `storage.witness.set` to both stores on
the upgraded witness before starting either. Keep the existing data
disks and witness database. Never change just one member or allow the
old set to return. A new installation needs no migration.

**Optional physical writer loss.** Build the same test executable on an
independent Linux witness machine. Keep the Windows controller and its
standby online. Use the SSH settings above and set these additional
variables in the controller session before the same test command.

```powershell
$env:XMIP_TEST_WITNESS_HOST = 'builder@third-host.example.org'
$env:XMIP_TEST_WITNESS_LEDGER = '/absolute/path/to/ledger-executable'
$env:XMIP_TEST_HOST_LOSS = 'rehearsal'
```

Rehearsal kills only the Linux writer process. This can share a host with
the separate witness process and never constitutes a power-loss result.
The writer keeps disposable test disks beside its test executable. Use a
writable, persistent build location and keep the same executable through
the restart. The returning supervisor removes only this run's marked test
directory. An aborted run may leave it for inspection.

With only two physical hosts, run the witness in an independent WSL2
distribution on the Windows standby host. Set `XMIP_TEST_WITNESS_WSL`
to its distribution name and `XMIP_TEST_WITNESS_LEDGER` to a Linux path
inside that distribution. This selects WSL in place of the SSH witness.
To test sustained input during process loss use the same Windows and
Linux test setup with `blackout::witnessed::sustained_traffic_survives_writer_loss`.
It runs both writer placements, checks application receipts by Journey ID
and bytes, and counts repeated sends separately. Missing or unexpected
Journeys fail verification. A repeated key means that the receiver needs
idempotent handling even if every acknowledged Journey completed.

**Prolonged Storage outage.** Set the outage in seconds for the
sustained traffic test. Without this setting the test restores the
writer immediately after the survivor refuses an isolated write.
Run locally on each OS, then with the mixed SSH settings above.

```powershell
$env:XMIP_TEST_STORAGE_OUTAGE_SECONDS = '125'
try {
    cargo test --locked -p xmip-core-runtime --test ledger -- `
        blackout::witnessed::sustained_traffic_survives_writer_loss --nocapture --test-threads=1
} finally {
    Remove-Item Env:XMIP_TEST_STORAGE_OUTAGE_SECONDS
}
```

The test kills the writer after at least 64 orders. The source continues
to offer distinct orders, pacing new attempts over the requested outage.
It retains refused orders by number until the controller proves a
two-copy write. This models a sender that can reproduce its inputs.
The survivor must refuse isolated writes throughout the outage and
keep contacting the witness. After rejoin the sender retries retained
orders and adds 64 fresh orders. Each source number must match exactly
one completed Journey and one destination receipt with the correct
bytes. The Send queue must drain. The outage covers a Storage process
with an intact disk. The source, receiver and witness remain running.

**Loss of one embedded Storage disk.** Use the same command with the
filter `blackout::witnessed::sustained_traffic_survives_permanent`.
The two cases kill the primary or standby and start its replacement
with an empty directory and fresh key store. The old directory stays
unused until test cleanup. The replacement must receive a snapshot,
catch up and confirm a durable write. The same receipt checks apply.
By default the standby stays offline for twice the test's Storage
timeout. Set `XMIP_TEST_STORAGE_OUTAGE_SECONDS` to choose another
duration, including zero for immediate replacement.

While the standby is disconnected, the primary refuses new Ledger
writes before queuing them. A write already committed locally waits
for the standby to confirm its durable position in the same epoch.
This can outlast a client request while the witness renews ownership.
If ownership expires first, the writer stops without acknowledging
the write. Recovery reopens the Ledger before serving further work.

After promotion a client's preferred node can have returned as a
standby. If it explicitly refuses the first Stream write as standby,
the client can start that Stream on another configured store. Any
accepted operation or uncertain reply fixes the statement to one store.
Later chunks and the Publication cannot move independently.

When a single-Message Publication loses its reply, the Receive result
can include the attempted Message and Journey IDs. The drill keeps them
with the source order until a two-copy write proves recovery. Before
retention removes records, it checks those IDs in the recovered Ledger.
It retries an absent Publication and follows the original Journeys for
a complete one. A failed read or partial match stops verification.
The receiver must still report exactly one matching receipt per order.
This requires a source that retains the attempt across retries. A new
anonymous Stream cannot be identified as a retry by its content alone.

This tests Xmip's two-copy guarantee. Recovery of an external database
remains the database administrator's responsibility.

The physical test with WSL needs WSL localhost forwarding. The witness stores its database
in its own Linux test folder. Rehearse before cutting power. This layout
can verify losing the Linux writer only. A loss of the Windows machine
would also remove the witness.

For physical mode, use a dedicated Linux writer cleared for an abrupt
power cut. An independent third host for the witness is preferable. Ensure an operator
can power it back on and SSH will return without interactive login. Set
`XMIP_TEST_HOST_LOSS` to `physical` and run the test with output visible.
Wait for READY before cutting writer power. Wait for RESTORE before
powering it on. The test never controls power. It verifies a changed
Linux boot identity, reopens the original disk, checks that the returning
node follows, then verifies a new write and the original Journey.
It rejects a shared Linux boot identity for the writer and witness.
Verify physical separation and the actual power interruption independently.
Each manual phase allows fifteen minutes. Close the test shell afterwards
to discard the test environment variables.

**Rejected: option B**, an embedded engine on a shared disk. RocksDB is not
supported on network file systems.

The owner chose RocksDB and SQLite as the embedded engines on 2026-09-25
(ADR-0015, amendment); each is a technology under `xmip-core-persist`, so a
device build, which keeps no store, leaves both out.

**Encryption** (the owner, 2026-10-01: *Xmip encrypts to Xmip Node with
Role/Type Storage, from there it is the IT infrastructure/operations to
decide*; and for the embedded Storage node, *Well then Xmip has to support
encryption of that*): everything between a node and a Storage node travels
over Xmip's own TLS; behind a database server IT runs, encryption at rest is
IT's and operations' decision — SQL Server's Transparent Data Encryption or
encrypted disks, for example; on an embedded Storage node, test nodes
included, Xmip encrypts its own files at rest itself (ADR-0063 clauses 1 to 3,
amendment 2026-10-01).

**On an embedded Storage node both are encrypted, above the engine**
(ADR-0063 clause 2). Persist's
`EncryptedStore` seals every record with AES-256-GCM before either engine
sees it and looks it up by a keyed hash, so neither file holds what is stored
or what it is stored under; the data key is wrapped by the key home,
`xmip-core-secret`. The cost is stated rather than hidden: the management
store is a table of sealed records, so "queried arbitrarily" is answered by
reading records through persist, not by SQL over the file, and a query the
administration views need is an index persist keeps for it.

**Laid-out columns, in the clear** (the owner, 2026-10-09: *Store it in the
clear*; *All columns shall be laid out*). Each table a
search reads — Journey, Message, held, Dead Message Queue, audit and
administration — keeps every single value of its record in a column of its
own, in the clear, beside the body: identifiers as the keys are kept, names
and words as text, times, states, counts and flags as they are. A list — a
Journey's entries, a Message's Sections and context, an audit record's
properties, a Dead Message's declines — is never a table of its own; it
stays in the body. On a database server they are columns with indexes
(`storage::schema`, `deploy/database/<server>/`); on an embedded Storage
node, whose engines have no columns, each index is kept as entries of its
own, their values in the clear as the server's, written in the record's
own batch, the records themselves still sealed. `XmipStorage::query` asks
one typed question of one index (`module/platform/persist/README.md`,
*Laid-out columns*; the amendment drafted for ADR-0063 waits on the owner).

**Every database records its schema version** (open problem 41; ADR-0015,
amendment 2026-10-20) in a table of its own, `schema_version`, a row for
each version it has held. A release's schema only adds to the one before —
a table, a column, an index — and its upgrade is generated as the
difference, `04-<domain>-upgrade-<from>-<to>.sql` beside each server's
scripts, which IT runs; an embedded Storage node steps its own databases as
it opens. A database newer than the build is refused in words, and each
node publishes the version each of its databases holds at
`<node>/storage/<domain>`.

### Record identifiers are UUIDv7

**Every record in each database is keyed by a UUIDv7**, per RFC 9562: the
timestamp leads, so records written in sequence land in sequence and a range
over identifiers is a range over time. The reasoning, the two boundaries an
integrator meets (.NET's `Guid` byte order, SQL Server's sort order) and the
two cautions are `module/platform/persist/doc/record-identifier.md`.
The engine is keyed by a keyed hash of the identifier, not the identifier
(ADR-0063), so the ordering holds for the identifier and not on disk; the same
document says what that costs.

## 8. Desired state

Xmip supports Desired State Configuration for installation and node
configuration through two technologies, **Microsoft DSC v3** and
**Ansible**. Both are operating-system agnostic (the owner, 2026-10-02:
*Microsoft DSC 3+ as Ansible is OS agnostic, just different technologies*):
each deploys a node on Windows, Linux and macOS alike, and a site chooses
the one its IT runs. Neither is the other's fallback (the owner,
2026-10-21: *dotnet is cross platform, so is Blazor, MAUI and DSC. We keep
Ansible and other tech for familiarity and support for the project.*).

Desired state tooling installs the package and brings a node to its configured
state: directory layout, persistence and management store paths, module folder,
node TOML, service registration and running state.

**A cluster's configuration is one `cluster.xmip`, sliced to each node as it is
deployed** (the owner, 2026-10-03: *There is one xmip.toml file per cluster.
When deployed the sections regarding a node will be sliced to that node*;
ADR-0031, amendment 2026-10-03): desired state writes each node the
cluster's shared sections and its own `[nodes.<name>]`, the node's value
winning where both say one. Every outward and hardware assumption — the TCP
segment, the segments a chunk holds, the receive pool's threads per
hardware thread, idle times, the most one caller's turn on a Receive
Location takes, the Storage client's timeouts — is configured there, per
cluster and per node, under `[tuning]`.

**What a node favors, speed or resources, is one setting**, `[tuning]
favor` (the owner, 2026-12-05: *Speed vs resource usage*; ADR-0031,
amendment 2026-12-06), for the cluster and for each node, the node's own
winning as with every key. `speed`, the default, keeps every key at its
default; `resources` moves the defaults of the keys whose meaning says so,
today a Receive Location's pool, one thread a hardware thread against two,
and no other; a key set by hand wins over either. Measured on one Linux
laptop of 20 hardware threads, the getting-started node with Storage in
memory and its files side by side, `resources` against `speed`: 2,000
files of 1 KB with 77 to 78 MiB of memory at the peak against 104 to 108,
2.5% fewer files a second; 20,000 with 209 MiB against 278, 4% fewer;
1,000 of 100 KB with 127 MiB against 144, as fast; and 3 to 4% less
processor time a file throughout.

Each key that might trade one for the other was measured the same way, a
value either side of its default. A figure is against the default's; a
blank is the default's within its spread, some 3%.

| Key | Default | Tried | Files a second | Processor time a file | Memory at the peak |
| --- | --- | --- | --- | --- | --- |
| `receive_threads_per_hardware_thread` | 2 | 1, what `resources` sets | 2 to 4% fewer | 2 to 5% less | 12 to 27% less |
| | | 4 | 5 to 8% fewer | 9 to 13% more | 5 to 11% more |
| `node_receive_threads_per_hardware_thread` | 4 | 1 | 2 to 6% fewer | 2 to 4% less | 12 to 28% less |
| | | 2, 8 | | | |
| `receive_chunks_per_thread` | 8 | 2 | 5 to 9% fewer, 1 KB files | 5 to 7% less | 11 to 14% less |
| | | 32 | | | |
| `send_threads_per_hardware_thread` | 2 | 1 | 7 to 9% fewer | 7 to 10% more | 4% less |
| | | 4 | | | |
| `send_chunks_per_thread` | 16 | 4, 64 | | | |
| `segments` | 44, a 64 KB chunk | 11, 16 KB | | 12 to 16% more, 100 KB files | 7% less |
| | | 176, 256 KB | | 2 to 5% less, 100 KB files | 7 to 9% more |
| `receive_idle`, `send_idle` | 1 minute | 5 seconds | | | the same twenty seconds after a burst, its threads ended |

`resources` moves neither the node's carries at once nor the chunks held
for each, which spare as much as the pool: the node's ceiling, the most of
one Message it holds whole and above which a Message is large, is the
smaller of its byte budgets, which those keys make, so favoring resources
through them would change what the node takes, on that laptop from 41 MB
to between 5 and 21, not only what it costs. Fewer send threads cost
processor time rather than spare it, a smaller chunk costs processor time
a byte, and a shorter idle ends threads but keeps their memory.

Storage sends writes as they arrive. For idle links the node starts with a
silence budget of one fifth of `storage_timeout`. Each successful remote
standing request measures connection setup, TLS and the reply. The first
sample seeds that peer's estimate. Subsequent samples contribute one
quarter each. The node adds four times the slowest estimate to the initial
budget, capped at `storage_timeout`. The automatic heartbeat interval is
one tenth of that budget, shortened if necessary to fit ten beats within
an explicit silence interval. A fixed heartbeat allows at least ten beats
before automatic silence.

Set `storage_beat` or `storage_silence` independently in cluster or node
`[tuning]` to override the calculation. An explicit node value wins for
that key. When setting both, allow room for the beat and network delays.
An open follow connection keeps the read bound it used at setup.

A witnessed Storage pair calculates its renewal interval from peer silence
and witness response time. Override `storage_witness_renew` independently
in `[tuning]` to change the ownership period without changing heartbeat or
failure detection. A shorter interval increases witness writes and leaves
less room for delays. Promotion still requires an exclusive grant and new
writes still require both durable copies.

On contention the witness reports time remaining at the point it decided
the claim. Each standby schedules its retry by elapsed local time. No node
compares its wall clock with the witness clock. Peer discovery shares the
wait, capped by the current silence interval or `[tuning] storage_witness_retry`.
A returning primary can still be followed. Only the next successful claim
can authorize promotion. Update the witness before its Storage peers so it
can answer the reservation request as well as ordinary claims.

An idle node costs some 3.5 ms of processor time a second, its threads put
on a processor some 28 times a second. The keys that pace it do little:
`receive_sweep` and `send_scan` at 10 seconds take 1 and 3 of those times
off, all of `receive_sweep`, `send_scan`, `work_scan`, `storage_beat`
and `sync_beat` set long together 4 of them and 7% of the
processor time, and `work_scan`, `storage_beat`, `sync_beat` and
`operate_act` alone none on a node without a Work Process, a standby or a
cluster link. The rest was two threads that no key paces. One of them, the
held work's, has slept until it is woken since 2026-12-28; the other
publishes the node's snapshot (open problem 335). The figures are from
before that day.

Not measured, and why: `work_threads_per_hardware_thread`, as the Send
pool's kind, on a node with a Work Process; `large_threads` and
`large_chunks_per_thread`, which only large Messages use;
`storage_kept`, `storage_unwaited` and `storage_writer_kept`, which hold
memory for a Storage node serving others; and the bounds — timeouts,
handshakes, connections, `pressure_window`, `exhausted_share`,
`failed_window` — which say how long or how many before something is
refused or said, not what the node spends. `RocksDB`'s own memory, its
memory tables and block cache, is no key yet: memory tables of 16 MiB
against 64 held 4 to 11% less at the peak and cost 100 KB files 8 to 16%
more processor time; a block cache of 8 MiB against 32 changed nothing
through a burst (open problem 334).

**Sizing Receive receipts.** A Receive Location keeps the receipt of each
identified record for its `receipts_kept`, 24 hours by default. Set it longer
than the source's replay horizon. Allow for the distinct records of the whole
window: the two values of a receipt use 88 bytes before keys, database
overhead, replication and encryption.

```toml
[receive_locations.limits]
receipts_kept = "168h"
```

See “Receive receipts” in [the runtime model](runtime-model.md) for expiry
and recovery.

**Desired state configuration does not replace Xmip TOML.** It orchestrates
installation and places the configuration; the TOML remains the node and runtime
configuration source. A configured node has Xmip installed, its store paths
present, config and module folders present, node TOML present, and the service
registered and running where services are supported. A package gets a node
there with `xmip-service --install` (section 6), and desired state that
installs a package inherits it.

Each technology has its folder under `deploy/dsc`: `msdsc` and `ansible`,
and each holds the same environment templates — Microsoft DSC v3's
`deploy/dsc/msdsc/environment`, Ansible's playbook `environment.yml` with
the roles `xmip_name` and `xmip_node` — each for Windows and AlmaLinux alike
(ADR-0015, amendment 2026-10-21). Given a cluster's `cluster.xmip` and the
machines, they give the DNS server the names of the cluster and its nodes,
and each node machine its account, its slice — sliced and signed on the
machine the environment is deployed from by `xmip-service --slice --cluster
--bind --nodes --authority`, with the environment's authority, kept in its
private state's `authority` folder and made there where none is, and
shipped with that authority's certificate alone, so a node never slices
and runs only a slice its cluster signed (ADR-0031, amendment 2026-11-06)
— its certificate, key and anchors from that authority — issued into the
private state by `New-XmipCertificate -Node`, `xmip_operate.h` section 22,
since a node starts no provisioner yet, as is the operator certificate of
the account deploying — who holds which role on it, the snapshot the
deployment gives (ADR-0009, amendment 2026-12-26) — the estate's package,
whose `xmip-service --install --account` registers and starts the service
as the node's account, a firewall opening for exactly the ports
`xmip-service --listening` says, restricted beside it to the openings
`xmip-service --openings` says of the firewall the cluster's file names in
`[environment] firewall`, each `<inbound|outbound> <port>/<tcp|udp> <far
end>`, asked on the machine deploying, where that file is (ADR-0028,
amendment 2026-12-08), and its service running — started with
the environment's other nodes together, since none accepts work before its
Xmip Storage, and no Storage node before every one its cluster lists
(ADR-0015 and ADR-0056, amendments 2026-11-11) — and running the slice it
was shipped, as `xmip-service --activation` says, since a correctly signed
slice a node cannot start is refused and the node runs the last one that
ran (ADR-0031, amendment 2026-11-12). A node the deploy restarts is
restarted once, after the last step that changes what it runs, and waited
for once until it is ready, as `xmip-service --readiness` says by what it
published since its start now, before the next is restarted: a Storage
node restarted comes back a standby, and its primary, stopped in order,
hands over to a standby ready and following at once (ADR-0056, amendments
2026-11-23 and 2026-11-24). Each slice has
every Receive Location and Send Port the file designs placed over the
environment's nodes by `xmip-core-configure`'s one placement and bound to
the far ends the environment names (ADR-0028, amendments 2026-11-22 and
2026-11-25), and
every Work Process on each node serving its stage; work no node of the
environment satisfies is refused (ADR-0056, amendment 2026-11-13). Where a
cluster runs on virtual machines is its own file's `[environment]` table,
which slicing gives no node (ADR-0031, the second amendment of 2026-11-25):
the network, the domain, every machine's defaults, the machines that differ
or run no node, and the far ends. `Deploy-XmipEnvironment -Path <cluster
file>` reads the same file, names the environment for the cluster that file
declares, takes the technology and the hypervisor as parameters, msdsc and
the host's kind where left out, and the host's facts as defaults it keeps,
and writes the YAML each technology
reads, DSC's parameters or Ansible's inventory; the environment keeps the
technology that made it, in its private state and in each libvirt
machine's record, and refuses the other (ADR-0015, amendments 2026-11-11
and 2026-11-25).
Nothing in YAML or a template reads,
slices or writes the configuration: `xmip-core-configure`'s one slicing does
(`module/platform/configure/doc/cluster-configuration.md`), and the node
reads the document `xmip-core-configure` reads
(`module/platform/configure/doc/node-configuration.md`).

**A cluster's file says where it runs in its `[environment]` table alone**
(the owner, 2026-10-21: *one TOML file that can be run for tests regardless
of node faking or actual nodes*; 2026-11-25: *I still don't get why there
is a need for two files?*; ADR-0028, amendments 2026-10-21 and
2026-11-25). Its nodes, their roles, the Storage nodes each reaches, by
name, the operate listener on the wildcard address, its certificate's paths
relative to the configuration, and the table no node is given — and no
machine's address, no absolute path. The file names its cluster: its
`[service] cluster_name`, or, where it declares none, its `[service]
short_name`, one rule, `configure::cluster::cluster_name`, which every reader
asks. A slice for another name is refused (`configure::slice_named`), so
`--cluster` on a machine, and anything else that names the cluster, says the
name the file declares, where the file declares one; a node's slice always
carries `cluster_name`. The System Tests' own file is such a file, the
System Tests and the Systems Tests run from it as local processes or on the
virtual machines its table describes; the
estate root's `cargo test --test deploy` slices it for every node it
declares and reads each slice as `xmip-service` does.

**The machines an environment runs on are templates too, one per
virtualization technology** (the owner, 2026-10-09: *template for virtual
nodes via selected tech, mine happens to be Hyper-V on Windows*; *DSC is not
a lab, it is templates on how to create Xmip environments*). Microsoft DSC
v3's first is `deploy/dsc/msdsc/hyperv`: an internal switch with NAT, and for
each machine a generation 2 VM that installs its operating system unattended
from the publisher's ISO (*the lab shall install from the ISO's*), with a
generated `autounattend.xml` for Windows or kickstart for AlmaLinux, built
from Xmip's own resources, `Xmip.HyperV/Network` and `Xmip.HyperV/Machine`,
PowerShell 7 behind manifests as the libvirt template's are, each answering
what is not there yet as absent (ADR-0015, amendment 2026-11-11). Its
second is `deploy/dsc/msdsc/libvirt`, for a Linux host's KVM, and Ansible
makes the same machines with its role `xmip_machine`. What a network, a
pool, a domain, a kickstart or an answer medium is, is written once, in
`deploy/dsc/machine`, which both technologies ask; one machine installs at
a time, and each AlmaLinux machine is given an SSH host key made where the
environment is deployed from, so every login to it is checked against a
known key (ADR-0015, amendment 2026-11-11). What runs inside a machine once
installed belongs to the environment templates above.

**A machine that exists is the first kind of target** (ADR-0078 clauses 3
and 6; ADR-0015, amendment 2026-12-09), [decided, not built](estate-map.md#node-adding):
in the VS Code extension a node is resolved by naming a machine — physical,
or made by any hypervisor, VMware's among them — by its address and a login
over the Secure Shell (SSH) or Windows Remote Management (WinRM), or a
hypervisor whose machine the templates above make.
The same templates install the package there, give the node its slice, the
authority's certificate and its node certificate, all issued where the
cluster's authority is held, and start it; the machine's address and login
are kept with the authority, never in `cluster.xmip`. Removing a node takes
it out of `cluster.xmip`, uninstalls it through the same templates, revokes
its certificate and archives what it held. Open problems 456 and 457; a
template that makes VMware's machines is open problem 326.

## 9. Recovery

Xmip runs on computers, and computers fail. A Work Process may be short-lived
or may represent a Journey over time, waiting for information, decisions,
replies, timeouts or other Events.

**A Journey continues regardless of routing, processing, waiting, retries or
elapsed time.** Messages accumulate context and reference immutable Streams;
Assignment and Transformation create new Message generations, and new Streams
only when content changes. Work continues until it leaves Xmip and the departure has been
audited.

What must be persisted to resume safely:

```text
Journey state        where the work is
Checkpoint           the last safe execution point
Wait conditions      which Events or correlations it is waiting for
Claim                which node holds it, and until when
Deduplication record which source fingerprints and Messages were already accepted
Audit position       how far the work has been audited
```

The flow:

```text
Xmip Service starts
    -> read configuration
    -> validate the execution tree
    -> start Host Services, which load Modules and register capabilities
    -> start each Host Service's pools
    -> find lapsed work: claims nobody renewed
    -> claim it through Xmip Storage
    -> restore the checkpoint
    -> resume, or keep waiting
    -> continue the audit
```

**Recovery is cluster-scoped.** Any capable node may resume work if it can
satisfy the required capabilities. **The same Journey must never be recovered by
two nodes at once**, and claims through Xmip Storage see to it (the owner,
2026-10-01).

**A claim is a time-limited conditional update in the database behind Xmip
Storage** — set the owner where the owner is empty or lapsed — renewed while
the work runs. A node that dies stops renewing; its claims lapse, and any
other node capable of the work claims it and resumes from the last finished
step. Two nodes cannot both hold it, because the update is conditional in
the one database every Storage node is in front of. The owner recalled this
as the old exclusiveness; the word is ADR-0024's, a claim.

ADR-0024 retired the cluster-wide lease: a lease in per-node persistence
proves nothing to another node.
ADR-0024's claim at the endpoint settles arrivals and nothing here, because a
Journey mid-flight is Xmip's own state and has no endpoint to claim it at.
The database behind Xmip Storage is that missing one place, and a
time-limited claim is right there for the reason the endpoint's own claims
end on their own — a dead holder must let go without anyone's help (ADR-0024,
amendment 2026-10-01).

**Every hand-on is one atomic write**: the step's result, the next Journey
and the claim released, together. On start a Host Service starts its pools,
finds lapsed work, restores checkpoints, resumes or keeps waiting, and
continues the audit. **Shutdown drains** and gives its claims back
explicitly, rather than leaving them to lapse (ADR-0018 clause 12). **The
Xmip Service dying stops no work** (ADR-0018 clause 5). **A Storage node
dying stops no work either** while another is left: every node reaches the
next one round robin. **The database server's failover is IT's.** One
embedded Storage node alone has none: while it is down, its site stores
nothing. Several are a primary and its standbys, and with no witness a
primary that vanishes is waited for, not replaced: the site stores nothing
until it is back (section 7, *C is built for embedded Storage nodes*). A
primary stopped in order loses nothing and stops no work: a standby ready
and following succeeds it at once (ADR-0056, amendment 2026-11-23); one
killed loses the writes it had not handed on.

### What Xmip does, and what the infrastructure does

The owner, 2026-10-01: *Now we are getting into failover and load balancing
which will be IT-infrastructure functionality, unless you think it is easy to
implement.* The split agreed, as re-decided later that day:

| Xmip | IT infrastructure |
| --- | --- |
| Xmip Storage: the storage operations every node calls, on one or more Storage nodes | the database server behind them: its clustering, failover and backup |
| round robin over the Storage nodes | load balancing incoming traffic |
| claims: conditional, time-limited, renewed while working | |
| one atomic write per hand-on, counted once the database has it durably | |

Replication between Storage nodes, a promote command and epoch fencing are
not Xmip's under option A; they are option C's, recorded in section 7, and
implemented for embedded Storage nodes. The database administrator
chooses the policy. Without a witness, use planned handover. With a
witness, the standby can take ownership after the prior grant expires.
The witness has no payloads. Both data copies must persist new writes.

Xmip cannot own every bad decision in configuration or custom code, but it
mitigates avoidable loss:

- persist before acknowledging external completion where required;
- checkpoint before waiting;
- checkpoint before externally visible side effects where possible;
- deduplicate where receive or failover can replay work;
- audit the Journey.

## A device that cannot host a node's listeners

Checked 2026-10-13 against what exists, not assumed: a microcontroller that
can run Xmip's own HTTP/2 and TLS hosts a node's operate listener like any
node — HTTP/2 over TLS 1.3 is served from an ESP32 in Rust today
(<https://c410-f3r.github.io/thoughts/esp32-server-distributing-http2-streams-over-tls/>),
though no example yet shows the client certificate Xmip's mutual TLS asks
for. A smaller one, without a network stack or an operating system to carry
HTTP/2 and TLS (ST's own answer for gRPC on STM32:
<https://community.st.com/t5/stm32-mcus-embedded-software/grpc-on-stm32/td-p/780672>),
is an endpoint: a Party's device a gateway node reaches through a transport
it speaks — MQTT, CoAP, a serial line — and the gateway is what the operator
surfaces operate. Which chips are which is `doc/planning/compatibility.md`'s.
