# Creating transports, contracts and Work Processes

All three are code. A transport and a contract are each a technology: a Rust
repository and module beneath its capability, implementing that
capability's trait. A Work Process is declared in a node's configuration
and designed in VS Code, and what is designed is compiled at design time
into a native Module the node loads (architecture decision record ADR-0066);
no repository is created for it. Declaring one is
[built, in the assembled service](../architecture/estate-map.md#process-declaration); compiling and
running one are [built, in the assembled service](../architecture/estate-map.md#process-execution).

A Work Process unit reaches a node as a library beside its configuration,
which the node opens as it starts; a transport or a contract does not:
`xmip-service` links every technology it runs, and adding one means
building it again with `Build-XmipService -Site <name>`
([built, in the assembled service](../architecture/estate-map.md#module-loading)).

Each guide lives with the subject it describes (ADR-0020 clause 3) and says
what to change:

| You want to add | Read |
| --- | --- |
| A transport (Kafka, MQTT, Amazon S3 ...) | `module/core/capability/transport/doc/adding-a-transport.md` |
| A contract (CSV, JSON, EDIFACT ...) | `module/core/capability/contract/doc/adding-a-contract.md` |
| A Work Process, from a Business Process Model and Notation (BPMN) 2.0 drawing to a node | `module/core/capability/process/doc/getting-started.md` |
| A Work Process's declaration and its keys | `module/platform/configure/doc/node-configuration.md` |
| A compiled unit in C#, a Promote unit today (ADR-0075) | `module/foundation/abi/doc/writing-a-module-in-dotnet.md` |

What every technology shares — how its repository is named, declared, created,
mounted and landed — is `doc/architecture/repository-model.md`, sections 2, 7,
8 and 10; the rules the tests enforce are `doc/governance/rust-style.md`; what
to build and in what order is `doc/planning/open-problems.md`; a transport or a
contract is proven in the System Tests (ADR-0028, `test/core/system-test/README.md`).
