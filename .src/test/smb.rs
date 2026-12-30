//! The SMB transport against a real server, logging on through ntlm's own
//! presenter — the two meet here, where both are linked (ADR-0068) — and,
//! first, against Xmip's own far end. The real one is left out of every run
//! that does not name it.
//!
//! `XMIP_SMB=DOMAIN\user@host:445/share` names the server, the domain left
//! out for `WORKGROUP`, and `XMIP_SMB_SECRET` a file holding the user's
//! password alone. The user may create, rename and delete in the share,
//! which is empty, and is left so; a share that is not is refused before
//! anything is written, since a receive takes every file of it.
//!
//! `cargo test --features transport-smb --test smb -- --ignored`
#![expect(
    clippy::expect_used,
    reason = "a test's helpers: a failed expect is the test failing"
)]

use std::sync::Arc;

use identity_ntlm::authenticate::NtlmPresenter;
use transport::secured::Secured;
use transport::{Configured as _, Login, Presenting, Transport as _};
use transport_smb::SmbTransport;
use xcore::settings::{Applies, given};
use xcore::{Failure, Secret, SecretKind, SecretName, Secrets, SystemClock};

const NEEDS: &str = "XMIP_SMB=DOMAIN\\user@host:445/share, and XMIP_SMB_SECRET a password's file";

/// The password in the file `XMIP_SMB_SECRET` names, read as it is asked
/// for.
struct InAFile;

impl Secrets for InAFile {
    fn secret(&self, name: &SecretName) -> Result<Option<Secret>, Failure> {
        let file = std::env::var("XMIP_SMB_SECRET")
            .map_err(|error| Failure::permanent(format!("{NEEDS}: {error}")))?;
        let password = std::fs::read_to_string(file)
            .map_err(|error| Failure::permanent(format!("the password's file: {error}")))?;
        let password = password.trim_end_matches(['\r', '\n']).as_bytes().to_vec();
        Secret::new(name.clone(), SecretKind::Password, password)
            .map(Some)
            .map_err(Failure::permanent)
    }
}

/// A password held as it is.
struct Held(&'static str);

impl Secrets for Held {
    fn secret(&self, name: &SecretName) -> Result<Option<Secret>, Failure> {
        Secret::new(name.clone(), SecretKind::Password, self.0.into())
            .map(Some)
            .map_err(Failure::permanent)
    }
}

/// The Location `XMIP_SMB` names, as a node opens it.
fn named(applies: Applies) -> SmbTransport {
    let named = std::env::var("XMIP_SMB").expect(NEEDS);
    let (login, place) = named.rsplit_once('@').expect(NEEDS);
    let (domain, user) = login.split_once('\\').unwrap_or(("WORKGROUP", login));
    let (server, share) = place.split_once('/').expect(NEEDS);
    opened(applies, server, [share, domain, user], Arc::new(InAFile))
}

/// The Location at `server`, as a node opens it, its password in `secrets`.
fn opened(
    applies: Applies,
    server: &str,
    [share, domain, user]: [&str; 3],
    secrets: Arc<dyn Secrets>,
) -> SmbTransport {
    let settings = [
        given("share", share),
        given("domain", domain),
        given("user", user),
        given("timeout", "30s"),
    ];
    let name = SecretName::new("smb.test").expect("a secret's name");
    let presenter = Arc::new(NtlmPresenter::timed_by(Arc::new(SystemClock)));
    SmbTransport::open(&format!("smb://{server}"), applies, &settings)
        .expect("the Location should open")
        .presenting(Presenting::own(
            Secured::new(name, secrets),
            vec![(presenter, SmbTransport::OWN[0])],
        ))
        .expect("the secret should be kept")
}

/// The key ntlm's presenter draws and exchanges is the one the far end signs
/// by, in the latest dialect and the first; another password is refused.
#[test]
fn a_file_is_signed_by_the_key_the_presenter_exchanged() {
    for dialect in [0x0202, 0x0311] {
        let far_end = SmbTransport::loopback()
            .admitting(Login::new("probe", "pencil"))
            .speaking_up_to(dialect);
        let (listener, address) = far_end.bind().expect("bound");
        let sender = std::thread::spawn(move || {
            let near = |password| {
                let names = ["xmip", "PARTY-X", "probe"];
                opened(Applies::Send, &address, names, Arc::new(Held(password)))
            };
            let refused = near("pen").send("1.edi", b"x");
            (refused, near("pencil").send("1.edi", b"signed"))
        });
        drop(far_end.accept_one(&listener).expect_err("another password"));
        let mut session = far_end.accept_one(&listener).expect("admitted");
        let arrived = session.next_store().expect("stored").expect("one");
        assert_eq!(arrived.bytes, b"signed");
        let (refused, sent) = sender.join().expect("thread");
        let refused = refused.expect_err("refused").message;
        assert!(refused.contains("the logon failed"), "{refused}");
        sent.expect("sent");
    }
}

#[test]
#[ignore = "needs a real SMB server: XMIP_SMB and XMIP_SMB_SECRET"]
fn a_file_goes_to_a_real_server_signed_and_comes_back_and_nothing_is_left() {
    let (sending, receiving) = (named(Applies::Send), named(Applies::Receive));
    let lying = || {
        let mut client = sending.connect().expect("logged on, its answers signed");
        client.list("*").expect("listed").len()
    };
    assert_eq!(lying(), 0, "the share should be empty: a receive takes all");

    let long: Vec<u8> = (0..1_000_000_u32).map(|n| (n % 251) as u8).collect();
    for (name, body) in [
        ("order-1.edi", &b"UNA:+.? '"[..]),
        ("order-2.bin", &long),
        ("empty.edi", b""),
    ] {
        sending.send(name, body).expect(name);
        // Found by one receive, and taken by the next that finds it alike.
        assert_eq!(receiving.receive().expect("listed").len(), 0, "{name}");
        let mut arrived = receiving.receive().expect("taken");
        assert_eq!(arrived.len(), 1, "{name}");
        let taken = arrived.remove(0).taken().expect("read and removed");
        assert!(taken.bytes == body, "{name}: {} bytes", taken.bytes.len());
        assert!(taken.origin_uri.ends_with(name), "{}", taken.origin_uri);
        assert_eq!(lying(), 0, "{name} should be gone");
    }
}
