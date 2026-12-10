//! What `xmip-service` opens for a node before it accepts work, as one of
//! the attempt's steps (ADR-0031, amendment 2026-11-12): its publisher, its
//! operate listeners over the board the publisher posts to (ADR-0067), the
//! cluster's authority where the slice the node runs serves it (ADR-0034,
//! amendment 2026-10-22). Each can
//! refuse the attempt, at accept-work, with nothing served: the runtime
//! then makes the same attempt over the node's active configuration
//! (`running::activation::started`). And what the node runs, audited once
//! it is activated (`configured`).

use std::path::Path;
use std::sync::mpsc::Sender;

use audit::program_audit::ProgramAudit;
use runtime::plane::Listener;
use runtime::running::activation::Standing;
use runtime::running::{Refusal, Running};
use runtime::service::StartupPhase;
use xcore::ExecutionPhase;

use crate::authority;
use crate::publication::{self, Publisher};
use crate::run::Told;
use crate::self_audit::{fail, record};

/// What the program holds for a node while it runs.
pub(crate) struct Opened<'a> {
    pub(crate) publisher: Publisher<'a>,
    /// Its operate listeners, held until the drain.
    pub(crate) operate: Vec<Listener>,
    /// Where they listen, in words; none where it has none.
    pub(crate) listening: Option<String>,
    /// The cluster's authority it serves, held until the drain.
    pub(crate) authority: Option<authority::Served>,
}

/// Open for `running`, an attempt started and serving nothing, the node
/// configured at `configuration`, what the program holds while it runs,
/// telling `tell` of each act its node takes and of each change of what its
/// own Storage node is, so the node publishes at once (ADR-0056, amendment
/// 2026-11-24).
///
/// # Errors
/// What cannot be opened, at accept-work, in words naming it.
pub(crate) fn opened<'a>(
    (program, audit): (&'a str, &'a ProgramAudit),
    configuration: &str,
    running: &Running,
    tell: &Sender<Told>,
) -> Result<Opened<'a>, Refusal> {
    let refused = |problem: String| Refusal::at(StartupPhase::AcceptWork, vec![problem]);
    let place = publication::place(running);
    let publisher = Publisher::new(program, audit, running, place);
    let board = publisher.board(tell);
    let changed = tell.clone();
    running.storage().telling(move || {
        #[expect(
            clippy::let_underscore_must_use,
            reason = "a change told after the node stopped serving has no one left to wake"
        )]
        let _ = changed.send(Told::Storage);
    });
    let operate = running.operate(&board, audit).map_err(refused)?;
    let listening = (!operate.is_empty()).then(|| {
        let each: Vec<String> = operate.iter().map(Listener::address).collect();
        each.join(" and ")
    });
    let authority = authority::serve(
        running.provision(),
        running.nodes(),
        Path::new(configuration),
    )
    .map_err(refused)?;
    Ok(Opened {
        publisher,
        operate,
        listening,
        authority,
    })
}

/// What `running` runs, audited in the runtime's words: a candidate
/// activated as the record of `configuration`, a candidate refused or not
/// kept as its failure; and said on the console.
pub(crate) fn configured(program: &str, audit: &ProgramAudit, running: &Running) {
    let Some(standing) = running.standing() else {
        return;
    };
    let location = running.location();
    println!("{program}: {location} configuration: {}", standing.said());
    match standing {
        Standing::Activated { runs, replacing } => {
            let serial = runs.serial.to_string();
            let replaced = replacing.as_ref().map(ToString::to_string);
            record(
                audit,
                "configuration",
                ExecutionPhase::Finished,
                &[
                    ("node", location.as_str()),
                    ("serial", serial.as_str()),
                    ("save", runs.save.as_str()),
                    ("replaced", replaced.as_deref().unwrap_or("")),
                ],
            );
        }
        Standing::Refused { .. } | Standing::Unkept { .. } => {
            fail(
                audit,
                "configuration",
                &format!("{program}: {location} {}", standing.said()),
            );
        }
        Standing::Active { .. } => {}
    }
}
