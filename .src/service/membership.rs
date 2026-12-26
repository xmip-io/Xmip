//! The node's membership, who holds which role on it (ADR-0009, amendment
//! 2026-12-26), as a deployment places it beside the programs:
//!
//! ```text
//! <root>/membership/directory.toml   the directory, the snapshot, the checkpoint
//! <root>/membership/approved.toml    the snapshot the administrator approved
//! ```
//!
//! `--install` puts the first approved snapshot in place, makes both folders
//! the administrators' to write, and tells the service where they are, in
//! its environment. `--membership <directory.toml>` puts a later one in
//! place while the node runs, which reads it at the next call. With
//! `--clock-corrected` it sets the time the checkpoint recorded back to the
//! host's clock, which was ahead and is right now. Where no
//! `directory.toml` is placed nothing is done, and the node grants no person
//! a role until an administrator provisions it.

use std::path::{Path, PathBuf};
use std::process::ExitCode;

use audit::program_audit::ProgramAudit;
use configure::directory::host::{Host, Provisioned};
use runtime::registration::REFUSED;
use xcore::ExecutionPhase;

use crate::account::{Access, Given};
use crate::arguments::Arguments;
use crate::self_audit;

/// The folder under the installed root a deployment places both files in.
const FOLDER: &str = "membership";
const SETTINGS: &str = "directory.toml";
const APPROVED: &str = "approved.toml";

/// `--membership`: put the approved snapshot beside the settings in place, or
/// with `--clock-corrected` the checkpoint's time back.
pub(crate) fn print(audit: &ProgramAudit, arguments: &Arguments) -> ExitCode {
    let settings = PathBuf::from(arguments.membership.as_deref().unwrap_or_default());
    if arguments.clock_corrected {
        return corrected(audit, &settings);
    }
    match Host::read(&settings).and_then(|host| placed(&host, &settings)) {
        Ok(Provisioned { digest, changed }) => {
            let said = if changed { "installed" } else { "unchanged" };
            println!("OK: membership {digest} {said}");
            let what = [("sha256", digest.as_str()), ("said", said)];
            self_audit::record(audit, "membership", ExecutionPhase::Finished, &what);
            ExitCode::SUCCESS
        }
        Err(problem) => {
            self_audit::fail(audit, "membership", &format!("xmip-service: {problem}"));
            ExitCode::from(REFUSED)
        }
    }
}

/// An administrator's word that the host's clock is right again, recorded
/// with how far ahead it was.
fn corrected(audit: &ProgramAudit, settings: &Path) -> ExitCode {
    const ACTION: &str = "membership clock";
    match Host::read(settings).and_then(|host| host.correct_clock()) {
        Ok(seconds) => {
            if seconds == 0 {
                println!("OK: the recorded time was not ahead of the clock, nothing changed");
            } else {
                println!("OK: the recorded time was {seconds} seconds ahead, set to the clock");
            }
            let seconds = seconds.to_string();
            let what = [("seconds_ahead", seconds.as_str())];
            self_audit::record(audit, ACTION, ExecutionPhase::Finished, &what);
            ExitCode::SUCCESS
        }
        Err(problem) => {
            self_audit::fail(audit, ACTION, &format!("xmip-service: {problem}"));
            ExitCode::from(REFUSED)
        }
    }
}

/// The membership settings placed under the installed `root`; none where a
/// deployment placed none.
///
/// # Errors
/// They do not read.
pub(crate) fn host(root: &Path) -> Result<Option<Host>, String> {
    let settings = root.join(FOLDER).join(SETTINGS);
    if !settings.exists() {
        return Ok(None);
    }
    Host::read(&settings)
        .map(Some)
        .map_err(|problem| format!("{}: {problem}", settings.display()))
}

/// The first snapshot in place, for a node that has none; one that has is
/// left as it is, for an upgrade is no change of membership.
///
/// # Errors
/// The approved snapshot is refused, or a folder is not made.
pub(crate) fn first(host: &Host, root: &Path) -> Result<(), String> {
    started(host, root, protect)
}

fn started(
    host: &Host,
    root: &Path,
    protect: impl Fn(&Path) -> Result<(), String>,
) -> Result<(), String> {
    for folder in folders(host) {
        std::fs::create_dir_all(&folder)
            .map_err(|error| format!("{}: {error}", folder.display()))?;
        protect(&folder)?;
    }
    if host.provisioned()? {
        return Ok(());
    }
    placed(host, &root.join(FOLDER).join(SETTINGS)).map(|_| ())
}

fn placed(host: &Host, settings: &Path) -> Result<Provisioned, String> {
    host.provision(&settings.with_file_name(APPROVED))
        .map_err(|problem| format!("membership refused: {problem}"))
}

/// What the node's account is given of it: the folders to read, and the
/// checkpoint alone to write.
pub(crate) fn given(host: &Host) -> Vec<Given> {
    let mut given: Vec<Given> = folders(host)
        .into_iter()
        .map(|folder| Given {
            folder,
            access: Access::Consults,
        })
        .collect();
    given.push(Given {
        folder: host.checkpoint.clone(),
        access: Access::Writes,
    });
    given
}

/// The snapshot's folder and the checkpoint's.
fn folders(host: &Host) -> Vec<PathBuf> {
    [&host.snapshot, &host.checkpoint]
        .into_iter()
        .filter_map(|file| file.parent().map(Path::to_path_buf))
        .collect()
}

/// `folder` the administrators' alone, before anything is granted in it.
#[cfg(windows)]
fn protect(folder: &Path) -> Result<(), String> {
    let arguments = [
        &folder.display().to_string(),
        "/inheritance:r",
        "/grant:r",
        "*S-1-5-18:(OI)(CI)F",
        "*S-1-5-32-544:(OI)(CI)F",
    ]
    .map(str::to_string);
    runtime::registration::apply::command("icacls.exe", &arguments, &[])
}

#[cfg(unix)]
fn protect(folder: &Path) -> Result<(), String> {
    use std::os::unix::fs::PermissionsExt;
    std::fs::set_permissions(folder, std::fs::Permissions::from_mode(0o750))
        .map_err(|error| format!("{}: {error}", folder.display()))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_node_is_given_its_first_membership_and_keeps_it_when_installed_again() {
        let root = file::temporary::Folder::new("service-membership");
        assert_eq!(host(&root), Ok(None), "none is placed");
        let folder = root.join(FOLDER);
        std::fs::create_dir_all(&folder).expect("folder");
        let snapshot = folder.join("members.toml");
        let checkpoint = root.join("checkpoint").join("membership.state");
        let settings = format!(
            "directory_id = 'one'\nsnapshot = '{}'\ncheckpoint = '{}'\n",
            snapshot.display(),
            checkpoint.display()
        );
        std::fs::write(folder.join(SETTINGS), settings).expect("settings");
        let approve = |issued: u8| {
            let text = format!(
                "directory_id = \"one\"\nissued = {issued}\nexpires = 4102444800\n\
                 bindings = []\nmembers = []\n"
            );
            std::fs::write(folder.join(APPROVED), &text).expect("approved");
            text
        };
        // The test's own account keeps its access, which an installer's needs not.
        let open = |_: &Path| Ok(());
        let held = approve(1);
        let host = host(&root).expect("reads").expect("placed");
        started(&host, &root, open).expect("first");
        approve(2);
        started(&host, &root, open).expect("an upgrade");
        assert_eq!(std::fs::read_to_string(&snapshot).expect("held"), held);

        let given = given(&host);
        let access: Vec<(PathBuf, Access)> = given
            .iter()
            .map(|one| (one.folder.clone(), one.access))
            .collect();
        assert_eq!(access[0], (folder, Access::Consults));
        assert_eq!(access[1], (root.join("checkpoint"), Access::Consults));
        assert_eq!(access[2], (checkpoint, Access::Writes));
    }

    /// The access rules Windows is asked for are ones it takes, on a folder
    /// and on one file, and the account reads the one and writes the other.
    #[cfg(windows)]
    #[test]
    fn windows_takes_the_access_a_node_is_given() {
        let root = file::temporary::Folder::new("service-membership-access");
        let account = runtime::plane::local::running_as().expect("an account");
        let folder = root.join(FOLDER);
        std::fs::create_dir_all(&folder).expect("folder");
        let state = folder.join("membership.state");
        std::fs::write(&state, "held").expect("state");
        protect(&folder).expect("protected");
        let given =
            [(&folder, Access::Consults), (&state, Access::Writes)].map(|(at, access)| Given {
                folder: at.clone(),
                access,
            });
        crate::account::give(&account, &given).expect("given");
        assert_eq!(std::fs::read_to_string(&state).expect("reads"), "held");
        std::fs::write(&state, "moved").expect("writes");
        let reset = [folder.display().to_string(), "/reset".into(), "/T".into()];
        runtime::registration::apply::command("icacls.exe", &reset, &[]).expect("reset");
    }
}
