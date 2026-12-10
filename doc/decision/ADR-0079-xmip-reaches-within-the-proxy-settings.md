# ADR-0079: Xmip reaches within the proxy settings, and accepts through the proxies it trusts

- Status: Proposed
- Date: 2026-12-09
- Related: ADR-0019 (identity, Parties and the two directions; a secret
  read as a Location connects), ADR-0028 (the Reference Environment and its
  firewall, amendment 2026-12-08), ADR-0044 (the one TCP connect, amendment
  2026-11-14), ADR-0050 (unsafe code in one named file), ADR-0051 (a
  technology brings its own far end), ADR-0063 (Xmip's own TLS), ADR-0067
  (a node has one address), ADR-0068 (every dependency a trait, handed
  in), ADR-0072 (a Quest probes; the Firewall & Proxy Report, amendments
  2026-12-08, 2026-12-09 and 2026-12-10), open problems 381 (a secret never in an error), 470 to
  477 (this record's, numbered provisionally)

## In brief

- Theme: What Xmip is at runtime
- Subject: Which proxy a node reaches through, whom it accepts through, and the Report that says so for every crossing
- Name: Xmip reaches within the proxy settings, and accepts through the proxies it trusts
- Order: 19
- Concepts: proxy settings; reach or accept; tunnel; bypass; trusted proxy; PROXY protocol; inspecting proxy; the Firewall & Proxy Report; stand-in

**The infrastructure's proxy settings make the rules for Xmip's reach: the
node's `[proxy]` where IT names a proxy there, else the environment's
`HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY` and `NO_PROXY`, else the
platform's own setting, the first naming a proxy deciding. Every crossing a
node's transports dial goes through `net::reach`, which tunnels through
that proxy by HTTP CONNECT or SOCKS5 or lets a bypassed far end past it,
and never around it; TLS to the far end stays Xmip's own, end to end. A
proxy's login is a secret Xmip holds. The reverse proxies and load
balancers trusted in front of a node's Receive Locations are declared
once, each with how it tells whom a connection is for — the PROXY protocol
v2, `Forwarded` or `X-Forwarded-For` — and where TLS ends. The Firewall &
Proxy Report sets the settings beside every crossing, reach or accept, with
the firewall's: each outbound crossing reached through a proxy, blocked,
bypassing it or reached directly, each inbound one accepted through a
trusted proxy or not; and, for a crossing opened in full, probes the proxy,
the tunnel and the certificate the far end shows through it.**

## Context

The owner, 2026-12-09: *Firewall reporting is crucial. Another report
adjacent to firewall is Proxy.* And, the same day, of whose rules they are:
*Xmip may reach, but firewall and proxy settings make the rules for reach
of Xmip.* And of the words the Report and its records use: *Reach or
accept.*

Of where the work is placed: *Prefer repos, modules instead of baking
things into an existing module or repo where functionality, enums or
objects does not belong.*

Until this record a node dialed every far end directly: `net::connect`
was the one TCP connect, and nothing in the estate read a proxy setting. In
front of a node, `xmip-core-identify-ip` read `Forwarded` and
`X-Forwarded-For` from a list of trusted proxies nobody configured, and
nothing read the PROXY protocol. BizTalk Server's adapters take a proxy per
send handler and port, the .NET default or WinHTTP's; MuleSoft's
connectors take one per connector configuration. Both let an integration
developer set a proxy in the application; here the infrastructure's
settings decide, as the owner's rule says, and a developer sets none.

## Decision

### 1. The infrastructure's proxy settings make the rules for reach

A node's proxy settings are read, as it starts, from whoever says them, the
first naming a proxy deciding (`proxy::settings::first`):

1. the node's `[proxy] reach`, where IT names the node's proxy in Xmip's
   own configuration (`module/platform/configure/doc/node-configuration.md`);
2. the environment: `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY` and
   `NO_PROXY`, the lower-case name read first, as curl reads them;
3. the platform's own setting: WinHTTP's machine-wide setting on Windows,
   the one a Windows service reaches by (`netsh winhttp set proxy`, Group
   Policy); `scutil --proxy` on macOS; Linux has none beyond the
   environment.

Every crossing is a tunnel: the proxy a far end reaches through is
`ALL_PROXY`'s, else `HTTPS_PROXY`'s, else `HTTP_PROXY`'s, whatever the
protocol inside, since a node carries bytes and never asks a proxy to
fetch a URL. `NO_PROXY` and `[proxy] bypass` name the far ends let past it:
a name and every name under it, `.name` for those under it alone, a
pattern, an address, a network, a port, and `*` for every far end. A
setting that names a proxy Xmip cannot reach through refuses the node's
start in words naming the variable or the key, never its value.

Xmip Storage, the operate plane and the cluster's other planes are inside
the cluster, and reached directly: a proxy stands between the cluster and
its far ends, as the firewall does (ADR-0028).

### 2. One reach, at the lowest layer

`net::reach` is the one way a crossing is dialed: it asks the `net::Reach`
the node lends its process as it starts (`net::reach_by`), and connects
directly where none is lent or the far end is bypassed. Every TCP transport
takes it through its capability (`transport::socket::connect_tcp`), and the
MariaDB and PostgreSQL clients through their libraries. The proxy library,
`xmip-core-library-proxy`, implements it: HTTP CONNECT (RFC 9110 section
9.3.6) with a Basic login and SOCKS5 (RFC 1928) with a user and password
(RFC 1929), every byte a proxy sends read as hostile and bounded, never a
panic. The connection handed back carries the far end's bytes alone, so TLS
to the far end is Xmip's own, end to end, through the proxy (ADR-0063). A
proxy that refuses the tunnel is `ConnectionRefused`, as the far end's own
refusal would be.

### 3. A proxy's login is a secret Xmip holds

`[proxy] user` names who the proxy is logged in to as and `[proxy] secret`
the secret holding the password, read from Xmip Storage as each tunnel
opens, so a secret set anew is the next tunnel's (ADR-0019). A login in a
proxy's URL is refused in `[proxy] reach`; one in the environment's URL is
the infrastructure's, and used. A password is never in an error, a record
or a `Debug` form (open problem 381).

### 4. The proxies trusted in front of a node, declared once

`[[proxy.trusted]]` names each reverse proxy or load balancer trusted in
front of the node's Receive Locations: its addresses (names resolved as the
node starts), how it tells whom a connection is for (`tells`:
`proxy-protocol`, `forwarded` or `x-forwarded-for`) and where TLS from the
far end ends (`tls`: `xmip` or `proxy`). The node lends them to its process
as a `net::Front` (`net::front_by`). The transport reads the PROXY protocol
v2 header off a connection from a proxy trusted to write it before
anything else, and a connection from it without one is refused, never
taken as the proxy's own; the ip identifier reads the one header a trusted
proxy writes and no other (`net::tells`). A proxy writing a header can do
so only where TLS ends at it, `tls = "proxy"`; where TLS ends at Xmip the
proxy tells by the PROXY protocol, the one word it can write before
Xmip's handshake.

### 5. Reach or accept, in the Firewall & Proxy Report

The Firewall & Proxy Report (ADR-0072, amendment 2026-12-10) sets the
infrastructure's proxy settings beside every crossing the cluster's nodes
make or accept (`xfirewall::crossings`), reach or accept, in the one row
that also says what the firewall declares, so a reader learns what blocks a
crossing, the firewall, the proxy or both, and why:

- **Reach**, each outbound crossing: *reached through* a proxy, *blocked*
  by it, *bypassing* it (the entry that lets it past, named), or *reached
  directly* where no setting names a proxy; and *not through its proxy*,
  where the node's `[proxy]` lets past a crossing the infrastructure's
  settings put through one.
- **Accept**, each inbound crossing: *accepted through* a trusted proxy,
  *accepted from an untrusted proxy* where one stands in front of the
  node that `[[proxy.trusted]]` does not name, so the far end is not known,
  or *accepted directly*. A trusted proxy no Receive Location is accepted
  through is a row of its own, *trusted, unused*.
- **Probed**, for the one crossing opened in full, where the proxy answers
  the Quest's composer: the proxy
  reachable, the tunnel opened, and the certificate the far end shows
  through it — the Party's own, or another, which an inspecting proxy that
  opens TLS shows and the Report flags.

On machines the settings are the platform's and the environment's. In the
Reference Environment a TOML file stands in for them, as the firewall's
does: the cluster's file names it in `[environment] proxy`, which no node
is given, and its proxies run as processes the System Tests start, so the
Report's rows and probes are real (`xmip-core-proxy`). Every surface shows
the Report from the one catalog (`xmip_operate.h` section 25).

### 6. Two modules of their own

By the owner's rule quoted in Context, proxies are not baked into an
existing module: `xmip-core-library-proxy` at `module/core/library/proxy`
holds the settings, the tunnels, the trusted proxies and the far ends; and
`xmip-core-proxy` at `module/core/operation/proxy` the stand-in the
Reference Environment declares and each crossing's verdict, as
`xmip-core-firewall` holds the firewall's. `net` keeps the seams alone
(`Reach`, `Front`, `Tells`), so a transport depends on no proxy.

### 7. Proven at two levels

In processes, on every computer: the proxy library brings its own far ends
(ADR-0051) behind its `far-end` feature — an HTTP CONNECT proxy, a SOCKS5
proxy, a proxy that inspects TLS and presents its own certificate, and a
reverse proxy writing the PROXY protocol v2, each able to refuse — and the
System Tests run them as the Reference Environment's proxies. In an Xmip
environment the environment templates make (`deploy/dsc`): Squid as the
HTTP proxy, a SOCKS5 proxy and HAProxy writing the PROXY protocol v2, far
ends in the cluster file's `[environment]`, deployed by
`Deploy-XmipEnvironment`.

## Consequences

- A node behind a proxy needs no Xmip setting where IT has set the
  machine's: it reaches as every other service on the machine does.
- A Receive Location behind a load balancer sees the far end's address,
  not the balancer's, wherever the balancer is trusted, and refuses a
  connection from it that says nothing.
- The Firewall & Proxy Report shows a security review board, in one row a
  crossing, where Xmip's traffic goes through a proxy and where it does
  not, and what blocks it.

## Not decided

- TLS to the proxy itself, `https://` proxies (open problem 470).
- Proxy auto-configuration: PAC files and WPAD (open problem 471).
- A proxy login by Negotiate or NTLM (open problem 472).
- SOCKS5's UDP ASSOCIATE for the datagram transports (open problem 473).
- A node probing and publishing its own reach as it runs, beside the
  Quest's probe from outside (open problem 474).
- Reading macOS's setting through SystemConfiguration rather than
  `scutil` (open problem 475).
- The PROXY protocol v1, the text form (open problem 476).
- The reaches outside the transports — the LDAP directory, OAuth2
  introspection, OPA, ACME — still dial directly (open problem 477).
- The Quest's probe opens its tunnel at the port a crossing names or its
  protocol's own; a crossing does not yet carry its far end's port (open
  problem 478).

## Built

2026-12-09: clauses 1 to 4 and 6, and clause 7's first level, in
`xmip-core-library-proxy`, `net` (`reach`, `front`), the transport
capability's socket, the MariaDB and PostgreSQL clients, configure's
`[proxy]`, the runtime's `proxied`, and the ip identifier. Clause 5 is
built as `xmip-core-proxy` and, since 2026-12-10, the Firewall & Proxy
Report (ADR-0072, amendment 2026-12-10), on every surface from the one
catalog. The Reference Environment's file puts the Send Ports of its
nodes through `PRX1`, an HTTP CONNECT proxy, and `PRX2`, a SOCKS5 proxy,
and accepts `RX1`'s Receive Location through `RPX1`, a reverse proxy
writing the PROXY protocol v2. The System Tests start `PRX1` and `PRX2`
as processes and record the first round's probes through them; `RPX1`
runs in an Xmip environment. Where a trusted proxy's name does not
resolve, the node trusts no address in its stead, and the Receive
Location accepts its far ends directly, as it does in a run on one
computer.

## Provenance

The infrastructure's settings as the rules for reach, the words *reach or
accept*, and modules of their own are the owner's, 2026-12-09, quoted in
Context and relayed by the coordinator; one Report, Firewall & Proxy,
saying what is blocked and why, is the owner's, 2026-12-10 (ADR-0072,
amendment 2026-12-10). The sources and their order, every crossing a
tunnel, the login as a secret, the trusted proxies' keys, the verdicts'
words, the stand-in file's form and the two modules' names are the
assistant's drafting, open to the owner's striking. The number of this record and of
its open problems are provisional until it lands.
