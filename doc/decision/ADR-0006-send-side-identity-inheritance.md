# ADR-0006: Send-side identity inheritance

## Status

Accepted.

## In brief

- Theme: Identity and security
- Subject: Send-side identity is resolved independently
- Name: Send-side identity inheritance
- Order: 2
- Concepts: Send Location, Send Port

What Xmip presents outward is resolved without reference to what it
authenticated inbound. A Send Location may carry its own identity; where it has
none, it inherits from its parent Send Port.

## Decision

Xmip send-side execution must resolve the identity exposed to the target independently of receive-side identity.

A Send Location may expose its own identity.

If the Send Location has no identity, identity is inherited from its parent Send Port.

If the Send Port has no identity, identity is inherited from its parent Send Port Group.

If the Send Port Group has no identity, identity is inherited from the Xmip Sending Process.

## Resolution order

```text
Send Location
Send Port
Send Port Group
Xmip Sending Process
```

The first identity found in that order is used.

## Rationale

Xmip is a pub/sub platform. A message may be sent because of orchestration, subscription, replay, recovery, or operational action. The send side must therefore not depend on the original receive identity.

Targets only care which identity Xmip exposes when sending.

## Rule

Identity resolution is part of send runtime, not receive runtime.

Transport handlers receive the resolved send identity and apply it using their own technology-specific mechanism.

## Amendment, 2026-09-28: one transport trait, and the identity recorded at departure

A Send Location's transport is built through `xmip-core-transport`'s one
trait; `xmip-core-send`'s `SendTransport`, which no technology implemented, is
deleted as a second transport trait (the owner, 2026-09-28: *no code should
be duplicated*). Each departure records the level that decided and the
identity presented. The Rule's last sentence holds through ADR-0019: who
presents is found once, as the node starts (`configure::presenting::presents`),
and a transport presents that identity through its mechanism's presenter, in
a frame the technology declares (`transport::Configured::FRAMES`; ADR-0019,
amendments 2026-12-03 and 2026-12-04).
