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

Transformation and promotion happen before subscription or orchestration decisions when required by the incoming Xmip Stream.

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

**Said again and sharper, 2026-12-31.** The owner: *A XmipStream and its context
as a XmipMessage and XmipJourney is immutable. … It takes assignment or
transformation to create new XmipStream, XmipMessage and subscriptions to create
a new XmipJourney.* The context is as immutable as what it belongs to. A step makes
no new Journey and adds nothing to the one there is: it makes an entry, a record
of its own that names the Journey. The types themselves have to refuse a change:
no open field and no way to set one afterwards, which
`test/Immutable.Test.ps1` holds (open problem 738).

**The new one names its predecessor**, the same day: *The next XmipStream,
XmipMessage or XmipJourney can and shall have a relation to its predecessor. Not
the other way around.*

**What a send makes is proven, and not kept**, the same day: *Keep the digest and
length*. A Send Port and its Send Location make what leaves in memory, and a
Preparation may encrypt it so that nobody reads it. The entry of the send has the
length and the SHA-256 digest of the bytes made, beside the Xmip Stream taken, the
one made and the Xmip Message that left (problem 756).

`runtime-model.md` section 3 holds the full statement.

## Interchange lifecycle

The interchange starts when a Xmip Stream enters Xmip.

The interchange remains until every related Xmip Message and Xmip Stream has left Xmip or reached a configured terminal state.

The interchange carries history, audit references, and promoted properties according to configuration.

## Promotion

Promoted properties may be created from received Xmip Streams, transformed Xmip Messages, assigned Xmip Messages, or send-side preparation.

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

## Amendment, 2026-12-29 — a Xmip Stream keeps the context properties of the incoming stream

The owner, 2026-12-29: *any type of incoming stream becomes a Xmip Stream, the
context properties of the incoming Stream get propagated to the Xmip Stream*.

- **A Xmip Stream has context properties of its own**, given to it as it is
  made and never changed: every header the protocol delivered, everything the
  transport observed, and where it came from. Its media type and the encoding of
  its text are two of them, each with a reader of its own.
- **Every property is propagated unless it is a secret or only a gate's.** One
  list says which are not (`context::property::withheld`): the `Authorization`,
  `Proxy-Authorization`, `Cookie`, `Set-Cookie` and `X-API-Key` headers of any
  protocol, a bearer token in a query, a SAML response, a signature and what it
  covers, the first legs of an NTLM exchange, the certificate chain, and any
  name opening with `xmip.` that is not the payload's type. A value a gate took
  as the proof of a claim is left out whatever its name. A query is left out of
  a request's address, since each parameter is a property of its own.
- **The Party goes with it.** The owner, the same day: *do not forget to
  propagate the party that the incoming stream was identified, authenticated and
  authorized with, to the Xmip Stream*. The transport's claim, its mechanism,
  how it was established and verified, and the Party it resolved to are the
  Xmip Stream's (`xmip.transport.*`, `xmip.party`), and so are those its content
  proposed (`xmip.message.*`), written once every gate has passed it. The Xmip
  Message is made after that and passes no gate: it keeps what the Xmip Stream
  has.
- **The transports say more of where content came from:** a file's folder
  (`file.folder`) beside its name, and a row's server, database and name
  (`sql.server`, `sql.database`, `sql.row`). The address itself is `source.uri`.
- **The Ledger keeps them with the Xmip Stream**, in the Section of the Xmip
  Message's record that refers to it, each as where it stands in the Message's
  Context where that has it already, so no value is written twice.

Until this amendment the code gave a Xmip Stream no context properties. The
headers went straight into the Message Context, an `Authorization` header whole
and into the Ledger with it, and all but a file's name of what a transport
observed was dropped. This replaces `context::property::KEPT` (ADR-0024,
amendment 2026-10-20) and is where the headers of ADR-0046, amendment
2026-09-25, go first.
