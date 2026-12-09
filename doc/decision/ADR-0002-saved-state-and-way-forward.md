# ADR-0002: Saved state and way forward

## Status

Accepted.

## In brief

- Theme: How the work is done
- Subject: Memory lives in the repository
- Name: Saved state and way forward
- Order: 4

Xmip's project memory is stored in the repository, never in conversation
history. Every significant decision becomes an artifact. This document exists
because of that rule.

## Decision

Xmip project memory shall be stored in the repository, not in conversation history.

Every significant decision shall be captured as a project artifact.

## State anchor

The project source of truth is now:

```text
doc/decision/
doc/architecture/
```

## Current direction

Xmip is a distributed integration platform system.

Xmip Continuum is the umbrella and source composition repository.

`xmip-core` is the core contract and platform model repository.

A capability's technology repositories contain technology-specific
implementation, named `xmip-core-<module>-<standard>` (ADR-0010, ADR-0011).

## Runtime flow baseline

```text
Receive stream
Identify sender
Authenticate and authorize
Transform and promote
Create or update message and interchange metadata
Evaluate subscription or orchestration decision
Execute process or send port
Optionally transform and promote on send side
Send
Audit all significant actions
```

## Refactor direction

Stop growing Xmip Continuum as a mixed prototype.

Move stable core concepts into `xmip-core`.

Move technology-specific code into its capability's technology repositories,
such as `xmip-core-transport-<technology>` (ADR-0011).

Keep decisions and architecture in the Continuum repository until a separate documentation repository is justified.

## Next work

1. Move core contracts to `xmip-core`.
2. Continue module loading from the core contract model.
