//! The authenticate technologies this build links, both of each mechanism's
//! sides: the authenticators a Receive Location's gate checks an arrival
//! with, the presenters a Location presents an identity by, and the
//! mechanisms their modules declare, each by the module that implements it
//! (ADR-0019 clause 3 and ADR-0068, amendments 2026-12-04; the owner,
//! 2026-12-04: *Each authentication should be in its module aka repo*).

use std::sync::Arc;

use authenticate::Authenticator;
use authenticate::present::{Presenter, Presenters};
use runtime::linked::Linked;
use runtime::party_secret::Shared;

/// The authenticators this build carries, each taken where a Receive
/// Location the node starts accepts its mechanism: `circumstance` in every
/// build, since every node infers a circumstance where nothing was
/// presented (ADR-0019 clause 7); `broker` in every build, which answers
/// for the sender a broker delivered a message as (ADR-0019, amendment
/// 2026-10-31); a sender's network address where the build identifies by
/// one; and those the site linked.
fn authenticators() -> Vec<Box<dyn Authenticator>> {
    vec![
        Box::new(authenticate::Circumstance),
        Box::new(authenticate::Broker),
        #[cfg(feature = "identify-ip")]
        Box::new(authenticate::Address::claimed_by(identify_ip::mechanism())),
        #[cfg(feature = "authenticate-mutual-tls")]
        Box::new(authenticate_mutual_tls::Verifier::new()),
    ]
}

/// The mechanisms a Party is proven under by a secret it shares: a user
/// name by its password, in a Basic credential or beside it as the
/// transport took it, and an API key by itself. The secret is one Xmip
/// Storage hands the node in the clear, so what a check derives of it lives
/// as long as the check, and one iteration loses nothing.
#[cfg(any(
    feature = "authenticate-api-key",
    feature = "authenticate-basic",
    feature = "authenticate-password"
))]
fn shared() -> Vec<Shared> {
    vec![
        #[cfg(any(feature = "authenticate-basic", feature = "authenticate-password"))]
        Shared {
            mechanism: identify::mechanism::username(),
            proves: |presented, password| {
                let user = (presented.value.as_str(), password);
                let store = authenticate::store::CredentialStore::from_entries(1, [user]);
                cfg_select! {
                    all(feature = "authenticate-basic", feature = "authenticate-password") => {
                        if presented.proof(identify::evidence::BASIC_CREDENTIAL).is_some() {
                            authenticate_basic::BasicAuthenticator::new(store).verify(presented)
                        } else {
                            authenticate_password::PasswordAuthenticator::new(store)
                                .verify(presented)
                        }
                    }
                    feature = "authenticate-basic" => {
                        authenticate_basic::BasicAuthenticator::new(store).verify(presented)
                    }
                    _ => authenticate_password::PasswordAuthenticator::new(store).verify(presented),
                }
            },
        },
        #[cfg(feature = "authenticate-api-key")]
        Shared {
            mechanism: identify::mechanism::api_key(),
            proves: |presented, key| {
                let mut store = authenticate::secret::SecretStore::new();
                store.insert(&presented.value, key, None);
                authenticate_api_key::ApiKeyAuthenticator::new(store).verify(presented)
            },
        },
    ]
}

/// None: this build links no module whose proof is a shared secret.
#[cfg(not(any(
    feature = "authenticate-api-key",
    feature = "authenticate-basic",
    feature = "authenticate-password"
)))]
const fn shared() -> Vec<Shared> {
    Vec::new()
}

/// The presenters this build carries, each its mechanism module's: what a
/// Location presents a Party's identity, or the secret it names, by, in a
/// form its transport carries (ADR-0019 clause 3). A Location whose
/// identity names a mechanism this build presents by none is refused as
/// the node starts.
fn presenters() -> Presenters {
    let presenters: Vec<Arc<dyn Presenter>> = vec![
        #[cfg(feature = "authenticate-api-key")]
        Arc::new(authenticate_api_key::ApiKeyPresenter),
        #[cfg(feature = "authenticate-aws-sigv4")]
        Arc::new(xmip_authenticate_aws_sigv4::SigV4Presenter),
        #[cfg(feature = "authenticate-azure-sas")]
        Arc::new(authenticate_azure_sas::SasPresenter),
        #[cfg(feature = "authenticate-azure-shared-key")]
        Arc::new(xmip_authenticate_azure_shared_key::SharedKeyPresenter),
        #[cfg(feature = "authenticate-basic")]
        Arc::new(authenticate_basic::BasicPresenter),
        #[cfg(feature = "authenticate-bearer")]
        Arc::new(authenticate_bearer::BearerPresenter),
        #[cfg(feature = "authenticate-caching-sha2-password")]
        Arc::new(xmip_authenticate_caching_sha2_password::CachingSha2Presenter),
        #[cfg(feature = "authenticate-mutual-tls")]
        Arc::new(authenticate_mutual_tls::MutualTlsPresenter),
        #[cfg(feature = "authenticate-mysql-native-password")]
        Arc::new(xmip_authenticate_mysql_native_password::NativePasswordPresenter),
        // NTLM's logon is made at the time the node's Clock reads, the
        // system's, where the server says none (ADR-0068, amendment 2026-11-15).
        #[cfg(feature = "authenticate-ntlm")]
        Arc::new(authenticate_ntlm::NtlmPresenter::timed_by(Arc::new(
            xcore::SystemClock,
        ))),
        #[cfg(feature = "authenticate-password")]
        Arc::new(authenticate_password::PasswordPresenter),
        #[cfg(feature = "authenticate-scram")]
        Arc::new(authenticate_scram::ScramPresenter),
        #[cfg(feature = "authenticate-ssh-key")]
        Arc::new(authenticate_ssh_key::SshKeyPresenter),
    ];
    Presenters::new(presenters)
}

/// `linked` with what it authenticates and presents by, and the mechanisms
/// both sides declare: a name two modules declare is refused as the node
/// starts (`Linked::clashes`).
pub(crate) fn authenticating(linked: Linked) -> Linked {
    let (authenticators, presenters) = (authenticators(), presenters());
    let inward = authenticators
        .iter()
        .map(|authenticator| authenticator.mechanism());
    let mechanisms = inward.chain(presenters.mechanisms()).collect();
    Linked {
        authenticators,
        shared: shared(),
        presenters,
        mechanisms,
        ..linked
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn checked(linked: &Linked) -> Vec<String> {
        linked
            .authenticators
            .iter()
            .map(|authenticator| authenticator.mechanism().name().to_string())
            .collect()
    }

    #[test]
    fn every_build_verifies_a_drop_folders_implied_identity() {
        let linked = authenticating(Linked::default());
        let checked = checked(&linked);

        assert!(checked.contains(&"circumstance".to_string()), "{checked:?}");
    }

    #[cfg(feature = "identify-ip")]
    #[test]
    fn a_senders_address_is_verified_wherever_it_is_identified_by() {
        let checked = checked(&authenticating(Linked::default()));

        assert!(checked.contains(&"ip".to_string()), "{checked:?}");
    }

    #[test]
    fn each_mechanism_this_build_links_is_declared_by_one_module() {
        let linked = authenticating(Linked::default());

        assert_eq!(linked.clashes(), Vec::<String>::new());
        assert!(
            linked.mechanisms.len() >= checked(&linked).len(),
            "{:?}",
            linked.mechanisms
        );
    }

    #[cfg(all(feature = "authenticate-api-key", feature = "authenticate-basic"))]
    #[test]
    fn a_basic_credential_a_password_and_a_key_are_proven_by_the_secret_shared() {
        use context::Verified::{self, Proven, Refused};
        use identify::Presented;
        use identify::evidence::{API_KEY, BASIC_CREDENTIAL, PASSWORD};
        use identify::mechanism::{api_key, username};

        let linked = authenticating(Linked::default());
        let proven = |claim: &Presented, secret: &str| -> Verified {
            let name = claim.mechanism.name();
            let by = linked
                .shared
                .iter()
                .find(|one| one.mechanism.name() == name);
            (by.expect("linked").proves)(claim, secret).expect("concluded")
        };
        let user = || Presented::passed(username(), "alice");
        // `alice:pencil`, as RFC 7617 writes it.
        let basic = user().with_proof(BASIC_CREDENTIAL, "YWxpY2U6cGVuY2ls");
        let password = user().with_proof(PASSWORD, "pencil");
        let key = Presented::passed(api_key(), "k-1").with_proof(API_KEY, "pencil");
        for claim in [&basic, &password, &key] {
            assert_eq!(proven(claim, "pencil"), Proven);
            assert_eq!(proven(claim, "pen"), Refused);
        }
    }

    #[cfg(feature = "authenticate-mutual-tls")]
    #[test]
    fn a_handshake_is_both_verified_and_presented_by_mutual_tls() {
        let linked = authenticating(Linked::default());
        let checked = checked(&linked);
        let presented = linked.presenters.mechanisms();

        assert!(checked.contains(&"mutual-tls".to_string()), "{checked:?}");
        assert!(
            presented
                .iter()
                .any(|mechanism| mechanism.name() == "mutual-tls"),
            "{presented:?}"
        );
    }
}
