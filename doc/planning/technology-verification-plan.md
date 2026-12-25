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

A contract judges a stream against a standard; every one is testable on any
machine with fixture files. csv, avro, protobuf, openapi, asyncapi, wsdl,
schematron, regex, sql, fhir, toml, yaml, toon. Each needs: valid fixtures
accepted, broken fixtures refused with a diagnostic naming where, implies()
answering what the standard fixes, and the duplicate/`none`-class attacks of
its format refused. Verifiable this week, on Anyverse alone.

## Slice 2 — transports a laptop can prove

file, sqlite, http, websocket, smtp, syslog, mdns, ssdp, dhcp (listen-only),
loopback cases of tcp/udp already in the crate. msmq on Anyverse (a Windows
feature, nowhere else). All three platform arms where the transport touches
the filesystem.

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
