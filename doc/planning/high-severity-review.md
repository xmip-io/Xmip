# High-severity review of 24 December 2026

The numbering follows the 53 high-severity rows of the estate review in source
order. Each section retains its original finding number and evidence code.
Addressed records a code correction. Prior records an earlier correction.
Guarded means Xmip refuses the unsafe operation while the corresponding
provider is missing. Scoped records a limit on the guarantee.

| No. | Review section | Disposition | Behavior and limits |
|---|---|---|---|
| 1 | Runtime, message path F1 C | Addressed | Stream readers retain opening, length and read failures so the receive path can retry. |
| 2 | Runtime, host F1 C | Scoped | Check the owner of the connected Windows pipe before sending Operations data. Trust the current account, LocalSystem or local Administrators. Other service identities require an explicit trust policy. |
| 3 | Persist F1 C | Addressed | Treat failed standby confirmation after durable commit as unconfirmed and halt the writer. |
| 4 | Foundation F1 C | Addressed | Keep each thread’s module error text alive through the caller’s read. |
| 5 | Configure F1 C | Addressed | Reject line breaks in signed metadata so they cannot move the signed boundary. |
| 6 | Data libraries F2 C | Guarded | Refuse PostgreSQL password login before connecting. Verified TLS remains to be implemented. |
| 7 | Operate F1 C | Prior | GatedOperator denies a missing caller in the published critical fixes. |
| 8 | GUI F1 C | Addressed | Authorize cluster Audit reads as the actual browser caller. |
| 9 | Operate F2 C | Addressed | Keep results from other nodes when one node fails. |
| 10 | Operate F3 C | Addressed | Size action replies by input and object count. Native calls report the required length even on success. A short buffer or truncation status produces an uncertain result without repeating the action. |
| 11 | CLI F1 C | Addressed | Include the action and safe target selectors in CLI audit records. |
| 12 | Archive F2 C | Addressed | Preserve quoted SQL archive fields across physical lines. |
| 13 | Report F2 C | Addressed | Check application port bindings and surface unbound locations. |
| 14 | Identity F1 C | Scoped | Require a fresh signed timestamp and spend each verified signature once per shared verifier. Independent processes still have independent caches. |
| 15 | Identity F2 C | Addressed | Require target, channel binding and message integrity. Keep one dated, single-use challenge per verifier. Use a separate verifier for each connection. |
| 16 | Crypto, net F1 C | Addressed | Bound possession handshake lifetime and concurrent admission. |
| 17 | Crypto, net F2 C | Addressed | Honor peer-initiated SSH rekeying with the original session identifier and host key. Exercise two consecutive exchanges on a live connection. |
| 18 | Capabilities F1 C | Addressed | Stop Avro validation when records consume no bytes. |
| 19 | Capabilities F2 C | Addressed | Avoid copying every ancestor path during recursive JSONPath traversal. |
| 20 | Capabilities F3 C | Addressed | Check compressed OpenPGP output against the configured ceiling and expansion ratio during decrypt and verify. |
| 21 | Capabilities F4 P | Addressed | Check XML depth before the recursive xrust parser. |
| 22 | Estate tooling F1 C | Addressed | Stop publishing when an unverifiable nested parent would otherwise be included. |
| 23 | System Test F1 C | Addressed | Use shared retention rules and restore every sweep through a reopened File archive. The test clock and its 90-day policy are fixtures. |
| 24 | System Test F2 C | Addressed | Clear stale cluster publications and fail the roll after process loss. |
| 25 | System Test F3 C | Addressed | Warn about stalled progress after the first round using a learned interval and an override. Heartbeat loss still determines restarts. |
| 26 | System Test F4 C | Addressed | Handle failure after the rounds as a failed run and retain evidence. |
| 27 | Transports A F3 C | Addressed | Skip non-text AMQP field values without losing subsequent headers. |
| 28 | Transports A F4 C | Addressed | Release refused SQS and Service Bus items for broker redelivery. |
| 29 | Transports A F5 C | Guarded | Refuse AS2 and AS4 listeners without verification. Production signature and encryption providers remain outstanding. |
| 30 | Transports A F6 C | Addressed | Commit the shard sequence with publication and restore it before asking for a new iterator. |
| 31 | Transports A F7 C | Addressed | Return a locked Service Bus delivery before another long poll. |
| 32 | Transports A F8 C | Addressed | Return AMQP and ActiveMQ deliveries promptly. |
| 33 | Transports B F2 C | Addressed | Reject FTP command control characters before writing. |
| 34 | Transports B F3 C | Addressed | Advertise IBM MQ capacity from frame space and classify an oversized response as retryable. |
| 35 | Transports B F4 C | Addressed | Filter by EtherType and Linux interface destination. Exclude locally originated frames on the physical link. |
| 36 | Transports B F5 C | Addressed | Check the DNS peer, request ID, response bit and opcode. Randomize UDP IDs. |
| 37 | Transports C F2 C | Addressed | Treat acknowledgements on a lost session as retryable. |
| 38 | Transports C F3 C | Addressed | Handle a partial trailing Kafka fetch batch independently of strict Produce decoding. |
| 39 | Transports C F4 C | Addressed | Persist the next Kafka offset with publication and restore it per topic and partition. Redpanda delegates to the same reader. |
| 40 | Transports C F5 C | Addressed | Resolve metadata for the selected partition. Drop failed sessions so a new attempt refreshes the leader. Avoid replaying an uncertain Produce. |
| 41 | Transports C F6 C | Addressed | Validate Modbus writes and echo address and value or quantity on acceptance. |
| 42 | Transports C F7 C | Guarded | Refuse SQL Server password login before connecting until verified TLS is implemented. |
| 43 | Transports C F8 C | Addressed | Check that a malformed mDNS datagram is refused and subsequent valid announcements arrive on the same socket. |
| 44 | Transports C F9 C | Addressed | Filter J1939 traffic addressed to other controllers. |
| 45 | Transports C F10 C | Addressed | Keep J1939 and ISO-TP alive through quiet waits and reject malformed arrivals separately. |
| 46 | Transports C F11 C | Addressed | Recover the LoRaWAN counter across a missed low-word wrap. |
| 47 | Transports C F12 C | Addressed | Reject replay and acknowledge confirmed duplicates without delivering them again. |
| 48 | Transports D F1 C | Addressed | Deny SMB write sharing and require the complete listed length before acceptance. |
| 49 | Transports D F2 C | Addressed | Discard incomplete Wireless M-Bus streams and reject mixed senders. |
| 50 | Transports D F3 C | Addressed | Persist and restore the Redis Stream entry ID per stream and field. |
| 51 | Transports D F4 C | Scoped | Suppress unchanged retained items while polling. Use Ledger receipts for retained SMB paths with their write stamp and length, and POP3 mailboxes with UIDL. A server without stable identity cannot guarantee restart deduplication. |
| 52 | Transports D F5 P | Addressed | Limit SMB reads and writes to negotiated and dialect ceilings. |
| 53 | Transports D F6 C | Guarded | Refuse PEPPOL reception through AS4 without a verifier. Production trust and TLS are still outstanding. |

## Verification boundaries

- Exercise the transport library tests and the five admission suites. Loopback
  peers cover protocol behavior. Production SQL password authentication and
  signed AS2, AS4 and PEPPOL interoperability still need independent providers.
- Run the runtime Ledger tests under `blackout::source`. The Storage check
  restores the Journey and checkpoint after both processes die. Adapter tests
  separately restore Kafka, Redis and Kinesis positions. A broker retention
  gap cannot be repaired by a checkpoint.
- Ordered readers admit one record at a time to prevent a later completion
  from skipping an earlier failure. A refusal advances only the live reader
  until another record is published. Measure throughput before increasing
  the number of records in flight.
- Run the module, Operations and GUI suites, and the landing and system-test
  PowerShell suites. An action whose complete outcome cannot be read requires
  reconciliation before retry.

## Operator errors for unresolved Messages

The runtime evaluates two independent cluster settings on health publication.
Both default to 15 minutes. Change either setting in the ordinary TOML design.

```toml
[tuning]
suspension_grace = "15m"
dmq_grace = "15m"
```

| Condition | Clock starts at | Operator response |
|---|---|---|
| Unmatched Message | Recorded DMQ receipt | Check Subscriptions before Replay |
| Failed delivery | Storage failure time | Verify the destination before Resume, especially for Delivery unconfirmed |
| Suspended Work Process | Failed queue entry or failed instance update | Inspect Instances and resolve the cause before Resume |

The first publication at or after the deadline reports an Operator fault.
Desktop and Web show it in the status bar for the selected cluster. The
health feed exposes the same evidence under the node's `OperatorFault`
scope. One alert per node and category avoids a flood during an outage.
It clears when a fresh publication no longer has an overdue item. Existing
Storage read and claim renewal faults still take effect immediately.

A normal wait for input or approval is outside this rule. Escalation leaves
the Ledger entry intact and never triggers automatic Replay, Resume or Dismiss.
No external notification address is assumed.
