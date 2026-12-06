# Xmip Security Policy

Xmip is under active architectural development. Security reports should be handled privately until a fix or mitigation is available.

## Reporting a vulnerability

Do not open a public issue containing exploit details, secrets (passwords, keys, certificates' private keys), tokens, personal data or instructions that would enable abuse.

Report it privately through GitHub: on [xmip-io/Xmip's Security tab](https://github.com/xmip-io/Xmip/security), choose **Report a vulnerability**, whichever of Xmip's repositories it affects. Only the owner sees the report until an advisory is published. Include:

- affected repository and version or commit;
- affected platform and runtime;
- reproduction conditions;
- expected and observed behavior;
- likely impact;
- suggested mitigation, when known.

## Scope

Security-sensitive areas include:

- authentication and authorization, at a Receive Location, at a node's operate listener and local endpoint, and on every operator surface;
- secrets (passwords, keys and certificates), tokens, and certificate provisioning;
- transport security: Xmip's own TLS, and mutual TLS between nodes;
- message integrity and immutability;
- deserialization and contract validation;
- the module boundary: Modules, Extensions, and another runtime's code run beside Xmip;
- node and cluster communication;
- configuration saving, slicing and delivery, and a node's signed slice;
- Xmip Storage, the Ledger, deduplication and recovery;
- logs, audit, retention and accidental disclosure.

## Supported versions

Until the first Xmip Linear release, only `main`, Xmip Continuum, is supported, and only it receives security fixes. See [the release model](doc/governance/release-model.md).

## Disclosure

The project will coordinate validation, remediation and disclosure according to severity and operational risk. Credit may be given to reporters who act responsibly and request attribution.
