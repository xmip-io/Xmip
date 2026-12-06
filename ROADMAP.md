# Xmip Roadmap

The one order of Xmip's work: what is done when, in dated rounds, each
citing the open problems it closes. What each problem is lives once, in
the register, `doc/planning/open-problems.md`; what is decided lives in its
ADR; the work running now is each run's own, never a plan. The owner,
2026-12-06: *Plan, road map, problems. Seems there are multiple sources of
activities*; and, offered the register for what and this order for when,
*Agreed*.

A round names its problems by number. A problem done moves to the
register's Resolved section and leaves this order in the same change: an
order nobody retires entries from stops being an order.

## 1. The demo, 2026-12-18

The owner, 2026-12-03: *we shall finish. But a demo has to work on the 18th
of December. So let's say the 10th of December. So hold me back.*

- **Demo-ready on 2026-12-10.** The demo runs what the Core.Demo readiness
  check runs (ADR-0028, amendment 2026-11-10): a roll of the Reference
  Environment, cluster CRE, as processes; the web operations tool; the
  Desktop operations app over the same snapshot; and the VS Code extension
  with its language server. Core.Demo gates every landing from 2026-12-04.
- **Until 2026-12-10** only the demo's path and the work already in flight
  land; a new idea gets a round after the demo, and is told so in one line.
- **The landing of 2026-12-10** brings what is built in work clones: the
  Monitor's Topology laid out as the Reference Environment map; both
  presentations at the estate's state; the speed round (328, 329 and 331,
  and 85 narrowed to macOS); every process Xmip starts named and described
  (ADR-0053); the Mac's failures (220, 221, 226, 273, 285); and the estate
  code review of 2026-12-06 recorded as open problems, its three critical
  findings and the landing tool's findings fixed.
- **Main is frozen from 2026-12-15 to the demo** (agreed 2026-12-05): only
  fixes on the demo's path land.

## 2. After the demo

- **Every decision held by a problem.** The ADRs say a decision is not
  built in 157 places; those worded *decided, not built* were checked on
  2026-12-06 and given problems 430 to 440. The rest are checked the same
  way: built, held by a problem, or given one.
- **Speed's held part.** The AES-GCM nonce drawn without a system call for
  each seal, built and held until after 2026-12-18 (330).
- **The Floating Predictable Designers** (ADR-0064, amendments 2026-12-04
  to 2026-12-06). First a module taking part by its library on the path,
  and the language server caching the modules and asking them (217, 48;
  ADR-0025, amendment 2026-12-06); then the canvas of `cluster.xmip` the
  developer draws and drills into, its form asked of the owner first.
- **What a buyer checks first**, the head of phase D below, recommended
  2026-12-03: tracking and message search (19), XSLT maps (53), signed
  setup packages with an SBOM (42, 280), and BizTalk migration (238). A
  release set of about 20 transports, each complete with its security,
  was recommended the same day and waits for the owner.

## 3. To GA: what a BizTalk or MuleSoft user needs

Moved here from the register's Suggested order on 2026-12-06.

Rewritten 2026-12-03 (the owner, 2026-12-03: *For the rest do as you
recommend*, to mark each open problem by what a BizTalk or MuleSoft user
needs at GA). The problems marked **At GA:** required come first, in the
phases of 2026-09-23 below; those marked after GA follow, in the order a
round chooses; the one marked not needed, problem 20, an operator session's
host process, waits for the owner to close it.

```text
B. One home each        25   One thing in several places: row v, the
                             OpenTelemetry and Prometheus exporters linked
                             into the service
C. A node runs          26   A provider other than core cannot plug in
                        31   No Xmip path places a node's slice on a
                             remote node
                        33   Two authentication mechanisms, no credentials
                             kept: HTTP receives, client certificates on
                             sends, SMB signing, a database server
                        45   Embedded Storage nodes have no witness
                        47   Debatching on receive is decided, not built
                        60   What a transport does with what it refuses,
                             and where it resumes
                        64   Routes in Xmip Applications, not integrations
                        68   A receive riding on HTTP terminates no TLS
                        84   Two root service tests fail under heavy load:
                             a directory watch the system refuses
                        93   A backlog behind a sequence drains one Message
                             a pass
                        101  The send step reads its queue whole
                        107  A cluster one standby short called fine
                        121  A refused hand-on waits for its claim to lapse
                        123  A standby not named races the named successor
                        144  A Storage handover leaves no record
                        150  A node opens no Promote unit a module holds
                        151  Only Promote and Work Process cross the module
                             boundary
                        161  A switchover under load waits for the
                             stopped primary
                        196  No network Stream without TLS is received
                        200  A Journey retried after its timer failed is
                             written Active
                        201  A retried Journey goes to the end of its queue
                        202  Published Instances current only for a node's
                             own turns
                        213  A Google Location's bearer token expires within
                             the hour
                        248  A designed Work Process names its crate by a
                             git URL
                        254  A web host's secure listener takes every
                             connection
                        267  A Receive Location's transport does not say it
                             holds a Message whole
                        277  A Kafka Location speaks no consumer groups,
                             compression or idempotent producer
                        278  Which transports protect their wire and
                             present who they are: 51 of 86 lack some of
                             their standard's
                        285  On the Mac, files dropped into the ftps
                             drop box are never taken
                        286  An archive presents no identity a node hands
                             it
                        292  An NTLM logon names no workstation, no
                             target service and no channel binding
                        295  HTTP/2 takes a field value holding a CR, an
                             LF or a NUL
                        297  An SMB or NFS send writes straight to its
                             target name
                        328  Files waiting their turn behind a sequence
                             burn the processor
                        329  A larger burst costs more processor a file
                        330  No profile of a Message's processor time;
                             its payload copied along its path
                        331  Speed against resource usage is no choice an
                             operator makes
                        431  A node refuses a Location that names a
                             contract, so nothing is validated on receive
                        434  A Peppol Send Location finds an access point
                             only in its own directory
D. What a buyer checks  19   Tracking and message search
                        21   Packaging for surfaces with native libraries
                        28   No node runs under a group Managed Service
                             Account
                        42   The setup packages are not built or signed
                        52   CMS has no engine (JOSE after GA)
                        53   No node links an XSLT engine
                        238  BizTalk migration has its home and no code
                        242  The Operation Desktop's pages: confirmations
                        243  The web views: an empty cluster, confirmations
                        270  No manual for the people who run Xmip
                        274  Where Xmip lives at GA
                        275  Stressed and Exhausted said from no load
                        279  EDI neither acknowledged nor agreed per Party
                        280  No release signed as a whole or with an SBOM
                        281  A stored record failing its tag is not audited
                        326  DSC creates no VMware machines
                        327  The Desktop's Monitor scrolls itself sideways
                             while it settles
                        430  A node refuses every Port and Location that
                             attaches a Preparation Step, Promotion,
                             Demotion or Transformation
                        432  A reading names its artifact by stage word,
                             not by kind and name
                        433  An operator's role is granted by name alone,
                             never by a directory group
```

Phase D of 2026-09-23 named two things no problem recorded until
2026-12-03: EDI acknowledgements and Party agreements (problem 279), and an
SBOM with the signed release (problem 280).

The phases' meaning, from 2026-09-23:

Rewritten 2026-09-23, and corrected to what is built on 2026-11-10. The
owner asked what Xmip needs against the competition; the answer, surveyed
that day with sources, is in `market-position.md` section 8. It sorts into
phases, and the phases are the order:

```text
B. One home each        problem 25's list; dead code deleted or wired
C. A node runs          item 1 below: whether a surface may run a node
                        (problem 20)
D. What a buyer checks  transformation (XSLT first: BizTalk maps are XSLT);
                        tracking and message search; EDI acknowledgements
                        and Party agreements; sign, encrypt, compress
                        (prepare); the OpenTelemetry exporter linked into
                        the service; a signed release with an SBOM (the
                        Cyber Resilience Act's reporting duties began
                        2026-09-11); BizTalk artifact import
```

Phase D's transformation and prepare: a node runs none of their standard
units (ADR-0066, amendment 2026-10-22), and CMS, JOSE and XSLT have no
engine (problems 50 to 53).

Phase D's BizTalk import has its home, `xmip-core-migrate`, mounted on
2026-11-28 with no code (problem 238), and a visual mapper none in the
surfaces; the owner decides each.

Carried from the order of 2026-09-05, by its numbers, where cited: item
1's question is problem 20; item 2 is problems 278 (its SSH cipher), 434
and 435; item 3 is problem 433; items 4 and 5 are problem 19:

```text
1. Run a node for real                 a surface's `xmip_start_v1` validates
                                       and plans a node and runs none
                                       (`runtime::start`); whether a surface
                                       may run one at all is problem 20
2. Protocol implementations            a second SSH cipher suite
                                       (`xmip-core-library-ssh` speaks
                                       `aes256-ctr` alone), `tls-unique`
                                       (ADR-0054: `tls-server-end-point` is
                                       the only channel type built), and
                                       peppol's SMP lookup
3. The three views and the exact scope a role from a real directory: which
                                       directory group means which role, the
                                       callers Kerberos and Active Directory
                                       prove, and the account behind an SSH
                                       key (ADR-0014, Reach) (ADR-0009,
                                       amendment 2026-10-06); the System Tests'
                                       directory is the fake
                                       `TesterDirectory`
4. Tracking and message search         problem 19: finding a Message by a
                                       promoted property, its laid-out
                                       columns waiting on the owner
5. Cluster coordination and placement  problem 19: the consolidation the
                                       owner agreed on 2026-11-07, begun
                                       2026-11-13 — the cluster crate is
                                       Platform and its pure part built,
                                       membership through Xmip Storage
                                       built, persist on its Rotation, the
                                       sync plane moved into it, configure
                                       placing by it; left: [sync]
6. Cross-compilation                   what runs where is
                                       `doc/planning/compatibility.md`'s,
                                       which the owner keeps
7. Organization and second owner       problem 15, independent of all the above
```

## 4. After GA

The problems the register marks after GA follow those marked required, in
the order a round chooses. Problem 20, marked not needed, waits for the
owner to close it.

After GA, recorded 2026-12-03: 282, `Start-XmipTest` tests the estate of
the folder it is started in; 283, Xmip's TLS offers one of the three hybrid
groups, and nothing signs post-quantum; 284, a test computer's copy keeps
the sender's modification times, so cargo builds stale. Recorded
2026-12-04: 288, Xmip cannot act for the sender toward a Kerberos service;
290, the .NET template calls a verification workflow that does not exist;
291, the SFTP far end answers a key query with a refusal. Recorded
2026-12-05: 293, a file an SFTP or FTP send could not remove stays where no
Receive Location of its node lists; 294, an SFTP or FTP Send Location cannot
write in a folder of its own; 296, a syslog Receive Location addressed
`syslog+tcp://` listens over UDP. Recorded 2026-12-06 from decisions no
problem held: 435, a channel binding checked only as
`tls-server-end-point`; 436, the MCP server says what Xmip holds, never how
to talk to it; 437, nothing spawns an Xmip Host Subprocess; 438, a Send
Port configures retry alone; 439, the web host runs on the operator's
computer, never on the monitoring node; 440, a node serves no alive
listener.
