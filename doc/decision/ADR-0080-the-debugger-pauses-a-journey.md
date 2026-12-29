# ADR-0080: The debugger pauses a Journey, and a pause is a record

- Status: Proposed
- Date: 2026-12-28
- Related: ADR-0013 (the Journey), ADR-0014 (the operate listener and the
  one apply), ADR-0018 (the runtime and its measured operations), ADR-0052
  (actions declared on their types; Pause, Resume and Debug, amendment
  2026-12-28), ADR-0056 (Xmip Storage and its standby), ADR-0064 (developers
  design in VS Code), ADR-0066 (the Expression)

## In brief

- Theme: What Xmip is at runtime
- Subject: How a person follows one Journey through a running cluster without holding up the others
- Name: The debugger pauses a Journey, and a pause is a record
- Order: 20
- Concepts: debugger; activation; breakpoint; paused Journey; hit count

**The Xmip Debugger is activated for a cluster by a person and is off until
then. A breakpoint stands on a scope, may name an Expression, a hit count and
one Journey, and pauses one Journey at a time while the others pass. A paused
Journey is a record in Xmip Storage, never a waiting thread: its claim is
released, its place in its sequence is kept, and any node may take it on as it
is resumed. The rule is `xmip-core-debugger`, which holds no I/O; every
surface reaches it through the C ABI.**

## Context

The owner, 2026-12-28: *A live debugger is needed. Not like BizTalk, it only
has an Orchestration debugger. Xmip needs a debugger from Receive Location to
Send Location*; *Xmip is not building code, so the debugger has to be activated
or deactivated*; *yes, the breakpoints belong to the cluster*; and *debugging to
its core is C ABI, CLI and PowerShell*. The ROADMAP holds the whole of it, *The
Xmip Debugger*.

## Decision

1. **Off, it costs one look at a value in memory** for each Journey, measured
   in the runtime's `tests/measured`.
2. **Activation and breakpoints are the cluster's**, kept in the
   administration database: `debugger`, `breakpoint` and `paused_journey`. The
   nodes are told by an event. A node that joins reads them before its first
   Message. An activation ends when the whole cluster restarts, a lone
   Storage node included, so a forgotten one does not stay on.
3. **A breakpoint may be set before activation**, and Debug is refused in words
   while the debugger is not active.
4. **The decision is in two halves.** A node asks which breakpoints a Journey
   reaches: the scope, the Journey named and the Expression. Xmip Storage then
   decides under its one writer: the hit count, and whether another Journey is
   already paused there. So two nodes never both pause at one breakpoint that
   holds one.
5. **A sequence keeps its order.** The Messages behind a paused one in its
   sequence wait, and all others pass.
6. **Removing a breakpoint leaves its Journeys paused; deactivating resumes
   them all.**
7. **Rights**: an Observer reads, an Operator activates, sets, removes and
   resumes, and a paused Journey's content is a Developer's to read. Each act
   and each reading of content is audited with who did it.
8. **Bounds**: 256 breakpoints; a scope and an Expression of at most 4,096
   bytes each; 256 paused Journeys in a page; one wait for the next pause of at
   most 25 seconds, after which the caller asks again.
9. **A breakpoint stands anywhere in the chain through Xmip**: at Receive
   Location, Receive Port, Promote and Prepare as a Journey is received; at the
   Subscription; at the Work Process and each step in it; at Send Port, Send
   Port Group, Demote, Prepare and Send Location as it is sent; and at any other
   step between them. One rule and one record serve them all.

## The surfaces

- **C ABI**, `xmip_operate.h` section 33: `xmip_surface_debugger_v1`,
  `xmip_surface_set_breakpoint_v1` and `xmip_surface_paused_journey_v1`.
  Activating, deactivating, removing, Debug and Resume are actions of section
  30, declared on their types.
- **CLI**: `xmip debug`.
- **PowerShell**: `Enable-` and `Disable-XmipDebugger`; `Get-`, `Set-` and
  `Remove-XmipBreakpoint`; `Get-XmipScope -PausedJourney`; and
  `Invoke-XmipAction -Action Resume`.

## Built

2026-12-28: a breakpoint on a Subscription, on every surface above. Not built,
in this order: the rest of the chain of clause 9; stepping and setting a value; visualizers; a Module's own code.
The Debug Adapter for VS Code and other editors, and the two acts in
Operations, follow the first of them.

## Provenance

A debugger for the whole path, its activation for a cluster by a person, the
breakpoints as the cluster's, the Messages behind a paused one waiting, and the
words Pause, Resume and Debug are the owner's, 2026-12-28. Clause 9 is the
owner's, 2026-12-29: *The debugger pauses all levels*, those it names, and *a
breakpoint anywhere in the chain through Xmip*. The pause as a record, the two
halves of the decision, the rights and the bounds are the assistant's drafting,
open to the owner's striking.
