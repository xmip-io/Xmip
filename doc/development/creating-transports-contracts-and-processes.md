# Creating transports, contracts and Work Processes

All three are code. A transport and a contract are each a technology: a Rust
repository and module beneath its capability, implementing that
capability's trait. A Work Process is declared in a node's configuration
and designed in VS Code, and what is designed is compiled at design time
into a native Module the node loads (architecture decision record ADR-0066);
no repository is created for it. Declaring one is
[built, in the assembled service](../architecture/estate-map.md#process-declaration); compiling and
running one are [built, in the assembled service](../architecture/estate-map.md#process-execution).

## Where dependency injection helps

A Rust trait plays the role of an interface. The program starting a node
selects implementations and hands them to the runtime through `Linked`.
For example, a Location gets a transport and a program can give
`ProgramAudit` an `AuditSink`. A test can supply a failing sink to exercise
recovery. Select providers when the node starts and keep provider discovery
out of each read and write.
See [ADR-0068](../decision/ADR-0068-every-dependency-is-a-trait-handed-in.md).

A provider can also arrive as a separate library. The application binary
interface (ABI) defines how the host calls it across languages. For example,
the Rust loader opens a C library, calls `xmip_create_module_v1`, checks its
capability and version, and receives a table of functions. The module owns
its state. During validation it calls the reader supplied by Rust for each
chunk. The reader is valid only for that call. Only load trusted native code.
A library runs with the host's permissions and a fault can stop the node.

| Provider | What the node can use today |
| --- | --- |
| Work Process unit | The node opens its library and runs the configured flow. |
| External Contract | The loader can start it. The demo calls it directly. |
| Location Contract or Transport | The live path uses a linked technology. |

Changing the configured choice among available providers needs no new build.
Adding a linked technology requires `Build-XmipService -Site <name>`.
A separate native library must match the host OS, architecture and ABI.
The remote endpoint's OS does not select the module.

Module loading is
[built, in the assembled service](../architecture/estate-map.md#module-loading).
See also
[run the Rust host with a C Contract](../../example/contract-c_cpp/README.md#run-the-c-demo).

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
