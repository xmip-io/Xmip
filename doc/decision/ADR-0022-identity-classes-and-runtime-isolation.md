# ADR-0022: Identity classes and runtime isolation

- Status: Accepted
- Open against it: clause 3 is unsettled for the operator surfaces. ADR-0014's
  amendment made a surface hold runtime state in-process, so an operator session
  is a process with an identity context; ADR-0027 adds a second reason to
  settle it and settles nothing. Open problem 20.
- Date: 2026-08-26
- Related: ADR-0019 (identity, Parties and direction),
  ADR-0009 (security roles versus Actor capabilities), ADR-0014 (operator surfaces)

## In brief

- Theme: Identity and security
- Subject: Identity classes, and who may run beside whom
- Name: Identity classes and runtime isolation
- Order: 3
- Concepts: Anonymous, federated, highAssurance, sharedSecret; Delegation, constrained and unconstrained; Identity context, co-residency; Kerberos; Regulated, enterprise, standard profiles; the Security Report

Four classes — `highAssurance`, `federated`, `sharedSecret`, `anonymous` —
derived from *how an identity is proven*, never configured. **Different identity
contexts must not share a Host Service.** Constrained and unconstrained Kerberos
delegation are distinct contexts even for the same principal. The `regulated`
profile isolates `highAssurance` at the node. A violation blocks startup.

*Identity, Parties and the two directions* settles which identity wins. This
settles which identities may co-reside, which is a different question with a
worse failure mode.

## Context

ADR-0019 answered *which identity wins* when transport and message disagree. It
did not answer *which identities may run beside each other*, and those are
different questions with different failure modes. The first is a correctness
question about a single Message. The second is a containment question about a
whole node, and getting it wrong is not a wrong answer — it is a breach.

The material for this decision was recovered from `_origins`, the early design
export, on 2026-08-26. It survived nowhere else: not in `doc/`, not in `src/`,
not in `architecture.toml`. It is written there in the retired Artifact and
Handler vocabulary and asserts a Rust-only runtime that ADR-0014 and ADR-0021
have since contradicted, so the vocabulary is translated here and the
contradicted parts are dropped. The isolation rules themselves are unaffected by
either.

BizTalk is the comparison again. A BizTalk host instance runs under one service
account, and the practice of separating receive, process and send into different
hosts exists precisely so that credentials do not pool. That separation is
convention there, achieved by an administrator who knows to do it. Nothing
enforces it, and nothing reports when it has not been done.

## Decision

### 1. Every identity carries a class

Four classes, and every identity Xmip authenticates or presents belongs to
exactly one:

| Class | Means | Examples |
| --- | --- | --- |
| `highAssurance` | cryptographic proof bound to a named principal | Kerberos, mutual TLS with a verified client certificate |
| `federated` | asserted by a trusted third party | OAuth 2.0, OIDC, SAML |
| `sharedSecret` | a secret that both sides hold | API key, username and password, HMAC |
| `anonymous` | no identity is claimed | open HTTP, anonymous FTP |

The class is a property of *how the identity is proven*, not of who it belongs
to or how much it is trusted. A Party may hold identities in several classes —
ADR-0019 already allows a Party to hold identities in both directions, and this
is the same latitude on a different axis.

Class is derived from the mechanism, never configured. An operator who could
declare an API key `highAssurance` would have declared away the only thing the
classification is for.

### 2. Identity context

An **identity context** is the full set of facts under which a credential
operates. Two credentials share a context only when every fact matches.

For Kerberos, the context is:

- realm or domain
- service principal
- delegation scope — unconstrained, constrained, or resource-based constrained
- the delegation allow-list, where one applies

**Constrained and unconstrained delegation are distinct identity contexts even
for the same principal**, because unconstrained delegation makes a ticket
usable against services the constrained case cannot reach. Treating them as one
context because the account name matches is the specific mistake this clause
exists to prevent.

### 3. Different identity contexts must not share a Host Service

This is the rule. Everything above is the vocabulary needed to state it.

A Host Service, which is a process (ADR-0018, amendment 2026-10-06), runs the
work of one identity context. Where two Receive Locations authenticate under
different contexts, their work runs in different Host Services, and the runtime
places them accordingly.

The reason is memory. A process holds tickets, tokens, session keys and
connection handles; process isolation is the boundary the operating system
actually enforces, and anything finer is a promise made by whatever code
happens to be running. Xmip loads third-party Modules across a C ABI
(ADR-0012), so "whatever code happens to be running" is not a hypothetical.

### 4. The regulated profile isolates highAssurance at the node

Under the `regulated` security profile (deployment-model.md), `highAssurance`
identity contexts require node-level isolation rather than process-level. A node
carrying a `highAssurance` context carries no other context.

This is deliberately expensive. It is the profile for estates where a shared
kernel is itself the finding, and an operator selecting `regulated` is asking
for that cost.

### 5. A violation blocks startup

**Fail closed.** A configuration that would co-locate two identity contexts does
not start. It is not a warning, it does not degrade, and it does not start the
compliant half.

The violation is logged as a security-critical failure (observability-model.md
section on failure classes) and appears in the Security Report (amendment
2026-11-12). That report is mandatory rather than optional, because the population it
matters to — auditors, security review boards — is exactly the population that
will not think to ask for it by name.

*Amended 2026-08-27.* The enforcement is not exclusiveness, which ADR-0024
retired: **co-residency is decided before anything starts, not contended for at
runtime.** Which identity contexts may share a Host Service is answered when the
execution tree is built, by the planner in `xmip-core-runtime`, and a Host
Service that should not exist is never spawned. A lease would enforce a decision
already made.

## Consequences

- **The count of Host Services is driven by identity, not by load.** An estate
  with eight distinct identity contexts runs at least eight Host Services on any
  node that serves all eight. That is the intended cost and it should be visible
  in capacity planning rather than discovered in production.
- **Placement becomes a solver.** The runtime must satisfy node capability,
  identity context separation and configuration requirements together. Today's
  placement is simpler than that, and this is the clause that will force it to
  grow.
- **Anonymous is a context like any other.** Anonymous work does not share a
  process with authenticated work. It is the cheapest context to isolate and the
  one most likely to be reached by an attacker.
- **An operator can create an unsatisfiable configuration**, and will. The
  failure must name both contexts and the Receive Locations that declared them,
  because "identity isolation violation" without the two names is a message that
  sends someone reading configuration files for an afternoon.

## Alternatives considered

**Isolate by Party rather than by identity context.** Simpler to explain, and
wrong: one Party legitimately holds several credentials, and ADR-0019 depends on
that. Isolating by Party would either over-isolate a single Party or
under-isolate two contexts that happen to belong to the same one.

**Warn rather than block.** The conventional choice and the reason convention is
not enough here. A warning in a log that starts successfully is read once, by
nobody. ADR-0021 made the same argument about version floors: a rule that
reports and returns success is not a rule.

**Let the operator declare the class.** Rejected in clause 1. The value of the
classification is that it cannot be argued with.

**Thread or task isolation instead of process isolation.** Cheaper, and it
isolates nothing that matters: a compromised Module reads the address space it
runs in. Process isolation is the boundary the operating system enforces, which
is the only kind worth claiming in a compliance report.

## Amendment, 2026-11-10: the mandatory report is in the one list of every Report

The report clause 5 makes mandatory is in the one list of every Report
(ADR-0072, amendment 2026-11-10), as part of the **Security Report** (amendment
2026-11-12): every
identity context, its class and where it runs, and every isolation rule
evaluated on it with its result. The word *Compliance* is dropped from its
name, as ADR-0072 clause 8 keeps every verdict out of a Report: whether an
installation complies is the customer's judgment, and the Report presents
what it rests on. Its data is computed from the identity contexts and the
rules above, so a Quest probes for it, and it is listed on every surface as
not yet available until that Quest is built. Being in the list on every
installation is what *mandatory* asks: nobody has to know its name to ask
for it.

## Amendment, 2026-11-12: identity and isolation are the Security Report's

The Report clause 5 makes mandatory is now part of the **Security Report**,
whose Quest probes every identity context, its class and where it runs, and
every isolation rule evaluated on it with its result: the report the
amendment of 2026-11-10 put in the list, unchanged, under the name of the
Report that takes it in (ADR-0072, amendment 2026-11-12; the
owner, the same day, of the Reports: *lets reflect over what is actually
needed*, and to the list put to him, *Go ahead*). It stays mandatory, in the
one list on every installation, with the Firewall Report.

## Amendment, 2026-12-09: the Security Report evaluates clauses 3 and 4, node by node

The owner, 2026-12-09, of the Reports that answered *not yet available*:
*Let the rules go. As long as Xmip works on 2026-12-16*. The Security
Report is built, and evaluates this record's clauses on what a cluster's
file says:

- **One evaluation of clauses 3 and 4**, beside the identity context it
  evaluates: `xcore::Residency` gathers the contexts one Host Service's or
  one node's work runs under, each with its work, a context joining one it
  may share a Host Service with; `sharing` gives every two that may not
  (clause 3), and `high_assurance_beside_others` each `highAssurance`
  context beside another (clause 4).
- **Node by node.** A node's Xmip Service runs its one Host Service in
  process (`terminology.md`, *Xmip Service*), so a node's work is one Host
  Service's, and two contexts on one node are two in one Host Service: a
  gap, whose action binds the work of every context but one to another
  node.
- **One reading of the contexts**, `configure::residence`, from the
  cluster's file: a Receive Location runs under each mechanism its
  `accept.mechanism` names, the secret it holds a fact of each; a Send
  Location under each `send` identity of the Party it presents, its Party,
  value and secret facts of it, or Xmip's own certificate, mutual TLS under
  `operate.certificate` (ADR-0019 clause 3); a Work Process presents
  nothing of its own. A mechanism is found by its word among the ones the
  program composing the Report links, handed in (ADR-0068): the runtime
  hands in what the authenticate capability declares,
  `identity::authenticate::mechanism::declared()`.
- **What the file does not say is a gap**, since clause 5 decides
  co-residency before anything starts: work placed, bound only as its node
  is deployed, whose action binds it in the file; a mechanism no linked
  module declares; a Send Location presenting its own secret, whose
  mechanism its technology chooses as it connects.
- **Clause 4 asks nothing** while no configuration key selects the
  `regulated` profile (`deployment-model.md` section 4): the Report says so
  of each `highAssurance` context beside another.

Decided by the assistant within the owner's words, for him to confirm: a
row per node, and work placed counted a gap.
