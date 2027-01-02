# Xmip runtime model

What Xmip does at runtime: how a Stream becomes a Message, how the Message
travels, and what an operator can do to it afterwards.

This is the architecture specification. It replaced four earlier
specifications and the architecture documents written before ADR-0020;
where they conflicted with each other or with an accepted ADR, section 23
records the ruling rather than hiding it. Their history is in git.

**This document states the decided design, and much of it is not built.**
How much of each capability is built — in the assembled service, built but
not in it, decided and not built, or open — is said once, in the
[estate map](estate-map.md#what-is-built), and cited beside a promise here as a link
whose words are that state.

## 1. Purpose

Xmip reliably receives, moves, understands, validates, processes, delivers,
observes and recovers information over time.

Xmip is:

- Stream-centric at its foundation.
- Stream- and Message-centric in processing and in operations; a Journey is
  metadata on a Message's travel.
- Immutable by design.

## 2. Stream, Message, Section, Journey

The words are `terminology.md`'s, *Xmip's words, and the same words elsewhere*.
In this document Stream, Message, Journey and Subscription alone are Xmip's.

**Xmip Stream** — immutable data received by, or produced within, Xmip, with
its context properties. The owner, 2026-12-29: *A stream can come to Xmip in
many ways, HTTP, FILE, SQL or what not. The circumstances make stream context
properties. Like folder name, file name. Content-Type, Media-Type.*

```text
incoming stream    HTTP, FILE, SQL or any other, with its context properties
  becomes
Xmip Stream        the same context properties, propagated
  goes through the receive order (section 5) and becomes
Xmip Message       the same context properties, and additional ones, as Promotion's
  a Xmip Subscription matches it, which is routing, and creates a
Xmip Journey       the context properties the Xmip Subscription adds
```

The owner, the same day: *Any type of incoming stream becomes a Xmip Stream, the
context properties of the incoming Stream get propagated to the Xmip Stream. The
Xmip Stream goes through the motions and becomes a Xmip Message, the Xmip
Message will have additional context properties, like Promotion*; *and then the
Xmip Subscriptions that will add context properties to the Xmip Message's
Journey.* And: *The
Message is on a journey and keeps its context properties.* So it is, from
arrival to send: a Xmip Stream made of another keeps its context properties,
and each Xmip Stream of a Batch has its own.

**Xmip Message** — a processing unit over immutable content, with a message id,
its context, and one or more Sections. An XML, JSON, CSV, EDI, HL7 or FHIR instance, or text or
binary payload, may be *represented* by a Message. **A representation is not a
Contract.**

**Section** — a Xmip Stream within a Xmip Message, with a section id, metadata
and a reference to the Xmip Stream. Sections refer to the same one when content
is unchanged.

**Xmip Journey** — metadata on a Message: the history, audit events and lineage
of its travel to one Subscription. It is created when a Xmip Subscription matches
a Xmip Message, which is called routing (the owner, 2027-01-01). A Subscription matches a Message by its
context values — its Receive Location, its Receive Port, its promoted
properties and its other Message values; the Stream, wrapped in its Message,
is what travels (ADR-0013, amendment 2026-10-29). The owner, 2026-10-30:
*Stream first, goes into a message, handled by a journey.* The Stream comes
first and goes into a Message; the Message is handled by its Journey through
Xmip, which records the travel; the Journey ends when the Message is sent out
as a Stream. The owner, the same day: *the message is centric, journey is a
support for the message*.

A new Message is created when Xmip performs an operation producing a new
message state — Assignment or Transformation. **Routing alone creates no new
Message.**

**Prepare keeps its Message** (the owner, 2026-10-09: *I think the message
should be the same before and after Prepare, the stream changes, and it will
be in the message history*). On the Receive and the Send side, Prepare
makes a new Stream and no new Message: it runs before the Message is made on
receive, and after the last one on send, and the Journey records the Stream it
took and the one it made. The owner, 2026-10-30: *Once a message is altered by Prepare,
Transform or Assign it should be recorded in its Journey.* Built 2026-12-31: on
receive the new Xmip Stream names the one it was made from; on send the entry of
the send names the Xmip Stream taken, the one made and the Xmip Message that
left, which is another one only where a Send Port transformed it. Its bytes
are not kept, since a Preparation may encrypt them so that nobody reads them:
the entry has their length and their SHA-256 digest, which prove what left (the
owner, 2026-12-31: *Keep the digest and length*).

## 3. Immutability

**Streams, Messages and Journeys are immutable** (the owner, 2026-12-29:
*streams, messages and journeys are immutable. Assignment and transformation
can create new streams, messages and journeys*; *all three are immutable*).
What is recorded of any of them is never edited. A change makes a new one, which
names the one it came from, and the old one is kept.

**It is all about evidence** (the owner, 2026-12-31). What could have been
changed proves nothing, even where nobody changed it. Xmip has to show what
arrived, from whom, what was done with it and what left, and nobody should have
to take its word for it. One identity therefore means one content, for good.

**`XmipStream`, `XmipMessage` and `XmipJourney` are immutable, the context of
each with it, and only these make a new one**
(the owner, 2026-12-31: *A XmipStream and its context as a XmipMessage and
XmipJourney is immutable. … It takes assignment or transformation to create new
XmipStream, XmipMessage and subscriptions to create a new XmipJourney*):

| New | Made by |
|---|---|
| Xmip Stream | an incoming stream, an Assignment, a Transformation or a Prepare |
| Xmip Message | a Xmip Stream received, an Assignment or a Transformation |
| Xmip Journey | a Xmip Subscription that matches |

Immutable means that nothing is set, added or removed once it is made. A
`XmipJourney` is therefore made whole by the Xmip Subscription that matches, and
does not grow. What happens on the way is evidence of its own: each entry is a record,
immutable from when it is made, that names the `XmipJourney` it belongs to, and
where the `XmipJourney` stands is read from its entries.

**The new one names its predecessor, never the other way around** (the owner,
2026-12-31: *The next XmipStream, XmipMessage or XmipJourney can and shall have a
relation to its predecessor. Not the other way around*). The predecessor was
finished before the next one existed, so it cannot know of it: what came after
is found by asking which name it. A `XmipStream` that arrived has none before it.

- A **Stream** is what arrived or what a step wrote, byte for byte, and that is
  what makes replay, audit and preservation mean anything.
- A **Message** is made with its context: the identities settled at arrival,
  the transport's headers, the Receive Location. A value it does not have yet,
  a promoted property say, is in the next Message, which shares its Sections.
- A **Journey** is made by the Xmip Subscription that matches. What is
  recorded of its travel is entries that name it, each made once and never changed, and a Message
  matched anew has a new Journey.

```text
context changes    a new Xmip Message, the same Xmip Streams    Assignment, Promote
content changes    a new Xmip Stream and a new Xmip Message     Transformation, Demote
bytes prepared     a new Xmip Stream, the same Xmip Message     Prepare
travel goes on     a further entry, naming the Journey
```

*Corrected 2026-12-29. Since 2026-08-26 this section said that a Message and a
Journey are not immutable, since a Message collects context and a Journey
history. Neither does: there is a new Message, and an entry beside the Journey.*

**Xmip Storage is immutable with them** (built 2026-12-31): a Xmip Stream, a Xmip
Message, a Xmip Journey and each entry is written once. The same written again
changes nothing, and anything else under its identity is refused. Where a
Xmip Journey stands is kept beside it for a search, made from its entries, and
is the only record of the four that changes. The queue's claim on the work is
the work's and not evidence.

### Nothing executes on arrival

**Every Stream and Message is durably queued, with its Journeys, until it
completes or retention applies, and is archived before either**
(the audit is archived by its retention window:
[built, in the assembled service](estate-map.md#retention-archiving); a Message
is kept). Xmip is queue-driven end to end. Arrival enqueues; it does not execute. **A Message rushes through,
unless it encounters a Work Process** (ADR-0013, amendment 2026-10-29).

The reason is stated best plainly: **you never know when the hardware has time.**
A receive burst does not get to decide how much CPU exists, an edge device does
not get to assume it can keep up, and a node that is saturated must be allowed
to fall behind rather than fail. A queue is what converts "too much work right
now" into "work that takes longer", which is the difference between a slow
estate and a broken one.

Three consequences that are otherwise surprising:

**Backpressure is the normal state, not an incident.** A growing queue means
the estate is absorbing more than it can process this second, which is what it
is for. Alerting on queue depth alone reports weather. A node says what it
bounds is Working while work waits for room and it keeps up, and Stressed or
Exhausted only from pressure sustained across `[tuning] pressure_window`:
what waits never cleared, ends no smaller than it began, and the oldest wait
spans the window (ADR-0076, clauses 1 and 2; `observe::pressure`).

**Ordering is a property of the queue, not of the code.** Anything needing
sequential processing gets it from queue discipline, never from work happening
to be executed in the order it arrived. See *A claim is not ordering*
below — they are constantly confused and are not the same guarantee.

**Durability precedes execution.** A Message is on disk before anything acts on
it, which is what makes replay from a checkpoint meaningful and what makes
"an accepted Message shall never disappear" achievable rather than aspirational.

### The Ledger

The queue has a name: **the Ledger** (the owner, 2026-10-01: *ToDo is a bad
name, propose a better one*; the assistant proposed Ledger; the owner:
*Ledger is good*). The owner, 2026-10-30: *The Ledger is the evidence of
messages being traveled by a Journey*, and *I can travel, a journey is
recorded*: the Message travels, and its travel is recorded as its Journey,
which never travels itself. It holds every Stream, written in chunks, every
Message and every Journey, with the state of each Work Process, retry,
failure and replay state, and the Messages a paused Subscription holds.

**A Work Process's state is two tables of its own** (built 2026-10-22,
section 22): **Process Instance**, each Instance's state whole, by its
identifier, with how many turns it has taken and whether it has ended; and
**Instance Key**, each value an Instance is correlated by — named from the
Work Process, the Correlation and the key's values in full — and the
Instance it belongs to. Both
are written in a turn's one write and nowhere else, an Instance only over
the turn it was read at, and a key only where it belongs to no Instance or
to the one writing it: two first arrivals of one key never both start an
Instance, the later joins the first when taken again, and a key is let go
only by its own Instance (ADR-0066, amendment 2026-11-04). Beside them, each Stream that holds a place in a
sequence end to end has its count of open Journeys, kept by the writer in the
writes that open and end them (*Sequences*, below).

**The Ledger belongs to the cluster, not to a node** (the owner, 2026-10-01:
*There is nothing local about either RocksDB or SQLite, they are cluster
services running on one or more nodes*; and *All DB records have to be
central and clusterable, if one node fails another one should be able to
pick up*).

**Xmip Storage is the doorway to it.** The nodes declaring the **Storage**
role (`deployment-model.md` sections 3 and 7) serve every storage operation —
write a Stream chunk, write a Message, claim a Message, hand it on, write an
audit record — and every other node calls those operations, never a database
directly. A node reaches the Storage nodes
round robin, from the list of their addresses in its TOML, and more than
one Storage node is the safety (the owner: *to
have one or more Xmip Nodes with role Storage would be a safety… Xmip could
just do a round robin over Xmip Nodes roled Storage*). The round robin is
per statement, not per operation (the owner, 2026-10-03: *When accessing
storage, it should be the same storage node throughout a statement, even if
it is repetitive. Writing chunk 1 to n should be regarded as one statement,
one call against StorageN* — and the Publication and its Journeys are the
same statement): a receive cycle's chunks, its Publication and its Journeys
are asked of one Storage node, and one that stops answering mid-statement
fails the statement rather than moving it to another.

**Only a node with the Storage role stores** (the owner, 2026-10-20). A node
keeps Xmip Storage itself only where its roles declare `storage`; every
other node calls a Storage node through `[storage] nodes`. A one-machine
node carries the Storage role, and is its own embedded Storage node; a node
declaring neither the role nor `[storage] nodes` is refused as it starts,
in words naming both (ADR-0056, amendment 2026-10-20). Every other node
reaches them over Xmip's mutual TLS with the certificate, key and anchors
`[storage]` names, and a Storage node serves them at `[storage] listen`
(ADR-0056 and ADR-0067, amendments 2026-10-22).

**Embedded Storage nodes are a primary and its standbys** (drafted:
ADR-0056, amendment 2026-10-22, the owner's design of 2026-10-01 brought
forward from option C below). Round robin over Storage nodes in front of
one database server shares one Ledger; embedded Storage nodes each keep
their own, so a cluster's are one **primary**, serving every operation, and
its **standbys**, each copying the primary's engine writes behind it, in
the order written, asynchronously. A standby serves no operation and says
so, and a node asks the next listed. The Storage nodes settle which is the
primary themselves, the first listed the first: one is promoted only where
every one listed answers and none is a primary — the one holding most of
the latest epoch, the first listed of equals — and each promotion raises
the **epoch**, a primary of an earlier one asked by no node that met the
later. One to be promoted keeps its epoch before it asks every one listed
again, and is promoted only where none other holds it, so at most one is
promoted in an epoch (ADR-0056, amendment 2026-11-22). **There is no
witness, so there is no automatic failover**: a primary that vanishes —
killed, its machine lost, cut off — is waited for, never replaced, and the
cluster settles once it is back (the owner, 2026-11-08: *automatic standby
promotion is off until there is a witness*; ADR-0056, amendment
2026-11-08). **A primary stopped in order hands over**: it hands on
everything it wrote and, its stop drained, names a standby holding every
write its successor, which keeps the next epoch, has it acknowledged, and
is promoted at once, what is asked of either held, never refused, across
the hand-over; the stop waits for that epoch kept for as long as the
successor says it is keeping it, so a slow disk lengthens the stop and
only the successor's silence ends the wait (the owner, 2026-12-05: *Yes,
keep waiting while the successor works*; ADR-0056, amendment 2026-12-05);
and the former primary follows it on from where it stopped once back.
Only a Storage node listed follows, by the certificate it proves (the
owner, 2026-11-23: *That has to be sorted, nothing can be left*, and
2026-11-24: *Do as you propose*; ADR-0056, amendments
2026-11-23 and 2026-11-24), a caller looked for among them only once it
proved a node, and those listed asked again for one none presented at most
once a `[tuning] storage_silence` (the owner, 2026-12-02: *Yes, go ahead*;
ADR-0056, amendment 2026-12-02). One killed loses what it had not handed on, which
the owner accepted on 2026-10-01. A Storage node's
stop ends each connection at its next question, the one in hand answered,
so a node that keeps asking it never holds the stop (ADR-0056, amendment
2026-11-12, *a Storage node's stop ends a connection its node keeps asking
on*). A standby is handed a write only once its primary has synced
it, and each epoch is written, durable, before a role is taken in it; what
a failover loses and duplicates is `xmip-core-persist`'s README, *What a
failover loses*.

**Incremental recovery.** A standby resumes numbered replay when its
history and position are still covered by the primary's window. Otherwise
a returning standby compares ordered pages of engine keys and SHA-256
digests of sealed values over mutual TLS. It requests changed and missing
values, verifies them before applying them and removes local records absent
from each range, including the tail. Both stores scan their records.
Matching values stay on disk. A first copy or a legacy peer uses a full
snapshot. Both recovery modes protect writes from the start of each scan
until replay catches up.

The primary uses the runtime silence budget for both page replies and
durable write receipts. A socket poll checks for shutdown. The operator
can override the silence budget with `[tuning] storage_silence`. Only a
confirmed receipt counts toward two-copy durability.

A standby taking either snapshot is **copying**, then **catching
up** — replaying the writes its primary took while it read each database
page by page, which the pages reflect in part, as far as the primary said
its read reached — then **ready**, and only a ready one is promoted: the
state is kept durable, so one started again part way is still not
promoted, and it is said in the Storage node's record at `<node>/storage`,
which every surface shows, Working until it is ready (ADR-0056, amendments
2026-11-12 and 2026-11-13; the owner's order, 2026-11-12). A standby
holding no history's writes — started empty, or a former primary — is
copying from when it stands by its primary, before it keeps that primary's
epoch, so one waiting for its first whole copy is never ready, never
promoted, and never taken for one holding the epoch's Ledger (ADR-0056,
amendment 2026-11-15). A primary knows
each standby by the node its certificate names, never by its address, and
counts replay writes, transferred snapshot entries and bytes including
comparison metadata, and its node draws a link to each standby in the Topology, the
relation *copies to*, streaming over Xmip Storage at the rate it copies
(ADR-0052 and ADR-0056, amendments 2026-11-13). That list is the one every
node shows each standby by: a node is told through the waits it asks each
time who follows the primary changes, so a standby stopped is said *not
following the primary* as soon as the primary knows (ADR-0056, amendment
2026-11-22). A Storage node stopped ends at once, a standby mid-copy and a
primary handing on a whole copy alike (problem 94). A Storage node whose sync
fails stops: it reads and writes nothing more until it is opened again over
its log.

**How the cluster's nodes are related is by role, against the configured
order** (`observe::topology::relate`; ADR-0052 and ADR-0056, amendments
2026-11-13, the owner: *Related by its role in the cluster, not by name*).
Work is handed from stage to stage: a node serving a stage *hands work to*
each node serving the next — receiving to work-processing, work-processing
to sending — through Xmip Storage, written into the first Storage node
`[storage] nodes` lists, the configured primary, which *copies to* each
later-listed one; a node declaring operational or monitoring *operates*,
*monitors*, or *operates and monitors* every other. No configured line runs
into Storage, and what a Storage node measured rides the hand-overs at
each node (ADR-0052, amendment 2026-12-05). The configured lines never
move with a promotion: after one, a hand-over's words still name the first
listed, which is the truth of the configuration. The map stands the nodes
by the same roles and order, never by traffic, as the Reference
Environment map draws them: the receiving, work-processing and sending
nodes across the path, a node serving more than one stage in the combined
lane below it, Xmip Storage beneath (`observe::topology::layout`).

**What is behind the Storage nodes is decided per site** (the owner, later on
2026-10-01: *The storage node may or may not carry the SQL storage, it is an
IT-infrastructure question… How IT-infrastructure designs their Database
servers is their concern*). Two forms are decided:

- **A shared database server** that IT runs on the internal network —
  PostgreSQL first, SQL Server and MariaDB later — chosen as option A (the
  owner: *Go ahead*). Its clustering, failover and backup are IT's.
- **One embedded Storage node**, RocksDB and SQLite through
  `xmip-core-persist`, for a single machine and an edge site. **It has no
  failover**: when that node is gone, so is the site's storage until it
  returns. A sensor gateway is its own Storage node, declaring the Storage
  role, so it has a Ledger, no
  broker, and the same execution model as a forty-node estate.

**Either way Xmip Storage keeps three databases**, one to each data domain.
The ruling of 2026-10-01 kept two (the owner: *We still need the
distinction between runtime and administration databases, regardless of
backend database technology*): the **runtime database**, which is the
Ledger, and the **administration database**. It is extended, not
contradicted, by a third, the **audit database** (the owner, 2026-10-10:
*The audit part might be better off in its own database so it can be hosted
on a different set of nodes, different storage*; ADR-0070, amendment
2026-10-10). Each is a table of its own in the configuration,
`[runtime]`, `[administration]` and `[audit]`, its `storage` and its
`connection` (the owner, 2026-10-10: *I would do it like runtime, storage,
connection string. Same for audit and administration*), so each may be on
another technology and another server: on an embedded Storage node RocksDB
and two SQLite stores, under the data directory where a table is left out;
on IT's servers behind option A, three separate databases
(`deployment-model.md` section 7). Runtime matter is central there,
so another node with matching node roles can pick up; the administration
database keeps what must be shared and kept over time — operator state,
deployment state, cluster membership — and the Subscriptions each Host
Service writes from its TOML as it starts
([decided, not built](estate-map.md#shared-subscriptions)); the audit
database keeps the audit history.

**Built 2026-11-13: the cluster's membership** (ADR-0056, amendment
2026-11-13). The administration database's `membership` table has a row for
each start of each node, kept, never deleted (ADR-0040, amendment of the
same day): each node writes its row once it reaches Xmip Storage — its
roles and their evidence, where its operate and sync listeners answer, its
place among the Storage nodes, the save and serial of the slice it runs —
and again as it stops in order, Xmip Storage setting when. The members now
are each node's latest row. **One node's starts are ordered by the node,
and Xmip Storage checks the order** (ADR-0056, amendments 2026-11-19 and
2026-11-20): a process's first write registers it and every later write
updates its own row alone; each start is numbered by its node above the
number it kept last and never below its clock, kept in `<stem>.start.toml`
beside its pin before its first write, and a process registers only above
its node's latest start, so one whose first write lands after a later
start registered is refused as superseded and says so, and the later start
stays the member. A node follows them through the same wait the
send step takes (`XmipStorage::wait_queues`), which names the table by its
latest write and answers as a row is written, and says at
`<node>/membership` whether the save it runs is its peers'
(`runtime::membership`, the `xcluster::Membership` every follower of the
members takes).

**Built 2026-11-13: a monitoring node gathers the cluster** (ADR-0027,
ADR-0056 and ADR-0067, amendments 2026-11-13). A node declaring the
monitoring role follows the members it reads there, each over its operate
listener as an Observer — every node lists the monitoring nodes among its
`[operate] observers`, written with its slice (ADR-0009, amendment of the
same day) — and itself in process, and assembles the cluster's view with
the one gatherer (`runtime::plane::gather`): every member's own
publication merged, each member's `<node>/reached` (reached, did not answer
and why, or stopped in order), the cluster's rollup and its drawing by
role. When the members change, they are followed anew. Each view is written
once and answered on the node's operate listener as `Cluster`, its follower
told by `ClusterWait`, at the cluster's scope, its source saying who
gathered it and how many it reached (*CL1, gathered by OP1: 9 of 9 nodes
reached*); `Publication` stays the node's own, and a node that gathers
none refuses `Cluster` in words naming the role (`runtime::plane::monitoring`,
`runtime::running::gathering`).

**Proposed 2026-10-09: what the Ledger is searched by.** A record's body
is sealed and found by a keyed hash, which leaves an operator nothing to
search by. The proposal lays out every single value of each Journey,
Message, held Journey, Dead Message Queue entry, kept audit record and
administration record in a column of its own table, in the clear (the
owner, 2026-10-09: *Store it in the clear*; *All columns shall be laid
out*); a list stays in the body. They are written in the record's own
write, so the index never disagrees with the data, and asked through
`XmipStorage::query`, one typed question per table (`deployment-model.md`
section 7).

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

**Encryption** (the owner, 2026-10-01: *Xmip encrypts to Xmip Node with
Role/Type Storage, from there it is the IT infrastructure/operations to
decide*; and for the embedded Storage node, *Well then Xmip has to support
encryption of that*): everything between a node and a Storage node travels
over Xmip's own TLS; behind a database server IT runs, encryption at rest is
IT's and operations' decision — SQL Server's Transparent Data Encryption or
encrypted disks, for example; on an embedded Storage node, test nodes
included, Xmip encrypts its own files at rest itself (ADR-0063, amendment
2026-10-01; `deployment-model.md` section 7).

**The comparison is BizTalk's MessageBox, and so is the warning.** The
MessageBox was a shared SQL database holding every message and every
subscription for the whole group, and it was where BizTalk went to die under
load — every scale-out story ended in "add another MessageBox and partition
across them", which is an admission that the design put a cluster-wide write
hotspot at the center of the runtime. Said honestly, option A is a shared
database too, and its write rate is the cluster's limit. What differs is the
doorway: no node writes the database directly, so Xmip Storage's operations
are the only access pattern the database meets, and how the database is
built, clustered and tuned for them is IT's. If A's latency proves too slow,
two forms are recorded for later, and only for then
(`deployment-model.md` section 7): C, an embedded engine per Storage node
with Xmip copying from a claimed primary to standbys, and D, C for the hot
Ledger with A for history. C is built for embedded Storage nodes, drafted on
2026-10-22 while A is not built (*Embedded Storage nodes are a primary and
its standbys*, above); its witness is not, so its failover waits for a
primary that vanishes to return (ADR-0056, amendment 2026-11-08), and only
a primary stopped in order is succeeded at once (amendment 2026-11-23).

**Every Ledger write counts only once the database has it durably** (the
owner, 2026-10-01: *Safe way*), the hand-ons between steps included. Behind a
database server that is its commit; on the embedded Storage node it is a sync
to disk, and group commit lets many concurrent writes share one sync.

**One sync per receive cycle.** A Stream's chunks are written without a sync
of their own, and the Publication's durable write makes them durable with it:
on the embedded Storage node one sync of `RocksDB`'s write-ahead log covers
every write before it, and the Storage node a node reaches syncs the same way
at the Publication. Nothing is acknowledged before the Publication commits, so
a crash before it leaves at most chunks no Message refers to, which the
sender, never acknowledged, sends again; an acknowledged Message has its
Stream, its Message record and its Journeys in the Ledger. The chunks and the
Publication are one statement, asked of one Storage node (*Xmip Storage is
the doorway to it*, above), so the sync that covers them is that node's (the
owner, 2026-10-03). The embedded Storage node's writer answers a Publication
once it is written and decided, and syncs it right after: the answer carries
when it is durable (`persist::storage::Durable`), what the receive cycle and
every send of its Messages waits on before anything is acknowledged or seen
by a far end (section 10; ADR-0018, amendment 2026-10-20). So is the claim a
send scan takes, asked ahead of its sync: answered once readable, with when
it is durable, and no far end sees the send before that (ADR-0018,
amendment 2026-11-12). Every other write is answered once durable. The
write-ahead log is written to its file by the
sync alone (`RocksDB`'s `manual_wal_flush`): a write before it is kept in
`RocksDB`'s own buffer of the log, so a Stream's chunks never wait while
another thread syncs the log — on Windows a write to a file waits while the
file is flushed, and each Message's chunks waited out the previous
Message's sync — and a write not yet synced goes with its process, as
nothing anyone was told of does (ADR-0018, amendment 2026-10-20).

**Redelivery after a lost Receive acknowledgement.** The transport gives
Receive a stable record identifier where one exists. Xmip scopes it to the
cluster, Receive Port, Receive Location and accountable Party. Moving that
Location to another worker keeps its identity. The Ledger writes a receipt
with the first Publication or the decision to release the debatched children.
Concurrent receivers share this decision. The receipt includes the first
Message ID and a digest calculated while reading the Stream. On redelivery
with the same bytes, Receive waits for durability and acknowledges without
publishing again. Different bytes under that identity fail the Receive cycle.
Equal bytes under distinct record identifiers remain separate inputs.

- Kafka and Redpanda use partition offsets. Redis Streams, Kinesis and
  JetStream use stream entries or sequence numbers within their source.
- SQS and SNS use the message ID the service assigns, Pub/Sub the
  server's, Service Bus the sequence number. AS2, AS4 and PEPPOL use the
  protocol's identifier within its sender, the protocol's own rule for
  duplicates.
- AMQP, RabbitMQ, ActiveMQ, MSMQ, IBM MQ and Event Grid have no record
  identifier. The sender chooses theirs or can repeat it, and a second
  message under one was acknowledged and lost until 2026-12-25. Neither do
  SQL and SQLite: a row can be set back to new, and its key used again.
  These receive **at least once**: a node that dies after its Publication
  and before its acknowledgement is sent the input again and publishes it
  again. A consumer that cannot take one twice identifies it by content.
  An Event Grid batch has one answer for all its events and is sent again
  whole, so its events are published in one write or not at all: one that
  fails publishes none of them (ADR-0018, amendment 2026-12-27).
- IMAP needs a UID and UIDVALIDITY. POP3 needs UIDL.
- Object stores can provide a unique generation, as Google Cloud Storage
  does. A content tag alone cannot distinguish separate uploads.
- File resumes its existing claim with the reserved Message ID (ADR-0024).
  An anonymous Stream, delivery tag or row position cannot identify a retry.
  Xmip never infers duplication from equal payloads alone.

Keep source identifiers unique for the lifetime of the Location. A reset
of offsets or reuse of row keys needs a distinct source namespace or a new
Location. Receipts prevent duplicate Publication. A retry can still read
and stage the Stream again. Broker checkpoints, Send acknowledgement and
destination recovery are separate.

**What a Receive Location takes in a second.** Each Receive Location has two
limits, and both hold: Messages a second and bytes a second. A Location that
says nothing has the defaults, and each key is changed alone:

```toml
[receive_locations.limits]
messages_per_second = 1000
bytes_per_second    = 100000000   # 100 MB
receipts_kept       = "24h"
```

A limit slows and refuses nothing. The Location asks its transport for no
more while the second has no room, and what it does not take stays at its far
end: a connection not yet accepted, a file in its directory, a record on its
broker. Bytes are counted as they are read. A Stream of any length passes: once
the second is used up its next read waits, and the sender is held back by its
own connection, so no Message is held whole to be counted. One second's worth
unused is kept for a burst. The waits end at once as the node stops, and what
arrived before it is carried to its end.

A Location at a limit says so in its node's health, at
`<node>/pressure/receive-messages/<Location>` or
`<node>/pressure/receive-bytes/<Location>`: Working from the first wait, and
Stressed once it has been there for the pressure window, naming the setting
that raises it. A limit is the Location's on each node that runs it.

**Receive receipts.** A receipt makes a record its source sends again known,
so it opens no second Journey. It is kept for `receipts_kept` at least, 24
hours by default, measured from the first Publication on the Storage clock. A
repeat does not extend it. The writer keeps the receipt in the Publication's
own write, and a failed Publication leaves none. No number of receipts stops a
Location from receiving.

Storage retires receipts oldest first. Each Publication retires up to two
whose time has passed, more than it adds, and Storage maintenance retires a
page of every queue. A repeat that arrives after its receipt is retired is a
new input and opens another Journey. Set `receipts_kept` longer than the
longest time the source may send a record again, with outages, backlogs,
manual rewinds and clock differences at promotion counted in. At the default
limits a Location that takes 1,000 identified records a second all day keeps
86.4 million receipts, some 8 GB before keys, database overhead and
replication.

**Ownership of Receive Streams.** The node stages the original Stream
from its first chunk, even when the transport supplies no record key.
Conversions produce separate Streams. Publication releases the original
and the Message's final payload from staging in the same Ledger write.
For converted Messages and Debatch parents the Ledger records the original
Stream ID under the Message or parent ID. A source receipt compares the
original bytes, even when the published representation differs. An anonymous
input consumes no receipt and has no protection against source redelivery.

A transport refusal precedes staging. If Message creation or validation
refuses a complete, authorized input, Storage retains the original before
the refusal is returned (ADR-0013). A truncated read is never a complete
original. A failure to retain is a failed Receive cycle.

Superseded conversions, interrupted writes and duplicate attempts discard
their private copies in pages of up to 64 chunks. A crash leaves the cursor
in the Ledger. Storage maintenance resumes interrupted cleanup and reclaims
abandoned copies after five minutes without progress. A late worker whose
private Stream has expired must retry. No cleanup request can remove an
original released by Publication or refusal retention.

Message, Journey, Stream and destination records have separate lifetimes.

**Work moves by claim.** A node takes a Message on one way of its travel by
a claim through Xmip Storage, held in its Journey: a conditional update in the database — set the
owner where the owner is empty or lapsed — time-limited, and renewed while
the work runs. A node that dies stops renewing, its claims lapse, and any
other node capable of the work claims it and resumes from the last finished
step. Every hand-on is one atomic write — the step's result, the Message's
next place and the claim released together — so a lapse never finds half a step. What
Xmip does and what IT's infrastructure does is `deployment-model.md`
section 9.

*It used to cost two things.* The first was that work did not move by itself:
a store written by one node was that node's, and moving its work was an act
nobody had designed — the contradiction with section 22's *Process State
belongs to the cluster*, resolved in section 23 note 12. The second was
cluster-wide exclusiveness for arrivals, which ADR-0024 removed by claiming
the artifact at the endpoint, where the Party's storage is the shared write
path. A Journey's claim is the other case: Xmip's own state has no endpoint,
and the database behind Xmip Storage is where it is claimed (ADR-0024,
amendment 2026-10-01). The owner recalled it as the old exclusiveness; the
word is ADR-0024's, a claim.

### The queue is the store, not a broker

**Xmip has no message broker and needs none.** The Ledger is not a broker.
It is the shape of the persistence model:

```text
Stream written to the Ledger, in chunks
    Message record created, referencing that Stream
        Journey record created, once, for each Xmip Subscription that matches
            an entry of the Journey for each thing done, each once
```

None of those is changed afterwards. Where a Journey stands is read from its last
entry. Selecting work is a query over that and over the queue, and completing
work writes a further entry. That is a queue in every sense that
matters — durable, ordered where ordering is configured, survives restart — and
it is MSMQ, MQ Series or RabbitMQ in none of them.

Xmip already requires a durable store, and a broker beside it would be a
second system to run for a question the store already answers. That holds
offline, and offline means no internet — the internal network and a site's
own servers are fine (the owner's correction, 2026-10-01; ADR-0045). So a
database server a site runs on its own network, behind Xmip Storage, is the
site's infrastructure, as its network and its disks are, and not a
dependency on somebody else's service over the internet. Xmip still needs no
broker. The access
pattern is a work queue's — high write volume, read by key, replay from a
known state — which is what the embedded Storage node's RocksDB is chosen for
and what Xmip Storage's operations ask of a database server
(`deployment-model.md` section 7).

**The manifest will mislead someone about this.** `xmip-core-transport-msmq`,
`-rabbitmq`, `-kafka`, `-ibm-mq` and a dozen more exist — as **integration
targets**, things Xmip talks to on somebody else's behalf. None of them is
infrastructure Xmip runs on. An estate can use Xmip with no broker anywhere,
and a purpose-compiled runtime on a small device does exactly that.

### A claim is not ordering

Two different guarantees, routinely treated as one:

**A claim** says *one holder at a time*. It says nothing whatever about which
item that holder takes, or in what sequence. ADR-0024 owns it, and the holder is
established at the endpoint rather than by a lease inside Xmip.

**Ordering** says *these items are processed in this sequence*. It is declared
on the artifact, not inherited from the claim.

The relationship is one-way. **A claim is necessary for ordering and does not
provide it** — two concurrent processors reorder work by definition, so ordering
requires exclusive possession first; but a single holder taking items in
whatever sequence it likes is perfectly exclusive and completely unordered.

Ordering needs three things a claim does not supply:

**A key.** Ordered *by what*? A Correlation says: the values work is
spread over, per Party, per client, per device, so that unrelated sequences run
in parallel while each sequence stays intact (ADR-0024 and ADR-0066,
amendments 2026-10-22). Where nothing is configured, a Receive Location orders
its own Streams as one sequence, end to end — the owner, 2026-10-22: *A default
correlation set is its receive location name. … Default one stream, message,
journey at a time.*

**In-sequence selection.** The holder takes the next item for that key, not the
next available item: each key is a queue of its own in the Ledger, and work
goes on only while it holds the first place there (*Sequences*, below).

**A failure policy, which nobody thinks about until it happens.** When an
ordered item fails, either the sequence blocks behind it — order preserved,
head-of-line blocking, one bad Message stops a Party's traffic until an
operator intervenes — or it is set aside and the sequence continues, which
breaks the ordering that was the point. Both are defensible; **neither is a
default that can be chosen silently**, because the first surprises an operator
with a stall and the second surprises them with reordering. The owner chose,
2026-10-22: block by default, skip as an option — a Message that failed, waiting
for an operator, keeps its Stream at the head until Resume or Dismiss, and a set's
`on_failure = "skip"` lets the rest pass. It is a key of the set, placed once
(section 20, *Where the runtime's settings are configured*).

### Sequences

The owner, 2026-10-22: *If I want to open up for parallelism I can use context
values like Receive Port, Work Process, Send Port, Message and Journey context
values. I can widen and strangle parallelism at any configurable point*, and
*Equal values in a correlation set (aka hashtable) go in the same queue,
different values go parallel depending on the value in the correlation set.*

```text
[[correlations]]                 declared once, cluster-wide
  name, keys, on_failure            keys: receive-location, receive-port,
                                    work-process, send-port, context:<name>
correlation = "<set>"           at a Receive Location, Receive Port,
                                    Work Process or Send Port
```

- **One queue per point and key.** A sequence is a queue in the Ledger named by
  the point and the key's values in full,
  `<cluster>/sequence/<point>/<name>/<set>/<values>`; equal tuples share it,
  different tuples run in parallel. Its identifier is named from that text and
  the text is kept beside every place, so a collision is told apart.
- **A place is taken in the write that brings work to the point** — the
  Publication, a hand-on that publishes — and work there goes on only while it
  holds the first place. What does not waits in the Ledger, its claim given
  back, holding no thread, and is taken up again once what it waits on moves —
  only the first behind it, never at every read of its queue; a step that
  ends a sequenced Message's travel reads its queues again at once.
- **The send side keeps up** (decided 2026-11-15, the coordinator's words for
  the owner's agreement of that day; ADR-0018, amendment 2026-11-15). The next
  Message of a sequence behind a send under way on its node — second in each
  sequence it waits in, the one heading it that send's — waits beside that
  send instead, under its claim, holding no thread, one beside each send; it
  is passed again on the same thread the moment that send's hand-on is
  answered. Every send reads from the Ledger that it heads its sequences,
  and its first byte waits until its predecessor's hand-on is durable,
  wherever the predecessor was sent — the owner, 2026-11-15: *Wait for the
  disk*, so the order survives any crash and a backlog drains at the disk's
  speed: a place let go of is readable before its sync, and the read of a
  sequence's head says when the write that moved it is durable where it is
  not yet, nothing more where none under way moved it.
  Until 2026-11-15 the next gave its claim back, and was claimed and read
  again from its queue after the hand-on, its claim's sync before its first
  byte.
- **A Receive Location's and a Receive Port's sequence is end to end.** The
  Stream's origin — the Message it was received as — holds the place until the
  last travel born from it ends, its sends and what a Work Process published
  from it among them. Each Journey's record says its origin and whether it is
  still open, and Xmip Storage counts the open ones in the writes that open
  and end them; the last to close lets the places go in that same write.
- **A Work Process's and a Send Port's sequence holds the Message** while it is
  at that point: until it is handed to its Instance, or sent. One that failed
  keeps its place until Resume or Dismiss where its set blocks, and lets it go
  at once where its set's `on_failure` is `skip`, however it failed — a send
  that gave up, a flow's error no scope caught, a turn refused or one that
  panicked — by one rule for every step (`sequence::let_go`; ADR-0066, third
  amendment 2026-11-12).
  When an operator resumes a failed send, the same Ledger write makes its
  Journey active and places it last in each Send Port or Send Location
  sequence it left. It keeps any blocking places. The sender checks its
  new position in the Ledger even if it remembers heading the sequence.
  If the original keys cannot be reproduced, Resume leaves the Journey
  failed and reports the reason.
- **The default costs no write.** A Receive Location that names no set holds
  its own sequence, keyed by its name, its place taken in the Publication's
  own write. Whether a Stream heads its sequence is one Ledger read, once per
  Stream on each node that takes a step of it: a place that heads its sequence
  heads it until it is let go, so a node keeps that proof in a bounded cache
  (`sequence::heads`), retaining its disk barrier until synced and discarding a
  failed barrier. An observed Behind position may be reused once to register a
  wait, never to authorize progress: an old position wakes immediately. Independent
  heads awaiting hand-over are read in one `read_heads` request with every disk
  barrier retained. A direct head check also remembers the immediately following
  Journey as a one-use successor hint, avoiding a second two-entry read; the hint
  never authorizes sending. Work workers queue completion metadata for the
  dispatcher to apply before its next read, instead of acquiring its head-cache
  lock while it is blocked on Storage. No Location keeps the promise end to end
  alone, as its Stream's send may run on another node, so none passes the
  Ledger's sequence by.

**Sequence enforcement is state-based and durable.** The sequence position,
by key, lives in the Ledger, not in the memory of whatever is currently
running it. A node that dies mid-sequence loses nothing: the position is
behind Xmip Storage, its claim lapses, and another node claims it and
continues from it. Enforcing order through in-memory
state would mean a restart either replays or skips, and neither is acceptable
for something whose entire purpose is that the order held.

Recovered 2026-08-26 from the `_origins` design export, where the execution
styles — Sequential, Parallel, Concurrent, deleted 2026-10-22 for correlation
sets — and the durability rule were recorded and had been carried into none of
the consolidated documents.

This is not new. It was recorded in the earliest architecture, carried in
`Xmip-Exclusiveness-Architecture.md`, retired with the lease ADR-0024
replaced — which is why it speaks of tasks being *durably queued* — and was
dropped from every consolidated document. Restored 2026-08-26 after the owner noticed its absence.

### Threads, pools and chunks

Decided by the owner, 2026-10-01, validated part by part with the assistant.

**Threads, not fibers.** The owner asked *What about using Fibers instead of
Threads?*, and threads were agreed; fibers are revisited only if measurement
shows thread switching dominating.

**A dynamic, bounded pool per step** (the owner: *Go with the dynamic,
bounded pool*). Each step of the message path — receive per Receive Location,
with routing inside it (*How routing runs*, section 9), the Work Process
step, send — runs on a pool of its own. A
CPU-bound step's pool is capped at the machine's core count. An I/O-bound
step's pool grows while work waits, up to a configured maximum — the
bulkhead, ADR-0018 clause 11 — and never below one thread; it shrinks after
a configured idle time. Threads are started ahead of need, never per
Message.

**Steps hand on through the Ledger.** A step's result is serialized into
the Ledger through Xmip Storage, and the next step's thread deserializes it
from there. The owner's
description: *every sub action starts a new thread, in between the stream
shall be serialized and then on every sub a new thread deserializes the
message from RocksDB* — realized as pools, which the owner accepted. **A
waiting Work Process and a retry waiting for its backoff hold no thread**:
their state and due time are in the Ledger, and a pool's thread picks them up
when they are due.

**A Stream is written in chunks, never whole in memory** (the owner: *A
stream can't be written completely to memory and then into the RocksDB
Ledger. It has to be done in calculated chunks depending on how much memory
is available*), and every gate — preparation, promotion, deserialization,
validation, transformation, serialization, demotion — reads chunk by chunk.
**The chunk is a fixed whole number of TCP segments** (the owner,
2026-10-03: *The chunk size would be sized according to IP/TCP chunks with a
multiple since IP/TCP is the major transport protocol. If useful one can do
it per transport*; *Do it fixed*): 44 segments of 1460 bytes — Ethernet's
1500-byte MTU less the IP and TCP headers — 64,240 bytes, just under TCP's
classic 64 KiB window, so a Stream in flight holds about 128 KiB, the chunk
it writes and the one it reads ahead (`xmip-core-runtime`'s `ledger::CHUNK`,
over `xmip-core-transport`'s `TCP_SEGMENT`). A transport may declare a unit
of its own where that is useful; none does yet. **A Stream ends where it has
no further chunk.** **A Stream is a record of its own** (the owner,
2026-10-09: *a Message refers to a stream, a stream is stored in chunks*;
*A new message might refer to the same stream*): written once, with its
last chunk, and never changed, it is the one home of its length and its
chunks, and every Message that refers to it — the one received, one assigned
from it — refers to it by its identifier; a Message given a new Stream,
assigned or transformed, refers to that one. A reader holds what it read to
the length the Stream's record keeps, so a chunk lost after Publication,
damaged or deleted, is refused in words, never read as a shorter Stream. An
empty Stream is one empty chunk.

**Built for receive, 2026-10-02.** Each Receive Location carries what
arrives on a pool of its own (`xmip-core-runtime`'s `pool`): one thread
carries one arrival through the whole receive cycle and tells its far end
the verdict, and the arrivals of one receive are told in the order they came,
all of them before the transport is asked again, as the transport's contract
has it. So a transport that hands over one arrival a receive — TCP takes one
connection — carries one at a time, and concurrent senders share no sync
until a transport hands over several at once. The Stream is read from the
transport's reader into the Ledger in chunks. **One that is a single chunk is
never read back** (the owner, 2026-12-30: *A stream comes to Xmip, it becomes a
Xmip Stream. Reuse the incoming stream if possible*; built 2027-01-01): the
Xmip Stream keeps the bytes that came in, the same ones that were written and
not a copy, and every gate and every send of the node reads those
(`ledger::Written::base`, `xcore::SharedBytes`). They are let go with it. One that is longer, or above its Location's ceiling, is held as kept
there and read back a chunk at a time, and a node that has started again reads
the Ledger. **A Receive Location's pool is calculated from the
machine** as the node starts (the owner, 2026-10-03: *make a calculation
according to CPU cores/threads*): at most twice the hardware threads the
platform allots the process (`pool::Limits::receive`), since a receive
thread waits on the Ledger's sync as well as working. A thread idle for a
minute ends — the assistant's drafting, for the owner to overrule. A
polled Location rests between receives that found nothing (section 5,
*How a receive runs*): a second, and five seconds after a failure that may
mend — the assistant's drafting, 2026-10-12, for the owner to overrule. No
configuration caps a pool yet.

**Built for send, 2026-10-03.** The node's Send pool is calculated the
same way (`[tuning] send_threads_per_hardware_thread`, two by default, and
`send_idle`), and the send step dispatches on it (section 10, *How a send
runs*): a Journey's hand-on — Completed, Failed with why, or Recovering
with its due time — is one atomic write through Xmip Storage, and a retry
waiting for its backoff holds no thread, no claim and no place in the pool,
its due time kept at its place in its queue (section 10, corrected
2026-10-16).

**Built for the Work Process step, 2026-11-12** (ADR-0066, third amendment
2026-11-12). The node's Work pool is calculated the same way, by a key of
its own (`[tuning] work_threads_per_hardware_thread`, two by default, idle
as a send thread), and its most is the bulkhead of the turns the step holds:
a turn is admitted only under a place, queued and running together never
more than the pool's threads, and each Work Process with work holds no more
than its share, the places divided among those with work. Each queue is
read a page a round from where its reads have gone, the Work Processes in
rotation, so what has no place stays in the Ledger, never in memory, and a
backlog in one holds back no turn of another (section 22; what waits behind
a sequence's head is kept by the head, identifiers only, ADR-0066,
amendment 2026-11-22). However a turn
ends, its place is given back; one that panics is written Failed with what
the panic said.

**A node's budget beside its pools, built 2026-10-19** (`open-problems.md`
problem 38). A pool bounds threads, not what they hold, and each Receive
Location's pool is its own — its isolation — so a node of many Locations
had no ceiling of its own, and the Send pool admitted a count of Messages
whatever their size. Beside every pool the node keeps budgets
(`xmip-core-runtime`'s `budget`): the arrivals it carries at once across
all its Receive Locations (`[tuning]
node_receive_threads_per_hardware_thread`, four per hardware thread by
default, twice one Location's pool — the assistant's drafting, for the
owner to overrule); the bytes of Streams those carries hold
(`receive_chunks_per_thread`, eight chunks for each arrival carried at once,
what one carry is counted as holding — the chunk it writes, the one it reads
ahead and what Xmip Storage encodes and seals of it, measured at seven
chunks at most for a 64 MiB Stream, more than the two this section's
chunks paragraph designs for — so by default the carries bound the bytes,
and a node set lower holds fewer);
and the bytes of Messages its sends hold (`send_chunks_per_thread`, sixteen
chunks for each thread of the Send pool — the assistant's drafting, for the
owner to overrule; section 10, corrected 2026-10-19). A receive asks its
transport for no more arrivals than its Location's pool has threads free
and the node has places, waiting for a place where the node has none, and
what it does not take stays at its far end (section 5). A carry holds its
place until it is told, and its bytes while it carries, let go of before
its turn to tell, so an arrival waiting to tell never holds back one
carrying. A holder with no room waits for one: nothing is dropped or taken
from a far end. Every budget is a default only, set per cluster and node as
every `[tuning]` value is. **A place is an arrival's, never a wait's**
(corrected 2026-12-30): a receive that waits for its far end asks how many
places are free and holds none, and its arrivals hold theirs once they have
come; one that looks and returns holds its places while it looks, and lets go
of them before it rests. Until then every receive held its places while it
waited: on a machine of two processors, whose node has eight, a few quiet
Receive Locations held them all, and a stream at another waited behind them.

**Nothing above the ceiling is held whole** (built 2026-12-02, open
problems 38 and 50; the owner, 2026-12-02: *Yes, go ahead*, after *I
thought we solved larger messages than available memory. Streams, read in
chunks and storage*). A Message streams through a node in chunks whatever
its size; only a step that must hold it whole — a bound JSON Schema, XML
Schema or Schematron, a path language over the whole document, a
transport that gathers its body — needs it in memory at once. Such a step
takes a Message only up to the node's **ceiling**, `[tuning]
whole_chunks`, in chunks as the budgets are counted, by default the
smaller of the node's two byte budgets, so one Message held whole fits
either (`xmip-core-runtime`'s `budget::Ceiling`). At a Receive Location,
its own ceiling, the node's as it starts (`ReceiveGate::ceiling`), is the
most its Stream is read whole to (`stream::XmipStream::whole_within`): the
first step asking for it whole above that is refused, and the arrival
with it, in words, before its sender is told — the sender keeps its
responsibility, its far end told the content is refused — and audited as
a refusal (section 5). At a Send Location whose transport gathers, the send fails in
words, for good, and the Journey waits Failed for an operator's Resume or
Dismiss (section 10). A budget answers to a ceiling too: a charge above it
is refused, never held, and one up to it that is above the whole budget
waits until it is alone and holds all it charges. Until 2026-12-02 a
charge above a whole budget went alone held as the whole budget, so a
Message larger than the budget was held whole and counted as less, and
every step read a Message whole whatever its size.

**A Message over the ceiling is large, and only a Location or Port that
says so takes one** (built 2026-12-03, open problem 256; the owner,
2026-12-02: *What if we would have a switch, like Allow Large Message.
Such a switch would allow large messages*; ADR-0018, amendment
2026-12-03). The switch is `allow_large_message`, off by default, on a
Receive Location, a Receive Port and a Send Port; a Send Location takes
its Port's. **Off**, a Receive Location reads no more of a Message than
the ceiling and a byte, leaves the rest unread and refuses it in words
before its sender is told, whatever its steps; until 2026-12-03 a
Location with no step holding a Message whole took one of any size.
**On**, where the Location and its Receive Port both say so, the
ceiling is lifted: the Stream is kept a chunk at a time whatever its
length, a step that must hold it whole still holds it only to the
ceiling, and routing reads of it only what it carries beside its content
(section 9). A Location or Port that says so is refused at start where a
step it configures holds a Message whole: its Receive Location's
transport taking a Message whole, its Correlation keying on a
path into the content, its Send Location's transport gathering. **A lane
of its own**: every Message of such a Location or Port, small ones too,
is carried and sent within a byte budget and a share of the pools of its
own, `[tuning] large_threads` carries and Send places of
`large_chunks_per_thread` chunks each, so a large Message never waits
ahead of a small one; the lane is the Location's or Port's, decided as
the node starts, never a Message's by its size. **No latency switch**:
latency stays the three stage roles' declared together, so a node doing all
three on one computer takes large Messages in their own lane.

**Three stage roles together keep the hops in one process.** A node
declaring receiving, work-processing and sending runs the three in one Host
Service for low latency (ADR-0018 clause 10a; ADR-0056, amendments
2026-10-01 and 2026-12-08); the steps still hand on through the Ledger.

**Platforms.** The code and its tests are as operating-system agnostic as
they can be (the owner: *it has to be as OS agnostic as it can*). Test runs
on Windows alone are temporary (the owner: *We are temporarily only running
Windows tests, for time reasons. When we are over this hurdle we will run at
least Windows & Linux. I do not have an OS X machine*).

### What proves it

The tests the design is held to, decided with it on 2026-10-01. A test's
Storage node keeps its administration and audit databases in SQLite in
memory and its runtime database in RocksDB, on disk in the test's directory,
so the kill test still proves the runtime database durable (the owner: *for
testing purposes the Xmip Nodes of Storage type can use SQLite in memory for
administration and RocksDB for runtime*).

- a kill at each step: nothing lost, and a repeat only where at-least-once
  allows one (section 15);
- node failover by a lapsed claim: another node resumes from the last
  finished step;
- Storage round robin: a Storage node stopped, and every other node carries
  on through the next one (`deployment-model.md` section 9);
- a Stream far larger than the memory allowed passes, with memory bounded;
- pools grow to their maximum and shrink when idle, and a CPU-bound pool
  never exceeds the core count;
- the sync's latency measured idle and under load, and reported; the sync is
  load, as the network is (the owner, 2026-10-03: *Go for A*), so a Message
  carried one at a time may cost its sync and its connections, measured beside
  it, and a millisecond more, never beyond;
- the Dead Message Queue and its replay (section 9).

**Automatic recovery is an acceptance criterion.** Once Storage can safely
serve the Ledger and an eligible node starts, its dispatchers must discover
pending work without an operator, a new arrival or a manual processing step.
A live claim protects its owner until expiry. A waiting Work Process keeps
its instance, correlations and deadline. It continues when its input or
deadline is due. An interrupted turn resumes from committed state.

Verify each pending Journey by its original ID and destination. Leave
completed destinations alone. A failed routed Journey remains failed for
Resume and counts as outstanding until delivered. Only unmatched Messages
go to DMQ. Where the external acknowledgement is uncertain, retries carry
the same Journey ID for deduplication (section 15).

The runtime Ledger tests in `work_recovery.rs` start the replacement
dispatcher both before and after the old claim expires. The early restart
uses the real lease. In `blackout.rs`, the remaining Batch input and a
direct Send are already persisted when both Storage processes stop. The
restarted dispatchers must complete both without receiving another Stream.
These tests assume recoverable disks and a safe Storage election (ADR-0056).

Written so far, for Xmip Storage alone (the estate root's `cargo test --test
storage`, and `xmip-core-persist`'s own): a Storage node process killed hard
loses no write it acknowledged, and a hand-on killed at any moment is all
there or not at all; two claimants, one wins, a lapsed claim is taken over
and a release frees it; a Storage node stopped or killed, and a node carries
on through the next; the audit keeper moves each record once; and a
write's latency, measured idle, in process and over TLS. And for the
assembled service, built 2026-10-22 (the root's `failover` and `wire`
tests): a receiving and a sending node, keeping no Storage, carry every
file dropped once while the primary Storage node is stopped mid-run, its
standby not promoted, and started again (since 2026-11-08); and a call over the wire to the primary, its standby
copying, costs less than a millisecond beyond the same call in process — a
read about 80 µs against 6 µs, a write and its sync about 1.2 ms against
1.1 ms. And for the receive
path through the Ledger (`xmip-core-runtime`'s `tests/ledger/`): a receive
killed after its Stream's chunks were written and before its Publication
leaves the chunks and no Message, and every Message whose receive cycle
completed before a kill is in the Ledger after it, with its Journeys, and
reads back as it was received. And for the send step, built 2026-10-03
(`tests/ledger/send.rs` and `send_killed.rs`): a node killed after its
Publications and before it sent leaves every Message it acknowledged to
another node, which takes each up once its claim lapses and sends it; a node
killed mid-send has every Message it acknowledged sent once it is restarted,
the one cut short again — at least once, never lost; a send that fails is
written Failed with why while its sender was acknowledged all the same; a
retry's backoff holds no thread, and a stop gives its claim back; and a
Send Port naming a Correlation keeps its order, blocking behind a
failure or setting it aside as the set's `on_failure` says. And, built 2026-10-04 (`tests/ledger/
send_group.rs`, `message_act.rs` and `send.rs`): a Send Port Group's
Subscription takes the Message to each Port, in each Port's queue and sent
or failed alone, a Journey of its own its metadata; every send carries that
Journey's identifier as its key, the same on every try; a retry's count is
kept in the Ledger and survives a restart; an Operator's Resume sends a
failed Message again — in its order
where its sequence blocks behind it — and Dismiss ends it Dismissed and
lets its sequence go, each audited. And, built 2026-10-22
(`tests/ledger/work_process.rs`): a client's Messages make one Instance and
its Batch holds them in the order received; two clients carried at once,
the Work Process step dispatching meanwhile, never see one of their Messages
overtake another; a node killed mid-process is started again and finishes
its Instance from the Ledger. And, built 2026-10-19 (`tests/ledger/
send_streamed.rs` and `roomed.rs`, what the process allocated counted): a
64 MiB Message sent to four Send Ports held 1.1 MB at most, read a chunk
at a time and never whole; four departures at a far end's pace read an
8 MiB Stream's 132 chunks 132 times, each chunk once; sends that gather a
Message as large as the byte budget went one after another; two Receive
Locations of 32 threads on a node of 16 places never had more than 16
arrivals taken and untold; and 32 Streams of 4 MiB, 128 MiB whole, held
2.3 MB at most under a receive byte budget of 4.1 MB. And, built
2026-12-02 (`tests/ledger/held_whole.rs`): a Message at its Receive
Location's ceiling routed through a path into its content, and one a byte
over refused in words before its sender is told, its far end told it is
refused and the refusal audited; a Message far over the ceiling taken where
no step holds it whole, and a 64 MiB one refused unread where one does,
holding a few chunks; and a send that gathers taking a Message at the
ceiling and failing one a byte over in words. And, built 2027-01-01
(`tests/ledger/bytes_kept.rs`): a Xmip Stream of one chunk received, read by a gate
and sent without one read of its content from Xmip Storage, and a node holding
for each arrival it has carried no more than that chunk beside what it says.

## 4. Actors and Communication Domains

Xmip is not fundamentally an integration engine. Its responsibility is to move
authenticated, authorized, immutable information between communicating actors,
and the same communication pattern recurs at every scale.

An **Actor** is any entity that can communicate. A **Domain** is an Actor that
contains other Actors. The recursion is the point:

```text
Fleet owner
  └── Ship owner
        └── Ship
              ├── Captain
              │     └── Crew
              └── Ship control
                    ├── Navigation system
                    ├── Engine system
                    └── NMEA 2000 network
                          └── Devices
                                └── Sensors
```

Every Domain follows the same rules. A parent informs, delegates and commands
its children; children report, acknowledge and escalate to their parent; peers
communicate when authorized; external communication is policy controlled.

**The runtime does not distinguish between these entity types.** It understands
Actors, Domains, Identities, Policies and Messages, and nothing else. That is
what lets one architecture serve a fleet operator and a sensor on a bus.

### Xmip artifacts are Actors

Actor semantics do not replace or rename anything. Receive Ports, Receive
Locations, Work Processes, Send Ports, Send Locations, Handlers, Nodes and
Clusters remain explicit, named, versioned, configurable and deployable
artifacts. They *gain* actor semantics when they communicate, publish,
subscribe, own work, report status or transfer responsibility.

| Artifact | As an Actor |
| --- | --- |
| Receive Location | receives external input and reports to its parent Receive Port |
| Receive Port | owns the Message after receive, until another Actor takes ownership or a derived Message is created |
| Work Process | may take ownership, orchestrate, assign, transform, publish, subscribe or route |
| Send Port | owns send-side preparation and delivery decisions |
| Send Location | performs delivery and reports the result to its Send Port |
| Handler | an Actor when it participates in execution, capability reporting or delivery |
| Node | an Actor inside a Cluster |
| Cluster | an Actor inside a larger Xmip or organizational domain |

A Receive Location is a crew member reporting to a Captain. The Receive Port is
the Captain of the Message after receive.

> Actor semantics explain how artifacts communicate and transfer
> responsibility. They must never erase artifact semantics.

### Message ownership

**A Message has one owning Actor at every stage of its lifecycle**, and
ownership transfers. Assignment and Transformation do not mutate: they create a
new message form with a new message id, which may have a new owning Actor. The
previous form stays immutable and auditable.

Ownership is what makes "who is responsible for this right now" answerable at
any instant, which is the operational question underneath *Show me the
Journey*.

### Capabilities are not roles

Two dimensions that read alike and are not:

| | Describes | Examples |
| --- | --- | --- |
| **Security role** | what a user or security principal may do in Xmip | Observer, Operator, Developer |
| **Actor capability** | what an Actor can do in communication and runtime execution | Publish, Subscribe, OwnMessage, Report, Command, Execute, Route, Transform, Send, Receive |

A Receive Port has the capability `OwnMessage`. A person has the role
`Operator`. **Do not call an actor capability a role**, and do not mix user
authorization with runtime communication modeling — ADR-0009 exists because
the two collapse into each other the moment anyone stops paying attention.

This is also why a Party is not a role: a Party is recognized, a role is
granted, and a capability is what an Actor can do. Three dimensions.

### The test for Xmip Core

> If a feature does not improve communication between Actors or Domains, it
> probably does not belong in Xmip Core.

## 5. The receive chain

File Receive reserves a Message ID in the temporary claim (ADR-0024).
After restart the Ledger's publication decision for that ID distinguishes
an accepted input awaiting deletion from an input awaiting retry. For a
streamed Debatch the parent seal decides, even if some children still
await release. A failed lookup leaves the claim for another listing. The
same question is asked before a claim whose cycle failed is given back,
since a Publication whose reply was lost may be in the Ledger. The answer
holds when a step published the claimed Message under an ID of its own.

```text
External Stream
    -> Receive Location      physical ingress: transport, security, acceptance
    -> Receive Port          logical ingress: creates the Message
    -> Publication           the Message is made available
    -> Routing               evaluated against Subscriptions
    -> the Message travels   one way per matched Subscription, its Journey its metadata
```

> Receive Locations receive Streams. Receive Ports create Messages. Publication
> offers them. Routing decides where they continue. Journeys record their
> travel.

**The receive order** (the owner, 2026-10-22: *Every received stream must
check in, from what Receive Location, Receive Port. It has to propose its
identity, be authenticated, authorized, promoted, Correlation populated,
then we can queue the message in the fashion it needs to be queued*, and
*Identify, Authenticate and Authorize. Those are different uses*). Every
Stream goes through eight steps, in this order:

1. **Check in**: the Receive Location and Receive Port it came through,
   recorded with it (`journey::Received`).
2. **Identify**: the identity it proposes, read of the arriving stream, from
   its connection and then from its content (ADR-0019).
3. **Authenticate**: that identity proved.
4. **Authorize**: what it may do, decided by policy.
5. **Prepare, Message creation, Contract and validation.**
6. **Promotion**.
7. **The Correlation's key populated**, from the Message's context: its
   Receive Location's own sequence, or the set the Location and its Port name
   (section 3, *Sequences*).
8. **Queued** in the Ledger, as its set says: its place taken in each
   sequence in the Publication's own write.

Nothing joins a sequence before step 7: a Stream refused at any step before
it holds no place and keeps nothing waiting behind it.

**Failures before Publication are audited receive failures, not Dead Journeys.**
There is no Journey yet to be Dead. This is the single most important boundary
in the model and the one earlier drafts got wrong.

The gate sequence inside acceptance is specified in ADR-0013 and is not
optional or reorderable:

```text
Incoming Stream
    -> transport identification
    -> transport authentication
    -> transport authorization
    -> the Xmip Stream, with the stream's context properties
    -> optional identification by its content
    -> optional authentication
    -> optional authorization
    -> the sender and the Party, on the Xmip Stream
    -> Message creation
    -> default promotion
    -> configuration may inspect Stream and Message Context
    -> Contract implication
    -> optional deserialization
    -> Validation
    -> Publication
```

Transport security is mandatory and precedes Message creation, so **Xmip never
parses content from an unauthorized sender**. What the content says of its
sender, a signature or an envelope's sender, is asked of the arriving stream
as well, where a mechanism for it is linked, and before Message creation too.
**A Xmip Message is already in Xmip and passes no gate of its own** (the owner,
2026-12-29). Identity,
Parties and the two layers are ADR-0019's; what Xmip *retains* at each refusal
is ADR-0013's.

### How a receive runs

Decided by the owner, 2026-10-01, validated part by part with the assistant.

Each Receive Location has a bounded pool of I/O threads (section 3), and one
thread carries a Stream through the whole receive call:

```text
transport identification, authentication, authorization
                         refused: nothing is kept
-> the Stream into the Ledger, in chunks, through Xmip Storage
-> Preparation Steps     the Location's, then the Port's;
                         a prepared Stream is a new Stream
-> optional identification, authentication, authorization by the content
                         refused: the Xmip Stream is kept
-> Message creation and default promotion
                         configuration may inspect Stream and Context
-> the Location's        Contract implication, optional deserialization,
                         Validation, promotion, Transformation
-> the Port's            the same, in the Port's one format
                         processing depth decides how far (section 7)
-> Publication           the Message record in the Ledger, audited
-> acknowledgement
```

Each step at each level is optional and configured on its artifact
(section 20, *Prepare, Contract, Promote, Transform and Demote at both
levels*). A node opens the Contract validators selected by its started Receive
Locations and their Ports at startup, of those its site named, and refuses to
start where one names another.
After both identity gates, the Location validates first. The Port validates
the result of the Location's steps. Failure at either level stops publication and names the
failing artifact in the refusal. No Journey has started at that point.

**A step that must hold the Message whole holds it only up to the
Location's ceiling** (built 2026-12-02; section 3, *Nothing above the
ceiling is held whole*). Routing reading a property through a path into
the content is such a step today, and so is identification by the content, reading
an envelope where a program links it; so will be a Contract with a schema
bound and a Transformation, once they run at a Location. The Stream kept in the Ledger is read whole to
the Location's ceiling and no further: the first such step asking for more
refuses the Stream in words, never having read it whole, and the receive
cycle ends refused — the sender is not acknowledged and answers for its
Stream still, its far end told the content is refused — audited as a
refusal with the Location and why. One where no step holds the Message
whole takes it at any size, a chunk at a time.

**The sender is acknowledged after the whole receive cycle** (the owner: *On
arrival each Stream is written to the node's Ledger and then when the Receive
cycle is complete, Promote, Validate and what not then the sender is
acknowledged*). Every transport is request-response in Xmip: the sender is
answered with a result code once the Message is validated and accepted, or
with a response Message where a Work Process answers the request, the call
held until it does (section 11).

**A polled Location rests; a waiting one is asked again at once**
(built 2026-10-12). Every transport declares whether its receive waits for
what arrives — a listener's accept, a socket's read, a broker drained
until quiet, a long poll — or looks and returns at once — a directory, an
object store or a maildrop listed, a query run, a register read
(`xmip-core-transport`'s `Waiting`, no default, its reason in words). A
waiting one is asked again the moment its receive returns, so an arrival
is taken as it lands, and so is one whose own wait ran out with nothing
(`transport::turned`). A polled one that found nothing rests `[tuning]
receive_poll` (a second by default) before it is asked again; and either,
where it failed in a way asking again may mend — a broker that refuses
connections — rests `[tuning] receive_backoff` (five seconds), each measured from when that
receive began, set per cluster and per node as every `[tuning]` value is
(ADR-0031, amendment 2026-10-03). How long a rest is, and the four
defaults, `xmip-core-schedule` decides (`schedule::pace`; ADR-0058,
amendment 2026-11-13); the runtime waits it, on the node's stop,
which ends it at once. Until 2026-10-12 every Location was asked again at
once, and an idle
polled one listed its directory or ran its query without pause.

**A polled Location whose far end tells of a change waits for that word**
(built 2026-10-20, ADR-0024, amendment 2026-10-20). A technology says where
its far end tells (`Transport::notice`): the file transport, its drop
directory. The runtime watches it with the operating system's change
notification (`runtime::directory_watch`), and a Location that found
nothing rests until the word comes or its recovery sweep is over,
`[tuning] receive_sweep` (a second by default), for what lay there before
the watch began or a word missed. A drop directory not there yet is polled
until it is, then watched. So a file is listed the moment it lands: a
file dropped waited about 1.7 seconds for its claim on the getting-started
node until then, and waits about two milliseconds now, the listing and the
claim's turn and rename on the file system — on Windows the turn is the
dropped file held open, one open where a turn file took four changes to the
directory (ADR-0024, amendment 2026-10-21). A database's `LISTEN` is not
built.

**The far end sees a send only once its Message is durable, and the send
is prepared meanwhile** (built 2026-10-20, ADR-0018, amendment 2026-10-20).
The embedded Storage node's writer answers a Publication once it is decided
and written, before its sync, and syncs it then (`persist::storage::Durable`);
the receive cycle hands the Messages it claimed to the send step at once and
ends — the sender acknowledged — only once the Publication is durable. A
technology whose send keeps what its far end sees back (`Transport::holds_back`)
is handed the Message at once: the file transport writes and syncs its file
beside the target while the Ledger syncs, and renames it into place only once
`Outgoing::kept` says the Message is durable. Every other technology is handed
it once durable, as before. Nothing reaches a far end that the Ledger could
lose.

**A receive takes no more than there is room for** (built 2026-10-19,
`open-problems.md` problem 38). A Location asks its transport for at most
as many arrivals as its pool has threads free and the node's carry budget
has places (section 3, *A node's budget beside its pools*;
`Transport::receive_up_to`), and what the transport does not take stays at
its far end for a later receive: the file family claims no more of a
directory listing than that, the rest left as dropped and taken by the
next listing; an object store's listing, a SQL query's rows and a kept
subscription drained hand over no more. Until 2026-10-19 a receive took
every arrival its transport handed over — the file transport claimed a
whole listing at once — and queued what the pool had no thread for, so
what waited in memory grew with the batch. An object store's get and delete
hold to the object as it was listed, its listed stamp the store's
precondition (`If-Match`, `ifGenerationMatch`), so one written again or
deleted after its listing is never read under the old stamp nor deleted
unread: its read fails the cycle, or its accepted delete is done, and the
next listing takes what lies there now (ADR-0024, amendment 2026-11-19).

**A stop drains what the far end already let go of** (built 2026-10-15,
ADR-0018, amendment 2026-10-15). A far end that keeps what it hands over
until it is told — a file in its directory, a leased message, a caller
waiting for its answer — loses nothing when its Location stops taking: it
sends it again. One whose protocol cannot defer
(`transport::Acknowledgement::at_most_once`) has let go already: raw TCP's
sender is done once its kernel took the bytes, so a connection the
operating system completed and queued in the listener's backlog before the
stop is a Stream its sender was told went through, and so is a datagram in
a socket's buffer. A Location whose receive waits and whose far end let go
of what it handed over therefore goes on receiving after the stop until a
receive finds nothing — which its own wait bounds, as it bounds every
receive — and never past `[tuning] receive_drain` (a second by default)
from the stop, so senders that never pause cannot hold it. Whether its
far end lets go is learned from what a receive hands over, so a waiting
Location that has handed over nothing yet drains too: its listener is
bound as the node starts, and callers queue before its first receive
(ADR-0018, amendment 2026-12-05). A polled Location, and one whose far
end is told, stops once its current receive returns. Until 2026-10-15
every Location did, and the listener was closed with its backlog in it.

**A caller's own failure ends its connection, not its Location** (ADR-0018,
amendment 2026-11-13). A transport that keeps its callers' connections
(`transport::serving`) lets go of one whose own connection failed — a head
past its bound, bytes that are not the protocol, a read past the
Location's timeout, a request its technology refused at the door — and
goes on serving the others; an answer to a caller that hung up before its
verdict is a telling that may mend. After every receive the Location asks
whom its transport turned away (`Transport::turned_away`) and audits each
as a refusal of that caller, by the address it called from. Only a
receive's own failure, its listener's, that saying again will not mend
stops the Location.

**A caller's turn is bounded whole** (ADR-0018, amendment 2026-11-14). The
Location takes its callers' turns one after another, and each turn is
given a deadline as it begins, `[tuning] receive_turn` from then — a
minute by default (`transport::serving::TURN`), set per cluster and per
node. Every read of the turn waits only what is left of it
(`transport::deadline::Within`), and a caller still in its turn at the
deadline — one that sent part of an exchange and stopped, or a byte
inside each read's wait — is turned away and audited as any failure of
its own is, so no caller holds the others longer than one turn. The
Location's own `timeout` still bounds each read. Until 2026-11-14 such a
caller held the turn as long as a read waits, for good where the Location
sets no `timeout` (problem 69).

Refusals before Publication are audited receive failures. From Message
creation on the Stream is kept; a Message failing Validation, or above the
ceiling of a step that holds it whole, is kept and answered where the
protocol can; no Journey exists (ADR-0013 clauses 1 to 3).

**Where it is configured.** A Receive Port (section 6), a Receive
Location's processing depth (section 7), and retention
and audit policy per Port and Location (section 16) are configured as
section 20, *Where the runtime's settings are configured*, says.

## 6. Receive Port and Receive Locations

A **Receive Port** is the logical common ingress for information of one
purpose — Invoices, Purchase Orders, Customers, Laboratory Results. It owns
common actions, Message creation and Publication.

A **Receive Location** defines how a Stream reaches its parent Receive Port. It
owns the transport binding and endpoint, the accepted identities and
mechanisms, the answer to its caller (section 11), and any
location-specific Content and Contract configuration.

```text
HTTP Receive Location ─┐
FILE Receive Location ─┼─> Invoices Receive Port ─> Publication ─> Routing
FTP  Receive Location ─┘
```

The Receive Port executes with the context of the originating Receive Location.

**The Location speaks the format of its Party; the Port speaks the one
format of its purpose.** Two Receive Locations of different formats meet in
one format at their Receive Port: each Location may prepare, hold to a
Contract, validate, promote and transform what it receives, and the Port
may do the same in its own format before Publication (section 20).

## 7. Processing depth

What the caller gets back is not configured: every transport is
request-response in Xmip, and the answer is a result code or a response
Message (section 11; the owner, 2026-10-29). What is configured is how far
Xmip interprets the content:

| | |
| --- | --- |
| **Transfer** | move a trusted, often very large Stream without inspecting its payload for Routing. |
| **Light** | route on trusted sender, Receive Location, declared type and other metadata. |
| **Context** | interpret through Content, Contract and Path for content-aware Routing. |

Transfer and Light require no Path evaluation for Routing. After identity
checks, Receive checks the syntax of a supplied media type once, before
any Debatch. A transport that unwraps an envelope can supply the payload's
own declaration. A malformed or ambiguous declaration causes an audited
refusal before publication.

A valid header is metadata at every depth. It cannot select a parser,
validator or transformation. Without a configured content step, even a
Stream labelled JSON containing a single opening brace travels unchanged.
A configured JSON Contract refuses that same Stream, even when the sender
leaves out the header or calls the data binary. A Subscription can read
the header to decide where the Message travels (ADR-0046).

Raw still passes through every assigned Contract, first at the Receive
Location and then at the Receive Port. An order Contract can require a
valid article number format and a positive quantity. A Work Process can
look up the article in the supplier's catalogue, check availability and
ask the customer whether a substitute is acceptable. For a service order,
it can check coverage at the requested address. A valid order can receive
a negative business reply even after Xmip has accepted responsibility for
the Message.

**The realization runs beside the Stream** (ADR-0047, amendment
2026-11-24). The Stream keeps moving as the bytes it arrived as, and a
parallel stream realizes it through its shape as far as the depth and the
work need. After admission, Transfer moves the bytes and Light uses only
metadata for Routing.
Context realizes the content as far as Promote, Work or Demote reaches, a
big Message to process. A step that realizes it whole does so only up to
the node's ceiling (section 3, *Nothing above the ceiling is held whole*).
A Location or Port that takes large Messages, those over the ceiling
(`allow_large_message`; section 3), fits Transfer and Light as they are,
and Context only with steps that stream: a large Message's content is
never realized whole, so what routing would read through a path into it
is left unread, and why (section 9).

## 8. Preparation Steps

A **Preparation Step** prepares a Stream before or after normal Content
processing. It is Xmip's term for the useful part of what BizTalk Pipelines
did, and it exists because external standards are not always followed.

```text
Decrypt / Encrypt          Decode / Encode
Decompress / Compress      Convert character encoding
Extract / create archives  Normalize line endings
Unwrap / wrap              Digitally sign or verify
Repair explicitly configured Party quirks
Custom Preparation Step
```

**Preparation Steps contain no Process decision logic and perform no
Assignment.** That restriction is what keeps them composable.

Preparation Steps are configured on a Location and on its Port, and work on
the Stream at both: on receive the Location's run first and the Port's
after, before Message creation; on send the Port's run first, after the
Location serializes and demotes, and the Location's last. The Port's are
the inner layer — what every Location's Stream shares — and the Location's
the outer, what its transport or Party adds.

The pairs above are one unit each, handed the stage it runs at (the owner,
2026-10-22: *It is just an enum away what it does in what situation*): the
standard prepare units of the module built in, `xmip` — Compression,
CharacterEncoding, TransferEncoding, TextNormalization, Encryption and
Signature — undo at receive what the far end did and do it at send, a piece
at a time, and a Work Process's step names its way (ADR-0066, amendment
2026-10-22). A Preparation Step works on bytes and makes no Message; turning
one Message's content into a new Message's is Transformation's.

**Read only what the current operation needs.** Pass-through delivery,
context-only routing and Assignment, Batch membership, timers and waits
do not by themselves require payload decoding. A Work Process opens the
content when the current step needs it. Examples include a Transform,
an Assignment that reads a payload value, a Contract check, a content
predicate, promotion, demotion or identification by the content. Framing
a Debatch can require scanning bytes without deserializing each record.
For a record-oriented step, consume one record at a time and release its
working data before taking the next. Keep only the cross-record state
the operation needs. Encoding a Ledger record writes identifiers and
metadata and does not convert the referenced payload.

**Text keeps its encoding, and is read in UTF-8 when a step needs it**
(ADR-0038, amendment 2026-12-29). What comes out of Receive Preparation says
its encoding: its Receive Location's `encoding`, else its byte order mark,
its XML declaration, or the `charset` its transport was told. The Stream is
stored as it came, and its Message carries the encoding as
`xmip.payload.encoding`. The first step that reads the text translates it,
once for every step after; what a step writes is UTF-8. A Message leaves in
its Send Location's `encoding`, else its Send Port's, else its Send Port
Group's, else in the one it carries, else in UTF-8, translated before Send Preparation and only where that is not what it is in:
a Message no step reads leaves byte for byte as it came. None of this is a
step a Location names, and binary is never translated.

## 9. Publication and Routing

Publication is part of Routing, not a separate platform concern.
`xmip-core-route` owns Publish, Path, Subscription evaluation and Dispatch.

A **Publication** is not an attempt. It is the act that makes a Message
available for Routing, and **every Publication is audited**.

**Routing** evaluates a Publication against Subscriptions. A Subscription may
target a Work Process, a Send Port or a Send Port Group.

A Subscription's **filter** is one line of Xmip's expression language
(ADR-0066, `xmip-core-expression`, which routing uses directly; amendment
2026-11-28) — `message.MessageType == "Order" &&
!(message.Amount > 1000)` — compiled once, when the Application holding it is read, and
decided from the compiled tree for every Publication. A property it names is
read by the one route technology that reads it (ADR-0046); a value that is
not there is *unknown*, with its reason, never a silent false, and only a
filter that holds matches.

```text
Publication              one event, one identity, immutable
  └── Journey            one per matched Subscription
```

A Journey records one way of a Message's travel, **not a tree**. A
Publication is finished when all its Journeys are terminal — not when they
all succeed. "3 matched,
2 delivered, 1 failed" is expressible without any record having to lie.

The ways are independent because the world is. If a Process succeeds and an
SFTP Send fails, the file cannot be un-sent. There is no transaction across a
Send Location, so there is none across a Publication.

**Zero matches produces zero Journeys**, and the Message goes to the Dead
Message Queue with its receive context, validation results, correlation and
trace references, audit references, failure reason, timestamps, artifact
identities and subscription evaluation metadata. That metadata is the point:
when nothing matched, the operator's question is "what were the promoted
properties, and which Subscription nearly matched?" — not "what was in the
body".

### How routing runs

Decided by the owner, 2026-10-01, validated part by part with the assistant.

Routing runs inside the receive cycle, on the thread carrying it, before the
sender is acknowledged (the owner, 2026-10-03: *Go with A*): the Message's
promoted properties are matched against the compiled Subscription filters,
one Journey per match, and the Publication — its Message and its Journeys —
is one atomic write, in the receive cycle's one statement on one Storage node
(section 3). No routing pool and no claim on a Publication: a node that dies
before that write has acknowledged nothing, and the sender sends again. The
write is kept by its Message: asked again after its answer was lost, it
writes nothing and answers the claims its node still holds of it, so a
Message another node has moved on since is never reset (section 10,
*Corrected 2026-10-06*). A
Message a paused Subscription matched is written and held until the Subscription is
resumed, and the held ones are picked up oldest first. The chain is recorded
and bounded (ADR-0026). A sequence's position, by its key, is in the
Ledger (section 3, *Sequences*), its places taken in the Publication's own
write. Nothing is deduplicated.

**A Message is promoted once on the receive path** (2026-11-14). The
properties promoted at Message creation are what routing matches, what the
keys of the sequences the Stream holds end to end read, what the
Publication takes its places at the destinations by, and what the Dead
Message Queue keeps; none of them reads the Message's content again. Until
then the sequences and the Publication each promoted it anew, and a
Subscription routing an EDIFACT order by its content parsed it two or three
times per Message. A place taken later, once its Stream heads its
sequences, is another step's and promotes the Message it reads then.

**A large Message is routed by capability** (built 2026-12-03, open
problem 256; ADR-0018, amendment 2026-12-03). One over its node's ceiling,
taken at a Location that takes large Messages (section 3), is promoted
without being read whole: a property whose route technology holds the
content whole to read it, a path into the content, is left unread, and a
filter naming it is unknown in those words and declines. It matches only
a destination that takes large Messages, a Send Port with
`allow_large_message` or a Send Port Group whose every Port has it, never
a Work Process; every other match declines saying the size, the ceiling
and the switch the destination lacks. Matched by nothing, it is a Dead
Message saying why, never a send that fails halfway. A Work Process's
publication and a Replay route through the same rule.

**The Dead Message Queue is Ledger state**, not a place beside it: a
Publication that matched nothing is kept in the Ledger with its receive
context, validation results, promoted properties and, for each Subscription,
its reason for declining. An operation view, **Dead Message Queue**, lists it
per cluster and node, opens one to show its properties and the declines, and
offers Replay as an Operator act once a Subscription is added or fixed
(ADR-0052, amendment 2026-10-01).

Built 2026-10-03. Each node has one queue in the Ledger, found by the
name-based identifier of `<node>/dead-message-queue`; the entry — the
Message's identity and Stream, its node, Receive Location and time, what its
gates concluded (the transport identity, the message identity where one was
carried, their alignment; Contract validation adds its results when it
lands), its promoted properties and every Subscription's decline in the
order asked — is written in the Publication's one write, so a Message nothing
matched is kept with why or not at all, and its sender acknowledged only
then (`persist::storage::XmipDeadMessage`). The queue is numbered as it is
written and read oldest first, a page at a time, as a paused Subscription's
is. **Replay** reads the entry, routes its promoted properties against the
node's Subscriptions of now and, where something matches, writes the
Message for each with its Journey — every one held at the end of its Subscription's queue,
since no receive cycle is left to depart from, and picked up from there as a
resume picks up — its audit record, and the entry taken out, as one write;
the entry is remembered as replayed, so a Replay asked again after a lost
answer, or a Publication asked again, writes nothing twice. A Message that
still matches nothing stays, and the refusal names every decline. Replay
reaches a node as Pause does, asked at a node's door and taken by its node
through Xmip Storage (`observe::Noun::DeadMessage`, `action::Act::Replay`;
ADR-0014, amendment 2026-11-13), audited; the node publishes the oldest
hundred of its queue in its snapshot (`[[dead_messages]]`).

**Routing matches against the cluster's Subscriptions, read from Xmip
Storage when needed and kept in memory, their filters compiled, until they
have not been used for an hour, or a Host Service has written changed
Subscriptions, which every node learns from the generation Xmip Storage
answers with each Ledger write** (section 3; ADR-0031, amendment
2026-10-02) — decided by the owner, 2026-10-02: *They are shared*
([decided, not built](estate-map.md#shared-subscriptions)). What runs today matches
against the Subscriptions of the Applications the node itself binds,
compiled as it starts
([built, in the assembled service](estate-map.md#subscription-routing)).

### Duplicates are a business decision

**A Stream may be published into Xmip twice, and Xmip accepts it twice.** Two
Streams, two Messages, two sets of Journeys, all correct. Xmip does not own the
consequences of a client sending the same thing more than once.

Two identical byte sequences are not the same event. A retry and a genuine
resubmission look the same on the wire, and only the domain knows whether the
second invoice is a duplicate or a correction. A platform that deduplicates has
guessed, and it will be wrong silently.

So a Work Process decides. A duplicate is not refused at a gate — it authenticates,
validates, becomes a Message and gets Journeys — and a Process that recognizes
it ends the Message's travel as `Dismissed`, not `Failed`. See ADR-0013 clause 4c.

Where a transport's own specification defines duplicate semantics, the transport
Module honors them. That is conformance, not judgment.

### Subscription Instances form a chain

A Subscription Instance is one evaluation that came out true, and it becomes
part of the Message's history. Because a Process may publish back into Xmip,
those instances **form a chain, much like a call stack**: this publication
happened because that Subscription matched, which happened because an earlier
Process published, which happened because an earlier Subscription matched.

The chain is what makes a Message's travel explainable after the fact. Without it, a
Message that arrived somewhere unexpected has no answer to "how did it get
here" beyond a list of things that happened near each other in time.

**The chain is bounded by a ceiling on its depth**, and it is worth saying
what that does and does not catch. A Process that publishes a Message which
matches a Subscription that starts the same Process is a loop, and it is the
classic way an integration platform takes itself down. Every Journey keeps
its Message's depth, a node configures a ceiling, and the constructor that makes a caused
Journey refuses the link that would pass it — naming the Subscription and the
Process rather than a number. ADR-0026.

**This is a depth limit and not cycle detection.** Near the ceiling a loop and
a long legitimate chain look identical. Cycle detection over artifact
identities is the better answer, and an execution budget per originating
Message is what an operator ultimately wants; both stay open problems.

### Promotion has no counterpart for Transformation

**There is no separate concept of transformed properties.** Promotion extracts
values into runtime context; Transformation changes content. When a
Transformation makes new values worth routing on, they are promoted, using the
same mechanism as any other promotion.

This is stated because the symmetry is tempting and wrong. A second property
namespace fed by Transformation would mean Subscription evaluation had two
places to look, and the first question about any promoted property would become
"which kind is it".

### Path

Format-native Path technologies are expected and supported: XPath, JSONPath,
JSON Pointer, FHIRPath, EDI selectors, HL7 selectors, and stakeholder-defined
technologies. A Message retains its applicable Content, Contract and Path
technologies until Assignment or Transformation creates a new Message.

**A Path reads the content in the form its language parses**, once per
Message however many paths read it: the whole document for XPath and
JSONPath, only the segment an `edi` path cuts or the field an `hl7-v2` path
cuts (ADR-0066, amendments 2026-11-14 and 2026-11-15).

**What one step parsed, the next one reads.** A Xmip Stream's parsed form, a JSON value
or an XML document, is kept beside the Xmip Stream while its steps and the routing
after them run: Validate, Promote, Demote, Transform and a Xmip Subscription's filters
take the same one. It is let go when a step makes a new Xmip Stream, which is parsed
anew, and when the routing is done (ADR-0066, amendment 2027-01-02).

**A Path's prefixes are its configuration's.** A Path is a language, an
expression and a `namespaces` table binding each prefix the expression uses
to a URI; the language receives the table as it compiles, a prefix resolves
through it and never through the content, and a prefix it does not bind is
refused then (ADR-0066, amendment 2026-11-08).

### Content Selectors, promotion and demotion

Promotion and demotion use Path, in any path language: the standard Promote
and Demote units each take a `language`, a path language or `context` for a
value the context already holds, an `expression` and its `namespaces`
(ADR-0066, amendments 2026-10-22 and 2026-11-28). **Promote** extracts
selected properties into the Message Context. **Demote** writes configured
context properties into content on receive or send.

For a Stream read only as far as its selectors reach (section 7), Xmip has
its own path language, the Content Selector, the `dot` path technology:
every selector declares how far into the Stream it must reach, so a
promotion extracts what it needs as far and as fast as needed, then stops.
The language, its four segment kinds and three evaluation modes are
`module/core/capability/context-operation/promote/doc/content-selector.md`.
A Port and a Location attach Promote on receive alone and Demote on either
side ([built, in the assembled service](estate-map.md#artifact-steps)).

## 10. Send model

**Send Port Group** — a named collection of Send Ports and nothing more. It
owns no delivery behavior. A Subscription targeting a Group dispatches to
every Send Port in it, and each executes independently.

**Send Port** — the logical outbound artifact. Several Subscriptions may
dispatch to the same Send Port. It may receive a routed Message, Transform it,
select and invoke ordered Send Locations, apply retry and failover policy, and
audit its actions.

**A Send Port cannot perform Assignment.** Receive and Send artifacts hold only
the current Message and cannot make Process decisions or create assigned
Messages. Assignment belongs to a Work Process. Transformation may happen in a
Receive Location or Port, a Work Process or a Send Port or Location.

**Send Location** — one physical outbound endpoint, owning the concrete
transport, destination, presented identity, serialization, demotion, optional
outgoing Contract validation, delivery and optional response transport.

The reverse of receive: **the Send Port speaks the one format of its
purpose, each Send Location its endpoint's.** The Port may hold to a
Contract, validate, transform, demote and prepare; the Location may
transform, hold to a Contract and validate before it serializes, demote and
prepare. Port first, then Location, the Port's Preparation Steps inside the
Location's (section 20).

A Send Port succeeds when one of its Send Locations succeeds. Retries apply to
the active Send Location, judged by the retry guard its `retry` is built as
(section 15); failover moves to another per Send Port policy. If
all Send Locations fail, the Message fails there, and its Journey says so.

The identity a Send Location presents resolves per ADR-0006:

```text
Send Location -> Send Port -> Send Port Group -> Xmip Sending Process
```

First one found wins, and it is resolved independently of any receive-side
identity.

### How a send runs

Decided by the owner, 2026-10-01, validated part by part with the assistant.

A Send pool — I/O-bound, bounded as a bulkhead (section 3) — claims a Message
destined for a Send Port. A Send Port Group is only a named set: routing
already took the Message to each Send Port in it. The Send Port may transform,
never assign, and picks its Send Locations in configured order. The Send
Location validates the outgoing Contract while the Message is still
structured, serializes and demotes in chunks, presents the identity found
first along the chain above, and delivers on a kept connection.

For a Batch the Send Location reads the ordered Sections from the Ledger
as one body. The byte count includes every Section. The byte-preserving
path adds no separators or envelope. Record boundaries must already be
encoded in the payload if the receiver needs them. Each attempt opens a
fresh reader at the first Section, even after a partial write. Streaming
transports read one Section at a time. Transports that gather must fit
the entire body within their send budget. The Journey key stays the same
across attempts so a receiver can deduplicate an uncertain delivery.

Retries are on the active Send Location; failover follows the Send Port's
policy. When every Send Location has failed the Message is `Failed` there,
in its Journey, and stays in its Send Port's queue — it does not go to the
Dead Message Queue. A response from the far end is an ingress — identified,
authenticated, authorized and audited — and its travel is written in the
same Journey (section 11). The end of the Message's travel is written in its
Journey with its outcome, an Event is produced per outcome (section 17), and
its audit is written through Xmip Storage (section 16).

The owner accepted four additions:

- **A retry waiting for its backoff holds no thread.** Its due time is
  written to the Ledger, and the Send pool picks it up when it is due.
- **The deduplication key is the Journey id**, not the Message id: one
  Message may have several Journeys, each delivered once (section 15).
- **A sequence's failure policy is its Correlation's**, block by
  default, skip as the option (section 3; the owner, 2026-10-22).
- **A large Message's outgoing Contract validates streaming**, chunk by
  chunk, or that Send Location refuses to start. A Send Port takes large
  Messages only where it says so (`allow_large_message`, section 3), and
  is refused at start where a Send Location it leaves by gathers each
  Message whole; its sends hold places and bytes of the large lane.

**Built 2026-10-03** (`xmip-core-runtime`'s `send_step`), closing the
review finding that inline sends recorded no outcome and nothing took up
an unfinished send. **The receive cycle sends nothing**: it ends at the
Publication's durable write and the acknowledgement (section 5). The
Messages it claimed are handed to the Send pool as soon as the Publication
is decided, before its sync, and a far end sees one only once the Publication is
durable: a technology that holds its delivery back (the file transport,
which renames its file into place last) prepares the send meanwhile, and
every other is handed it once durable (ADR-0018, amendment 2026-10-20). A
Message a scan takes from its queue is sent the same way under its claim,
answered once readable, and seen by a far end only once that claim is
durable (*Corrected 2026-11-12*, the third, below). The
Publication keeps the Message, for every Subscription not held, in the queue
of where it leads, each with its Journey — a Send Port's, found by the name-based identifier of
`<cluster>/<kind>/<name>`, the same on every node — and, where this node
sends that Port and it names no Correlation, claims it in the same write and
hands it to the Send pool in memory, so the send costs no sync of its own
before it starts — where the pool admits it (*Corrected 2026-10-06*
below). Each pass tries the Port's Send Locations in configured
order (`send_locations`, or the Location bound under the Port's name),
`retry` on the active one — after each try that did not send, the Port's
guards are asked whether and when it is tried again, the retry guard its
`retry` was built as when the node started (ADR-0048, amendment
2026-11-14) — and `failover = "next"` to the next, and hands on
in one write: **Completed** and out of its queue; **Failed** with why in
words, its Message with it, kept in its queue for an operator — where its
sequence's `on_failure` is `block` it stops the sequence behind it, and
otherwise it lets its place go; or **Recovering**, its due time kept at its place in
its queue and its claim released, a scan passing over it until it is due
(corrected 2026-10-16, below; until then its claim was kept to its due
time and the node kept the Message in memory to start it again). The
hand-on is in its Message's own share: what the send thread works for it
until its hand-on is answered, and its share of the Storage node's batch
that writes it, beside its share of its Publication's (corrected
2026-11-15; ADR-0018, amendment 2026-11-15; until then the share was read
once the far end had the Message, and the hand-on was in no one's).
**Recovery** is a scan: as a node starts and every `[tuning] send_scan`
after, what is due in each queue it sends is read, in the order it fell
due (corrected 2026-10-21, below; until then the whole queue, oldest
first), and every Message no live claim holds is claimed (`[tuning]
send_lease`) and sent — one a dead node
left, one whose send was cut short, one no node sending its Port held;
claims of work in flight are renewed, and a stop gives back the claims of
what waits. Where a Storage primary stops or dies before it answers, a claim
and a hand-on are asked again of its successor as they were, the moment it serves and for
one lease at most, so neither waits for a claim to lapse (corrected 2026-12-27; ADR-0018,
amendment 2026-12-27). A Send Port naming a Correlation has one Message of each
key in flight at a time, the oldest first, and no Message is sent until its
Stream heads the sequences it holds end to end (section 3, *Sequences*): a
pass that finds it does not gives its claim back, tries nothing, and is taken
up again once it does — but the next behind a send under way on the node,
which waits beside that send under its claim and is passed again on the
same thread once that send's hand-on is answered (decided 2026-11-15,
below). A paused Subscription's resume moves each Message it
held to its Send Port's queue in one hand-on, and the send step sends it
from there. The node's snapshot publishes, at `<node>/SendPort/<Port>`, what
was sent, what failed — the last Message that did, and why — and what
waits for its due time.

**Built 2026-10-04**, closing what the send step left:

- **One Journey per Send Port of a Send Port Group.** A Subscription to a
  Group takes the Message to each Port of the Group, in the Group's order,
  queued in each Port's queue with a Journey of its own as its metadata (the
  Journey's `send_port`), in the Publication's one write; each Port is sent, retried, failed
  and acted on alone. A paused Subscription holds each, and a Replay from the
  Dead Message Queue takes the Message to them the same way. A Group no Application of the
  publishing node declares takes the Message to the Group, where no node
  sends it.
- **A retry's count is in the Ledger.** The active Send Location and how
  often it was tried are the Journey's `attempts`, written with every
  hand-on of a send, so a node restarted, or another taking the Message up,
  counts on from them rather than from zero.
- **The deduplication key reaches the endpoint.** Every send carries the
  Journey's identifier as the key of what the transport contract's
  `send_from` is handed (`Outgoing::key`, `xmip-core-transport`; until
  2026-10-19 `send_keyed`); a technology whose protocol has an identifier its
  far end deduplicates by puts it there, its README says where, and every
  other sends as before, at least once (section 15). Thirteen carry it:
  HTTP (`Idempotency-Key`), AMQP and RabbitMQ (`message-id`), ActiveMQ
  (`_AMQ_DUPL_ID`), IBM MQ (`MsgId`), MSMQ (the SRMP message id), Kafka and
  Redpanda (the record key), Azure Service Bus (`MessageId`), NATS
  JetStream (`Nats-Msg-Id`), AS2 (`Message-ID`), AS4 and Peppol
  (`eb:MessageId`).
- **Resume and Dismiss** (section 13) are an Operator's acts on a Message
  that failed, asked at a node's door and taken through Xmip Storage as
  Pause and Replay are, audited with who acted and gated by role on every
  surface (`xmip_operate.h` sections 16, 17 and 30). Each is one hand-on under a claim: Resume writes the Message's
  Journey Active, its tries begun anew, and moves it to the end of its Send Port's
  queue — keeping its place in its sequence, so the sequence goes on in
  order from it; Dismiss writes it Dismissed, its history kept, and takes it
  out of the queue, so the next of its key goes. An act is taken by a node that sends through the Message's
  Port, the one whose `<node>/SendPort/<Port>` showed it failed.

**Corrected 2026-10-05**, after an external review of the send step:

- **A read is acted on only under its claim.** An operator's Resume or
  Dismiss reads the Message's Journey, takes its claim, and reads it again:
  where another writer moved it between the two — another operator's act, a
  node that sent it — the act is refused in words and nothing is written, so
  an act never writes back a state the Message has left. A scan reads a
  Message again under its claim with its place in the queue, and sends it
  only where it is still there and still to be sent.
  The same check governs a Work Process turn. The entry, Journey, Message
  and Stream are read together through `XmipStorage::read_claimed`, using
  the entry's current identity, failure status and due time. A send or Work turn handed
  over by a sequence needs no separate entry read before its claim: the
  bounded identifiers kept behind the head suffice for admission. This
  removes round trips without replacing the claimed read or the wait for
  a predecessor's hand-on to become durable (2026-12-16).
  Work requests its durable claim and claimed records in one `claim_read` packet;
  an uncorrelated process also requests its fallback Instance. These remain
  separate operations, admitted together before any mutation. A refused claim
  reads nothing. A dependent read error retains the successful claim for release;
  a dependent read panic retains it for the existing Failed-Journey handling.
  Correlated Instance selection and conditional turn writes keep their existing
  version and key checks. Server-first upgrades are required for this packet.
- **A send whose thread panics is settled.** It is written Failed with why —
  kept in its queue for an operator, as every Message that failed is — its
  claim ended, counted and audited; it is never left owned, its claim
  renewed and passed over by every scan.
- **A scan claims no more than the Send pool can take.** A backlog waits
  unclaimed in its queue rather than claimed behind the pool, and the
  claims of work in flight are renewed on a thread of their own, every
  third of a lease, so no scan of a backlog, however long, holds a renewal
  back.
- **The Messages that failed are discoverable.** A scan that reads a
  Message Failed — one that failed before the node restarted, or on another
  node — keeps it as its Send Port's evidence; a read of the whole queue
  forgets one dismissed or sent again elsewhere. The snapshot publishes a
  record at `<node>/SendPort/<Port>` for every Send Port the node sends, apart
  from its Send Locations — until now the figures were looked up by each
  Send Location's name, so a Port of several Locations had none — with how
  many failed wait in its queue; and, beside its records, how many and the
  oldest hundred of them with why (`[tuning] failed_window`, corrected
  2026-10-16, below). Every one is read from Xmip Storage a
  page at a time (`xmip_operate.h` section 16), and every surface lists them
  at the Port's scope with Resume and Dismiss on each.

**Corrected 2026-10-06**, after a review of the same:

- **Admission is the one door to the Send pool.** A Publication, a resumed
  Subscription's move and a scan each claim a Message only under a place
  the pool admits: its most threads, less every Message the node owns —
  handed, queued, sending, or waiting for a retry's due time — and every
  place admitted and not yet owned. What has no place stays durable and
  unclaimed in its queue, and the queue is read again the moment a place
  frees, so a slow far end leaves its backlog in the Ledger and what the
  node holds in memory is bounded by the pool's threads. Until now only a
  scan asked: a Publication claimed every Message it queued for a Port the
  node sends and handed it on, and the pool queued whatever came. A retry
  waiting for its due time holds no thread but holds its place, so a far
  end failing every send slows its node's admissions rather than filling
  its memory.
- **A scan claims on the send threads.** What a scan finds unclaimed in a
  queue is claimed and read on the send thread its
  place was admitted for, so a backlog's claims share their commits; until
  now the dispatching claimed them one by one, a commit's sync each, which
  a backlog refilled through the scan would have paid for every Message.
- **A Send Port with failed Messages kept is Done.** Its record at
  `<node>/SendPort/<Port>` is Done — blocked or failed, the pain an operator's
  Resume or Dismiss solves (`observability-model.md` section 6) — while any
  waits in its queue, the most severe of the Done where one blocks its
  Send Port's sequence, and Fine once none does; what failed before
  and was acted on is history in its figures and leaves it Fine. Until now
  it was Fine whatever waited, and left out of what needs attention.
- **Now and history are published apart.** Every Send Port the node sends
  publishes its failed Messages (`observe::XmipFailedMessages`, read from their
  Journeys) — `count` now, zero where none, so a surface says *none now*
  from the record and never from its absence; `blocked`; the oldest hundred
  — and, apart from them, `last_failure`, the last Message that failed there since the node
  started, which may since have been resumed or dismissed.
- **A Publication is written once, by its Message.** Its write keeps, in
  the same batch, that it was written and the digest of what was asked —
  since 2026-11-14 of every identifier it carries, never its bodies
  (ADR-0018, amendment 2026-11-14); a
  Publication asked again — a node's request repeated after its answer was
  lost, which a Storage client asks of the next Storage node — writes
  nothing and answers the claims of it its node still holds under their
  tokens, and the node sends only those. Until now a repeated Publication
  wrote its Message and every Journey again: a Message another node had
  delivered meanwhile was written back to where the Publication left it,
  queued again and claimed again, completion lost and sent a second time.
  Another Publication of a Message published before is refused; a business
  Message published again is another Message (*Duplicates are a business
  decision*, section 9).
- **A renewal's answer is acted on.** A renewal that finds a claim another's
  — it lapsed, and another node took the Message up — stops the send: no
  further Send Location is tried from this node, nothing is written, and
  the loss is counted at its Send Port and audited. A renewal Xmip Storage
  does not answer leaves the claim unconfirmed, and the Send Port is Done
  from the first, its evidence naming Xmip Storage as what did not answer
  and since when — the owner, 2026-10-06: *Storage is not here is a
  flat-out error*; until then it was Stressed. The window below bounds
  attempts and softens nothing: a claim is surely held a lease from when the
  request that last confirmed it was asked — the Storage node counts it
  from its own later now — so the node tries Locations only until then, on
  its own clock, never comparing two clocks, and past it presumes the claim
  lost, audits it once, and tries nothing more until a renewal is answered;
  whatever it writes after is decided by the claim in Xmip Storage. The
  claim is asked before a Location is tried and again once its Message is
  authorized and the bytes its send holds have room (corrected 2026-10-19,
  below), and once more as its first byte would go, after a transport that
  gathers has read it whole (`transport::Outgoing::checked`), so a claim
  lost while a send waited or a large payload was read starts no send
  (2026-10-12, after a review). A send
  already under way is not called back: it carries the Journey's
  identifier, the key the far end deduplicates by, so another holder's send
  of the same Message on the same way is the same delivery (section 15). Until now every
  renewal's answer was dropped, and a node that had lost its claim went on
  trying Locations.

**Corrected 2026-10-08**, after a second review of the same:

- **A renewal's answer speaks only for the claim it asked about.** Every
  answer — renewed, lost or unanswered — is applied only while the node
  still holds the Message under the token the renewal asked with. Until
  now only a renewed answer was checked: a late lost or unanswered answer
  for a claim whose send had ended marked the claim an operator's Resume had
  taken since lost or unconfirmed, stopping a valid retry and misreporting
  its Port.
- **A renewal never shortens a deadline.** A claim kept to a retry's due
  time and a lease past it keeps that deadline: Xmip Storage renews a
  claim to the later of now and a lease, or the deadline it holds, and the
  node's own reckoning does the same. Until now a renewal asked before a
  retry's hand-on and answered after it cut the claim back to a lease, so
  another node could take the Message up and retry it before its backoff
  ended.
- **A round of renewals is one request.** The node renews every claim in
  flight in one request to Xmip Storage, a third of a lease after the last
  round began, so a slow answer costs the round one wait, never one per
  claim, and a round ends well inside a lease however many claims it holds.
  Until now each claim was its own request, one after another, so
  unanswered requests added up across claims and could use up the lease
  of healthy work.
- **A queue that cannot be read is said.** A scan whose read of a Send
  Port's queue Xmip Storage does not answer marks the Port Done, its
  evidence saying since when and Xmip Storage's answer, audited once, and
  Fine again at the first read answered. Until now the failed read ended
  the scan silently, and a Port with no claims and no failures known was
  published Fine while what waited in its queue could not be found.
- **The failure backlog is indexed.** A Message read Failed again is found
  by its Journey at once, and a whole read of a queue forgets every place
  passed over that has left it; until now each read looked through every
  failed Message of the Port, and what a scan passed over was never
  forgotten. The node still keeps each failed Message of the queues it
  sends in memory; keeping the count in Xmip Storage is open
  (`closed-problems.md` problem 34).

**Corrected 2026-10-16** (`closed-problems.md` problem 34):

- **Xmip Storage keeps the failure backlog, the node a window of it.** The
  hand-on that writes a Message Failed names its queue and why, and Xmip
  Storage enters it at the end of that queue's index of failed Messages
  and marks its place in the queue failed, in that one write; an
  operator's Resume or Dismiss takes it out in its own. The index is
  numbered as it is written, as every queue is, so how many wait is one
  read of its places and the oldest are its first entries. The node keeps,
  per Send Port, that count and the oldest `[tuning] failed_window` (a
  hundred by default), read again only where the index's places moved;
  the snapshot publishes that window, and a surface pages the rest from the
  index, each page one read. A scan passes over a place marked failed
  without reading its Message; whether it blocks a sequence is the
  sequence's, which keeps its place. Until now the node kept every Message a scan had read Failed,
  with why, and every place passed over, so its memory grew with the
  failures, and every node read each failed Message once after a restart
  to find it again.
- **A Message waiting for a retry holds no place** (the owner, 2026-10-16;
  `closed-problems.md` problem 43). The hand-on that writes it Recovering
  keeps its due time at its place in its queue — Xmip Storage's now and the
  backoff, on Xmip Storage's clock — and releases its claim, so it holds no
  claim, no place in the Send pool and no memory. A read of a queue answers
  with Xmip Storage's clock beside the entries, so a node tells how long an
  entry still waits as a duration and never compares two clocks; a scan
  passes over an entry not yet due without claiming it — its place in a
  sequence kept, so the sequence waits behind it — and claims it, on any
  node, once it is due, its tries counted on from its `attempts`. The node
  keeps per queue only the earliest due time and how many wait, as the
  queue's last read showed and as each hand-on Xmip Storage took since
  that read began noted (decided by `xmip-core-schedule`'s
  `schedule::due`, ADR-0058, amendment 2026-11-13, and kept under the send
  step's lock), and wakes for that time — within a millisecond
  apart from load, through `xcore::wake`, on Windows a high-resolution waitable timer where
  a `Condvar` ended on the system tick up to 14 ms late (the owner,
  2026-10-16; ADR-0050, amendment 2026-10-17): a read that passed a
  Message's place before its hand-on landed keeps its due time, where at
  first it dropped it and the retry waited for the next `send_scan`, a
  second by default, after it was due. Until now a waiting
  Message stayed owned, its claim kept to its due time, and counted against
  the places every Port shares, so one far end that failed every send
  filled them and the healthy Ports sent nothing until its retries ended.
- **A pass that tried nothing writes nothing.** A pass whose claim is not
  surely this node's when it begins — its last confirmation older than a
  lease, though no renewal found it another's — gives the claim back and
  asks for its queue to be read, where a scan claims it afresh. Until now
  it was written Recovering: an entry and a backoff for a try never made,
  which a node under load showed as a send entry too many.

**Corrected 2026-10-17**, a race the change above brought in:

- **A scan's claim reads the place again, its due time with it.** Every
  claim a scan takes, on any Send Port, reads the Message's place in its
  queue again under the claim: it is sent only where the place is still
  there, still this Message's and due, and the Message still to be sent;
  a place whose retry is not yet due gives the claim back and is woken for
  at its due time. Releasing a waiting Message's claim (problem 43, above)
  let a scan that had read the queue before that Message's hand-on landed —
  no due time at its place then, and the Message no longer owned when the
  scan looked — take a claim nobody held and send its Message again at
  once: a far end received it twice from one node. Until then only an
  ordered scan read the place again, and it did not look at the due time. Xmip Storage's claim stays as section 3 has it — *set the
  owner where the owner is empty or lapsed* — and already refuses any claim
  held under another token, whoever holds it: in the race no claim was
  held, so only the read under the claim can tell, and the same holds for a
  scan of another node.

**Corrected 2026-10-19** (`open-problems.md` problem 38):

- **A send takes its Message a chunk at a time.** Departure hands the
  transport the Message as the Ledger keeps it (`xmip-core-transport`'s
  `Outgoing`, through `Transport::send_from`): its length known before its
  first byte, read a chunk at a time, opened from its start by every read —
  so a kept session that fails on reuse and carries the exchange again
  reads it again — and held to its length, a body ending short or running
  on refused in words. A technology that sends as it reads writes it on
  (`Outgoing::write_to`, or `Outgoing::pieces` in requests of its
  protocol's own size): file, TCP, a Unix domain socket, a named pipe,
  MLLP, WebSocket, FTP, SFTP, SMB and NFS. One whose protocol needs the
  whole body first — a datagram, a frame, a record with its digest, a
  signature over all of it — gathers it (`Outgoing::gather`). Every
  technology declares which, with why (`transport::Sending`, no default).
  Until now departure read each Message whole before its transport sent
  it, since `Transport::send` took a byte slice.
  *Widened 2026-12-02* (open problem 38; ADR-0018, amendment 2026-12-02):
  http, WebDAV, Azure Blob, Google Cloud Storage, S3 and MSMQ stream too —
  `net::http` frames a request by its body's length before the first byte
  and writes the body as it is read, on HTTP/1.1 and in HTTP/2's `DATA` —
  and so do SMTP, its `DATA` dot-stuffed a piece at a time, and Bluetooth,
  its UIH frames written as the Stream is read. Where a protocol needs a
  digest of the body before it, the Stream is read twice from Xmip Storage
  rather than held: S3 hashes it for Signature Version 4, then sends it.
  AS2, AS4 and Peppol, which sign or encrypt the whole message, and the
  messaging services that carry a body inside an envelope they bound,
  gather.
- **A fan-out's departures read each chunk once.** The departures of one
  Stream in flight on a node — one for each Send Port a Message
  reaches, sent side by side — share one read of it: the first opens it
  from Xmip Storage, and every other takes each chunk from that read, lent,
  never copied, while it keeps up (`xmip-core-runtime`'s `stream_share`).
  The read keeps the last chunk it took for a departure reading alone and
  five more for each other departure reading it — the room each one's own
  read of Xmip Storage would have held (`stream_share::KEPT_PER_READER`).
  A departure about to let go of the chunk another of its read takes next
  waits for that one to take it, for as long as that one keeps taking:
  what is kept is counted in chunks, never in time, so a thread kept from
  its processor on a loaded machine is waited for. One that took no chunk
  for `[tuning] stream_stall` — its far end stopped — is left behind, so a
  stalled Send Port holds the others back for that, once (ADR-0018 clause
  11, the bulkhead; amendment 2026-10-27). A departure further behind — a
  slower far end, a send begun later — asks Xmip Storage for the chunks it
  missed, from the chunk it reached
  (`persist::storage::ChunkReader::shared_from`), from a read of its
  Stream that reaches its place where there is one and from one of its
  own, which the next behind shares, where there is none; before each
  chunk it moves to a read that reaches it and that more departures read,
  so the reads of a Stream come together as their places meet (ADR-0018,
  amendments 2026-10-20). Until now each departure read the Stream whole.
- **A send holds its bytes within the node's budget.** Beside the Send
  pool's count of Messages (*Corrected 2026-10-06*, above), what a send
  holds is held from the node's byte budget for sends (section 3, *A node's
  budget beside its pools*; `[tuning] send_chunks_per_thread`): the whole
  Message besides where its transport gathers it, and where it streams what
  reading it holds — what Xmip Storage reads, opens and decodes of a chunk,
  the chunk lent and the piece written on, measured at a little over five
  chunks for a 64 MiB Message and counted as six (`budget::STREAM_CHUNKS`). A send with no room waits for one before the
  transport's I/O, its claim renewed, and its claim is asked again after
  the wait; a Message larger than the whole budget and within the node's
  ceiling waits until it is alone. So sends that gather Messages near the ceiling go
  one after another rather than growing the node. **Corrected 2026-12-02**
  (section 3, *Nothing above the ceiling is held whole*): a transport that
  gathers takes a Message only up to the node's ceiling, `[tuning]
  whole_chunks`; above it the send fails in words as its outcome, never
  tried again, nothing held for it, and the Journey waits Failed for an
  operator's Resume or Dismiss (`NodeBudget::hold_send`). Until then a
  Message above the whole budget was gathered whole, counted as the
  budget.

**Decided 2026-10-19** (the owner; `closed-problems.md` problem 39, ADR-0024,
amendment 2026-10-19): **a sent file not yet in place is its node's.** A
send that writes its file beside the target and renames it into place — the
file transport's, so a reader finds the old file or the whole new one —
names it for the node writing it and which start of it writes,
`<target>.xmip-sending.<the node's location, percent-encoded>~<start>.<count>.<nanoseconds>`,
as a claimed name carries them (`xmip-core-transport`'s
`claim::Claimant::sending`; the start is the process the node's membership
row is keyed by, the same for every Location of one start, ADR-0024,
amendment 2026-11-22). A process that dies between the write and the rename
leaves it; its node removes it as it starts, while it recovers its claims —
a Receive Location in its drop directory, a Send Location beside its target
— and removes no other node's, nor one its own start wrote, nor one a send
of the same process is still writing; a Location's recovery lets go of
nothing its own start holds through another Location. Until 2026-10-19 the
name carried the process, and such a file stayed for good.

**Corrected 2026-10-19** (the owner agreed the proposal; `closed-problems.md`
problem 40, ADR-0013, amendment 2026-10-19): **a queue is read in its order
by an index.** Every queue in the Ledger — a Send Port's, a paused
Subscription's, a node's Dead Message Queue, and a Send Port queue's index
of failed Messages — is indexed on its queue and place, written with each
entry and taken out with it; on a database server that index is the table's
primary key. A page of a queue is one ordered range of the index from its
place and a read of each entry it finds, and the queue's first place is
found by the read that asks for it, so the one writer never walks a gap
when an entry is taken out. A sequence's head — one entry from the place
the queue keeps as its first, before which none is held — is read at that
place, and the range only where none is held there (ADR-0018, amendment
2026-11-17). Until now an entry, kept under a keyed hash, was
found by asking each place in turn: a gap with an entry held on each side of
it was read place by place, by a page and by the writer moving the first
past it. Measured over a gap of a million places, in memory, a debug
build, the fastest of five rounds: a page of the two entries either side
of it 16 µs in three key reads and one range, and the writer's part of
taking out the first 20 µs in three key reads and no range, where each
read the million places.
An embedded store made before the index lacks it, and before the first
release nothing migrates it.

**Corrected 2026-10-21** (the owner, 2026-10-19; `closed-problems.md`
problems 40 and 43, ADR-0013, amendment 2026-10-21): **a send scan reads
only what is due.** A Send Port's queue is indexed, too, on whether each
entry failed, when it is due — a retry's due time, or the epoch for one due
since it was held — and its place (`held_due`); what is due now is one
range of it. A scan reads only that, a page at a time, in the order it fell
due, and stops where the Send pool is full; what holds a sequence behind it
is the sequence's (corrected 2026-10-22, section 3, *Sequences*: until then
an ordered Port's scan read its whole queue in order, the one place order
was kept, now deleted). How many wait for a retry, and when
the earliest is due, Xmip Storage keeps and tells (`held_due_places`); a
scan no longer reads what waits to learn it. A Message that failed waits
for no retry: its due time goes with the mark. Each queue's first entry of
each part is kept by the one writer, so a read never steps over what was
taken out before it, which `RocksDB` keeps as marks until it compacts
them. Until now every scan read every entry its queue held, waiting or
not. Of 11,003 held, three due, a read of what is due reads four keys and
two ranges where the whole queue read 11,176 keys.

**Corrected 2026-11-12** (`open-problems.md` problem 46; ADR-0018,
amendment 2026-11-12): **another node's Publication wakes the scan.** A node
learned of a Message another node put in a queue it sends only at its next
`[tuning] send_scan`, a second, since Xmip Storage told no node of
another's write: about 630 ms across nodes, the median, against 7 ms on one
node. Now Xmip Storage answers a wait on queues
(`XmipStorage::wait_queues`): each queue named with where its waiter saw it
stand last — the place its next entry takes — answered at once where one
stands elsewhere, else as soon as a Publication, a hand-on, a turn or a
Replay puts an entry in one, on whichever node it was written, and with
none once its bound passes, or the Storage node's `[tuning] storage_wait`;
every waiter on the queue is woken, but the node whose own claims in that
write hold every Message it put there, told without being woken, since a
read would find only what it holds. A Storage node that stops, or a
primary that steps down, refuses the waits it holds as a standby's, so the
node waiting asks the next at once. The send step, and the Work Process
step for its queues, wait on theirs on a thread of their own and read each
queue that moved at once — what is due in it, not its failed Messages,
which no such write fails; the scan of every queue stays, as recovery — a
claim that lapsed on a node that died is written by no one — and its
interval, `send_scan` and `work_scan`, is now only the bound on one wait.

**Corrected again 2026-11-12** (problem 46; ADR-0018, second amendment
2026-11-12): **the wait answers with what is due, and waits on what holds
a Journey back.** Each queue that moved comes back with the first page of
what is due in it, read by the Storage node as it answers, so the woken
node claims without a read of its own first (a round trip of 0.14 ms over
loopback after every wake until then). And a wait names more than queues
(`persist::storage::Watched`): a sequence's head — how many places were
ever let go of there, which only a place let go of moves — an Instance by
the turns it took, and a key of the Instance Key table, held or not. A
Journey the send step passes over behind another Stream of its sequence
waits on each head it does not hold, and a turn its Instance does not take
waits on that Instance as it read it, or, where no key named one, on each
key it correlates by; each is taken up the moment any node moves what it
waits on, never at the next scan. Each send is timed step by step on the
sending node, each Storage call apart, and each Send Port's snapshot says
the median of each step over its latest sends (`send_step::Steps`).

**Corrected a third time 2026-11-12** (problem 46; ADR-0018, third
amendment 2026-11-12; the owner: *Do as you recommend*, *Go ahead*): **a
claim a send is taken under is answered once readable, and its far end
sees the send once the claim is durable.** A Message taken from its queue
waited for its claim's sync before anything of its send began, 3.4 to
5.8 ms in the System Tests. Now the scan claims ahead
(`XmipStorage::claim_ahead`), answered once the claim is decided and
readable with when it is durable; over the wire one request answered in
two frames, the claim and then its durability, its connection asked
nothing between. The Message is read under the readable claim and its send
prepared while the claim syncs: a technology that holds its delivery back
lets its far end see it at its last step, once the claim is durable and
still the node's — the file transport's rename — and every other sends its
first byte only then. A claim whose sync fails, or whose word never comes,
abandons the send: no far end saw it, and no try is counted. *Every Ledger
write counts only once the database has it durably* holds: the claim counts
toward a far end only then, and a claim durable after its Publication's
batch means the Publication is durable too.

**Decided 2026-11-15** (the coordinator, in the owner's words of the day's
agreement, *the send side keeps up*, and the owner, *Wait for the disk*;
ADR-0018, amendment 2026-11-15): **the
next of a sequence waits beside the send ahead of it, and what waits further
behind is taken up once.** Eight senders at once, each one sequence end to
end, kept their far end idle 369 ms of 410: a sender's next send waited for
its predecessor's hand-on (3.2 ms), a read of its queue, a claim again and
that claim's sync (1.9 ms), then its send (0.5 ms), while every read of the
queue claimed again what waited behind and gave it back — 3.5 claims and 3
releases a Message — so the Messages reached the far end 57 to 126 ms after
their post, where the post was answered in 3 to 4 ms. Now a Message found
behind is claimed by no read of its queue until the head it waits on moves,
and then only the first behind it (`send_step::behind`); and the next behind
a send under way on its node waits beside that send under its claim and is
passed again on the same thread the moment its hand-on is answered
(`send_step::beside`; section 3, *Sequences*). Every send still reads from
the Ledger that it heads its sequences, and its first byte waits until its
predecessor's hand-on is durable, wherever the predecessor was sent (the
owner, the same day: *Wait for the disk*): the read of a sequence's head
says when the write that last moved it is durable, where it is not yet
(`XmipStorage::read_head`), the Storage node knowing each head a batch
moves before the batch is readable, and the send's first byte waits for it
— until this day a Message published while its predecessor's hand-on was
being written sent once its own Publication was durable, which could be
before that hand-on was, on another node's hand-on as well. Where no write
under way moved the head, as is common, nothing more is read or waited
for. A
sender's next Message now reaches the far end 0.30 to 0.33 ms after its
predecessor's hand-on, the fastest of five, where it took 1.41 to 1.53 ms;
what remains of a Message's wait is the disk's, as the owner chose: a
sender's next waits for its predecessor's hand-on sync, as its post waits
for its Publication's, and a backlog drains at the disk's speed.

**Where it is configured.** The Send Port's policy — the order of its Send
Locations, retry and failover — is configured as section 20, *Where the
runtime's settings are configured*, says.

## 11. Responses, in both directions

The symmetry is exact, and it is the clearest statement of what Ports and
Locations are for:

> Locations exchange Streams with the outside world. Ports exchange Messages
> with Xmip.

**Every transport is request-response in Xmip** (the owner, 2026-10-29: *It
is not that hard, every transport is Request-Response in the Xmip world. A
response can be a message or a result code*). So whether a Location answers
is not configured; what it answers with follows from the work.

**Receive side.** A Receive Location receives a Stream of data. Xmip
accepts responsibility for the data only after it passes Validation.
By default the Location returns a result code. A refusal gives the reason.
A positive acknowledgement waits for the durable Ledger write, after which
the Message travels on without the caller. Where a Work Process answers the request, the
call is held until it does: the Receive Port produces the logical response
Message, and the originating Receive Location transports the response Stream
back to the caller.

**Send side.** Every send has an answer. The far end's result code — its
acknowledgement, status or reply code — decides whether the send succeeded.
Where the far end answers with content, the Send Location receives a
response Stream; the Send Port accepts it and creates the response Message,
whose travel **the same Journey** records:

```text
Send Location receives the physical response Stream
Send Port accepts it and creates the response Message
the same Journey records the Response Message's travel
```

A response ingress is an ingress. It is identified, authenticated, authorized
and audited before acceptance, exactly as a Receive Location is.

There is a runtime consequence for responding protocols: everything up to
Validation must complete **inside** the receive call. It cannot be deferred to
a worker without losing the ability to answer.

## 12. Journey state

A Journey, the metadata of a Message's travel to one Subscription, says
where that travel is: Active, Waiting, Suspended, Recovering, Completed,
Failed or Dismissed. Completed, Failed and Dismissed are terminal. Suspended and
Recovering are the operator-recoverable path. ADR-0013 clause 7 records the
vocabulary, and the code is `XmipJourneyState` in `xmip-core-journey`
(`module/foundation/journey`); this document does not repeat the enum, which
drifted from the crate once already.

Earlier drafts named a different set — Created, Running, Paused, Waiting, Dead,
Completed, Dismissed. The mapping, and what happened to the two that had no
equivalent, is in section 23.

**A Message that failed** on one way cannot continue automatically. Causes
include Transport Handler, Content Handler, Contract, Process, Send Location,
response and technical failure. Authentication or authorization can cause it
**only once the Message is published**; failures during pre-Publication
acceptance are audited receive failures.

A failed Message keeps its Stream, and its Journey keeps the Receive Port,
Receive Location, failure stage, failure reason and the audit and retention
references needed to diagnose it. The state answers *where* the Message is;
the cause answers *why*.

**A failed Message does not go to the Dead Message Queue.** If a Message
matched three Subscriptions and failed on one way, the Message *was*
routed. Only a Message matching zero Subscriptions is undeliverable.

Delivery verification follows each destination independently. The Ledger
blackout test records Journey IDs before Storage stops, checks that failed
members remain available for Resume, and requires every member to be
Completed after recovery. It also checks the Message IDs of unmatched
inputs against the Dead Message Queue.

The file-based System Test matches a stamped document at each expected
Send Port, including each member of a Send Port Group. The bytes must
match. For each deliberately unmatched file it requires a distinct DMQ
Message ID with the original Receive Location and filename in the published
receive evidence. Missing evidence fails verification even if all nodes
recovered. A timeout alone cannot establish permanent loss.

## 13. Journey control

Commands on a Message's travel to one Subscription, found by its Journey:

```text
Pause   Resume   Debug   Dismiss
```

**Resume** resumes the Message from the failed audited stage its Journey
records. Xmip may
retry automatically per resilience policy; an authorized operator may resume
after automatic retries are exhausted and the underlying fault is fixed.
Successful prior actions are not repeated unnecessarily. Resume was named
Retry until 2026-12-09, when the two were found one act and Retry was
deleted as an operator's act (ADR-0052, amendment 2026-12-09); a Send
Port's retry guard, the automatic retry, keeps its name.

**Pause** holds: nothing further is done until a Resume, and nothing is lost.
There is no Stop and no Start, which are Pause and Resume (the owner,
2026-12-28; ADR-0052, amendment of that date).

**Debug** follows the travel in the Xmip Debugger: it is paused where the one
who debugs says, its values read and set, and goes on by Resume or a step at a
time. Built 2026-12-28 for a breakpoint on a Subscription: the Journey is paused
before its destination, its Context, properties and content are read, and Resume
lets it go on (ADR-0080). A step, and a value set, are not built.

**Dismiss** intentionally ends a Message's travel without deleting its
Journey's history, its Messages, Streams, retention or audit.

Built 2026-10-04 for a Message that failed at its Send Port (section 10):
Resume and Dismiss are Operator acts on it, by its Journey's identifier,
audited and gated by role (`xmip_operate.h` section 16). Since 2026-10-05 each is decided on the Message's Journey as
read under its claim — refused in words where another writer moved it after
it was first read — and every Message that failed at a Send Port is listed at the Port's scope,
a page at a time from Xmip Storage, with the two acts on each (section 10).
Since 2026-10-12 an operator on another machine takes them over the node's
operate listener (ADR-0067; ADR-0014, amendment 2026-10-12): gRPC inside
Xmip's mutual TLS, the act the certificate's subject's, admitted by the role
the node's `[operate]` grants and applied by the one apply
(`applied::apply`). Since 2026-10-13 an operator on the node's own machine
takes them over the same listener's local endpoint — a named pipe on
Windows, a Unix domain socket elsewhere — the act the user's the operating
system proves (ADR-0014, amendment 2026-10-13): every .NET surface operates
a node over gRPC, here and elsewhere alike. Since 2026-11-13 every act
goes through Xmip Storage (ADR-0014, amendment 2026-11-13): the node a
surface reaches is its door, admits the operator by the operator's own
role, and writes the act to the administration database's `operator_act`
table, asked of the node that owns what it acts on, with who and when —
through that node's Xmip Storage where it runs in the door's process, and
otherwise only at a door declaring the operational role, every other door
refusing in words. The owning node's act watch is told at once by the wait
it holds on Xmip Storage, judges the caller again by its own lists, takes
the act by the same one apply, and decides it once; the door answers that
decision, or *asked* where it did not come within `[tuning] operate_act`,
and an act asked of a node that is not running is taken as it starts,
never expiring. Pause on one Message's travel is not built. Since 2026-12-09 Resume and Dismiss are the Journey's
actions, declared once on its type (`xmip-core-action`, ADR-0052, amendment
2026-12-09; [built, in the assembled service](estate-map.md#object-actions)):
a surface asks them of every Journey selected in one call per node, each
carrying the state it was found in, and the node refuses one that is no
longer Failed, nothing done.

## 14. Replay

**Replay is not a command on a Message's travel and is not Resume.** It sends
a Message again from a selected historical source, its travel recorded by a
*new* Journey:

```text
a historical Receive Location event
a historical Receive Port event or Publication
a historical Journey starting point
```

Replay uses the Message, corresponding Stream, artifact context and
configuration identity retained at the audited source. The new Journey records
lineage to that source and to the original Journey where one exists.

- Replay what entered a Receive Location during a period.
- Replay a Message as it entered a Receive Port, before its actions and
  Publication.
- Replay a Message's whole travel from its original starting point.

**The historical source is unchanged, and the Replay is itself audited.**

Replay and detailed inspection are possible only while the required retained or
archived evidence can be restored.

**A replay re-enters an integration forward.** An integration is one path —
Receive Location, Receive Port, Publication, Subscription, a Work Process
where the route has one, Send Port or Send Port Group, Send Location — and
it never runs backwards (the owner, 2026-11-11: *it never goes backwards,
but there is replay*; ADR-0064, amendment 2026-11-11, decided, not built).
Each source above is a point on that path, and a replay starts there and
goes on forward; from the Dead Message Queue it re-publishes with the
context the Message gathered (section 9), and a stopped Journey resumes
from its last checkpoint with the Message generation current there
(`terminology.md`, *Dead Message Queue*).

Built for the Dead Message Queue (section 9): an operator's Replay is an
act like any other since 2026-11-13, asked at a node's door, written to
Xmip Storage with who asked and when, and taken by the node whose queue
keeps the Message, even one that was not running when it was asked
(section 13; ADR-0014, amendment 2026-11-13).

![An integration's path from Receive Location to Send Location, where replay enters it, and the audit each step writes](integration-path.svg)

## 15. Resilience

`xmip-core-resilience` owns the guards on an attempt (ADR-0048); its README
names them ([built, not in the assembled service](estate-map.md#resilience-guards):
the Event forwarder runs them). A send has its Send Port's retry, which is
the retry guard
([built, in the assembled service](estate-map.md#send-port-retry)): the
program starting a node hands the runtime the retry guard it linked, a Send
Port's `retry` is built as it when the node starts, and the send step asks
it after each try that did not send whether and when that Location is
tried again, holding no thread meanwhile (ADR-0048, amendment 2026-11-14).
The guards an
operator configures on a Send Port Group, Send Port and Send Location, and
a timeout that interrupts an attempt, are
[decided, not built](estate-map.md#send-resilience) (ADR-0048, amendments
2026-10-06).

**Handlers report Success, Retryable Failure or Non-retryable Failure. They do
not own retry loops.** A handler with its own retry loop cannot be governed by
policy, and two of them compound multiplicatively.

Once configured retries are exhausted the Message fails, and an operator may
retry later. The same primitives are to supervise Host Services, per
ADR-0018.

### Delivery semantics

Retry raises the question retry always raises, and it needs answering here
rather than per transport.

**Xmip is exactly-once where the endpoint permits it, and at-least-once
everywhere else.** Which one applies is a property of the endpoint, not a
setting, and Xmip does not offer a switch that promises otherwise.

Internally, exactly-once holds: a claim through Xmip Storage (section 3)
means one node owns a unit of work, and every hand-on is one atomic write;
execution checkpoints in `xmip-core-persist` mean a recovered Message
resumes from its last checkpoint rather than restarts, and Messages
are immutable so a resumed one cannot half-produce one.

Externally it depends on what the far side supports. A queue with
acknowledgment and a deduplication window can be delivered to exactly once. An
FTP `PUT` cannot: the connection may drop after the bytes land and before the
server answers, and no amount of Xmip correctness tells the two cases apart.

The rule that follows, and the reason this is stated at all:

> **Where Xmip cannot guarantee exactly-once, it guarantees at-least-once and
> says so.** It never silently degrades to at-most-once by treating an
> unacknowledged send as delivered.

A Message is marked delivered, in its Journey, only after the far end
confirms. Where the far end can deduplicate, the key Xmip hands it is the
**Journey id**, not the Message id (the owner, 2026-10-01): a Message matched
by two Subscriptions to one endpoint is two deliveries, and a retry on one
way is the same delivery. A retry waiting for its backoff holds no thread, no claim and no
place; its due time is in the Ledger, at its place in its queue (section
10).

If a Send Location confirms delivery but Storage does not confirm the
hand-on, the live sender remembers the outcome and attempts without keeping
the Stream. On reclaim it checks the Journey, Message, queue and last
execution, waits for durability and uses the new claim to write completion.
A matching receipt avoids another transport call. A refusal or an unknown
transport result supplies no receipt. An operator Resume changes the execution.

When that hand-on fails, the sender also saves the confirmation under
`pending-sends` in its private node data. The marker contains the identifiers
above, Location index and attempt count, and of what a step made for the far
end its length and digest. Creation is atomic. No payload or
credentials are stored. On restart the sender loads outstanding confirmations
before taking work. It removes each marker after completion or when the
Ledger shows that version has retired. Protect this directory with the same
access controls as other private node state. This local journal adds no
file at the Party.

A crash before the marker is saved, a failed local write, loss of the node's
data or execution on a different node can still lead to another delivery.
A destination that needs exactly one business effect must record the Journey
ID atomically with that effect.

File Send Locations can opt into `receipts = "journey"` (ADR-0024).
The destination retains a proof for each Journey and hands off a single
staged Stream by rename. A sender restarting after the consumer took the
file can verify the handoff against that proof. All retries must share
the same protected receipt tree. Plain File Locations keep at-least-once
delivery.

For the SQLite queue transport the effect is insertion of one Stream. The
destination commits its row and the Journey key together in the same file.
A retry succeeds only if the existing row matches the target and bytes,
including after the row has been claimed. No second row is created. This
covers another sending node using the same queue. Independent destinations
require shared receipt evidence to give that guarantee across Locations.

**Delivery unconfirmed.** The outcome of each Send attempt records what
the transport knows. If the destination may have acted and the sender
has no reliable answer, Journey history says **Delivery unconfirmed**.
This describes the attempt. The Journey remains Recovering during a
configured retry or Failed for Resume when the attempt is given up.
Confirmation of the Send claim in Storage is a separate matter.

- **HTTP.** The Send Port controls retry of a POST carrying an idempotency
  key. A pooled connection never retries that POST by itself. A missing
  reply after writing the body leaves delivery unconfirmed. A client
  refusal such as 422 records rejection. The supplier must deduplicate
  by key.
- **SQLite.** The destination queue and receipt commit together. A commit
  error can leave delivery unconfirmed. Reuse the same database, target
  and bytes on retry.
- **File.** A directory sync can fail after publication. Delivery is then
  unconfirmed. A shared Journey receipt prevents repeat publication after
  consumption. A plain drop can publish twice.
- **Raw TCP.** A broken write may expose bytes to the peer. Even a
  successful write confirms only local socket acceptance. No Journey key
  or application acknowledgement travels over raw TCP. Replaying can
  produce two Streams.

The Ledger tests under `send_committed::lost_reply` exercise a supplier
that processes the order before the first reply goes missing. A retry or
a second SQLite Send Location using the same queue finds the receipt.
The HTTP cases use a real loopback connection. A timeout triggers the
configured retry. A clean close before a response leaves the Journey
Failed for Resume. Both repeat the POST with the same `Idempotency-Key`
and payload. The test supplier honours that key using a durable queue.
An HTTP server that ignores the key can process the order twice.

At-most-once — losing a Message to avoid duplicating it — is never a default. An
integration platform that quietly drops work is worse than one that occasionally
repeats it, because a duplicate is visible and a loss is not.

The effective guarantee per Send Location is derivable from its transport, and
belongs in the operations reporting of `observability-model.md`: an operator
should be able to ask which of their endpoints can duplicate, and get a list
rather than an opinion.

Recovered from the `_origins` design export, 2026-08-26, where the
exactly-once/at-least-once split was stated and had been carried nowhere since.

## 16. Audit, retention and archiving

**Audit** is the authoritative record of significant Xmip interactions and
boundaries. Audited by default:

```text
Receive Location    Receive Port          Receive Port actions
Publication         Routing               Work Process entry and result
Assignment          Transformation        Send Port Group
Send Port           Send Location         Response ingress
Authentication      Authorization         Automatic Retry result
Operator Resume     Replay                Dismissal
Success             Failure
```

**Each pass of a send is audited in its hand-on's one write**: sent, tried
again or failed, naming its Journey, its Message, its Send Port and its Send
Location. A delivery written without its audit record cannot happen (ADR-0070,
amendment 2026-12-27).

**Entry and outcome are audited; execution internals are not.** Custom code and
Extensions may emit additional audit events at any meaningful stage.

**An audit record is written through Xmip Storage** (section 3), to the
runtime database first, and the audit keeper moves it to the audit
database, where it is kept over time — on every backend (the owner,
2026-10-01: *RocksDB is the first storage for audit records, then transferred
to SQLite, RocksDB for speed, SQLite for persistence over time*). The
operating system's log stays the fallback when it cannot be written
(ADR-0062, amendment 2026-10-01). The records of a Publication, a Replay and
each pass of a send go that way
([built, in the assembled service](estate-map.md#audit-keeper)); what a program itself
records goes to its `audit.toml` today
([built, in the assembled service](estate-map.md#program-audit)), and through Xmip
Storage later ([decided, not built](estate-map.md#audit-through-storage)).

**The write that fills a page wakes the keeper**, and no timer does. The
primary Storage node runs it, a lone one the same, beside the operations it
serves. Once 256 records wait and are durable, it keeps them in one synced
write of the audit database, and they leave the runtime database with the next
write made there. Fewer wait in the runtime database, durable, until others
fill the page, so who reads the audit reads both: kept one by one, each cost
the storage a sync that the Messages under way waited behind. A crash between
the two writes leaves records in both, and the next page finds each by its
identifier. A record it cannot keep
is never passed over: it stays, with those after it, the Storage node says why,
and the next record written has it tried again (ADR-0070, amendment
2026-12-27).

**Retention** (`xmip-core-retain`) holds Messages, Streams or durable Stream
references, lineage, Journey execution positions, artifact and Handler
outcomes; Audit no longer needs it to show what it audited (ADR-0070,
amendment 2026-10-09). Policy may apply by Receive Location, Receive
Port, Publication, Journey, Message, Stream, Event, Audit category or retention
category, using time, size, count, state or hold rules.

**Archiving** (`xmip-core-archive`) moves, represents, stores and restores
retained history. Targets may include CSV, SQL, JSON, Parquet, XML, Avro, file
systems, object stores and custom providers. A Storage node archives its
audit by its retention window:
[built, in the assembled service](estate-map.md#retention-archiving). As the
audit keeper keeps a page, it hands the archive each earlier page of one
writer's chain that has been kept its window, and takes it out of the audit
database once the archive has it, so what is left is chained to what was
archived (ADR-0040, amendment 2026-12-28). Nothing limits yet how long Messages
and Journeys are kept in the runtime database. An archived item is never written
over: a store keyed by name creates an item's metadata first, as its claim,
then its bytes, each only where the name is free, and gives the receipt only
after both, so an identifier archived again with the same bytes answers the
same receipt and with other bytes is refused (ADR-0040, amendment 2026-11-19).

Audit comes first conceptually. An audit record spells out the Message it
audits, as it was, and its Streams' bytes with their digests, so the copy is
verified when read and the audit needs nothing else kept (ADR-0070). The
Message travels in the record in its one binary form (`XmipMessage::record`). The
digest is SHA-256, taken by the writer from the bytes as they pass once
(`ledger::write_stream`) and kept in the Stream's own record, its one home;
the audit keeper, moving a record to the audit database, copies the
chunks of every Stream the Message's Sections are over beside it, one at a
time, each unsynced and made durable by the record's own synced write as a
receive cycle's chunks are by its Publication (section 3), and a shared
Stream once — the `audit_stream_chunk` table, by the
record's identifier, the Stream's and their number — and writes, with the
record, each Stream's row of the `audit_stream` table: its length, its chunks,
its digest and when it was written, in the clear, found by the Stream. A read of a copy is held to both, and one that does not match is refused in
words (`persist::storage::ChunkReader::audited`). It is [built, in the
assembled service](estate-map.md#audit-keeper); no surface reads a kept record
yet. The record's body —
its record and the Message in full — is kept as a Stream is, in chunks of
the runtime's chunk in the `audit_body_chunk` table beside its row, its
length, chunks and digest in the row, read back a chunk at a time and held to
them (ADR-0070, amendment 2026-10-10: *The audit body has to be like the
stream, in chunks*).

A Work Process turn carries its routing summaries into this same pending
Audit queue. Storage decides the turn and reserves the audit sequence
numbers in one writer stage, also when the turn carries inline children.
Requests with summaries use Storage operations 68 and 69. Requests without
summaries retain the layouts of 31 and 62. Upgrade Storage before the
workers. An older Storage node refuses an unknown operation, so a worker
cannot silently drop summaries to get a turn accepted.

The same transaction writes the pending program output for each scoped
summary. Storage operation 70 reads one summary and can acknowledge the
previous one by ID. Only the matching head advances. A retry of an old
acknowledgement leaves the following record intact. The node reopens the
queue even when it has no new turns. Upgrade Storage before enabling this
recovery on workers. See the [observability model](observability-model.md)
for delivery guarantees.

**The audit log is a chain, one per writer** (ADR-0070 clause 5, amended
2026-10-10): every record carries its number in its writer's chain — the
node's, or the program's where no node writes it — and the SHA-256 digest of
the record before it there, and its own over its canonical form. The file
sink forms a program's chain as it appends to `audit.toml`; the audit keeper
forms a node's as it keeps each record, the `audit` table laying out the
writer, the number and both digests. One walk says the first place a chain
breaks — a record deleted, changed or out of order — or that it is whole:
`xmip audit --verify`, `Get-XmipAudit -Verify` and the Audit view for the
file, `ledger::verify_audit_chain` for Xmip Storage. A record whose write to
`audit.toml` was interrupted is kept as written: the next append seals it
with a comment line and a blank line before its own record, so it is in no
chain and the next record continues from the last complete one, and a
verification reports it per file apart from the chain verdict — FAILED once
sealed, UNFINISHED while it is the file's end (built 2026-10-12, decided
by the owner the same day, ADR-0070). Retention
also supports Replay.

## 17. Eventing

`xmip-core-event` is separate from internal Routing, and the distinction is one
question each:

> **Routing** — where should this Message continue?
> **Eventing** — who is allowed to know that an action completed, and what may
> they receive?

Every completed Receive, Process and Send action produces a signalable Event
for every outcome: success, failure, rejection, waiting, pause, timeout,
exhausted retries, failure or dismissal where applicable.

An Event carries event identity and type, timestamp, action and outcome,
Journey reference where a Journey exists, Message and Stream references,
Endpoint, Module and Artifact, Party context, and safe diagnostic information.
For large Messages and Transfer workloads it carries metadata and durable
references rather than copying the Stream.

Event receivers are identified, authenticated and authorized, preferably as
Parties communicating through Endpoints. Authorization controls which Event
types, Messages, Streams, Journeys and metadata a receiver may access. **Event
delivery and its security outcome are audited.**

ADR-0065 decides how a receiver subscribes, from any language: one Event model
and one subscription rule in `xmip-core-event`, delivered by
`xmip-core-cluster`'s `delivery` (ADR-0065, amendment 2026-11-13), reached
in process through `xmip_operate.h` section 11 and over the wire in the
Event wire form on Xmip's own
HTTP, Kafka and AMQP transports, at least once. An Event reaches an in-process
subscriber within about a millisecond of being published. Any node is the
cluster's door (ADR-0065, amendment 2026-10-02): a subscriber on any node hears
the matching Events of every node, each pushed one hop over the sync listener
(ADR-0067) and Xmip's mutual TLS, only where a subscriber's filter wants it; a
member that cannot be reached is said to be unheard, never silently missing.

Who the members are is the cluster's, not eventing's: `xmip-core-cluster`'s
`Member` and `Membership`, which every node writes and follows through Xmip
Storage, a member naming no sync listener unheard until it serves one
(ADR-0058 and ADR-0065, amendments 2026-11-13). The sync plane — the
listener, the link to each member, the following — is `xmip-core-cluster`'s
too, behind its default feature `sync` (`xcluster::sync::Plane`), its every
bound a `[tuning]` key (`sync_beat`, `sync_silence` and their kin). So is
delivery, behind its feature `delivery`, on by default and included by
`sync`, which opens no socket: the hub every subscriber is admitted to and
every Event published through (`xcluster::delivery::hub::Hub`), the
subscriber and its gate, an operator's acts, the forwarder that carries a
subscription over a transport's `xevent::wire::Wire` at least once, and the
Event conversation the plane carries — the frames, and what each side's
hub does with them (`xcluster::sync::link`). `xmip-core-event` is the Event,
its taxonomy, its filter and its wire form, Foundation, and runs nothing.
No node joins the plane from its configuration yet: `[sync]` is decided,
not built.

## 18. Parties and Endpoints

A **Party** is an organization, stakeholder, system, service or other entity
Xmip interacts with. `xmip-core-party` connects Parties to identities,
permissions, contacts, agreements and Endpoints, and holds the identities a
Party is recognized by on receive and the ones Xmip presents on send. ADR-0019.

**Endpoint** is the public, non-technical collective term for Receive Port,
Receive Location, Send Port Group, Send Port and Send Location.

> Artifacts are Xmip's precise internal model. Endpoints are Xmip's public
> operational model.

Internally they remain distinct Artifacts with precise responsibilities;
externally they are observed, reported and administered as Endpoints.

## 19. The security path

```text
xmip-core-identity      establishes the claimed identity
xmip-core-identity  proves it
xmip-core-identity     determines what the proven identity may do
xmip-core-party         provides stakeholder context and connects identities,
                        permissions and Endpoints
```

**The first three depend on `xmip-core` and never on `xmip-core-party`.** The
gates answer with a `PartyId` and the Party is resolved elsewhere, so no gate
can read a Party's identities, associations or permissions even by accident.
The identity vocabulary they share — mechanism, layer, class, assurance,
purpose — therefore lives in `xmip-core` rather than with the Party that holds
identities configured under it.

This is not packaging tidiness. Proving an identity and knowing whose it is are
different questions, and a gate able to see the answer to the second would
eventually decide something with it. ADR-0019 clause 4 says the same in
prose: **a Party is a shortcut to an Identity, not a permission.**

**What the assembled service sets up from configuration** (2026-10-19;
ADR-0019 and ADR-0033, amendments 2026-10-19). A tcp Receive Location
saying `tls = true` terminates TLS with the node's `[provision.receive]`
certificate and verifies a client's against the anchors given there, before
a byte of content is read; the transport writes what the handshake proved;
the first gate presents the certificate's subject as `mutual-tls`, and
`mutual-tls` records the transport's proof; the Parties of `[[parties]]`
resolve the verified value; the Location's `accept` closes the set —
mechanisms and Parties — at authentication; and the `location` policy
admits, at each Receive Location the node starts, what its `accept` takes,
and each Send Location it starts (ADR-0050 and ADR-0068, amendments
2026-10-20). No authenticator that checks a presented secret against a store
is set up by configuration yet, so a Location accepting a password-shaped
mechanism is refused as the node starts (open problem 33).

All access through Xmip follows this path. **Development uses permissive
configuration; it does not bypass security.** A developer installation
bootstraps four identities:

```text
Developer   Me   Myself   I
```

and two Parties:

```text
Nice     Me
Greedy   Myself, I
```

They exist to make development immediately usable. Permissions stay
configurable, and every other environment requires precise identification,
authentication, authorization, Party and Endpoint configuration.

> Environment profiles change policy, never the security architecture.

A Location names the secret it presents, `secret = "<name>"`; the secret is
kept in the Xmip Administration Database, sealed at rest, and never embedded in
configuration, logs, retention or audit (ADR-0019, amendment 2026-10-29).
Xmip obtains and renews certificates over the Automatic Certificate
Management Environment (ACME) protocol, from any ACME directory or the
cluster's own authority
([built, not in the assembled service](estate-map.md#certificate-provisioning)). **All access results are audited without
recording secret values.**

## 20. Artifacts, Content, Contract and Configuration

**Artifacts** are configured objects that compose Modules:

```text
Receive Port   Receive Location   Work Process   Assignment
Transformation   Send Port   Send Port Group   Send Location
```

**Content** describes how a Message is represented and how it can be
identified, partially deserialized, serialized, promoted and demoted: XML,
JSON, CSV, EDI, HL7, FHIR, text, binary, custom. **Content is independent of
Transport** — the same XML Message may arrive by FILE, FTP, HTTP or MQ.

**A Contract** is executable validation and structural knowledge applied to a
Message:

```text
Schema     XML Schema, JSON Schema, RegEx, Avro, Protobuf
Standard   EDI, HL7, FHIR and other standardized validation systems
Custom     stakeholder, project and Party contracts, and contracts derived
           from standard or other custom contracts
```

Contract derivation is a design-time and build-time concern using the
underlying contract technology — XML Schema import and restriction, JSON Schema
`$ref`, EDI implementation guides, HL7 conformance profiles, FHIR profiles,
custom validation code. **Runtime TOML selects a completed, versioned Contract;
runtime configuration never constructs Contract inheritance.**

**Configuration** is TOML and composes already-implemented, versioned Modules
and Artifacts. A Receive Location selects, by reference: Transport Handler,
Content Handler, Contract, accepted identities and mechanisms, authorization,
processing depth, and audit and retention policy.

### Where the runtime's settings are configured

Six things the runtime needs had no place in configuration: Receive Ports,
a Receive Location's interaction type and processing depth, the Send Port's
policy, the order key and a failure policy, Parties on a node,
and retention and audit policy per Port and Location. The owner,
2026-10-01: *sort it and present a solution*. The assistant presented one;
the owner: *If there are no questions, write it down.* Two points were then
asked one at a time, and the owner answered each *Yes*: processing depth
sits on the Receive Location, as section 6 says; and audit policy works like
retention, a node default overridable per Port and per Location. The
interaction type that sat beside it was taken off the board on 2026-10-29:
every transport is request-response (section 11).

In a Xmip Application's document:

```toml
[[receive_ports]]
name = "Invoices"

[[receive_locations]]
name         = "InvoicesHttp"
receive_port = "Invoices"         # a Location without a Port is refused
depth        = "light"            # transfer | light | context

[[send_ports]]
name            = "ErpOut"
send_locations  = ["ErpPrimary", "ErpBackup"]       # tried in order
retry           = { attempts = 3, backoff = "5s" }  # on the active Location
failover        = "next"          # next | none
correlation = "PerParty"      # one at a time per key, as the set says
```

In `cluster.xmip`, once for the whole cluster (ADR-0024 and
ADR-0066, amendments 2026-10-22):

```toml
[[correlations]]
name       = "PerParty"
keys       = ["message.Party"]   # receive-location | receive-port | work-process |
                                 # send-port | context:<name>, in order
on_failure = "block"            # block where it says nothing | skip
```

- **A Receive Port** is named, and keeps Message creation and Publication
  (section 6). Each Receive Location names its `receive_port`; a Location
  without one is refused.
- **A Receive Location** states its `depth`, which decides how far the
  receive gates read (section 7). It answers every request (section 11).
- **A Send Port** names its `send_locations`, tried in order; `retry`
  applies to the active Location; `failover` is `next` or `none`
  (section 10). It may name a `correlation`: its Journeys pass it one
  at a time per key (section 3, *Sequences*); and an `encoding`, which text
  leaves in where its Send Location names none, as a Send Port Group may
  where the Port names none either (section 8).
- **A Correlation** is declared once for the cluster and named at a point
  — a Receive Location, a Receive Port, a Work Process, a Send Port Group,
  a Send Port or a Send Location — by `correlation`. A Receive Location
  that names none goes one Stream at a time, keyed by its own name. A Send
  Port Group's holds its key for a delivery until every member Send Port
  has succeeded or failed (ADR-0024, amendment 2026-10-27). A set not declared, declared twice, with no key
  or with a key that is no key word is refused at validation and as a node
  starts. The Send Port's `execution_style`, `order_key` and `on_failure`
  were deleted for it on 2026-10-22.

In a node's configuration:

```toml
[[parties]]
id         = "..."                # a UUIDv7, written once with the Party
name       = "Supplier"
identities = [                    # ADR-0019, amendment 2026-10-20
  { mechanism = "mutual-tls", purpose = "receive", value = "..." },
]

[receive_locations.accept]
party = ["Supplier"]

[retention]
audit    = "1827d"                # kept at least so long, then archived
archive  = "xmip-core-archive-file"                  # the default
location = "archive"              # <data>/archive by default

[audit]
default = "..."                   # overridable per Port and per Location
```

- **Parties** are named with their identities (ADR-0019), so a Receive
  Location's accepted Parties read as names. `[[parties]]` is read since
  2026-10-13 (`configure::party`; ADR-0028, amendment 2026-10-13), and a
  Location's `accept.party` since 2026-10-19: a verified identity resolves
  to the Party holding it, and a Location naming Parties refuses at
  authentication one that resolves to another or to none (ADR-0019,
  amendment 2026-10-19). A name no `[[parties]]` declares is a problem the
  node's binding reports. A Receive Port may name a default source using
  `from_party`. A Receive Location may override it. This label never supplies
  a credential, changes a receipt's accountable Party or grants access.
  See [Receive source names](deployment-model.md#receive-source-names).
- **Retention** is said per data domain, the audit's today, by each node with
  the Storage role (`configure::retention`; ADR-0040, amendment 2026-12-28).
  Without a window the audit is kept. A node default for Messages, overridable
  per Port (section 16), is decided and not built.
- **Audit policy follows retention**: a node default, overridable per
  Receive or Send Port and per Location (section 16). The policy's words are
  the audit capability's.

Recorded in ADR-0031, amendment 2026-10-01, the configuration's record.

### Prepare, Contract, Promote, Transform and Demote at both levels

Decided by the owner, 2026-10-05, weighed against BizTalk, whose Pipeline
Components are Xmip's Preparation Steps and whose Maps are its
Transformations: *one wants to be able to perform all these steps on the
Port & Location.* Each of the Receive Port, Receive Location, Send Port and
Send Location may configure Prepare, a Contract and Transform, the receive
pair Promote and all four Demote, every one optional, so a designer
places each where it belongs for the case at hand. Receive runs the
Location, then the Port; send the Port, then the Location; Preparation
Steps work on the Stream at both levels (section 8).

**Validation is the artifact's choice, not the Contract's.** A Contract may
serve only to deserialize and promote. Where a receive artifact names one,
it validates unless it says `validate = false`; where a send artifact names
one, it validates only where it says `validate = true`. The designer writes
the same defaults. The Application resolves the Receive Location's external
Contract before its Receive Port's shared Contract. Each keeps its own settings
and validation choice. A Location transformation can turn the Party's format
into the Port's format. Only after both levels succeed may the Port publish.
Without a conversion both receive Contracts must accept the same representation.
A node refuses an unknown validator, conflicting
Location declarations in the design and binding, `validate = false` where
decoding alone is required, and whole-content validators in the large lane.
Validation of bounded Messages on receive is
[built, in the assembled service](estate-map.md#arrival-validation), whose
entry names what still blocks startup.

```toml
[[transformations]]                             # a call to a compiled unit
name   = "EdifactOrderToOrder"
module = "orders"                               # a [[modules]] entry
unit   = "EdifactToOrder"                       # its manifest's unit

[[preparation_steps]]
name     = "Unzip"
module   = "codecs"
unit     = "Codec"                              # serves receive and send
settings = { format = "gzip" }

[[receive_ports]]
name     = "Orders"
contract = "xmip-core-contract-json-schema"     # the Port's one format
contract_settings = { reference = "schemas/order.json" }
promote  = "OrderNumbers"                       # a [[promotions]] entry

[[receive_locations]]
name         = "OrdersEdi"
receive_port = "Orders"
contract     = "xmip-core-contract-edifact"     # the Party's format
validate     = false                            # receive: true unless said
prepare      = ["Unzip"]                        # in order
transform    = "EdifactOrderToOrder"

[[send_ports]]
name      = "ErpOut"
transform = "OrderToErpOrder"
demote    = "OrderNumbersOut"                   # a [[demotions]] entry

[[send_locations]]
name     = "ErpPrimary"
contract = "xmip-core-contract-xml-schema"
validate = true                                 # send: off unless said
```

Each Prepare, Promote, Demote and Transform is a call to a compiled unit
its Module's manifest declares, attached by the call's name (ADR-0066,
amendment 2026-10-22: the keys decided by the owner, replacing the drafts
of 2026-10-05); a unit lists the stages it serves, and is attached only at
one of them. Configure validates the calls and their attachments. On bounded
Application receives, the node keeps the original Stream and counts its
payload once. It then runs the Location's Preparation Steps and the Port's
in order. Each configured preparation reads from the preceding Stream
and writes chunks to the Ledger. Only successful completion writes the
final chunk with the Stream record. The output ceiling still applies.
Supported standard units are Compression, CharacterEncoding,
TransferEncoding and TextNormalization. After Message creation,
each level runs its optional Contract, Promote, Convert and Demote in that
order. A promoted property cannot overwrite the reserved `xmip.` namespace.
Subscription filters and sequence keys read the final content and context.

Use `depth = "context"` for materialized content. Startup checks the input
and output of Convert against known XML, JSON and CSV representations.
The node refuses unavailable units and ambiguous Debatch attachments before listening. The
receive test in `module/platform/runtime/tests/running/receive_steps.rs`
uses a signed design, TCP, Base64, XML, XPath, JSON and JSON Pointer.

**Four concerns, in one order** (the owner, 2026-12-29: *Xmip has a
difference between parsing, path and transformation. Keep that up*, *And
validation against schema is separate*, and *in the correct order, parsing,
validation, addressing (XPath) and transformation. A good rule for all streams
and messages*). For every Stream and Message, in every format:

1. **Parsing** makes a document of the bytes. It is the codec library's, or the
   format's own reader's, and refuses what is not well-formed.
2. **Validation** holds the document to a schema or rules. It is contract's; it
   judges and changes nothing.
3. **Addressing** reads a value out of the document by a path, or writes one
   into it: XPath, JSONPath, a segment. It is path's, called by Promote and
   Demote.
4. **Transformation** makes a new document of it. It is transform's.

Each takes what the one before it made and does none of its work, so nothing
reads a value from, or transforms, a Message its Contract refused. The Receive
Location runs them, then the Receive Port, and on send the Port and then the
Location. Two things stand outside: the identity a Message proposes is read
before its Contract, since nothing of an unproven sender's is judged further,
and a level with no Contract goes from the first to the third.

### Validation gates

The `Validation` step in section 5 is the receive gate. It is not the only
one. Validation belongs at every meaningful boundary where Xmip can decide
whether a Message may continue:

```text
receive / Stream boundary          deserialize boundary
transform boundary                 Process input
Process output                     pre-serialization boundary
outgoing representation boundary   (optional)
```

Each is a gate: **a Message failing a required gate must not continue through
that passage as if it were valid**, and the outcome is audited. Validation is
not required after every runtime activity — only where a boundary is crossed.

**Promotion and Publication are not validation gates.** Promotion extracts
values into context; Publication offers a Message for Routing. Neither asserts
anything about correctness, and treating them as gates forces work Xmip may
not need to do.

What can be checked depends on what is knowable. At the Stream boundary Xmip
may not know the internal structure at all, and validation uses envelope and
identity only — sender and service identity, certificate, source address,
Receive Location and Port, content type, subject, file name and attributes,
headers, metadata. After deserialization it may check structure, required
fields, data types, allowed values, schema rules and domain constraints.

> **Structured validation must happen before serialization.** Xmip cannot
> validate serialized bytes as structured message data.

After serialization only representation checks remain: that a serialized form
exists, that content type and encoding are assigned, that destination contract
metadata and send identity requirements are present. Those are outgoing
representation checks, and calling them validation is how a system ends up
believing it validated something it did not.

Every validation gate participates in audit, carrying correlation and
sub-correlation references, the event name and purpose, node, address and
service identity, start and end time, and outcome. A failure records its reason
as metadata. **Validation logs and traces never store payloads** — where the
Message itself must be kept, that is retention's job, per section 16.

## 21. Definition and Instance

Every configurable Xmip object exists twice, and the two must not be confused.

A **Definition** is configured intent, declared in TOML. It describes what
should happen and references the module capability needed to realize it. A
Definition does not execute.

An **Instance** is the runtime execution of a Definition, created when the
runtime binds it to loaded module code satisfying the required contracts:

```text
Definition + Module Instance + Validated Contracts + Runtime Context
    = Instance
```

An Instance is active, not a passive record. It is responsible for starting,
running its capability, ending successfully or unsuccessfully, and reporting
its due audit — at start including why it started, during execution when
something meaningful happens, and at completion with the outcome.

**"Artifact" is a collective noun for prose, not a name in code.** This
document says "Artifacts" when it means all of them at once. Type names, TOML
keys and log fields use the concrete concept: `ReceivePortDefinition`,
`ProcessInstance`, `SubscriptionDefinition`. There is no `ArtifactDefinition`
type, and no AD/AI/MD/MI acronyms outside a diagram.

### Identity survives implementation

**Identity belongs to the Definition and its runtime lineage, not to the
module implementation or the transport technology.**

```text
OrdersInbound
    version 1 -> xmip-core-transport-http
    version 2 -> xmip-core-transport-mqtt
```

`OrdersInbound` is the same Receive Location throughout. Newer Instances use
the new module after restart or redeployment. Lineage, audit, retention and
deployment history must therefore never be anchored to the concrete
implementation technology — that is precisely what makes a transport
replaceable.

### Startup

This is the estate's one account of startup; `module-model.md` section 8 and
`terminology.md` point here. ADR-0018 clause 4 decided the nine phases and
which of the two services owns each:

```text
Xmip Service
 1. read-configuration       the node's configuration, whole
 2. build-execution-tree     the Definitions this node is supposed to run
 3. validate-startup         the gate: fail here, before anything starts
 4. plan-host-services       which Host Services, with what character and Modules
 5. start-host-services      register what is missing, start in configured order
Xmip Host Service, each within itself
 6. load-modules             ABI-verified per ADR-0012, eager or delayed per ADR-0025
 7. register-capabilities    Handlers and Extensions into its registries
 8. verify-extensions        verified, not loaded
 9. accept-work              Receive Locations listen or poll, Send
                             Locations ready, Work Processes runnable
```

Phase 3 validates every Definition against the capability contracts it
requires and every reference between Instances, so a configuration error is a
startup failure, not a first-message failure: a Receive Location naming a Send
Port that does not exist is refused before a Stream ever arrives. The phases
are `StartupPhase` in `xmip-core-runtime`
(`module/platform/runtime/src/service.rs`), and `running::Running::start`
runs them (`module/platform/runtime/src/running.rs`): it loads each Module a
node's configuration names once, from what the program starting the node
linked or from its library, and builds what serves every Receive Location,
serving nothing yet.

Phase 9 builds each Location's transport once, and a Receive Location
whose receive waits on a listener — a TCP listener, a datagram socket, a
pipe — binds it then (`transport::Configured::listening`), never on its
first receive (the owner, 2026-11-16, *Bind at open*; ADR-0018, amendment
2026-11-16). So a node listens when its start returns: a caller that
connects at once waits in the listener's backlog and is taken once the
node serves. A port that is taken refuses the start at phase 9, naming the
Location, the address and the port, as every Location that fails to open
does.

Phase 9 completes at activation (ADR-0031, amendment 2026-11-12):
`Running::activate` first keeps the slice the node runs as its active
configuration, the last slice that ran, and then serves until the node
stops. Before phase 1 the node's trust reads its configuration: a
candidate, `node.xmip`, that verifies against the pinned authority, names
the pinned node and carries a serial above the highest seen is pinned as
seen, and the phases, then the program's own steps that can refuse, run
over it as one attempt. A candidate refused by its trust, at any phase or
at any of those steps is never made active and is tried again at the next
start; the node lets the attempt go and runs its active configuration in
the same process, saying so at `<node>/configuration`. Only with no active
configuration that starts is the start refused
(`running::activation::started`). The trust reads `node.xmip` itself and
nothing reads it before, so a candidate absent or unreadable is refused
there like any other, tried again at the next start, while the active
configuration runs; the anchor, the pin and the active configuration are
found from the configuration's place, none from the candidate (ADR-0031,
amendment 2026-11-19).

## 22. The Work Process

An **Work Process** is a Definition started by a Subscription. It is not an
operating-system process, and it is not a human workflow unless that workflow
is represented by Xmip configuration and runtime state.

A Process may validate, promote, assign, transform, execute Extensions, use
other Xmip concepts, publish, send requests, wait for responses, resume,
time out, complete, fail or cancel. **It does not receive external Streams
directly and does not deliver to external targets directly** — those are
Receive and Send concerns.

Assignment belongs to a Work Process alone. Transformation may happen in a Receive
Location or Port, a Process or a Send Port or Location. Section 10 states the same rule from the Send
side.

### Process State belongs to the cluster

**A Process Instance must not use thread, Host Service or node memory as its
source of truth.** Its state is persisted through cluster persistence and
holds what is needed to continue after a wait, a timeout, a host restart, a
node restart, a node failure, a failover or a recovery.

> Execution ownership may move between valid nodes. The state does not move,
> because it already belongs to the cluster.

That is the whole reason a waiting Process is not a long-running thread. A
Process waiting three days for a response occupies no thread and survives
every restart in between.

The last committed turn is the recovery point. Once an interrupted claim
expires, another eligible worker can take the queued Message and continue
with the same Instance, Correlation, values and original deadline. A timer
that expired during downtime is due on recovery. A failed Instance stays
failed until explicitly resumed. Committed publications and their Audit
summaries survive the worker. A call to an external system made before
commit can repeat on retry, so that system needs to handle duplicates.

The Journey links the Message to its route. Its Message references lead to
the Sections and their Streams. A Work Process publication records both
the Message and the Journey of the publishing turn in Instance history.
The outbound Journey names that previous Journey and the Subscription
that matched. Its delivery hop records the Send Port and Send Location.

Completing a Work Process does not finish an outbound Journey. A published
Message remains in its Send Port queue across a crash. A capable sender
resumes the original Journey through a configured Send Location. Recovery
does not run the completed Work Process again to reconstruct that Message.
If a destination received the Message before its acknowledgement was lost,
a retry can reach it again.

**The cluster persistence is the Ledger** (section 3), behind Xmip Storage
(the owner, 2026-10-01, validated part by part with the assistant). A pool
for the Work Process step (section 3) claims a Message destined for one
Work Process. Its state is in the Ledger, never in thread memory, and is
checkpointed at every turn. Waiting releases its thread; a Message of its key
in a Correlation resumes it on any capable node. Assignment belongs to a Work Process alone.
New content is a new Stream, written in chunks, and a new Message
generation. Validation gates stand at its input and output (section 20).
Publishing back goes through routing again, with the chain recorded
(section 9). A Composite response returns through the Receive Port to the
Receive Location holding the call (section 11). The end of every execution
scope is audited with its outcome.

**Built 2026-10-22** (ADR-0066, amendment 2026-10-22). The owner, 2026-10-22:
*I would like a Work Process to be designed in VS Code, but at the end of the
day it is a compiled piece executed when called upon.*

- **Designed, then compiled.** A Work Process is drawn in BPMN 2.0, the
  default design format (`xmip-core-process-bpmn`), in Xmip's own VS Code
  designer, and saved as standard BPMN XML with BPMN DI. It is compiled at
  design time to the one `process::Program` — a graph of typed steps, its
  flows resolved and its subprocesses laid flat — and generated as a Rust
  crate exporting it, built into a library: the Work Process unit, declared
  `capability = "work-process"`, `stages = ["process"]`, `offline = true`.
  A `[[work_processes]]` entry names its flow by `module` and `unit`. The
  node never reads a design.
- **Loaded through the C ABI** (`xmip_module.h` section 13): `declared`, what
  the unit declares — its name, the Correlations it follows, the names
  its decisions read — and `advance`, one turn. A unit compiled from a user's
  design ships apart from Xmip, so a change to a process never rebuilds the
  node.
- **A turn** takes the Instance as the Ledger holds it and one event — a
  Message of its key arrived, the work it asked for done or thrown, its time
  due — and answers the acts the runtime carries out: work on a Message (a
  unit's call, an Assignment, a split), Messages made one, a Message
  published back through routing, how it ended (`process::flow`).
- **The Work Process step** (`xmip-core-runtime`'s `work_step`) claims a
  Message from its Work Process's queue, waits while its Stream does not head
  its sequences, finds its Instance through the Instance Key table — or the
  one it starts — in one `read_instance_for` request selecting the first mapped
  correlation key and reading its record, advances it, carries out its acts, and hands it all on in
  one write (`XmipStorage::turn`): the Message's Journey, the new Messages
  published with their places and Journeys, the Instance, its correlation keys
  set or let go, and, where a timer waits, the Message kept at its place with
  its due time. An Instance is written only over the turn it was read at, so
  two nodes taking a turn of one Instance never both write; the later gives
  its claim back and takes the turn again from the Instance as it now is.
  A correlation key is set in that write only where no other Instance holds
  it, so two first arrivals of one key on any nodes start one Instance.
- **Nothing waits on a thread.** An Instance waiting for a Message is a
  record in the Process Instance table and its keys in the Correlation
  table; one waiting for a time is the due time of the Journey whose turn
  started the timer, taken up by a scan when it is due, on any node.
- **Correlate, Wait, Batch, Debatch.** A start or a receive step names the
  Correlation it takes Messages by: the start initializes it, a later
  step follows it, and the Messages of one key are handed to their Instance
  in the order the Ledger wrote them (section 3, *Sequences*). A Batch
  collects Messages of the key until it has its `most` or its `within` is due
  and makes them one Message, their Sections in order; a Debatch splits the
  current Message by a splitting unit and publishes each part. The
  splitting is placed once, `xmip-core-runtime`'s `split`, which the
  receive's debatching is to call too: a `debatch` unit is fed the bytes a
  chunk at a time, each record written as a Stream of its own as soon as it
  is complete, and once every record is split each is made the next
  generation of the Message split, in inbound order, carrying the values
  that keep them together. All or nothing: every record is still split
  past one refused, every failure gathered (`xcore::Outcomes`), and the
  Debatch throws `record-refused` once, its reason a summary and each
  failed record's position; nothing is published (ADR-0031 and ADR-0013,
  amendments 2026-10-27; open problems 47 and 55).
  On receive, attach `debatch = "Orders"` to one Receive Location or its
  shared Receive Port. This example separates records using a literal pipe.
  The two limits are explicit choices for this example.

  ```toml
  [[xmip_applications.debatches]]
  name = "Orders"
  module = "xmip"
  unit = "Debatch"
  settings = { delimiter = "|", max_records = 500, max_record_bytes = 65536 }
  ```

  A separator can cross chunks. The last record can end at EOF or with a
  separator. Empty input, empty records and exceeded limits fail the batch.
  Use this only when the delimiter cannot occur inside a record. In a
  Work Process the same three settings belong to `xmip:debatch`.
  In persistent mode each child is a temporary Ledger Stream owned by the parent.
  Reading the input in chunks preserves the final count and source order
  without holding all payloads in memory. Whole-input preparation still
  needs the bounded lane. Each child is bounded even on the large lane.
  Validation and routing drop whole-record caches between children.
  Persisted Receive uses the prepare and seal path below. The separate
  `publish_records` operation verifies ownership and commits its ordered
  Publications, queue entries, claims, audit and marker removal in one writer
  stage. It cannot consume Streams reserved by prepare. The node waits for
  durability before acknowledging. Retry uses the same identifiers.
  A Work Process releases markers with its turn. A late discard cannot
  remove a published child.

  Node TOML accepts independent optional booleans under `[tuning]`.

  | Setting | `true` | `false` | Omitted |
  | --- | --- | --- | --- |
  | `debatch_persist` | Stage private Streams in the Ledger | Keep children in memory until the final write | Use memory if the input fits one node chunk, the Location ceiling and half the available batch allowance |
  | `batch_persist` | Use Ledger references for stored members | Cache member Messages during assembly | Release the cache and use Ledger reads once payload and estimated Message and Section metadata exceed one chunk or the available allowance |

  For example, five short delimited records can travel with the final publication
  in one Storage request. A failed validation writes no private child in memory
  mode. Batch preserves the original section order and reuses Stream references.
  On read, the Ledger validates a Message's Section references and Context
  before looking up any Stream. It keeps the first descriptor and a cursor
  into the remaining bytes. For a Batch it revisits the remaining metadata
  one Section at a time, stopping at the first missing Stream. This neither
  reads the Stream payloads nor changes the stored Message format.

  Automatic Combine reserves space in the same node allowance as Debatch
  for each distinct cached Ledger member. A cache hit needs no new reservation.
  If a member would exceed the chunk or available allowance, Combine releases
  the cached prefix and reads remaining members from the Ledger without waiting.
  A failed read releases the reservation as the act exits. Explicit settings
  keep the behavior in the table. Combine releases cached Ledger members
  before constructing the output Message. Inputs created in the current
  turn remain available to later acts.

  Combine transfers its assembled Section vector to the Batch and shares
  the first member's immutable Context. The Ledger reader also keeps the
  decoded Batch vector in place. Assignment shares the same Section list.

  For an in-memory Work Process Debatch, the final write takes each child's
  bytes in order and releases the staging reference as it goes. The write
  still contains all inline children so the turn commits together.
  The Storage writer releases each input chunk and Message after encoding
  its row. A failed decision discards the staged rows together.
  Neither switch disables durable input, Work Process checkpoints or final
  delivery. A Batch waiting across turns still needs its durable member IDs.
  When the sole token waits for a Batch, the compiled Work Process appends
  an accepted member in place. A rejected key leaves the Instance untouched.
  On combination the sole token hands its list to the Combine act. A
  nonempty Batch with only its own timer can do this on timeout as well.
  Empty timeouts and competing timers retain the previous state for rollback.
  Parallel tokens retain their own view until the result arrives.
  Runtime keeps the original checkpoint bytes until the turn succeeds or
  fails. On failure it restores the prior state from those bytes, preserving
  the turn's keys and number. It reuses the buffer for the next checkpoint.
  Storage checks the saved turn without copying the Instance body. Each
  checkpoint still records all waiting member IDs.

  While a compiled Batch is the only waiting step, Runtime leaves the
  previous IDs encoded in the checkpoint. It checks the count and byte
  range before taking the turn. An arrival appends its ID after the saved
  range. Combine reads the saved IDs in order, then the current arrival.
  A partial read can be retried from the same checkpoint. Parallel flows,
  competing timers and loaded units receive the full Instance. Storage
  still reads and writes the complete checkpoint on each turn.

  Runtime transfers ownership of a turn and its inline children through
  the Storage client and server to the writer. Retry uses the same request.
  The writer inspects the prior checkpoint in place and reuses the version
  check's metadata to update the search index. After Storage confirms the
  commit, the live Instance window uses the state from the turn. Rejected
  writes leave that window unchanged.
  The automatic choice uses bytes, so a single long record can warrant Storage.

  A Work Process uses the staged Stream descriptors for both cleanup and
  validation. After a framing error it continues counting records and collecting
  errors without staging further payloads. Receive still checks every contract.
  Only a successful split passes children to the turn.

  After successful framing, a compiled Debatch prepares each child in
  order. It promotes and routes one Message, writes its Message and Journey
  records into the pending turn and releases the live child before the next.
  It retains no child lookup table, arrival list or list of publish acts.
  The flow must accept completion before the plan joins the turn. Storage
  must confirm the turn before the node applies the per-subscription counts
  and payload sizes. Loaded units keep the existing event and act
  forms. Only the leading sequence of publish acts matching the successful
  Debatch results in order belongs to that call. The call itself, extra acts
  and ordinary publications count toward the 10,000-act loop guard.
  Each ordinary Message's table entry records whether it is
  already due for writing. The first write sets its position in the output.
  The turn keeps only the newest 64 output history entries and counts older
  ones. If the turn fails, it discards all output history and retains the
  input and failure. History retention never limits delivery.

  Debatch charges estimated metadata and inline payloads against a shared
  allowance sized to the larger receive budget. An overrun ends the whole
  operation without sending any child. Receive fails its cycle, and the
  transport keeps or redelivers the input. A Work Process gives back its
  claim, waits for the room its split needs and takes the Message again.
  Only a split needing more than the whole allowance fails its Journey.
  Private writes refresh a parent lease.
  During longer validation and routing the worker renews it at progress checks
  after a minute. After five minutes without activity, Storage reclaims expired
  children in passes of at most 64, at most once a second during writes.
  Receive uses the same directory for originals and conversion outputs,
  including single-chunk results. Each append records the next index,
  total length and last progress with the chunk. A final chunk completes
  the Stream record but leaves it private. Conversion writes and streamed
  Debatch passes refresh the private inputs as processing advances.
  Cleanup works from the end, sharing the 64-item budget with private
  children. A late append cannot recreate a missing prefix.

  For a legacy child with a digest-only private marker, retrying the same
  child or submitting `ReceiveInput::Reindex` with its parent Message ID
  and Stream ID can restore the missing directory slot. Storage checks
  the marker, record, chunk and digest and starts a fresh lease. An
  existing Publication or reserved child is left alone. Keys are encrypted
  store lookups by keyed hash. Unknown IDs cannot be recovered by scanning
  the store. A Stream with no private marker must never be deleted by age.

  Upgrade Storage and its clients together before using tracked output.

  Primary maintenance also drives passes when idle, with a witness as
  without one. Standalone embedded stores resume on the next writer
  operation. A late publication missing any child
  fails. See problem 47 for remaining recovery and memory limits.

  Storage keeps ordinary requests in their original frame. For larger staged
  publications it sends ordered groups of children and Stream IDs. Each group
  names the parent, total child count and starting position. Only a complete
  request reaches the writer. Closing a connection mid-request discards the
  incomplete transfer. The private children remain eligible for retry or expiry.
  A lost reply can be retried with the same identifiers and order.

  A network frame holds at most 67,108,864 bytes (about 67.1 MB). This bounds
  one read. There is no longer a four-frame ceiling on the transfer. Legacy
  byte ranges still use a 32-bit length and their reader assembles a complete
  value in memory.

  Persisted Receive first scans delimiter boundaries across chunks and
  Sections to obtain `debatch.count`. This pass collects no record bodies.
  The second pass uses the same scanner and prepares one child at a time
  in the Ledger. It seals the ordered group only after every child passes.
  The writer then releases children in pages, committing queue entries and
  the release cursor together. Readers may see a prefix after sealing.
  A worker advances the queue in order through its own parent. A retry
  after completion leaves later groups alone. An interrupted release is
  finished, to the last child of every sealed parent, as a standalone store
  opens and as a Storage node is promoted, and each page wakes the queues it
  filled. Unsealed preparations expire after inactivity.
  A Batch writer encodes each Section from the original slice. Its audit
  lists each distinct Stream once in first-use order.

  Payload encryption inside Xmip is a configured Preparation Step.
  Process Preparation requires an explicit `encrypt` or `decrypt` direction.
  Batch preserves Section bytes. A delimiter-based Debatch needs visible
  record boundaries, so decrypt a protected envelope before splitting it.
  These choices are independent of node TLS and embedded Storage protection.

  The Ledger writer finishes the publication decision and index changes
  before sealing. It releases the decision's lookup tables, then consumes
  records and index entries in order. The private writer cache uses the
  same configured byte allowance throughout the write. It evicts entries
  as rows arrive. A failed write clears it before the next decision.

  A small write uses one exactly sized allocation for keys and another
  for sealed values. For larger writes the engine consumes a reusable
  page. Without replication the target is 1,048,576 bytes. With replication
  the replay allowance determines when to stream to a file. Page delivery
  then uses the smaller of that allowance and 1,048,576 bytes. Each record
  stays whole, so the final record can take a page over its target.

  All pages belong to one atomic publication. SQLite consumes them in
  one transaction. RocksDB adds them to one native WriteBatch and submits
  it once. A failed producer aborts the transaction before commit. The
  writer responds after the database accepts the write. The existing
  group sync determines when the write is durable and available to replicas.

  Xmip secures traffic between Xmip nodes. External databases manage
  encryption at rest. Connections to them use the encryption supported
  by the database and its driver, according to site policy. Xmip keeps
  record protection for its own embedded RocksDB and SQLite stores.

  Within the replay budget, standbys share the sealed write in memory.
  Two end offsets per change locate its key and sealed value. A deletion
  leaves the value offset unchanged. A deferred write becomes available
  only after sync. A write larger than the transfer budget travels alone.

  When a single write exceeds the replay memory budget the primary
  streams its exact replication frames to a private temporary file.
  Each file has a fresh in-memory key. Each block authenticates its
  position and contains at most 1,048,576 bytes before encryption.
  Standbys read independently in order. Eviction releases the window's
  handle. The operating system removes the file when the last reader
  and the window release it, including on process exit. The file is
  unlinked before use on Unix and deleted on close on Windows.

  During a paged Ledger write, each encrypted page feeds the database
  and the replay file. The file finishes before the transaction commits.
  Failure at either destination aborts the write without advancing the
  replay number. For raw engine changes already committed before replay
  starts, a scratch error is reported and replay retains them in memory.
  An unreadable block stops transmission and
  requires a snapshot if a standby still needs that change. Scratch
  files are transient and play no part in durable recovery.

  The primary groups small replication frames in a buffer of up to
  1,048,576 bytes. When a single change fills that window, it sends the
  key and value directly from the retained write. It counts frames and
  bytes after the turn flushes successfully. The standby checks each
  page's length and offset. For replica writes at least as large as the
  window, it reads each key and value into its own buffer, even if a
  length or field crosses pages. It checks the complete record before
  applying any of its changes. The frame format and replay position
  are unchanged.
  During a full copy the standby clears old records in key order. RocksDB
  and SQLite read only the keys for this step. On the primary, each scan
  ends at 256 entries or as soon as the accumulated key and value sizes
  reach 4,194,304 bytes. The last entry can cross that target. Entries of
  at least 1,048,576 bytes travel separately, directly from the scan.
  The standby reads large snapshot frames one field at a time. An engine
  without these scan optimizations can return one entry per call.
  These transfer sizes leave the configured Batch and Debatch choices intact.

  A standby applying a paged write stays in copying state until the last
  page and the replication position are committed. If interrupted it needs
  a fresh copy before promotion. Upgrade Storage nodes and clients together
  before using these operations.
- **Try and catch.** An error boundary event catches an error of its code
  thrown inside its task or subprocess — by a failed unit call, or an error
  end event — and leads on; one no scope catches fails the Instance. A timer
  boundary event interrupts its task or subprocess once due. Compensation is
  not built: the owner, 2026-10-22, *Compensation can mostly be handled with
  try/catch*.

**Built 2026-11-12:** a Journey published on one node for a Work Process
another runs is taken up there at once, the step waiting on its queues in
Xmip Storage, `[tuning] work_scan` only the bound on one wait (section 10,
corrected 2026-11-12; ADR-0066, amendment 2026-11-12). The same day, a
turn its Instance did not take — waiting for a time, or for work — waits on
that Instance as it read it, and one whose Stream waits behind another of
its sequence on that sequence's head, each taken up the moment another node
moves it (section 10, corrected again 2026-11-12; ADR-0066, second
amendment 2026-11-12).

**Built 2026-11-12, as well:** the step holds no more turns than its Work
pool runs, each Work Process with work its share of them, and reads each
queue a page a round from where its read stands, an entry already in a turn
here or failed moved past (section 3; ADR-0066, third amendment
2026-11-12). A read's place in its queue is the node's convenience, never
the truth: lost on a restart, it costs a read again. A turn that panics
under its claim — in its flow, a unit, a split or the runtime's own acts —
ends its Journey `Failed` with what the panic said, kept in its
Work Process's queue for an operator as an uncaught error is (*Process outcome*),
its claim given back where that cannot be written; one that unwinds before
its claim is let go of and taken up again, and no panic ends the
dispatching. A turn that fails, however it failed, lets go of its place in
its Work Process's sequence where the set's `on_failure` is `skip`, so the
next Message of its key is taken its turn (section 3, *Sequences*).

**Built 2026-11-22: a queue is read once, and what waits behind a
sequence's head is kept by the head** (ADR-0066, amendment 2026-11-22; open
problem 93). Each entry of a Work Process's queue names the places its
Stream holds end to end. The step reads its queue from the start once, then
on from where its reads have gone — what arrived, and the retries due —
never a pass from the start again. Of each sequence the first Message it
meets is taken up; the rest wait, kept in their order behind the head,
never claimed, read or turned, at most a page a sequence, the rest read on
from where the sequence was cut once those are gone. The head is read once,
and again only once it moves — a turn here, a send on this node, or the
watch — when the one now heading it is handed over. A backlog drains at the
pace of its sequences, not of what waits in them: until then every pass
took a turn of every entry, and 10,777 sales orders behind their Receive
Locations' sequences went through at two to four a minute.

**Built 2026-11-13: a Work Process is placed and bound by its stage, and
its library is found from its configuration** (ADR-0056, amendment
2026-11-13). An Application's Work Process requires the process stage
served, and an environment that writes no bindings by hand binds it on
every node present whose roles serve that stage — work-processing,
alone or with the other two — as `[[applications.work_processes]]`, its name and its node
(`configure::placed`, `xcluster::every`); work no node present satisfies
is refused, naming the requirement, every node considered and the work.
Every such node runs it, its turns shared as above. A node starts each
Work Process bound to it as its own `[[work_processes]]` are, its flow its
design's `module` and `unit` (`configure::bind`, the execution tree), so a
node running one declares work-processing. A module holding only Work Process
units is opened where a Work Process the node starts names it and nowhere
else, and a module's `library_path` is read against the folder of the
node's configuration, as every other path it names is
(`runtime::library`). A `library_path` whose last part names the module
rather than a file — no `.dll`, `.so` or `.dylib` — is the library the
node's own system names for it, as `xmip_module.h` section 1 has the host
name it, so one `cluster.xmip` names a unit for Windows and Linux nodes
alike; `process::generate` writes it so (ADR-0025, amendment 2026-11-21). A
unit generated from a design is loaded through the C ABI and turned in the
runtime's own test.

**Built 2026-11-21: a Work Process runs in the System Tests** (ADR-0028 and
ADR-0066, amendments 2026-11-21). The System Tests' cluster hands every sales
order to the Work Process *Order approval*, a design beside its
configuration (`order-approval.bpmn`) that marks the order
`Approval = 'approved'` and publishes it, and a second Subscription takes
it to the ERP. Its unit is the System Tests' example `order_approval`, which
the System Tests' build builds and the run copies beside each node that
opens it.

**Built 2026-11-25: an Instance keeps values of its own, every surface lists
the Instances, and a failed one takes Resume and Dismiss** (ADR-0066,
amendment 2026-11-25; open problems 191 to 194). The owner, 2026-11-25: *A
Work Process is like an Orchestration in BizTalk. So it is aware via
subscriptions, even when running or not.* A design declares the values an
Instance keeps — in BPMN 2.0 its data objects — and a task sets them, each
computed in Xmip's expression language; they outlast every Message it takes,
where the values read from the current Message are replaced by each, and a
decision reads a declared name from the Instance. The Instance keeps its
history of Messages, and the Ledger's Process Instance table is searched by
its Work Process: each node publishes the newest Instances of each
Work Process it runs and the Messages that failed in its queue, and every surface
lists them, running, waiting for a Message of its key until its deadline,
failed with its code and why, dismissed or completed (`xmip_operate.h`
section 29). So a design loops back to its wait, an order delivered in parts
counted against what was ordered until every line is accepted. Since
2026-12-08 every surface heads an Instance by its kind, its Definition's name
and then its identifier — `Work Process Order in parts · 0198…` — with a
tooltip saying each part, the runtime's words (ADR-0066, amendment
2026-12-08; the owner: *They have to have more than a guid as header*). An
Instance keeps when it started and, once completed, failed or dismissed, when
it stopped, and every surface lists the Instances newest started first, a
click on the name, state, started or duration heading sorting them, the
identifier only breaking a tie (ADR-0066, amendment 2026-12-08; the owner:
*The instances, sorted by id does not help*).

**Resuming a Work Process Journey.** Resume clears the failure in the
original queue position. When a refused or panicked arrival left no
failed Instance and has no configured sequence, the same Ledger write
reserves its correlation keys. For an unsequenced arrival, the worker
asks Storage to check those keys and resolve the Instance in one request.
Storage requires both read permissions. It returns the first blocking
queue position or the Instance and any reservations this Journey owns.
The turn still commits under the Journey claim and Instance version
check. Another Message of a reserved key waits for the head to move.
Other customers can go on. The turn releases the
reservations when it commits, even if the Instance then waits. Dismiss
also releases them. A second refusal keeps the reservation for the
operator.

A timer turn can fail before the Instance records the event. In that case
the failed Journey records `work_timer_failed` in the same write. Resume
recognizes this entry or the failed Instance's Due event. It restores
Waiting with the timer due immediately. A restart repeats the deadline
turn without delivering the original Message again.

**Built 2026-12-09: an Instance says its path, and a Receive Location and a
Send Location list Instances** (ADR-0066, amendment 2026-12-09; open
problem 445). The owner, 2026-12-08: *jumps between processes or nodes is
instructive. The number presented now is uninformative*, the number being
an Instance's count of turns. Each step a Message takes is kept as a hop in
the Ledger's Journey Hop table, in the write that takes it: received at a
Receive Location, work-processed by a Work Process, sent through a Send
Location of a Send Port, each naming the node that took it and when. A sent
hop names the Send Location that sent it after any failover, and its Send
Port beside it: failover picks the Location, and the operator asks where it
went. A step taken again, a send retried or a turn after a Retry, is one
hop at its latest. An Instance's path is every hop of each Message its
history names, oldest first, shown by its nodes' names, `RX1 › WP1 › TX3`,
each hop in words in its tooltip: `sent by Billing through BillingHttps on
TX3`. The count of turns stays inside the runtime as its write guard. Each
Message a Receive Location received is an Instance of it, and each Journey
a Send Location sent or tried is an Instance of it, headed by that Location
(the owner: *more like Receive, Send (location) and then guid*), its Send
Port named in its path; every surface chooses Instances by kind
(`xmip_operate.h` sections 28 and 29).

**Built 2026-12-09: an Instance is named by its complete Xmip URI, every
step drillable** (ADR-0066, amendment 2026-12-09). The owner, 2026-12-09:
*A guid does not tell a person what it is. A complete Xmip Uri does,
drillable.* Every surface names an Instance by its URI in the kind-and-name
layout (ADR-0027, amendment 2026-10-06): the cluster, the node that runs its
Definition, a Location's Port, the Definition by its kind and name, then
its identifier —
`xmip:///<cluster>/node/<node>/SendPort/Billing/SendLocation/BillingHttps/Instance/0198…`
— in place of the heading of 2026-12-08. Each step is a link to every
Instance at or beneath it, its tooltip what the step is; a list is named by
its Definition's URI, and each hop of a path by the URI of the Definition
that took it on its node. A received hop names its Receive Port, as a sent
hop its Send Port, so a Location stands beneath its Port.

**Decided, not built:** the `settings` a Work Process gives its unit; unit
calls through the standard units' registry (a node calls none yet, and a call
throws `no-unit`); human tasks (open problem 54).

### Lifecycle monitoring

The Work Process Monitor counts active Instances, including waits and suspension,
and completed Instances over an explicitly chosen historical period, without a
rate denominator. Durable completion history survives cleanup of detailed
Instance records. Conditional turns capture compact lifecycle facts and update
materialized populations atomically; operator reads use those projections rather
than scanning all Instance bodies or counting a bounded recent window. Replicas
of one configured definition share a population and are counted once.
Cluster slicing carries configured Work Process names to Storage/monitoring nodes,
which publish independent `process_populations`. Execution-host availability is
not required to read retained history. Failed Storage reads remain unavailable.

Historical elapsed durations include waits. Expected completion is separate from
a deadline or next timer, and needs comparable versions, the remaining path and
dependencies. Missing historical coverage or prediction evidence is shown as
unavailable. The compiled flow can predict a finish when all remaining flows are
terminal timers, without further work, scopes or external waits. This is conditional
on available execution and Storage; paused execution withdraws its estimate.
The initial implementation and its remaining migration and prediction
work are recorded in [problem 674](../planning/open-problems.md#674-work-process-monitoring-needs-lifecycle-counts-and-a-completion-outlook)
and ADR-0066's amendments of 2026-12-17 and 2026-12-18.

### Stages

A **Stage** is a named phase inside a Process Instance. **Stages are not
required to be linear.** A Process may move forward, wait, resume, branch,
revisit earlier logic, or reach different outcomes depending on the messages,
timeouts and decisions it meets.

### Starting and resuming

> A Subscription decides when work **starts**.
> A Correlation decides when waiting work **resumes**.

A Subscription Instance may correlate an incoming Message to a waiting Process
Instance. Where the correlation and the wait condition both match, Xmip
resumes that Instance from persisted state. What that looks like from the
Message's side — one Instance handling many Messages over time, each still one
immutable Stream — is `module/core/capability/process/doc/process-instances.md`.

### Execution scope

```text
None   Transactional   BusinessProcess
```

`ExecutionScope` describes execution semantics and applies whether the work
happens inside a Process or in a publish/subscribe path. When a scope ends,
Xmip must produce an explicit outcome — a published Message, a sent Message,
completed work, a failure, or placement in the Dead Message Queue. **The end
of an execution scope is always audited.**

### Process outcome

```text
Completed   CompletedWithWarnings   Failed   Canceled   TimedOut   Abandoned
```

**How this relates to `XmipJourneyState` — DRAFTED 2026-10-22, for the owner.**
A Work Process is one step inside a Journey rather than the Journey itself, so the two
vocabularies stay distinct. What is built: an Instance that ends `Completed`
leaves the Journey of its last turn `Completed`; one that ends `Failed` — an error
no scope caught — leaves it `Failed` with the code and why, kept in its
Work Process's queue for an operator's Resume or Dismiss. Since 2026-11-25
that turn writes nothing it made: the Instance is kept as it stood before
it, failed, holding its keys, a Message of its key waiting on it; Resume takes
the turn again from there, and Dismiss ends the Instance with the Journey
(ADR-0066, amendment 2026-11-25). A Journey whose turn only
hands its Message to a waiting Instance is `Completed`; one whose turn starts a
timer is `Waiting` until it is due. `CompletedWithWarnings`, `Canceled`,
`TimedOut` and `Abandoned` are not produced yet.

## 23. Conflicts resolved

Four substantive disagreements existed between the four specifications this
document replaced — `Xmip-Architecture-Specification-v1.0.md` (v1.0 below),
its v1.1 and v1.2, and `Xmip-Architecture-Baseline-Current.md`
(Baseline-Current) — and the accepted ADRs. Recording them because each was
load-bearing, and because a merge that hides them is worse than four
documents that disagree visibly.

**1. Who creates the Message, and when a Journey begins.**
v1.0 said every Stream reaching a Receive Location creates a Journey, Message
and Stream, "even when authentication, authorization, handling, validation or
routing later fails". Baseline-Current reassigned this: the Receive Location
receives, the Receive **Port** creates the Message, and Publication starts the
Journey. ADR-0013 went further: Message creation follows transport
authorization, and Journey creation follows successful Validation.

*Resolved:* Baseline-Current and ADR-0013, which agree. v1.0's rule would mean
Xmip creates a Journey for every unauthenticated connection attempt, which is
both a liability and a denial-of-service surface. Section 4 states the result.

**2. Journey states — two different enums.**
v1.0 named seven operational states; `xmip-core-journey` implements seven
others, and ADR-0013 clause 7 records the code.

*Resolved:* the code. The mapping, and the two that had no equivalent:

| v1.0 | Now | |
| --- | --- | --- |
| Created | — | a Journey exists only after Validation, so there is nothing to be Created in |
| Running | `Active` | |
| Paused | `Suspended` | operator-initiated |
| Waiting | `Waiting` | |
| Dead | `Failed` | |
| Completed | `Completed` | |
| Dismissed | `Dismissed` | added 2026-08-26; see below |
| — | `Recovering` | a Resume in flight, which v1.0 could not express |

`Dismissed` was the loss: Dismiss is a command in section 13, and with no
state to land in, a dismissed Journey could not be told from one that simply
Failed.

***Resolved 2026-08-26: `XmipJourneyState` gains a `Dismissed` terminal variant.***
The ruling and its reasoning are in the ADR-0013 amendment; `is_terminal()` now
covers `Completed`, `Failed` and `Dismissed`. What follows is the evidence that
decided it.

The `_origins` design export defines four runtime lanes — Receive, Process
(optional), Send and **Void** — with four valid flows:

```text
Receive → Send
Receive → Process → Send
Receive → Void
Receive → Process → Void
```

Void is a terminal lane for work that deliberately does not go out. It is
reached from both a processed and an unprocessed Message, and it is not the
failure path — failure is a separate concern in that model, as it is in this
one.

That is the earliest Xmip design, and it had somewhere for a Message to end
without delivery and without failure from the beginning. The distinction was
intended before it was lost, which made this a recovery rather than an
invention.

The lane vocabulary itself is not adopted: Receive, Process and Send are
capabilities in the current model, not lanes, and only Void named something the
model lacked.

**3. What happens when no Subscription matches.**
v1.0 and Baseline-Current both said the Journey becomes Dead with a Routing
cause. ADR-0013 says a Publication produces zero, one or N Journeys, so zero
matches means no Journey exists to become Dead, and the Message goes to the
Dead Message Queue.

*Resolved:* ADR-0013. Baseline-Current had already hedged toward it — "when no
Subscription matches *after a Journey has begun*" — which is a sentence written
by someone noticing the same problem.

**4. One ABI or one per Module.**
Baseline-Current proposed that each extensible Module owns its own ABI rather
than relying on one broad `xmip-abi`. ADR-0012 decided one normative C ABI,
`xmip_module.h`, in `xmip-core-abi`.

*Resolved:* ADR-0012. Per-module ABIs multiply the version-negotiation surface
by the number of Modules, and the compatibility matrix by its square.

**5. Whether the interchange identifier is stable across message generations.**
Not from the four specifications — from the ADRs and the retired glossary, and
found while adding the Actor model.

ADR-0008 says Assignment and Transformation create "a new message form with a
new messageId and the **same** interchangeId". `architecture/glossary.md` said
the opposite: a **child** Interchange with a **new** interchange id, referencing
its parent, so that a Message carries a chain `I1 -> I2 -> I3`.

*Resolved:* ADR-0008, which is Accepted and later. The interchange identifier is
**stable** across every generation descended from one reception. It is a
correlation identifier, not a lineage chain, and generation is tracked by
message id.

That leaves a naming question rather than a modeling one, since "Interchange"
is retired vocabulary. A stable identifier over one reception and all its
descendants is what ADR-0013 calls the **Publication** — one event, one
identity, immutable. Whether the two are the same identifier is undecided and
recorded in `terminology.md`.

Two further differences were vocabulary rather than substance. **Tracking** is
now `xmip-core-audit` for the authoritative record and `xmip-core-retain` for
what it shows — the split survives, the name did not. All Module names in the
source documents predate ADR-0011 and are `xmip-core-*` here.

### From the pre-ADR-0020 architecture documents

Six more disagreements surfaced when those 25 documents were read against each
other and against this one. Four were ruled; two were defects.

**6. Whether "Artifact" is a legal umbrella term.**
`artifact-model.md` mandated `ArtifactDefinition` / `ArtifactInstance` and an
AD/AI/MD/MI acronym convention. `definition-instance-model.md` explicitly
forbade it — *"Xmip shall not use a generic parent term such as Artifact"*.

*Resolved:* by scope rather than by winner. Artifact is a collective noun in
prose and diagrams; code, TOML keys and log fields use the concrete concept.
Section 21 states the rule. Both documents were half right: a document needs a
word for "all of them", and a log field needs to say which one.

**7. Send retry order.**
Section 10 retries the active Send Location and then fails over.
`xmip-send.md` moved to the next Send Location on any error and retried the
whole ordered list once all had failed.

*Resolved:* section 10. Retry the location, then fail over. Failover-first
sends every message through the backup the moment the primary is merely slow,
which converts a latency problem into a routing change and hides the fault.
Endpoint affinity is worth more than shaving one attempt, and a transient blip
is the common case.

**8. Whether one Message may be published more than once.**
Section 9 calls a Publication *"one event, one identity, immutable"*.
`message-runtime-context.md` published a Message repeatedly, each time with
richer context after deserialization, transformation or promotion.

*Resolved:* both, without contradiction. **A re-publication is a new
Publication** — its own event, its own identity, its own immutable record,
carrying more context than the one before. The recursion lives in the sequence
of Publications, not inside any one of them, so *a Journey is a line, not a
tree* still holds. What remains to be named is the link from a Publication to
the one that caused it, which is the same identifier question as conflict 5.
ADR-0013 clause 4b has since named it, a Journey's `previous_journey_id`,
and ADR-0026 its `cause`; telling apart two identical publications within
one Journey is still open.

**9. Process outcome versus Journey state.** The Process outcome of section
22 has six values, `XmipJourneyState` seven, they share two names, and no
document stated the relationship.

*Drafted 2026-10-22, for the owner.* The Process model has since been built
far enough to map: a Process is one step inside a Journey rather than the
Journey itself, so the two vocabularies stay distinct, and section 22,
*Process outcome*, says which Journey state each built Process outcome
leaves. The
ruling is ADR-0013's, next to `Dismissed`, and is still awaited.

**10. Whether SFTP belongs to the FTP family.** `handler-lineage.md` and
`protocol-landscape.md` derived SFTP from FTP; `handler-taxonomy.md` said it
does not.

*Resolved as a defect in the first two.* SFTP is the SSH File Transfer
Protocol. It shares a purpose with FTP and nothing else — not the wire
protocol, not the port, not the security model, not the command set. FTPS is
FTP with TLS and does belong to the family. Grouping SFTP with FTP is the
error that leads to configuration screens with an "FTP mode" dropdown
containing something that is not FTP.

**11. Whether Node.js is a target module technology.** `artifact-model.md` and
`foundations.md` said explicitly not; `feature-folder-convention.md` listed it
among supported languages.

*Resolved as a defect in the third.* Node.js and JavaScript server solutions
are not a target module technology.

### Within this document

**12. Whether the work store is a node's or the cluster's.** Noted
2026-10-01. Section 3 said *a ToDo belongs to one node and is written only by
that node*, *an embedded store is per-node by definition*, and *work does not
move by itself*. Section 22 said *Process State belongs to the cluster*, its
state persisted *through cluster persistence*, and execution ownership *may
move between valid nodes*. Both could not hold: state in a store one node
writes cannot be continued by another node when that node fails.

*Resolved:* the cluster, by the owner, 2026-10-01: *There is nothing local
about either RocksDB or SQLite, they are cluster services running on one or
more nodes*, and *All DB records have to be central and clusterable, if one
node fails another one should be able to pick up*. The ToDo is renamed the
Ledger; every node reaches it through Xmip Storage, the nodes declaring the
Storage role, in front of a database server IT runs or, on a single machine,
an embedded Storage node; and work moves by a time-limited claim in that
database. Section 3 is rewritten accordingly; section 22 stands.

## 24. Governing principles

1. `XmipStream`, `XmipMessage` and `XmipJourney` are immutable, and the context of
   each with it. Only an Assignment or a Transformation makes a new Xmip Stream or
   Xmip Message, and only a Xmip Subscription that matches makes a new Xmip Journey.
   A Prepare makes a new Xmip Stream and keeps the Xmip Message.
2. Receive Locations receive Streams; Receive Ports create Messages;
   Publication offers them; Routing decides where they go; Journeys record them.
3. Failures before Publication are audited receive failures, not Dead Journeys.
4. Transport, Content and Contract are independent concerns.
5. Every Publication is audited.
6. A Publication produces zero, one or N Journeys — one per matched
   Subscription. A Journey is a line, not a tree.
7. Zero matches means the Dead Message Queue, not a failed Journey.
8. Resume continues the same Journey from the failed audited stage.
9. Replay creates a new Journey from an audited historical source, unchanged.
10. Audit uses retention to inspect and replay retained Messages and Streams.
11. Every Xmip artifact is an Actor when it communicates, and every Message has
    one owning Actor at every stage. Actor semantics never erase artifact
    semantics.
12. A security role, an actor capability and a Party are three dimensions, and
    none of them is the others.
13. Xmip owns the public contracts; stakeholders own implementations.
14. Development may be permissive; production is hardened by policy. Neither
    bypasses the security path.
15. Xmip never parses content from an unauthorized sender.

## 25. Design goal

Xmip shall make every Journey understandable, auditable, retryable, replayable
and dismissible, from the first received Stream until completion or intentional
dismissal.

The operational question Xmip must always be able to answer is:

> Show me the Journey.
