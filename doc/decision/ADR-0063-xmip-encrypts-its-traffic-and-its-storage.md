# ADR-0063: Xmip encrypts its own traffic and its own storage

- Status: Accepted
- Accepted: 2026-09-25, the owner, in the words quoted below
- Date: 2026-09-25
- Related: ADR-0015 (packaging; amendment 2026-09-25, the engine is
  RocksDB; amendment 2026-10-01, Xmip Storage and the embedded engines),
  ADR-0056 (amendment 2026-10-01, the Storage role, reached over this
  record's TLS), ADR-0033 (certificates on Receive and Send; TLS is
  `xmip-core-library-tls` and its key exchange hybrid), ADR-0034 (provisioning
  versus usage), ADR-0052 (the surfaces, local and remote), ADR-0062 (every
  tool audits), `doc/planning/closed-problems.md` problems 17, 18 and 29

## In brief

- Theme: Identity and security
- Subject: What of Xmip's own traffic and storage is encrypted, and where
- Name: Xmip encrypts its own traffic and its own storage
- Order: 15
- Concepts: encryption in transit; encryption at rest; the key home

**Every connection between Xmip's own parts — node to node, a surface to a
node or to a web host, a tool to the runtime over a network — is mutual TLS
through `xmip-core-library-tls`, with its hybrid key exchange. Everything
Xmip stores of its own — the runtime store, the management store, what it
archives — is encrypted by one layer in `xmip-core-persist`, authenticated
encryption per record, whatever engine holds the bytes. A database that
belongs to someone else, which a transport only reads or writes, is
encrypted or not as its owner configures. The keys come from one key home: a
new `secret` capability — by default DPAPI on Windows and a file only the
Service Identity reads on every Unix — and PKCS#11 and vaults as further
technologies of it.**

## Context

The owner, 2026-09-25: *Xmip's internal traffic has to support encryption,
so does the storage in RocksDB and SQLite; is that feasible?* It is. The
same hour he found the runtime store had no engine at all and chose RocksDB
(ADR-0015, amendment 2026-09-25).

What exists: `xmip-core-library-tls` (client, server, STARTTLS upgrade,
X25519MLKEM768 first). What does not: any node-to-node protocol (problems 17
and 18); TLS on the web host and the remote surfaces, which speak plain HTTP
on 127.0.0.1 today; a storage engine; a key home.

## Decision

### 1. Internal traffic is mutual TLS, always

A connection between two parts of Xmip is mutual TLS through the TLS
library, both ends presenting a certificate their own provisioning gave them
(ADR-0034). There is no plain-text mode to turn on; a loopback connection
inside one machine is the one exception, and it is said where it is made.
The node-to-node protocol is born encrypted.

### 2. Stored data is encrypted in one place

`xmip-core-persist` encrypts each record before any engine sees it and
authenticates it when it is read back — AES-256-GCM through aws-lc-rs, the
crypto the TLS library already builds. The engine (RocksDB for the runtime,
SQLite for management) stores ciphertext. A key a store looks records up by
is derived with a keyed hash, so the names of what is stored do not leak
either. RocksDB's own C++ encryption hook and SQLCipher are not used: each
would be a second way, for one engine.

### 3. Someone else's database is theirs

The sqlite, mssql, mariadb, mysql, oracle, db2 and postgresql transports write where a
customer points them. Whether that database is encrypted is that customer's
choice, stated in configuration; Xmip passes the key it is given and holds
no opinion.

### 4. The keys come from one home

Data keys are wrapped by a key-encryption key held in the key home,
`xmip-core-secret`, a capability of its own: by default the platform's —
Windows DPAPI or CNG under the Service Identity, and on every Unix, macOS
among them, a file readable by the Service Identity alone (the amendment of
2026-12-06) — and the macOS keychain, a hardware module over PKCS#11 or a
vault as further technologies of the same capability. It is also the home
phase D's secrets were missing (`market-position.md` section 8). The owner
chose this, 2026-09-25, from three: the platform and pluggable, a vault only,
or PKCS#11 only.

Built 2026-09-25, clauses 2 and 4 (problem 29, steps 1 to 4). The key home
is `xmip-core-secret`, a Capability: `KeyStore` wraps and unwraps a data key
under a named key-encryption key, and `DataKey` is the one place the estate
seals at rest — AES-256-GCM and HKDF-SHA-256 through aws-lc-rs, and the
keyed hash, keyed BLAKE3 since the amendment of 2026-11-02.
Its technologies are `dpapi` (Windows, user scope), `file` (Linux and every
Unix: `0600` in `0700`, refused when wider) and `keychain` (macOS, where
`[store] key_store` names it); `pkcs11`, `vault`, `azure-key-vault` and
`aws-kms` are reserved. The Linux kernel keyring is reserved too and not used: it holds a
key until the machine restarts, and a key-encryption key lost at a restart is
lost data. The layer is `EncryptedStore` in `xmip-core-persist`, over the
`rocksdb` and `sqlite` engines; a record that fails its tag is
`PersistError::Refused` with its scope and reason, which the caller audits.
The keyed hash costs the engine the order of its keys, and the management
store its SQL; `deployment-model.md` section 7 says so. Clause 1 waits for the
web host and the node-to-node protocol (problem 29, step 5).

Built 2026-09-25, clause 1 for the web host and the remote surfaces (problem
29, step 5). The rule is `SecureSurface` in `Xmip.Surface`, once for both ends
and every .NET surface: a PEM chain and key and the anchors a peer's chain
must reach — `Certificate`, `PrivateKey` and `TrustAnchor` in a host's
`[Xmip]` table, else `XMIP_CERTIFICATE`, `XMIP_PRIVATE_KEY` and
`XMIP_TRUST_ANCHOR`, never the operating system's trust store (ADR-0009,
amendment 2026-10-21) — the forms `xmip-core-library-tls` takes them in;
and `Permits`: HTTPS always, plain HTTP to this machine only. The web host (`SurfaceBinding` in
`Xmip.Surface.Relay`) refuses plain HTTP beyond loopback and HTTPS with no
certificate before it listens; every HTTPS address presents the host's
certificate, asks a caller for one and checks it against the anchors, and
the surface hub takes no caller over TLS without one. A browser may decline
and reads the pages. Plain HTTP on loopback is bound, and said where it is
bound: a log line and an audit record per address (ADR-0062).
`RemoteOperator` reaches a node's operate listener over gRPC inside Xmip's
mutual TLS, presenting its certificate (ADR-0014, amendment 2026-10-12); the
CLI's `--remote`, the PowerShell module's `-Remote`, the
prompt and the desktop reach it through `SurfaceChoice` with the same keys.
`Start-XmipOperationWeb` takes `-Certificate`, `-PrivateKey` and
`-TrustAnchor`. Proved in `Xmip.Surface.Test` against a hub on a loopback
port with certificates a test authority issued: mutual TLS answers; a client
certificate the host does not trust, a host certificate the surface does not
trust and no certificate at all are refused. Revocation is not checked on
this path yet, the estate's being by held CRLs (ADR-0045). The TLS on this
path is `xmip-core-library-tls`'s: the runtime listens for the web host,
finishes each handshake and hands the host plain sessions, a plain loopback
address keeping Kestrel's sockets (ADR-0009, amendment 2026-10-21), and both
ends of a surface's gRPC to a node are the runtime's (ADR-0014, amendment
2026-10-12).

## Consequences

- The web host and the remote surfaces move to TLS; a browser on another
  machine reaches the monitor over HTTPS. Built 2026-09-25.
- A lost key-encryption key is lost data. Rotation and recovery belong to
  the key home's design.
- Encryption is audited like any other act (ADR-0062): a record that fails
  its authentication tag is a failure, with the scope and the reason.

## Provenance

**The owner's**, 2026-09-25: the requirement — internal traffic and stored
data are encrypted — RocksDB and SQLite as the engines, and the key home:
the platform's key store, pluggable, one `secret` capability.

**The assistant's**: mutual TLS as the means, the one layer in `persist`,
AES-256-GCM, the keyed hash for lookup keys, the rule that a customer's
database is the customer's, and each platform's key store named in clause 4. Each is the owner's to
strike.

## Amendment, 2026-09-26: every Xmip connection goes through Xmip's TLS

The web host and the remote surfaces were given TLS on 2026-09-25 through
.NET's own stack — SChannel on Windows, OpenSSL elsewhere — which negotiates
whatever the operating system offers and not the library's
X25519MLKEM768-first exchange. Asked whether that was acceptable, the owner,
2026-09-26, chose from two: **it must use Xmip's TLS.** Every connection a
Xmip program makes or accepts — the .NET surfaces included — terminates in
`xmip-core-library-tls`, so the hybrid key exchange, the trust store and the
certificate rules are one implementation (clause 1, and the rule that code
is placed once). How the .NET programs reach the library is problem 29,
step 6.

The owner restated the reason the same day, wider than TLS: *Xmip shall use
its own tool chain, dogfooding as much as possible* — now a hard-learned
rule in `CONTRIBUTING.md`.

## Amendment, 2026-10-01: Xmip Storage is reached over Xmip's TLS

**Provenance.** The owner, 2026-10-01, validated part by part with the
assistant, and re-decided later the same day: *to have one or more Xmip Nodes
with role Storage would be a safety… Xmip could just do a round robin over
Xmip Nodes roled Storage*; *The storage node may or may not carry the SQL
storage, it is an IT-infrastructure question… How IT-infrastructure designs
their Database servers is their concern*; and, on a shared database server
IT runs, option A, *Go ahead*.

Every node now reaches storage through Xmip Storage, the nodes declaring the
Storage role, round robin (ADR-0056 and ADR-0015, amendments 2026-10-01;
`deployment-model.md` section 7). A node calling Xmip Storage is Xmip's own
traffic between its parts, so it is mutual TLS through
`xmip-core-library-tls` under clause 1 and the amendment of 2026-09-26.

**Where Xmip's encryption stops** — settled by the owner, 2026-10-01: *Xmip
encrypts to Xmip Node with Role/Type Storage, from there it is the IT
infrastructure/operations to decide*; and for the embedded Storage node, kept
for tests and for single-machine and edge sites: *Well then Xmip has to
support encryption of that*.

1. **In transit, Xmip encrypts up to the Storage node.** Everything between
   a node and a Storage node travels over Xmip's own TLS (clause 1).
2. **Behind a database server IT runs, encryption is IT's.** From the
   Storage node on — its connection to the server and the data at rest
   there — IT and operations decide, for example SQL Server's Transparent
   Data Encryption or encrypted disks. That is clause 3: someone else's
   database is theirs. A secret's value is the exception: the Storage node
   seals it itself before any database server sees it (the amendment of
   2026-10-29).
3. **On an embedded Storage node Xmip encrypts its own files at rest
   itself**: every record is sealed by persist's `EncryptedStore` before
   RocksDB or SQLite sees it, as clause 2 says and as built today, and a
   Storage node under test is no exception.

## Amendment, 2026-10-16: a key on disk is a private file, written here once

Clause 4's key home also owns how a key is kept as a file. `xmip-core-secret`'s
`private_file` writes every key and identity the estate keeps on disk — the
key-encryption keys of `file` and `dpapi`, a node's certificate and key, the
cluster's authority, an ACME account key and a person's operator key:
owner-only before the first byte (mode `0600`, a created directory `0700`;
on Windows an access list of the user the process runs as and `SYSTEM`,
protected from inheritance), synced, then moved into place whole, the
directory synced after on Unix. A node's identity switches as one through a
generation folder named by one file (ADR-0034, amendment 2026-10-16). The
access list is set in `.src/private_file/windows.rs`, the one file of the crate
that allows unsafe code (ADR-0050, amendment 2026-09-25).

## Amendment, 2026-10-22: a standby keeps its primary's data keys, wrapped under its own

A standby Storage node copies its primary's engine writes as the engine
took them — a keyed hash and a sealed record (ADR-0056, amendment of this
date) — so it can open them only under the primary's data keys. **A primary
hands each database's data key to a standby inside the mutual TLS between
them, and the standby wraps it under its own key-encryption key**, in its
own key store, before it keeps a byte: the clause 2 layer seals and opens
on both alike, nothing is unsealed on the way, and neither key store ever
holds the other's key-encryption key. `xmip-core-secret`'s
`DataKey::handed` and `DataKey::taken` are the one way a data key leaves
its node; a key handed is overwritten when dropped. Each database's own
engine keys — its wrapped data key, and how far a standby has copied — are
never copied as written. The assistant's drafting, for the owner.

## Amendment, 2026-10-29: Xmip seals a secret's value itself, whatever store keeps it

Clause 4 named the key home *the home phase D's secrets were missing*. The
secrets a Location presents (ADR-0019, amendment of this date) are kept
usable, not as verifiers, since the node presents them to the party it
connects to. **A Storage node seals a secret's value itself before any
engine or database server sees it: AES-256-GCM under the administration
database's data key — derived for this one purpose, the key the key home's
key-encryption key wraps (clause 4) — with the secret's name and kind as
associated data, so a value moved to another name or kind is refused.**
The `secret` table's `sealed` column holds ciphertext alone, on an embedded
Storage node and behind a database server IT runs alike: whoever reads the
table or its backups, a database administrator included, reads no
Party's password or key, as BizTalk's Single Sign-On encrypts its store
under a master secret for the same reason. The sealing is placed once,
`persist::storage::secret::sealed` (`SecretRecord::sealed`,
`KeptSecret::opened`), which the embedded node calls and a server backend
will; on an embedded node the record is then sealed whole again, as every
record there, and its index entry holds the name alone. This narrows the
amendment of 2026-10-01 for secrets: *behind a database server IT runs,
encryption is IT's* still holds for every other record. Between a node and
a Storage node the value travels inside Xmip's mutual TLS (clause 1), and
from a surface to a node inside the operate listener's TLS or on the local
endpoint the operating system guards.

Open for the owner: Storage nodes in front of one database server, round
robin (option A), each hold their own data keys, so one node's sealed value
opens only on that node and on the standbys it hands its keys to (the
amendment of 2026-10-22); a key the Storage nodes of one database share is
not built, and no server backend is yet. Provenance: the requirement — Xmip
seals the value whatever store keeps it — is the reviewer's finding of
2026-10-29, relayed for the owner; the design is the assistant's.

## Amendment, 2026-11-02: the keyed hash is keyed BLAKE3

The keyed hash that names what a store keeps (clause 2) is keyed BLAKE3,
not HMAC-SHA-256. A Storage node computes it for every record it reads or
writes, some forty times a Message, and on a record's short place
HMAC-SHA-256 through aws-lc-rs cost about 2 µs where keyed BLAKE3 costs a
fifth of that. A Work Process turn measured in memory went from a median of
270 to 400 µs, its slowest above a millisecond, to 190 to 260 µs, its
slowest under 0.7 ms (`work_turn`, release build, three runs each on the
owner's machine under the same load). Keyed BLAKE3 is a pseudorandom
function under a 256-bit key, which is what a lookup name needs: the same
place gives the same name, and the name says nothing of the place without
the key. It is built in pure Rust (the `blake3` crate, features `std` and
`pure`), nothing assembled, since a place is one block.

BLAKE3 is not a NIST algorithm. A build that must be FIPS 140 validated
hashes with HMAC-SHA-256 again; none is required today. A store written
before this amendment is not read by a node after it: its records are found
under the old names. Before Xmip's first release nothing is migrated.

The owner, 2026-11-02: *If keyed BLAKE3 is secure enough go with it, I only
have experience with HMAC, but I can learn.*

## Amendment, 2026-12-06: a key store that does not answer is refused before the node starts, and every Unix takes the file by default

**Provenance.** Open problem 226, and the owner, 2026-12-06: *What about the
failures on the macOS machine, what can I do?* Decided by the assistant
while fixing, to be told to the owner; the default on macOS was put as a
question the same day and agreed as recommended, the file as on Linux,
one rule for every Unix.

- **Asked at phase 3.** A node keeping Xmip Storage itself asks the key
  store `[store]` names, as it validates its start (phase 3, before any host
  service starts), whether it keeps and gives the Storage node's
  key-encryption key: `KeyStore::reached`, the key read where the store
  keeps it, or made where it holds none yet, as the first wrap would make
  it. One that does not is refused in its own words, with the key stores
  the node was built with named in its place: *[store] names the key store
  'xmip-core-secret-keychain', which does not answer: key store: keychain:
  locked; ...; [store] key_store may name xmip-core-secret-file instead*.
  Until this amendment the same node got as far as accepting work (phase 9)
  and was refused there, as its databases' data key did not unwrap.
- **Every store answers it.** `reached` is part of `KeyStore`, and `Held`,
  every store keeping its key-encryption key as bytes, answers it as its
  wrap gets that key: DPAPI, the file, the keychain. A hardware module or a
  vault answers it the same way when one is written. Reading alone would
  not do: the keychain, locked, says it holds no such key, and refuses
  only when the key is made.
- **The keychain says when it is locked.** macOS keeps a key-encryption key
  in the login keychain, which opens only when its owner logs in at the
  Mac's screen: a node started over ssh or as a launchd daemon has no login
  session, and the keychain answers the key's making with
  `errSecInteractionNotAllowed`. The keychain says so: *keychain: locked;
  the login keychain opens only when
  its owner logs in at this Mac's screen, and a process started over ssh or
  as a launchd daemon has no login session*.
- **The file by default on every Unix.** Where `[store]` names no key
  store, a node's is the platform's: DPAPI on Windows, and on every Unix,
  macOS among them, the file readable by the Service Identity alone,
  `xmip-core-secret-file`, at `<data>/key`. A node is a service, on macOS a
  launchd daemon outside any login session, where the keychain does not
  open. The keychain is a node's where `[store] key_store` names
  `xmip-core-secret-keychain`, for a node run inside its owner's login
  session, and the program on macOS still links it. One rule says the
  default, `configure::store::PLATFORM_KEY_STORE`: Windows, else the file.
  This supersedes clause 4 where it names the macOS keychain the platform's
  key store by default.

Proved by the key home's test of a store reached without its key made and
refused as a wrap would be, the runtime's test of a key store that does
not answer refused at phase 3 naming the others, the keychain's own
tests run over ssh on a macOS 15 test computer, where it said it was
locked, and the configuration's test that every Unix takes the file where
`[store]` names none and the keychain where it is named.

## Amendment, 2026-12-26 — A login's password is wiped as it is dropped

The password a transport logs in with is held in memory that is overwritten
when dropped (`transport::Zeroizing`), as a key handed to a node is. So is each
copy a technology makes to present or compare it, and the line it writes a
login in (`transport::login_line`), whose room is taken from the start so that
growing leaves no piece behind. A client that keeps its buffer between lines
takes a new one once the login has gone out (problem 713).

Not wiped: the encoded login message of a binary protocol once it is written
to the connection (AMQP, MQTT, DB2, SQL Server), what a far end read from the
wire, and the operating system's own buffers.
