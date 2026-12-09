# ADR-0010: Contract, transport and handler repository boundaries

## Status

Accepted.

Renumbered from ADR-0005, which collided with ADR-0005 pre-alpha refactor discipline.

Clauses 3, 6, 7, 8 and 9 name repositories by ADR-0011's rule.

## In brief

- Theme: Modules and the boundary
- Subject: Contract, transport and representation stay separate
- Name: Contract and transport boundaries
- Order: 2
- Concepts: Handler, a runtime role and not a name; Transport, direction-neutral

`receive` and `send` own orchestration. A separate `transport` capability owns
direction-neutral transport contracts, and each transport implementation
declares whether it supports receive, send or both. Content representation is
its own family. **Handler is a runtime module role and never a repository-name
prefix.**

— written before the `xmip-core-*` rename, so read the names as
`xmip-core-receive` and so on.

## Context

The architecture manifest, accepted handler taxonomy and existing Rust crates describe incompatible repository models.

The manifest declares separate `xmip-receive-*` and `xmip-send-*` technology repositories. Earlier handler documents declare `xmip-handler-*` repositories. The module API defines a direction-neutral `TransportHandler` that may receive and send. This produces duplicate technology repositories and unclear ownership.

The Contract crate also owns structural reading and writing even though Contract, representation and Path are independent architectural responsibilities.

## Decision

1. `xmip-receive` and `xmip-send` remain orchestration capabilities.
2. A new common capability, `xmip-transport`, owns direction-neutral transport contracts.
3. Transport technology repositories use `xmip-core-transport-<technology>` (ADR-0011).
4. A transport implementation declares whether it supports receive, send or both.
5. Handler remains a runtime module role and is not a repository-name prefix.
6. Content representation repositories use `xmip-core-message-<representation>` (ADR-0011).
7. Contract technology repositories use `xmip-core-contract-<technology>` (ADR-0011).
8. Path repositories use `xmip-core-path-<language>` (ADR-0011).
9. A new common capability, `xmip-logic`, owns method and operation semantics. Logic technology repositories use `xmip-core-logic-<technology>` (ADR-0011).
10. Credential and identity presentation is not a transport technology.
11. Technology-to-technology dependencies are allowed only when explicitly declared in the manifest.
12. Each repository has one primary Rust crate whose name matches the repository name unless another accepted ADR defines an exception.

## Contract boundary

`xmip-contract` owns implication, evaluation coordination, descriptors, results and diagnostics.

Representation parsing and serialization belong to `xmip-core-message-*`. Path execution belongs to `xmip-core-path-*`. Representation-neutral structured access belongs at the Message boundary rather than inside Contract technology.

## Initial vertical slices

The first Contract slices are JSON and XML:

- `xmip-core-message-json`
- `xmip-core-path-json-pointer`
- `xmip-core-contract-json-schema`
- `xmip-core-message-xml`
- `xmip-core-path-xpath`
- `xmip-core-contract-xml-schema`

The first Transport slice is:

- `xmip-core-transport-file`
- `xmip-core-transport-tcp`
- `xmip-core-transport-http`
- `xmip-core-transport-websocket`
- `xmip-core-transport-mllp`

## Consequences

The two direction-specific technology groups are replaced by one transport group. SOAP and gRPC move to Logic. Security presentation entries leave the transport taxonomy. Legacy handler provisioning scripts are retired. Existing runtime source is migrated in later implementation pull requests after this architecture decision is accepted.

## Amendment, 2026-10-27: one transport, one repository and one loadable module; shared code in a shared module once stable

The owner, 2026-10-27, resolving open problem 5: *each transport should be
in its each repo, in its own loadable module. There might be shared code,
so stick that in a shared repo module. If the shared code is stable.*

- Each transport is one repository and one loadable module.
- Code several transports share goes into a shared module of its own, in a
  repository of its own, once that code is stable; until then it stays with
  the transport that wrote it.

## Amendment, 2026-10-28: a transport declares the schemes its addresses are entered with

With ADR-0064's amendment of this date, which lets a Location's address
choose its transport, each transport says which addresses are its own:
`transport::Configured::SCHEMES`, lowercase, at least one, the one place a
scheme is told to belong to a technology. A technology reads its own
targets under the same list (`net::Target::under(Self::SCHEMES, …)`),
where each wrote its scheme by hand before. `Configured::own_terms` is the
address in the technology's own terms, what follows `scheme://` unless the
technology reads the scheme itself. Provenance: the assistant's, for the
owner to overrule.
