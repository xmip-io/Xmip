//! The cluster's authority served by the node that keeps it: the premises'
//! own ACME service (ADR-0034, amendment 2026-10-22). Where the node's
//! `[provision.node]` names `xmip-core-provision-internal-ca` and `serve`,
//! `xmip-service` answers ACME (RFC 8555, with ACME Renewal Information,
//! RFC 9773) there for every standard client a node of the cluster runs,
//! issuing to the cluster's nodes alone, as the slice it runs lists them
//! (ADR-0034, amendment 2026-12-06) — and, where it names `publish`, its
//! revocation list and certificate over plain HTTP, both until the node
//! drains. Provisioning beside the node's path, never on it (ADR-0045
//! clause 1): nothing here reaches beyond the cluster. The node serves it
//! as it starts, by the `[provision.node]` of the slice it runs and never
//! of the file beside it, which may be a candidate it refused (`serve`;
//! ADR-0031, amendment 2026-11-12), said on the console and audited once it
//! accepts work (`said`).
//!
//! The authority is kept beside the configuration, in the folder
//! `authority` names, `authority` unless said: the folder every surface
//! inspects, revokes from and backs up (`xmip certificate`,
//! `Get-XmipCertificate`).

use std::collections::BTreeMap;
use std::path::Path;

use audit::program_audit::ProgramAudit;
use configure::LocationSettings;
use configure::listening::NODE;
use xcore::ExecutionPhase;

use crate::self_audit;

/// A node's `[provision]`, each purpose's table by its name.
type Provision = BTreeMap<String, LocationSettings>;

/// What the authority serves while the node runs; dropped, it stops.
pub(crate) struct Served {
    /// The ACME directory's URL.
    pub(crate) directory: String,
    /// Where its list and certificate are published, where they are.
    pub(crate) published: Option<String>,
    #[cfg(feature = "provision-internal-ca")]
    _held: (
        provision_internal_ca::Serving,
        Option<provision_internal_ca::Publishing>,
    ),
}

/// Serve the authority `provision`, the `[provision]` of the slice the node
/// configured at `configuration` runs, names, issuing to the cluster's
/// `nodes` alone, as that slice lists them; `None` where it names none to
/// serve. Held until the node drains.
///
/// # Errors
///
/// The table is refused, the authority cannot be kept, or an address
/// cannot be bound; or this build does not link the cluster's authority.
pub(crate) fn serve(
    provision: &Provision,
    nodes: &[String],
    configuration: &Path,
) -> Result<Option<Served>, String> {
    if configure::listening::authority(provision).is_empty() {
        return Ok(None);
    }
    served(provision, nodes, configuration).map(Some)
}

/// Say where the cluster's authority `served` answers, on the console, and
/// audit it.
pub(crate) fn said(program: &str, audit: &ProgramAudit, served: &Served) {
    println!(
        "{program}: the cluster's authority answers ACME at {}",
        served.directory
    );
    if let Some(published) = &served.published {
        println!("{program}: the cluster's authority publishes its list at {published}");
    }
    self_audit::record(
        audit,
        "authority",
        ExecutionPhase::Begin,
        &[
            ("directory", served.directory.as_str()),
            ("published", served.published.as_deref().unwrap_or("")),
        ],
    );
}

cfg_select! {
    feature = "provision-internal-ca" => {
        fn served(
            provision: &Provision,
            nodes: &[String],
            configuration: &Path,
        ) -> Result<Served, String> {
            use provision_internal_ca::{InternalCa, SETTINGS};

            let said = |why: String| format!("[provision.{NODE}]: {why}");
            let table = provision.get(NODE).map(LocationSettings::given);
            let read = provision::read(NODE, &table.unwrap_or_default(), &[SETTINGS])
                .map_err(|refused| said(refused.to_string()))?;
            let ca = InternalCa::configured(&read.settings);
            let names = provision::names(&read.settings);
            let keep = configuration.parent().unwrap_or_else(|| Path::new("."));
            let serving = match ca.serves_on() {
                Some(listen) => ca
                    .serve(keep, listen, &names, nodes, None)
                    .map_err(|failure| said(failure.message))?,
                None => return Err(said("publish names no serve beside it".to_string())),
            };
            let publishing = ca
                .publishes_on()
                .map(|listen| ca.publish(keep, listen, &names))
                .transpose()
                .map_err(|failure| said(failure.message))?;
            Ok(Served {
                directory: serving.directory().to_string(),
                published: publishing
                    .as_ref()
                    .map(|it| format!("http://{}", it.address())),
                _held: (serving, publishing),
            })
        }
    }
    _ => {
        use configure::listening::AUTHORITY;

        fn served(_: &Provision, _: &[String], _: &Path) -> Result<Served, String> {
            Err(format!(
                "[provision.{NODE}] serves the cluster's authority ({AUTHORITY}), which this \
                 build does not link"
            ))
        }
    }
}
