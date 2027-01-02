# Xmip — Closed Problems

What has been done: each problem the register once held as open, with what
resolved it and when. Nothing here is work. What is still to be done is
[`open-problems.md`](open-problems.md), and nothing else is there (the owner,
2026-12-31: *open-problems.md should only contain open problems*).

A problem moves here, whole and under its own number, in the change that
resolves it, and the last one closed comes first. `test/OpenProblem.Test.ps1`
holds it.

## 735. A Schematron finding its author marked as a warning refuses the Message — **Resolved**

Peppol's and the European invoice's rules mark some
findings `flag="warning"`, and a sender is not to be refused for one.

Found 2026-12-29 putting `schematron` on the XML engine, which reads `role` and `flag`.
A `ValidationIssue` carried no severity, so every finding was a departure.

**Resolved 2027-01-02.** An issue is an error, a warning or information, and a
Xmip Message is refused by an error alone (ADR-0042, amendment 2027-01-02). `schematron`
reads the author's `flag`, `role` or `severity`, an assertion's own before its rule's,
and what is not marked is an error. The C ABI's diagnostic says it too. What is let
through is audited as `contract.warned`, with the codes of the rules and never the
content, and every surface that reads the audit shows it. `arrival/tests/warned.rs`
in the runtime holds it.

## 740. A node that validates carries every format there is — **Resolved**

Xmip's footprint is to be as small as possible, and a node that
reads one format carries twenty.

The owner, 2026-12-29: *Xmip's footprint shall be as small as possible. That is
why we are in Rust.* `receive-contracts` is one switch: it links
`xmip-core-unit`, and with it every contract, every path language, both XSLT
engines and OpenPGP. A site names its transports and its routes one by one
(`technologies`), and these it cannot. Measured that day, a personal computer's
node built for release with the switch on, stripped: 37.6 MB before XPath 3.1,
XSLT 3.0, XML Schema 1.1 and Schematron, 46.8 MB with them, 44.8 MB without the
`xrust` engine beside Xmip's own. Built for size, the XML engine takes 2.0 MB
less and checks Schematron's rules 37 percent slower, so it is built for speed.

**Resolved 2027-01-02.** A site names its contracts, paths, transformation engines and
OpenPGP as it names its transports, and the node links those alone (ADR-0015,
amendment 2027-01-02). The switch was worse than it looked: no site turned it on, so
a node built for one could validate nothing. On Linux, as it ships, the program for
`personal-computer` is 54.9 MB with everything and 46.4 MB with what it names. A
design naming what the node was not built with is refused in words, and
Xmip.Test.Module builds the site and holds it to the size its file says.

## 737. A Message is parsed anew by each step that reads it — **Resolved**

A Message with ten promoted properties is parsed ten
times, and the time counts against the millisecond.

Found 2026-12-29 checking the order of parsing, validation, addressing and
transformation (`runtime-model.md`, section 20): `Check::apply`
(`runtime/src/receiving/contracts/execute.rs`) makes a new `path::Content` for
every Promote, so the form a path parses is shared by none of them, and the
Contract before and the Transform after each parse the same Stream again.

**Resolved 2027-01-02.** A Xmip Stream's parsed form is kept beside it while its steps
and the routing run, and Validate, Promote, Demote, Transform and a Xmip Subscription's
filters take the same one (ADR-0066, amendment 2027-01-02). Measured with a schema
bound, two Promotes and a last step: JSON of 2.3 KB 135 µs before and 52 µs after,
XML of 1.9 KB 446 µs and 268 µs.
`arrival/tests/parsed_once.rs` in the runtime holds it. A step that makes a new
Xmip Stream has it parsed anew, so two Demotes after each other parse twice.

## 749. The Linux node program is 516 MB, and 470 of them are for a debugger — **Resolved**

Whoever compares Xmip with what they run today sees the
size of what they install, and the owner wants the smallest footprint.

Measured 2026-12-30 on the package for AlmaLinux 10: `xmip-service` is 516 MB,
of which the program itself is some 40; the rest is debugging information,
and the package 216 MB. On Windows the program is 27 MB, its debugging
information in a file of its own that is not shipped. The release profile asks
for line tables alone, which name the file and line in a failure's report;
what fills the program is most likely the C and C++ libraries built beside it,
RocksDB the largest, compiled with all of theirs.

**Resolved 2027-01-02.** What ships carries no debugging information, on any
system (ADR-0018, amendment 2027-01-02). On Linux, built for the site
`personal-computer`: `xmip-service` 522.7 MB before and 35.3 after, `xmip` 74.2
and 12.7, the runtime library 106.1 and 17.6, and the three packed with gzip
207.3 and 25.9. A package is refused where a program is larger than it ships at,
and `test/ProgramSize.Test.ps1` holds it. macOS has the same profile; nothing was
built there.

## 748. A machine made on Proxmox has a host key the deployment does not know — **Resolved**

Whoever logs in to a node as the guide says is told that
its host key has changed, as if somebody stood between.

Found 2026-12-30 on the virtual machines of the Common Recommended
Environment. `Deploy-XmipEnvironment` makes each AlmaLinux machine's SSH host
key before the machine, and its state's `known_hosts` holds exactly those. A
machine installed by a kickstart is given its key; one made on Proxmox from a
template makes a key of its own, so every login checked against that
`known_hosts` is refused. The deployment went through because each machine's
key had been read by hand and held against its network card.

**Resolved 2027-01-01.** Every machine on Proxmox is given the key its
deployment made, Linux by cloud-init at its first start and Windows through its
guest agent (ADR-0015, amendment 2027-01-01). Proved on Proxmox VE with one
AlmaLinux 10 machine and one Windows Server Core machine made by
`Deploy-XmipEnvironment`: each answers with the key in the state's
`known_hosts`, and the login of `deploy/dsc/README.md` works on each with strict
checking. Nothing of the keys was left on the Proxmox host or on the Linux
machine's cloud-init drive. A machine made before this has its own key still, and
is refused until it is made again.

## 747. The Firewall & Proxy Report leaves out what the machines themselves need — **Resolved**

Whoever opens a network's firewall reads the Report.

The owner, 2026-12-30: *If you are dealing with firewall ports, bring the
knowledge back to the Xmip proxy and firewall report.* The Report says every
port the nodes open to each other, the witness's and the cluster authority's
among them, and every far end's. Deploying the Common Recommended Environment
on Proxmox showed what else a node cannot do without: its name server, port
53 over UDP and TCP, where the far ends' names come from; for a Windows
machine its domain controller; and the way out through the gateway. The
cluster's file names all three in `[environment]`, and the Report says none.

**Resolved 2027-01-01.** The Report has a row for each: every node's name server
at port 53 over UDP and TCP, a Windows machine's domain controller at each port
Microsoft lists for a member, and the way out through the gateway for a node
that is online. Each is open or blocked as the firewall's file says in
`[[infrastructure]]`, which the Common Recommended Environment's now has
(ADR-0072, amendment 2027-01-01).

## 745. The bytes that came in are let go, and read back from the Ledger — **Resolved**

Each stream costs a read that nothing needs, on every node
that receives.

The owner, 2026-12-30: *A stream comes to Xmip, it becomes a Xmip Stream. Reuse
the incoming stream if possible.* Found that day reading the code: the runtime
reads an incoming stream once and writes it into the Ledger a chunk at a time,
which is right, and then lets the bytes go (`ledger.rs`, `write_digested`). The
first step that needs the content reads it back from Xmip Storage
(`Chunks`), and the bytes read back are copied once more to be shared
(`Kept::read_whole` of the module stream). A batch being split is copied too,
where its whole content is at hand (`arrival/debatch.rs`).

**Resolved 2027-01-01.** A Xmip Stream of one chunk keeps the bytes that came
in, the same ones Xmip Storage was given and no copy of them, and every gate and
every send of the node reads those. One that is longer, or above its Location's
ceiling, is read back a chunk at a time as before, and so is every one where the
node has started again. A `Vec` is taken over where it is shared
(`xcore::SharedBytes`), so a stream read whole, a part of a Batch and what a
Transformation made are not copied for it either.

An arrival read whole by one gate, the median of 2,000 on pluto, three runs each,
Xmip Storage in memory reached over loopback as a node reaches it:

| Content | Before | After | Memory held for each, before | After |
| --- | --- | --- | --- | --- |
| 300 bytes | 108 µs | 91 µs | 3.3 KB | 3.5 KB |
| 2 KB | 112 µs | 90 µs | 3.4 KB | 5.3 KB |
| 16 KB | 151 µs | 116 µs | 4.1 KB | 20 KB |
| 64,240 bytes, one chunk | 312 µs | 220 µs | 2.6 KB | 67 KB |
| four chunks | 1,074 µs | 1,084 µs | 4.3 KB | 4.3 KB |

With Xmip Storage in the same process it is the same within 3 µs up to 2 KB, and
150 µs became 132 for a full chunk. What is held is bounded by the places of the
Send pool, a chunk each at most. A send reads nothing from Xmip Storage where
it read each chunk once. `tests/ledger/bytes_kept.rs` holds the reads and the
memory.

## 741. A Xmip Stream loses its context properties as it becomes a Xmip Message — **Resolved**

What Xmip knew of where content came from is gone when a
Xmip Subscription, a Send Location or an operator asks.

The owner, 2026-12-29: *A stream can come to Xmip in many ways, HTTP, FILE, SQL
or what not. The circumstances make stream context properties. Like folder name,
file name. Content-Type, Media-Type*; *Any type of incoming stream becomes a
Xmip Stream, the context properties of the incoming Stream get propagated to the
Xmip Stream. The Xmip Stream goes through the motions and becomes a Xmip
Message, the Xmip Message will have additional context properties, like
Promotion.* Found that day reading the code against it:

- **Done 2026-12-29:** a Xmip Stream had no context properties. It has those of
  the incoming stream, the Ledger keeps them with it, and no secret is among
  them, where an `Authorization` header was kept whole (ADR-0003, amendment
  2026-12-29). Its media type is said on every arrival that says one.
- Two things around an incoming stream are not among them: the time it arrived
  and the time a file was last written (the owner, 2026-12-30: *Everything around
  the incoming stream becomes Xmip Stream context properties*). Proposed,
  for the owner to change: `xmip.arrival-time`, which Xmip itself observes, and
  `file.modified`, beside `file.name`, both in UTC. A Port and a Location are
  not the stream's: *keep the context where it belongs*.
- A Xmip Journey has no context properties, so what a Xmip Subscription would
  add has no place.
- A batch, several Xmip Messages made one, keeps the context of the first alone
  (`work_step/acts/combine.rs`).
- The logic technologies, gRPC, SOAP, HTTP API and Matter, hold the body of a
  request and of an answer, the HTTP stream's own, as a Xmip Stream, and
  give it the identity of the Xmip Stream whose content is inside it: one
  identity, two contents, where a Xmip Stream is immutable. No node uses them
  yet.

**Resolved 2027-01-01: none is dropped from arrival to send.** ADR-0013,
amendment 2027-01-01, says what holds now.

- When it arrived, `xmip.arrival-time`, and when a file was last written,
  `file.modified`, are context properties of the Xmip Stream. Every technology
  that takes files says the second: `file`, `ftp`, `sftp`, `smb`, `nfs`,
  `webdav`, `aws-s3`, `azure-blob` and `google-cloud-storage`. `webdav` says the
  file's name now as the others do.
- A Xmip Stream made of another keeps its context properties, where a
  Transformation, a Preparation Step, a Demotion, a Debatch and a change of
  encoding each dropped them.
- A Xmip Journey is created with the context properties its Xmip Subscription
  adds, `journey = { Region = "EU" }`, and the next one keeps them.
  `journey.Region` is read by a Work Process and a Correlation's key.
- A Batch keeps the context of the first Xmip Message in it, and the Xmip Stream
  of each Section its own context properties.
- The logic technologies hold bytes for a body and a Xmip Stream for content
  alone, under the one identity it is given.

`context_kept.rs` follows them from arrival, through a Work Process, to the send.

## 739. A word with one meaning is written out where it is used — **Resolved**

A name misspelled in one place is found by no compiler, and a
Subscription, a policy or an operator's page that reads it finds nothing.

The owner, 2026-12-29: *Why are strings not constants and shared?* Counted that
day in the production Rust, 2755 files: 801 one-word texts stand in three files
or more. Many are the same letters with another meaning in another protocol
(`name`, `user`), and stay apart.

**In the runtime it is time and memory for every Message** (the owner, the same
day: *for tests it is bad, for runtime it is murder*).

**The Message Context is done, 2026-12-29.** Every name Xmip writes there is a
constant in `context::property`, and `test/PropertyName.Test.ps1` refuses it
written out anywhere else. A name and a text are an `xcore::Word`, which refers
to the program's own text or is copied once and shared. Measured in a release
build with fourteen values, six of them headers: the next Message's Context went
from 30 allocations and 470 nanoseconds to one and 127; a Message read back from
its record from 35 and 1220 to 21 and 1110; a whole arrival from 306 allocations
to 263. `runtime/tests/ledger/allocated.rs` holds the first two counts.

**The media types and the header fields are done, 2026-12-29.** Each that two
modules or more name is a constant of `codec::mime` or `codec::header`, named by
all who use it, tests included, and the same test refuses it written out anywhere
else. A Stream's media type is an `xcore::Word`: what is made of a Stream carries
it on without a copy, and a Message read back from its record refers to the
program's own text where the type is one named here.

**Resolved 2027-01-01: the arrival, looked at one allocation at a time.** What a
transport observed is read by the identifiers where it lies, headers included,
and is no longer copied for them. A row Xmip Storage writes borrows from the
record it is the row of. A sealed record is opened in the bytes it was read into.
A Xmip Message's four fixed words (who made it, its priority, execution profile
and durability) are the program's own text. A whole arrival with six headers went from
273 allocations to 233, and `allocated.rs` now holds it to 240 at most.

What is left is mostly Xmip Storage's: the keys of its index, its channels and the
room set aside for a batch, each of which is kept or handed on. They stay.

## 754. An expression is not written as Rust writes it — **Resolved**

Agreed 2026-12-30. An operator had to learn a language that was Xmip's alone,
shaped like SQL, with a prefix for what it read.

**Resolved 2027-01-01.** A filter, an assignment, the expressions of a
Work Process, an authorization policy, a breakpoint and a Correlation's keys take
Rust's forms and no other, and each name says what holds the value:
`message.MessageType == "Order" && stream.http.header["x-channel"] == "web"`.
The owner approved the page of old beside new, 2026-12-31. A form of SQL is
refused with the one there is (ADR-0046, amendment 2026-12-31). Tests:
`xmip-core-expression`'s own, and every filter and design in the estate.

## 756. What a Send Port transforms or prepares is named and not kept — **Resolved**

Found 2026-12-31, solving problem 738. A Transformation at a Send Port and a
Preparation at its Send Location run as the Message is sent, in memory. The
entry of the send named the Xmip Stream taken, the one made and the Xmip Message
that left, and nothing said what its bytes were.

**Resolved 2026-12-31.** The owner: *Keep the digest and length*. The entry has
the length and the SHA-256 digest of the bytes made for the far end, by a
Transformation, a Preparation or another encoding (`journey::Prepared`), and the
receipt of a send whose completion was not yet written has them too, so a restart
loses nothing. The bytes themselves are not kept: Xmip can prove what left, and
not show it.

The digest costs 12 microseconds for 10 kB and 1.1 milliseconds for a megabyte on
Linux, and only a send that something was made for pays it. Tests:
`tests/running/send_steps.rs` of the runtime, which holds the digest to what the
far end took.

## 738. A Xmip Stream, a Xmip Message and a Xmip Journey can still be changed after they are made — **Resolved**

Found 2026-12-29, and agreed again 2026-12-31: *A XmipStream and its context as a
XmipMessage and XmipJourney is immutable*. *It is all about evidence*: what
could have been changed proves nothing. The three types had open fields and
functions that set them, and Xmip Storage wrote a Xmip Journey over with each
thing that happened to it.

**Resolved 2026-12-31.** `XmipStream`, `XmipMessage` and `XmipJourney`, and the
context of each, are made whole and nothing sets, adds or removes anything
afterwards (`runtime-model.md` section 3).

- **A `XmipStream` names the one it was made from**, as `XmipMessage` and
  `XmipJourney` do, and none of the three names what came after it. The bytes and
  what is known of them are a `BaseStream`, which the next `XmipStream` over the
  same bytes shares.
- **A `XmipJourney` does not grow.** The Xmip Subscription that matches makes it.
  What happens is a `XmipJourneyEntry`, a record of its own that names it, and
  where it stands is read from the last.
- **Xmip Storage writes each once.** The same written again changes nothing;
  anything else under its identity is refused.
- **A Preparation is told**: the entry of a send names the Xmip Stream taken, the
  one made and the Xmip Message that left.

Measured before and after on Linux, the fastest of five in two rounds: a turn of a
Work Process 75 microseconds and 80, a Xmip Message of a backlog through one
564 and 580, a Xmip Message sent in order 553 and 533. The program grew by 0.4
percent.

`test/Immutable.Test.ps1` refuses an open field, a function that changes one of
them and a cell in it. What a Send Port makes is named and not kept: problem 756.

## 752. The types are named `Stream`, `Message` and `Journey`, without Xmip — **Resolved**

Agreed 2026-12-30 (ADR-0035, amendment that day). Whoever wrote a module could
not tell a program's stream from a Xmip Stream by its name.

**Resolved 2026-12-31.** The types are `XmipStream`, `XmipMessage` and
`XmipJourney`, and every type that speaks of one says so too, from
`XmipMessageSection` to `XmipStreamId`, in Rust and in the C# records the
surfaces read. What is not Xmip's keeps its own name: a protocol's message, an
incoming stream, .NET's `Stream`. `test/Terminology.Test.ps1` holds it.

## 742. What comes in is delivered minutes late while nodes stop and start again — **Resolved**

Found 2026-12-30 running the Reference Environment on one Linux computer, five
minutes at a time, its nodes stopped on purpose ten or eleven times in each run.
Half the streams took about two minutes from their drop to their arrival, and at
the worst moment 464 streams of one Receive Location were called lost.

The stops were not the cause: without any, 230 were called lost. Three things
were, each read from the time of every step:

- **The Storage node decided one write at a time.** From 2026-12-22, with a
  witness, its one writer waited out both disks, its own and its standby's,
  before it decided the next write. Every claim took some 50 ms.
- **A file sent with receipts waited for the disk seven times**, one after
  another, some 77 ms.
- **The run counted its own queue.** A Receive Location lets one stream through at
  a time, and the run kept five hundred waiting at each, so a stream behind them
  was called lost while everything moved.

**Resolved 2026-12-31.** A write is confirmed at its sync, which waits for both
disks beside the writer (ADR-0056, amendment that day): a claim takes under a
millisecond. A send waits for the disk five times and not seven. The run counts a
stream's wait from its turn and so holds the time an arrival may take when a node
stops: overdue after five seconds, lost after sixty (ADR-0028, amendment that
day). What was still under way as the run stopped sending went through in 125
seconds before, 93 with the first and 74 to 78 with both. Tests: `storage/standby/witness/tests.rs` of the Storage
module, `receipts/tests.rs` of the File Transport, `carried/turn.rs` of the
System Tests. In what order a folder's files go is problem 755.

## 753. The test suites are not named by what they test — **Resolved**

Agreed 2026-12-30 (ADR-0059, amendment that day). The names before said nothing
to whoever ran them: Core is also the provider, and both of the suites it named
are internal.

**Resolved 2026-12-31.** The suites are `Xmip.Test.Estate`, `Xmip.Test.Module`
and `Xmip.Test.System`, and the names before are refused as any unknown suite
is. The System Tests' code, results, Ports and folders say stream where they said
document (ADR-0035, amendment 2026-12-30). `test/Terminology.Test.ps1` holds both.

## 751. The text says Xmip Work Process, and the owner's word is Work Process — **Resolved**

Agreed 2026-12-30 (ADR-0035, amendment that day): *never Xmip Work Process*. A
reader met two names for one thing.

**Resolved 2026-12-30.** Work Process stands alone in the documents, the code's
comments and the VS Code designer's title. The words the owner said are left as
said, and so is the C header's `XmipWorkProcessVtable`, whose types all carry the
prefix. `test/Terminology.Test.ps1` refuses a new one.

## 719. Audit records pile up in the runtime database, since no node runs the audit keeper — **Resolved**

Found 2026-12-27 building the audit record of a delivery. Every Publication,
Replay and pass of a send left a record in the runtime database that nothing
moved, so it grew with every Message.

**Resolved 2026-12-27.** The primary Storage node moves the records to the
audit database 256 at a time, woken by the write that fills the page and by no
timer; fewer wait where they were written (ADR-0070, amendment 2026-12-27). Reading the
kept records on a surface is still to be built (`estate-map.md`,
`audit-keeper`).

## 701. An Event Grid batch with one failed event delivers the others twice — **Resolved**

Found 2026-12-25 by the review. Event Grid takes one status for a whole batch
and sends all of it again where any event failed, so the events already
published opened a second Journey.

Resolved 2026-12-27 by option A (ADR-0018, amendment 2026-12-27). A batch is
published in one write or not at all. An event that is refused holds no other
back, and one that fails leaves every event new for when the batch returns.

## 718. The first of a page on a Sequential Send Port waits until the whole page is claimed — **Resolved**

Found 2026-12-27 running the runtime's Ledger tests six at a time, and first
taken for a wait after a Storage takeover: a new node sent the first of 66
waiting children 9.9 to 13.4 seconds after it started. Timed step by step, the
takeover had no part in it. A Sequential Send Port's queue is claimed in its
order, one Message after another, and a scan handed over what it claimed only
once it had read its page of 64. Beside a witness each claim is a sync here
and a receipt from the standby, 60 to 200 ms each on that busy disk, so the
first Message waited for the last claim.

Resolved 2026-12-27 (ADR-0018, amendment 2026-12-27, *a scan tells each
Message as it finds it*). Each Message goes to its send the moment it is
claimed. The claims of such a queue are still taken one at a time.

## 717. A Storage node whose planned stop overruns its limit is left dead by the chaos test — **Resolved**

Found 2026-12-27 in the log of a Common Recommended Environment that ran
through the night. A planned handover of one Storage node took more than the
30 seconds the test allows, on a computer that was stalling. The test recorded
the failure and never started the node again, so for four hours the other
Storage node refused every write for want of a confirmed standby.

Resolved 2026-12-27 (ADR-0028, amendment 2026-12-27). A node that does not
stop in order within its limit is killed and brought back like any other the
test stops, and the run still fails at its end, naming the node.

## 121. A Message whose hand-on was refused at a primary's stop waits for its claim to lapse — **Resolved**

Found 2026-11-23 building problem 92. A send whose hand-on Storage refused as
its primary stopped was sent again once its claim lapsed, 30 seconds by
default, and arrived twice at the far end.

Resolved 2026-12-27 together with problem 700 (ADR-0018, amendment
2026-12-27). The hand-on is asked again, under the same claim, of the node
that took over.

## 700. A send claimed as the primary dies blocks its ordered queue until the lease lapses — **Resolved**

Found 2026-12-25 by the review. Each try for a claim used a new token, so a
claim the dying primary had written was one no sender knew, and an ordered
queue gave out nothing behind it for 30 seconds.

Resolved 2026-12-27 by option A (ADR-0018, amendment 2026-12-27). A claim is
asked again under its own token, and the successor answers with the claim it
holds. When to ask is told and never timed: the standby holds the send's wait
and answers it as it is promoted.

## 534. A length written as a u32 count caps without saying so — **Resolved**

Found 2026-12-09. Ten places wrote a collection's length with a cast that
capped or truncated past what a `u32` holds.

Resolved 2026-12-27. Codec has one writer and one reader of a count
(`ByteWriter::how_many`, `Cursor::how_many`), and every place uses them. A
length too large is written as a mark no reader accepts, so the record is
refused when it is read and never taken with a wrong count.

## 560. A Unix named pipe's timed-out open can wait forever — **Resolved**

Found in the redo of the libraries. Where the path was removed during the
wait, the open that should have released the waiting thread failed, and the
caller waited for that thread forever.

Resolved 2026-12-27 by option (a). The timeout is answered, and the thread is
left to end when a peer comes or the process does. A test removes the path
during the wait.

## 561. A named pipe's server thread keeps its client's identity when the revert fails — **Resolved**

Found in the redo of the libraries. The result of `RevertToSelf` was ignored,
so a thread could go on with its client's rights.

Resolved 2026-12-27 by option (a). A revert that fails ends the process at
once. It says why on standard error, not in the audit: the audit would be
written with the client's identity.

## 570. An XML Schema's unreadable minOccurs or maxOccurs is taken as 1 — **Resolved**

Found in the redo of the capabilities. Such a schema loaded, and admitted or
refused Messages its author did not mean it to.

Resolved 2026-12-27. The schema is refused as it loads, naming the element,
the attribute and its text.

## 571. An HL7 v2 acknowledgement breaks on a separator in its text — **Resolved**

Found in the redo of the capabilities. A reason holding a `|` or a `^` split
MSA-3.

Resolved 2026-12-27. The reason is escaped by the encoding characters the
acknowledgement itself declares, and a line break in it becomes a space.

## 573. zstd compression panics on a Stream that fails — **Resolved**

Found in the redo of the capabilities. The compressor Xmip takes, ruzstd 0.9,
panics where a read or a write fails.

Resolved 2026-12-27. The compressor is never shown a failure: what it reads
from and writes to keeps the first one, and the step answers it once the
compressor returns. No report has been made to ruzstd.

## 702. An SQS refusal without a redrive policy returns at once and forever — **Resolved**

Found 2026-12-25 by the review. A refused Message was visible again at once,
so it was received, refused and paid for without pause.

Resolved 2026-12-27 by option A (ADR-0013, amendment 2026-12-27). A refused
Message returns after 30 seconds the first time, and after twice as long each
further time, up to an hour. Nothing is deleted, and a redrive policy works as
it did.

## 703. A Xmip SSH server fails when its client starts a rekey — **Resolved**

Found 2026-12-25 by the review. Only the client's side answered a key exchange
its peer started.

Resolved 2026-12-27 by option A. Either side answers one, with the exchange
the session was opened with.

## 704. Storage's wire and schema versions were not raised when their layouts changed — **Resolved**

Found 2026-12-25 by the review. Nothing would have noticed a layout that
changed under an unchanged number.

Resolved 2026-12-27 by option A. A test holds the wire's number to a digest of
its records as they are written, and fails when they change, saying what to
do: record the new digest before the first release, raise the number too after
it. The schema was already held that way by its list of releases. The digest
covers each kind of record the two ends hand each other, not every request, so
a new request alone does not change it.

## 705. An orderly stop waits out the witness lease — **Resolved**

Found 2026-12-25 by the review. A primary that stopped told its witness
nothing, so its successor was answered busy until the grant ended.

Resolved 2026-12-27 by option A (ADR-0056, amendment 2026-12-27). The primary
gives its claim back once its successor holds every write.

## 707. The System Test's delivery drain has no total limit — **Resolved**

Found 2026-12-25 by the review. Every delivery renewed the wait, so a cluster
delivering a little at a time was waited for without end.

Resolved 2026-12-27 by option A (ADR-0028, amendment 2026-12-27). The drain
also has a total limit, from what is left and the pace of the run before it.

## 708. Path, Route and Resilience have no CI workflow of their own — **Resolved**

Found 2026-12-25 by the review. A change pushed to one of the three alone was
checked by nothing until the estate pinned it.

Resolved 2026-12-27 by option A (ADR-0016, amendment 2026-12-27). Each holds
the Rust template's workflow, started by hand as every module's is.

## 714. Routing copies text for every Subscription a Message is asked of — **Resolved**

Found 2026-12-25 by a review of the hot paths. A publication copied the
identifier and the destination of every Subscription, and wrote a reason for
each that declined, though nobody reads the reasons of a Message something
matched. Each promoted property's name was copied per Message as well.

Resolved 2026-12-26 by options A and B (ADR-0046, amendment 2026-12-26). Only
what matched is copied, and the reasons are written where nothing did. Among
500 Subscriptions a publication takes 30 µs where it took 263, and among 50 it
takes 3.1 µs where it took 24.7, so option C, an index of the filters, was not
taken.

## 716. A File send with receipts fails on Windows while a program reads its stage — **Resolved**

Found 2026-12-26 on the running Common Recommended Environment, after the
owner saw red dashed lines on the Topology. Eight Messages had failed at seven
Send Ports in three and a half hours, each with `File delivery receipt: Access
is denied. (os error 5)`. Windows refuses to rename a folder while any program
has a file in it open, and the receipt was decided by renaming one. Which
program read the files is not known; a virus scanner is likely.

Resolved 2026-12-26 by option A (ADR-0024, amendment 2026-12-26). A Journey is
decided by a link to its proof, a file, and only files are renamed. A test
sends while a reader holds the staged Stream and its proof open.

A running roll hid the eight: its round named the first leaf that is not fine,
which was a chaos leaf that only held. A round now names each leaf that is
Done on a line of its own. A roll that ends failed on an undelivered file
already.

## 713. A transport's login password is not wiped from memory — **Resolved**

Found 2026-12-25 by a review of the transports. `Login.password` was a plain
`String`, freed as it stood.

Resolved 2026-12-26 by option A (ADR-0063, amendment 2026-12-26). The password
of a login, and each copy a technology keeps or encodes of it, is wiped as it
is dropped. ActiveMQ's and FTP's clients also kept the line that logged in,
for the life of the connection: they emptied its buffer, which leaves the
bytes. That buffer is now wiped once the login has gone out.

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
machine: `Start-XmipTest -Suite Xmip.Test.System` built for eight minutes and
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
stop shuts the socket it follows on (on Windows its read looked at the stop
each 50 ms until problem 100 was resolved) and its whole copy's wipe looks at the stop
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
nothing, where a Xmip.Test.Estate or Xmip.Test.Module run stays listed with OK or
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
the Linux test computer's Xmip.Test.Estate loaded the operate library its morning run had built,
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

## 195. Root Xmip.Test.Module fails its .NET part on the test computer — **Resolved**

*Resolved 2026-11-27:* a module reads the runtime's remote builds of every module it holds as its own (`Get-XmipRemoteBuildRead`, `Test-XmipOwnFolder`), so the root of a test computer's copy has the Desktop and Android builds made before its parts, and where the Android NDK is absent Xmip.Operations' Android target is skipped in one line by the landing's own rule (`Get-XmipProjectFramework`, `Get-XmipLandingSkipReason`); the NDK r30, 30.0.16248370, is on the Linux test computer per user (prerequisite.toml, android-ndk.linux), where `Xmip.Test.Module -Test .` passed, its .NET part included, Xmip.Operate.Test 108 of 108; held by `RemoteRuntime.Test.ps1`.

Found 2026-11-25: Xmip.Operations' build there stops NETSDK1147, the
maui-android workload not installed. Needed: the workload installed there,
or the Android target skipped in words where it is absent, as the landing
does without the NDK.

Wider 2026-11-25: on a test computer, `Xmip.Test.Module -Test .` builds every module's .NET projects, because the copy holds no submodule `.git`; on the Linux test computer Xmip.Operations needs the same workload and Xmip.Operate.Test fails 8 of 106, which stops the root's Rust part.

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
a served run (`Start-XmipTest -Suite Xmip.Test.System`), which a landing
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

Found 2026-11-24 by the same review: `Xmip.Test.Module` records "Rust" or
".NET" failed with 0 passed (`Test-XmipChangeTree.ps1`), never the crate
or the test, and with `-ComputerName` the logs that say it stay on the
other computer with no cmdlet to bring them back.

Built 2026-11-24 (ADR-0028, amendment 2026-11-24): `Invoke-XmipTool` keeps
what cargo or dotnet said and reads what failed in it
(`Get-XmipToolFailure`): a crate that did not compile or warned, with the
first error and its place, each test that failed, with what it panicked
at, a file the formatter would change, a project's error and each failing
test. The parts return each as `Xmip.PartFailure`, read back to the
crate's folder; Xmip.Test.Module runs every step and part to its end and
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
Xmip.Test.Module's alike, then `cargo check --all-targets` of each crate alone,
which keeps a crate that compiles only through another's features caught; a
crate with a cargo configuration of its own is run in its folder. Measured
on the Linux test computer, Xmip.Test.Module of the transports' 89 crates:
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

Found 2026-12-04, Xmip.Test.Module on the Linux test computer, in a round that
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

Found 2026-11-27 running Xmip.Test.Estate on a macOS 15 test computer (ADR-0028,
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

Found 2026-11-27 running Xmip.Test.Estate on a macOS 15 test computer: five tests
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

*Resolved 2026-12-05 (ADR-0019, amendment 2026-12-05; the owner, 2026-12-05: "Yes, link them all"):* every root feature `transport-<name>` whose technology carries a frame the password's presenter says one in, a login or SASL, turns `identity-password` on, so `xmip-service` presents a Party's `password` identity over it as it presents a Location's own secret. The ten named here link it, and so do Oracle Database and PostgreSQL, which carry the SQL family's default frame, a login (`transport::sql::Wire::FRAMES`), and were missed; kafka, redpanda and sftp already did. Held by `test/Deploy.Test.ps1`, *Every transport links the presenter of each secret it presents*: it reads each presenter module's forms and each linked technology's own `Configured::FRAMES` and `Configured::OWN`, and fails on a transport feature carrying a presenter's form without that presenter, the password's among them (generalized the same day for 321). What goes out is held where it is made: the presenter's login by its module's test, and a Party's password in a login, for the user its identity names, by the transport capability's `presenting::tests::a_partys_login_goes_out_for_the_user_it_names`, through `transport::presenting::logged_in`, the one way each of them logs in. Not built: a node sending to each far end as a Party, end to end.

Found 2026-12-05 revising the transport READMEs: activemq, amqp, db2, ftp,
ibm-mq, imap, mqtt, mssql, pop3 and rabbitmq each carry a login
(`Frame::Login`), and none of their features in the root's `Cargo.toml`,
`transport-<name>`, links `identity-password`, as kafka's, redpanda's
and sftp's do. The runtime hands a Location a Party's `send` identity only
where a linked module declares its mechanism and a linked presenter says it
in one of the technology's frames, and passes over the rest
(`module/platform/runtime/src/presenting.rs`, `sending`): a Send Location
naming such a Party is refused as its node starts, and one whose Send Port
or Send Port Group names it sends presenting nothing. A Location's own
`secret` still logs in, read as held (`transport::presenting::logged_in`).
Needed: each of the ten features links `identity-password`, with a test
that a Party's password logs in over each (ADR-0019 clause 3; ADR-0068).

## 321. Seven transports present no client certificate, and Event Grid no Party's key, where the build links no presenter — **Resolved**

*Resolved 2026-12-05 (ADR-0019, amendment 2026-12-05; the owner, 2026-12-05, of 304: "Yes, link them all"):* `transport-ftp`, `transport-db2`, `transport-ibm-mq`, `transport-kafka`, `transport-redpanda`, `transport-mysql` and `transport-mariadb` turn `identity-mutual-tls` on, and `transport-azure-event-grid` turns `identity-api-key` on, so `xmip-service`, built for any site, presents a Party's certificate and Xmip's own over the seven, and a Party's key to Event Grid, as each presents a Location's own secret. The presentation is the transport's, not the site's: the runtime presents Xmip's own certificate only where a presenter of one is linked (`runtime::presenting`, `xmip`), whatever the site names. No other transport lacks a presenter of a form it carries. Held by `test/Deploy.Test.ps1`, *Every transport links the presenter of each secret it presents*, 304's check generalized to every presenter module: a technology carries each frame it declares in the forms its own secret goes out in where it names them, `Configured::OWN`, and in any form of the frame where not; each presenter's forms are read from its code, and a form's name where its constant is written. Dropping five links at once, one per way the test reads (Event Grid's api-key, MySQL's mutual TLS, MariaDB's caching_sha2, aws-s3's Signature Version 4, HTTP's Basic), failed it naming exactly those five. Not built: a node sending to each far end as a Party, end to end, as for 304.

Found 2026-12-05 resolving 304: the runtime hands a Location a Party's
identity only where a linked presenter says it in a frame the technology
carries, and Xmip's own certificate only where a presenter of one is
linked. FTP, Db2, IBM MQ, Kafka, Redpanda, MySQL and MariaDB carry a TLS
client certificate (`Frame::Certificate`) and their features link no
`identity-mutual-tls`, and Azure Event Grid carries a key
(`Frame::Key`) and its feature links no `identity-api-key`. A build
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

Found 2026-12-06 and again 2026-12-07 running the runtime's Xmip.Test.Module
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
`Xmip.Test.System` (ADR-0028 and ADR-0059, amendments
2026-12-08), so the suite a snapshot's results are labeled with is the one
that rolled it.

Found 2026-11-23 with the split of the System Tests and the Systems Tests
(ADR-0028, amendment 2026-11-23): `Get-XmipTestResult` labeled every result
of a snapshot with the System Tests' suite, a Systems Tests run's too,
since the snapshot did not say which suite rolled it.

## 185. The System Tests' and the Systems Tests' suites run the same roll — **Resolved**

*Resolved 2026-12-08:* the two fold into `Xmip.Test.System`, the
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
one analyzer call. The whole-estate `Xmip.Test.Module` launch met the same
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

## 698. Identified Receives refuse every new input once a Ledger holds 1,000,000 receipts — **Resolved**

Found 2026-12-25 by the review. A Ledger kept 1,000,000 receipts and no
window, so once it was full no transport that names its records could deliver
anything new.

Resolved 2026-12-27 by the owner's design: *restricted by default values for
number of messages per time unit, size per time unit. Like .NET WCF but we have
to do a streaming version of it* (ADR-0018, amendment 2026-12-27). A Receive
Location takes 1,000 Messages and 100 MB a second and keeps its receipts for
24 hours, each changed alone. Receipts are no longer counted, so their number
stops nothing.

## 342. A node and its surfaces poll where a signal belongs — **Resolved**

Found 2026-12-06 by the estate code review. A stop, a view closed and work
held were found by looks every 50, 100 or 200 ms, so each came that much late
and an idle node woke for nothing.

**Resolved 2026-12-28.** Each is woken by what it waits for:

- **A connection's stop ends its reads** (`net::reads`; ADR-0018, amendment
  2026-12-28): the operate listener and its clients, a web host's secure
  listener, Xmip Storage's server and standby, the sync plane, a TLS handshake
  under way, the ACME challenge listener and the cluster's authority. One that
  is answering finishes its answer. `[tuning] sync_watch` is gone.
- **The held work** sleeps until work is held, resumed or the node stops.
- **A surface's close** wakes its wait on the runtime
  (`xmip_surface_wake_v1`, section 28.2 of `xmip_operate.h`; ADR-0052,
  amendment 2026-12-28), and Ctrl+C in `xmip --follow` ends a follow at once.
- **The Prometheus endpoint** accepts through `net::accepting`, and the SDK's
  simulated serial bus waits for what it receives.

Measured on Linux, the fastest of five, before and after: a listener with an
idle connection over TLS stops in 0.19 ms where it took 47.5, on the local
endpoint in 0.21 ms where it took 49.9; a Storage server in 0.15 ms and a node
leaving the sync plane in 0.68 ms, where each took 50.7. Each is held under a
millisecond by its module's timing program. Windows is problem 721's.

## 100. On Windows a standby Storage node's stop waits for its read's 50 ms watch — **Resolved**

Found 2026-11-22 building problem 94: a stop shut the socket a standby reads
its primary on, which ends the read on Linux and macOS and not on Windows, so
there the read looked at the stop every 50 ms.

**Resolved 2026-12-28** with problem 342: Windows cancels the read that waits
once its socket is shut (`net::reads`; ADR-0018, amendment 2026-12-28), and
nothing looks.

## 721. A snapshot that cannot be read is read again every 25 ms, and a stop on Windows takes more than a millisecond — **Resolved**

Left 2026-12-28 as problem 342 was resolved.

**Resolved 2026-12-28:**

- **A stop on Windows** shuts the listener's door (`net::accepting::Door`,
  `Shuts`): Windows ends the accept itself, where the stop connected to its own
  listener to wake it, 0.7 to 1.3 ms (ADR-0018, amendment 2026-12-28).
- **A node leaving the sync plane** stops its listener while its links end. Its
  timing test waited for a link at the end that made it alone, and so timed the
  other end verifying a certificate too; it waits for an Event across each now.
- **Measured on anyverse**, the median of 25 stops: a Storage node's server
  0.38 ms, the operate listener 0.48 ms over the network and 0.47 ms on the
  local endpoint, a standby 0.28 ms, and a node leaving the sync plane
  0.91 ms, its worst 1.64 ms. Before, the server and the operate listener
  took 1.6 ms and the sync plane 10 ms.
- **A snapshot that cannot be read** is read again as the operating system
  tells of its next change (ADR-0052, amendment 2026-12-28). One look is left,
  each 100 ms and on Windows alone, while another program holds the file for
  itself, since Windows tells nobody as it is let go.

## 722. A Stream sent over Bluetooth may arrive short and is accepted — **Resolved**

Found 2026-12-28 as the test
`a_stream_crosses_the_kernels_l2cap_between_two_controllers` failed a run of
Xmip.Test.Module on pluto. Of 65,543 bytes sent, 65,035 arrived in one failure and
51,573 in another. The sender was told its Stream was taken, and the receiver
took it as whole.

**Resolved 2026-12-28:**

- **Cause.** Each RFCOMM frame is one L2CAP packet in basic mode, which has no
  flow control: the kernel drops a packet that finds the receiving socket's
  buffer full, and neither end was told. The drop itself was not seen in the
  kernel; that flow control ends the loss is measured, below.
- **RFCOMM's credit-based flow control**
  (`module/core/capability/transport/bluetooth/src/flow.rs`): the two ends
  agree on it before the data link opens, and a sender writes as many frames
  as the receiver granted and no more, at most 40 not yet taken. A peer
  without it is refused, on either end.
- **Measured on pluto**, the test run again and again, four at a time: the code
  before lost part of the Stream in 33 of 2,100 runs, and the code after in
  none of 1,460.
- **A channel that never came.** In 10 of the same 2,100 runs the sender's
  channel opened and the far end was handed none within its 20 s. The sender
  was told so and could send again, so nothing was lost. The old session did
  it over the new socket too, 5 of 800 runs, and the new one in none of the
  same 1,460. Why the kernel did it was not found.

## 720. A System Test does not start where another program takes a port it picked — **Resolved**

Found 2026-12-28 running Chaos again and again: one run of 55 refused to begin.
The test picked a free port for each node's `[operate] listen` and let go of it,
and the node bound it a second or two later. Another program had taken it by
then, so node RX1 answered *Address already in use* and stopped, and the run
said only that RX1 *never said it accepts work*. The reason stood in the audit
alone.

**Resolved 2026-12-28:**

- **The ports** of every node a run starts, for its operate listener and for
  Xmip Storage, come from `net::fixture::unheld`, as every other test's do: a
  block the run holds for as long as it runs, below the range an operating
  system hands out by itself. A node that Chaos holds down keeps its port the
  same way.
- **The node's own reason**, the last line of its error output, stands in what
  the run says of a node that did not start, and of one that did not come back
  under Chaos (`test/core/system-test/src/served/reason.rs`).

## 699. A node whose local endpoint is renamed is refused by local Operations on Windows — **Resolved**

Found 2026-12-25 by the review. A surface took the owner of the node's pipe
where it was the caller, SYSTEM, Administrators or the account of the Windows
service named as the endpoint is, `xmip-<node>`. `[operate] local` may name the
endpoint otherwise, so a node under its own virtual account was refused as an
*untrusted Operations pipe owner*.

**Resolved 2026-12-28** (ADR-0014, amendment of that date): the node's own
service states the endpoint it serves in its registration, which only an
administrator writes, and a surface trusts the pipe of the service that states
it. Nothing is set on a surface, which the lean, telling each the service's
name, would have asked of every one. A node whose endpoint is renamed after it
was installed is installed again. Trying it on a node installed under its own
account takes an administrator, and has not been done.

## 463. A node reads no retention window — **Resolved**

Found 2026-12-09 adding NIS2, EHDS and Bokföringslagen to the Regulation Quest.
Retention and archiving were built (ADR-0040) and no node did either, so every
requirement asking how long something is kept was a gap, and the audit database
grew without end.

**Resolved 2026-12-28** for the audit, which is what those requirements ask of
(ADR-0040 and ADR-0072, amendments of that date): `[retention] audit` says how
long a Storage node keeps it at least, and the node then hands it to the
archive, a page of a writer's chain at a time, and takes it out once the
archive has it. The Quest reads the window. What it does not cover is problem
723.

## 724. A node that crashed over a routing's audit reads the whole audit file as it starts — **Resolved**

Found 2026-12-28 under Panic on pluto: the node WP1 took 30 to 70 s to start
again beside an audit file of 1.2 GB, where every other node took one or two,
and the System Test, whose bound for a start is a minute, disrupted nothing more
in that run. It had done so before: 53 s on 2026-12-28 with problem 719's code.

A Work Process node hands the audit of each routing from Xmip Storage to its
sink. One that stopped between the write and its confirmation asks, as it
starts, whether the record was kept, and the file sink answered by parsing the
whole file, while everything else the node audits waited behind it.

**Resolved 2026-12-28:** a sink answers whether it keeps one record
(`AuditSink::kept`), and the file is read back from its end a window at a time,
searched for that record's first lines and no further back than a day before the
record was made (`module/core/operation/audit/file/src/kept.rs`).

A delivery that fails still rests 5 s before it is tried again
(`module/platform/runtime/src/pickup/delivery.rs`), a timer where an event
belongs: problem 726.

## 340. An IPv4 address carried in IPv6 escapes rules written for IPv4 — **Resolved**

Found 2026-12-06 by the estate code review. A Location listening on both
families saw an IPv4 caller as `::ffff:10.1.2.3`, which no rule or trusted
proxy written in IPv4 matched, and a network rule that found no address did
not apply, so one denying a network admitted the caller.

**Resolved 2026-12-28:**

- **An IPv4 address carried in IPv6** is read as the IPv4 address it is, in
  `net::address::parse` and `net`'s `Network`, a rule's and a caller's alike.
  So `::/0` no longer matches an IPv4 caller.
- **Every identity a transport admits** carries the address observed as its
  `peer.address` evidence, added by the runtime as a Message arrives.
- **A rule that names a network** and can read no address refuses, one that
  allows included.

Behind a proxy that writes the caller into a header, an identity proved by
mutual TLS or a JWT carries the proxy's address and not the caller's.

## 341. Locks held across a read, a write or a wait on another thread — **Resolved**

Found 2026-12-06 by the estate code review. A lock was held while Xmip read,
wrote or waited, so one slow far end, node or disk held up others.

**Resolved 2026-12-28:** each lock is let go before the I/O and taken again
after it, each held by a test in which the far end is slow:

- **The send step** writes a failed Message's audit record holding nothing.
- **A shared Stream's reader** holds nothing while it reads from Xmip Storage.
- **Pausing or resuming a Subscription** writes its standing while the node
  routes and lists.
- **The publication listener** answers from what it holds while a node is asked;
  who waits for the same node shares one asking.
- **The sync plane** ends a member's link without its members waiting.
- **TLS** queues its sealed records in order and sends them in turns, so a peer
  that stops reading keeps nothing already arrived from being read.

## 344. Memory or work taken on a sender's word before its bytes — **Resolved**

Found 2026-12-06 by the estate code review. A few bytes from a client, a file or
a server made a node hold gigabytes or a thread spin for an hour.

**Resolved 2026-12-28:**

- **An HTTP chunk** is held as it arrives, never to the length it claims.
- **An OpenPGP message** is decompressed within the Preparation Step's limit,
  and **an Avro container's** block count is bounded by the bytes left; both
  were so since the record was written, and each now has its test.
- **A SCRAM client** refuses more than 1,000,000 iterations, which
  `scram_iterations` on a Kafka or Redpanda Location raises.

## 345. Frames and lines gathered without a bound — **Resolved**

Found 2026-12-06 by the estate code review. A peer that never ended a message
had a node gather what it sent until memory ran out.

**Resolved 2026-12-28:** every gathering is bounded as it grows, through
`ceiling::within` and `net::read`: DNP3, COTP and KNX messages, PROFINET's
cycles, a serial line's frames and FTP's listings. A Work Process unit's answer
is refused above the node's ceiling (`[tuning] whole_chunks`), and no room is
made for it.

## 356. Logins checked beside `net::login::Check` — **Resolved**

Found 2026-12-06 by the estate code review. DB2's and ActiveMQ's far ends each
compared a login their own way, and SCRAM's server told an unknown user from a
known one by the iteration count it answered.

**Resolved 2026-12-28:** both far ends ask `net::login::Check`, and DB2 answers
an unknown user as a wrong password. The answer to an unknown name takes its
iteration count and its salt's length from what the store holds, the same one
each time for a name (`CredentialStore::decoy`). The salt itself is drawn anew
as a process starts, so one asked before and after a restart is told apart.

## 360. A panic on a number or byte a peer or a file chooses — **Resolved**

Found 2026-12-06 by the estate code review. A certificate's time, a Parquet
file, a peer's count, a write number or a file's time could end a node's thread
in a panic.

**Resolved 2026-12-28:** each is refused in words, or counted to the most its
number holds, with a test of each input. A watched file's time past the year
2554 is still told from the next.

## 376. Conversions write what is not well-formed — **Resolved**

Found 2026-12-06 by the estate code review. Conversions between JSON, XML and
CSV wrote documents the next system refuses, and an XML Schema passed a value
its type cannot hold.

**Resolved 2026-12-28:**

- **JSON to XML** refuses an attribute given twice and a character XML cannot
  carry; **CSV to JSON** a header that names a field twice; **XML to JSON** an
  attribute given twice.
- **XML Schema** holds every bounded integer type to its range, and takes an
  `xs:integer` of any length.
- **The CSV contract** names the first 100 records of the wrong field count and
  says how many more there are.
- **TOON** keeps an empty value between tabs wherever it stands.

## 378. net's HTTP reads a cut message as whole and keeps a connection it was told to close — **Resolved**

Found 2026-12-06 by the estate code review. A request or an answer the network
cut was taken as whole, and a connection its far end closes was kept.

**Resolved 2026-12-28:**

- **A head without its blank line** is refused as cut, a trailer cut inside its
  fields too, and nothing is answered on the connection that failed.
- **`Connection`** is read as a list of tokens over every field of the name,
  and an HTTP/1.0 answer is kept only where it says `keep-alive`.
- **HTTP/2:** where uploads side by side hold the whole connection's window and
  none can end, the newest is refused with `REFUSED_STREAM`, which its sender
  may send again, and its room goes to the others. The window comes back as
  bodies are taken, as before, and at once where it is shut.

## 380. Work that grows with the square of its input — **Resolved**

Found 2026-12-06 by the estate code review. Six checks took time that grew with
the square of their input.

**Resolved 2026-12-28:** each is linear or goes over pairs of sets: an XML
element's attributes, the streamed record walk, Schematron's paths, XML to JSON's
children, the configuration's check of correlation sets and the Topology's lines
to a Party. A test of each at a size that shows the square.

## 381. A secret quoted in an error, a record or a Debug form — **Resolved**

Found 2026-12-06 by the estate code review. A refusal, a record or a `Debug`
form could hold a password, a key or a token.

**Resolved 2026-12-28:** a refusal names what is wrong and never the value: a
connection string by its keys, base 64 by its length, an address without its user
information or query. An `Authorization` header of a scheme Xmip does not know is
recorded as its scheme alone. The credential store, its verifiers and the SQL
archives' server write their `Debug` by hand. A test of each.

## 392. A signed configuration's signature can be split anew — **Resolved**

Found 2026-12-06 by the estate code review. A signed slice could be cut so that
its signature still verified, and the node ran the rest.

**Resolved 2026-12-28:** each part the signature covers is framed by its length,
so no part reads as another, and a slice is signed as it is written, whether or
not it ends in a newline (ADR-0031, amendment 2026-12-28). A slice signed before
is refused: each cluster is saved once more, which signs its nodes' slices anew.

## 393. A configuration Xmip should refuse is taken — **Resolved**

Found 2026-12-06 by the estate code review. A misspelled table was read as
nothing, and two Applications or Locations could share what should be apart.

**Resolved 2026-12-28:** a node's document refuses a table it does not know,
naming it, and the cluster file's own tables are known where that file is read.
Two Xmip Applications of one name are refused, and so are two Locations whose
names fold alike, naming both.

## 396. An error dropped where it should be said — **Resolved**

Found 2026-12-06 by the estate code review. An error was dropped where an
operator or a caller should have been told.

**Resolved 2026-12-28:** a publication that does not read is shown on every
surface as unreadable, with its reason, until one reads. A publication that does
not serialize is not written, and says why. An XML scan cut short or broken hands
its error to its caller.

## 397. A file written whole without its directory synced — **Resolved**

Found 2026-12-06 by the estate code review. Two writers replaced a file whole
and synced no directory, so a power cut on Linux could bring the old file back.

**Resolved 2026-12-28:** one writer replaces a file whole, `file::whole`: it
writes beside the file, syncs, renames, syncs the directory, and leaves nothing
behind where a step fails. A publication, a private file and what a surface saves
go through it, .NET by `xmip_document_keep_v1` (`xmip_operate.h` section 27).

## 567. Authorization by transport tells an address by a mechanism's name — **Resolved**

Found building problem 340: the transport policy asked whether an identity's
mechanism was named `ip` to know that its value is an address, and Xmip reads
no meaning from a name.

**Resolved 2026-12-28** by the first option: a mechanism declares that its
value is a network address (`Mechanism::naming_a_network_address`), identify's
ip technology declares it, and the policy asks for the declaration.

## 213. A Google Location's bearer token expires within the hour — **Resolved**

Found 2026-11-25. The bearer token a Google Location's secret held lives an
hour at most, so an operator set it again before then.

**Resolved 2026-12-28:** the secret may be a service account's JSON key file.
Its key is exchanged for a token (RFC 7523) as the Location connects, and again
a minute before the token ends or once on a 401. Its `token_uri` is asked over
HTTPS only. Tested against Xmip's own far end, never against Google.

## 267. A Receive Location's transport does not say whether it takes a Message whole — **Resolved**

Found 2026-12-03 building problem 256. A technology that takes a Message whole
by its protocol was found, at a Location taking large Messages, only by the
memory it held.

**Resolved 2026-12-28:** every transport says whether it receives a Message
whole or as it streams (`Transport::taking`), and a node refuses to start a
Receive Location that takes one whole under `allow_large_message`.

## 305. A Kafka send goes to its address's broker, and a receive to partition 0's leader — **Resolved**

Found 2026-12-05. A Kafka or Redpanda send went to the broker its address named
and a receive to the leader of partition 0.

**Resolved 2026-12-28:** a send, a receive and an Event all go to the broker that
leads the Location's partition, and it is asked for again where a broker says it
leads the partition no longer.

## 306. A WebSocket message its client sends in fragments arrives as several Streams — **Resolved**

Found 2026-12-05. Each fragment of a WebSocket message became a Stream of its
own, and a frame was taken whether or not it was masked.

**Resolved 2026-12-28:** the frames of one message are one Stream, with control
frames between them. Refused: a continuation with no first frame, a frame out of
order, a wrong mask or reserved bit, a long control frame, and a message over 64
MiB.

## 307. Rotate the trusted SNS delivery signing key — **Resolved**

Found 2026-12-05. An SNS Receive Location trusted one signing key, changed by
hand at the moment Amazon changed it.

**Resolved 2026-12-28:** `signing_public_key` takes several keys, each with
`until` and a time where it is to end. An ended key's delivery is refused. No
certificate a delivery names is fetched or trusted.

## 309. No Location receives from Azure Event Hubs — **Resolved**

Found 2026-12-05. A Location could send to an Event Hub and receive from none.

**Resolved 2026-12-28:** a Receive Location reads one partition of a hub by its
`consumer_group` over AMQP 1.0, in TLS, with the hub's Shared Access Signature.
With no place kept it starts at the oldest event; an event refused for good moves
the place on. Tested against Xmip's own far end, never against Azure.

## 323. A MySQL-family login under TLS once waited ten seconds for the far end's handshake — **Resolved**

Found 2026-12-05. A MySQL-family login in TLS once waited its ten seconds out
for the far end's handshake.

**Resolved 2026-12-28** with problem 664, whose cause it was.

## 338. Items a receive leaves in place are received again at every poll — **Resolved**

Found 2026-12-06 by the estate code review. What a receive was told to leave was
received again at every poll, and the setting had three names in two senses.

**Resolved 2026-12-28:** one setting, `leave_in_place`, for IMAP, POP3, NFS and
SMB. An item left is received once while it is unchanged: the Ledger keeps its
receipt, on every node and across a restart, by the server's file identifier and
change time where it gives them. That receipt has no end. The old names are
refused. A SQL Receive Location with no `accept` is refused unless
`query_consumes` says its query consumes what it reads.

## 346. Fragments put together without checking the Message is whole — **Resolved**

Found 2026-12-06 by the estate code review. Fragments were put together without
checking that the Message was whole.

**Resolved 2026-12-28:** a Stream in fragments arrives whole or is an error. KNX,
HART, WirelessHART and LoRaWAN carry one header, with the Stream's length, its
checksum and each fragment's number, so both ends need this version. DDS, Thread
and Zigbee check their own. Wireless M-Bus reads the fragment numbers of EN
13757-7 and refuses a telegram that says more follow and has none. A wired M-Bus
read cut off is begun again from its start. No field device has been tried.

## 347. A send counted delivered before the far end keeps it — **Resolved**

Found 2026-12-06 by the estate code review. A send was counted delivered before
the far end had kept it.

**Resolved 2026-12-28:** messages to AMQP 0-9-1, RabbitMQ, ActiveMQ and IBM MQ
are `persistent` unless configured otherwise; a MariaDB or MySQL session that
does not commit by itself is committed; and `redis-streams` waits, where asked,
for `replicas` or, from Redis 7.2, for the record to be `synced`.

## 348. A name or payload a sender chose reaches a protocol's commands — **Resolved**

Found 2026-12-06 by the estate code review. A name or payload a sender chose
reached a protocol's commands.

**Resolved 2026-12-28:** a name with a line end or a NUL is refused, once for
every line protocol; the periods of a mail's body are doubled; a value put in an
HTTP address is encoded, and decoded on arrival; an archive's key is never `.` or
`..`; and MSMQ draws a new boundary for each message.

## 349. A receive's listing read in part, or a folder taken for a file — **Resolved**

Found 2026-12-06 by the estate code review. A listing was read in part, or a
folder was taken for a file.

**Resolved 2026-12-28:** S3, Azure Blob, Google Cloud Storage, NFS, SMB and SFTP
are listed to their end, folders left out. A file whose name is not Unicode stays
where it is and is reported once.

## 350. SMB, NFS and POP3 receive without a claim or a stability check — **Resolved**

Found 2026-12-06 by the estate code review. Two nodes could receive the same file
or mail, or one still being written.

**Resolved 2026-12-28:** SMB and NFS claim a file as the file family does, by its
turn and a rename, once two listings find it unchanged. POP3 knows a mail by its
unique identifier. The share's user needs the right to create, rename and delete,
unless `leave_in_place` is set.

## 351. SMB and NFS are proven only against Xmip's own far ends — **Resolved**

Found 2026-12-06 by the estate code review. SMB and NFS were proven only against
Xmip's own far ends, which forgave what a server does not.

**Resolved 2026-12-28:** both check what a server checks, and SMB signs. A file
is sent, received and removed on real servers: SMB on Windows Server 2025 and on
Samba 4.24, each refusing what is unsigned, and NFS on Linux's own server. The two
tries stand as `.src/test/smb.rs` and `transport/nfs/tests/server.rs`, for whoever
names a server.

## 355. FTP and object store receives keep no file name — **Resolved**

Found 2026-12-06 by the estate code review. A file received by FTP or from an
object store kept no name.

**Resolved 2026-12-28:** each is received with its `file.name`, as from a
directory, and a Send Location can use it.

## 357. A pooled receive waits for most of its room, or for good — **Resolved**

Found 2026-12-06 by the estate code review. A pooled receive waited for most of
its room, or for good.

**Resolved 2026-12-28:** a receive hands on what has come, and a stop ends the
wait of one still waiting (`Transport::stop_waiting`).

## 359. One MQTT client identifier shared by every connection — **Resolved**

Found 2026-12-06 by the estate code review. One MQTT client identifier was shared
by every connection, and a broker lets go of the one before it.

**Resolved 2026-12-28:** each Receive Location of each node presents its own, the
same across restarts. Sessions a broker kept under the old identifiers stay there
until they expire. `shared` has the nodes of a cluster share one subscription, so
each Message is received once; what is so without it is problem 730.

## 367. A waiting transport's receive rests not at all after a failure it may mend — **Resolved**

Found 2026-12-06 by the estate code review. A receive that waits on its far end
asked again at once after a failure, for as long as it lasted.

**Resolved 2026-12-28:** it is asked again after `receive_backoff`, five seconds
unless configured.

## 369. A token, password or key presented over a channel in the clear — **Resolved**

Found 2026-12-06 by the estate code review. A token, password or key was presented
over a channel in the clear.

**Resolved 2026-12-28:** a secret presented as it is held goes over TLS, or to
this machine at a loopback address and through no proxy. Anywhere else the
Location is refused and says so. One rule, `Channel::keeps_a_secret`, for bearer tokens,
Basic, API keys, Azure's signatures and SASL PLAIN. A login inside a protocol of
its own, as FTP's or MQTT's, is problem 278's.

## 434. A Peppol Send Location finds an access point only in its own directory, never through the SML and SMP — **Resolved**

Found 2026-12-06, from the order of 2026-09-05. A Peppol Send Location reached
only the receivers typed in by hand.

**Resolved 2026-12-28:** `resolver` and `smp_anchor`, set together, have it find
the receiver's access point: the SML by DNS, the SMP by what the SML names, and
the SMP's signed metadata checked against the anchor. Tested against Xmip's own
far ends, never on the Peppol network. Whether the SMP's certificate has been
revoked is not checked.

## 664. A MySQL-family login under TLS timed out its handshake under load — **Resolved**

Found 2026-12-10. A MySQL-family login in TLS timed out its handshake under load.

**Resolved 2026-12-28:** no load was needed. Xmip's far end read the request for
TLS through a buffer, which at times took the start of the handshake with it, so
each side waited for the other. What is read before TLS is now read off the
socket itself and nothing beyond it.

## 277. A Kafka Location speaks no consumer groups, compression or idempotent producer — **Resolved**

Found 2026-12-03. A Kafka Location spoke no consumer groups, compression or
idempotent producer, and read a transaction's control records as Messages.

**Resolved 2026-12-28:** a Receive Location naming a `group` shares the topic with
the group's other members. Batches in gzip, Snappy, LZ4 and zstd are read; what
Xmip sends is uncompressed. A record tried again is appended once (`idempotent`).
An aborted transaction's records are left out. With no place kept a Location
starts at the oldest record there is, and where retention has deleted records it
had yet to read it says which and goes on. Tried on Kafka 4.4 and Redpanda 26.3:
with one node stopped and one killed, 2,500 records were each received once.
Groups need Kafka 2.2, the rest 2.1.

## 310. Redpanda's Admin API is asked in the clear and with no login — **Resolved**

Found 2026-12-05. Redpanda's Admin API was asked in the clear and with no login.

**Resolved 2026-12-28:** `admin_tls` asks it over Xmip's TLS and `admin_login`
presents the Location's user and secret, which in the clear goes to this machine
alone. Tried on Redpanda 26.3.

## 47. Debatching recovery after interrupted staging — **Resolved**

Decided 2026-10-22 and 2026-10-27 (ADR-0031 and ADR-0066): a failed or
interrupted batch leaves no orphaned child Streams.

**Resolved:** a staged child has a lease and is swept where its batch was never
committed, a hand-on refuses a child without its marker, and Storage opened
again publishes every child sealed before it stopped. Read and confirmed
2026-12-28.

## 53. The XSLT engine pulls in url's DNS lookup — **Resolved**

Found when the XSLT 1.0 engine, `xrust`, was built: it depends on `url`, which
resolves host names behind the estate's back, so no node linked it.

**Resolved 2026-12-28:** Xmip's own `url`, an address as RFC 3986 writes it and
no lookup, takes that crate's place, and 26 third-party crates leave the build.
A node applies XSLT 1.0 maps.

## 68. A receive riding on HTTP terminates no TLS — **Resolved**

Found by the design review of 2026-11-10: every receive riding on HTTP listened
in the clear alone.

**Resolved 2026-12-28:** http, as2, as4, msmq, peppol, aws-sns, azure-event-grid
and webdav serve a secure scheme (`https://`, `peppols://`) over TLS with the
node's own certificate, HTTP/2 or HTTP/1.1 as the caller offers. A secure
address at a node with no certificate is refused as it starts.

## 101. The send step claims again what waits behind a Send Port's or a Group's sequence — **Resolved**

Found 2026-11-22 (ADR-0066, amendment 2026-11-22): what waited behind a Send
Port's or a Group's own sequence was claimed again at every scan.

**Resolved 2026-12-28:** a queue entry names every place its Message holds, and
what is found behind one is kept by that sequence's head and handed over as the
head moves. 300 orders behind one head are claimed once each.

## 150. A node opens no Promote unit a module library holds — **Resolved**

Found 2026-11-24. A Promote unit in a module library was opened in a test and by
no node.

**Resolved 2026-12-28:** a node opens and calls it, and two modules of one
capability both start.

## 196. No network Stream without TLS is received by the assembled service — **Resolved**

Found 2026-11-25 linking far ends: a node refused every network Stream without a
TLS client certificate.

**Resolved 2026-12-28:** `accept.mechanism` takes `ip` with
`transport = "claimed"`. The caller's address is what it is, a claim: never
proven, and it names no Party.

## 202. A node's published Instances are current only for what it turned — **Resolved**

Found 2026-11-25. A node published an Instance another node had turned as it was
before.

**Resolved 2026-12-28:** the newest 20 Instances of each Work Process are read
from the Ledger once a scan, whoever turned them, so what is shown is at most
one scan old.

## 254. A web host's secure listener takes every connection, its handshake bounded read by read — **Resolved**

Found 2026-12-02. A silent or trickling caller held a thread of a web host's
secure listener, its handshake bounded read by read.

**Resolved 2026-12-28:** each handshake of a transport's TLS listener runs on a
thread of its own and is bounded as a whole by `receive_handshake`; at most 32
handshakes and 64 connections stand at once, and a caller past that is turned
away. The web host's listener was bounded already.

## 281. A stored record that fails its tag is refused and audited nowhere — **Resolved**

Found 2026-12-03. A stored record that failed its tag was refused and said
nowhere.

**Resolved 2026-12-28:** each refusal is audited as `storage.refused`, in the
runtime, administration and audit databases alike.

## 286. An archive presents no identity a node hands it — **Resolved**

Found 2026-12-04. An archive could present no identity a node hands it.

**Resolved 2026-12-28:** `[retention]` takes `secret` or `party`, never both,
read from Xmip Storage at each connect and presented by the mechanisms the
program links. An archive that presents none refuses either. The service links
the file archive alone, which asks for no identity (open problem 723).

## 292. An NTLM logon names no workstation, no target service and no channel binding — **Resolved**

Found 2026-12-04. An NTLM logon named no service, so a Windows server holding
clients to its own name refused it.

**Resolved 2026-12-28:** a response is bound to the service it is made for and,
where TLS carries it, to the far side's certificate. SMB names
`cifs/<server>` as the address writes it. No workstation is said: the node's
name is nothing a Party is told unasked.

## 332. A Message kept in its sequence asks Xmip Storage more than one side by side — **Resolved**

Found 2026-12-20. A Message kept in its sequence asked Xmip Storage more than
one sent side by side.

**Resolved 2026-12-28:** the request that hands a Message on answers who heads
its sequences next, so a Message waiting beside it asks nothing of its own. In
order costs 1.25 times side by side in processor time, against a limit of 1.5
(544 and 435 µs a Message; one run on a shared Linux machine). Storage servers
are updated before their clients (request 93).

## 333. A wake on the membership table costs nearly its millisecond — **Resolved**

Found 2026-12-06 in the speed round: a membership row written cost near its
millisecond of processor time.

**Resolved 2026-12-28:** the write changes only what differs in the table's index
and reads its count there: 129 and 164 µs of processor time on a Linux desktop.

## 339. A PostgreSQL literal is safe only under `standard_conforming_strings` — **Resolved**

Found 2026-12-06 by the estate code review: with `standard_conforming_strings`
off, a backslash in a value ended Xmip's literal.

**Resolved 2026-12-28:** Xmip's client asks for `standard_conforming_strings = on`
at login, and a session that says otherwise is written nothing.

## 368. A Work Process flow's turn that never finishes — **Resolved**

Found 2026-12-06 by the estate code review: a catch leading back into its own
scope spun for good, and forked flows meeting at one timer never ended.

**Resolved 2026-12-28:** such a loop is thrown past its scope, and every flow
waiting at one timer or batch is woken by it.

## 370. A read-only SQL contract passes a statement that writes — **Resolved**

Found 2026-12-06 by the estate code review: a read-only SQL contract passed a
statement that wrote inside a `WITH`.

**Resolved 2026-12-28:** the contract refuses every write a query carries, and
any text that PostgreSQL, SQL Server, MariaDB and SQLite read differently.

## 371. A Cedar policy that errors is skipped on Allow — **Resolved**

Found 2026-12-06 by the estate code review: a Cedar `forbid` that failed to
evaluate was skipped.

**Resolved 2026-12-28:** a policy that fails to evaluate refuses the request,
whatever Cedar decided, and the refusal names the policy.

## 374. The authorize modules read evidence each its own way — **Resolved**

Found 2026-12-06 by the estate code review: each authorize module read an
identity's evidence its own way.

**Resolved 2026-12-28:** one reader gives every module both identities and every
value of each claim. A comparison holds where any value does, and `<>`,
`not like` and `not in` where every value does. A claim policy that requires
nothing is refused as it is made. Cedar reads evidence as a set, OPA as a list.

## 384. The web host relays a browser's certificate unchecked against revocation — **Resolved**

Found 2026-12-06 by the estate code review: a web host relayed a browser's
certificate with no look at whether the cluster's authority had revoked it.

**Resolved 2026-12-28:** a relayed certificate is checked against the
authority's revocations, and a relay whose own certificate is revoked is
refused too.

## 395. The web host's secure connection bridge ends on one bad connection — **Resolved**

Found 2026-12-06 by the estate code review: a large browser certificate was cut
at 16 KB, and an exception in one bridge ended the web monitor's listener.

**Resolved 2026-12-28:** a certificate is read whole, and a bridge that ends
with an exception ends its own connection alone.

## 402. The SQL script archive loses or refuses what it kept — **Resolved**

Found 2026-12-06 by the estate code review: an item archived to a SQL script
could be missing after its receipt, and one bad line hid the others.

**Resolved 2026-12-28:** the script is synced before the receipt is given, two
writers lock it, and a line cut short hides no other. An item kept again answers
the same receipt, other bytes under its name are refused, and a restore creates
nothing.

## 403. The archive's metadata does not escape its own separators — **Resolved**

Found 2026-12-06 by the estate code review: a column archive cut a metadata
value holding a separator, as GS1's barcode envelopes do.

**Resolved 2026-12-28:** a separator, and the escape itself, are escaped in every
key and value.

## 406. OTLP exports a window's figure as a cumulative sum — **Resolved**

Found 2026-12-06 by the estate code review: a window's count went out as an
OpenTelemetry Sum that began anew at every export.

**Resolved 2026-12-28:** a Sum starts where the node did, over every publication,
and a gauge is of the moment it was read. A collector that never finishes its
answer holds a close for two timeouts at most, and the close says so.

## 407. The Audit page queries and verifies the whole file each publication — **Resolved**

Found 2026-12-06 by the estate code review: an open Audit page read and verified
the whole file at each publication.

**Resolved:** the page asks where the cluster or its query changes, or on
Refresh. Confirmed 2026-12-28, with a test.

## 430. A node refuses every Port and Location that attaches a Preparation Step, Promotion, Demotion or Transformation — **Resolved**

Decided 2026-10-22 (ADR-0066): a node runs compiled units attached to Ports and
Locations. Every attachment was refused at the start.

**Resolved 2026-12-28:** a node runs each Preparation Step, Promotion, Demotion,
Transformation and Debatch its Ports and Locations attach, opened before it
listens; a Location's own steps run before its design's. A step that does not
open refuses the start, one that fails on a send fails that send for good, and a
Port taking large Messages refuses steps, which hold a Message whole.

## 530. Text compares differently on each database server — **Resolved**

Found 2026-12-09. PostgreSQL and SQL Server compared text by their server's
default.

**Resolved 2026-12-28:** every database compares text byte for byte: `C.UTF-8` on
PostgreSQL, which asks version 17 or later, `Latin1_General_100_BIN2` on SQL
Server and `utf8mb4_bin` on MariaDB. Databases made before are made again.

## 531. The administration database keeps five kinds of data in one table — **Resolved**

Found 2026-12-09. One table, `administration`, was to hold five kinds of data.

**Resolved 2026-12-28:** it is gone. `scope_pause` and `subscription_state` hold
what an operator does, the only kind that was written; another kind gets its
own table when something writes it.

## 532. Drops that still wait on a thread — **Resolved**

Found 2026-12-09. A value dropped waited for its thread.

**Resolved 2026-12-28:** a drop asks its thread to end and waits for none; an
explicit `stop` waits. The standby's copier alone still joins, since a database
opened again in the same process needs its files let go of.

## 726. The delivery of a routing's audit rests on a timer after a failure — **Resolved**

Found 2026-12-28 building problem 724: a routing's audit record that was refused
was tried again after five seconds on a thread.

**Resolved 2026-12-28:** it goes again where Xmip Storage answers its watch, or as
the audit's sink keeps its next record. No timer is left.

## 107. A node calls a standby copied whole "following", and a cluster one standby short "fine" — **Resolved**

Found 2026-11-22 on the Hyper-V environment, proving problem 95: a node
shows a standby being copied whole as "a standby following the primary",
the words it shows a ready standby by, and its record's mood stays fine
while a Storage node's standby is stopped and the cluster has no copy of
its writes. A standby copying is not yet a copy, and an operator should
see both apart.

**Resolved 2026-12-28:** a standby still being copied is said to be copying or
catching up, never following, and a primary one copy short stands as Working
and says how many of the Storage nodes listed do not keep its writes yet
(ADR-0056, amendment 2026-12-28).

## 123. With three or more Storage nodes a standby not named can race the named successor — **Resolved**

Found 2026-11-23 building problem 92: a primary stopped in order names the
first standby handed every write its successor. With three or more Storage
nodes another standby can ask for the same epoch at the same moment;
neither is then promoted, and the cluster waits for the former primary to
return, as it did before the switchover.

**Resolved 2026-12-28:** no standby is elected while a primary stops and hands
over, or while another holds more of the writes, and a standby asking for the
same epoch is not in the way of the successor the primary named (ADR-0056,
amendment 2026-12-28). Test:
`a_standby_holding_as_much_is_not_promoted_while_its_primary_stops_in_order`.

## 144. A Storage handover leaves no record an operator can find — **Resolved**

Found 2026-11-24 by the same review: neither a hand-over nor a promotion
writes an audit record or raises an Event; one in-memory sentence, written
over by the next, and the epoch are all that say it happened. Readiness and
the switchover reach no ABI, CLI, PowerShell or GUI surface, and the
Resilience Report reads a cluster's file, never a handover that happened
(ADR-0072, amendment 2026-12-09).

**Resolved 2026-12-28:** each Storage node audits its own turns, with the
epoch: `storage.promoted`, `storage.handed-over`, `storage.unsucceeded`,
`storage.stepped-down` and `storage.primary-lost`, read where every audit
record is (ADR-0056, amendment 2026-12-28). No Event is raised beside them.
Test: `a_handover_between_storage_nodes_is_kept_in_the_audit_of_each`.

## 485. A Storage node started before the other refuses to accept work — **Resolved**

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

**Resolved 2026-12-28:** a Storage node started alone waits as long as before
for the others, then starts and holds all its work as Paused, saying that it
takes no new work until Xmip Storage has a primary to say what an operator
paused. Once there is a primary it reads the kept pauses and lets the rest go;
an operator's act before that reads them first, or is answered FAILED and
changes nothing (ADR-0056, amendment 2026-12-28). Test:
`a_storage_node_started_before_the_other_starts_and_takes_work_once_it_is_there`.

## 732. Text is not translated to and from UTF-8 by itself at a node's edge — **Resolved**

The owner, 2026-12-29: *Ever thought about encoding, it is a fact, it needs to
be taken into account.* ADR-0038 (amendment 2026-11-05) decided it: work is
UTF-8, and a text Stream in another encoding is translated once as it arrives,
and once on its way out, from what its Location or Contract declares, no step
naming it. Built is only the step a user puts in, Character Encoding. Without
it a Stream in another encoding is refused by the first step that reads text,
never misread. With it, an XML document keeps the declaration it came with:
translated to UTF-8 it still says ISO-8859-1, and sent on so, the receiver
reads it wrong.

Parties send ISO-8859-1, Windows-1252 and UTF-16, and what Xmip replaces
reads them unasked.

**Resolved 2026-12-29:** a Stream says the encoding it arrived in, found from
its Receive Location, its byte order mark, its XML declaration or its
transport's `charset`, and its Message carries it as `xmip.payload.encoding`.
It is stored as it came, read in UTF-8 once a step needs it, and leaves in
the `encoding` of its Send Location, its Send Port or its Send Port Group, the
first that names one, else in the one it came in; a Message no step reads
leaves byte for byte (ADR-0038, amendment 2026-12-29). Tests:
`tests/running/encodings.rs` of the runtime.
