# ADR-0070: An audit record holds what it audits

- Status: Accepted
- Accepted: 2026-10-09, the owner, in the words quoted below
- Date: 2026-10-09
- Related: ADR-0062 (every Xmip tool audits), ADR-0063 (data at rest),
  `runtime-model.md` section 16 (Audit, retention and archiving)

## In brief

- Theme: Operating Xmip
- Subject: What an audit record shows of the Message and Stream it audits
- Name: An audit record holds what it audits
- Order: 21
- Concepts: Audit; tamper evidence; Stream digest; audit database; MariaDB

**An audit record spells out the Message it audits, in full, as it was at
the audited event, and its Stream's bytes with their digest, so the copy is
verified when it is read (amendment 2026-10-09). Each audit record carries
the digest of the one before it, so a deleted, changed or reordered record
is found.**

## Context

The owner, 2026-10-09: *In an Audit you can't have references, it should be
spelled out. So no references, if not needed* — and the same day, of the
kept audit table: *I can't see that the audit record contains the actual
message and stream. … If authorities want to do Auditing, they need to see
the untarnished data in the Audit log, what do you propose?* Until then
`runtime-model.md` said Audit *uses retention to show Messages and their
Streams at audited events*: a reference to content nothing guaranteed was
still there, or unchanged. The proposal below was accepted: *So let's go with
that for now.*

## Decision

1. **The Message is spelled out.** An audit record of an act on a Message
   carries that Message in full — its context, promoted properties,
   sections and generation — as it was at the audited event.
2. **The Stream is spelled out too.** The record carries the Stream's
   bytes, and its SHA-256 digest and length so the copy can be verified;
   each audited Stream is a row of its own beside its bytes, with its
   identifier, length, digest and chunk count (amendments 2026-10-09).
3. **A Stream named by an audit record is held in it**, its bytes in the
   record (clause 2), so the audit needs no retention to hold a Stream
   (amendment 2026-10-09).
4. **A Stream read for an audit is verified** against the digest its record
   carries; a Stream that does not match is reported as not the audited
   one, in words.
5. **The audit log is a chain.** Each audit record carries the digest of the
   record before it; a verification reports the first place the chain
   breaks.

## Not decided

- what an auditor is given to read a held Stream, and under which role;
- whether a node's records in its program's `audit.toml` and those Xmip
  Storage keeps for it are one chain: they are two, one in each log, today;
- that a record deleted from the end of a chain is found: nothing outside
  the chain holds where it ends;
- a surface for the chains Xmip Storage keeps: no surface reads a kept
  record yet.

## Consequences

- The kept `audit` table gains the previous record's digest, and each
  audited Stream a row of its own beside its bytes, with its length, chunks
  and digest; the Message travels in the audit record.
- The writer computes the digest as it writes the Stream, from the bytes
  that pass through it once.
- Built, 2026-10-09: clauses 1, 2 as amended and 4. A record of an act on a
  Message — a Publication, a Replay — carries the Message in its one binary
  form (`persist::storage::Audited`); the writer keeps the digest in the
  Stream's own record (`ledger::write_stream`); the audit keeper copies the
  chunks of every Stream the Message's Sections are over beside the kept
  record, one at a time and a shared Stream once, into the
  `audit_stream_chunk` table, and writes each Stream's row of the
  `audit_stream` table — its length, chunks, digest and when it was written,
  in clear columns — in the record's own write; a read is held to both (`persist::storage::ChunkReader::audited`). A node runs the
  keeper since 2026-12-27 (amendment below), and no surface reads a kept
  record (`estate-map.md`, `audit-keeper`).
- Built, 2026-10-10: clause 5 as amended, one chain per writer, and the body
  in chunks (amendment below). The writer is `Origin::writer` in
  `xmip-core-audit`: the location a process declared where it is a node's,
  else the program's name. A record carries its number in its writer's
  chain, the SHA-256 digest of the record before it there (none, zeros, for
  the first) and its own, taken over its canonical form, which holds the
  number and the digest before it. In a program's `audit.toml` the file sink
  forms the chain as it appends, holding `audit.lock` beside the file, and
  reads where the writer's chain stands from the file's end — so a restarted
  program goes on from its last record; the canonical form is the record's
  TOML table without the line of its own digest. In Xmip Storage the audit
  keeper forms it as it keeps each record, once by its identifier and in
  the order written, the head of each writer's chain kept in the
  `audit_chain_head` table in the record's own write; the canonical form is the kept row — every column but its own
  digest and the keeper's time — and the record of every Stream it carries,
  the body inside it through its digest (`persist::storage::chain_digest`).
  The `audit` table lays out `writer`, `position`, `previous_digest` and
  `digest`, indexed on the writer and the number. One walk,
  `xmip-core-audit`'s `audit_chain::walk`, says the first place a chain
  breaks — a record deleted, changed or out of order — or that it is whole,
  in words; `xmip audit --verify`, `Get-XmipAudit -Verify` and the Audit
  view's *verify chains* walk the chains in the file, through
  `xmip_audit_read_v1`'s `verify`, and the runtime's
  `ledger::verify_audit_chain` walks one Xmip Storage keeps. Verifying reads
  no payload, so an Observer may: it is a reading, and ADR-0009's amendment
  of 2026-09-06 lets an Observer read every monitoring surface.
- Built, 2026-10-12: the seal of an interrupted write. Every table the
  file sink appends ends with a blank line, so a file that ends otherwise
  ends in a record whose write was interrupted, or is still going on. The
  next append, holding `audit.lock`, does not write onto it: it keeps those
  bytes as written and ends them with a comment line and a blank line
  (`audit_fragment::SEAL`), so they stand as a fragment of their own, in no
  chain, and the record it appends continues its writer's chain from the
  last complete record. Nothing is truncated or deleted. A verification
  reports each fragment per file, apart from the chain verdict, in one
  sentence: FAILED for a sealed one, UNFINISHED for the file's end no
  append has sealed yet (`xmip_audit_read_v1`'s `fragments`, .NET's
  `AuditFragment`); `xmip audit --verify` exits 1 on a sealed fragment
  as on a broken chain, and not on an unfinished end. Decided by the
  owner, 2026-10-12: *Let's keep it as built*. The record appended after a
  seal takes the number the interrupted one would have had, since that one
  was never written whole and never confirmed to its caller. Hand-sealing a
  cut last record is not caught beyond its FAILED fragment: that is the
  end-of-chain gap this record leaves undecided, and the seal does not
  widen it.

## Provenance

The owner's words of 2026-10-09, quoted in Context, recorded the same day.

## Amendment, 2026-10-09: the Stream is spelled out too

The owner, the same day: *Go ahead Audit has to be spelled out, could be in
another storage solution if that helps.* Clause 2 is replaced: an audit
record carries its Stream's bytes, not a digest of them; the digest stays,
so the copy can be verified. Clause 3 falls away: the audit no longer needs
retention to hold a Stream. Where audit is kept may be a storage of its own
if that helps: the audit database (amendment 2026-10-10, *audit is a
database of its own*).

## Amendment, 2026-10-09: the whole of it goes to audit

The owner, asked whether each audited Stream's digest and length should be
visible rather than sealed in the record: *Yes, when the Xmip Core or its
Providers use the Audit functionality the whole shebang goes to audit. How
else could a serious government, bank or insurance company work?* An audit
written by Xmip's core or by any provider's module carries everything it
audits, laid out where a column can hold it: each audited Stream is a row of
its own beside its bytes, with its identifier, length, digest and chunk
count.

## Amendment, 2026-10-10: one chain per writer

Asked what the majority of auditing rules say, the owner chose to follow
them: *Go with that.* PCI DSS requirement 10, ISO/IEC 27001 control 8.15,
NIST SP 800-92 and SP 800-53 (AU-9, AU-10) and SEC 17a-4 prove a log's
integrity and completeness per log source, and AWS CloudTrail, Certificate
Transparency and RFC 5848 chain or sign per writer; none keeps a chain per
transaction. So every audit record sits in exactly one chain, its writer's —
the node's, or the program's where no node writes it — and a Journey's, a
thread's or the cluster's trail is found by its identifier across those
chains, each proven intact.

## Amendment, 2026-10-10: the body is kept in chunks

The owner: *The audit body has to be like the stream, in chunks.* A kept
audit record's body — its record and the Message it carries in full — is
kept as a Stream is: beside the record's row in a chunk table of its own,
`audit_body_chunk`, by the record's identifier and the chunk's number, in
chunks of the size the runtime writes a Stream in (`ledger::CHUNK`), written
in the keeper's write, its length, chunks and SHA-256 — taken as the chunks
pass — laid out in the row, and read back a chunk at a time, held to its
length and digest, never whole (`persist::storage::ChunkReader::audit_body`).
The record's digest in its writer's chain covers the body through that
digest.

The owner, the same day: *every type of data goes into dedicated tables,
dedicated columns.* The body's chunks are a table of their own, never
shared with `audit_stream_chunk` or the Ledger's `stream_chunk`; what is
shared is the code that reads chunks (`ChunkReader`), not a table.

## Amendment, 2026-10-10: audit is a database of its own

The owner: *The audit part might be better off in its own database so it can
be hosted on a different set of nodes, different storage*, and *So the
02-databases.sql script has to be re-engineered into statements per data
domain.* The first amendment of 2026-10-09 allowed audit *a storage of its
own if that helps*; this takes it up. Audit is a third data domain beside
the runtime and the administration databases: the **audit database**,
`xmip_audit`, holds every kept audit table — `audit`, `audit_chain_head`,
`audit_body_chunk`, `audit_stream` and `audit_stream_chunk` — and the
administration database holds none of them. The audit keeper moves each
record from the runtime database, where it is first written, into the audit
database (`persist::storage::schema`, `Database::Audit`).

- **On an embedded Storage node** the audit database is a store of its own
  on the administration database's engine, SQLite (ADR-0015, amendment
  2026-10-01; `deployment-model.md` section 7: *RocksDB is the first
  storage for audit records, then transferred to SQLite*), beside the
  other two, `<data>/storage/audit.sqlite`, unless its configuration says
  otherwise (the next amendment).
- **IT's scripts are per data domain** (`deploy/database/<server>/`):
  `01-roles.sql` on every server, then `02-<domain>-database.sql` and
  `03-<domain>-schema.sql` for each domain a server holds;
  `02-databases.sql` is deleted.

`deployment-model.md` section 7's "two databases" is extended to three, not
contradicted: the runtime and the administration databases stay separate,
and audit leaves the second for a database of its own. Not decided: whether
the audit database is served by a separate set of Storage nodes, which a
node would reach by a list of its own.

## Amendment, 2026-10-10: each data domain is a table of its own

Asked how the three data domains are configured in the Cluster TOML, the
owner: *I would do it like runtime, storage, connection string. Same for
audit and administration*; shown the form, *Yes, better.* Each domain is a
table of its own, `[runtime]`, `[administration]` and `[audit]`, each with
`storage`, the technology its database is kept on — `rocksdb`, `sqlite`,
`postgresql` or `mssql`, the ones Xmip Storage has today
(`persist::storage::database::Technology`) — and `connection`: on an
embedded engine the store's path, relative to the configuration file; on a
database server the server's own connection string, PostgreSQL's
`host=… port=… dbname=… user=…` and SQL Server's
`Server=…,<port>;Database=…;User Id=…`.

- **Each domain may be on another technology and another server.** The
  rule that the databases are on one kind of server is deleted; two
  domains naming one database on one server are still refused.
- **A table left out keeps the default it had**: the embedded Storage
  node's own, `rocksdb` at `<data>/storage/runtime`, `sqlite` at
  `<data>/storage/administration.sqlite` and at
  `<data>/storage/audit.sqlite`.
- **The connections leave `[storage.database]`**, which keeps the secret
  the password is kept under and the trust anchor; `[store]` keeps the key
  store.
- **Embedded, the engines stay as ADR-0015 rules**: `rocksdb` for the
  runtime database, `sqlite` for the other two; another is refused in
  words.
- **A database server's backend is not built yet**, so a node naming one
  for a domain is refused as it starts, in words.

Not decided: whether one `[storage.database]` secret serves domains on
different servers, or each domain names its own.

## Amendment, 2026-10-12: MariaDB beside PostgreSQL and SQL Server

The owner: *Can MariaDB be a contender to PostgreSQL and MSSQL so make it a
provider for Storage nodes and create scripts for it.* A data domain's
`storage` may now also name `mariadb`, so the words are `rocksdb`, `sqlite`,
`postgresql`, `mssql` and `mariadb` (`persist::storage::database::Server`).

- **Its connection is MariaDB's own form**, the keywords of its
  Connector/ODBC: `Server=<host>[;Port=<port>];Database=<database>
  [;User=<login>]`, the port 3306 where it is left out; nothing else is
  read, no password and no option.
- **Its scripts are generated from the one schema definition** as the
  other two servers' are (`persist::storage::schema`, `schema/dialect.rs`;
  `deploy/database/mariadb/`): the same tables, columns, keys and indexes
  and the same two roles, in MariaDB's dialect — InnoDB, `utf8mb4`
  compared byte for byte, a database being its own schema, every
  identifier in backticks. MariaDB keeps no partial index, so the index
  filtered by a flag on the other servers holds every row there. The login
  is made `REQUIRE SSL` and locked until the operator sets its password.
- **Its backend is decided, not built**, as SQL Server's is: a node naming
  `mariadb` for a domain is refused as it starts, in words.

## Amendment, 2026-11-13: clause 5's chain is formed by one rule

The owner, 2026-11-13: *Do we have all code in the modules, repos that we
should. This is a refactoring statement*. Clause 5's chain was formed twice:
by the file sink (`xmip-core-audit`, `audit_chain` and `file_chain`) and by
Xmip Storage's audit keeper (`xmip-core-persist`, `storage::chain`), each
starting a writer's chain, taking the next number and the digest before it
from its head and digesting with `sha2` on its own. The walk that verifies
was already one, the audit capability's.

- **The rule is `xcore::audit_chain`**, in the crate every log already
  takes: a writer's first record is number 1 after `FIRST`, the zero
  digest; `Head::next` gives each next record its number and the digest
  before it, `Head::after` the head once it is written, `Head::bytes` the
  head as Xmip Storage keeps it (the number, eight bytes big-endian, then
  the digest); `digest` is the SHA-256 of a record's canonical form, the
  estate's one (`codec::digest`), and `written`/`read` its 64 lower-case
  hex digits. `xmip-core` takes `xmip-core-library-codec` under its `std`
  feature only (ADR-0058 clause 3, as amended), so a microcontroller's
  build carries none of it.
- **Each log keeps its canonical form**: the file sink a record's TOML
  table without its digest line, Xmip Storage a kept record's row and the
  Streams it carries. The walk (`audit_chain::walk`, `Walker`, `Verdict`)
  stays the audit capability's.
- **No byte changes.** A chain written before verifies after: two golden
  tests hold the digests of a file record chained twice and of a kept
  record carrying a Stream, written against the code before the move, and
  the estate's own `audit.toml` — 22 chains, 14 965 records — walked whole
  before and after. `sha2` leaves `xmip-core-audit` and
  `xmip-core-persist`.

Provenance: the placement audit found it; the home in `xmip-core` is the
coordinator's choice, the `Head` type the assistant's drafting,
2026-11-13, for the owner to overrule.

## Amendment, 2026-11-16: the file sink's chain is the file technology's

The file sink left `xmip-core-audit` for a repository of its own,
`xmip-core-audit-file` (ADR-0062, amendment of this date). Clause 5 in
`audit.toml` is formed there now: where each writer's chain stands, read
under `audit.lock` (the crate's `chain`), and the one writer of a process
that appends each record after its writer's head and seals a table a write
left unfinished before it (`writer`). Everything else of clause 5 stays
where the amendment of 2026-11-13 put it: the rule, `xcore::audit_chain`;
the canonical form, `AuditRecord::chained`, and the seal's words,
`audit_fragment`, the audit capability's; the walk, `audit_chain::walk`,
and every verification, unchanged. The chain under the lock and the sealed
fragment behave as before, and the crate's tests hold them: a whole chain
verifies, a deleted, changed or reordered record is found where it is, a
writer started again goes on from its last record, two writers' chains
are each their own, and an interrupted record is sealed apart and the
chain goes on from the last whole one.

## Amendment, 2026-12-27: a delivery is audited, and names its Message

`runtime-model.md` section 16 lists *Send Port*, *Send Location*, *Automatic
Retry result*, *Success* and *Failure* among what is audited by default, and
no send wrote an audit record: a delivery was on its Journey alone. The
owner, 2026-12-27, of the stress level Panic: *The requirement for passing
stress level Panic is that things still get Audited*, and then: *yes, build
the delivery audit record before 701 lands.*

- **Each pass of a send writes one audit record**, `send`: *Finished* where
  it was sent, *Execute* and a warning where it is tried again, *Failure*
  where it failed. It names the Journey, the Message, its Stream and its
  length, the Send Port, the Send Location it stands at, the tries, and
  says in words what came of it (`runtime::ledger::delivered`).
- **It is written in the hand-on's one write** (`HandOn::audit`): the
  result and its record are kept together or not at all. A hand-on asked
  again because its answer was lost audits nothing twice, and one whose
  claim is another's audits nothing.
- **It carries neither the Message nor its Stream**, an exception to clauses
  1 and 2. The owner's words were *no references, if not needed*. Here one
  is: a Message is never changed, and the record of its Publication holds it
  and its Stream in full under the same identifiers, so spelling them out
  again would keep every Stream once more for each delivery and each try.
  The owner left the choice to the assistant: *Do as you see fit*.
- **It costs a send about 35 microseconds** of the processor's time, 546 to
  582 in a backlog of 2,000 sent side by side, the same in three rounds, and
  no disk sync more.

Not changed: nothing runs the audit keeper in a node yet, so these records
wait in the runtime database beside a Publication's (open problem 719).

## Amendment, 2026-12-27: the primary keeps the audit, a page at a time

`keep_audit` moved a record from the runtime database to the audit database
and no node called it, so every Publication, Replay and pass of a send left a
record in the runtime database for good (open problem 719). The owner,
2026-12-27: *fix problem 719 next*, and, of the runtime: *timers is not a
solution, events are.*

- **The write that fills a page wakes the keeper.** The Storage node's writer
  says where the audit sequence stands and when that is durable, and the
  keeper waits on that alone, until 256 records wait. It copies no record
  before the record's own write is durable, so the audit never holds what a
  crash took back.
- **The primary runs it**, on a thread of its own for as long as it is the
  primary, and a lone Storage node for as long as it is open. The audit
  database is copied to the standbys as the other two are, so the one that
  takes over goes on from the last page. A page under way is an operation a
  stop waits for; what waits after it is kept by the next primary.
- **A page costs one sync.** Up to 256 records, or 4 MiB of bodies and
  Streams, go in one synced write of the audit database, and they leave the
  runtime database in the batch its writer commits next for someone else.
- **Fewer than a page wait where they were written**, durable there. Kept as
  each was written, a file through a node took 49 ms at the median where it
  took 40, on a computer whose storage syncs in 10 ms: its own writes waited
  behind the keeper's syncs. A page at a time it takes 40 again, and Xmip's
  own share stays 0.5 ms; one file in about a hundred waits behind a page's
  sync. So a quiet node's latest records are in the runtime database, and who
  reads the audit reads both.
- **SQLite's log is moved into its file by no write.** The audit database is
  SQLite, which left to itself moves its log into the file, with two syncs,
  inside the commit that finds a thousand pages there; a page of audit records
  is that many. The standby took 100 ms for each page, and every Message
  waiting for its confirmation waited behind it. The engine now moves the log on a thread and a connection of its
  own, woken by the write that fills it, and its `sync` is one synced commit
  where it was a checkpoint of the whole log.
- **Shipping to a standby waits for no page.** A write holds its database's
  lock until it is synced, and handing the runtime database's writes on looked
  into the audit database under that lock. Where each database stands is now
  read without it (`Copies::standing`).
- **What it still costs.** At the stress level Chaos, on one computer whose
  storage all twelve nodes share, five minutes carried 27,900 files with the
  keeper and 30,800 without, 9 % fewer; 25,600 before the two changes above.
  With the audit database in RocksDB instead it was 27,300, so the engine is
  not what costs. Each record is written a second time, on both Storage nodes.
- **Exactly once, as before.** A crash between the two writes leaves a page
  in both databases, and each record is found by its identifier.
- **Nothing is passed over.** A record that cannot be kept — its Stream gone —
  stays where it is, with those after it; the Storage node says why, and the
  next record written has it tried again. Skipping it would leave a hole that
  only a check of the whole audit finds.
- **The System Test reads both**, what is kept and what waits
  (`Embedded::written_audit`), so a run is judged by every record written.

Not changed: a program's own records go to its `audit.toml`; no surface reads a
kept record. No window ended one then; since 2026-12-28 `[retention] audit`
does, by archiving it (ADR-0040).

Provenance: the owner asked for the problem to be fixed, with the lean of its
record, the primary, and gave the rule of events over timers; the page, its
bounds, what a failure does and how SQLite's log is moved are the
assistant's, 2026-12-27.
