# Xmip Storage on a database server

For the people who run a site's database servers. Xmip Storage is the nodes
of a cluster that declare the Storage role; those nodes, and only those,
connect to a database server (`doc/architecture/deployment-model.md`
section 7, option A). This page says what Xmip needs from a server and the
rules every server follows. What to install, set and run is each server's
guide:

- [PostgreSQL](postgresql/README.md)
- [SQL Server](mssql/README.md)
- [MariaDB](mariadb/README.md)

Each guide's scripts are generated from the one schema definition Xmip
Storage reads and writes by (`xmip-core-persist`, `storage::schema`); the
root's test `.src/test/database.rs` fails where a script differs from it.
Xmip Storage in front of a database server is
[decided, not built](../../doc/architecture/estate-map.md#database-server):
a node whose configuration names a server is refused as it starts. Until it
is built, a Storage node keeps its databases itself, embedded.

## The three databases

Xmip Storage keeps three databases, one to each data domain, always
separate. Each may be on a server of its own:

| Database | Holds | Written |
| --- | --- | --- |
| `xmip_runtime` | the Ledger: every Stream in chunks, every Message and Journey and the claims on them, what a paused Subscription holds, a Send Port's failed Messages, the Dead Message Queue, every Work Process Instance, and audit records as first written | constantly; read by key |
| `xmip_administration` | registration, Modules, deployment and operator state; each secret a Location names, sealed by Xmip; every operator's act; the cluster's membership | rarely; read over time |
| `xmip_audit` | audit records kept over time, each with its body and the bytes of every Stream it carries, moved there from `xmip_runtime` by the audit keeper | as the keeper moves them; read over time |

None holds a node's configuration: each node reads its own file as it
starts.

Xmip encrypts everything between a node and a Storage node. From the
Storage node on — its connection to your server and the data at rest there
— the decisions are yours (architecture decision record ADR-0063,
amendment 2026-10-01); Xmip still connects to your server over Transport
Layer Security (TLS) only, and refuses a server that does not offer it.

## What a Storage node is given

A Storage node in front of your server names it in its configuration file:
a table for each data domain your server holds, `[runtime]`,
`[administration]` or `[audit]`, with its `storage` and its `connection`,
and `[storage.database]` with two keys
(`module/platform/configure/doc/node-configuration.md`):

- **`password`**: the **name** of the secret the login's password is kept
  under on the Storage node, resolved through Xmip's key home (ADR-0063
  clause 4); the password itself is never in the file. How a password is
  placed in the key home under its name is not built yet.
- **`trust_anchor`**: the certificate of the authority that issued your
  server's, PEM, relative to the configuration file; without one, a
  Storage node checks the server against its operating system's trust
  store.

So the Xmip operators need from you: each database's host and port, the
login's password, handed over the way your site hands over secrets, and the
authority's certificate.

## Do not change the schemas

**You may not change the database schemas in any way**: no column, index,
table, constraint, trigger or view added, altered or dropped. A changed
schema breaks support from the Xmip Community.

A change is made through a pull request to Xmip, as a bug fix or a new
feature (`CONTRIBUTING.md`). Once it is merged, it reaches your servers in
the next release of these scripts.

## Every database records its schema version

Each database keeps the schema versions it has held in its table
`xmip.schema_version` — on MariaDB `schema_version` in the database — a
row for each, with when it was recorded: the version its
`03-<domain>-schema.sql` made it at, and each an upgrade reached. The
version it holds is the highest. A Storage node reads it as it starts and
refuses a database newer than its build, saying both versions; every
operator surface shows the version each database holds, at
`xmip:///<cluster>/node/<node>/storage/<domain>`.

## A new release

A new release's schema only adds to the one before: a table, a column, an
index. Nothing is dropped or renamed. Its upgrade scripts are generated as
the difference between the two releases, one to each database,
`04-<domain>-upgrade-<from>-<to>.sql`, and run as the schema scripts are,
by the operator who owns the schema, after the release's own: one for each
release in between, in order of their versions. Each records the version
it reached. A database made by a release's `03-<domain>-schema.sql` is at
that release already and runs none. Either of these writes the scripts
from the version the databases hold to the one installed, into a folder:

```powershell
xmip database postgresql --from <version> --out <folder>
Get-XmipDatabaseScript -Server postgresql -From <version> -Path <folder>
```

The server is `postgresql`, `mssql` or `mariadb`. Until the first release
the schema is version 1 and there is no upgrade.

## Read with SELECT, and nothing else

**You may run SELECT against Xmip's schema objects, and nothing else**: no
insert, update, delete or any other statement. The Xmip Community takes no
responsibility for performance if you do run SELECT against them.

## Testing against a server

The root's test `.src/test/database.rs` is given a server by
`XMIP_TEST_POSTGRESQL`, `XMIP_TEST_MSSQL` or `XMIP_TEST_MARIADB`, each the
server's connection string without its database. Where none is set it says
it was skipped; where one is, it fails, saying Xmip Storage has no backend
for that server built yet.
