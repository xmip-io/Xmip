# ADR-0038: Locale-neutral internally; globalization at the data boundary only

- Status: Accepted
- Date: 2026-09-06
- Related: ADR-0021 (current platforms), ADR-0031 (configuration is TOML),
  doc/architecture/market-position.md

## In brief

- Theme: The shape of the estate
- Subject: Xmip has no product i18n; globalization lives only where it parses data
- Name: Locale-neutral internally
- Order: 10
- Concepts: Globalization, scope; locale-neutral; the data boundary

**Xmip is an integration platform, not an end-user application, so it carries no
product internationalization — no translated UI, no localized messages. English
throughout code, logs, health, documentation and scope URIs. Globalization
matters only at the data boundary, where Xmip parses or formats a Party's data,
and there the locale is the Party's declared convention, never the server's.**

## Context

The owner, 2026-09-06: *I conform to English. Does Xmip need globalization apart
from time, calendars and formatting of data? I think that is enough.* It is. An
integration platform's users are systems and the operators who run it, not a
consumer audience, so the cost of an i18n framework, resource bundles and a
translation process buys nothing. What it must get right is the data it moves
between systems that disagree about how data is written — and getting that wrong
corrupts values silently, which is worse than any missing translation.

## Decision

### 1. Invariant everywhere internal

Code, configuration, logs, health evidence, documentation and scope URIs are
English and locale-neutral. Machine-read text is formatted with the invariant
culture, so a document means the same on every host — `NodeConfiguration` writes
with `InvariantCulture` precisely so a German-locale machine does not write
`1,5` where the parser expects `1.5`. This is the safe default and the one that
prevents the classic locale bug.

*Note, 2026-09-24 (open problem 25, row b):* `NodeConfiguration` no longer
formats values itself. Since that date the TOML library behind `Xmip.Surface`'s
`TomlDocument` writes the node configuration, and it writes invariant. The
example stands for what it illustrates; the decision is unchanged.

### 2. Locale-aware only at the data boundary

Three concerns, and only these, are locale-aware, at the edge where Xmip reads or
writes a Party's data:

- **Time and calendars** — time zones, daylight saving, and the ambiguity of a
  date like `01/02/2026`; the substrate for scheduling, retention windows and
  timestamps.
- **Number and data formatting** — decimal separators, digit grouping, currency;
  because integration moves values between systems that format them differently.
- **Character encoding** — UTF-8, Latin-1, EBCDIC off a mainframe EDI feed; part
  of reading a Party's bytes as text.

In each, the locale is a property of the **Party or the contract**, declared in
configuration, not inherited from the host the node runs on.

### 3. No i18n framework

There is no localization of Xmip's own surfaces and no resource-bundle
machinery. If a future deployment needs an operator UI in another language, that
is a decision for then; nothing here builds toward it, and nothing should.

## Consequences

- A whole category of work is bounded out: no translation pipeline, no locale
  resource files, no per-culture UI.
- Data-boundary correctness (time, number, encoding per declared convention) is
  in scope for the transport and contract capabilities, and is where locale code
  is allowed to live.
- Internal formatting stays invariant; a reviewer treats a non-invariant format
  call outside the data boundary as a defect.

## Amendment, 2026-09-26: a stream is bytes; text is Unicode, UTF-8 first

The owner, 2026-09-26: *UTF in its versions is the base, UTF-8 as base*, and
then: *streams are streams, do not enforce UTF unless asked for.*

- **A payload is bytes.** The content of a Xmip Stream or Xmip
  Message is carried as it arrived.
  Nothing on the message path decodes, validates or transcodes it as text
  unless a Contract, a transform or a technology's settings ask for text.
- **Text Xmip reads or writes is Unicode**, in any of its encoding forms —
  UTF-8, UTF-16 and UTF-32, either byte order. UTF-8 is the default wherever
  no encoding is declared, and the only form of Xmip's own text:
  configuration, logs, audit, Events, the operator surfaces.
- **Other encodings** (Latin-1, EBCDIC and the rest in clause 2) are read and
  written only where a Party's Contract or a technology's settings declare
  them.

## Amendment, 2026-11-05: Xmip works on text and stores it in UTF-8

The owner, 2026-11-05: *All work and storage has to be done in UTF-8.*
UTF-16 was weighed as a cluster's choice and not taken: every reader in
Xmip — the Contracts, the Paths, Convert, the language's own strings, JSON
between systems (RFC 8259 section 8.1) — reads UTF-8, so a UTF-16 cluster
would translate in front of every step that reads text and double what it
stores, for nothing a target cannot be given on the way out.

- **Work is UTF-8.** Every step that reads a Stream as text — a Contract, a
  Path, a Map, Convert, Routing on content — reads UTF-8.
- **Storage is UTF-8.** Text in the Ledger and the archive is UTF-8.
- **Translated at the boundary, by itself.** A text Stream in another
  encoding is translated to UTF-8 once, as it arrives, in Receive
  Preparation, from the encoding its Location or Contract declares; and
  once on its way out, in Send Preparation, to the encoding its target
  declares. Both follow from the declaration; no step names them.
- **A Xmip Stream's content is still bytes.** Binary — an archive, an image, a signed
  envelope before it is verified — is never translated (the amendment of
  2026-09-26 stands). A signature or an encryption is undone before the
  text is translated, since it covers the bytes as sent; what is stored
  is the translated text. Keeping a Party's exact bytes, for a dispute,
  is archiving them before translation, a choice of its own.

What is stored, and when text is translated, are the next amendment's.

## Amendment, 2026-12-29: the encoding travels with the Stream, and text is translated when it is needed

The owner, 2026-12-29: *Think about encoding, it has to be carried with the
stream, as a context property. If you do not know where you are coming from,
you do not know where to go to!* Of when: *We do not need the UTF-8 encoding
until it is needed.* And of a Message no step reads: *If there is a simple
Receive/Send Subscription. Nothing touches it, pass it through.* Streams,
Messages, Journeys and what is stored of them are immutable (ADR-0003,
amendment 2026-12-29), so what arrived is what is stored. Two points of the
amendment before this one change: storage is no longer UTF-8 but what came,
and nothing is translated as it arrives.

- **Found once, as a Stream arrives**, in what comes out of Receive
  Preparation, so after a signature, an encryption or a compression is
  undone. The first that says one is believed: the Receive Location's
  `encoding`; the byte order mark; the XML declaration; the `charset` its
  transport was told. Where nothing says one, nothing is guessed.
- **Carried with it.** The Stream says its encoding, and so does its record in
  the Ledger. The Message is created with it as the property
  `xmip.payload.encoding`, beside `xmip.payload.content-type`: Xmip alone
  writes it, and a filter can read it.
- **Work is UTF-8, translated when the first step asks.** A Contract, a Path,
  a Transformation, a Debatch and Identify read UTF-8, translated once for
  all of them, strictly: bytes that are not the encoding are refused, never
  replaced. What Xmip writes is UTF-8, in a new Stream whose Message still
  carries the property.
- **Stored as it came.** Nothing is written over and nothing is stored twice.
- **Decided once more as a Message leaves**, by the way it leaves (the owner,
  2026-12-29: *Send Port Group, Send Port, Send Location*): each of the three
  can name an `encoding`, and the closest to the far end decides, the Send
  Location's before its Send Port's before the Group's. Two Ports leaving by
  one Location may name different ones; the Groups one Port is in name the
  same, or the node is refused. Where none names one it is the property, else
  UTF-8. Where that is what the bytes are in, they
  go out as they are and no translation runs, so a Message no step reads
  leaves byte for byte as it came. Else the text is translated as it is
  sent, before Send Preparation, and its XML declaration names what is
  written. A character the encoding does not have fails the send before the
  far end sees a byte, and the refusal names the encodings, never the
  content.
- **Binary is never translated**, unless one of the three names an encoding:
  it is then text by that word, and refused where it is not.
- **Said once.** An `encoding` given where a Character Encoding step is attached
  as well is refused as the node starts: only one of the two
  can be what the bytes are in.

## Provenance

The position is the owner's, 2026-09-06: English internally, globalization only
for time, calendars and data formatting. The invariant-internal / locale-at-the-
boundary framing and the encoding addition are the assistant's drafting of it, on
the instruction to write it down.
