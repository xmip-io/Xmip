# The Xmip estate

358 repositories are declared and 314 of them are
mounted in this working tree.

**Generated from `architecture.toml` and from the `.gitmodules` files
of the estate, by `New-XmipEstateMap`.** ADR-0020 clause 5 rules that
a document listing repositories is a second source of truth and will
be wrong within a week; a view of the manifest is not a second source
of it.
`test/EstateMap.Test.ps1` regenerates this file and fails when the
committed one differs. Edit the manifest and regenerate — an edit made
here is lost.

**Maturity is declared, not observed.** It is what the manifest says
about a repository, never what the repository contains, and the two are
known to disagree.

[`repository-model.md`](repository-model.md) section 7 draws where the
modules mount and says why. This is the whole estate, including every
technology, and whether each one is composed here.

Mounted here and not repositories of the estate: `xmip-template-dotnet`,
`xmip-template-rust`. They are declared under `crate.template` rather than in
the estate tree, and are counted nowhere below.

---

## The count

| Domain | Declared | Mounted | Not mounted |
| --- | ---: | ---: | ---: |
| Foundation | 9 | 9 | 0 |
| Library | 1 | 0 | 1 |
| Capability | 23 | 23 | 0 |
| Operation | 15 | 14 | 1 |
| Platform | 4 | 4 | 0 |
| Example | 4 | 4 | 0 |
| Technology | 302 | 260 | 42 |
| **Total** | 358 | 314 | 44 |

| Maturity | Declared | Mounted | Not mounted |
| --- | ---: | ---: | ---: |
| planned | 1 | 0 | 1 |
| reserved | 43 | 0 | 43 |
| scaffolded | 314 | 314 | 0 |

## Modules sharing a repository

380 modules are declared across 358 repositories.
Each module below has its own Cargo package and shares its repository history.

### xmip-core-context-operation

- xmip-core-assign
- xmip-core-demote
- xmip-core-promote

### xmip-core-path

- xmip-core-path-dot
- xmip-core-path-index
- xmip-core-path-json-pointer
- xmip-core-path-jsonpath
- xmip-core-path-regex
- xmip-core-path-xpath

### xmip-core-resilience

- xmip-core-resilience-bulkhead
- xmip-core-resilience-circuit-breaker
- xmip-core-resilience-fallback
- xmip-core-resilience-rate-limit
- xmip-core-resilience-retry
- xmip-core-resilience-timeout

### xmip-core-route

- xmip-core-route-content
- xmip-core-route-context
- xmip-core-route-contract
- xmip-core-route-header
- xmip-core-route-metadata
- xmip-core-route-party
- xmip-core-route-regex

### xmip-core-transform

- xmip-core-transform-xslt

**Mounted means composed as a submodule, and composition happens at two
levels** (ADR-0016, amended 2026-09-07). The root `.gitmodules` composes
the modules under `module/`, `test/` and `template/`, the SDK at `sdk/`
and the examples under `example/`. A technology is
composed by its own parent capability, inside that repository, so the
root cannot see it and this map reads each parent as well. A technology
reported as not mounted is one its parent does not compose — not one
the root forgot.

---

## What is built

One state per user-facing capability, declared in the manifest's
`[implementation]` table: built, in the assembled service — `xmip-service`, or
for an operator's act the surfaces that operate it; built, not in the
assembled service; decided, not built; or open. A document that promises one
cites its state beside the promise, as a link to the entry here, and
`test/Documentation.Test.ps1` fails a citation whose words the manifest does
not say. The requirement stays in the document; this says how much of it is
true now, and changes in the same change as the code that changes it.

### Built, in the assembled service

#### `arrival`

**Receiving a Stream through a node's gates and publishing its Message.** The
runtime receives through a linked transport, identifies, authenticates and
authorizes, writes the Stream to the Ledger in chunks and publishes a Message
with what it learned in its context. Nothing a transport hands over is
dropped: what it observed of the sender (the socket peer, the request line,
the certificate a TLS handshake verified) and its headers reach the first
gate, and the headers the Message Context. `xmip-service` links the identify
technologies that need no configuration (`certificate`, `ip`, `jwt`,
`api-key`, `username`), the `circumstance` authenticator in every build, the
`mutual-tls` authenticator and the `location` policy, and its tcp terminates
TLS where a Receive Location says `tls = true`, presenting the node's
`[provision.receive]` certificate and verifying a client's against its
anchors, the handshake read under its own bound: a Receive Location accepting
`mutual-tls`, narrowed by `accept.party` to Parties `[[parties]]` declares,
each with its UUIDv7 id and its identities by mechanism and purpose, receives
a Stream from such a Party and refuses any other at authentication, auditing
the refused attempt with its claim; and a file Receive Location accepting
`circumstance` receives a dropped file, the `location` policy admits it and
the Send Location the node starts, and a file Send Location writes it in the
directory its address names under the name it was dropped under. No
authenticator a secret store sets up is linked, so a Location accepting a
password-shaped mechanism is refused as the node starts (open problem 33).
Records: ADR-0019 (amendments 2026-10-19 and 2026-10-20), ADR-0024 (amendment
2026-10-20), ADR-0033 (amendments 2026-10-19 and 2026-10-20), ADR-0050
(amendment 2026-10-20), runtime-model.md section 5.

#### `arrival-validation`

**Validating bounded Messages at a Receive Location and its Port.** With
`receive-contracts`, `xmip-service` links the standard validators and path
units. Startup opens each configured Contract once per active Location. After
identity checks, the Location validates the external format. The Port
validates the result of the Location's steps. Failure stops publication.
Decoding without validation, large-message Contracts and Send Location
Contracts still block startup. Records: ADR-0042, ADR-0031 (amendment
2026-10-05).

#### `artifact-scope`

**A reading names its artifact by kind and name.** Every scope a node
publishes names its artifact by kind and name beneath its node, each name
percent-encoded (`node::artifact`): a Receive Location beneath its Receive
Port, `…/ReceivePort/<name>/ReceiveLocation/<name>`, a Send Location beneath
the Send Port it leaves by, `…/Subscription/<name>`, `…/WorkProcess/<name>`,
an Instance beneath its Definition; a scope's stage is its kind's
(`Stage::kinds`), every surface reads a kind by its title and a name decoded,
and the Topology draws each stage where it begins. Not built: a scope that
leaves the node out, and a reading showing the Party involved. Records:
ADR-0027 (amendments 2026-10-06, 2026-12-09).

#### `audit-keeper`

**The Ledger's audit records kept in the audit database a page at a time.**
The records of a Publication, a Replay and each pass of a send are written to
the runtime database with what they audit, and the primary Storage node — a
lone one the same — moves them to the audit database a page of 256 at a time,
woken by the write that fills the page and by no timer, in one synced write;
fewer wait in the runtime database, durable (`persist::storage`,
`embedded::keeping`, `embedded::keeper`; ADR-0070, amendment 2026-12-27). The
record's body is kept in chunks of the runtime's Stream chunk and every Stream
it carries beside it, each with its SHA-256 digest and length, verified when
read, and each record is chained in its writer's audit chain as it is kept
(ADR-0070 clauses 1, 2, 4 and 5, amendments 2026-10-10). A System Test run
holds the audit, kept and waiting, to every Message received and delivered.
The runtime's `ledger::verify_audit_chain` walks a writer's chain; no surface
reads a kept record or calls it. Records: ADR-0062, ADR-0070,
deployment-model.md section 7.

#### `certificate-usage`

**Presenting and verifying certificates an operator supplies.**
`xmip-core-library-tls` presents and verifies PEM certificates; the web host
serves https with them, and Xmip Storage's client and server speak mutual TLS
with them. `xmip-service` presents the node's `[provision.receive]`
certificate on a tcp Receive Location that terminates TLS and verifies a
Party's against the anchors given there. A Send Location presents its
certificate over FTPS, MySQL, MariaDB, db2, Kafka, Redpanda and IBM MQ; HTTP's
sends present none yet (open problem 278). Records: ADR-0033 (amendment
2026-10-19), ADR-0063, ADR-0019 (amendment 2026-12-04).

#### `configuration-saving`

**Saving and slicing the cluster's configuration.** The Operation Desktop
saves `cluster.xmip`, validated by the runtime and audited, and slices it
through `xmip_cluster_signed_slice_v1`, each slice signed by the cluster's
authority kept in this account's own Xmip folder, never beside the file;
desired state slices it and signs it on the machine the environment is
deployed from (`xmip-service --slice --authority`) and ships each node its
slice and the authority's certificate alone. A node runs only a slice that
verifies against the authority's certificate beside it, refuses and audits one
changed by hand, and one that verifies and that it cannot start, and runs its
active configuration, the last slice that ran, instead (`runtime::signed`,
`runtime::running::activation`); its record at `<node>/configuration` and
`xmip-service --activation` say which, and desired state asks the latter. A
changed slice takes effect when the node starts again. Records: ADR-0031
(amendments 2026-10-01, 2026-10-05, 2026-11-06, 2026-11-12, 2026-11-25).

#### `embedded-storage`

**A node as its own embedded Storage node.** A node declaring the Storage role
keeps RocksDB for the runtime database and SQLite for the administration
database under its data directory, and SQLite for the audit database, each
where its table — `[runtime]`, `[administration]`, `[audit]`, its `storage`
and `connection` — says and under the data directory where it is left out, all
sealed under the key store `[store]` names; each database is brought to the
build's schema version as it opens, one newer refused in words, and the
version each holds is published at `<node>/storage/<domain>`; a node declaring
neither the role nor `[storage] nodes` is refused as it starts. Records:
ADR-0015 (amendments 2026-10-01 and 2026-10-20), ADR-0056 (amendment
2026-10-20), ADR-0063, ADR-0070 (amendment 2026-10-10).

#### `linked-transports`

**The transports a node runs.** `xmip-service` links 86 of the 88 declared
transports, each a `transport-<technology>` feature of the root crate a site
names: activemq, amqp, as2, as4, aws-kinesis, aws-s3, aws-sns, aws-sqs,
azure-blob, azure-event-grid, azure-event-hubs, azure-service-bus, bacnet,
bluetooth, can-bus, canopen, coap, cotp, db2, dds, dhcp, dicom, dnp3, dns,
ethercat, ethernet, ethernet-ip, file, ftp, google-cloud-storage,
google-pub-sub, hart, http, ibm-mq, iec-60870-5-104, iec-61850, imap, io-link,
iso-tp, j1939, kafka, knx, lorawan, m-bus, mariadb, mdns, mllp, modbus, mqtt,
msmq, mssql, mysql, named-pipe, nats, nats-jetstream, nfs, obd-ii, opc-ua,
oracle, peppol, pop3, postgresql, profinet, rabbitmq, redis-streams, redpanda,
s7comm, secs-gem, serial, sftp, smb, smtp, snmp, sqlite, ssdp, syslog, tcp,
thread, udp, uds, unix-socket, webdav, websocket, wireless-hart,
wireless-m-bus and zigbee; bluetooth, can-bus, canopen, ethercat, ethernet,
iso-tp, j1939, obd-ii, profinet, thread, uds, wireless-hart and zigbee on
Linux alone, as they reach a link of the kernel's: a CAN interface through
can-bus's `socketcan` and an Ethernet interface's raw socket through
ethernet's `packet`, bound through `nix`'s safe calls, a Bluetooth controller
through the kernel's L2CAP sockets on a dynamic PSM, rustix's calls and the
one address rustix does not write, `sockaddr_l2`, bluetooth's file of unsafe
code, and an IEEE 802.15.4 interface through net's `ieee802154`, an
`AF_IEEE802154` datagram socket a user opens, under the transport capability's
`ieee802154::Radio`. One node of the root's service test (`linked.rs`) sends
one file dropped into it over every one of them at once, each to the far end
its own crate stands (ADR-0051), and every far end takes it whole, a Unix
domain socket's on Linux and macOS alone, and the far end of a technology that
names what it writes — ftp, smb, nfs, webdav, aws-s3, azure-blob and
google-cloud-storage — under the name the file was dropped as
(`transport::file_name`; ADR-0024, amendment 2026-12-02); a Send Location that
announces or answers in one datagram, mDNS a service, SSDP a device and DHCP a
lease, is sent a document its protocol carries whole, and its far end is what
hears it, a browser, a control point and a client; serial, hart, io-link and
m-bus write to a device on a pseudo-terminal, which a node opens by its path
as it opens a port, answering as the protocol's own crate answers on the SDK's
bus in process, and wireless-m-bus to a receiver stick there, IMST's Wireless
M-Bus Gateway host controller interface in SLIP frames, answering as its own
crate's stick in process answers with a meter on its air, on Linux and macOS
alone; the kernel's links are proven by the same node, in a user and network
namespace the service test (`namespaced.rs`) runs itself again in, where it
makes a virtual CAN interface for each CAN technology and a veth pair for each
Ethernet one with no administrator, each far end its own crate's end on the
kernel's link; thread, wireless-hart and zigbee are proven by a node each, one
after the other (`aired.rs`), the node's Send Location on one IEEE 802.15.4
interface of the machine's and its far end on the other, the pair Linux's
`mac802154_hwsim` makes, a Thread node taking the datagram, a WirelessHART
device answering every request until it holds the Stream and a Zigbee node
taking the transmission and acknowledging it, each its own crate's; pop3 only
collects, and a node collects a maildrop's mail through it; the vendors' ten —
aws-kinesis, aws-s3, aws-sns and aws-sqs signing with Signature Version 4,
azure-blob with Shared Key, azure-event-grid with its topic key,
azure-event-hubs and azure-service-bus with a Shared Access Signature,
google-cloud-storage and google-pub-sub with a bearer token — present the
identity their Location or its Party holds through its mechanism's presenter,
the `authenticate::present::Presenter` of aws-sigv4, azure-shared-key,
azure-sas or bearer (ADR-0068), the secret read as each request is signed,
beside the Location's `access_key_id`, `account` or `key_name` where the
protocol names who signs, and their far ends check a value the test draws and
sets through the node as an operator does; so does ftp's, which admits the
user its address names with the password the Location's secret holds;
lorawan's far end is a device behind a gateway pointed at the node, its
network server, over Semtech's UDP packet forwarder protocol, both the
technology's own, the node listening where its Send Port's address says and
the session's keys the secret it names, drawn and set as the vendors' are;
bluetooth's far end listens on the second of two virtual controllers its crate
makes over the kernel's `/dev/vhci`, answering the kernel's HCI commands
itself, and the node's Send Location connects from the first, on Linux alone,
where `/dev/vhci` is the user's and `bluetoothd` powers the controllers; file
is carried by every other test of the service, and sftp by the System Tests'
far ends. The HTTP technologies, and the vendors' riding on HTTP, are linked
with TLS, Xmip's own, each through its own `tls` feature, so a Send Location
reaches https://, as2s, as4s, msmqs and webdavs, and a vendor's https://
endpoint, as its address chooses, which the service test `encrypted.rs` proves
over https:// to a far end in Xmip's TLS; a Receive Location riding on HTTP
terminates no TLS yet. Not linked: aws and azure, what their vendors'
transports speak and no transports. Records: ADR-0015 (amendments 2026-11-24,
2026-11-25, 2026-11-27 and 2026-12-02), ADR-0019 (amendment 2026-10-29),
ADR-0024 (amendment 2026-12-02), ADR-0051 (amendment 2026-11-27), ADR-0064
(amendment 2026-10-28).

#### `module-loading`

**Opening a Module at run time.** The loader opens a shared library, resolves
`xmip_create_module_v1`, checks its trait version and configures, starts and
stops its contract table, and opens a work process table as the flow of the
Work Processes naming its units (section 13); the work process table is the
one the message path calls, and no Location calls a loaded contract yet. It is
the runtime's `dynamic-loading` feature, which `xmip-service` is built with: a
node opens the libraries its configuration names as it starts, as the root's
service test `approved.rs` holds of a Work Process unit; every other
technology is linked by feature, so adding one means running
`Build-XmipService` again. Records: ADR-0025, ADR-0057, ADR-0066 (amendments
2026-10-22, 2026-11-24).

#### `object-actions`

**An action belongs to the type of an object.** A type of object implements
`action::Actionable`, `xmip-core-action`'s, and declares its actions once, as
static data, each named by a typed identifier and of one closed kind: an act,
a change to `cluster.xmip`, one done outside Xmip, or one not yet available. A
Report or a view only finds objects; every surface reads the one declaration —
the C ABI's section 30, the command line's `--act` and `--yes`, the PowerShell
module's `Invoke-XmipAction`, the GUIs' one action bar — and previews,
confirms and answers per object. One call per node carries every object of
that node, each with the state it was found in; the node that owns it refuses
one that has moved since, nothing done, and audits each. A Report's finding
names its actions in the same kinds. Records: ADR-0052 (amendment 2026-12-09),
ADR-0072 (amendment 2026-12-09), doc/terminology.md, Action.

#### `operator-acts-through-storage`

**An operator's act written to Xmip Storage, honored by every node.** An act,
an action of the type of what it acts on — a Subscription's or an Event
subscription's pause, resume or removal, a Journey's resume or dismissal, a
Message's replay — reaching any node's operate listener is admitted there by
the caller's own role and written to the administration database's
`operator_act` table, asked of the node that owns what it acts on, with who,
how proven, the role, the relay, the door and when: through that node's Xmip
Storage where it runs in the door's process, and otherwise only at a door
declaring the operational role, every other refusing in words. Every node's
act watch in `xmip-service` is told at once by its wait on Xmip Storage,
judges the caller again by its own `[operate]` lists, takes the act by the one
apply, decides it once and audits it; an act asked of a node that is not
running stays asked, never expiring, and is taken as it starts. The door
answers the decision, or `asked` past `[tuning] operate_act`, which every
surface says. Every act reaches its node through a door and Xmip Storage
alone, and a snapshot is never acted on. Records: ADR-0014 (amendments
2026-10-13, acts through Xmip Storage, and 2026-11-13), ADR-0052 (note of
2026-10-13, acts through Xmip Storage; amendment 2026-11-13), ADR-0009
(amendment 2026-11-13), runtime-model.md section 13, deployment-model.md
section 7.

#### `process-declaration`

**Declaring a Work Process.** `[[work_processes]]` and an Application's Work
Processes are read, validated and planned into the execution tree as a node
starts, and a Subscription may lead to one; each is published as planned, not
started. Records: ADR-0018, ADR-0064.

#### `process-execution`

**Compiling a Work Process at design time, and running it.** A BPMN 2.0 design
compiles to a Work Process program and a unit crate exporting it through
`xmip_module.h` section 13 (`xmip-core-process`, `xmip-core-process-bpmn`);
the runtime's Work Process step takes a turn of each Instance from the Ledger,
held by `tests/ledger/work_process.rs` (a Batch in the order received, two
clients at once never overtaking, a node killed mid-process finishing from the
Ledger) and the two crates' tests. A unit is opened from its library as the
node starts, through the runtime's `dynamic-loading` feature, which
`xmip-service` is built with, its library named as the node's own system names
it (`xmip_module.h` section 1). The System Tests run one: every sales order
passes the Work Process *Order approval*
(`test/core/system-test/configuration/order-approval.bpmn`, its unit the
System Tests' example `order_approval`) on its way to the ERP. So does every
landing: the root's service test `approved.rs` hands `xmip-service` that unit,
built by the root from the same source as its example `order_approval_unit`,
with the module, the Work Process and its two Subscriptions read from the
Reference Environment, and a sales order dropped in reaches the ERP's folder
whole only through it. A unit's settings and calls through the standard units
are decided, not built. Records: ADR-0066 (amendments 2026-10-22, 2026-11-21,
2026-11-24), ADR-0025 (amendment 2026-11-21), runtime-model.md section 22.

#### `program-audit`

**Every Xmip program audits to its audit file.** `xmip-service`, `xmip`, both
PowerShell modules, the web host, the language server and the System Tests
record through `xmip-core-audit`'s `ProgramAudit` into `audit.toml`, each
program handing it `xmip-core-audit-file`'s sink as it starts, synchronously:
a record is appended before `record` returns, chained in its writer's audit
chain under `audit.lock` (ADR-0070 clause 5), the operating system's log the
program hands in — the Windows Event Log or syslog — the fallback; the next
append seals a record whose write was interrupted, kept as written and in no
chain; `xmip audit --verify`, `Get-XmipAudit -Verify` and the Audit view's
verify walk the chains and say each such fragment apart from them. Records:
ADR-0062, ADR-0070.

#### `retention-archiving`

**Archiving by retention window.** A Storage node keeps its audit the window
`[retention] audit` says and then hands it, a page at a time, to
`xmip-core-archive-file`. No window limits the runtime database's Messages and
Journeys, and no other archive technology is linked in the service (problem
723). Records: ADR-0040.

#### `send-port-retry`

**A Send Port's retry.** A Send Port's `retry = { attempts, backoff }` is
built as the retry guard its node's program linked (`xmip-service` links
`xmip-core-resilience-retry`); after each failed try the guard decides whether
and when it is tried again, and a Message whose every Location failed its
tries is written Failed and its Journey waits for Resume or Dismiss. Records:
ADR-0013, ADR-0048 (amendment 2026-11-14), runtime-model.md section 10.

#### `storage-nodes`

**Storage nodes reached over mutual TLS.** A node without the Storage role
reaches the Storage nodes `[storage] nodes` lists over Xmip's mutual TLS,
presenting the certificate, key and anchors `[storage]` names — the node's
own, from the cluster's authority — a standby passed over, a primary of an
earlier epoch not asked, and refused at start in words where it names nothing
to present; a node with the Storage role serves Xmip Storage at `[storage]
listen`, and `xmip-service --listening` says its port; every node publishes at
`<node>/storage` which Storage it uses and whether it answered, Done where
none did. Held by the root's `failover` and `wire` tests and the System Tests'
level 1, every node a process. Records: ADR-0056 (amendments 2026-10-01 and
2026-10-22), ADR-0067 (amendment 2026-10-22).

#### `storage-standby`

**Embedded Storage nodes as a primary and its standbys.** Storage nodes that
list every Storage node of the cluster settle which is the primary by asking
each what it is: one is promoted only where every one listed answers and none
is a primary, the one holding most of the latest epoch, the first listed of
equals; each standby copies the primary's engine writes in order,
asynchronously, copied whole first where it cannot take them on (its data keys
handed inside the mutual TLS, wrapped under its own key-encryption key); each
promotion raises the epoch, a primary that meets a later one steps down, and a
primary stopped in order hands on everything it wrote. A primary knows each
standby by the node its certificate names and counts what it hands each, and
its node draws each as *copies to* at the rate it copies; a standby not ready
yet, or handed nothing yet, stands Working (amendments 2026-11-13 and
2026-11-23). No witness, so no automatic failover: a primary that vanishes is
waited for, never replaced, and automatic failover returns with a witness (the
owner, 2026-11-08). A primary stopped in order hands over to a standby holding
every write it took, which is promoted at once, and follows it on from where
it stopped once back; the deploy restarts the next Storage node only once the
one before is ready, as `xmip-service --readiness` says (the owner,
2026-11-23). Drafted, for the owner (ADR-0056, amendment 2026-10-22);
promotion decided (amendments 2026-11-08 and 2026-11-23). Records: ADR-0056
(amendments 2026-10-22, 2026-11-08, 2026-11-13 and 2026-11-23), ADR-0052
(amendment 2026-11-13), ADR-0063 (amendment 2026-10-22), deployment-model.md
sections 7 and 9.

#### `subscription-pause`

**Pausing and resuming a Subscription.** An act the node takes, asked at any
node's door through Xmip Storage (ADR-0014, amendment 2026-11-13): what the
Subscription matches is held in Xmip Storage, surviving a restart, and picked
up oldest first on resume; every surface lists Subscriptions and takes the
act. Records: ADR-0013 (amendments 2026-09-30, 2026-10-01).

#### `subscription-routing`

**Routing by the Subscriptions a node binds.** A node routes every Message it
publishes against the Subscriptions of the Xmip Applications it binds, their
filters compiled as it starts; in the assembled service a Stream a Receive
Location accepts reaches routing, and a Message routed onward to a Send
Location the node starts is admitted there by the `location` policy and sent
(`arrival`). Records: ADR-0013, ADR-0066.

### Built, not in the assembled service

#### `certificate-provisioning`

**Obtaining and renewing certificates (ACME, an internal authority).**
`xmip-core-provision` and its technologies obtain and renew a certificate:
`acme` against any ACME directory, Let's Encrypt one option; `internal-ca`,
the cluster's authority, served over ACME; `self-signed` for a lone offline
node; and an operator's files. A person's certificate, purpose `operator`, is
requested by the surface with its own key and signed by the authority
`[provision.operator]` names: `xmip certificate`, `New-XmipCertificate`,
`xmip_operate.h` section 19; on the phone and the desktop the key is made in
the platform's keeper and never leaves it (the Android Keystore, the Secure
Enclave, Windows CNG and the TPM), the request signed there in the two halves
section 19 exports and every handshake signed there through
`xmip-core-library-tls`'s `Sign`. Proved in their tests, offline.
`xmip-service` reads `[provision.receive]` from an operator's files alone, as
it starts, and starts no provisioner: a table naming a `source` is refused. It
serves the cluster's authority, the premises' own ACME service, where
`[provision.node]` names `internal-ca` and `serve`: renewal information (RFC
9773), revocation into the authority's register and its revocation list,
published over plain HTTP; lego, a standard client, is proved against it.
Every surface sets the authority up, inspects, revokes from, exports and backs
up (`xmip certificate`, `New-` and `Get-XmipCertificate`, the desktop's
Authority page, `xmip_operate.h` section 23), and a node's certificate is
carried across an air gap — requested on the node, signed where the authority
is kept, imported — its node saying in its health when the next request is
due. Open problem 27. Records: ADR-0034 (amendments 2026-10-15 and
2026-10-22), ADR-0033 (amendment 2026-10-13).

#### `cluster-quests`

**The Resilience, Security and Dependency Quests: a cluster's file read
whole.** Three Reports of a cluster's `cluster.xmip` read whole, each a module
of its own under `xmip-core-report` (the owner, 2026-12-09: modules instead of
baking things into a module where they do not belong) and each through
configure's one reading of the file and `report::whole`:
`xmip-core-report-resilience` a row per part, each role, Xmip Storage, its
standbys' lag and each piece of work, a part only one node stands for a gap
(`configure::redundancy`); `xmip-core-report-security` a row per node, each
identity context with its class and work and ADR-0022's clauses 3 and 4
evaluated on them by `xcore::Residency` (`configure::residence`);
`xmip-core-report-application-dependency` a row per Xmip Application, each
connection and every gap with the action closing it (`configure::dependency`);
where each piece of work runs is `configure::placed::running`'s.
`xmip-core-operate`, the library every surface loads, lists the three among
Xmip's own after the Firewall & Proxy Report and carries the list into the
runtime's (`operate::reports`), since a platform service depends on no
technology, and the runtime opens them as every Report, through
`xmip_operate.h` section 25, handing in the cluster's file and
`authenticate::mechanism::declared()`; a row per integration waits on open
problem 64, and what only a running cluster answers on the probe of a running
node. Records: ADR-0072 (amendment 2026-12-09), ADR-0022 (amendment
2026-12-09), ADR-0056 (amendment 2026-11-08).

#### `firewall-proxy-quest`

**The Firewall & Proxy Quest: every crossing open or blocked, by the firewall
or the proxy, and why.** One Report, Firewall & Proxy (the owner, 2026-12-10:
"A user, developer, operator just wants to know what is blocked and why.
Firewall or Proxy"), mandatory, composes two judgments in one place, `found`
in `xmip-core-report`'s `firewall.rs`. `xmip-core-firewall`, a module of its
own since 2026-12-09 (the owner: "Prefer repos, modules instead of baking
things into an existing module or repo where functionality, enums or objects
does not belong."), reads an environment's firewall, a file of its own beside
the cluster's file, named in `[environment] firewall`, each opening a Node
capability with its direction, ends, protocol and path or port, refuses a
cluster file and a firewall that disagree, and holds each crossing to it
(`Firewall::tried`); `xmip-core-configure` places each Location behind it
through the `placed::Gate` seam the firewall implements, and never names it.
`xmip-core-proxy` reads the stand-in a cluster's file names in `[environment]
proxy` and judges every crossing within it and each node's own `[proxy]`:
reached through, blocked, bypassing, not through its proxy or reached
directly; accepted through a trusted proxy, from an untrusted one or directly;
a trusted proxy unused. `xmip-core-library-proxy` reads the proxy settings a
node reaches within, the node's `[proxy] reach`, then the environment's
`HTTPS_PROXY`, `ALL_PROXY` and `NO_PROXY`, then the platform's own, and opens
every TCP transport's connection through an HTTP CONNECT or a SOCKS5 tunnel or
past it, the login a secret Xmip holds, Xmip's own TLS to the far end inside
the tunnel (`net::reach`); a Receive Location reads the far end a trusted
proxy tells, by the Forwarded header where TLS ends at the proxy or the PROXY
protocol v2 where it ends at Xmip (`net::front`, `[[proxy.trusted]]`). The
Report sets a row per crossing every node of the cluster makes or accepts, its
operate and Storage listeners and each Location placed on it, its state
blocked by firewall and proxy, blocked by firewall, blocked by proxy, refused,
open or not declared, its cause the firewall's word beside the proxy's, with
what the nodes attempted across it, at three levels, in the one shape every
opened Report answers; one crossing opened in full through a proxy is probed
through it by the runtime's library, the far end's certificate its own or an
inspecting proxy's. The runtime counts each send as its transport is tried,
refused where `transport::refusal` met a refusal on its way, and each Stream
as it arrives (`runtime::crossed`), carries the counts in Xmip Storage's
`crossing` table with the commits a node makes anyway, and publishes them
(`observe::Crossing`); the runtime's library composes the crossings from a
cluster's `cluster.xmip`, the firewall and the proxy settings beside it and
the publication a surface hands in, through `xmip_operate.h` section 25, and
every surface opens it: `xmip report 'Firewall & Proxy'`, `Get-XmipReport
-Name 'Firewall & Proxy'` and the Reports view. The System Tests' far ends
enforce the Reference Environment's firewall as local processes and try every
refused pair in a run's first round, run its forward proxies as processes and
probe every crossing through them in that round, and the fault every fifty
seconds makes one Send Port's folder unwritable for ten, so refused rows
appear on processes; `xmip-service --openings` gives Deploy-XmipEnvironment
the same openings as the machines' firewall rules, and Deploy-XmipEnvironment
sets the machines' proxy settings and deploys the proxies. An inbound attempt
a machine's firewall drops is counted nowhere yet (open problem 465), and a
crossing does not carry its far end's port, so a probe asks for its protocol's
(open problem 478). Records: ADR-0028 (amendment 2026-12-08), ADR-0072
(amendments 2026-12-08, 2026-12-09 and 2026-12-10), ADR-0079.

#### `regulation-quest`

**The Regulation Quest: a regulation's evidence and gaps.** `xmip-core-report`
holds the Quest seam and the Regulation Quest, its regulations an open set,
and names none: each regulation is a technology of its own, 23 in all, which
`xmip-core-operate` hands to the runtime's Regulation Report for every
surface, each requirement citing its article, never a verdict (ADR-0072,
amendments 2026-12-08 and 2026-12-09). GDPR, PDL, the CLOUD Act, e-Evidence,
the Data Act's Chapter VII and the AI Act; the laws of other states that
compel a provider or a host to hand data over — FISA's Section 702, FISA,
Executive Order 12333, National Security Letters, the Investigatory Powers
Act, China's National Intelligence Law, Russia's Yarovaya Law, Australia's
Assistance and Access Act and India's IT Act; NIS2, DORA, eIDAS, the EHDS and
the rules for EU classified information; and Sweden's Säkerhetsskyddslagen,
Försvarsmakten's KSF and Bokföringslagen. What more than one asks is probed
once, in `xmip-core-report-exposure` — where what Xmip keeps is kept, who
holds the keys, where Messages are sent, nothing sent unasked — and
`xmip-core-report-safeguard` — the audit, identities, roles, a second factor,
backup, security updates, approved cryptography and duties outside Xmip. It is
listed as the Regulation Report in the one list of every Report (ADR-0072,
amendment 2026-11-10), which the runtime's library answers through
`xmip_operate.h` section 25, composing the `Installation` from a node's
configuration file or a cluster's `cluster.xmip` sliced for one node, and
recording each probe in the audit; every surface lists and opens it: the
command line as `xmip report`, PowerShell as `Get-XmipReport` and the GUI's
Reports view, which probes the desktop's `cluster.xmip` and the one a web
host's `gui.toml` names. Nothing composes it from a running node yet, and
every transport declares nothing of its wire yet, so every Location is a gap.
Records: ADR-0072.

#### `reports-read`

**Reports the runtime reads: Parties, Expiring certificates and secrets,
Throughput and latency, and Capacity.** Each Report of data that already
exists and no view presents, which section 25 reads itself (`Data::Read`), is
a module of its own beneath `xmip-core-report`, answering through its opening
the one shape every opened Report answers (`Sheet`; ADR-0072, amendment
2026-12-09), and listed with Xmip's own by `xmip-core-operate` (`reports`),
which carries them into the runtime's list, a platform service depending on no
technology: the Parties Report (`xmip-core-report-parties`), each Party a
node's configuration declares, how the node reaches it — a Receive Location
taking it, a Send Location presenting its send identities, as
`configure::presenting::presents` reads it — and its identities, a secret by
its name and never its value; and the Expiring certificates and secrets Report
(`xmip-core-report-expiring`), each certificate the node presents, read by the
runtime where its configuration names it, with the standing
`provision::renewal::Standing` says, and each secret the configuration names,
for which Xmip records no end. The runtime's library opens them through
`xmip_report_v1`, auditing each as `report.read`, and every surface lists and
opens them: `xmip report`, `Get-XmipReport` and the GUI's Reports view on the
desktop and on a web host whose `gui.toml` names a cluster's file. Two read
what the node running on this computer publishes now, asked once at the local
endpoint its configuration names and read into rows once by the capability
(`report::published`): the Throughput and latency Report
(`xmip-core-report-throughput`), what moved through each Receive Location,
Subscription and Send Port and the median from a document's drop to its
arrival, which the runtime measures once as each send ends and publishes as
`latency_us` at the Send Port; and the Capacity Report
(`xmip-core-report-capacity`), the bytes Xmip Storage keeps and how fast they
grow (`stored_bytes`, `growth_bytes_per_hour`, published beside `room_bytes`)
and what waits in each queue. Records: ADR-0072 (amendment 2026-12-09),
ADR-0034, ADR-0019, ADR-0027, ADR-0076.

#### `resilience-guards`

**The six resilience guards.** Retry, timeout, circuit breaker, rate limit,
bulkhead and fallback are guards `xmip-core-resilience` asks in order; the
Event forwarder runs them for the http, amqp and kafka Event wires. Only the
retry guard is in the assembled service, as a Send Port's retry. The timeout
judges an attempt after it ended; it does not interrupt one. Records:
ADR-0048.

### Decided, not built

#### `artifact-steps`

**Prepare, Contract, Promote, Transform, Demote and Assignment on Ports,
Locations and Work Processes.** An Application's Receive Location and Receive
Port can run the standard encoding, compression, normalization, Promote,
Convert and Demote units on bounded content. Assignment runs in Work
Processes. Batch and Debatch choose memory or Ledger support from node tuning
and size. Persisted Receive debatching seals validated groups and releases
them in pages. Storage reclaims abandoned stages and pages replica writes.
Send Locations replay all ordered Batch Sections on failover. Work Process
metadata growth, outgoing envelopes, custom receive units and full Journey
history for intermediate generations remain open. Records: ADR-0031 (amendment
2026-10-05), runtime-model.md section 20.

#### `audit-through-storage`

**Every program's audit written through Xmip Storage.** The Ledger's own
records go through Xmip Storage (`audit-keeper`). What a program itself
records — its start, its stop, an act taken through it, a failure — goes to
its `audit.toml` through the file sink, a node's and a tool's alike. Records:
ADR-0062, ADR-0070, deployment-model.md section 7.

#### `bounded-audit-channel`

**A bounded asynchronous audit channel with a capacity policy.** The keeper
`xmip-core-audit` runs is one thread with an inbox bounded at `keeper::INBOX`
(4,096) hand-overs, used by Event delivery records alone: one handing over to
a full inbox waits for room and nothing is dropped, and a program's own record
waits for the inbox to drain. No configured capacity policy exists: no
discard, reduced detail, throttling or sampling, and no Warning or Error
record kept apart. Records: audit-record.md, Performance.

#### `configuration-delivery`

**Delivering a slice to its node, its acceptance, and restarting only what
changed.** No Xmip path puts a slice on another node: the desktop writes each
node's signed slice into a folder, an export, and starts only its own node
from it; a node answers no sender accepted or refused; and a save is not
versioned or applied by restarting only the threads or Host Services that
changed. Drift is seen: every node says which save it runs and is Stressed
where its peers run another (ADR-0031, amendment 2026-11-13). Decided
2026-12-09: the surface where the cluster's authority is held sends each node
its signed slice at its operate listener, over mutual TLS from a person's
operator certificate. Open problem 31. Records: ADR-0031 (amendments
2026-10-05, 2026-11-13 and 2026-12-09), ADR-0078 (clause 5).

#### `database-server`

**Xmip Storage in front of PostgreSQL, SQL Server or MariaDB.** Each data
domain's table — `[runtime]`, `[administration]`, `[audit]` — is read and
checked, its `storage` and its connection in the server's own form, each of
which may name a server or technology of its own, and `[storage.database]` the
secret; IT's scripts are in `deploy/database`, per data domain, each database
recording its schema version, and a release's upgrade is written as the
difference from an earlier one by `xmip database` and
`Get-XmipDatabaseScript`; a node naming a server is refused as it starts,
since no Storage node connects to any kind yet. Records: ADR-0015 (amendments
2026-10-01 and 2026-10-20), ADR-0070 (amendments 2026-10-10 and 2026-10-12),
deployment-model.md section 7.

#### `first-node-install`

**The first node from one package and the command line's `install`.** No
`install` on the command line and no module `xmip-core-install`: a newcomer
builds from source, or unpacks the archive and runs `xmip-service --install`,
which signs with an authority kept beside the node's configuration; the
cluster's authority is kept in three places; no MSIX, winget, apt, dnf or brew
package installs Xmip; no installing account is made the first Administrator;
and no install puts the VS Code extension in place. Open problems 454, 455 and
42. Records: ADR-0078 (clauses 1, 4 and 7), ADR-0015 (amendment 2026-12-09),
ADR-0031 (amendment 2026-12-09).

#### `host-subprocess`

**A Xmip Host Subprocess, named for its parent.** Nothing spawns a Xmip Host
Subprocess: a node runs its one in-process Host Service and refuses a Module
that needs another (`xmip-core-runtime`'s `startup.rs`), so no process is
named for its parent plus a dash and a short readable word. Records: ADR-0018
(amendment 2026-10-06), ADR-0053 (amendment 2026-10-06).

#### `node-adding`

**A node added to a machine that exists, and removed, from the extension.** A
node is added only to a virtual machine `Deploy-XmipEnvironment` makes on
Hyper-V or libvirt: no template reaches a machine that exists by its address
and a login, the extension adds no node, and nothing takes a node out of
`cluster.xmip`, uninstalls it, revokes its certificate and archives what it
held. Open problems 456 and 457. Records: ADR-0078 (clauses 3 and 6), ADR-0015
(amendment 2026-12-09).

#### `node-listeners`

**A node's sync and alive listeners, each configured as operate is.** The
operate plane listens — its local endpoint always, named `xmip-<node>` unless
`[operate] local` names it, and its network listener where `[operate] listen`
names one — and, on a node declaring the Storage role, the Storage listener
where `[storage] listen` names one (amendment 2026-10-22). No `[sync]` or
`[alive]` section is read, and no node-to-node or heartbeat listener exists in
the service. Records: ADR-0067 (amendments 2026-10-13 and 2026-10-22).

#### `other-runtime-module`

**A Module on another runtime.** A .NET Module in process, on threads, unless
excluded, and another runtime in a process of its own unless configuration
invites it in: no `InProcess` setting, no .NET hosting and no out-of-process
channel exist, and a Host Service of its own is refused at start. Records:
ADR-0018 (amendment 2026-10-05).

#### `security-profile`

**Security profiles: standard, enterprise, regulated.** No configuration key
names a profile and nothing enforces identity isolation at start; the
isolation rules, clauses 3 and 4, are evaluated by `xcore::Residency` for the
Security Report alone, on the identity contexts each node of a cluster's file
runs (ADR-0022, amendment 2026-12-09). Records: ADR-0022 (amendment
2026-12-09), deployment-model.md section 4.

#### `send-resilience`

**Guards configured on Send Port Groups, Send Ports and Send Locations.** The
Polly-like pipeline on the send artifacts, a timeout that interrupts an
attempt, and each transport's send completion (answered, confirmed write,
unconfirmed) are decided; none is built. Records: ADR-0048 (amendments
2026-10-06).

#### `shared-subscriptions`

**Subscriptions shared across the cluster through Xmip Storage.** No Storage
record holds a Subscription and no node writes one there; Xmip Storage keeps a
paused Subscription's standing and what it holds, per node. A node routes only
what it received. Records: ADR-0031 (amendment 2026-10-02).

---

## The tree

Where each repository mounts and what it holds: 618578 lines of production
source, every file charged to the deepest repository containing it, so a
parent is its own code and never its children added again. Counted by
`Get-XmipSourceFile`, which is also what `test/Rust.Style.Test.ps1` gates file
length with; a Rust file ends at its first `#[cfg(test)]` and a `*.Test.ps1`
or `*.Test.cs` counts as nothing.

Heaviest first at every level, because that is what a tree of counts is for.
The tables below are alphabetical, for looking a name up. A name ending in `/`
is a directory of the working tree; every other name is a repository.

A repository written in more than one language says what it is made of,
largest first, and one written in a single language says nothing — the estate
is Rust and the exception is what a reader needs told. One total hid that the
largest repository in the estate is almost all C# (the owner, 2026-09-21).

A name under `declared, not built` is declared by the manifest and mounted
nowhere — work not begun, not work unmounted. There are 44 of them and they
hold no source to count.

```text
├── sdk                                          412
├── example/
│   ├── contract-c_cpp/
│   ├── contract-go/
│   ├── contract-java/
│   └── contract-python/
├── module/
│   ├── core/
│   │   ├── capability/
│   │   │   ├── transport                      16228
│   │   │   │   ├── kafka                       6932
│   │   │   │   ├── http                        3764
│   │   │   │   ├── smb                         3592
│   │   │   │   ├── amqp                        3371
│   │   │   │   ├── ibm-mq                      3369
│   │   │   │   ├── nfs                         3343
│   │   │   │   ├── bluetooth                   3100
│   │   │   │   ├── oracle                      2993
│   │   │   │   ├── azure-event-hubs            2715
│   │   │   │   ├── opc-ua                      2695
│   │   │   │   ├── db2                         2687
│   │   │   │   ├── sftp                        2659
│   │   │   │   ├── lorawan                     2636
│   │   │   │   ├── peppol                      2456
│   │   │   │   ├── ftp                         2215
│   │   │   │   ├── serial                      2050
│   │   │   │   ├── mssql                       1787
│   │   │   │   ├── wireless-m-bus              1739
│   │   │   │   ├── file                        1618
│   │   │   │   ├── nats-jetstream              1598
│   │   │   │   ├── as4                         1562
│   │   │   │   ├── snmp                        1557
│   │   │   │   ├── dns                         1541
│   │   │   │   ├── mqtt                        1462
│   │   │   │   ├── activemq                    1457
│   │   │   │   ├── dicom                       1437
│   │   │   │   ├── aws-sns                     1404
│   │   │   │   ├── nats                        1388
│   │   │   │   ├── s7comm                      1376
│   │   │   │   ├── imap                        1337
│   │   │   │   ├── webdav                      1320
│   │   │   │   ├── secs-gem                    1309
│   │   │   │   ├── canopen                     1258
│   │   │   │   ├── pop3                        1211
│   │   │   │   ├── iec-61850                   1209
│   │   │   │   ├── redis-streams               1191
│   │   │   │   ├── azure-blob                  1173
│   │   │   │   ├── smtp                        1142
│   │   │   │   ├── as2                         1133
│   │   │   │   ├── aws-s3                      1125
│   │   │   │   ├── google-cloud-storage        1121
│   │   │   │   ├── aws-kinesis                 1117
│   │   │   │   ├── m-bus                       1100
│   │   │   │   ├── ethercat                    1096
│   │   │   │   ├── aws-sqs                     1045
│   │   │   │   ├── google-pub-sub              1045
│   │   │   │   ├── hart                        1033
│   │   │   │   ├── j1939                       1030
│   │   │   │   ├── azure-event-grid            1023
│   │   │   │   ├── azure-service-bus           1015
│   │   │   │   ├── ethernet-ip                 1015
│   │   │   │   ├── profinet                    1002
│   │   │   │   ├── dds                          991
│   │   │   │   ├── uds                          983
│   │   │   │   ├── wireless-hart                957
│   │   │   │   ├── cotp                         939
│   │   │   │   ├── dhcp                         926
│   │   │   │   ├── msmq                         925
│   │   │   │   ├── zigbee                       919
│   │   │   │   ├── iso-tp                       903
│   │   │   │   ├── syslog                       896
│   │   │   │   ├── io-link                      889
│   │   │   │   ├── websocket                    874
│   │   │   │   ├── thread                       864
│   │   │   │   ├── iec-60870-5-104              802
│   │   │   │   ├── redpanda                     790
│   │   │   │   ├── ethernet                     789
│   │   │   │   ├── knx                          789
│   │   │   │   ├── mdns                         757
│   │   │   │   ├── dnp3                         725
│   │   │   │   ├── aws                          715
│   │   │   │   ├── modbus                       704
│   │   │   │   ├── obd-ii                       686
│   │   │   │   ├── ssdp                         686
│   │   │   │   ├── coap                         668
│   │   │   │   ├── sqlite                       610
│   │   │   │   ├── can-bus                      563
│   │   │   │   ├── bacnet                       511
│   │   │   │   ├── mllp                         494
│   │   │   │   ├── unix-socket                  433
│   │   │   │   ├── rabbitmq                     403
│   │   │   │   ├── azure                        367
│   │   │   │   ├── named-pipe                   356
│   │   │   │   ├── tcp                          331
│   │   │   │   ├── udp                          250
│   │   │   │   ├── postgresql                   222
│   │   │   │   ├── mariadb                      217
│   │   │   │   └── mysql                        114
│   │   │   ├── authenticate                    4892
│   │   │   │   ├── scram                       1316
│   │   │   │   ├── ntlm                        1074
│   │   │   │   ├── saml                        1044
│   │   │   │   ├── aws-sigv4                    887
│   │   │   │   ├── kerberos                     868
│   │   │   │   ├── ldap                         847
│   │   │   │   ├── caching-sha2-password        805
│   │   │   │   ├── pam                          728
│   │   │   │   ├── ssh-key                      641
│   │   │   │   ├── azure-sas                    622
│   │   │   │   ├── oauth2                       620
│   │   │   │   ├── azure-shared-key             611
│   │   │   │   ├── windows                      545
│   │   │   │   ├── digest                       523
│   │   │   │   ├── mysql-native-password        334
│   │   │   │   ├── password                     317
│   │   │   │   ├── oidc                         244
│   │   │   │   ├── jwt                          207
│   │   │   │   ├── bearer                       170
│   │   │   │   ├── basic                        164
│   │   │   │   ├── api-key                      163
│   │   │   │   ├── certificate                  152
│   │   │   │   └── mutual-tls                   130
│   │   │   ├── process                         3834
│   │   │   │   └── bpmn                        3736
│   │   │   ├── provision                       3782
│   │   │   │   ├── internal-ca                 2514
│   │   │   │   ├── acme                        1393
│   │   │   │   ├── self-signed                   76
│   │   │   │       declared, not built 1
│   │   │   │       platform
│   │   │   ├── path                            2727
│   │   │   │   ├── fhirpath                     678
│   │   │   │   ├── edi                          354
│   │   │   │   └── hl7-v2                       319
│   │   │   ├── transform                       2627
│   │   │   │   ├── xrust                        646
│   │   │   │       declared, not built 8
│   │   │   │       handlebars  jolt  jq  jsonata  liquid  mustache  tera
│   │   │   │       xquery
│   │   │   ├── prepare                         2388
│   │   │   │   ├── rpgp                         286
│   │   │   │       declared, not built 9
│   │   │   │       bzip2  canonicalize  checksum  chunking  envelope  framing
│   │   │   │        hash  quoted-printable  tar
│   │   │   ├── expression                      2325
│   │   │   ├── identify                        1756
│   │   │   │   ├── saml                         407
│   │   │   │   ├── ip                           260
│   │   │   │   ├── api-key                      237
│   │   │   │   ├── dns                          217
│   │   │   │   ├── header                       177
│   │   │   │   ├── username                     172
│   │   │   │   ├── jwt                          166
│   │   │   │   ├── ntlm                         157
│   │   │   │   ├── cookie                       141
│   │   │   │   ├── certificate                  130
│   │   │   │   ├── oidc                         130
│   │   │   │   ├── transport                    124
│   │   │   │   ├── kerberos                     118
│   │   │   │   ├── party                        102
│   │   │   │   ├── endpoint                      97
│   │   │   │   ├── message                       95
│   │   │   │   ├── mac                           89
│   │   │   │   ├── contract                      68
│   │   │   │   └── ssh-key                       66
│   │   │   ├── route                           1604
│   │   │   ├── secret                          1266
│   │   │   │   ├── dpapi                        254
│   │   │   │   ├── file                         119
│   │   │   │   ├── keychain                      96
│   │   │   │       declared, not built 5
│   │   │   │       aws-kms  azure-key-vault  keyring  pkcs11  vault
│   │   │   ├── contract                        1161
│   │   │   │   ├── json-schema                 3401
│   │   │   │   ├── avro                         958
│   │   │   │   ├── graphql-schema               935
│   │   │   │   ├── sql                          898
│   │   │   │   ├── toon                         865
│   │   │   │   ├── protobuf                     845
│   │   │   │   ├── edi-edifact                  712
│   │   │   │   ├── edi-x12                      699
│   │   │   │   ├── fixed-width                  612
│   │   │   │   ├── hl7-v2                       600
│   │   │   │   ├── yaml                         569
│   │   │   │   ├── wsdl                         463
│   │   │   │   ├── openapi                      439
│   │   │   │   ├── schematron                   431
│   │   │   │   ├── xml-schema                   392
│   │   │   │   ├── toml                         358
│   │   │   │   ├── fhir                         322
│   │   │   │   ├── csv                          290
│   │   │   │   ├── asyncapi                     284
│   │   │   │   └── regex                        235
│   │   │   ├── resilience                       718
│   │   │   ├── unit                             698
│   │   │   ├── authorize                        656
│   │   │   │   ├── location                     432
│   │   │   │   ├── abac                         378
│   │   │   │   ├── opa                          270
│   │   │   │   ├── cedar                        255
│   │   │   │   ├── policy                       245
│   │   │   │   ├── transport                    239
│   │   │   │   ├── role                         204
│   │   │   │   ├── contract                     196
│   │   │   │   ├── claim                        177
│   │   │   │   ├── artifact                     173
│   │   │   │   ├── scope                        168
│   │   │   │   ├── rbac                         163
│   │   │   │   ├── acl                          148
│   │   │   │   └── party                        129
│   │   │   ├── context-operation                391
│   │   │   ├── schedule                         265
│   │   │   ├── receive                          178
│   │   │   ├── logic                            165
│   │   │   │   ├── matter                      1239
│   │   │   │   ├── soap                         280
│   │   │   │   ├── http-api                     278
│   │   │   │   └── grpc                         175
│   │   │   ├── send                             108
│   │   │   ├── retain                            40
│   │   │   │       declared, not built 5
│   │   │   │       aws-s3  azure-blob  file  google-cloud-storage  sql
│   │   │   └── migrate                            8
│   │   ├── library/
│   │   │   ├── net                            12418
│   │   │   ├── codec                           8843
│   │   │   ├── tls                             5292
│   │   │   ├── ssh                             3151
│   │   │   ├── proxy                           2726
│   │   │   ├── mariadb                         2106
│   │   │   ├── sql                             1379
│   │   │   ├── postgresql                      1202
│   │   │   ├── ntlm                            1115
│   │   │   ├── jose                            1037
│   │   │   ├── file                             833
│   │   │   └── asn1                             724
│   │   └── operation/
│   │       ├── operate                        66483  C# 40808 · Rust 25675
│   │       ├── gui                            22015
│   │       │   └── vscode                      9629
│   │       ├── cli                            17117
│   │       ├── observe                        12484
│   │       │   ├── otlp                         643
│   │       │   └── prometheus                   334
│   │       ├── powershell                      5623  C# 5226 · PowerShell 397
│   │       ├── audit                           4416
│   │       │   ├── file                        1112
│   │       │   ├── windows-event-log            188
│   │       │   ├── syslog                        72
│   │       │       declared, not built 7
│   │       │       elasticsearch  kafka  mssql  opensearch  otlp  postgres
│   │       │       sqlite
│   │       ├── report                          3511
│   │       │   ├── firewall                    1275
│   │       │   ├── resilience                   617
│   │       │   ├── safeguard                    574
│   │       │   ├── application-dependency       567
│   │       │   ├── parties                      532
│   │       │   ├── expiring                     461
│   │       │   ├── throughput                   428
│   │       │   ├── ai-act                       425
│   │       │   ├── exposure                     356
│   │       │   ├── capacity                     348
│   │       │   ├── gdpr                         341
│   │       │   ├── pdl                          314
│   │       │   ├── security                     289
│   │       │   ├── ksf                          266
│   │       │   ├── nis2                         194
│   │       │   ├── eidas                        190
│   │       │   ├── accounting-act               175
│   │       │   ├── ehds                         166
│   │       │   ├── euci                         162
│   │       │   ├── protective-security-act      148
│   │       │   ├── dora                         147
│   │       │   ├── national-intelligence-law    119
│   │       │   ├── yarovaya-law                 112
│   │       │   ├── fisa-702                     109
│   │       │   ├── investigatory-powers-act     108
│   │       │   ├── assistance-and-access-act    107
│   │       │   ├── information-technology-act   105
│   │       │   ├── national-security-letter      98
│   │       │   ├── fisa                          97
│   │       │   ├── executive-order-12333         95
│   │       │   ├── data-act                      91
│   │       │   ├── e-evidence                    89
│   │       │   ├── cloud-act                     87
│   │       │       declared, not built 6
│   │       │       csv  html  json  pdf  prometheus  sql
│   │       ├── archive                         1701
│   │       │   ├── sql                          561
│   │       │   ├── parquet                      250
│   │       │   ├── aws-s3                       174
│   │       │   ├── google-cloud-storage         166
│   │       │   ├── azure-blob                   152
│   │       │   ├── sqlite                       141
│   │       │   ├── file                         107
│   │       │   ├── mariadb                      100
│   │       │   ├── postgresql                    73
│   │       │   └── mssql                         66
│   │       ├── action                          1206
│   │       ├── proxy                            917
│   │       ├── debugger                         749
│   │       ├── firewall                         701
│   │       ├── declaration                      142
│   │       └── diagnose                           9
│   ├── foundation/
│   │   ├── abi                                11834  C# 6341 · Rust 5098 · PowerShell 395
│   │   ├── core                                5799
│   │   ├── message                             2302
│   │   │   ├── avro                             305
│   │   │   ├── json                             255
│   │   │   ├── xml                              178
│   │   │   ├── protobuf                         173
│   │   │   ├── csv                              152
│   │   │   ├── hl7-er7                          122
│   │   │   ├── fixed-width                      112
│   │   │   ├── edi-edifact                      107
│   │   │   ├── multipart                         99
│   │   │   ├── edi-x12                           97
│   │   │   ├── form-urlencoded                   86
│   │   │   ├── ubl                               63
│   │   │   ├── text                              57
│   │   │   ├── edi-tradacoms                     56
│   │   │   └── binary                            38
│   │   ├── node                                2044
│   │   ├── context                             1498
│   │   ├── event                               1423
│   │   ├── journey                              769
│   │   ├── stream                               703
│   │   └── party                                197
│   └── platform/
│       ├── runtime                            87021
│       ├── persist                            40718
│       │   ├── sqlite                           723
│       │   ├── rocksdb                          448
│       │       declared, not built 1
│       │       postgresql
│       ├── configure                          12929
│       └── cluster                             5928
└── test/
    └── core/
        ├── system-test                        26676
        └── module                                83
```

---

## Foundation

Things Xmip is.

| Repository | Maturity | Mount | Technologies |
| --- | --- | --- | ---: |
| `xmip-core` | scaffolded | `module/foundation/core` | — |
| `xmip-core-abi` | scaffolded | `module/foundation/abi` | — |
| `xmip-core-context` | scaffolded | `module/foundation/context` | — |
| `xmip-core-event` | scaffolded | `module/foundation/event` | — |
| `xmip-core-journey` | scaffolded | `module/foundation/journey` | — |
| `xmip-core-message` | scaffolded | `module/foundation/message` | 15 |
| `xmip-core-node` | scaffolded | `module/foundation/node` | — |
| `xmip-core-party` | scaffolded | `module/foundation/party` | — |
| `xmip-core-stream` | scaffolded | `module/foundation/stream` | — |

### `xmip-core-message`, 15 technologies

All 15 composed in `module/foundation/message`.

- **scaffolded**, 15 — avro, binary, csv, edi-edifact, edi-tradacoms, edi-x12,
  fixed-width, form-urlencoded, hl7-er7, json, multipart, protobuf, text, ubl,
  xml

---

## Library

What capabilities are built out of.

| Repository | Maturity | Mount | Technologies |
| --- | --- | --- | ---: |
| `xmip-core-library` | reserved | not mounted | 12 |

### `xmip-core-library`, 12 technologies

The parent is not composed here, so what it composes cannot be read; every
technology below is declared only.

- **scaffolded**, 12 — asn1, codec, file, jose, mariadb, net, ntlm,
  postgresql, proxy, sql, ssh, tls

---

## Capability

Things Xmip does.

| Repository | Maturity | Mount | Technologies |
| --- | --- | --- | ---: |
| `xmip-core-authenticate` | scaffolded | `module/core/capability/authenticate` | 23 |
| `xmip-core-authorize` | scaffolded | `module/core/capability/authorize` | 14 |
| `xmip-core-context-operation` | scaffolded | `module/core/capability/context-operation` | — |
| `xmip-core-contract` | scaffolded | `module/core/capability/contract` | 20 |
| `xmip-core-expression` | scaffolded | `module/core/capability/expression` | — |
| `xmip-core-identify` | scaffolded | `module/core/capability/identify` | 19 |
| `xmip-core-logic` | scaffolded | `module/core/capability/logic` | 4 |
| `xmip-core-migrate` | scaffolded | `module/core/capability/migrate` | — |
| `xmip-core-path` | scaffolded | `module/core/capability/path` | 3 |
| `xmip-core-prepare` | scaffolded | `module/core/capability/prepare` | 10 |
| `xmip-core-process` | scaffolded | `module/core/capability/process` | 1 |
| `xmip-core-provision` | scaffolded | `module/core/capability/provision` | 4 |
| `xmip-core-receive` | scaffolded | `module/core/capability/receive` | — |
| `xmip-core-resilience` | scaffolded | `module/core/capability/resilience` | — |
| `xmip-core-retain` | scaffolded | `module/core/capability/retain` | 5 |
| `xmip-core-route` | scaffolded | `module/core/capability/route` | — |
| `xmip-core-schedule` | scaffolded | `module/core/capability/schedule` | — |
| `xmip-core-sdk` | scaffolded | `sdk` | — |
| `xmip-core-secret` | scaffolded | `module/core/capability/secret` | 8 |
| `xmip-core-send` | scaffolded | `module/core/capability/send` | — |
| `xmip-core-transform` | scaffolded | `module/core/capability/transform` | 9 |
| `xmip-core-transport` | scaffolded | `module/core/capability/transport` | 88 |
| `xmip-core-unit` | scaffolded | `module/core/capability/unit` | — |

### `xmip-core-authenticate`, 23 technologies

All 23 composed in `module/core/capability/authenticate`.

- **scaffolded**, 23 — api-key, aws-sigv4, azure-sas, azure-shared-key, basic,
  bearer, caching-sha2-password, certificate, digest, jwt, kerberos, ldap,
  mutual-tls, mysql-native-password, ntlm, oauth2, oidc, pam, password, saml,
  scram, ssh-key, windows

### `xmip-core-authorize`, 14 technologies

All 14 composed in `module/core/capability/authorize`.

- **scaffolded**, 14 — abac, acl, artifact, cedar, claim, contract, location,
  opa, party, policy, rbac, role, scope, transport

### `xmip-core-contract`, 20 technologies

All 20 composed in `module/core/capability/contract`.

- **scaffolded**, 20 — asyncapi, avro, csv, edi-edifact, edi-x12, fhir,
  fixed-width, graphql-schema, hl7-v2, json-schema, openapi, protobuf, regex,
  schematron, sql, toml, toon, wsdl, xml-schema, yaml

### `xmip-core-identify`, 19 technologies

All 19 composed in `module/core/capability/identify`.

- **scaffolded**, 19 — api-key, certificate, contract, cookie, dns, endpoint,
  header, ip, jwt, kerberos, mac, message, ntlm, oidc, party, saml, ssh-key,
  transport, username

### `xmip-core-logic`, 4 technologies

All 4 composed in `module/core/capability/logic`.

- **scaffolded**, 4 — grpc, http-api, matter, soap

### `xmip-core-path`, 3 technologies

All 3 composed in `module/core/capability/path`.

- **scaffolded**, 3 — edi, fhirpath, hl7-v2

### `xmip-core-prepare`, 10 technologies

1 of 10 composed in `module/core/capability/prepare`; a name marked `*` is one
the parent does not compose.

- **reserved**, 9 — bzip2*, canonicalize*, checksum*, chunking*, envelope*,
  framing*, hash*, quoted-printable*, tar*
- **scaffolded**, 1 — rpgp

### `xmip-core-process`, one technology

Composed in `module/core/capability/process`.

- **scaffolded**, 1 — bpmn

### `xmip-core-provision`, 4 technologies

3 of 4 composed in `module/core/capability/provision`; a name marked `*` is
one the parent does not compose.

- **reserved**, 1 — platform*
- **scaffolded**, 3 — acme, internal-ca, self-signed

### `xmip-core-retain`, 5 technologies

Declared, and none composed: `module/core/capability/retain` has no
`.gitmodules`.

- **reserved**, 5 — aws-s3, azure-blob, file, google-cloud-storage, sql

### `xmip-core-secret`, 8 technologies

3 of 8 composed in `module/core/capability/secret`; a name marked `*` is one
the parent does not compose.

- **reserved**, 5 — aws-kms*, azure-key-vault*, keyring*, pkcs11*, vault*
- **scaffolded**, 3 — dpapi, file, keychain

### `xmip-core-transform`, 9 technologies

1 of 9 composed in `module/core/capability/transform`; a name marked `*` is
one the parent does not compose.

- **reserved**, 8 — handlebars*, jolt*, jq*, jsonata*, liquid*, mustache*,
  tera*, xquery*
- **scaffolded**, 1 — xrust

### `xmip-core-transport`, 88 technologies

All 88 composed in `module/core/capability/transport`.

- **scaffolded**, 88 — activemq, amqp, as2, as4, aws, aws-kinesis, aws-s3,
  aws-sns, aws-sqs, azure, azure-blob, azure-event-grid, azure-event-hubs,
  azure-service-bus, bacnet, bluetooth, can-bus, canopen, coap, cotp, db2,
  dds, dhcp, dicom, dnp3, dns, ethercat, ethernet, ethernet-ip, file, ftp,
  google-cloud-storage, google-pub-sub, hart, http, ibm-mq, iec-60870-5-104,
  iec-61850, imap, io-link, iso-tp, j1939, kafka, knx, lorawan, m-bus,
  mariadb, mdns, mllp, modbus, mqtt, msmq, mssql, mysql, named-pipe, nats,
  nats-jetstream, nfs, obd-ii, opc-ua, oracle, peppol, pop3, postgresql,
  profinet, rabbitmq, redis-streams, redpanda, s7comm, secs-gem, serial, sftp,
  smb, smtp, snmp, sqlite, ssdp, syslog, tcp, thread, udp, uds, unix-socket,
  webdav, websocket, wireless-hart, wireless-m-bus, zigbee

---

## Operation

Running and governing Xmip.

| Repository | Maturity | Mount | Technologies |
| --- | --- | --- | ---: |
| `xmip-core-action` | scaffolded | `module/core/operation/action` | — |
| `xmip-core-archive` | scaffolded | `module/core/operation/archive` | 10 |
| `xmip-core-audit` | scaffolded | `module/core/operation/audit` | 10 |
| `xmip-core-cli` | scaffolded | `module/core/operation/cli` | — |
| `xmip-core-debugger` | scaffolded | `module/core/operation/debugger` | — |
| `xmip-core-declaration` | scaffolded | `module/core/operation/declaration` | — |
| `xmip-core-diagnose` | scaffolded | `module/core/operation/diagnose` | — |
| `xmip-core-firewall` | scaffolded | `module/core/operation/firewall` | — |
| `xmip-core-gui` | scaffolded | `module/core/operation/gui` | 1 |
| `xmip-core-observe` | scaffolded | `module/core/operation/observe` | 2 |
| `xmip-core-operate` | scaffolded | `module/core/operation/operate` | — |
| `xmip-core-powershell` | scaffolded | `module/core/operation/powershell` | — |
| `xmip-core-proxy` | scaffolded | `module/core/operation/proxy` | — |
| `xmip-core-report` | scaffolded | `module/core/operation/report` | 39 |
| `xmip-core-test` | reserved | not mounted | 2 |

### `xmip-core-archive`, 10 technologies

All 10 composed in `module/core/operation/archive`.

- **scaffolded**, 10 — aws-s3, azure-blob, file, google-cloud-storage,
  mariadb, mssql, parquet, postgresql, sql, sqlite

### `xmip-core-audit`, 10 technologies

3 of 10 composed in `module/core/operation/audit`; a name marked `*` is one
the parent does not compose.

- **reserved**, 7 — elasticsearch*, kafka*, mssql*, opensearch*, otlp*,
  postgres*, sqlite*
- **scaffolded**, 3 — file, syslog, windows-event-log

### `xmip-core-gui`, one technology

Composed in `module/core/operation/gui`.

- **scaffolded**, 1 — vscode

### `xmip-core-observe`, 2 technologies

All 2 composed in `module/core/operation/observe`.

- **scaffolded**, 2 — otlp, prometheus

### `xmip-core-report`, 39 technologies

33 of 39 composed in `module/core/operation/report`; a name marked `*` is one
the parent does not compose.

- **reserved**, 6 — csv*, html*, json*, pdf*, prometheus*, sql*
- **scaffolded**, 33 — accounting-act, ai-act, application-dependency,
  assistance-and-access-act, capacity, cloud-act, data-act, dora, e-evidence,
  ehds, eidas, euci, executive-order-12333, expiring, exposure, firewall,
  fisa, fisa-702, gdpr, information-technology-act, investigatory-powers-act,
  ksf, national-intelligence-law, national-security-letter, nis2, parties,
  pdl, protective-security-act, resilience, safeguard, security, throughput,
  yarovaya-law

### `xmip-core-test`, 2 technologies

The parent is not composed here, so what it composes cannot be read; every
technology below is declared only.

- **scaffolded**, 2 — module, system-test

---

## Platform

Platform-wide runtime services.

| Repository | Maturity | Mount | Technologies |
| --- | --- | --- | ---: |
| `xmip-core-cluster` | scaffolded | `module/platform/cluster` | — |
| `xmip-core-configure` | scaffolded | `module/platform/configure` | — |
| `xmip-core-persist` | scaffolded | `module/platform/persist` | 3 |
| `xmip-core-runtime` | scaffolded | `module/platform/runtime` | — |

### `xmip-core-persist`, 3 technologies

2 of 3 composed in `module/platform/persist`; a name marked `*` is one the
parent does not compose.

- **planned**, 1 — postgresql*
- **scaffolded**, 2 — rocksdb, sqlite

---

## Example

What shows how a module is built on Xmip; no part of it.

| Repository | Maturity | Mount | Technologies |
| --- | --- | --- | ---: |
| `xmip-core-contract-c_cpp` | scaffolded | `example/contract-c_cpp` | — |
| `xmip-core-contract-go` | scaffolded | `example/contract-go` | — |
| `xmip-core-contract-java` | scaffolded | `example/contract-java` | — |
| `xmip-core-contract-python` | scaffolded | `example/contract-python` | — |

---
