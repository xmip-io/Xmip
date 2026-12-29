# ADR-0003: Xmip runtime flow

## Status

Accepted.

## In brief

- Theme: What Xmip is at runtime
- Subject: Runtime flow
- Name: Runtime flow
- Order: 1
- Concepts: Promotion, promoted properties; Stream-first

Xmip's flow is stream-first, security-aware, transformable, promotable,
auditable and interchange-tracked. Transformation and promotion happen *before*
subscription or orchestration decisions when the incoming Stream requires it,
because orchestration and subscription need metadata and promoted properties to
know what to do.

## Decision

Xmip runtime flow is stream-first, security-aware, transformable, promotable, auditable, and interchange-tracked.

Transformation and promotion happen before subscription or orchestration decisions when required by the incoming stream.

Orchestration and subscription need metadata and promoted properties to know what to do.

## Incoming flow

```text
Receive stream
Identify sender
Authenticate sender
Authorize sender
Create message
Create or attach interchange
Transform and promote when configured or required
Evaluate subscription or orchestration decision
Execute process or send port
Audit all significant actions
```

## Message immutability

**Amended 2026-12-29. Streams, Messages and Journeys are immutable** (the owner,
that day: *streams, messages and journeys are immutable. Assignment and
transformation can create new streams, messages and journeys*).

It ends the amendment of 2026-08-26, which held that a Message is not immutable,
since it collects context. It does so by a new Message:

```text
context changes    a new Message, the same Streams
content changes    a new Stream and a new Message
```

The new generation keeps lineage to the one before it: the generation link, not
a shared interchange identifier, carries lineage (`runtime-model.md` section 23
conflict 5).

`runtime-model.md` section 3 holds the full statement.

## Interchange lifecycle

The interchange starts when a stream enters Xmip.

The interchange remains until every related message and stream has left Xmip or reached a configured terminal state.

The interchange carries history, audit references, and promoted properties according to configuration.

## Promotion

Promoted properties may be created from received streams, transformed messages, assigned messages, or send-side preparation.

Promoted properties may travel from old messages to new messages through the generation link.

Promoted properties support subscription, orchestration, routing, audit, tracking, and operational search.

## Subscription and orchestration

A subscription looks for patterns in the message flow and creates an action.

The action may start a process or a send port.

A process may create new messages; the Journeys that follow name the Journey
they came from (ADR-0013 clause 4b).

## Send flow

A send port may be triggered by orchestration or by subscription from a receive port.

Before sending, a send port may promote and transform the message when configured or required by the destination.

The send port completes when one send location succeeds according to configured retry and location order rules.

## Audit

Audit is mandatory for:

- receive,
- identity lookup,
- authentication result,
- authorization result,
- transformation,
- promotion,
- assignment,
- subscription match,
- orchestration decision,
- process handoff,
- send port handoff,
- send location result,
- terminal success,
- terminal failure.

## Consequences

Runtime code must not route or orchestrate before required promotion has occurred.

Transform and promotion are first-class runtime concepts, not optional marketing terms.

The project must represent this flow in architecture diagrams, code contracts, and future marketing images.
