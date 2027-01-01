# ADR-0072: A Quest probes, and the regulation is a parameter

- Status: Accepted
- Accepted: 2026-11-08, the owner, in the words quoted below
- Date: 2026-11-08
- Related: ADR-0068 (every dependency is a trait, handed in), ADR-0040
  (Xmip retains and archives, it does not delete), ADR-0062 (every Xmip
  tool audits), ADR-0063 (Xmip encrypts its own traffic and its own
  storage), ADR-0070 (an audit record holds what it audits), ADR-0014 (the
  operator surfaces), ADR-0064 (the integration, amendment 2026-11-11),
  `doc/terminology.md` *Report and Quest*, `observability-model.md`
  section 8

## In brief

- Theme: Operating Xmip
- Subject: What a Quest is, and how the Regulation Report presents what the Regulation Quest finds: a regulation's evidence and gaps
- Name: A Quest probes, and the regulation is a parameter
- Order: 22
- Concepts: Quest; the Regulation Quest; regulation; requirement; evidence; gap; GDPR; erasure, of the identity; every Report in one list; the Dependency Quest; PDL; the CLOUD Act; e-Evidence; the Data Act; the AI Act; exposure, never a verdict; a Report the runtime reads; one shape for every opened Report; the foreign laws that reach what a provider holds; NIS2; DORA; eIDAS; EHDS; EUCI; Säkerhetsskyddslagen; KSF; Bokföringslagen; each regulation a module of its own; safeguards written once; the Resilience Report, a single point of failure; the Dependency Report; a cluster's file read whole; the Firewall & Proxy Report; cause

**A Quest probes an installation handed to it and returns what it found,
the data a Report presents; it changes nothing it probes. The first is the
Regulation Quest: one Quest, the regulation its parameter, the set of
regulations open to any module. For each of a regulation's requirements,
citing its article, it shows evidence, a gap or not applicable, what is
behind it, and the actions that close a gap, which the operator applies. It
reads at three levels — the regulation with its tally, a row per
requirement, one requirement in full — and never judges whether an
installation meets the regulation. GDPR is the first regulation; PDL, the
CLOUD Act, e-Evidence, the Data Act and the AI Act follow, the three that
reach or shield what Xmip keeps probing its exposure, never a verdict
(amendment 2026-12-08). Seventeen more follow, the foreign laws that reach
what a provider holds first, each regulation a module of its own that
`xmip-core-operate` composes (amendment 2026-12-09). The
Dependency Quest shows how things are connected within Xmip, at three
levels too: only integrations work or not, never the installation, and
every gap is reported with the action that closes it (amendment 2026-11-11;
decided, not built).**

## Context

`doc/terminology.md`, *Report and Quest*: *A Report presents existing data,
a Quest probes for data to present in a Report* (the owner, 2026-11-07),
and the Quests the owner named on 2026-11-05 — *Security, Sanity,
Performance, Redundancy, Fail Over, Size, Compile Time and Firewall* —
none designed. `xmip-core-report` was a stub of 49 lines: a
`ReportRecord` and a `ReportDataSink`. `observability-model.md` section 8:
reports are *derived from configuration and records, never authored by
hand*.

The owner agreed the Regulation Quest on 2026-11-08: one Quest whose
regulation is a parameter — GDPR, the patient data law, the Cyber
Resilience Act, NIS2, the AI Act — a module able to add one; for each of a
regulation's requirements it probes, shows the evidence or the gap, and
offers the actions that close a gap; *the operator applies an action; the
Quest never applies one*; it presents evidence and gaps and never says
that an installation meets the regulation, *compliance is the customer's
legal judgment*. The terminology row left its form open; the owner agreed
the form the same day, in three levels:

1. a regulation, with a tally of evidence, gaps and not applicable;
2. its requirements, one row each, with its state;
3. one requirement, with the Locations, Streams and settings behind it
   and the actions that close it.

Being the first Quest, it defines the seam every later Quest uses.

## Decision

1. **A Quest is a trait.** `report::quest::Quest` has a name and one act,
   `probe(&dyn Installation) -> Found`, its associated type what it found.
   A Quest reads; it applies nothing.
2. **What a Quest probes is handed in.** `Installation` is a trait
   (ADR-0068): the node's configuration as `xmip-core-configure` reads it
   (`XmipConfigurationDocument`, the one model of it), and the two facts
   another capability owns — `wire`, what a Location's technology declares
   of its wire (encrypted, plain or undeclared), and `at_rest`, how a data
   domain is kept at rest (sealed on the node's embedded Storage node, on a
   database server IT runs, or on the Storage nodes the node lists). Whoever
   composes implements it; a Quest never reads a file or looks a technology
   up by its name. A later Quest adds what it probes to the trait, with a
   default for the Quests it does not concern.
3. **One Regulation Quest; the regulation is a parameter.**
   `RegulationQuest::of(&Regulations, name)` takes the regulation by the
   name an operator gives, and refuses one not held in words naming those
   that are.
4. **The regulations are open.** `Regulation` (its name, its title, its
   requirements in order) and `Requirement` (its name, its citation, its
   probe) are traits. `Regulations::standard()` holds Xmip's own; a module
   adds its regulation with `Regulations::with`, refused where one of its
   name is held. Nothing in the set is a closed list. (Since the amendment
   of 2026-12-09 Xmip's own are modules too, each handed in the same way,
   and `Regulations::standard()` is gone.)
5. **A requirement's state is Xmip's own fixed answer:** `Evidence`, `Gap`
   or `NotApplicable`, a closed enum. A `Finding` holds the state, what it
   says in words, what is `Behind` it — a Location by side and name, a
   Stream by its identifier, a setting by its key and value — and the
   `Action`s that close it. Only a gap carries actions, at least one: a
   change to the configuration (`Configure`, the setting and what to make
   it say), or something done outside Xmip by whoever owns it (`Outside`);
   a third kind, saying that what would close it is not yet available in
   Xmip, is gone (amendment 2026-12-09).
6. **Three levels.** What the Quest returns, `Probed`, is the first level:
   the regulation's name and title and its `Tally`. `rows()` is the second,
   a `Row` per requirement with its citation and state. `requirement(name)`
   is the third, the `Found` requirement with its finding in full.
7. **Where a regulation's requirements come from.** From the regulation's
   own text: each requirement cites the article it rests on, checked
   against the published text, and its probe reads only what the
   installation can answer. A requirement Xmip does not close itself is
   shown as a gap whose action says what closes it outside Xmip today
   (amendment 2026-12-09), never left out and never answered by guess.
8. **No verdict.** No name, finding or action says the installation meets,
   satisfies or is approved under a regulation; a test holds every word
   the GDPR Quest says to it.

### GDPR, the first regulation

Regulation (EU) 2016/679, nine requirements, each probed in what a node's
configuration can say today:

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Data minimization in logs and traces | Article 5(1)(c) and Article 25(1) | A gap: masking personal data in logs and traces is not yet available in Xmip. |
| Storage limitation | Article 5(1)(e) | A gap: a node reads no retention window — retention and archiving are built and not in the node (`estate-map.md`, `retention-archiving`) — so its configuration says nothing of how long what Xmip keeps is kept; a retention window on a node is not yet available in Xmip. |
| Accountability: the audit | Article 5(2) | Evidence: every Xmip program records through `xmip-core-audit`, each record chained to the one before it (ADR-0062, ADR-0070); behind it `[audit] storage` where the node names it. |
| Right of access | Article 15 | A gap: finding one data subject's personal data is not yet available in Xmip. |
| Right to erasure | Article 17 | A gap: erasure per data subject is not yet available in Xmip. What erases is decided below, *Erasure is of the identity*. |
| Records of processing activities | Article 30 | A gap: declaring the flows that carry personal data is not yet available in Xmip. |
| Encryption at rest | Article 32(1)(a) | Evidence where every domain this node keeps is sealed on its embedded Storage node, behind it `[store] key_store`; a gap closed outside Xmip where a domain is on a database server IT runs, whose encryption at rest is IT's (ADR-0063, amendment 2026-10-01); not applicable where the Storage nodes the node lists keep everything. |
| Encryption in transit | Article 32(1)(a) | Per Receive and Send Location: evidence where every technology declares its wire encrypted; a gap where one is plain, closed by entering the Location as its technology encrypts, or undeclared, closed by a declaration not yet available in Xmip; not applicable with no Location. |
| Transfers outside the European Union | Chapter V, Articles 44 and 48 | A gap: probing transfers of personal data outside the European Union is not yet available in Xmip. Article 48, a third country's order to transfer or disclose recognized only under an international agreement, cited since the amendment of 2026-12-08. |

### Erasure is of the identity

Decided by the owner, 2026-11-08: *A person's data does not necessarily
have to be erased. The person's identity regarding the data has. The
actual data will be deleted when retention occurs.*

- **What is erased is the identity, irreversibly.** The data stays until
  retention removes it (ADR-0040). Pseudonymized data is still personal
  data (GDPR, recital 26), so a link that a table or a key could restore
  does not erase.
- **Per-subject keys.** The fields that identify a person are sealed under
  a key of that person's alone; erasing the person deletes the key, and the
  identity is unreadable everywhere it was written — Storage, standbys and
  archive alike. No record is rewritten, so ADR-0040 holds and the audit
  chain (ADR-0070) stays whole.
- **A Stream declares its identifying fields**, as Promote declares what it
  reads; Xmip seals what is declared.
- Not built. Until it is, the Quest finds Article 17 a gap.

## Open

1. **A transport declaring its wire.** `transport::Configured` declares a
   technology's schemes and settings, and nothing of whether its wire is
   encrypted; until it does, whoever composes an `Installation` can only
   answer `Undeclared`, and every Location is a gap. A declaration beside
   `SCHEMES` — whether an address and its settings encrypt, as `waits`
   answers whether a Receive Location waits — follows.

## Consequences

- Built, 2026-11-08, in `xmip-core-report`: `quest.rs` (`Quest`,
  `Installation`, `Wire`, `AtRest`), `finding.rs` (`State`, `Finding`,
  `Behind`, `Action`), `regulation.rs` (`Regulation`, `Requirement`,
  `Regulations`, `RegulationQuest`, `Probed`, `Tally`, `Row`, `Found`) and
  `gdpr.rs`, tested for every state. `xmip-core-report` depends on
  `xmip-core-configure`, and `StoreConfiguration::key_store` there is the
  one place the key store a node names, or the platform's, is read.
- Built by the amendment of 2026-11-10: the surfaces, in their order — the
  C ABI, the command line, PowerShell and the GUI (ADR-0014) — and the
  composer that implements `Installation` from a configuration file. Built
  by the amendment of 2026-12-08: the patient data law, PDL, and the AI
  Act, with the CLOUD Act, e-Evidence and the Data Act, each a `Regulation`
  of its own. Not built, and following: the composer from a running node;
  NIS2; and the Cyber Resilience Act, which binds Xmip as a product rather
  than an installation, problem 453's.
- `estate-map.md`, `regulation-quest`, says what is built.

## Provenance

The owner's, 2026-11-08: one Regulation Quest with the regulation a
parameter, the five regulations named, a module adding one, the open set
as a trait; evidence, gap or not applicable per requirement, the actions
that close a gap, applied by the operator and never by the Quest; no word
saying compliant, conformant or certified; the three levels; GDPR first,
probing retention, encryption at rest, the Locations' wire and the audit,
and the five requirements Xmip cannot support reported as gaps *not yet
available in Xmip*; erasure of the identity, the data left to retention,
and per-subject keys deleted to erase it ("Go with 1"). The trait shapes, the `Installation` seam, the
`Outside` action for a database server IT runs, the requirement names and
the article each cites were drafted by the assistant and are the owner's
to change.

## Amendment, 2026-11-10: every Report in one list, saying whether it is quick or a Quest probes first

The owner asked, 2026-11-10: *And where were the Reports? They should have
been there, with a little icon saying if they were presenting existing data
or probing for data.* And: *I want a list of reports, Firewall and what
not, Quest. I just want the user to know that a report may go quicker than
a report based on quests*; *A firewall report might be a quest. A report on
actual critical, error, warnings and what not might be actual Audit data
and quicker*; and, the list below put to him, *Agreed, go ahead.*

1. **One list of every Report.** `xmip-core-report` keeps it, `Reports` in
   `catalog.rs`: Xmip's own in `Reports::standard()`, and a module adds a
   Report or a Quest with `Reports::with`, as it adds a regulation. Every
   surface shows the same list through `xmip_operate.h` section 25,
   `xmip_report_v1`, and keeps no list of its own: the C ABI, the command
   line, PowerShell and the GUI, in that order (ADR-0014).
2. **Its kind follows from what an entry holds.** A `Report` holds `Data`:
   `Data::Existing`, data that already exists, makes it `Kind::ExistingData`,
   named *Report*, *Presents data that already exists*; `Data::Quest`, what
   a Quest probes first, makes it `Kind::Quest`, named *Probing report*,
   *Presents what a Quest probes first*. No entry declares a kind of its own
   and nothing reads one from a name. The kinds are Xmip's own fixed
   answer, a closed enum, numbered as `XmipReportKind`. A surface that draws
   shows each entry's kind as a plain icon alone, its name the icon's
   accessible name and hover text, and its legend the icon beside the name:
   a page for a Report, the page under a magnifying glass for a Probing
   report. A text surface shows the name (amendment 2026-11-12).
3. **Not yet available.** An entry not built yet holds `Data::Existing(None)`
   or `Data::Quest(None)`. It is listed, says *not yet available*, and has
   nothing to open.
4. **The time to expect.** A Quest's entry shows how long its last probe
   took. The runtime times each probe and records it through the one audit
   writer as `quest.probe` (Finished, Information; properties `report`,
   `parameter`, `node`, `took_ms`), and the list reads the newest such record
   of each Report back through the audit's one query. No second store keeps
   it. An entry never probed says *not probed yet*. Where the audit cannot
   be read, every Report is listed all the same, each Quest's entry says
   *last probe could not be read*, and the list says why.
5. **Opening.** A quick entry is opened at the reader that already presents
   it, named by its entrypoint (`read_by`), never by a second reader; each
   surface opens it at its own command for that reader. A Quest's entry
   names its parameter and its choices, what a row of its second level is
   called, and its levels; opening it probes and answers them. The
   Regulation Report's are this record's three, its parameter the
   regulation and its row a requirement. A Quest a module adds is held as a
   `Probe` and opened through the same answer, which says what a row is
   called and holds a title, a tally of each state's count, rows and one
   row in full only where the Quest answers them. A Report that cannot be
   opened — none of that name, not yet available, quick, or given a
   parameter it does not take — is refused before anything is read, and the
   runtime finds the one Report a surface names, for the list as for an
   open, in one sentence.
6. **Probing is a read.** A Quest reads what it probes and changes nothing
   (clause 1), so every role may list and probe, an Observer included.
   Applying an action stays the Operator's.
7. **A node's build only.** `xmip-core-report` reads a configuration
   through `xmip-core-configure`, which only a node's build of the runtime
   links; a remote build, the phone's, has no section 25, and a surface says
   so in words.

| Report | Kind | Available today |
| --- | --- | --- |
| Audit | Report | Yes: `xmip_audit_read_v1` |
| Dead Message Queue (DMQ) | Report | Yes: `xmip_dead_messages_v1` |
| Throughput and latency | Report | Yes: read by section 25 itself from the running node (amendment 2026-12-09) |
| Capacity | Report | Yes: read by section 25 itself from the running node (amendment 2026-12-09) |
| Expiring certificates and secrets | Report | Yes: read by section 25 itself (amendment 2026-12-09) |
| Parties | Report | Yes: read by section 25 itself (amendment 2026-12-09) |
| Regulation | Probing report | Yes: this record's Quest |
| Firewall | Probing report | Not yet |
| Security | Probing report | Not yet: takes in ADR-0022 clause 5's identity and isolation |
| Resilience | Probing report | Not yet |
| Dependency | Probing report | Not yet: decided, amendment 2026-11-11 |

The list as it stands since the amendment of 2026-11-12, below.

The Security Report takes in ADR-0022 clause 5's Report, which that
record names mandatory (amendment 2026-11-12 below; until then the Identity
and isolation Report): every identity context, its class and where it runs, and every
isolation rule evaluated on it with its result. It was *Identity and
Isolation Compliance*; the word that judges is dropped, as clause 8 above
keeps every verdict out of a Report (ADR-0022, amendment 2026-11-10). Its
data is computed from the identity contexts and ADR-0022's isolation rules,
so a Quest probes for it, and it is listed as not yet available. It and the
Firewall Report are mandatory in the sense that record gives the word:
both are in the list on every installation, never one to be asked for
before it exists.

### What a probe reads

A Quest probes a configuration file given by path: a node's own, or a
cluster's `cluster.xmip` sliced for one node by `configure::slice`, the two
told apart by `configure::document_kind`, never by the file's name; a
cluster's file without a node is refused naming its nodes. The runtime
composes the `Installation`: every Location's wire `Undeclared`, since no
transport declares its wire yet (Open 1 above), and each data domain kept
where `storage::keeping` says — the node's own Storage node, a database
server its table names, or the Storage nodes it lists — the one decision
`storage::plan` starts a node by. A configuration that says neither the
Storage role nor Storage nodes, or whose table names a storage its
database is not kept on (`postgres` for `postgresql`, `sqlite` for the
runtime database), is refused in the words a node starting by it is: the
word is read by `xmip-core-persist`'s `database::technology`, which
`database::problems` holds a starting node to, so no Quest reports evidence
of a store that is not there.

### Who decided what

The owner's, 2026-11-10: one list of every Report on every surface; each
saying with a small icon whether it presents existing data or probes for
it; that a quick Report may go quicker than one based on Quests; the
Firewall Report a Quest; the Audit Report quick; the list itself (*Agreed,
go ahead*).

Drafted and decided by the assistant while designing, the owner's to
change: the kind following from what an entry holds, never declared;
*not yet available* as an entry holding none; the last probe's time,
recorded and read back through the audit, as the time to expect; a quick
entry opened at its existing reader, named by its entrypoint; the
parameter and the row named by the Quest, so a surface
takes `-Parameter` and `-Row` and no `-Regulation`; probing a read every
role may make; a node's build only; what a probe reads; the composer in
the runtime, over `storage::keeping`. The words
*not yet available*, *not probed yet*, *last probe could not be read*, each
entry's covers sentence, the icons and `quest.probe` are the assistant's
too. `AtRest::Server` keeps its `&'static str`: the word reaches it through
`persist`'s own name for the server, never from the file as written. The
assistant's as well, settled while the build was reviewed the same day:
the Report ADR-0022 clause 5 requires kept in the list, a Quest's and not
yet available (the Security Report, amendment 2026-11-12); the runtime
finding the one Report a surface names (`list` takes `report`), so no
surface finds or
refuses a name of its own; the tally answered as each state's words and
count, and what a row is called answered with every probe, so no surface
types a state or a row's name; a Quest's answer shown only where it holds
a title, a tally or rows; a Report that cannot be opened refused before
its configuration is read; an open too long for the caller's room answered
for its length and not audited, so one probe asked again leaves one
record; a list the audit cannot be read for naming every Report and saying
why; the probe's record worded as the Report's Quest probing the node; and
the desktop hosting the Reports view through `ReportHosting.Add`, which its
test hosts the view by. On the
surfaces, the assistant's too: each list shows the kind's name, the
Report's, what to expect and, last, where a long sentence is cut least,
what it covers; the command a quick entry is presented by is each
surface's own map from the reader's entrypoint (`Presented by: xmip audit`
on the command line, `PresentedBy` in PowerShell); a probe is audited under the surface's own program,
where its records go, which is where its list reads the last probe back;
the command line's `--node` is `certificate`'s option too, and its `--json`
(`--toml` since 2026-12-20, ADR-0014 clause 10) the runtime's document whole. In the GUI, the assistant's as well: the
kinds' icons are drawn in the text's own color, never the brand or a mood
(amendment 2026-11-12); each level is in the address (`/reports?report=<name>`, then
`&parameter=<choice>`, then `&row=<requirement>`); the desktop's Quests
probe the `cluster.xmip` it edits, on the node `gui.toml` configures there
or the one the address names, each node of the file offered as a link; a
Quest that takes no parameter is probed as it opens; the web host, which
edits no `cluster.xmip`, lists every Report and says where a Quest is
probed; and the view asks the runtime again only when the address moves.

### Left open

1. **The audit's category.** The owner's *critical, error, warnings and what
   not* reads as more severities and categories than the audit keeps: three
   severities, information, warning and error, and no category. The Audit
   Report presents severity, action and phase over a time range. A category,
   or another severity, changes the audit record and Xmip Storage, and is
   his decision.
2. **Expiring certificates and secrets** is listed as not yet available;
   the record that builds it sets who may open it. Settled by the
   amendment of 2026-12-09, which builds it: whoever may read the node's
   configuration and the certificates it names.
3. **One noun for every Report.** `Get-XmipAudit`, `xmip audit` and the
   Audit view stay where they are, and the Audit Report opens at them.
   Whether they fold into `Get-XmipReport`, fewer cmdlets, is his call.
4. **Probing a running node.** A Quest probes a configuration file today.
   Probing a running node's own configuration through its operate listener
   follows.

### What was built

- Built 2026-11-10 in `xmip-core-report`: `catalog.rs` (`Kind`, `Report`,
  `Data`, `Probe`, `LastProbes`, `Reports`), `answer.rs` (the list, or one
  entry of it, and one Report opened, as section 25's JSON, with
  `answer::probe_of`, every refusal of an open that needs no installation)
  and `RegulationReport` in `regulation.rs`, which shapes the Regulation
  Report's own answer beside its Quest. `xmip-core-report` depends on
  `xmip-core-abi` for the readers' entrypoints and the kinds' numbers.
- Built the same day in the runtime's library: `xmip_report_v1`
  (`ffi/report.rs`) over `report.rs`, which composes the installation and
  records each probe the caller receives, and `storage::keeping`, which
  `storage::plan` now starts a node by, each table's storage read by
  `database::technology` in `xmip-core-persist`. `xmip_operate.h` section 25
  and its Rust mirror, `operate::report`.
- Built the same day on the .NET surfaces, in order: `RuntimeReports` and
  `ReportKind` in `Xmip.Abi`, `RuntimeRules.Reports` refused in words by a
  remote build; `ReportCatalog` (`List`, `Named`, `Open`), `ReportListing`,
  `ReportEntry`, `ReportProbe`, `ReportProbed`, `ReportCount`, `ReportRow`
  and `ReportRequirement` in `Xmip.Surface`; the command line's `xmip
  report`, an MCP tool too; and PowerShell's `Get-XmipReport`, with a view
  for each object.
- Built the same day in the GUI, the web's and the desktop's alike: the
  Reports view (`/reports`), on the bar after the Audit for every role, with
  each kind's icon and name (`ReportKindLabel`), the list and its legend
  (`ReportTable`), one Report (`ReportDetail`), the nodes of the file it
  probes (`ReportNodes`) and its levels (`ReportLevels`); `ScopeLink.Reports`
  and `ScopeLink.Presented`; and `ReportHosting`, through which the desktop
  hosts the view over its `SliceDelivery`. The list is built on every
  surface: the C ABI, the command line, PowerShell and the GUI.

## Amendment, 2026-11-11: the Dependency Quest

The owner, 2026-11-11, shown BizTalk's Applications (ADR-0064, amendment
of this date): *What I would like is a dependency tree, a Quest, to tell me
how things are connected within Xmip*; and *There is no such thing as a
working installation. There is only working integrations, hence a gap is a
gap, report it.* An integration is one forward path, from a Receive
Location to a Send Location, never running backwards, which replay
re-enters forward (ADR-0064, amendment of this date, with its drawing,
`doc/architecture/integration-path.svg`).

1. **A Quest on this record's seam.** It probes what it is handed and
   changes nothing (clause 1); what it probes beyond a node's configuration
   is added to `Installation`, with a default for the Quests it does not
   concern (clause 2). It is in the one list of every Report as one that
   takes longer (amendment 2026-11-10).
2. **Three levels.**
   1. The cluster, with a tally of its integrations, things, connections
      and gaps.
   2. One row per integration: it works, or its gaps.
   3. One integration in full: each step with what it needs — its node,
      transport module, secret, certificate and Party; a Subscription's
      filter and the properties it reads; a Work Process's module — and
      what needs it; each link, live or not; the replay entry points, with
      their lineage (ADR-0064, amendment of this date, clause 2); and the
      audit events each step writes (`terminology.md`, *Audit and Failure
      Persistence*; ADR-0070).
3. **Only integrations work or not, never the installation.** No level
   says an installation works; the first tallies, as clause 8 keeps every
   verdict out of a Report.
4. **A gap is a gap: every one is reported, every time, with the action
   that closes it.** The operator applies the action; the Quest never does
   (clause 5; amendment 2026-11-10, clause 6).

**What counts as a gap**, the assistant's draft, which the owner has not
confirmed:

- an accepted Message no Subscription wanted: a Dead Message Queue entry;
- a Subscription nothing can reach: its filter reads a property no Receive
  Port promotes;
- a Send Port or Send Port Group no Subscription feeds;
- a Location, Work Process or Send Port no node runs, or a stopped node on
  the path;
- a secret, certificate or Party a Location names that its node does not
  hold, or a certificate past its date;
- a module a step needs that its node does not carry.

A configuration file answers the path and what each step names. Whether a
node runs, holds what a Location names and carries what a step needs, and
what the Dead Message Queue holds, are the running cluster's, which the
probe of a running node, *Left open* 4 of the amendment of 2026-11-10,
reaches; and the first level is the cluster's, where a probe reads one
node's slice today (*What a probe reads*). Decided, not built: open
problem 65.

Who decided what. The owner's, 2026-11-11: a dependency tree, a Quest,
showing how things are connected within Xmip; no working installation,
only working integrations; a gap is a gap, reported. The assistant's, for
the owner to change: the name *Dependency Quest*, from his words; the three
levels, after the Regulation Quest's, and what each shows; and the draft
of what counts as a gap.

## Amendment, 2026-11-12: a Report icon and a Probing report icon

The owner, 2026-11-12, looking at the Reports view: *The reports states
Quick or Takes longer, not what I asked for. Report icon and a Probing
report icon, not the text*; and *a flash and time glass is not really good
icons*. Clause 2 of the amendment of 2026-11-10 is rewritten to what stands:

- **The kinds' names are *Report* and *Probing report***, the runtime's
  (`Kind::name` in `xmip-core-report`, through `xmip_report_v1`), so every
  surface says the owner's words: the command line and PowerShell show the
  name, as a text surface has no icon.
- **A drawing surface shows the icon alone** in each entry, its name the
  icon's accessible name and, with its meaning, the hover text; the legend
  alone shows the icon beside the name and meaning, since a legend is where
  an icon is read (`ReportKindLabel`, Web and Desktop alike).
- **A page for a Report; the page under a magnifying glass for a Probing
  report**, in place of the bolt and the hourglass: plain inline icons in
  the text's own color, as before.

Who decided what. The owner's: the two names, and icons in place of the
text. The assistant's, for the owner to change: the two glyphs, and the
legend keeping the names beside its icons.

## Amendment, 2026-11-12: the list cut to what is needed

The owner, 2026-11-12, of the Reports view: *The reports view looks nice,
lets reflect over what is actually needed. Compile Time we can drop. What
else?*; to the list put to him, *Go ahead.* A Report answers what an
operator or an auditor asks, never a second copy of a view. Eleven, where
there were sixteen and the Dependency Quest decided beside them:

- **Reports of data that already exists:** Audit; Dead Message Queue (DMQ);
  *Throughput and latency*, each integration's deliveries and the time from
  a document's drop to its arrival, and each send's steps, as the nodes
  measured them — what *Performance* was named for, a Report since the data
  exists; *Capacity*, each Storage node's size, each queue's depth and how
  fast each grows — what *Size* was named for; Expiring certificates and
  secrets; Parties.
- **Reports a Quest probes for:** Regulation; Firewall; *Security*, which
  takes in ADR-0022 clause 5's identity and isolation and stays mandatory
  with the Firewall Report (ADR-0022, amendment 2026-11-12); *Resilience*,
  every single point of failure, each standby's lag behind its primary and
  what a failover would lose — what *Redundancy* and *Fail Over* were named
  for; *Dependency*, the Quest of the amendment of 2026-11-11, which takes in
  what *Sanity* was named for.
- **Out of the list:** *Locations* and *Subscriptions*, their own views
  already; *Compile Time*, the owner's.

The Reports, their order and their kinds are `Reports::standard()` in
`xmip-core-report`, which every surface lists; none of the new or renamed
ones is built yet, and each is listed and says *not yet available*.

Who decided what. The owner's: *Compile Time* dropped, and the list as put
to him. The assistant's, for the owner to change: the names *Throughput and
latency*, *Capacity* and *Resilience*, each one's covers sentence, and the
order.

## Amendment, 2026-12-08: the Dead Message Queue (DMQ) Report

The owner, 2026-12-08: *I like the header text DMQ, for a novice, under
reports it is not obvious that it is the same, Dead Message. Maybe under
Reports it should state Dead Message Queue (DMQ)*. The GUI's bar shows the
Dead Message Queue view as DMQ, its whole name the tooltip (the owner,
2026-12-05; `doc/terminology.md`, *Dead Message Queue*); the Report that
opens that view was named *Dead Messages*, and nothing said the two were
one.

The Report is named **Dead Message Queue (DMQ)**: the whole name, then the
abbreviation the bar shows. It is the name in `Reports::standard()`, so the
command line's `xmip report`, PowerShell's `Get-XmipReport` and the Reports
view on the web, the desktop and the phone list it so, and a Report is
chosen by it; what it covers and the view it opens are unchanged. The
deck's Reports scene says it too, DMQ spoken as D-M-Q.

Who decided what. The owner's: the name. The assistant's, for the owner to
change: nothing else.

## Amendment, 2026-12-08: PDL, the CLOUD Act, e-Evidence, the Data Act and the AI Act

The owner, 2026-12-08: *We need CLOUD Act and AI Act from US and EU* — the
CLOUD Act from the United States and the AI Act from the European Union; no
United States law on AI is wanted. Why the CLOUD Act, in his words the same
day: *The US has rules that information can be requested from whatever
country they are stored in if there is a US company owning it.* Then: *Now
the EU has similar rules, find them. Contemporary and regarding AI, I think
they are called AI Act.* And: *In Sweden we had PUL, now we have GDPR. We
still have PDL, Patient Data Law. If Xmip is going anywhere it has to be
conformant and help end users to be conformant.*

Five regulations join GDPR in `Regulations::standard()`, in the order every
surface offers them: GDPR, PDL, CLOUD Act, e-Evidence, Data Act, AI Act.
Each requirement cites the text in force on 2026-12-08, read from the
published text: the United States Code at govinfo.gov, EUR-Lex, and
riksdagen.se and Socialstyrelsen for PDL and HSLF-FS 2016:40.

1. **Exposure, never a verdict** (clause 8). The CLOUD Act, e-Evidence and
   the Data Act's Article 32 lay their duties on providers — of electronic
   communication service or remote computing service; of services offered
   in the Union; of data processing services — and never on an installation
   as such. What the Quest probes for each is the installation's exposure:
   where what Xmip keeps is kept, who holds its keys, where its Messages
   are sent, and whether Xmip sends anything unasked. Whether an
   installation, or a provider it uses, is reached by any of them is its
   owner's legal judgment. No word the Quest says judges it, and the test
   clause 8 names now holds every word of every regulation of Xmip's own.
2. **Written once.** The four exposure requirements are one probe each
   (`exposure.rs`), every one of the three giving them its own citations;
   encryption in transit is one probe that GDPR and PDL cite
   (`encryption_in_transit.rs`); where a node keeps each data domain, and
   what is said of how long, is read once (`kept.rs`); a requirement Xmip
   cannot support yet is one shape (`unavailable.rs`).
3. **A record behind a finding.** What Xmip does whatever a configuration
   says rests on a record of Xmip's own, so a finding may be behind one, by
   its name — `{"kind":"record","record":"ADR-0045"}` in `xmip_operate.h`
   section 25 — beside a Location, a Stream and a setting. Every surface
   shows it as it shows the others: its kind and its value.

### The three, paired

The CLOUD Act is the United States' reach: a provider of electronic
communication service or remote computing service discloses what is in its
possession, custody, or control, whether it is located within or outside of
the United States (18 U.S.C. § 2713, enacted 2018-03-23 as Division V of
Public Law 115-141). e-Evidence is the European Union's reach: a judicial
authority of a member state orders a service provider offering services in
the Union to produce or preserve electronic evidence regardless of the
location of the data (Regulation (EU) 2023/1543, Article 1(1), applying
from 2026-08-18, Denmark not bound; Directive (EU) 2023/1544 has each such
provider designate an establishment or a legal representative to receive
the orders, by 2026-02-18). The Data Act's Article 32 is the European
Union's shield: a provider of data processing services takes the measures
that prevent a third country's governmental access to non-personal data
held in the Union where it would conflict with Union or national law, and
such an order is recognized only under an international agreement or the
conditions of Article 32(3) (Regulation (EU) 2023/2854, applying from
2025-09-12; on 2026-12-08 EUR-Lex lists corrigenda and no amending act,
the Digital Omnibus of COM(2025) 837 being a proposal). GDPR's Article 48
says the same of personal data, and the GDPR row of Chapter V cites it
since this amendment. The Quest pairs them and weighs none against
another.

### PDL

Patientdatalagen (SFS 2008:355), Sweden's Patient Data Act, as in force
through SFS 2024:241, with Socialstyrelsen's HSLF-FS 2016:40, through
HSLF-FS 2025:57, where PDL points to it. The care provider, vårdgivaren,
carries every duty. Each requirement is named in English and cited in the
Swedish form. Coherent record keeping across care providers, PDL's former
6 kap., is lagen (2022:913) om sammanhållen vård- och
omsorgsdokumentation since lag (2022:915), and not PDL's; a patient's right
to be told who accessed their data is 8 kap. 5 §.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Access granted by need | 4 kap. 2 § PDL | A gap: a role is granted for a node as a whole, each caller named in `[operate]`, behind it `operate.observers`, `operate.operators` and `operate.developers` where they name anyone; closed outside Xmip by naming only those whose work needs a role, and by limiting who may read a Message to the Streams their work needs, which is not yet available in Xmip. |
| Access logged | 4 kap. 3 § PDL; 4 kap. 9 och 9 a §§ HSLF-FS 2016:40 | A gap: every Xmip program audits what it does, a command with the user who gave it (ADR-0062, ADR-0070), behind it `[audit] storage`; no record names the patient whose data was read, since which Streams carry patient data, and the field that names the patient, cannot be declared yet (problem 452). |
| Access checked systematically and repeatedly | 4 kap. 3 § PDL; 4 kap. 9 b § HSLF-FS 2016:40 | A gap: every surface reads the audit and verifies its chain (ADR-0070); the checks, and their documentation, are the care provider's, outside Xmip; 9 b § asks the logs kept at least five years, and a node reads no retention window, which is not yet available in Xmip. |
| A patient told who accessed their data | 8 kap. 5 § PDL; 4 kap. 10 § HSLF-FS 2016:40 | A gap: finding who accessed one patient's data through Xmip is not yet available in Xmip (problem 452). |
| Encryption in transit | 3 kap. 15 § 1 HSLF-FS 2016:40 | GDPR's probe of the same name, cited here. |
| Multifactor authentication | 3 kap. 15 § 2 HSLF-FS 2016:40 | A gap: an operator reaches what a node keeps by an operator certificate or the account its process runs as (ADR-0009), and asking for a second factor is not yet available in Xmip. |

### The CLOUD Act

The Clarifying Lawful Overseas Use of Data Act, Division V of Public Law
115-141 (2018), 18 U.S.C. § 2713. Section 2711(2) defines remote computing
service and section 2510(15) electronic communication service.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Where what Xmip keeps is kept | 18 U.S.C. § 2713 and § 2711(2) | Evidence where every data domain is on Xmip Storage nodes the installation runs, this node's own or those it lists, behind it `storage.nodes` where it lists any; who hosts their machines is the installation's choice, which a configuration does not say. A gap closed outside Xmip where a domain is on a database server someone else runs, behind it `<domain>.storage`: under which jurisdiction that party is, it alone can say. |
| Who holds the keys | 18 U.S.C. § 2713 | Evidence where every record this node keeps is sealed with authenticated encryption before its engine sees it, under a data key the node's key store wraps (ADR-0063), behind it `[store] key_store`. A gap closed outside Xmip where a database server someone else runs keeps a domain, which Xmip does not seal. Not applicable where the Storage nodes the node lists keep everything. |
| Where Messages are sent | 18 U.S.C. § 2713 and § 2510(15) | A gap behind each Send Location: under which jurisdiction whoever runs its destination is cannot be declared yet, and Xmip never reads it from an address or a name (problem 450). Not applicable with no Send Location. |
| Nothing sent unasked | 18 U.S.C. § 2713 | Evidence, behind it the record `ADR-0045`: a running node talks only to the far ends its Receive and Send Locations are configured with; it calls no license server, resolves no public name, reports nothing home and fetches no module or update by itself. |

### e-Evidence

Regulation (EU) 2023/1543 on European Production Orders and European
Preservation Orders for electronic evidence, with Directive (EU) 2023/1544.
Article 3, points (3) and (8), define a service provider and electronic
evidence; by recital 20, data are produced encrypted or not, and no
provider is obliged to decrypt them.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Where what Xmip keeps is kept | Article 1(1) and Article 3, points (3) and (8) | The CLOUD Act's probe of the same name. |
| Who holds the keys | Article 1(1); recital 20 | The CLOUD Act's probe of the same name. |
| Where Messages are sent | Article 1(1) and Article 3, point (3) | The CLOUD Act's probe of the same name. |
| Nothing sent unasked | Article 1(1) | The CLOUD Act's probe of the same name. |

### The Data Act

Regulation (EU) 2023/2854, Chapter VII, *Unlawful international
governmental access and transfer of non-personal data*. Article 2, point
(8), defines a data processing service; recital 102 has its provider take
all reasonable measures to prevent access, the encryption of data among
them.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Where what Xmip keeps is kept | Article 32(1) and Article 2, point (8) | The CLOUD Act's probe of the same name. |
| Who holds the keys | Article 32(1); recital 102 | The CLOUD Act's probe of the same name. |
| Where Messages are sent | Article 32(1) and (2) | The CLOUD Act's probe of the same name. |
| Nothing sent unasked | Article 32(1) | The CLOUD Act's probe of the same name. |

### The AI Act

Regulation (EU) 2024/1689, the Artificial Intelligence Act, as amended by
the Digital Omnibus on AI, Regulation (EU) 2026/1744 of 8 July 2026,
published 2026-07-24 and in force since 2026-07-27. Its dates as they
stand: Article 4 since 2025-02-02, replaced by the Omnibus to measures that
support AI literacy; the Act's general date of application 2026-08-02,
Article 50 with it, a provider of a generating system placed on the market
before that date marking its output by 2026-12-02; Chapter III, sections 1
to 3, Article 26 among them, from 2027-12-02 for a high-risk AI system of
Annex III and from 2028-08-02 for one of Annex I (Article 113, as amended).
Xmip is not an AI system; an installation is a deployer where it uses one
under its authority, and its flows may carry data to and from one.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| AI systems the flows reach | Article 3, points (1) and (4) | A gap behind every Receive and Send Location: whether a Location's far end is an AI system cannot be declared yet, and Xmip never reads it from an address or a name (problem 451); where the organization uses one through a flow, under its own authority, it is that system's deployer. Not applicable with no Location. |
| AI literacy | Article 4, as replaced by Regulation (EU) 2026/1744 | A gap closed outside Xmip: measures for the AI literacy of the people who operate and use an AI system on the organization's behalf, an AI agent reading Xmip through `xmip mcp` among them. |
| Human oversight | Article 26(2) | A gap: oversight is assigned by the deployer, outside Xmip; holding a Message for a person's review before it is sent on is not yet available in Xmip. |
| Monitoring the AI system | Article 26(5) | A gap closed outside Xmip: Xmip publishes each Location's health and audits every failure (ADR-0062), and monitoring the AI system by its instructions for use, and informing its provider, is the deployer's. |
| Logs kept at least six months | Article 26(6) | A gap behind `[audit] storage`: the audit records what each flow does, each record chained (ADR-0062, ADR-0070), and a node reads no retention window, which is not yet available in Xmip; keeping the system's logs is the deployer's. |
| Disclosing generated content | Article 50(4) | A gap behind each Send Location: which carry an AI system's output, and marking it as generated, cannot be declared yet (problem 451); disclosing it is the deployer's. Not applicable with no Send Location. |

Each Article 26 finding says when Article 26 applies.

### Is anything of Xmip's an AI system

Article 3, point (1), read with recital 12: an AI system infers from its
input how to generate its output, and a system built on rules that natural
persons alone defined, to execute operations automatically, is not one.

- **Forgiving Floating Predictive Design**, the designer of ADR-0064
  (amendments 2026-12-05, 2026-12-06 and 2026-12-08; decided, not built),
  offers at each place what fits what comes before it, read from the
  sample and from the modules on the path, each module's own code
  answering by rules its authors wrote. Nothing in it learns or infers:
  it is not an AI system. A module whose answer came from a learned model
  would be its provider's AI system, that module's author the provider.
- **The Xmip MCP Server**, `xmip mcp` (ADR-0071), exposes the command
  line's read commands to an agent and infers nothing; the owner,
  2026-10-12: *MCP is hardly AI, it just exposes functionality*. It is not
  an AI system. The agent that reads through it is one, whoever uses that
  agent is its deployer, Article 4 theirs, and every answer is audited as
  its command (ADR-0071 clause 7).

So the AI Act lays no provider duty on Xmip itself. What Xmip as a product
owes the Cyber Resilience Act is problem 453.

### Found and not built

- Problem 450: no Location, Party or node declares whose jurisdiction it is
  under.
- Problem 451: no Location declares that it reaches an AI system or
  carries its output.
- Problem 452: no Stream declares the personal or patient data it carries,
  or the field that names the person; it holds *Erasure is of the
  identity* above, decided and not built.
- Problem 453: Xmip conformant as a product, the Cyber Resilience Act's
  manufacturer duties, gathered from problems 274, 280 and 448.

### What was built

In `xmip-core-report`: `pdl.rs`, `cloud_act.rs`, `e_evidence.rs`,
`data_act.rs` and `ai_act.rs`, each a `Regulation`; `exposure.rs`,
`encryption_in_transit.rs`, `kept.rs` and `unavailable.rs`, what they share
with GDPR; `Behind::Record`; every state of every probe tested, and every
word of every regulation of Xmip's own held to clause 8. Every surface
takes each by its name, a space and all: `xmip_report_v1`, `xmip report
--parameter`, `Get-XmipReport -Parameter` with Tab quoting a name that holds
a space, and the GUI's choices on the web and the desktop, each tested.

Who decided what. The owner's: the CLOUD Act, the AI Act and PDL, his
words above, and the European Union's counterparts found. The assistant's,
for the owner to change: e-Evidence and the Data Act as those counterparts;
exposure rather than duties for the three; the four exposure requirements,
their names and citations; each regulation's requirements, names and
citations; the order; and the reading of Article 3, point (1).

## Amendment, 2026-12-08: the Firewall Quest

**Provenance.** The owner, 2026-12-08: *For sure the investigating firewall
report has to be there*, and, of the Reference Environment's firewall
(ADR-0028, amendment of this date), *And now you have an illusory firewall,
for the firewall report*; later the same day, *The firewall report has to
be done. Open and closed, what are Xmip banging*. The coordinator's brief:
rows of node, direction, protocol, port or path, other side, what the
firewall declares, attempts, refused and the last attempt; built like the
Regulation Report; the attempts on processes and on machines alike.

1. **A Quest on this record's seam, taking no parameter.** It probes every
   node of the cluster whose file it is opened over: each crossing a node
   makes, inbound first — its operate listener, its Storage listener where
   it keeps Xmip Storage, and each Receive Location placed on it — then
   each operate listener and Storage node it reaches and each Send Port
   placed on it (`every_crossing` of `xmip-core-firewall`; amendment
   2026-12-09). What it probes
   beyond the configuration, the crossings, the firewall and what the
   nodes attempted, is handed in on `Installation`, composed by the runtime
   from the cluster's file, the firewall's file it names beside it, and
   the publication the surface holds. A node's own file names no far end
   and makes no crossing out of the cluster.
2. **Three levels.** The cluster's nodes, with a tally of each state; a
   row per crossing, named by its node, direction, protocol, port or path
   and other side, its detail what the firewall declares; and one crossing
   in full, what was found and the figures behind it. A name two crossings
   share is said again with its count, so every row is opened by its name.
3. **Open or closed, as declared.** Each crossing is held to the firewall
   by the same check the far ends enforce (`Firewall::tried`): *open*, an
   opening lets it through, or it stays inside the cluster with no firewall
   between; *closed*, no opening does, so a Location placed on a node
   behind the firewall is shown once for every far end of its side, the
   closed pairs beside the open one; *not declared*, where the cluster's
   file names no firewall or no far end is named on the side.
4. **What Xmip attempted, counted where it is made.** The runtime counts
   each send as its transport is tried and each Stream as it arrives at a
   Receive Location (`runtime::crossed`), told by direction, the address's
   scheme and host, and the path its Location's name folds to; a send is
   refused where a refusal was met on its way — a connection refused, a
   host or network unreachable, a permission denied — which
   `transport::refusal` watches on the sending thread, so a failure's
   shape stays the one every failure shares. The counts ride the commits a
   node makes anyway — a Publication, a send's hand-on — at most once a
   second, the changed ones alone, unsynced and durable with that commit:
   Xmip Storage's `crossing` table (`persist::storage::CrossingRecord`,
   wire operations 48 and 49), read once as a node starts so its counts go
   on. A node publishes them with its snapshot (`observe::Crossing`,
   `[[crossings]]`), a gathering node's view carries every member's, and a
   surface hands the publication it holds to the Report's open as
   `publication`; it reads Xmip Storage for none of it.
5. **States, in the order rows are set out and tallied.** *refused*,
   attempted and refused at least once; *undeclared*, attempted with no
   opening naming it, a crossing closed or not declared, or an attempt at a
   place no crossing of the file is at, which is a row of its own;
   *unused*, open and never attempted; *used*, open, attempted, never
   refused; *closed*, shut and never attempted; *not declared*, never
   attempted where nothing is declared; *not counted*, a crossing inside
   the cluster, which the runtime does not count, or every row where no
   publication was handed in. An attempt is set at the crossing of its
   node, direction and place, on the open one where several far ends share
   the place, since what was let through went there.
6. **In the one shape every opened Report answers** (amendment
   2026-12-09, *one shape for every opened Report*): each row its name, its
   detail and its state; in full, what was found, the last attempt in
   RFC 3339 in UTC among it, and behind it the node's figures of attempts
   and refused, where they were counted. It reaches every surface in order:
   the ABI's `xmip_report_v1`, `xmip report`, Get-XmipReport and the
   Reports view on the web and the Desktop.
7. **Refused rows on processes.** Run as local processes, nothing refuses
   a send but the operating system, so the System Tests' fault every fifty
   seconds (ADR-0028) also makes one placed Send Port's folder unwritable
   for its ten seconds — on Windows an entry denying everyone its writes,
   on Linux and macOS mode 0555 — and gives it back as the strike ends;
   the sends it meets are refused with a permission denied, retried within
   the Send Port's own retry, and counted refused. On machines the
   machine's own firewall refuses.

Who decided what. The owner's: the Firewall Report investigates the
firewall the Reference Environment declares, open and closed, and what
Xmip attempts. The coordinator's: what a row says, the attempts recorded
at the transport, carried in Xmip Storage and published. The assistant's
drafting, for the owner to strike: the folder strike and the folder denial
of clause 7; the seven state words and their order; *not counted* for the
crossings inside the cluster; and three levels, a row's name its crossing.
Left open: an inbound attempt the machine's firewall drops never reaches
a node, so it is the firewall's log to read (open problem 465).

## Amendment, 2026-12-09: a finding's actions are of the one closed kind

Clause 5's three kinds of action, `Configure`, `Outside` and
`NotYetAvailable`, are three of the four of `action::ActionKind`, the one
closed model every action in Xmip is (ADR-0052, amendment 2026-12-09: *An
Action can be done to an item that can be handled, regardless how it is
found*). `report::Action::kind` says which, and a finding's JSON says the
kind in that model's word. A finding never carries the fourth, an act: a
Report only finds, and the operator takes an act on the object it found,
through its type.

## Amendment, 2026-12-09: a Report the runtime reads, one shape for every opened Report, and every gap closed today

The owner, 2026-12-09, set the round its aim: each Report that answers
*not yet available* is built and opens with real data on every surface,
and each action of a regulation that says *not yet available in Xmip* is
made real or says what closes the gap today. What is presented says what
Xmip does.

**A quick Report the runtime reads.** A quick Report presented data that
already exists at another reader's view: the audit, the Dead Message Queue
(DMQ). One whose data no view presents is read by section 25 itself:
`Data::Read` in `xmip-core-report`, its reader a `Probe` as a Quest's is,
opened by `xmip_report_v1`'s `open` on the configuration it is given,
changing nothing. It stays quick: its kind follows from what it holds,
existing data, and it carries no time to expect. Its opening is audited as
`report.read` (`runtime::report::READ`), a Quest's as `quest.probe`, and
the answer says which, `done`: *read* or *probed*. An entry the runtime
opens, either kind, names its levels and its parameter; a surface opens it
in its own Reports view (`ReportEntry.Opens`).

**One shape for every opened Report.** What the Regulation Report answered
was worded for requirements: a row's citation, one requirement in full.
Every opened Report now answers one shape, `Sheet` in `xmip-core-report`
(`sheet.rs`): a title; `detail`, the word the Report calls a row's detail,
which a surface heads that column by; a tally of each of the Report's
states in its order, one with none in it included; a row per item, its
name, detail and state; and one row in `full`, what was found, what is
behind it and the actions that close it. The Regulation Report's detail is
the citation. A surface keeps no word of any Report: in `Xmip.Surface`,
`ReportFull` replaces `ReportRequirement` and `ReportRow` holds `Detail`;
`xmip report`, `Get-XmipReport` and the Reports view head the column by the
runtime's word and say *read* or *probed*.

**Every gap closed today.** Clause 5's third kind of action,
`NotYetAvailable`, and clause 7's *not yet available in Xmip* are gone: an
action is a setting of Xmip's to configure, or what closes the gap outside
Xmip today, said for whoever owns it, so a finding's actions are two of
`action::ActionKind`'s kinds, `Configure` and `Outside`. Each requirement Xmip does not close itself is a `ClosedOutside`
(`outside.rs`, replacing `unavailable.rs`), its action naming what of
Xmip's helps where something does: GDPR's masking, by the audit spelling
out what it holds (ADR-0070); access, from the systems of record; erasure
and storage limitation, by the archive's owner on the retention schedule
(ADR-0040); records of processing, from `cluster.xmip`, which names every
flow, and the Topology, which draws them; transfers, from the record of
jurisdiction (ADR-0045). PDL's telling the patient, and strong
authentication by a smart card or a TPM PIN (ADR-0034). The AI Act's
inventory, by the deployer; human oversight, an Operator pausing a
Subscription and resuming it once reviewed; logs, kept on the retention
schedule; disclosure, marked where the system produces its output. The
exposure of the CLOUD Act, e-Evidence and the Data Act names who runs each
Send Location's destination, from the agreement with that Party. A test
holds that no word of any regulation of Xmip's own promises *not yet*.

**The web opens Reports too.** A web host whose `gui.toml` names a
cluster's file, `Xmip:ClusterConfiguration`, opens Reports on it, as the
desktop opens them on the file it edits (`ReportHosting.Named`); one that
names none lists every Report and says where one opens.

### The Parties Report

Read by section 25 itself (`xmip-core-report-parties`): a row per Party the node's
configuration declares, in the order `[[parties]]` gives them, its detail
its identities — each mechanism, what it is for and its value, a secret by
its name and never its value — and its state how the node reaches it:
*received from and sent to*, *received from*, *sent to*, *not used here*.
In full: its identifier, each Receive Location that takes it
(`accept.party`), each Send Location that presents its `send` identities —
named on the Location, its Send Port or its Send Port Group, as
`configure::presenting::presents` reads it, the one reading a node starts
by — and each identity. The Locations are the node's own and those the
Applications it binds put on it (`quest::bound`, `configure::bind`); where
what it binds does not read, the Report is refused in the words a node
starting by it is refused in.

### The Expiring certificates and secrets Report

Read by section 25 itself (`xmip-core-report-expiring`; ADR-0034): a row per certificate
the node presents — `[operate]`'s, `[provision.receive]`'s, `[storage]`'s,
named by the one reading its health takes
(`running::certificate_standing::named`) — read by the runtime as it opens
the Report, relative to the node's folder: a node's own file's, or, for a
cluster's file, the node's folder beside it where there is one, as a slice
is delivered (`<node>/node.xmip`). Its state is
`provision::renewal::Standing`'s word: *expired*, *renewal due* from two
thirds of its life, *current*; one that does not read is *unread*, with
why and the setting to correct. A certificate due or expired carries the
action that renews it, `xmip certificate`. Then a row per secret the
configuration names — a Location's, a Party's `send` identity's,
`[storage.database]`'s password — once each, by its name: Xmip records no
end for a secret, so its state is *no end recorded* and its action says to
record the end with whoever issued it and to set it again with `xmip
secret <name> --set`. The tally is in that order, what needs doing first.
`Installation::certificates` is the seam: whoever composes reads the
files, and the Report reads none. Who may open it, left open when it was
listed: whoever may read the node's configuration and the certificates it
names, the account the surface runs as. It says of a certificate its
subject, serial, dates and path, and of a secret its name, never a key or
a secret's value, so it shows no one what the files do not already.

### The Throughput and latency Report

Read by section 25 itself (`xmip-core-report-throughput`, through `report::published`) from
what the node publishes now, asked once of the node running on this
computer at the local endpoint its configuration names
(`registration::local_endpoint`; `Installation::publication` is the seam)
— so it says what every other surface of the node says, and a node not
running here is refused in why. A row per Receive Location, Subscription
and Send Port the node counted at: the Streams taken, the Journeys
routed, the Messages sent and failed since the node started, and the
median from a document's drop to its arrival; its state the mood the node
says of it, *done* first; in full what the node says beside it, each
send's steps among it, and each figure behind it — a new kind of what a
row rests on, `Behind::Figure`, by its scope, its word and its value.

**The drop-to-arrival measurement**, added once in the runtime's
publication: as a send ends, the sending node reads how long after its
document's drop it arrives — from its transport's handover on its own
clock where the Publication handed it on in memory, else from when its
arrival was concluded on the receiving node, against its own clock
(`send_step::Departure::arrived_after`) — keeps the latest hundred per
Send Port beside its steps, and publishes their median at the Port as
`latency_us` (`observe::Counted::Latency`, `XMIP_COUNTED_LATENCY_US`),
which the Topology draws on the link a node delivers to a Party over. A
clock reading and a place among a hundred is what it costs a send; the
median is told once a publication, within the millisecond rule.

### The Capacity Report

Read by section 25 itself (`xmip-core-report-capacity`) from the same publication. A row
for its Storage: the bytes Xmip Storage's files take where the node keeps
them, `stored_bytes`, how fast they grew since the node started,
`growth_bytes_per_hour`, both new figures published at `<node>/storage`
beside `room_bytes` (`runtime::pressure::stored` walks the folder once a
publication; `pressure::growth`); then a row per Send Port's queue, what
waits in it as Xmip Storage counts it, for a retry and failed for an
operator; then a row per Work Process whose queue holds Messages that
failed. Its covers sentence says how fast the Storage grows, and a
queue's depth as it is now.

Who decided what. The owner's: the aim, above. The assistant's, for the
owner to change: `Data::Read` and the word *read*; the shape and its words
*detail* and *full*; each outside action's words; the web host's key; each
Report's states, rows and words; reading a cluster's file's certificates
in the node's folder beside it; who may open the Expiring certificates and
secrets Report; reading a running node's publication at its local endpoint
only, never across the network; the latency in microseconds, as the median
of a Port's latest hundred sends; the Storage's growth as an average since
the node started; and the Capacity covers sentence, which no longer
promises how fast each queue grows.

## Amendment, 2026-12-09: each Report a module of its own

The owner, 2026-12-09: modules and repositories, instead of baking things
into a module where they do not belong; and of moving the Reports out,
*Sort it*. Each Report section 25 reads itself is a module of its own
beneath `xmip-core-report`, a technology of it in `architecture.toml`,
with its tests and its words: `xmip-core-report-parties`,
`xmip-core-report-expiring`, `xmip-core-report-throughput` and
`xmip-core-report-capacity`, at `module/core/operation/report/<leaf>`.
Each says its name and its covers sentence, and implements the
capability's seam, `report::Report`, reading through
`report::quest::Installation`.

`xmip-core-report` keeps only what every Report shares: the answer, the
list and its seam (`catalog.rs`: `Report`, `Reports`, and `Listed`, an
entry a list declares by its name alone), the finding, the sheet, the
Quest's seam and what it reads of a configuration (`quest.rs`, with the
certificate a composer reads for a Report, `HeldCertificate`), and what a
running node publishes as a Report reads it (`published.rs`, read once for
Throughput and Capacity). It depends on no Report, and holds no list of
its own: `Reports::default()` holds none.

**Whatever lists the Reports sits above them.** The runtime, a platform
service, depends on no technology, so it lists exactly the Reports carried
into it (`runtime::report::carry`). Xmip's own list is
`xmip-core-operate`'s `reports` module: the Audit and the Dead Message
Queue (DMQ), which a reader of their own presents, then Throughput and
latency, Capacity, Expiring certificates and secrets and Parties, the
Regulation Report, and the Quests. The library every surface loads and the
command line carry it into the runtime once in the process, before an
export or `xmip report` reads the list (`operate::reports::carried`), as
the catalogue's declarations are carried (ADR-0064). A module of a third
party's adds a Report of its own the same way, after those carried before;
a second of one name is refused.

Who decided what. The owner's: each Report a module of its own, and the
list above them. The assistant's, for the owner to change: the list in
`xmip-core-operate` rather than a module of its own, as the library every
surface loads is the one place above every Report; `published.rs` and the
certificate a composer reads kept in `xmip-core-report`, as two Reports and
every composer share them; and the test fixture made public
(`report::fixture`), so each Report's module tests against the same
composed installation.

## Amendment, 2026-12-09: the foreign laws that reach what a provider holds, NIS2, DORA, eIDAS, EHDS, EUCI, Säkerhetsskyddslagen, KSF and Bokföringslagen, each regulation a module of its own

The owner, 2026-12-09: *CLOUD Act and AI Act, we do not need it, but it
has to be there. Any more regulations?* Then: *I meant the foreign, mostly
the USA CLOUD Act, but all are good.* The same day, of where code goes:
*Prefer repos, modules instead of baking things into an existing module or
repo where functionality, enums or objects do not belong*; of moving GDPR
and the five regulations of 2026-12-08 out of `xmip-core-report`, each into
a module of its own: *Sort it.* And of KSF, whose latest version found is
3.1: *Let's go with what you found.*

Seventeen regulations join the six, and every surface offers the
twenty-three in this order: GDPR, PDL, CLOUD Act, e-Evidence, Data Act, AI
Act; the foreign laws that reach what a provider holds, FISA 702, FISA,
Executive Order 12333, National Security Letters, Investigatory Powers Act,
National Intelligence Law, Yarovaya Law, Assistance and Access Act and IT
Act; then NIS2, DORA, eIDAS, EHDS, EUCI, Säkerhetsskyddslagen, KSF and
Bokföringslagen. Each requirement cites the text in force on 2026-12-09:
the United States Code at uscode.house.gov and govinfo.gov,
legislation.gov.uk, Australia's Federal Register of Legislation,
riksdagen.se, and the rule collections of MCF, Säkerhetspolisen and
Försvarsmakten. EUR-Lex served the reader no text on 2026-12-09, so the
European Union's acts were read on verbatim copies and are cited by their
number; the Chinese, Russian and Indian texts were read where each module
says. A regulation's text is in its module's documentation, with the date
it was read.

1. **Each regulation a module of its own.** `xmip-core-report-<name>`,
   mounted at `module/core/operation/report/<name>`, one per regulation:
   `gdpr`, `pdl`, `cloud-act`, `e-evidence`, `data-act` and `ai-act` moved
   there whole, their tests with them, nothing left behind, and the
   seventeen new beside them. `xmip-core-report` keeps the seam —
   `Regulation`, `Requirement`, `Finding`, `Regulations` — and what every
   regulation shares: encryption in transit (`encryption_in_transit.rs`),
   where a node keeps each data domain (`kept.rs`), who holds a role
   (`granted.rs`) and what closes a requirement outside Xmip
   (`outside.rs`). It names no regulation, and its own tests probe a
   sample one. The set stays open, as the Decision says:
   `xmip-core-operate` composes the regulations every surface offers, in
   one list (`reports::regulations`), into the Regulation Report it lists
   among Xmip's own, and a module adds one more through the runtime's seam,
   `report::regulate`, which hands it to the Regulation Report carried
   (`Reports::regulate`), so the runtime, a Platform repository, depends on
   no regulation (`test/Layer.Test.ps1`).
2. **Exposure, a module of its own.** The four exposure requirements of
   2026-12-08 moved from `exposure.rs` to `xmip-core-report-exposure`. The
   CLOUD Act, e-Evidence, the Data Act and the nine foreign laws cite all
   four; NIS2, DORA, EUCI, Säkerhetsskyddslagen and KSF cite those they ask.
   Exposure is still never a verdict (amendment 2026-12-08, clause 1).
3. **Safeguards written once.** What NIS2, DORA, EHDS, EUCI,
   Säkerhetsskyddslagen and KSF ask alike is one probe each in
   `xmip-core-report-safeguard`, every regulation giving its own citation,
   and those that name it giving its name. GDPR's *Accountability: the
   audit* and PDL's *Multifactor authentication* are its probes too since
   the move, so no rule is probed twice:

| Requirement | What the probe finds |
| --- | --- |
| Unique identities | Evidence, behind the records `ADR-0009`, `ADR-0034` and `ADR-0063`: a person is known by the operator certificate issued to them, a program by the account its process runs as, each node by its own certificate in Xmip's mutual TLS, and every act is audited with the identity that gave it. |
| Access by role | Evidence behind each role list of `[operate]` that names anyone: a caller holds what its role allows and no more, and one no list names holds none (ADR-0009); a role is granted for the node as a whole. |
| Multifactor authentication | A gap closed where the operator's identity is held: Xmip asks no second factor of its own (problem 464), so the operator certificate's key is kept in a smart card or the TPM, unlocked by a PIN (ADR-0034), or the account the process runs as signs in with a second factor. |
| What is logged, by the regulation's own name | Evidence behind `[audit] storage`: every Xmip program records what it does, every command with the identity that gave it, and every failure, each record chained to the one before it (ADR-0062, ADR-0070). |
| What is kept, by the regulation's own name | A gap: how long the regulation asks it kept, and that a node reads no retention window (problem 463); closed outside Xmip by the retention schedule and the archive's owner (ADR-0040), and kept as the regulation asks. |
| Backup and restore | A gap closed outside Xmip, behind `storage.nodes`: a standby Storage node copies its primary's writes (ADR-0056) and is no backup; backing up apart from the nodes, and testing the restore, is done outside Xmip. |
| Approved cryptography | A gap closed outside Xmip: Xmip's TLS and the sealing of what it keeps use the cryptography Xmip is built with, which no authority the regulation names approved; an approved product protects the information where its classification asks it. |
| Security updates | A gap behind the record `ADR-0045`: Xmip fetches and applies no update by itself, so the organization installs each release that fixes a vulnerability; a Xmip release carries no signature over it as a whole and no list of what it holds (problem 280), so the organization checks that it is Xmip's from where it was obtained and records what it holds. |
| A duty, by the regulation's own name | A gap closed outside Xmip: what Xmip shows toward the duty, and what the regulation's subject does. |

### The foreign laws that reach what a provider holds

Each lays its duties on a provider, an operator or whoever an order names,
never on an installation as such; each probes the installation's
exposure, the four requirements of 2026-12-08, and, where the law reaches
what crosses a wire, encryption in transit, GDPR's probe of that name.
Whether an installation, or a provider it uses, is reached is its owner's
legal judgment, and no word the Quest says judges it.

- **FISA 702.** Section 702 of the Foreign Intelligence Surveillance Act
  of 1978, 50 U.S.C. § 1881a, as reauthorized by Public Law 118-49, whose
  section 25 widened an electronic communication service provider to any
  service provider with access to equipment that stores or transmits such
  communications (§ 1881(b)(4)(E)). Title VII lapsed on 2026-06-12, Public
  Laws 119-84 and 119-87 having moved its sunset there, and no
  reauthorization has passed; section 404(b)(1) of Public Law 110-261 keeps
  each directive in effect until it expires — by secondary sources only,
  the certifications approved in March 2026 run to about 2027-03-17.
- **FISA.** Titles I, III and IV of the same Act, which do not lapse: an
  order of the Foreign Intelligence Surveillance Court directs a provider,
  a landlord, a custodian or any other person to furnish the assistance
  electronic surveillance, a physical search or a pen register needs.
  Section 215, 50 U.S.C. § 1861, survives only for investigations begun
  before 2020-03-15, and is left out.
- **Executive Order 12333**, as amended through Executive Order 13470 of
  2008. It compels no provider: it is how signals intelligence is
  collected by the agencies' own means, clandestine ones among them;
  Executive Order 14086 of 2022-10-07, which the EU-US Data Privacy
  Framework rests on, asks such collection to be necessary and
  proportionate.
- **National Security Letters**, 18 U.S.C. § 2709: subscriber information
  and transactional records, never content, asked by the Federal Bureau of
  Investigation without a court, the provider bound to silence. Section
  2709 is in chapter 121, so § 2713 reaches such records wherever they are
  kept; that reading is Xmip's. A letter intercepts nothing, so the wire is
  not asked.
- **Investigatory Powers Act** 2016 of the United Kingdom, as amended by
  the Investigatory Powers (Amendment) Act 2024, with section 49 of the
  Regulation of Investigatory Powers Act 2000: interception, disclosure
  and retention of communications data, a technical capability notice
  that may ask the removal of electronic protection, given to an operator
  outside the United Kingdom too, and since 2025-06-20 a notification
  notice of planned changes (section 258A). Read on legislation.gov.uk,
  current to 2026-12-08.
- **National Intelligence Law** of the People's Republic of China, 2017,
  amended 2018, with the Data Security Law, the Counter-Espionage Law as
  revised 2023-04-26, the Cybersecurity Law as amended 2025-10-28 and in
  force 2026-01-01 (its Article 30, Article 28 before), and the
  Counter-Terrorism Law. Data Security Law Article 36 is a shield the
  other way.
- **Yarovaya Law**, Russia's Federal Law No. 374-FZ of 2016, as it stands
  in Federal Laws No. 126-FZ, 149-FZ and 144-FZ, with No. 152-FZ, Article
  18(5): storage in Russia, the facts of messages three years since
  2026-01-01 and their content up to six months, and what the Federal
  Security Service needs to decode them.
- **Assistance and Access Act**, Australia's 2018 Act as Part 15 of the
  Telecommunications Act 1997 holds it (compilation C2026C00487), with
  data retention under Part 5-1A of the 1979 Act. A supplier of software
  used with a service that has an end-user in Australia is a designated
  communications provider (section 317C, item 6); no notice may ask a
  systemic weakness (section 317ZG). Australia's agreement with the United
  States under the CLOUD Act is in force since 2024-01-31.
- **IT Act**, India's Information Technology Act, 2000, section 69, with
  the 2009 Rules: interception, monitoring and decryption of any
  information in any computer resource, whoever is in charge of one giving
  every facility, and a key holder decrypting (rule 17); section 75 reaches
  conduct outside India that involves a computer in India.

| Regulation | Where what Xmip keeps is kept | Who holds the keys | Where Messages are sent | Nothing sent unasked | Encryption in transit |
| --- | --- | --- | --- | --- | --- |
| FISA 702 | 50 U.S.C. § 1881a(i)(1)(A); § 1881(b)(4) | § 1881a(i)(1)(A) | § 1881a(a) and (i)(1)(A) | § 1881a(i)(1)(A); § 1881(b)(4)(E) | § 1881a(i)(1)(A); § 1881(b)(4)(D) and (E) |
| FISA | 50 U.S.C. § 1824(c)(2)(B) | § 1805(c)(2)(B) and § 1824(c)(2)(B) | § 1805(c)(2)(B); § 1842(d)(2)(B)(i) and (C) | § 1805(c)(2)(B) | § 1805(c)(2)(B); § 1801(f) |
| Executive Order 12333 | Sections 1.3(b)(19) and 1.7(c)(1) | Section 1.7(c)(1) | Sections 1.7(c)(1) and 2.4 | Section 2.7 | Sections 1.7(c)(1) and 2.4 |
| National Security Letters | 18 U.S.C. § 2709(a) and (b); § 2713 | § 2709(a) | § 2709(a) and (b)(1) | § 2709(a) and (c) | — |
| Investigatory Powers Act | Sections 66, 85(1), 87(1) and 97(1) | Section 253(5)(c) and (8); section 49 of the 2000 Act | Sections 43(1) and (3) and 261(10) | Sections 253(5) and (8) and 258A | Sections 43(1) and 136 |
| National Intelligence Law | National Intelligence Law, Articles 7, 10 and 14; Data Security Law, Article 35; Counter-Espionage Law, Article 26 | Counter-Terrorism Law, Article 18; Cybersecurity Law, Article 30 | National Intelligence Law, Articles 7 and 17; Counter-Espionage Law, Article 41 | National Intelligence Law, Article 7; Cybersecurity Law, Article 30 | Counter-Espionage Law, Article 37; Counter-Terrorism Law, Article 18 |
| Yarovaya Law | 126-FZ, Article 64(1) and (1.1); 149-FZ, Article 10.1(3) and (3.1); 152-FZ, Article 18(5) | 149-FZ, Article 10.1(4.1) | 126-FZ, Article 64(2); 144-FZ, Article 6 | 149-FZ, Article 10.1(1) and (4) | 126-FZ, Article 64(2); 144-FZ, Article 6 |
| Assistance and Access Act | Sections 317C (item 4) and 317L; section 187A of the 1979 Act | Sections 317E(1)(a), 317T and 317ZG | Sections 317C (item 4), 317L and 317T | Sections 317C (item 6) and 317ZF | Sections 317E(1)(a) and 317ZG |
| IT Act | Section 69(1) and (3)(c); section 75 | Section 69(1) and (3)(b); rule 17 | Section 69(1) and (3)(a) | Section 69(3); rule 25 | Section 69(1) and (3)(b) |

### NIS2

Directive (EU) 2022/2555 as Sweden's cybersäkerhetslag (2025:1506), in
force since 2026-01-15, transposes it, with MCF's MCFFS 2026:11, in force
since 2026-10-01, and the Commission's Implementing Regulation (EU)
2024/2690, whose Annex sets the measures of the entities its Article 1
names, MCFFS 2026:11 then asking them only the management's training. The
essential or important entity carries every duty. Two amendments of the
Directive are proposed, COM(2026) 13 and COM(2025) 837; neither is
adopted.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Incident handling | Article 21(2)(b); 2 kap. 3 § 2 cybersäkerhetslagen; 3 kap. 17 § MCFFS 2026:11; 2024/2690, Annex, point 3 | A duty: Xmip audits every failure and shows each Location's health, which handling reads; handling is the entity's. |
| Security events logged | Article 21(2)(b); 2 kap. 3 § 2; 4 kap. 21 § MCFFS 2026:11; Annex, point 3.2 | What is logged. |
| Logs kept | 4 kap. 21 § MCFFS 2026:11; Annex, point 3.2 | What is kept: protected and kept as long as needed, for a period set in advance. |
| Significant incidents reported | Article 23(4)(a) to (d); 2 kap. 5–8 §§ | A duty: early warning in 24 hours, notification in 72, final report in a month, to the CSIRT. |
| Backup and restore | Article 21(2)(c); 2 kap. 3 § 3; 4 kap. 28 § MCFFS 2026:11; Annex, point 4.2 | Backup and restore. |
| Nothing sent unasked | Article 21(2)(d); 2 kap. 3 § 4; 4 kap. 1 och 4 §§ MCFFS 2026:11; Annex, point 5.1 | The exposure probe. |
| Security updates | Article 21(2)(e); 2 kap. 3 § 5; 4 kap. 5 § MCFFS 2026:11; Annex, point 6.10 | Security updates. |
| Who holds the keys | Article 21(2)(h); 2 kap. 3 § 8; 4 kap. 25 § MCFFS 2026:11; Annex, point 9.2 | The exposure probe. |
| Encryption in transit | Article 21(2)(h); 2 kap. 3 § 8; 4 kap. 25 § MCFFS 2026:11; Annex, point 9.1 | GDPR's probe of that name. |
| Access by role | Article 21(2)(i); 2 kap. 3 § 9; 4 kap. 14 § MCFFS 2026:11; Annex, point 11 | Access by role. |
| Unique identities | Article 21(2)(i); 2 kap. 3 § 9; 4 kap. 14 § MCFFS 2026:11; Annex, point 11.5 | Unique identities. |
| Multifactor authentication | Article 21(2)(j); 2 kap. 3 § 10; 4 kap. 17 § MCFFS 2026:11; Annex, point 11.7 | Multifactor authentication. |
| The management trained | Article 20(2); 2 kap. 4 §; 2 kap. 1 § MCFFS 2026:11 | A duty: the management follows training in the security measures. |

### DORA

Regulation (EU) 2022/2554 on digital operational resilience for the
financial sector, applying since 2025-01-17, with Implementing Regulation
(EU) 2024/2956 on the register of information and Delegated Regulation
(EU) 2025/301 on incident reports. The financial entity carries every
duty. Whether Xmip is an ICT service under Article 3(21), a service
provided on an ongoing basis, is the entity's to assess; a license of
software the entity runs itself may not be one, and the European
Supervisory Authorities read the definition broadly (question DORA030).

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Register of information | Articles 3(21) and 28(3); 2024/2956 | A duty: each arrangement for Xmip, and for anyone supporting it, in the register, reported yearly. |
| Contractual provisions | Article 30(2) and (3) | A duty: agreed with each provider of an ICT service. |
| Who holds the keys | Article 9(2) and (4)(d) | The exposure probe. |
| Encryption in transit | Article 9(2) | GDPR's probe of that name. |
| Access by role | Article 9(4)(c) | Access by role. |
| Unique identities | Article 9(4)(c) and (d) | Unique identities. |
| Multifactor authentication | Article 9(4)(d) | Multifactor authentication. |
| Security updates | Article 9(4)(f) | Security updates. |
| Anomalous activity detected | Article 10(1) | What is logged. |
| Backup and restore | Article 12(1)(a) and (3) | Backup and restore. |
| Major incidents reported | Article 19(1) and (4); 2025/301 | A duty: initial notification in 4 hours of classifying and 24 of becoming aware, intermediate in 72, final in a month. |
| Resilience tested | Articles 24 to 26 | A duty: Xmip's own tests test Xmip, not the installation; the entity tests it, by threat-led penetration where Article 26 asks. |

### eIDAS

Regulation (EU) No 910/2014 on electronic identification and trust
services, as amended by Regulation (EU) 2024/1183, in force since
2024-05-20, with the implementing acts of 2025-09-29 on qualified time
stamps, validation and registered delivery. What an integration platform
sends and receives may carry a signature or a seal — AS2 an S/MIME
signature and a signed receipt, AS4 a signature — and Peppol's AS4 profile
admits only certificates OpenPeppol issues, so a Peppol signature is no
qualified seal. Qualified seals, time stamps and registered delivery are a
qualified trust service provider's.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Advanced seals on what is sent | Articles 35(1) and 36 | A gap behind each Send Location: whether its technology signs or seals what it sends, and with a key under the organization's sole control, a node's configuration does not say (problem 462), so it is recorded for each from that technology's own configuration. Not applicable with no Send Location. |
| Signatures and seals validated on receipt | Articles 32, 32a and 40 | A gap behind each Receive Location: whether it validates the signature or seal on what it receives, and against which certificates, a node's configuration does not say (problem 462), so it is recorded for each from that technology's own configuration. Not applicable with no Receive Location. |
| Qualified seals | Articles 35(2) and 38 | A duty: a qualified certificate on a qualified seal creation device, which Xmip holds neither of, at the far end or before Xmip sends. |
| Qualified time stamps | Articles 41(2) and 42 | A duty: a qualified trust service provider's. |
| Qualified registered delivery | Articles 43(2) and 44 | A duty: a qualified trust service provider's. |

### EHDS

Regulation (EU) 2025/327 on the European Health Data Space, in force
since 2025-03-26 and applying from 2027-03-26 (Article 105), its rules on
EHR systems from 2029-03-26 and 2031-03-26 by category. Chapter III leaves
out general-purpose software used in a healthcare setting (Article 25(2)),
which Xmip is: whether an EHR system built with it meets Annex II is its
manufacturer's to say. What is probed is what an installation carrying
health data shows of the security and logging Annex II asks, and of
Article 9's information on each access. Read beside PDL.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Unique identities | Annex II, point 3.1 | Unique identities. |
| Professional rights checked | Annex II, point 3.1 | A duty: checking each professional's right to access health data is the healthcare provider's. |
| Access logged | Annex II, point 3.2 | A gap behind `[audit] storage`: every command is audited with its identity, and no record names the person whose health data was read, since which Streams carry health data is not said in a node's configuration (problem 452); closed in the healthcare provider's systems of record, which name the patient, Xmip's audit matched to them by the Messages and Streams each record names. |
| Access by origin and category | Annex II, point 3.4 | A gap closed outside Xmip: a role is granted for a node as a whole, so the flows carrying health data of each origin or category are placed on nodes of their own, whose `[operate]` names only those whose work needs that data. |
| A person told who accessed their data | Article 9(1) and (2) | A gap closed outside Xmip: Xmip's audit keeps no index by person (problem 452), so the person is told from the healthcare provider's access logs, Xmip's audit matched to them by the Messages each names. |
| Access information kept | Article 9(2) | What is kept: at least three years. |

### EUCI

EU classified information in communication and information systems:
Council Decision (EU) 2026/569 of 2026-11-19, in force from 2026-12-22,
repealing Council Decision 2013/488/EU that day, its Articles 6(9) and
29(6) and (7) applying from 2027-06-23; and the Commission's own rules,
Commission Decision (EU, Euratom) 2015/444, Chapter 5. Until 2026-12-21,
2013/488/EU and its Annex IV say the same of a system, and the Quest cites
the Decision in force from the day after.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| The system accredited | Article 42; 2015/444, Article 37 | A duty: accredited by its security accreditation authority, for at most five years at a time, before it handles EU classified information. |
| Encryption in transit | Article 41(2)(a); 2015/444, Article 34(2) | GDPR's probe of that name. |
| Who holds the keys | Article 41(2)(a) | The exposure probe. |
| Approved cryptography | Article 44; 2015/444, Article 36(4) and (5) | Approved cryptography, the Council as Crypto Approval Authority. |
| Non-repudiation | Article 41(2)(e); 2015/444, Article 34(2) | What is logged. |
| Backup and restore | Article 41(2)(c) | Backup and restore. |
| Compromising emanations | Article 43; 2015/444, Article 36(6) | A duty: from CONFIDENTIEL UE/EU CONFIDENTIAL up, by the machines, their rooms and their cabling. |
| Nothing sent unasked | Article 56(1) and (2) | The exposure probe. |
| Security incidents reported | Article 8; 2015/444, Article 36(3) | A duty. |
| Security through the life cycle | Article 52 | A duty. |

### Säkerhetsskyddslagen

Säkerhetsskyddslagen (2018:585), Sweden's Protective Security Act,
through SFS 2026:2142, with säkerhetsskyddsförordningen (2021:955),
through SFS 2026:2029, and Säkerhetspolisen's PMFS 2022:1 for those it
supervises; Försvarsmakten's FFS 2025:3 is read with KSF. Whoever carries
on security-sensitive activity carries every duty. Each requirement is
named in English and cited in the Swedish form.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Protective security analysis | 2 kap. 1 § säkerhetsskyddslagen | A duty. |
| Assessed before operation | 3 kap. 1–3 §§ säkerhetsskyddsförordningen | A duty: the information system assessed, and Säkerhetspolisen or Försvarsmakten consulted, before it is put in operation. |
| Encryption in transit | 2 kap. 2 § säkerhetsskyddslagen | GDPR's probe of that name. |
| Who holds the keys | 2 kap. 2 § säkerhetsskyddslagen | The exposure probe. |
| Approved cryptography | 3 kap. 5 § säkerhetsskyddsförordningen | Approved cryptography, Försvarsmakten approving. |
| Traceability | 3 kap. 4 § säkerhetsskyddsförordningen; 4 kap. 25–29 §§ PMFS 2022:1 | What is logged. |
| Unique identities | 4 kap. 7 § PMFS 2022:1 | Unique identities. |
| Access by role | 4 kap. 8 § PMFS 2022:1 | Access by role. |
| Where what Xmip keeps is kept | 4 kap. 1 och 7–8 §§ säkerhetsskyddslagen | The exposure probe; letting a supplier run a server takes what 4 kap. asks first. |
| Where Messages are sent | 4 kap. 1 och 7–8 §§ säkerhetsskyddslagen | The exposure probe. |
| Nothing sent unasked | 2 kap. 2 § säkerhetsskyddslagen | The exposure probe. |
| Protective security agreement | 4 kap. 1 och 3 §§ säkerhetsskyddslagen | A duty: a special assessment, a suitability check and an agreement before a supplier reaches the activity. |

### KSF

Försvarsmakten's *Krav på IT-säkerhetsförmågor hos IT-system*, KSF,
version 3.1 of 2014-06-13, the latest found on 2026-12-09, read with
Försvarsmakten's rules on protective security, FFS 2025:3, decided
2025-11-14 and in force since 2026-07-01. KSF rests on rules since
repealed, so each requirement also cites the section of FFS 2025:3 that
asks the same, where one does. KSF's 23 requirements, in eight classes,
each have components at three levels, Grund, Utökad and Hög; which level
applies is the accreditation's, outside Xmip.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| A secure state on failure | SFGK_FEL; 4 kap. 21 § | A duty. |
| The system's common time | SFGK_TID | A duty. |
| Unique identities | SFBK_UID; 4 kap. 10 § | Unique identities. |
| Multifactor authentication | SFBK_AUT, components 14 and 18; 4 kap. 9 § | Multifactor authentication. |
| Access by role | SFBK_ÅTK; 4 kap. 9 § | Access by role. |
| Access control administered securely | SFBK_ADM; 4 kap. 11 § | A duty. |
| Security events recorded | SFSL_REG; 4 kap. 12 § | What is logged. |
| Each user accountable | SFSL_OAV | What is logged. |
| Security logs protected | SFSL_SKY; 4 kap. 13 § | A duty. |
| Security logs analyzed | SFSL_ANA; 4 kap. 12 § | A duty. |
| Components hardened | SFIS_HRD; 4 kap. 21 § | A duty. |
| Encryption in transit | SFIS_INT; 4 kap. 16 § | GDPR's probe of that name. |
| What enters checked | SFIS_KIN; 4 kap. 5 § | A duty. |
| Nothing sent unasked | SFIS_KUT; 4 kap. 5 § | The exposure probe. |
| Events available for analysis | SFID_DAT; 4 kap. 5 § | What is logged. |
| Intrusion and misuse detected | SFID_ANA; 4 kap. 5 § | A duty. |
| Security updates | SFSK_UPD | Security updates. |
| Software checked for integrity | SFSK_RIK; 4 kap. 16 § | A gap closed outside Xmip: a Xmip release carries no signature over it as a whole (problem 280), so each installed release is checked by its digest against the release as it was obtained. |
| Only approved software runs | SFSK_EXE; 4 kap. 15 § | A duty. |
| Malicious code not spread | SFSK_KUT; 4 kap. 15 § | A duty. |
| Malicious code kept out | SFSK_KIN; 4 kap. 15 § | A duty. |
| Compromising emanations | SFRS_REG; 4 kap. 19 § | A duty. |
| Approved cryptography | SFOA_KBL; 9 kap. 6 § | Approved cryptography, Försvarsmakten approving. |

Each citation reads `KSF 3.1, <identifier>`, then the section of FFS
2025:3.

### Bokföringslagen

Bokföringslagen (1999:1078), Sweden's Accounting Act, through SFS
2024:342, with mervärdesskattelagen (2023:200) where it asks of invoices.
An invoice, an order or a receipt a Stream carries is accounting
information of the organization that receives or makes it.

| Requirement | Citation | What the probe finds |
| --- | --- | --- |
| Kept as received | 7 kap. 1 § bokföringslagen | A duty: a Stream may change a Message on its way, and what arrived is kept in the form it had, outside Xmip or by a Stream that delivers it unchanged to the organization's archive. |
| Kept seven years | 7 kap. 2 § bokföringslagen | What is kept: through the seventh year after the end of the calendar year in which the fiscal year closed. |
| Kept in Sweden, or where 3 a § allows | 7 kap. 2 och 3 a §§ bokföringslagen | A gap behind each database server, and `storage.nodes` where the node lists Storage nodes: the country each keeps its data in a node's configuration does not say (problem 450), so it is recorded for each, and kept in Sweden, or Skatteverket told where, outside Xmip. |
| Transferred without change or loss | 7 kap. 6 § bokföringslagen | A duty. |
| Invoices kept genuine, intact and legible | 17 kap. 30 § mervärdesskattelagen | A duty. |

### The Product Liability Directive

Directive (EU) 2024/2853 on liability for defective products concerns Xmip
as a product, not an installation, so it is no regulation of the Quest; it
is problem 453's, beside the Cyber Resilience Act.

### Found and not built

- Problem 450 now holds the country too: where a Storage node or a
  database server keeps its data (7 kap. 2 och 3 a §§ bokföringslagen),
  and whose jurisdiction the foreign laws reach.
- Problem 453 holds the Product Liability Directive.
- Problem 462: no Location says that it signs, seals or validates what
  crosses it (eIDAS).
- Problem 463: a node reads no retention window (NIS2, EHDS,
  Bokföringslagen; PDL and the AI Act before them).
- Problem 464: no operator is asked for a second factor (NIS2, DORA, KSF;
  PDL before them).

### What was built

Twenty-five modules, each its own repository under
`module/core/operation/report`: one per regulation, the six moved and the
seventeen new, and `xmip-core-report-exposure` and
`xmip-core-report-safeguard`. Every state of every probe is tested, and
every word of every regulation held to clause 8 by
`fixture::held_to_its_words`, which each module calls, and to the
amendment before: each gap Xmip does not close itself says what closes it
outside Xmip today, and no word promises *not yet*. `xmip-core-report`
names no regulation; `xmip-core-operate`'s `reports::regulations`
composes the twenty-three, in order, into the Regulation Report of Xmip's
own list. Every
surface offers each by its name: `xmip_operate.h` section 25,
`xmip report --parameter`, `Get-XmipReport -Parameter` and the GUI's
choices, each tested over every choice.

Who decided what. The owner's: more regulations, the foreign ones first,
*all are good*; each regulation a module of its own and the move, *Sort
it*; KSF as found, version 3.1. The assistant's, for the owner to change:
which laws answer *Any more regulations?*; the exposure and safeguard
modules; each regulation's requirements, names, citations and order; the
reading that § 2713 reaches what § 2709 asks; and citing the EUCI Decision
in force from 2026-12-22 before that day.

## Amendment, 2026-12-09: the firewall is a module of its own

**Provenance.** The owner, 2026-12-09: *Prefer repos, modules instead of
baking things into an existing module or repo where functionality, enums or
objects does not belong*; and later the same day, *Let the rules go. As
long as Xmip works on 2026-12-16*, with the coordinator's word that a thing
sitting where it does not belong moves to the module where it belongs,
created without waiting.

1. **`xmip-core-firewall`, mounted at `module/core/operation/firewall`.**
   The firewall an environment declares is no configuration of Xmip's: no
   node is given it, and it stands in for the network's own (ADR-0028,
   amendment 2026-12-08, clause 2). Its reader, its openings and their
   directions, places and ends, `agrees`, `tried`, `let_through` and every
   crossing a node makes moved out of `xmip-core-configure`, where they had
   been written on 2026-12-08, into this module of its own, an operational
   capability beside `xmip-core-report`, which presents it.
2. **Configure never names it.** Placement binds each Location to the far
   end an opening names (ADR-0028, amendment 2026-12-08, clause 4) through
   a seam in configure, `placed::Gate`: the far end a placement is opened
   to, or none. The firewall implements it; `placed::at_far_ends` and
   `placed::far_ends::bound` take any gate or none, and their own test
   gives one of its own.
3. **Who reads it.** The runtime, for the direction each attempt crosses in
   and the crossings its library composes (`runtime::crossed`,
   `report::composed`); `xmip-core-report`, for the Firewall Quest; the
   System Tests, for the far ends' enforcement and the trial of every
   refused pair; and the root's `xmip-service`, for the slice step's
   binding and `--openings`. Each names it under the workspace key
   `xfirewall`, the root as `xmip-firewall`, as the x-prefixed keys do
   where a package's name would clash with a module's (ADR-0005, amendment
   2026-11-28).

Who decided what. The owner's: a thing goes to the module where it
belongs. The assistant's, for the owner to strike: the module's name and
mount, and the seam's name. The repository `xmip-io/xmip-core-firewall`
was created empty for it, and the module's history begins on the
template's tree.

## Amendment, 2026-12-09: the Proxy Quest

**Provenance.** The owner, 2026-12-09: *Firewall reporting is crucial.
Another report adjacent to firewall is Proxy*; *Xmip may reach, but
firewall and proxy settings make the rules for reach of Xmip*; *Reach or
accept*. Relayed by the coordinator; the decision is ADR-0079's.

1. **A twelfth Report, Proxy, a Probing report beside Firewall.** Its
   Quest, `ProxyQuest` (`proxy.rs` in `xmip-core-report`), takes no
   parameter and reads at the Firewall Report's three levels over the same
   crossings (`xfirewall::crossings`), each row named as the Firewall
   Report names it, its detail whether it was probed: each judged within
   the proxy settings, reach or accept, and each one through a proxy probed
   through it (ADR-0079 clause 5). The list is twelve where the amendment
   of 2026-11-12 made it eleven; Xmip's own list (`operate::reports::own`)
   sets Firewall and then Proxy after the Regulation Report, and every
   surface lists and opens them from the one list.
2. **The settings are the infrastructure's.** The Quest judges each
   crossing within the stand-in file the cluster's file names in
   `[environment] proxy` and each node's own `[proxy]`
   (`xmip-core-proxy`), handed in by whoever composes the installation
   (ADR-0068): the runtime's `report::composed`, which probes each proxy
   from where it runs, within three seconds a probe.
3. **Not mandatory.** The Firewall Report and the Security Report stay
   the two mandatory ones; the Proxy Report is listed on every
   installation all the same, as every Report is.
4. **In `xmip-core-report` until their modules are there.** Each Report is
   a module of its own beneath `xmip-core-report` (amendment of this date,
   *each Report a module of its own*); the Firewall and Proxy Quests'
   modules, `xmip-core-report-firewall` and `xmip-core-report-proxy`, wait
   for their repositories, which the owner creates. Until then `firewall.rs`
   and `proxy.rs` stay in `xmip-core-report`, answer in the one shape every
   opened Report answers, and are composed into Xmip's own list by
   `xmip-core-operate`, so nothing beneath the list names them.

Who decided what. The owner's: a Proxy Report beside the Firewall Report,
and the words *reach or accept*. The assistant's, for the owner to strike:
its place after Firewall in the list, its detail word, its verdicts' and
probes' words, that it is not mandatory, and the two Quests kept in
`xmip-core-report` until their repositories are created.

## Amendment, 2026-12-09: the Resilience, Security and Dependency Reports

The owner, 2026-12-09, of the Reports that answered *not yet available*:
*Let the rules go. As long as Xmip works on 2026-12-16*; and of where code
goes, *Prefer repos, modules instead of baking things into an existing
module or repo where functionality, enums or objects does not belong*.
The three Quests the amendment of 2026-11-12 listed beside the Regulation
Quest and the Firewall Report are built, each reading a cluster's
`cluster.xmip` whole:

1. **A Report presents; the reading is where its concern lives.** Each is
   a module of its own nested in `xmip-core-report`, which keeps the
   shared opening: `xmip-core-report-resilience`,
   `xmip-core-report-security` and
   `xmip-core-report-application-dependency`, the last named for its rows
   since `dependency` is the key architecture.toml lists a module's
   dependencies under. A platform service depends on no technology, so
   `xmip-core-operate`, the library every surface loads, lists the three
   among Xmip's own after the Firewall Report, each by its module's name
   and covers sentence, and carries the list into the runtime's, as the
   amendment *each Report a module of its own* above has it. Each holds
   its rows and words alone; what it presents is
   read by configure, the one reader of a cluster's file, and evaluated
   where the rule is: `placed::running` (where each piece of work runs,
   bound by hand or placed, with the work no node takes),
   `redundancy` (how many of each part stand), `residence` (the identity
   contexts each node's work runs under) and `dependency` (each
   Application's connections and gaps); ADR-0022's clauses 3 and 4 by
   `xcore::Residency`, beside the identity context.
2. **What a Quest is handed grows by two, each with a default**
   (clause 2): `Installation::cluster`, the cluster's file the node's
   configuration was sliced from, and `Installation::mechanisms`, the
   mechanisms the program composing it links (ADR-0068). The runtime hands
   in the file `open` read, where it is a cluster's, and
   `identity::authenticate::mechanism::declared()`. A node's own document holds no
   cluster, and the three refuse it, naming the cluster's file to open.
3. **The Resilience Report**, every single point of failure: a row per
   role, one for Xmip Storage, one for its standbys' lag and one per piece
   of work. A part only one node stands
   for, or none, is a gap, with the action declaring the role or the Node
   capability on a second node. Xmip Storage is a gap while a primary that
   vanishes is waited for, never replaced, until a witness is built
   (ADR-0056, amendment 2026-11-08; open problem 45), its action outside
   Xmip; a Send Port is a gap where a Message fails once its one Send
   Location has failed its retries, and evidence where it fails over to
   the next, losing nothing. A standby's lag is measured by the running
   primary, so the row says where every surface shows it.
4. **The Security Report**: a row per node, its contexts' classes the
   detail: each context with its class and its work, clause 3 and clause 4
   evaluated on
   them, and the work whose context the file does not say (ADR-0022,
   amendment of this date).
5. **The Dependency Report**: a row per Xmip Application, the
   integrations it groups, until the integration is the file's unit (open
   problem 64);
   what it connects counted, each connection said, and each gap with the
   action closing it: a design its node refuses, work no node takes, a
   step no Subscription routes to, a module a Work Process's node is not
   given, a Party that presents nothing. A Subscription's filter is not
   judged from the file, unlike the draft of 2026-11-11: a Work Process
   sets properties no Receive Port promotes, so only the running cluster
   shows a filter nothing satisfies. What only a running cluster answers —
   a node that runs, a secret or a certificate it holds, the Dead Message
   Queue — waits on the probe of a running node, *Left open* 4 of the
   amendment of 2026-11-10 (open problem 65, resolved in part).
6. **Each answers the one shape** of the amendments above: a `Whole`
   (`whole.rs`), the `Probe` its `Listed` entry holds, a Quest taking no
   parameter, its rows findings whose states are `State::WORDS`. It is opened as every Report on a
   cluster's file is, for one of its nodes — the node whose program the
   opening is audited under — and on every surface by the same section 25:
   `xmip report`, `Get-XmipReport` and the Reports view.

Who decided what. The owner's: the three built, and the placement. The
assistant's, for the owner to change: the rows of each, a part one node
stands for counted a gap, a Send Port without failover counted a gap, work
placed counted a Security gap, filters left to the running cluster, a
cluster's file opened for one of its nodes even where the Report reads it
whole, and the Dependency Report's module named for its rows.

## Amendment, 2026-12-10: one Report, Firewall & Proxy

**Provenance.** The owner, 2026-12-10: *I think you are mixing things up
Firewall & Proxy report. Not Firewall and Proxy report independently. A
user, developer, operator just wants to know what is blocked and why.
Firewall or Proxy*; and, naming it the same day, *Firewall & Proxy report,
please keep things short and singular, Items, Objects make multiples*.
Relayed by the coordinator, whose brief kept the attempts, the counts and
the far end's certificate, and the three modules as they are.

1. **One Report, Firewall & Proxy, in place of the Firewall Report and the
   Proxy Report.** The list is eleven again, as the amendment of
   2026-11-12 made it: Xmip's own list (`operate::reports::own`) sets
   Firewall & Proxy after the Regulation Report, in the Firewall Report's
   place, and it is mandatory with the Security Report, as the Firewall
   Report was; the Security, Resilience and Dependency Reports follow it
   (amendment 2026-12-09, *the Resilience, Security and Dependency
   Reports*). The Proxy Report is gone from every surface, and no surface
   answers to the name Firewall or Proxy. A name of more than one word is
   quoted on a command line, as *Throughput and latency* is:
   `xmip report 'Firewall & Proxy'`, `Get-XmipReport -Name 'Firewall &
   Proxy'`, and `?report=Firewall%20%26%20Proxy` in the Reports view's
   address.
2. **A row per crossing: open or blocked, by what, and why.** Each crossing
   a node makes or accepts is one row (amendment 2026-12-08, clause 1). Its
   state says what blocks it, if anything: *blocked by firewall and
   proxy*, *blocked by firewall*, *blocked by proxy*, *refused*, *open* or
   *not declared*, rows set out and tallied in that order, and within a
   state in the order the cluster's file makes them. Its detail, the
   *cause*, says why: the firewall's word, *open*, *closed* or *not
   declared*, beside the proxy's, reach or accept (ADR-0079, clause 5); a
   crossing inside the cluster says so. *Refused* is a crossing neither
   blocks that was attempted and refused; *not declared*, one no firewall
   and no proxy setting names. This replaces the seven states of the
   amendment of 2026-12-08, clause 5. In full, a crossing says what Xmip
   attempted across it, how often it was refused and when last (clause 4
   of that amendment), its proxy and who set it.
3. **Short and singular.** The row word is *crossing*, the detail word
   *cause*; only the items a Report lists are plural.
4. **The two judgments composed in one place.** `xmip-core-firewall` reads
   the firewall and holds each crossing to it (`Firewall::tried`);
   `xmip-core-proxy` judges each crossing within the proxy settings
   (`xproxy::judged`); `xmip-core-library-proxy` reaches and accepts
   through the proxies. The Firewall & Proxy Quest (`firewall.rs` in
   `xmip-core-report`) sets both judgments beside each crossing in its
   `found`, the one place they meet.
5. **Probed through its proxy when opened in full.** The list and the rows
   probe nothing over the network. One crossing opened in full, where it
   goes through a proxy, is probed through it, and the far end's
   certificate is its own or an inspecting proxy's (ADR-0079, clause 5). A
   probe resolves the proxy's name, which an operating system may take
   seconds to refuse, so a Report that answers at once asks no name it
   does not show.
6. **The Proxy Quest's amendment of 2026-12-09 is replaced** in its clauses
   1, 3 and 4: there is no twelfth Report, nothing is set beside Firewall,
   and one module waits for its repository, `xmip-core-report-firewall`,
   until which `firewall.rs` stays in `xmip-core-report`. Its clause 2
   stands for the one Report.

Who decided what. The owner's: one Report saying what is blocked and why,
firewall or proxy; its name, Firewall & Proxy; names short and singular.
The coordinator's: what each row answers, and the attempts, counts, the
far end's certificate and the three modules kept. The assistant's
drafting, for the owner to strike: the six state words and their order,
the cluster's file's order within a state, the word *cause*, and the probe
kept to the crossing opened in full.

## Amendment, 2026-12-14: Reports by name and individual regulation selections

Reviewing the Reports view, the owner asked *sort Reports by name*, then
*Report->Regulations needs sub selections for all the different regulations*.

- The shared listing answer, `xmip-core-report::answer::listed`, orders every
  Report alphabetically by its name, irrespective of kind or registration
  order. Module additions follow the same rule. Surfaces display that order;
  they keep no sorting rule of their own. This replaces the earlier ordering
  of existing-data Reports before probing Reports.
- Opening the Regulation Report offers every regulation the runtime lists
  as an individual selection, with a descriptive tooltip. The selected
  regulation is marked and kept in the address, including names with spaces.
  The GUI no longer compresses the choices into a comma-separated field.
- A host with the cluster configuration opens the selected Report as before.
  A host that names none still offers the selections and clearly explains
  where the Report can be opened; selecting a regulation grants no new
  capability to probe and does not fabricate a result.

The alphabetical order and individual regulation selections are the owner's
requirements. Keeping sorting in the shared answer and allowing selection
without an attached configuration are the assistant's implementation choices.

## Amendment, 2026-12-14: select some or all regulations for one run

The owner asked for a checkbox solution to run all regulations or just a
selection, then directed *We have the CRE, work from that*.

The Regulation Report offers a checkbox beside every runtime-listed choice,
Select all, Clear and Run selected. Existing single-choice addresses remain
available. A run opens each selected regulation through the existing Report
opening contract, with progress and a separate result or refusal for each;
a refusal does not discard the other results. Results remain evidence and
gaps, never a compliance verdict. No second regulation list or probing rule
is introduced. Without a cluster configuration the selection controls remain
available and Run selected explains why it cannot run. Verification uses the
CRE cluster configuration and its recorded snapshot where no roll is active.

The selection and CRE are the owner's requirements. Sequential execution and
collapsible results for each regulation are the assistant's UI choices.

Following the owner's request to use .NET 11's async facilities, the host
captures each probe's inputs on the renderer and schedules the synchronous,
thread-safe native opening away from it. The shared component awaits each
result. Stop requests cancellation after the current probe, preserving
completed results, and navigation cancels and drains the run. No native
cancellation or asynchronous ABI is invented; the existing Report contract
still owns the work.

## Amendment, 2026-12-15: single openings use Runtime Async too

The owner clarified that the new .NET async model must be used, beyond
enabling its compiler feature. The shared GUI now awaits single Report
openings through the same native dispatch as regulation batches. Inputs are
captured on the renderer, whose thread remains available while the native
call runs. A status announces the pending opening. Moving to another address
or cluster cancels queued work and discards a previous address's result;
an active native call finishes before the next opening begins. Page disposal
drains that call before the host disposes its services. The synchronous C ABI
and the runtime's Report ownership remain unchanged.

The requirement is the owner's. Scheduling the existing native call away
from the renderer, sequential draining and stale-result handling are the
assistant's implementation choices. Tests inspect the actual compiled
methods' Runtime Async metadata alongside the existing suspension and Stop
behavior tests; an evaluated MSBuild property alone is not evidence of use.

## Amendment, 2026-12-15: report collection belongs to its report repository

The owner reiterated: *Resource gathering for reports should be in their own
repos*. Each Report's collection and probing remain in its own technology
repository; the shared Report capability owns contracts and common answer
shapes, and the GUI owns scheduling and presentation. Shared facts are read
through the capability that owns them, without another parser or collector.
The runtime supplies its Installation adapter and composes runtime-owned
resources; it does not select or implement a particular Report.

The remaining exception, the combined Firewall & Proxy Report, moves from
`xmip-core-report/src/firewall` into `xmip-core-report-firewall`, mounted at
`module/core/operation/report/firewall`. Its findings, attempt correlation,
crossing names, probing and tests move together. It depends on the Report,
firewall and proxy capabilities. `xmip-core-operate` composes it; the runtime
uses it only in its development tests. No separate Proxy Report is restored.
This completes the extraction deferred in the 2026-12-10 amendment.

The placement is the owner's requirement and the existing architecture.
Moving the remaining implementation and replacing the shared capability's
test dependency on it with a generic probe are the assistant's choices.

## Amendment, 2026-12-15: Permission, Firewall & Proxy

The owner renamed the probing Report: *Permission, Firewall & Proxy*. This is its
single catalog name in the GUI, CLI, PowerShell and MCP, replacing the name of the
2026-12-10 amendment. It remains one parameterless probing Report, with its existing
crossing rows, causes and detailed probe evidence. The name makes permission
refusals part of the diagnostic intent alongside firewall and proxy blocks; it
does not turn an undeclared opening, a historic refusal or an unrun probe into a
proven current denial. Additional Service User and Group authorization work follows
the Party model the owner identified on the same day.

## Amendment, 2026-12-28: what is kept is read from `[retention]`

Problem 463 is resolved for the audit (ADR-0040, amendment of the same day),
and the requirements asking how long it is kept read the window:

| Requirement | What the probe finds now |
| --- | --- |
| Logs kept (NIS2) | Evidence with any window: the period is set in advance. |
| Access information kept (EHDS) | Evidence from 1,096 days, three years with a leap day. |
| Logs kept at least six months (AI Act) | Evidence from 184 days, for what Xmip's audit records; the system's own logs are the deployer's to keep. |
| Access checked systematically and repeatedly (PDL) | A gap still, for the checks are the care provider's; from 1,827 days, five years with two leap days, its action on the window falls away. |
| Kept seven years (Bokföringslagen) | A duty outside Xmip, whatever the window: Xmip's audit is no accounting archive. |
| Storage limitation (GDPR) | A gap still: `[retention]` limits the audit, and nothing limits the Messages (problem 723). |

A shorter window, or none, is a gap whose action is a change to the node's
configuration, `retention.audit`. A node whose audit the Storage nodes it
lists keep is a gap saying that theirs says it.

Provenance: that a window at least as long as asked is evidence and a shorter
one or none a gap is the problem's own record, which the owner asked to be
fixed on 2026-12-28; the days, and leaving Bokföringslagen a duty, are the
assistant's.

## Amendment, 2027-01-01: what the machines themselves need is in the Report

The owner, 2026-12-30: *If you are dealing with firewall ports, bring the
knowledge back to the Xmip proxy and firewall report.* The Permission, Firewall &
Proxy Report said every port the nodes open to each other and every far end's,
and nothing of what a node's machine cannot do without (problem 747). Each node
now has these crossings too, all outbound:

| To | Which nodes | Where |
| --- | --- | --- |
| Its name server, the machine `[environment] domain_controller` names | every node | 53 over UDP and TCP |
| Its domain controller, the same machine | those whose machine runs Windows | TCP 88, 135, 389, 445, 464, 3268 and 49152-65535; UDP 88, 123, 389 and 464 |
| The way out, through the machine `[environment] gateway` names | those that declare `online` | any port |

- **Open or blocked as the others are.** The firewall's file opens them in
  `[[infrastructure]]`: `to` a machine and its `ports`, or `through` one, to
  every node or to those `from` names. They are not `[[openings]]`, for an
  opening is a Node capability that places a Location, and its far end is one
  every Location is tried against.
- **The two files are held to each other.** An infrastructure naming a machine
  `[environment]` does not name, or a node the cluster does not have, is refused
  as an opening is.
- **No proxy carries them**, so none is said to block them, and nothing is
  counted across them: the runtime counts at its Locations.
- **LDAP over TLS, 636 and 3269, is left out.** Microsoft says it is opened only
  where it is used, and Xmip's machines do not.
- **A cluster whose file names neither machine has none of these rows.**

The ports are Microsoft's: *How to configure a firewall for Active Directory
domains and trusts*, its table for Windows Server 2008 and later, read 2027-01-01
(<https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/config-firewall-for-ad-domains-and-trusts>).

Provenance: that the Report says them, and the three it was to say, are the
owner's and the problem's; the table of the file, its words and the choice of
ports are the assistant's.
