# Work Process engine issue drafts

The parser and exclusive gateway findings were reproduced in isolated tests.
The persistence and parallel join cases are proposed regression tests. Each heading
can be used as an independent issue title in the linked repository.

## Work Process start emits TokenArrived even when the Instance save fails

bpm-engine-runtime 0.2.0 and upstream start handler

[Source tree](https://github.com/Colin4k1024/bpm-engine/tree/e9e2a493a3fb)
in `crates/runtime/src/process_start_handler.rs`

A caller can receive a token for an Instance that was never persisted.
The start handler discards the save result before returning TokenArrived.
The completion handler also discards a failed save and logs completion.

1. Supply a definition store that returns a valid start node and an Instance
   store that returns an error on the first save without writing anything.
2. Handle ProcessStarted. Capture the returned events and read back the Instance.
3. Check that the caller can distinguish a failed write from successful progress.
   No dependent event should be released until persistence succeeds.
4. Retry after restoring the store. Expect one persisted Instance and one token.
5. Repeat with an existing running Instance and a failed completion save.
   Ensure that the caller can detect the failure and retry.

Would you accept a change to propagate the store error through the dispatcher
or use an existing retry mechanism? Returning an empty event list alone would
leave a caller unable to distinguish failure from successful completion.

## Exclusive gateway takes a false branch and depends on default placement

bpmn-engine 0.1.0 and upstream gateway

[Source tree](https://github.com/com-junkawasaki/bpmn-engine-ts/tree/8d960cc17aa4)
in `src/elements/gateway.rs`

In an isolated test, build a fresh definition with two outgoing flows, Ship
with a literal false condition and Review as default. Execute the gateway
activity directly. In 64 fresh definitions, 42 selected Ship. The count can
vary because get_outgoing_flows iterates a hash map. Expect zero Ship results
or an explicit error if literal conditions are unsupported.

An additional regression case should exercise three outgoing flows.

| Flow | Condition | Destination |
|---|---|---|
| A | approved is true | Ship |
| B | approved is false | Decline |
| C | Default | Manual review |

Set approved to false. Execute the gateway with A, B, C and again with C, A, B.
Both runs should select B. The current code checks whether a condition exists
and can select A without evaluating it. When C comes first, its selection
prevents B from winning. An unsupported expression should produce an explicit
error before any business action runs.

Please also cover the ordinary completed activity path in src/engine/executor.rs.
It adds every outgoing target even when a condition is present.

## Parallel join should wait for every incoming branch

bpmn-engine 0.1.0 and upstream parallel gateway

[Source tree](https://github.com/com-junkawasaki/bpmn-engine-ts/tree/8d960cc17aa4)
in `src/elements/gateway.rs`

Split an order into inventory reservation and payment authorization. Join
both branches before a single dispatch activity. Finish inventory first
and hold payment. Dispatch must run zero times until payment finishes,
then exactly once. Repeat in reverse order and interleave a second order
to check that tokens from different Instances cannot complete the join.

The parallel gateway implementation identifies token synchronization as
unfinished. Until supported, explicitly refusing such joins would prevent
a model author from relying on a synchronization guarantee.

## Report unsupported executable BPMN elements when parsing a process

bpm-engine-bpmn 0.2.0 and upstream parser

[Source tree](https://github.com/Colin4k1024/bpm-engine/tree/e9e2a493a3fb)
in `crates/bpmn/src/parser.rs`

Pass this document to the XML parser and inspect the returned flow nodes.

```xml
<definitions xmlns="http://www.omg.org/spec/BPMN/20100524/MODEL" targetNamespace="urn:demo">
  <process id="Order" isExecutable="true">
    <startEvent id="Start"/>
    <receiveTask id="Payment"/>
    <endEvent id="Done"/>
    <sequenceFlow id="a" sourceRef="Start" targetRef="Payment"/>
    <sequenceFlow id="b" sourceRef="Payment" targetRef="Done"/>
  </process>
</definitions>
```

The released parser skips the receive task while retaining flows that refer
to Payment. Reproduced with both receiveTask and sendTask. Compilation then
returned SequenceFlowTargetNotFound and SequenceFlowSourceNotFound for
the adjacent flows. Reporting the missing element and ID at parse time would let the
designer point to the original activity. Preserve supported activities and
distinguish unsupported execution steps from optional diagram metadata.
