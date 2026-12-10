//! Xmip, assembled.
//!
//! This crate holds no behavior. Every module is its own repository, and this
//! re-exports them so `xmip` stays one import for anyone who wants the whole
//! platform rather than one capability. What used to live here went to the
//! repositories that own it on 2026-08-26; `doc/planning/allocation.toml` is
//! the ledger of where each part went and why.
//!
//! Its one program is `xmip-service` (`.src/service/`), the Xmip Service,
//! which starts a node with the technologies its site's build linked
//! (ADR-0018, amendment 2026-09-26).
//!
//! The re-exports below the fold are behind features, and a site selects a
//! set of them: `Build-XmipService` turns the target, roles and technologies
//! a site under `deploy/site` picks into features (ADR-0015, amendments
//! 2026-10-01 and 2026-10-19). The ones above are always present: without them there is
//! nothing to configure.

pub use abi;
pub use configure;
pub use context;
pub use journey;
pub use message;
pub use receive;
pub use route;
pub use runtime;
pub use send;
pub use stream;
pub use transport;
pub use xcore;

#[cfg(feature = "archive")]
pub use archive;
#[cfg(feature = "assign")]
pub use assign;
#[cfg(feature = "audit")]
pub use audit;
#[cfg(feature = "authenticate")]
pub use authenticate;
#[cfg(feature = "authorize")]
pub use authorize;
#[cfg(feature = "contract")]
pub use contract;
#[cfg(feature = "demote")]
pub use demote;
#[cfg(feature = "event")]
pub use event;
#[cfg(feature = "identify")]
pub use identify;
#[cfg(feature = "node")]
pub use node;
#[cfg(feature = "observe")]
pub use observe;
#[cfg(feature = "party")]
pub use party;
#[cfg(feature = "path")]
pub use path;
#[cfg(feature = "persist")]
pub use persist;
#[cfg(feature = "prepare")]
pub use prepare;
#[cfg(feature = "process")]
pub use process;
#[cfg(feature = "promote")]
pub use promote;
#[cfg(feature = "report")]
pub use report;
#[cfg(feature = "resilience")]
pub use resilience;
#[cfg(feature = "retain")]
pub use retain;
#[cfg(feature = "secret")]
pub use secret;
#[cfg(feature = "transform")]
pub use transform;
#[cfg(feature = "cluster")]
pub use xcluster;
