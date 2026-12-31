# Work Process engine review, 2026-12-18

Keep the current engine as the reference. Neither reviewed Rust release can
replace it safely today. The owner has since ruled, 2026-12-30, that Xmip is
forking the engine (ADR-0035, amendment that day); what the review found stands,
and is what the fork has to mend. Defer new Xmip transaction and compensation semantics
while evaluating upstream improvements. This review changes no architecture,
dependencies, stored Instances or deployed units.

## One execution engine

The owner requires one Work Process execution engine for Xmip. The current
engine remains the sole production implementation. An upstream engine that
qualifies would replace it. The evaluation checkouts are isolated from the
product. No engine selector or per-process choice is required.

Before switching, establish who maintains the upstream release, how fixes
reach offline installations and how existing waiting Instances resume.
Different design formats can still target that one engine.

## What a replacement must preserve

[ADR-0066](../decision/ADR-0066-routes-are-configured-transforms-and-processes-are-compiled.md)
separates design formats from execution. The BPMN compiler runs at design time.
The deployed unit advances an Instance with one event and returns work for Xmip.
Storage commits the Instance, correlation ownership, timer and Message changes
together with the Journey. Competing nodes cannot both commit the same turn.
An external payment still needs its own deduplication and recovery strategy.

An embedded Rust implementation could take over execution while keeping the
designer, compiler and Storage. It must expose enough state to resume on another
node offline, with no second database, service or independent commit. Check
support for old stored Instances and compiled units before changing the engine.
The current compiler explicitly refuses BPMN transactions, cancellation and
compensation. Durable waits alone do not provide these features.

## Can a business owner read the Work Process?

The owner requires Work Processes to stay focused on business decisions.
BizTalk Orchestrations provide comparison cases only. Matching their
programming model is no acceptance criterion.
Evaluate that requirement independently of execution speed. A reviewer
should be able to follow the order, explain who decides, see what is awaited
and say what happens if a deadline passes. For example, after a confirmed
charge, a failed shipment can lead to a refund and release of reserved stock.
A declined payment must never take the refund path.

Show the business facts in place. A payment must belong to this order.
The designer can explain the match by Order ID and flag a missing binding.
Keep key extraction, queue addresses, database writes, transport retries,
replay protection and credentials out of the business steps. Bind technical
details at the Ports and Locations and reuse central Party and Secret
references. Receive Ports and Locations prepare incoming data for the
business. Send Ports and Locations adapt and deliver the outgoing Message.
Locations handle the actual endpoint and transport. The runtime and Storage
retain responsibility for checkpointing and recovery.

For example, the Work Process asks for payment and waits for the outcome
for this order. A subscription routes the request to a Send Port. A Send
Location reaches the payment provider. For an asynchronous reply, a Receive
Location and Port handle the provider's notification. The Work Process can
then act on payment confirmed, declined or still unknown. A transport
acknowledgment alone never means the customer paid.

When the only requirement is to receive, transform and forward a Message,
use a subscription to a Send Port directly. No Work Process is required.

Test a candidate by changing the payment provider and restarting a worker
after a charge. Neither change should require redrawing the order. An unknown
payment outcome must remain distinguishable from a decline. If reconciliation
requires a person, show that decision and who owns it. If the engine requires
authors to draw retry loops, locks or recovery bookkeeping for every payment,
it fails this criterion even if it executes the diagram correctly.

## Evidence from published packages

Reviewed crates.io source archives after checking SHA-256 against registry
metadata. Two findings were subsequently tested in local Git checkouts. Both
packages are Rust libraries. The declared licenses below cover the direct
packages. A complete dependency license audit and disconnected installation
test remain prerequisites for adoption.

### [bpm-engine 0.2.0](https://docs.rs/crate/bpm-engine/0.2.0/source/) (MIT)

The more promising candidate for a future review has separate storage traits
and a Saga model. Two issues block using it today.

- [Start](https://docs.rs/crate/bpm-engine-runtime/0.2.0/source/src/process_start_handler.rs)
  discards the result of saving the Instance and returns a token arrival even
  when the save fails. The completion handler also ignores a failed save.
  A storage adapter alone cannot rely on the returned events as proof of
  success. The surrounding host would have to detect failures and prevent
  all dependent effects from escaping.
- [The XML parser](https://docs.rs/crate/bpm-engine-bpmn/0.2.0/source/src/parser.rs)
  skips unrecognized process children. Comparing its match arms with the
  direct children of Xmip's Order Approval design finds both the assignment
  task and the send task missing. For the partial delivery fixture it skips
  three data objects, three references, a task, a subprocess, a boundary
  event and a send task. This checks parser coverage only. A later stage
  could reject the incomplete graph. Keeping Xmip's compiler would avoid
  that parser, but the core NodeType also lacks a direct correlated receive
  or boundary timer. A separate timer store does not establish that behavior.

### [bpmn-engine 0.1.0](https://docs.rs/crate/bpmn-engine/0.1.0/source/) (Apache-2.0)

- [Exclusive gateway](https://docs.rs/crate/bpmn-engine/0.1.0/source/src/elements/gateway.rs)
  can select the first conditional branch without evaluating its expression.
  An earlier default can also keep a later matching branch from winning.
  The parallel join lacks token synchronization.
- [The executor](https://docs.rs/crate/bpmn-engine/0.1.0/source/src/engine/executor.rs)
  adds outgoing targets after a completed activity without testing conditions.
  Intermediate event waiting is unfinished in src/elements/event.rs. The
  published implementation does not establish a durable correlated resume
  and a shared commit with Xmip Storage.

## Isolated execution results, 2026-12-18

The independent Rust tests ran offline with a locked dependency set. Upstream
warnings were displayed for this experiment. Xmip's build settings still
reject warnings. No upstream dependency was added to the product.

- At bpm-engine e9e2a493a3fb the parser returned only Start and Done for
  both receiveTask and sendTask. Compilation then rejected both graphs
  for missing flow targets and sources. Neither graph ran.
- At bpmn-engine-ts 8d960cc17aa4 the exclusive gateway selected Ship in 42
  of 64 fresh definitions with a literal false condition and Review as the
  default. This is one observed count, not a probability estimate. No
  shipment was sent. The test inspected the selected target.

The original storage and join findings came from source review. These tests
exercise individual APIs and establish no throughput or recovery guarantees.

## Reproducible acceptance cases

Use the existing test target `xmip-core-process-bpmn --test order_in_parts`
as the functional reference. Its
[design](../../module/core/capability/process/bpmn/tests/design/order-in-parts.bpmn)
and [test](../../module/core/capability/process/bpmn/tests/order_in_parts.rs)
exercise partial delivery, a different order key and a deadline.

1. Make the first save fail. No dependent event may escape. Retry on a
   different node and require one committed Instance and one publication.
2. Put a false approval condition first, then a true refusal and a default.
   Permute default placement. Only refusal may run. Hold one input of a
   parallel join and verify that no step after it runs until both arrive.
3. Resume from persisted state with a different order key, then the right
   one. Race a timeout against a delivery on two nodes. Require one winner
   and consistent Message, Journey, timer and key ownership.
4. Fail shipment after a confirmed charge. Restart during refund, including
   after the provider accepts it but before the local commit. Verify one
   refund using the provider's idempotency key and one inventory release.
   This is a proposed compensation test, beyond the current reference.

All four Xmip order tests passed offline on 2026-12-18. They cover the
existing reference behavior, not all the proposed acceptance cases above.

[Four upstream issue drafts](work-process-engine-issues.md) include source
revisions and regression cases. On 2026-12-18 the upstream start and completion
handlers still ignored save errors. Gateway conditions and synchronization
were still unfinished. A search of public issue and pull request titles and
descriptions found no clear duplicate. No BPMN specification defect was identified.

Two upstream draft pull requests now carry fixes and regression tests.
[Parser diagnostics](https://github.com/Colin4k1024/bpm-engine/pull/101)
identify unsupported message tasks where they occur. This does not implement
those tasks. [Work Process persistence](https://github.com/Colin4k1024/bpm-engine/pull/102)
adds fallible dispatch and stops progress on a failed start or completion.
The fork passed 122 BPMN and 25 runtime tests with existing Cargo manifest
warnings displayed. The upstream workspace as a whole was not tested.

## Storage integration review

The [fork](https://github.com/xmip-io/bpm-engine) starts at
e9e2a493a3fb. It is separate from the Xmip workspace and product.

The upstream ProcessInstanceStore saves an Instance by upsert. TokenStore
separately claims and updates versioned tokens. The token arrival handler
also writes timers, external tasks, approval records and join state. Several
of these calls discard errors. Reporting failed starts and completions is a
first step. It cannot provide atomicity across the other stores.

Before attempting an adapter, require one bounded execution step that
can stage all effects, including external work requests. Xmip Storage must
be able to reject a stale turn without releasing any effect. Retry against
fresh state and publish work only after commit. Verify this by killing the
worker on either side of the commit and racing a second node for the same
order. A separate commit inside each upstream store would fail this test.
No provider-specific code belongs in the upstream engine.

## Performance and decision

Neither release passed the correctness review. Timing an omitted wait or
skipped branch would reward less work. No relative speed claim follows.
For a candidate that clears the above cases, measure the same compiled flow
on the same idle host in optimized builds. Report turn latency separately
from durable commit latency, p50 and p99, throughput and memory per waiting
Instance. Keep payloads, concurrency, storage and durability identical.
Exclude compilation from turn timing and report it separately.

Revisit when a release exposes failure-aware execution and the required
wait and gateway behavior, upstream or in Xmip's fork.
If an adapter must implement routing decisions, recovery and compensation
itself, adopting that engine would leave Xmip maintaining those semantics.
