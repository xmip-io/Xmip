# Xmip observability model

How Xmip records what it did, and how an operator finds out what is happening
now.

## 1. Five things, and two of them hold payloads

| | Answers | Holds payloads | Module |
| --- | --- | --- | --- |
| **Audit** | what happened, where, by whom, why, when, with what outcome | **yes**, the Message and Stream of an act on a Message | `xmip-core-audit` |
| **Logs** | what Xmip itself did — startup, configuration, hosts, threads, internal decisions | **no** | `xmip-core-observe` |
| **Traces** | where a Message went, with timing, boundaries and correlation | **no** | `xmip-core-observe` |
| **Retention** | the actual Message, its context and history | **yes** | `xmip-core-retain` |
| **Observation** | what is happening right now, and what is unhealthy | no | `xmip-core-observe` |

**Retention and Audit store message content**: retention the actual Message
for inspection and replay, and Audit the Message an act was on and its
Stream's bytes, spelled out as they were, with the Stream's digest so the copy
is verified when read (ADR-0070, amendment 2026-10-09). They are the two that
can hold personal data, secrets in transit, medical records and commercial
terms; retention is controlled separately from the other four.

A correction to earlier vocabulary: `terminology.md` retired "Tracking" in
favor of Audit, which flattened a distinction worth keeping. Tracking's *job* —
holding the real Message for inspection and replay — survives as retention. Only
the word went.

## 2. Audit is cross-cutting, not a stage

### Audit categories

Routing covers Message Subscription definitions and decisions. A
subscription defines a condition and destination. Routing evaluates
the definitions for a Message and can select several destinations.
Event Subscription covers notification filters, delivery and lifecycle.

Other subjects are Message Flow, Work Processes, Storage, Availability,
Security and Administration. Performance can accompany any subject.
Readers use `xmip.category` or the known action family, and include
Performance for `xmip.performance.*` measurements. Unknown actions
remain available without a category filter. Filtering precedes paging
and leaves the original record and chain unchanged.

Event Subscription delivery and closure records report
`xmip.performance.filter_checks_total`, including misses. Compare
successive readings for the same subscription within one node run.
Adding readings double counts earlier checks. This measures evaluations,
not elapsed time or CPU cost.

### Message Subscription versions

At load, each routing node computes a SHA-256 version for each Message
Subscription. It includes the application, ID, destination kind and name,
filter text, required contract, transformation, required capabilities,
large Message support and ordered Send Ports. The filter text is significant.
Capability order, file location, node placement and pause state are excluded.
The version identifies the referenced names, not the contents of other
artifacts. Restoring a definition restores its version. Queue identity and
operator state continue to use the Subscription ID.

The node records `subscription.loaded` for each rule when Audit is available.
Use `subscription_set_version` to find the ordered set of rules in effect,
including when a Message went to the DMQ. Load, pause and resume records
carry `subscription` and `subscription_version`. Publication and successful
DMQ replay store `subscription_versions` alongside `subscriptions` in
Journey order, repeating each rule for every destination it reached.
Replay uses the rules loaded at replay time. The Ledger keeps those fields
in the same write as the decision. Versioned Message Flow records also
appear under Routing.

For a Work Process turn with program Audit enabled, the node prepares one
`subscription.routed` summary per matched rule. Each carries the instance
and picked-up and held counts. Memory used for summaries follows the number
of matched rules. Storage commits those records to the Ledger's pending
Audit queue in the same transaction as the Instance, Journeys and claim.
A stale or failed turn leaves no summary. After a crash the Storage Audit
keeper can move the records to the Audit database once by Audit ID.

Storage also queues delivery to the originating node's program sink in
that transaction. The queue belongs to the full node location, including
the cluster. Each node drains its own queue when it starts and after a
turn publishes summaries. A failed delivery stays pending and is retried
even when the Work Process is idle. Moving a record to the Audit database
does not remove the pending delivery.

The sink receives the original ID, time, origin and properties. After a
restart or an uncertain write, a readable sink such as the Audit file is
checked by ID before appending. A write-only sink can see that ID again
if the write succeeded and its acknowledgement was lost. Consumers that
require a single effect must deduplicate by Audit ID. A fallback log entry
during a configured sink outage does not acknowledge the pending delivery.
Only turns committed with the delivery queue in place can be recovered
this way. Older records without a version remain unchanged.

### Audit coverage

Every architectural action is auditable: Receive, Prepare, Contract resolution,
validation, Path execution, Promotion, Demotion, Routing, Assignment,
Transformation, Process, Send, authentication, authorization, resilience,
persistence, observation, reporting and external Event delivery.

**Audit is not placed before or after the execution chain. It is available
throughout it.**

The record model — the two lifecycle shapes, severity independent of phase,
the policy hierarchy in which the most specific configured level wins, and
the persistent audit directive a Definition carries onto every descendant
Message — is `xmip-core-audit`'s, and is written beside it:
`module/core/operation/audit/doc/audit-record.md`. Two things are not policy:
failures are always audited, and failure records are always persisted.

## 3. Audit must outlive what produced it

```text
Hosts are perishable.
System Processes are perishable.
Threads and tasks are perishable.
Artifact Instances and Module Instances are perishable.
```

Therefore **durable audit persistence is the historical truth** — not host
memory, process memory, thread state or instance state. An audit record must
outlive the runtime entity that produced it, and must carry enough context to
reconstruct where, what, why, when and the outcome once that entity is gone.

Each audit event should carry, where applicable: host; System Process; thread or
task; Artifact Definition and Instance; Module Definition and Instance; Message
Contract; CorrelationId; SubCorrelationId and its parent; Message identity;
error identity; event name; purpose; node or address; **Service Identity**;
start and end time; outcome.

Failure audit must include what went wrong — **without putting payloads into
Logs or Traces.** If content must be preserved, it belongs in retention.

## 4. Correlation

**Every accepted Message receives a CorrelationId**, stable for the whole of
that Message's travel through Xmip. **No Message runtime action occurs without a
correlation footprint.**

A rejected Stream is audited but creates no owned Message, and therefore no
CorrelationId. That asymmetry is deliberate and matches ADR-0013: Accept means
Xmip takes ownership and creates a Message; Reject means it does not.

**SubCorrelationIds** form a hierarchy beneath the CorrelationId for significant
activities: receive accept, publish and subscribe, Assignment, Transformation,
Process execution, Send execution, Artifact Instance execution, Module Instance
interaction.

## 5. Performance

**Audit must not become the execution bottleneck.** How `xmip-core-audit`
stays off the path — the envelope, the channel, what happens when capacity is
exhausted and which conditions are never suppressible — is
`module/core/operation/audit/doc/audit-record.md`, *Performance*.
That design is [decided, not built](estate-map.md#bounded-audit-channel): a program
records synchronously into its `audit.toml` today
([built, in the assembled service](estate-map.md#program-audit)), and writing that
through Xmip Storage is [decided, not built](estate-map.md#audit-through-storage). The
Ledger's own audit is written there with what it audits, and moved to the audit
database beside the path
([built, in the assembled service](estate-map.md#audit-keeper)).

### Comparing development builds and installations (proposed)

Use the existing `AuditSink` interface for selectable destinations such
as standard output (`stdout`), a file or a database. Keep the choice in
TOML. A command streaming Audit to stdout should reserve it for records,
send diagnostics to stderr and report a broken pipe. A successful pipe
write alone cannot establish durable retention. Preserve required audit
records and the fallback in ADR-0062. Test slow and disconnected consumers.

Correlate Audit outcomes with separate resource samples by run and
execution. Retain the revision and module pins, workload and input sizes,
configuration fingerprint, engine and version, hardware, OS, concurrency,
warm-up and background load. Record the Audit destination and its cost.
Compare repeated runs against a known revision on the same host first.
Report sample count, spread and changes in throughput, latency, failures,
processor time, disk waits and peak resident memory. Separate installations
and configurations in the results. Keep comparisons local and usable
offline. Exclude payloads, secrets and identifying fields from summaries.

## 6. Observation

`xmip-core-observe` produces near-real-time, navigable traffic and health data
for the whole installation, navigable down the scope tree in section 7 —
installation, Cluster, Node, Host Service, and the Receive Locations, Work
Processes and Send Locations beneath it.

**Party and Endpoint are a second axis, not levels in that tree.** A Party is
reachable through many Endpoints on many Nodes, so it filters across the tree
rather than sitting in it, and observation is navigable both ways (ADR-0027
clause 4).

Monitor and the PowerShell prompt compare consecutive publications by node.
The optional `publisher_started_ns` value identifies a lifetime of the node's
counters. A change of publisher, an observed gap or a falling counter makes
the affected rate unavailable until two comparable readings exist. A cluster
failure rate compares the contributing nodes before summing. A visible gap also interrupts
rates from legacy publishers.
Without a start time, a restart between observations with higher counters
is indistinguishable from ongoing traffic.

A Send Port publishes `retrying` as its current queue depth. A repeated
delivery pass with a Location outcome increments `retry_attempts` once.
Acceptance by the destination also increments `retry_successes`. A first
pass, an untried claim and immediate failover within a pass do not add
retries. Monitor displays both event rates with the measured time unit.
`retry_oldest_ms` measures the longest current backoff from its start,
not the age of the Message. The runtime keeps only local active timers.
If the timers do not account for the queue depth, for example after a
restart, the age is unavailable. Neither a storage scan nor a change to
the stored Journey is required.

Topology message links follow explicit destination bindings, including direct
Receive-to-Send routing. Roles do not establish possible routes. A configured
link remains visible when idle. Its Journey rate and attributed payload-byte
rate are measured over the publisher's observation window; an unavailable
measurement stays unavailable. Storage operations are not Journey counts.
The shared runtime chooses the displayed time denominator from milliseconds
through years, including seconds, scaling the value with it. Months and years
are mean durations, not calendar counts or forecasts (ADR-0052, 2026-12-16).

Health is a **mood**, not a color (ADR-0041): it names what a human gets out of
a thread, process, node or cluster — the resource under load, not the machine —
and tells an operator what to do when results are not flowing. A surface paints
it. The **leaf** moods, worsening:

```text
Fine       results flowing, at ease
Paused     a deliberate hold — an operator is working on it
Working    handling the load
Stressed   strained — change the load
Exhausted  spent — replace the hardware
Done       blocked or failed — the pain (a cert, a password, a folder)
```

A scope an operator has paused is in the `Paused` state, not `Stressed`: holding a
Location down deliberately is not strain. The mood is a state the scope is in, not
the scope itself.

**A leaf's mood does not propagate.** In a perfect world everything is `Fine`;
the moment anything below is not, the parent is displeased and reports the rollup
mood **`Holding`** — drill in. So a parent is only ever `Fine` or `Holding`; the
leaf carries the real mood, and an operator drills down through the `Holding`
scopes to the one that is costing them. `Fine` up the tree still means every leaf
beneath is `Fine`. Every mood drills down to the evidence behind it. The color
a mood is painted is the surface's, not the model's; the GUIs' mapping is
recorded in ADR-0041 and lives with `xmip-core-gui`.

**Observation is deliberately near-real-time, not synchronous.** Receive,
Process and Send execution must never wait for it. It consumes lightweight
measurements, snapshots and persisted outcomes asynchronously — the same
reasoning as ADR-0014 clause 4 and the same reasoning as the audit channel: the
thing that watches must not be able to stop the thing it watches.

> Find the Done so it can be solved. Find the Stressed so it can be corrected
> before it becomes Done.

**What an operator's own monitoring sees.** An installation already has a
monitoring system, and Xmip reaches it rather than asking to replace it.
`xmip-core-observe` names the figures once — a scope's mood by its rank
with its word beside it, its severity, and each counted kind over its
window — and each exporter is a technology beneath it that writes those
figures in its own format: `otlp`, OpenTelemetry metrics pushed to a
collector over OTLP/HTTP, and `prometheus`, a scrape endpoint in the text
exposition format. Neither keeps a list of its own, so the two cannot tell
an operator different things. Both take each snapshot the node publishes
as the shared handle it publishes, which costs the node a lock and nothing
else; the OTLP exporter sends on every change from a thread of its own, and
a scrape renders the last snapshot at the moment it arrives. They are as
near real time as publication is: a figure reaches them when the node
publishes it. The operating system's log is not an exporter — it is
audit's (section 9) — and OTLP carries metrics, not traces, until
observation holds the correlation a trace is made of (section 4). Both
exporters are written, and `xmip-service` links neither yet.

`xmip-core-report` is the historical counterpart: observation answers *what is
happening*, reporting answers *what happened over a period*.

## 7. Addressing: naming a thing across the estate

Correlation (section 4) answers *which Message*. It does not answer *which
component*, and six subsystems need that second answer: logs, traces, metrics,
retention, operations and reports all have to name the thing they are about, and
policy has to be scoped to it.

The scope hierarchy is one tree, and it is the **execution tree** the Xmip
Service already builds and validates at startup under ADR-0018:

```text
installation → cluster → node → host service → receive location
                                             │ work process
                                             └ send location
```

Effective policy resolves down that path, most specific winning — which is the
same resolution the audit directive already uses in section 2, stated once here
so that metrics, tracing and retention can use it too rather than each inventing
a scope of its own.

**One tree, the one in code.** A Module is loaded *into* a Host Service and
an action happens *in* a Location or a Process, so neither is a level of
containment in its own right; and Parties and Endpoints are the second axis
of section 6 (ADR-0027 clause 4).

**The written form is a Xmip URI**, RFC 3986 compliant:

```text
xmip://[userinfo@][host][:port]/path?query#fragment
```

with two defaults that make the common case short:

- **Omitted userinfo** means the caller's identity.
- **Omitted host** means estate-wide rather than a particular node.

So `xmip:///transport/ftp?phase=receive` addresses the FTP transport across
every node, as whoever is asking.

Two things this is not. It is **not a transport** — nothing is sent to a
`xmip://` address, and it does not compete with the operate plane's gRPC.
And it is **not a replacement for trace context**: a Trace carries standard
correlation identifiers, and the URI names the component the span belongs to.
They answer different halves of the same question.

**A reading names its artifact by kind and name** (ADR-0027, amendment
2026-10-06): *from an operator view the technology is not important, it is
what is failing*. Beneath the cluster, and beneath a node where one is named,
two segments name an artifact, its kind and then its name:

```text
xmip:///<cluster>[/node/<node>]/ReceivePort/<name>/ReceiveLocation/<name>
xmip:///<cluster>[/node/<node>]/WorkProcess/<name>
xmip:///<cluster>[/node/<node>]/SendPortGroup/<name>
xmip:///<cluster>[/node/<node>]/SendPort/<name>/SendLocation/<name>
```

Without the node it is that artifact on every node of the cluster running
it. A Port contains its Locations and is a level; a Send Port Group stands
beside its Send Ports, a fan-out and not containment; a Party is never a
segment, and a reading shows the configured Party involved on its face or in
a tooltip. Each name is percent-encoded and read decoded, a Subscription
stands at `…/Subscription/<name>` beside the Work Processes, and a scope's
stage is its kind's (ADR-0027, amendment 2026-12-09). It replaced the stage
segments a node wrote until 2026-12-09, `…/receive/<Location>`,
`…/send/<Location>` and `…/process/<name>`
([built, in the assembled service](estate-map.md#artifact-scope)).

## 8. Reports

Every Operations view uses the currently selected loaded cluster as its context
(ADR-0052, amendment 2026-12-16). Configuration comes from its associated file,
observations from its publication, and Audit from its authenticated Operations
connection. Missing data is reported; another cluster or the local host is not
substituted. The node confines Audit queries and record lookups to its declared
cluster and applies its Operator permission gate. Late answers from a cluster
left behind are discarded.

`xmip-core-report` answers *what happened over a period* and *what an
installation shows*: every Report in one list, on every surface, each
derived from configuration and records, never authored by hand (ADR-0072,
amendment 2026-11-10). A Report presents existing data; a Quest probes for
data to present in a Report (the owner, 2026-11-07; `doc/terminology.md`,
*Report and Quest*). Each entry says which it is: a **Report**, presenting
data that already exists — the Audit and the Dead Message Queue (DMQ)
among them — or
a **Probing report**, presenting what a Quest probes first, with how long
its last probe took. An entry not built yet is listed and says *not yet
available*. Two are mandatory, because a security review board and an
auditor need them before they know to ask: the Firewall & Proxy Report and
the Security Report, identity and isolation (ADR-0022 clause 5), both in
the list on every installation. The Firewall & Proxy Report presents what
the Firewall & Proxy Quest finds: each crossing every node makes or
accepts, open or blocked, by the firewall its cluster's file names in
`[environment] firewall`, by the proxy settings it names in
`[environment] proxy` and each node's `[proxy]`, or by both, and why; what
the nodes attempted across it as they publish it (`[[crossings]]` in a
publication, counted at the transport and carried in Xmip Storage's
`crossing` table); and, for one crossing opened in full through a proxy,
the far end's certificate probed through it. Each row is blocked by
firewall and proxy, blocked by firewall, blocked by proxy, refused, open
or not declared (ADR-0028 and ADR-0072, amendments 2026-12-08 and
2026-12-10; ADR-0079;
[built, not in the assembled service](estate-map.md#firewall-proxy-quest)).
The Security Report reads a cluster's file whole, as the Resilience and
Dependency Reports do (ADR-0072 and ADR-0022, amendments 2026-12-09;
[built, not in the assembled service](estate-map.md#cluster-quests)).
Which Reports there are, which are available, and how each is derived, is
`module/core/operation/report/doc/reports.md`. Those whose data no view
presents — Parties, Expiring certificates and secrets, Throughput and
latency, and Capacity — are read by section 25 itself, each a module of
its own beneath `xmip-core-report` (ADR-0072, amendment 2026-12-09;
[built, not in the assembled service](estate-map.md#reports-read)). Every
Quest probes an installation handed to it and changes nothing; the first is
the Regulation Quest, its regulation a parameter — GDPR, PDL, the CLOUD
Act, e-Evidence, the Data Act and the AI Act (amendment 2026-12-08); the
foreign laws that reach what a provider holds, NIS2, DORA, eIDAS, EHDS,
EUCI, Säkerhetsskyddslagen, KSF and Bokföringslagen (amendment
2026-12-09), each a module of its own — and
the Regulation Report presents what it probes: evidence and gaps per
requirement, never a verdict (ADR-0072;
[built, not in the assembled service](estate-map.md#regulation-quest)).

## 9. Ownership

`xmip-core-audit` owns the audit record model, lifecycle phases, severity,
policy definition and resolution, envelopes, buffering and back-pressure,
persistence contracts, and query contracts.

**Every other Module reports its action lifecycle and outcome through the
`xmip-core-audit` public contract.** No Module invents its own audit model or
its own audit persistence — the moment two exist, no query can answer a question
that spans both.

**Nor does any Xmip program** (ADR-0062). The web and desktop monitors, the
command line, both PowerShell modules, the System Tests' processes, the
language server and the estate's own tooling record what they start and stop,
every act an operator takes through them and every failure, through the same
capability — a .NET program and PowerShell through the runtime's library. When
audit cannot persist a record, the capability writes it to the operating
system's log instead: the Windows Event Log, the journal or syslog, the
unified log. Which sink and which log, the capability does not know: each
is a technology of it, and the program that runs hands them in as it
starts (ADR-0062, amendment 2026-11-16). A failure is never only on a
screen.

## 10. The invariant

> Every Xmip action is auditable. What is recorded is determined by the
> effective policy, from Xmip scope down to the individual action, lifecycle
> phase and severity. Failures are always recorded.

Xmip audit must be able to reconstruct what happened, where, by whom, why,
whether it succeeded, and what went wrong when it did not — which is what
banking, aviation, energy, government and defense require before they will run
anything at all.
