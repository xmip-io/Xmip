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
- Concepts: Quest; the Regulation Quest; regulation; requirement; evidence; gap; GDPR; erasure, of the identity; every Report in one list; the Dependency Quest; PDL; the CLOUD Act; e-Evidence; the Data Act; the AI Act; exposure, never a verdict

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
(amendment 2026-12-08). The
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
   name is held. Nothing in the set is a closed list.
5. **A requirement's state is Xmip's own fixed answer:** `Evidence`, `Gap`
   or `NotApplicable`, a closed enum. A `Finding` holds the state, what it
   says in words, what is `Behind` it — a Location by side and name, a
   Stream by its identifier, a setting by its key and value — and the
   `Action`s that close it. Only a gap carries actions, at least one: a
   change to the configuration (`Configure`, the setting and what to make
   it say), something done outside Xmip by whoever owns it (`Outside`), or
   `NotYetAvailable`, saying that what would close it is not yet available
   in Xmip.
6. **Three levels.** What the Quest returns, `Probed`, is the first level:
   the regulation's name and title and its `Tally`. `rows()` is the second,
   a `Row` per requirement with its citation and state. `requirement(name)`
   is the third, the `Found` requirement with its finding in full.
7. **Where a regulation's requirements come from.** From the regulation's
   own text: each requirement cites the article it rests on, checked
   against the published text, and its probe reads only what the
   installation can answer. A requirement Xmip cannot support is shown as a
   gap whose action says *not yet available in Xmip*, never left out and
   never answered by guess.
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
| Throughput and latency | Report | Not yet: the nodes measure it |
| Capacity | Report | Not yet |
| Expiring certificates and secrets | Report | Not yet |
| Parties | Report | Not yet: no reader presents them; the Topology draws them |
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
the runtime's document whole. In the GUI, the assistant's as well: the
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
   the record that builds it sets who may open it.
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
2. **Two levels.** The cluster's nodes, with a tally of each state; and a
   row per crossing in full, which opens none further, so opening a row is
   refused in words.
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
6. **Every answer names its columns.** A probed answer carries `columns`,
   each a key, a heading and what it means, the Regulation's too, so every
   surface draws the rows of any Quest without a list of its own, each
   heading's tooltip what the column means and each row's what the runtime
   said of it. Attempts and refused are numbers, or null where not
   counted; the last attempt is RFC 3339 in UTC, or null. It reaches every
   surface in order: the ABI's `xmip_report_v1`, `xmip report`,
   Get-XmipReport and the Reports view on the web and the Desktop.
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
Xmip attempts. The coordinator's: its columns, the attempts recorded at
the transport, carried in Xmip Storage and published. The assistant's
drafting, for the owner to strike: the folder strike and the folder denial
of clause 7; the seven state words and their order; *not counted* for the
crossings inside the cluster; two levels; and `columns` in every answer.
Left open: an inbound attempt the machine's firewall drops never reaches
a node, so it is the firewall's log to read (open problem 454).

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
mount, and the seam's name. Left open: the repository
`xmip-io/xmip-core-firewall` is to be created from the template on
GitHub, which the owner does; the module's history begins on the
template's tree, so its branch lands on the repository as created.

## Amendment, 2026-12-09: the Proxy Quest

**Provenance.** The owner, 2026-12-09: *Firewall reporting is crucial.
Another report adjacent to firewall is Proxy*; *Xmip may reach, but
firewall and proxy settings make the rules for reach of Xmip*; *Reach or
accept*. Relayed by the coordinator; the decision is ADR-0078's.

1. **A twelfth Report, Proxy, a Probing report beside Firewall.** Its
   Quest, `ProxyQuest` (`proxy.rs` in `xmip-core-report`), takes no
   parameter and reads at the Firewall Report's two levels over the same
   crossings (`xfirewall::crossings`): each judged within the proxy
   settings, reach or accept, and each one through a proxy probed through
   it (ADR-0078 clause 5). The list is twelve where the amendment of
   2026-11-12 made it eleven; `Reports::standard()` sets Proxy after
   Firewall, and every surface lists and opens it from the one catalog.
2. **The settings are the infrastructure's.** The Quest judges each
   crossing within the stand-in file the cluster's file names in
   `[environment] proxy` and each node's own `[proxy]`
   (`xmip-core-proxy`), handed in by whoever composes the installation
   (ADR-0068): the runtime's `report::composed`, which probes each proxy
   from where it runs, within three seconds a probe.
3. **Not mandatory.** The Firewall Report and the Security Report stay
   the two mandatory ones; the Proxy Report is listed on every
   installation all the same, as every Report is.

Who decided what. The owner's: a Proxy Report beside the Firewall Report,
and the words *reach or accept*. The assistant's, for the owner to strike:
its place after Firewall in the list, its columns, its verdicts' and
probes' words, and that it is not mandatory.
