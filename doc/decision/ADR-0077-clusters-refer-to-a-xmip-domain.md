# ADR-0077: Clusters refer to a Xmip domain

- Status: Accepted
- Date: 2026-12-05
- Related: ADR-0007 (the Communication Domain), ADR-0008 (a cluster is an
  Actor inside a larger domain), ADR-0009 (security roles; amendment
  2026-12-05, the roles are independent), ADR-0027 (the operator boundary;
  clause 3, scope is the Xmip URI; clause 4, the scope tree), ADR-0031
  (configuration is TOML; signed slices), ADR-0034 (certificate
  provisioning), ADR-0035 (an overloaded word stays qualified), ADR-0052
  (the operator surfaces; another cluster), ADR-0056 (a node declares what
  it can do), ADR-0072 (a Quest probes), open problems 249 (two clusters
  rolled at once), 324 (a security role includes every role before it) and
  325 (nothing stands above a cluster)

## In brief

- Theme: Identity and security
- Subject: The Xmip domain outside the clusters, and who may do what through it
- Name: Clusters refer to a Xmip domain
- Order: 16
- Concepts: Xmip domain; Xmip subdomain; Administrator; grant; shared resource; change authority

**A Xmip domain stands outside the clusters, and many clusters refer to
it; a cluster refers to one. It is incorporated by the organization's
directory service, such as Active Directory or eDirectory, and in it one
declares which persons hold which role, and that carries to the clusters,
their nodes and services. A person holds Observer, Operator and Developer
independently, each declared domain-wide or for a Xmip subdomain: a
cluster marked HR is HR's work, and a role within HR touches nothing else.
An Administrator can do everything from where it is granted down. Nothing
stands above a Xmip domain, which is named by a DNS name its organization
holds and written in a Xmip URI's host. Grants go to directory groups
first and only add. A shared resource has one owning Xmip domain; others
are granted its use. A change is an ITIL change: a Developer proposes it, a
change authority other than its proposer authorizes it, the deploy makes it
and Quests verify it.**

## Context

The owner, 2026-12-05, while the graphical cluster designer was written
into the roadmap: *A person might have the developer role, another the
Monitoring role. A person might have both roles*; on making the roles
independent: *Yes so it shall be, Observer, Operator & Developer. An
Observer can only observe, an operator can interact with Xmip, a Developer
can change Xmip's behaviour. Then we can talk about these roles' rights
within Xmip or cast those questions to other Xmip clusters*; *I think the
way to do it is to incorporate the word domain*; weighing the domain as the
cluster: *The BizTalk way is messy. So if we go this route we need a word
above cluster, it could be domain*; *So then all has to be realigned,
domain first, then clusters, nodes and what not. It affects everything. I
like it but it has to be thought out*; *The different Xmip domains have to
share resources*; *And then the roles matrix expands. Xmip Observer,
Operator, Developer, cut into each domain and cluster*; asked which way:
*So a combination it is with links to the source in the md-files*; and
shown the way this record holds: *Yes do it*.

Shown a drawing in which the clusters sat inside the Xmip domain and its
file was cut into theirs, the owner, the same day: *That did not make any
sense. Here is what I see for Xmip Domain. It is outside the cluster. Many
clusters may refer, use it. A person might have a role that will carry
through the clusters*; and *A role has its rights by the domain through the
clusters, plural*.

What the estate had that day, read before this was drafted:

- **A domain above the cluster, said and never built.** ADR-0007's
  Communication Domain is recursive: *a Domain is an Actor that contains
  other Actors*, a parent informs, delegates and commands its children,
  peers communicate when authorized, and external communication is policy
  controlled. ADR-0008: *A Cluster is an Actor inside a larger Xmip or
  organizational domain.* Nothing in the code holds one.
- **The cluster is the top everywhere else.** About 1,150 tracked files
  name the cluster. The scope root is `xmip:///<cluster>`, read by
  position (`node::scope`); an omitted host means estate-wide (ADR-0027
  clause 3) and the scope tree is *installation → cluster → node*
  (clause 4), though the code calls one cluster an installation
  (`cluster::Member`). Each cluster has its own authority, with no parent
  (`provision::authority`). The three Storage databases are a cluster's.
  One cluster file is the one TOML for both test levels (ADR-0028), and
  nothing stands above it. ADR-0052 lets an operator navigate to another
  cluster *when allowed to*, never built; deployment-model.md section 1
  joins clusters *as Parties to each other*.
- **Roles were a ladder** until the morning of 2026-12-05 (ADR-0009,
  amendment 2026-12-05; open problem 324), and no grant has a scope.
- **"Domain" is taken many times over**: Storage's data domains, a
  directory's domain (`DOMAIN\user`), the environment's DNS domain, the
  estate map's domains. ADR-0035 has an overloaded word qualified in every
  use.

How others govern the same, compared that day (ADR-0009, amendment
2026-12-05, links there): MuleSoft's organization, business groups and
environments, a group's roles staying within it; Azure's management groups,
subscriptions and resource groups, a grant flowing down unblocked; AWS
Organizations, whose service control policies cap what any grant in an
account gives, and whose Resource Access Manager shares one account's
resources with others; Rancher's global, cluster and project roles, a
narrower grant never overriding a broader one; BizTalk's group-wide Windows
groups; OpenFGA's relationships.

## Decision

### 1. Three levels, each with one job

| Level | Its job | Holds |
| --- | --- | --- |
| **Xmip domain** | stands outside the clusters and sets each role's rights through them | each role's rights, who holds each role and for which Xmip subdomain, its change authority, the resources it owns and shares |
| **Cluster** | runs, referring to one Xmip domain | its nodes, Xmip Storage's three databases, membership, failover, its Xmip Applications |
| **Node** | a machine's process | its slice, its roles and Node capabilities |

The word is always **Xmip domain**, never *domain* alone (ADR-0035): not
Storage's data domains, a directory's domain or the network's DNS domain.
Nothing stands above a Xmip domain: domain-wide is the widest any role
reaches. The top of ADR-0027's scope tree, the *installation*, becomes the
Xmip domain; where the code calls one cluster *one Xmip installation*
(`cluster::Member`), it means a cluster and says so as it is built.

### 2. A Xmip domain stands outside the clusters

A Xmip domain is not a cluster and holds none: it runs nothing and has no
node of its own. Many clusters refer to it and use it; a cluster refers to
one Xmip domain. The smallest Xmip, one node, is one cluster referring to
one Xmip domain and never says either. ADR-0007's Communication Domain
contains its Actors and ADR-0008 places a cluster inside a larger domain;
a Xmip domain contains nothing, so both are amended as this is accepted.

### 3. Named by a DNS name, written in the URI's host

A Xmip domain is named by a DNS name its organization holds,
`finance.example.com`, so two organizations' domains never collide without
a registry of Xmip's own. It is written in a Xmip URI's host, where
[RFC 3986, section 3.2.2](https://www.rfc-editor.org/rfc/rfc3986#section-3.2.2)
puts a registered name: `xmip://finance.example.com/CRE/node/RX1`. The path
is read by position as it is today, so no reading of `xmip:///<cluster>`
changes; an omitted host means the caller's own Xmip domain, where
ADR-0027 clause 3 has it mean estate-wide (amended as this is accepted),
and every address written before stays valid as its own domain's.

### 4. A role has its rights by the Xmip domain, through the clusters

Four roles. Three are ADR-0009's, independent since its amendment of
2026-12-05. An Observer only observes. An Operator can act on what an
Observer sees. A Developer sees what an Operator sees and can change
configuration and binaries (ADR-0009, amendment 2026-12-24).
The fourth is the **Administrator**,
belonging to the group Administrators, who can do everything from where
it is granted down: a domain-wide Administrator everything in the Xmip
domain, its subdomains, clusters, nodes and services; an HR Administrator
everything within HR. The Xmip domain sets each role's
rights, and in the Xmip domain one declares which persons hold which role.
That carries to the clusters that refer to it, the clusters plural, and to
their nodes and services: nobody is granted again cluster by cluster, and
a cluster added later is covered as it refers to the Xmip domain.

### 5. A role domain-wide or for a Xmip subdomain

A role is declared domain-wide or for a **Xmip subdomain**. A cluster is
marked with its subdomain, HR, and the work done on its nodes is HR's. A
role declared domain-wide reaches every cluster that refers to the Xmip
domain; a role declared for HR reaches every cluster marked HR, their nodes
and services, and nothing else: an HR person may not touch Ordering, Store
or Web Store. One person may be a domain-wide Administrator, Developer, Operator or
Observer; another may have only operating rights for the subdomain HR. A
subdomain is declared, never read from a cluster's name, and is not a DNS
subdomain.

### 6. Grants go to groups first, and only add

A grant names a role, who holds it and its reach: domain-wide or a
Xmip subdomain. Grants only add: nothing takes away what
another grant gives, as in
[Rancher](https://documentation.suse.com/cloudnative/rancher-manager/latest/en/rancher-admin/users/authn-and-authz/manage-role-based-access-control-rbac/cluster-and-project-roles.html)
and [Azure](https://learn.microsoft.com/azure/role-based-access-control/scope-overview),
and Xmip has no deny rule. Nothing narrows a role either: no cluster caps
what the Xmip domain gives, as
[AWS's service control policies](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_scps.html)
cap an account. A production cluster is kept by clause 8: a Developer only
proposes there. A grant goes to a group the organization's
directory keeps (LDAP, Active Directory, Entra ID), provisioned by SCIM
([RFC 7643](https://www.rfc-editor.org/rfc/rfc7643),
[RFC 7644](https://www.rfc-editor.org/rfc/rfc7644)), or to one person;
groups first. The model is role-based access control with scopes,
[INCITS 359-2012](https://webstore.ansi.org/standards/incits/incits3592012).

### 7. A shared resource has one owning Xmip domain

A resource several Xmip domains use — a database server holding several
clusters' databases, a machine running nodes of several clusters, a Party
several domains trade with, a module — is owned by one Xmip domain, which
grants others its **use**: their clusters may place work on it, reach it or
trade with it. Its administration — pausing it, changing it, its secrets —
stays with roles held in the owning domain, as
[AWS Resource Access Manager](https://docs.aws.amazon.com/ram/latest/userguide/security-scp.html)
shares a resource and keeps it its owner's. An Operator of a using domain
who pauses the shared database server is refused.

### 8. A change is an ITIL change

Following [ITIL (Version 5)](https://www.peoplecert.org/itil-version-5-explained)'s
Change Enablement: a Developer **proposes** a change — a node, a cluster or
a Xmip Application drawn or edited (ROADMAP, *The graphical cluster
designer*); a **change authority**, a group the Xmip domain or the cluster
names, **authorizes** it, never its own proposer; the deploy **makes** it
(Deployment Management; DSC); and Quests **verify** it (ADR-0072), what was
designed set beside what DSC's `test` finds. A cluster may declare kinds of
change **standard**, authorized beforehand, as ITIL's standard changes
are: a test cluster whose every change is standard works as today. Every
proposal, authorization, deployment and verification is audited.

### 9. The first grant

Whoever creates the first node — the first Xmip installation, the smallest
Xmip — is the Xmip domain's first domain-wide Administrator and its first
change authority, audited as such. They grant the others and may
then give up their own.

### 10. Configuration: the Xmip domain's own file

A cluster keeps its one TOML file for both test levels (ADR-0028), which
names the Xmip domain it refers to. A Xmip domain has a file of its own,
`<domain>.xmip`: each role's rights, who holds each role and for which
subdomain, the subdomain each cluster is marked with, its change
authority, the resources it owns and the use it grants, and its trust in
other Xmip domains. How its
declarations reach the nodes, and who signs them, is for Xmip's central
Identify, Authenticate, Authorize function to settle as it is built, the
three gates in the order they run: `identify`, `authenticate`, `authorize`
(`module/core/capability`, ADR-0019), not this record.

### 11. Incorporated by a directory service

A Xmip domain is incorporated by the organization's directory service,
such as
[Active Directory](https://learn.microsoft.com/windows-server/identity/ad-ds/get-started/virtual-dc/active-directory-domain-services-overview)
or [OpenText eDirectory](https://www.netiq.com/documentation/edirectory/):
the persons it declares roles for are the directory's. Xmip reaches the
directory through its own authentication modules
(`module/core/capability/authenticate`: `kerberos`, `ldap`, `ntlm`,
`windows`), and [LDAP (RFC 4511)](https://www.rfc-editor.org/rfc/rfc4511),
which both directories speak, is the standard it reads them by.

The directory proves the person, by Kerberos, by LDAP or by a certificate
the directory issues, so every cluster that refers to the Xmip domain
recognizes the same person. Xmip adds no certificate authority for the
Xmip domain: each cluster keeps its own for its nodes, as today
(`provision::authority`).

A role is held by belonging to a directory group, one group for each role
and subdomain: a person in the group *Xmip HR Observer* is an Observer
within HR, and may belong to *Xmip HR Operator* as well. The Xmip domain declares
which group holds which role for which subdomain, naming the group by the
directory's own identifier, so nothing reads a role from a group's name.
The directory's group hierarchy, a group within a group, is a different
thing and is not decided here.

Where no directory is present: the amendment of 2026-12-08 below.

## Consequences

- **Addresses gain a level**: the Xmip domain in the host, then cluster,
  node, host service and Location (ADR-0027 clause 4, amended as this is
  accepted).
- **Every surface shows the Xmip domain a cluster refers to**, before the
  cluster, by its short name with the rest in its tooltip, in the surface
  order: ABI, CLI, PowerShell, then the Desktop, the web and the phone, and
  VS Code.
- **The Reference Environment** refers to a Xmip domain, and a second
  cluster referring to the same one is how the tests prove a role's rights
  carried through the clusters, a subdomain that keeps an HR person out of a
  cluster marked otherwise, and a shared resource; two clusters rolled at
  once is open problem 249.
- **The roles ladder goes** (open problem 324), now as grants with a
  reach.
- **Every record that assumes the cluster is the top** is amended as this
  is built: ADR-0007, 0008, 0027, 0028, 0031, 0034, 0052, 0056 and 0067
  first.

## Not decided

- The directory's group hierarchy, a group within a group (clause 11):
  the owner, *The group hierarchy is a different thing*.
- Whether a cluster is marked with more than one subdomain, and whether
  a subdomain can sit on less than a cluster.
- How trust between Xmip domains is anchored.
- Which kinds of change a cluster may declare standard, and whether an
  Observer may see a proposal before it is authorized.
- In which standard format a configuration item and a change are exchanged
  with an organization's own configuration management database and change
  tooling (ROADMAP, *The graphical cluster designer*).
- How a person's directory groups reach a node that is offline (ADR-0045).

## Built

Nothing yet. Open problem 325 holds the work, in this order: roles (324),
addressing, trust, configuration, sharing, surfaces, then deploy and
tests, each landing on its own.

## Provenance

The Xmip domain outside the clusters, many clusters referring to it, and a
role's rights set by it and carried through the clusters are the owner's,
2026-12-05, quoted in Context; the assistant's first drawing put the
clusters inside the Xmip domain and cut its file into theirs, and the
owner rejected it. Roles cut into each level and Xmip domains sharing
resources are the owner's too. The combination — role-based access control
with scopes, Rancher's and Azure's grants reaching down, AWS's caps and
shared resources, directory groups by SCIM — is the assistant's
comparison, which the owner chose: *So a combination it is*. Naming a
Xmip domain by a DNS name and writing it in the URI's host, the cap (dropped
after), the change authority and standard changes from
ITIL, the first grant, and the Xmip domain's own file are the assistant's
drafting, shown to the owner in outline the same day — *Yes do it* — and
open to his striking.

Walked through with the owner the same day, point by point:

- Clause 3, a Xmip domain named by a DNS name in the URI's host: *Yes*.
- Clauses 2 and 4, restated to him as a cluster referring to one Xmip
  domain, the Xmip domain setting each role's rights, and a person who
  holds a role having its rights in every cluster that refers to it: *Yes*.
- Clauses 4 and 5, asked whether a cluster may narrow a role (a cap):
  *So we have Xmip Domain, Xmip Clusters and Xmip Nodes doing the work. On
  the Xmip Domain one declares which persons have what role. That carries
  to clusters, nodes and services. I might be all mighty in the domain.
  Another person might be all mighty within HR*; asked what HR is: *HR is
  the work done on nodes in the cluster marked as HR*; and *An HR person
  may not touch Ordering or Store, Web Store*. The cap, the
  assistant's, went to Not decided; his model holds without it.
- Clause 11, the owner unasked: *A Xmip domain would be incorporated by a
  directory service like Active Directory or eDirectory*. Reaching it
  through the authentication modules and LDAP is the assistant's. Asked
  where *HR-Admins are Operators within HR* is written: *Group belongings.
  You are a Xmip HR Observer, belonging to that group. I can be a part of
  the Xmip HR Operator group as well. The group hierarchy is a different
  thing*. Naming a group by the directory's identifier, never reading its
  name, is the assistant's.
- The cap, walked as the first point not decided, the assistant
  recommending none since clause 8 already keeps production: *Yes, drop
  caps*.
- How a person is recognized in every cluster, the assistant recommending
  the directory over a certificate authority for the Xmip domain issuing
  its clusters' (name constrained,
  [RFC 5280, section 4.2.1.10](https://www.rfc-editor.org/rfc/rfc5280#section-4.2.1.10)):
  *Yes, the directory proves the person*.
- How the Xmip domain's declarations reach the nodes, the assistant asking
  whether each node keeps a copy in its signed slice: *That is up to the
  central Xmip IAA functionality*, then, on its order: *The order is
  wrong, but yes*; *Change the order first, then we can go on: Identify,
  Authenticate, Authorize*.
- Grants for Xmip as a whole, asked whether a Xmip-wide role is a
  directory group with no subdomain: *You could be a domain-wide
  Developer, Operator or Observer. Another person might just have
  operating rights for the subdomain HR*. His word *subdomain* replaced
  the assistant's *mark*, qualified *Xmip subdomain* as ADR-0035 has it.
- Then, on the widest reach: *Well there should be domain-wide Admins,
  Developers, Operators and Observers*, so nothing stands above a Xmip
  domain and the Xmip level went. The assistant read the Admin as one who
  administers the Xmip domain alone; the owner: *Administrator, belonging
  to group Administrators, can do everything from here down*. The first
  grant made a domain-wide Administrator follows from it, the assistant's.

## Amendment, 2026-12-08: with no directory present, a TOML directory file (clause 11)

The owner, 2026-12-08: *Use current user. If there is no Directory to
match to, use a simple TOML file to just define users, groups and
permissions.* Clause 11 holds where a directory is present: the current
user is matched against it in every mode. Where none
is, a TOML directory file defines the users, groups and permissions, and in
explicit Development or Test of Xmip itself alone its `*` stands for the
current user (ADR-0009, amendment 2026-12-24). What that
file is, and whether it is part of the Xmip domain's own file of clause
10, is ADR-0009's, amendment 2026-12-08, and this record does not repeat
it.

## Follow-up, 2026-12-15: Service Users, Groups and requests for rights

The owner requested a Me menu showing identity, rights, personal settings and
requests for rights addressed to the Xmip Administrator Group. Service Users and
Groups are to be defined together with Party; that work will follow. The model
must relate a service user and group membership to Party and its identities,
without assuming a Party is a person, a credential or a single secret. Rights
requests need delivery to the appropriate Administrator Group, review and audit;
requesting must never itself grant rights. No directory integration or request
inbox is implemented by the Me menu.

Certificate provisioning remains ADR-0033/ADR-0034's: ACME is supported, including
Let's Encrypt as an optional public-edge issuer and the cluster's own authority
for internal certificates. Service User, Group and Party identity work must retain
those provisioning paths and named-secret references, rather than tying a role
grant to one certificate issuer.

## Amendment 2026-12-25 — Offline directory authority

The owner chose a time-limited, administrator-provisioned membership
snapshot. The service operator pins one directory independently of the
editable cluster design. Resolve group identifiers exactly, use the strongest
applicable role in the current cluster and recheck expiry on every request.
ADR-0009 defines the cumulative rights and the deployment model the file.

### Administrator-approved membership distribution

The owner selected complete administrator-approved TOML snapshots distributed
through authenticated SSH. The receiver controls the directory identifier
and destination file. Keep the latest accepted version and time across
process restarts. See the [deployment model](../architecture/deployment-model.md#rollback-protection-and-recovery)
for provisioning, revocation and failure handling.

## Amendment 2026-12-28 — Accepted, with two limits

The owner, 2026-12-28, shown the design: *Agreed*. It is built before GA
(open problem 325) within two limits:

- **One Xmip subdomain for each cluster.** A cluster names the one it is
  marked with, and no cluster stands in two.
- **Sharing between Xmip domains comes after GA.** A resource is used within
  the Xmip domain that owns it; the grant of its use to another is step 5 of
  open problem 325.
