# Technology verification plan

Begun 2026-12-25 at the owner's instruction: *revise and work on all
transports and contracts; many have never been tested and some cannot be on
this hardware.* The manifest agrees: 58 technologies, 45 transports and 13
contracts, every one `scaffolded`, none `verified`.

The ladder each climbs: scaffolded -> implemented (its tests exist and pass
somewhere) -> verified (its tests pass against a real counterpart on a named
machine, recorded in the register). The register entry is the proof; a
technology without one stays where it is.

## The machines

| Name | What it is | What it proves |
| --- | --- | --- |
| Anyverse | this Windows computer | Windows arm, MSMQ, SMB client, local servers |
| Pluto (pluto.lan) | the Linux box | Linux arm, performance, containers, LAN protocols |
| macOS VM | on this computer | the third platform arm for file, claims, TLS |
| AlmaLinux WSL | on this computer | cheap Linux checks without crossing the LAN |

## Slice 1 — the 13 contracts: no hardware excuses

A contract judges a Xmip Stream against a standard; every one is testable on any
machine with fixture files. csv, avro, protobuf, openapi, asyncapi, wsdl,
schematron, regex, sql, fhir, toml, yaml, toon. Each needs: valid fixtures
accepted, broken fixtures refused with a diagnostic naming where, implies()
answering what the standard fixes, and the duplicate/`none`-class attacks of
its format refused. Verifiable this week, on Anyverse alone.

### Slice 1 verification register

Anyverse (Windows) and Pluto (Linux) each passed 125 technology tests,
18 shared Contract tests and 24 standard unit tests, including the 13
factory cases below. No tests failed or were ignored in the final run.

The fixtures exercise the 13 linked factories through the standard Validate
module. Each must accept a valid Stream, refuse a broken one with a location
in its diagnostic, and answer the module's `implies` query for its Contract,
version and representation. An unbound descriptor and facts about a customer
must remain unknown.

| Contract | Own tests | Additional case in the shared fixture suite |
| --- | ---: | --- |
| AsyncAPI | 4 | Repeated channels member |
| Avro | 14 | Duplicate record field and invalid Boolean |
| CSV | 10 | Short row and unclosed quote |
| FHIR | 5 | Escaped spelling of a duplicate nested member |
| OpenAPI | 6 | Repeated paths member |
| Protobuf | 11 | Legal repeated tags, illegal field zero and truncated value |
| Regex | 7 | Invalid UTF-8 at a known byte |
| Schematron | 11 | Unclosed XML and duplicate attribute |
| SQL | 15 | Unclosed quote and parenthesis |
| TOML | 10 | Duplicate key and incomplete array |
| TOON | 12 | Duplicate object, table and list item fields |
| WSDL | 6 | Wrong root and duplicate attribute |
| YAML | 14 | Duplicate key and incomplete sequence |

See [the portable fixtures](../../module/core/capability/unit/src/validate/verification.rs)
and [the Receive tests](../../module/platform/runtime/tests/running/acceptance.rs).
The latter send repeated fields and malformed JSON through a signed HTTP
Receive Location to a TCP destination. With no configured content step,
a valid header alone never invokes a validator. Transfer, Light and Context
carry the bytes unchanged. The configured JSON Contract at either the
Location or Port refuses malformed JSON and records the refusal in Audit.

**Scope.** Receive runs the Location before its Port. Send runs the Port
before its Location. Prepare works on Streams. A configured Transform changes
the representation. After publication, a Subscription can route an order
requiring an article or service lookup to a Work Process. A different
Subscription can route an order ready for delivery directly to a Send Port
or Send Port Group. The Contract does no catalogue lookup and chooses no
winner among ambiguous fields. See ADR-0013, ADR-0031, ADR-0042 and ADR-0047.

These are fixture results. Independent product interoperability and full
standards conformance remain outside this run. The manifest retains its
existing maturity declarations.

## Slice 2 — transports a laptop can prove

file, sqlite, http, websocket, smtp, syslog, mdns, ssdp, dhcp (listen-only),
loopback cases of tcp/udp already in the crate. msmq on Anyverse (a Windows
feature, nowhere else). All three platform arms where the transport touches
the filesystem.

### Slice 2 verification register

| Local test suite | Anyverse | Pluto |
| --- | ---: | ---: |
| File | 45 | 43 |
| SQLite | 12 | 12 |
| HTTP | 53 | 53 |
| WebSocket | 19 | 19 |
| SMTP | 25 | 25 |
| Syslog | 15 | 15 |
| mDNS | 11 | 11 |
| SSDP | 11 | 11 |
| DHCP | 11 | 11 |
| TCP | 7 | 7 |
| UDP | 8 | 8 |
| MSMQ protocol | 20 | 20 |
| **Passed** | **237** | **235** |

The default Cargo suites had no failed or ignored tests. File includes
platform-specific checks. All network checks used local fixtures. DHCP
used isolated loopback datagrams, with no traffic to a site's DHCP service.
MSMQ exercised the SRMP protocol. The Windows host had no native MSMQ
service installed, so a real queue exchange remains unverified.

Independent clients and wire fixtures initially passed 10 of 11 cases
on each host. SMTP lost the last line ending from Python’s smtplib.
After [the framing fix](closed-problems.md#697-smtp-drops-the-final-line-ending-from-an-external-message--resolved),
all 11 passed on both hosts. Four additional tests in the SMTP and POP3
repositories exercise standard peers in both directions. The table above
records the original suite counts before those tests were added.

## Slice 3 — transports a container can prove (WSL or Pluto)

postgresql, mariadb, mysql, mssql, sqlite's siblings; kafka, redpanda,
rabbitmq, activemq, amqp, mqtt; nfs, smb, sftp, webdav; snmp against an
agent container. One compose file per family, kept in the technology's own
repo per ADR-0020 clause 3.

## Slice 4 — transports needing two Xmip nodes

as2, as4, peppol (self-paired nodes exchanging with each other), ethernet
raw frames across Anyverse<->Pluto on the LAN.

## Slice 5 — honest impossibles on this estate's hardware

bluetooth, thread, ieee 802.15.4 radios; the industrial buses - canopen,
j1939, hart, ethercat, profinet, s7comm, dnp3, cotp, uds - which need PLCs
or bus hardware; db2 and oracle (licensing); aws and azure (paid accounts,
owner's call). These stay `scaffolded` with their reason recorded in the
manifest, the [[retired]]-style honesty: an entry nobody can test is marked
untestable-here, not quietly left looking forgotten.

## Order and ownership

Slices 1-2 are volume work with clear proofs: Codex-shaped, this plan as the
work order. Slice 3 needs the compose files designed once. Slice 4 is design
work. Slice 5 is a manifest edit and an owner decision on the cloud pair.
