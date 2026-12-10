//! The cluster's certificate authority a Storage test makes, and the
//! identities it issues: what the Storage tests (`served.rs`) and the
//! root's timing program (`.src/test/measured/wire.rs`) both reach a
//! Storage node over mutual TLS with. Shared, not copied.

use std::path::Path;

/// The authority's certificate, the same every time it is made from the
/// same key: what a leaf names as its issuer and what an anchor holds.
fn authority_params() -> rcgen::CertificateParams {
    let mut params = rcgen::CertificateParams::new(Vec::<String>::new()).expect("params");
    params.is_ca = rcgen::IsCa::Ca(rcgen::BasicConstraints::Unconstrained);
    params
}

/// The cluster's certificate authority in a test's directory, made once
/// by the test before any child starts: its certificate and its key, PEM.
pub(crate) fn authority(place: &Path) {
    let key = rcgen::KeyPair::generate().expect("a key");
    let cert = authority_params().self_signed(&key).expect("signed");
    std::fs::write(place.join("authority.pem"), cert.pem()).expect("written");
    std::fs::write(place.join("authority-key.pem"), key.serialize_pem()).expect("written");
}

/// The node every identity [`issue`] issues is for: the cluster's one node
/// in these tests.
pub(crate) const NODE: &str = "node";

/// The cluster's nodes where every identity is [`issue`]'s: [`NODE`] alone,
/// what a Storage node under test admits as a node (ADR-0034, amendment
/// 2026-12-06).
pub(crate) fn nodes() -> Vec<String> {
    vec![NODE.to_string()]
}

/// An identity the authority in `place` issues to the node [`NODE`] at
/// 127.0.0.1.
pub(crate) fn issue(place: &Path) -> tls::Identity {
    let authority_pem = std::fs::read_to_string(place.join("authority.pem")).expect("read");
    let authority_key = std::fs::read_to_string(place.join("authority-key.pem")).expect("read");
    let authority_key = rcgen::KeyPair::from_pem(&authority_key).expect("the authority's key");
    let issuer = rcgen::Issuer::new(authority_params(), authority_key);
    let key = rcgen::KeyPair::generate().expect("a key");
    let mut params = rcgen::CertificateParams::new(vec!["127.0.0.1".to_string()]).expect("params");
    // Server and client authentication, as a node's certificate is (ADR-0034),
    // its subject the node: what the Storage plane admits.
    params.extended_key_usages = vec![
        rcgen::ExtendedKeyUsagePurpose::ServerAuth,
        rcgen::ExtendedKeyUsagePurpose::ClientAuth,
    ];
    params
        .distinguished_name
        .push(rcgen::DnType::CommonName, NODE);
    let leaf = params.signed_by(&key, &issuer).expect("issued");
    tls::Identity::from_pem(
        leaf.pem().as_bytes(),
        key.serialize_pem().as_bytes(),
        authority_pem.as_bytes(),
    )
    .expect("an identity")
}
