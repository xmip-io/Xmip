//! `--slice`: the node's configuration, sliced from its cluster's
//! `cluster.xmip` by `xmip-core-configure`'s one slicing (ADR-0031, amendment
//! 2026-10-03: *When deployed the sections regarding a node will be sliced
//! to that node*). Desired state runs it on each node it deploys and writes
//! what it prints where the node reads its configuration
//! (`deployment-model.md` section 8). What it prints is signed by the
//! cluster's authority kept in `--authority`, or where it names none in this
//! account's own folder on the machine slicing, made there where none is,
//! never beside the cluster's file (`signed::sliced_signed`, the one slicing
//! and signing `xmip_cluster_signed_slice_v1` asks too; ADR-0031, amendments
//! 2026-11-06, 2026-11-19 and 2026-11-25); nothing else is written. With
//! `--cluster`, a cluster's file that names no cluster is sliced as that
//! one, and one naming another is refused (`slice_named`; ADR-0028,
//! amendment 2026-10-21). With `--bind`, each Receive Location and Send
//! Port the file designs is placed on one of the environment's `--nodes`
//! and each Work Process on every one serving its stage, refusing work no
//! node satisfies, the Locations bound first over the Parties' far ends,
//! each the far end of its turn, or, behind the firewall the file names in
//! `[environment] firewall`, read from beside it, the far end its node's
//! opening names, and with `--listen` each Receive Location listening on its
//! node (`placed::at_far_ends`; ADR-0028, amendments 2026-10-22, 2026-11-22
//! and 2026-12-08; ADR-0056, amendment 2026-11-13), and the node's own
//! placements are in its slice.
//! With `--operators`, each name is listed among the node's `[operate]
//! operators`: on machines of their own the environment names who operates
//! its nodes (`observers::operated_by`).

use std::process::ExitCode;

use xmip_audit::program_audit::ProgramAudit;
use xmip_configure::placed::Gate;
use xmip_firewall::Firewall;
use xmip_runtime::registration::REFUSED;

use crate::arguments::{Arguments, Mode};
use crate::audit;

/// Print the slice, or refuse in words.
pub fn print(audit: &ProgramAudit, arguments: &Arguments) -> ExitCode {
    match sliced(arguments) {
        Ok(text) => {
            print!("{text}");
            ExitCode::SUCCESS
        }
        Err(problem) => {
            audit::fail(audit, "slice", &format!("xmip-service: {problem}"));
            ExitCode::from(REFUSED)
        }
    }
}

fn sliced(arguments: &Arguments) -> Result<String, String> {
    let node = arguments
        .node
        .as_deref()
        .ok_or("--slice needs --node, the node it slices for")?;
    let (mut cluster, _) = bound(arguments)?;
    cluster = xmip_configure::observers::operated_by(&cluster, &arguments.operators)?;
    xmip_runtime::signed::sliced_signed(
        &cluster,
        node,
        arguments.cluster.as_deref(),
        arguments.authority.as_deref().map(std::path::Path::new),
    )
    .map(|(text, _)| text)
}

/// The cluster's file at `--configuration`, read; with `--bind`, every
/// Location it designs placed over `--nodes` and bound over the far ends,
/// behind the firewall it names, read from beside it (`firewall::beside`,
/// `placed::at_far_ends`): what `--slice` slices and `--openings` opens
/// for, bound once, the same way. The firewall is read with `--bind` and
/// for `--openings`; a slice of the file as it stands reads none.
///
/// # Errors
/// Where the file or its firewall cannot be read, or its work is not
/// placed, in words.
pub(crate) fn bound(arguments: &Arguments) -> Result<(String, Option<Firewall>), String> {
    let cluster = std::fs::read_to_string(&arguments.configuration)
        .map_err(|error| format!("cannot read {}: {error}", arguments.configuration))?;
    if arguments.bind.is_empty() && arguments.mode != Mode::Openings {
        return Ok((cluster, None));
    }
    let path = std::path::Path::new(&arguments.configuration);
    let firewall = xmip_firewall::beside(&cluster, path)?;
    if arguments.bind.is_empty() {
        return Ok((cluster, firewall));
    }
    let bound = xmip_configure::placed::at_far_ends(
        &cluster,
        &arguments.nodes,
        &arguments.bind,
        arguments.listen,
        firewall.as_ref().map(|one| one as &dyn Gate),
    )?;
    Ok((bound, firewall))
}
