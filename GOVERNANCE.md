# Xmip Governance

Xmip is a centrally governed architecture and software project.

## Authority

The authoritative architecture is defined by the five architecture models in
`doc/architecture/`, the decision records in `doc/decision/`,
`architecture.toml`, and the history of `main`. When these disagree, the
conflict must be resolved through an explicit architecture change
([architectural-change-permission.md](doc/governance/architectural-change-permission.md)).

## Decision process

Changes follow this order:

```text
Requirement -> Architecture -> Implementation -> Verification -> Commit -> Pull request -> Review -> Merge
```

Until the first Linear release, the estate's own work commits directly to
`main` once the landing has verified it, and a contribution from outside is
a pull request; from that release on, every change is a pull request
([release-model.md](doc/governance/release-model.md)).

Architecture decisions are made before implementation when a change affects
repository boundaries, contracts, message semantics, runtime behavior,
dependency direction or platform guarantees.

## Repository ownership

Each repository has one role in the classification
[`doc/architecture/repository-model.md`](doc/architecture/repository-model.md)
defines in section 1, and `architecture.toml` declares it. Repository
responsibilities must remain narrow: a capability repository defines reusable
behavior and contracts; a technology repository implements one technology
beneath its owning capability.

## Compatibility

Until the first Linear release nothing is kept for compatibility: a wrong
word, parameter or file is deleted with every use of it, in the same change
([CONTRIBUTING.md](CONTRIBUTING.md), *Hard-learned rules*). From that
release on, public contracts, message semantics and artifact definitions
evolve deliberately, and a breaking change requires an explicit version
change, a statement of its migration impact and review.

## Licensing

Xmip is licensed under the GNU Affero General Public License, version 3 or
later (`AGPL-3.0-or-later`), all of it but the module boundary and the
examples
([ADR-0023](doc/decision/ADR-0023-licensing-model.md)).

The license is chosen so that Xmip source remains free and so that
modifications are returned to the community, including when a modified
version is made available to users over a network rather than distributed as
software.

`architecture.toml` declares this license as the repository default. Every
Xmip repository carries the full license text, and every crate declares
`license = "AGPL-3.0-or-later"`, but for two kinds that are Apache-2.0, so
that a developer's module stays its author's to license:

- the module boundary, what a developer's module links or compiles into
  itself: xmip-core-abi, the headers, the bindings, `Xmip.Module` and the
  `dotnet new` templates (ADR-0075 clause 6; ADR-0023, amendment
  2026-11-24);
- each example under `example/`, which a developer copies into a module of
  their own (ADR-0023, amendment 2026-11-28).

A module loaded through the boundary is a separate work under whatever
license its publisher chooses; a module linked into Xmip at build time is
part of Xmip (ADR-0061, amendment 2026-11-24). `test/License.Test.ps1`
holds all of it.

Contributions are accepted under the license of the repository they go to.
The license governs the freedoms attached to the source; it does not replace
the contribution and review process defined in this document.

## Contributions

External contributions are welcome through the official pull-request
process ([CONTRIBUTING.md](CONTRIBUTING.md)). Acceptance is moderated to
preserve architectural coherence and long-term compatibility.

## Releases

A Linear release is cut from Continuum as
[release-model.md](doc/governance/release-model.md) defines. It identifies
the architecture version, the compatible script and runtime versions, the
repository versions it includes, the versions it was built with, and known
migration requirements.
