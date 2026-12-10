# ADR-0078: From nothing to a Xmip cluster

- Status: Accepted
- Date: 2026-12-09
- Related: ADR-0015 (packaging; clauses 2 and 8, the MSI and MSIX;
  amendment 2026-12-09), ADR-0031 (signed slices; amendments 2026-10-03,
  2026-10-05, 2026-11-06, 2026-11-07, 2026-11-12, 2026-11-13, 2026-11-25
  and 2026-12-09), ADR-0077 (the Xmip domain; clause 9, the first grant),
  ADR-0034 (the cluster's authority), ADR-0064 (Forgiving Floating
  Predictive Design), ADR-0014 (the operator surfaces; the surface order),
  ADR-0067 (the operate listener), ADR-0009 (security roles), ADR-0040
  (archiving, never deleting), ADR-0056 (a Storage node's handover), open
  problems 22, 31, 42, 280, 326 and 444

## In brief

- Theme: Operating Xmip
- Subject: How a newcomer takes Xmip from nothing to a cluster
- Name: From nothing to a Xmip cluster
- Order: 25
- Concepts: first node, `xmip install`; xmip-core-install; adding a node, existing machine; removing a node; distribution, signed slice; rollback, last good slice; MSIX

**A newcomer takes Xmip from nothing to a cluster with one automated
install, and then VS Code. On the operator's or developer's own machine,
one package per system — MSIX through winget on Windows, deb and rpm
repositories on Linux, brew on macOS — runs `xmip install`, which creates
the cluster's authority in one place, the operator's account, makes the
installing account the first Administrator, writes a starter
`cluster.xmip`, signs the first node's slice, registers and starts the
service, and installs the VS Code extension where VS Code is present. Then
the extension takes over: it opens that `cluster.xmip`, Forgiving Floating
Predictive Design designs it, and a node is added by naming a machine that
exists or a hypervisor, which the deploy templates install Xmip on.
Slicing and signing happen only where the authority is held. A node is
sent its slice and the authority's certificate, never the cluster's file,
over its operate listener in mutual TLS from an operator certificate; it
checks the slice, restarts only what changed and answers, and keeps the
last good slice. Rollback is signing the older file again under a new
serial. One module, `xmip-core-install`, holds the install once behind the
C ABI, and the packages, the command line, PowerShell and the extension
call it.**

## Context

The owner, 2026-12-09: *Think on how a developer/operator would take on
this software. Installing the first on Operator/Developer node. Configure
the cluster, slicing, installing Xmip and distribute configuration within
the Xmip cluster*; *It should be automated, as installable as it can get.
Then VS Code and the Xmip Extensions takes over*; and *Maybe the installer
and VS Code extension can share modules, code*. Shown the proposal this
record holds, the same day: *I was just 20 years behind, thinking wizards
and different executables from different companies. My bad, you are on
top of it*. Naming it: *I like it, From nothing to a Xmip cluster*.

What the estate had that day, read before this was written:

- **One command lays a node out.** Every package runs `xmip-service
  --install` (`.src/service/install.rs`; ADR-0015, amendment 2026-10-13):
  it writes a starter `cluster.xmip` where there is none, slices the
  node's `node.xmip` from it and signs it with an authority it keeps beside
  the node's configuration (`signed::signed_beside`), lays out the folders,
  registers and starts the Xmip Service and writes the command line's
  `cli.toml`. The account that installs is the node's one operator
  (ADR-0009, amendment 2026-11-07).
- **The packages are written, and one is built.** The Windows Installer
  package (MSI) is written and not built: WiX Toolset 7 builds nothing
  until its Open Source Maintenance Fee terms are accepted, the owner's
  decision. The `.rpm` is built and installed by both environment
  templates; the `.deb` is installed nowhere; the macOS `.pkg` is written
  and not built; the portable archive is built on Windows
  (`deploy/package/README.md`; open problem 42). Nothing is signed (open
  problem 280). ADR-0015 clause 8 rejected MSIX: *Its sandbox conflicts
  with a service that loads native modules out of a directory*.
- **The cluster's authority is kept in three places.** Beside a one-node
  install's configuration (`signed::signed_beside`); in `authority/<cluster>`
  of the account's own Xmip folder, where the Operation Desktop's save and
  `xmip-service --slice` without `--authority` keep it
  (`signed::own_authority`; ADR-0031, the first amendment of 2026-11-25);
  and in an
  environment's private state, where `Deploy-XmipEnvironment` keeps it
  (`deploy/dsc/README.md`).
- **The first Administrator is decided and not built.** ADR-0077 clause 9:
  whoever creates the first node is the Xmip domain's first domain-wide
  Administrator and first change authority. Roles are a ladder until open
  problem 324 lands, and with no directory no TOML directory file signs
  the current user in (open problem 444).
- **The extension installs nothing.** It validates, draws and edits
  `cluster.xmip` through its Rust language server, `xmip-lsp`, which loads
  the runtime's library by its path (ADR-0014, amendment 2026-10-22;
  ADR-0064). Forgiving Floating Predictive Design, the canvas of the
  cluster's file on which a node is drawn before its machine exists, is
  decided and not built (ADR-0064, amendments 2026-12-04 to 2026-12-08).
- **A node is added only to a virtual machine a template makes.**
  `Deploy-XmipEnvironment` makes Hyper-V's or libvirt's machines from the
  cluster file's `[environment]` table and installs a node on each, in
  Microsoft DSC v3 or Ansible. No template reaches a machine that already
  exists, and none makes a VMware machine (open problem 326), though
  ADR-0015's amendment of 2026-12-05 calls *a Hyper-V or VMware machine or
  a physical one* all the same to Xmip.
- **No Xmip path delivers a slice to another node** (open problem 31). The
  operate listener takes no configuration (ADR-0067). ADR-0031's amendment
  of 2026-10-05 had the Xmip Service beside the editor relay each slice.
- **Removing a node removes its service and nothing else.**
  `xmip-service --uninstall` stops the service, waits for its drain and
  removes it, deleting nothing (ADR-0040). Nothing takes a node out of
  `cluster.xmip`, uninstalls its package or archives what it held.
- **The documents disagreed** on where slicing happens, what a node is
  sent, how a node is rolled back, whether the Desktop delivers and whether
  drift is seen: *What this settles*, below.

How others do it, that day: PowerShell 7.7 ships on Windows as MSIX alone,
its MSI retired from 7.7's first preview
([the PowerShell team, 2026-04-10](https://devblogs.microsoft.com/powershell/powershell-msi-deprecation/);
7.7 generally available 2026-11-10,
[the announcement](https://devblogs.microsoft.com/powershell/announcing-powershell-7-7/)).
A full trust MSIX package runs outside the app container, its files read
only, and a virtualized package's new files under `AppData` go to a
private place removed with it
([Microsoft Learn](https://learn.microsoft.com/windows/msix/desktop/desktop-to-uwp-behind-the-scenes)).
MSIX runs no code as it installs. A service it carries is named in its
manifest and runs as LocalSystem, LocalService or NetworkService
([`desktop6:Service`](https://learn.microsoft.com/uwp/schemas/appxpackage/uapmanifestschema/element-desktop6-service)),
and the PowerShell team says MSIX *doesn't support all use case scenarios
that MSI enabled, such as remoting and execution by system-level
services*.

## Decision

### 1. The first node: one automated install, nothing built

A newcomer installs Xmip on their own machine, the operator's or the
developer's, and that machine runs the cluster's first node. Nothing is
built from source. One package per system:

- **Windows: MSIX through winget**, the route PowerShell 7.7 took. The MSI
  waits on WiX 7's license and goes when the MSIX lands (ADR-0015,
  amendment 2026-12-09).
- **Linux: deb and rpm**, from Xmip's own signed apt and dnf repositories.
- **macOS: brew.**

The package runs **`xmip install`**, which:

1. **creates the cluster's authority in one place, the operator's
   account**: `authority/<cluster>` in the installing person's own Xmip
   folder (`signed::own_authority`), never beside a node's configuration
   and never in a place the package removes with itself;
2. **makes the installing account the first Administrator** of the Xmip
   domain and its first change authority (ADR-0077 clause 9), audited as
   such, and issues it an operator certificate from the authority;
3. **writes a starter `cluster.xmip`** — one node, every role, offline —
   in a folder of the person's own, `Xmip/<cluster>` in their home folder
   unless they name another, a design they may keep in a repository, never
   beside the authority (ADR-0031, amendment 2026-11-25, *an authority no
   folder is named for is kept in the account's own*);
4. **signs the slice**: slices the first node's `node.xmip` from that file,
   signs it with the authority and places it with the authority's
   certificate in the node's configuration folder (ADR-0015 clause 10);
5. **registers and starts the service**, as `xmip-service --install` does
   today, and writes the command line's `cli.toml`;
6. **installs the VS Code extension when VS Code is present**, from the
   package that carries it, set to the installed runtime library, and
   opens the starter in it (clause 2).

Each step is audited, refused in words where it cannot be taken, and
taken again changes nothing already there: a configuration found is the
operator's and is never written over, as today.

Where a package runs no code as it installs, as MSIX does not, the person
types `xmip install` once after it, the package having put `xmip` on
`PATH`. **Server Core and minimal Linux** install from the package or from
the portable archive with `xmip install` alone, the extension's step said
SKIPPED where no VS Code is present.

### 2. VS Code and the Xmip extension take over

The extension opens that `cluster.xmip`, and Forgiving Floating Predictive
Design designs it (ADR-0064, amendments 2026-12-04 to 2026-12-08): the
canvas of the cluster's file, a node drawn before its machine exists and
resolved when it is named (clause 3). Everything after the install is
done there, and every act the extension takes is also a command of the
command line and PowerShell (clause 7). There is no wizard and no second
program: the installer and the extension share one module.

### 3. Adding a node

In the extension, a node is resolved by naming where it runs:

- **a machine that exists** — a physical one, or a virtual machine any
  hypervisor made, VMware's among them — by its address and a login over
  the Secure Shell (SSH) or Windows Remote Management (WinRM), its secret
  asked for and never written in `cluster.xmip`; or
- **a hypervisor**, whose machine the templates make, as
  `Deploy-XmipEnvironment` makes Hyper-V's and libvirt's today.

The deploy templates, Microsoft DSC v3 or Ansible and never a mix
(ADR-0015, amendment 2026-10-21), install Xmip's package on it, give it
its slice, the authority's certificate and its node certificate from the
authority, and start it. Existing machines are the first kind of target,
beside the virtual machines the templates make today. A machine's address
and login are kept with the authority in the operator's account, never in
`cluster.xmip`, whose `[environment]` names no machine's address (ADR-0031,
amendment 2026-11-25, *slicing never gives a node `[environment]`*).

### 4. Slicing and signing happen only where the authority is held

`cluster.xmip` is sliced, and each slice signed, only where the cluster's
authority is held, the operator's account of clause 1: whichever surface
or template does it runs there. **A node never slices.** A node is sent
its slice and the authority's certificate, **never `cluster.xmip`**. A
node's certificate is issued there too. ADR-0031's amendment of 2026-11-06
already had desired state slice on the machine an environment is deployed
from; this clause makes it every writer's rule, and the authority's three
places one.

### 5. Distribution

- **The operate surface accepts a signed slice** at a node's operate
  listener (ADR-0067), over mutual TLS from a person's operator
  certificate, as an act of a role that may make the change (ADR-0077
  clause 8; ADR-0009), audited.
- **The node checks it, restarts only what changed and answers**: the
  signature against its pinned authority, its own name and a serial above
  its pin (ADR-0031, amendments 2026-11-07 and 2026-11-12); then only the
  threads and Host Services whose configuration changed start again
  (ADR-0031, amendment 2026-10-05, *a save is previewed, versioned,
  confirmed, watched and restarts only what changed*, point 5); and it
  answers
  accepted or refused, with the reason, which the sender shows per node.
- **The last good slice is kept**: the node's active configuration, which
  it runs where a slice is refused (ADR-0031, amendment 2026-11-12).
- **Rollback means signing the older file again under a new serial** and
  distributing it. An older slice sent again is refused as replayed
  (ADR-0031, amendment 2026-11-12, point 5).

The surface where the authority is held sends to each node's operate
listener itself, as every surface reaches a node (ADR-0014, amendment
2026-10-13), in place of the Xmip Service beside the editor relaying
(ADR-0031, amendment 2026-10-05, *the Xmip Service beside the editor ships
the slices*). It learns a member's
address from the cluster's membership, and a node not yet a member's from
where it was added (clause 3). This is how open problem 31 is built.

### 6. Removing a node

The extension takes the node out of `cluster.xmip` and distributes the
new slices to the rest; a Storage node hands over first, as one stopped in
order does (ADR-0056, amendment 2026-11-23). It then uninstalls Xmip from
the node's machine through the same templates — the service stopped, its
drain waited for, the package removed — revokes the node's certificate at
the authority, and archives what the node held, its configuration, data
and audit, deleting nothing (ADR-0040).

### 7. One module, `xmip-core-install`, and its thin callers

A new module, **`xmip-core-install`**, holds the install logic once,
behind the C ABI: the layout, the authority, the first Administrator, the
starter, a node's slice signed and placed, the service's registration,
the extension's install, and adding and removing a node through the
templates. It takes over what `xmip-service --install` and `--uninstall`
do (`.src/service/install.rs`), and those go when it lands. Its callers
are thin:

- **the packages**, each running `xmip install`;
- **`xmip install`**, the command line, Rust to Rust through traits;
- **`Install-Xmip`**, the PowerShell module, through the C ABI;
- **the extension's Rust server**, `xmip-lsp`.

Each reaches it in the surface order: the ABI, the command line,
PowerShell, then the GUI, the extension and the Desktop. It is declared
in `architecture.toml` and mounted at `module/core/operation/install` as
its first code lands.

### 8. The order of building

1. **The install module and the packages**: `xmip-core-install`,
   `xmip install`, the authority in one place and the four packages (open
   problems 454, 455 and 42).
2. **Distribution** (open problem 31).
3. **Adding and removing nodes** (open problems 456 and 457).

## What this settles

Six places in the estate disagreed. Each is settled here, and the others
are amended to match the same day (ADR-0031 and ADR-0015, amendments
2026-12-09).

1. **Where slicing happens.** ADR-0031's amendment of 2026-11-06: desired
   state slices and signs on the machine the environment is deployed from,
   never on a node, as both templates do (`machine.dsc.yaml`; the role
   `xmip_node`'s `tasks/slice.yml`, delegated to the controller). Open
   problem 31, `cluster-configuration.md` (*Who slices* and *Saving is not
   delivering*) and the GUI's README said desired state slices on the
   node. ADR-0031 holds, by clause 4; the three are corrected.
2. **What a node is sent.** ADR-0031's amendments of 2026-11-06 and
   2026-11-07: its slice and the authority's certificate alone. `README.md`
   listed `cluster.xmip` among what each node's machine is given. ADR-0031
   holds, by clause 4; `README.md` is corrected.
3. **Rollback.** ADR-0031's amendment of 2026-10-05, *a save is previewed,
   versioned, confirmed, watched and restarts only what changed*, point 2:
   *each node keeps its previous slice, and a node can be rolled back to
   it*.
   Its amendment of 2026-11-12, point 5: rolling back is signing the
   earlier file again under a fresh serial, and an older slice placed back
   is refused as replayed. The later holds, by clause 5: the last good
   slice is kept as the node's recovery, never placed back.
4. **The Desktop's export.** ADR-0031's amendment of 2026-11-06 has the
   Operation Desktop's save write the authority's certificate beside each
   slice it *delivers*; the GUI's README calls writing the slices into its
   folder *the delivery of every node's slice*, and the VS Code README says
   the Desktop *slices and ships it on save*. Writing each node's signed
   slice with the certificate into a folder is an **export**, never
   delivery: a person or a template carries the folder, across an air gap
   among others. Delivery is clause 5's alone, to the Desktop's own node
   too, which reads its slice from the folder when it starts again. The
   two READMEs and the terminology are corrected.
5. **Drift.** The estate map said a save is not *watched for drift*.
   ADR-0031's amendment of 2026-11-13 built it: every node says which save
   it runs and is Stressed where its peers run another. The amendment
   holds; `architecture.toml`'s entry, from which the map is generated, is
   corrected.
6. **Physical machines and VMware.** ADR-0015's amendment of 2026-12-05
   calls *a Hyper-V or VMware machine or a physical one* all the same to
   Xmip, and no template makes a VMware machine or reaches a physical one.
   Clause 3 makes a machine that exists, physical or made by any
   hypervisor, the first kind of target, reached by its address and a
   login; a template that makes VMware's machines stays open problem 326.

## Consequences

- **ADR-0015** is amended: MSIX through winget on Windows in place of the
  MSI, and existing machines a target (amendment 2026-12-09).
- **ADR-0031** is amended with the settlements above (amendment
  2026-12-09).
- **`xmip-service --install` and `--uninstall` go** when
  `xmip-core-install` lands, and the packages' scripts run `xmip install`.
- **`Deploy-XmipEnvironment` keeps no authority of its own**: it signs and
  issues from the operator's account, as every other writer does.
- **The Desktop's save is an export**; its outcome words, *shipped* and
  *sliced, not shipped*, change when clause 5 is built.
- **The first Administrator** waits on ADR-0077's roles (open problem
  324), and where no directory is present on the TOML directory file (open
  problem 444).
- **Every act this record names reaches every surface**: install, add,
  remove and distribute, through the ABI, the command line, PowerShell and
  the GUI.
- **Corrected the same day**: `README.md`, `doc/terminology.md`,
  `doc/architecture/deployment-model.md`, `deploy/package/README.md`,
  `deploy/dsc/README.md`, open problems 31 and 42, `cluster-configuration.md`,
  the GUI's and the VS Code extension's READMEs, and `architecture.toml`,
  from which the estate map is generated.

## Not decided

- **Whether MSIX carries the Xmip Service.** A packaged service is named
  in the package's manifest and runs as LocalSystem, LocalService or
  NetworkService, where Xmip registers `xmip-<node>` and may run it as its
  own virtual account; the PowerShell team says MSIX does not support
  execution by system-level services; and whether MSIX installs on Server
  Core is unconfirmed. Open problem 42 proves both first. Where MSIX
  cannot, the choice is the owner's: the MSI under WiX's fee, or the
  portable archive with `xmip install`.
- **Whether a package's own service runs `xmip install`** at its first
  start, where the package runs no code as it installs.
- **Where the authority's key is for a node that serves it over ACME**
  (ADR-0034, amendment 2026-10-22), which reads it beside its
  configuration, now that the authority is held in the operator's account
  alone: a copy, an authority issued under it, or the serving moved to the
  operator's machine.
- **How a login's secret for an existing machine is held** between runs:
  asked each time, or kept in the platform's key store (ADR-0063).

## Built

Nothing yet. Open problems 454 to 457, with 31 and 42, hold the work, in
clause 8's order.

## Provenance

The requirement is the owner's, 2026-12-09, quoted in Context: the first
node on the operator's or developer's machine, the cluster configured,
sliced, installed and distributed within it, automated and as installable
as it can get, then VS Code and the extension, and the installer and the
extension sharing code. The eight points of the Decision are the
assistant's proposal of the same day, which the owner took: *I was just 20
years behind, thinking wizards and different executables from different
companies. My bad, you are on top of it*. The title is his: *I like it,
From nothing to a Xmip cluster*.

The worker drafting this record settled, for the owner to strike: where
the starter `cluster.xmip` is written (clause 1, point 3); that the
operator certificate is issued at install (clause 1, point 2); that the
person types `xmip install` where a package runs no code (clause 1); that a
machine's address and login are kept with the authority (clause 3); that
the surface sends to each node itself, in place of the relaying Xmip
Service (clause 5); that a removed node's certificate is revoked and a
Storage node hands over first (clause 6); the module's mount (clause 7);
the problems' numbers; and the four points not decided, each found
checking the proposal against Microsoft's documentation and the estate's
code that day.
