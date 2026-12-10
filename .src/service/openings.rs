//! `--openings`: each opening of the firewall the cluster's file names, as
//! the node's machine's own rule, one line each, `<inbound|outbound>
//! <port>/<tcp|udp> <far end>` (ADR-0028, amendment 2026-12-08: the
//! firewall's file is the one source for the enforcement on processes, the
//! machines' own firewall rules and the Firewall & Proxy Report's declared rows). It
//! is asked on the machine deploying the environment, where the cluster's
//! file and the firewall's beside it are, never on a node, which holds
//! neither: the environment templates write what it prints beside the
//! node's slice, and the node's Opening step restricts its rules by it.
//!
//! Each opening of the node is said at the port its Location is bound at,
//! bound as `--slice` binds it (`slice::bound`): a Receive Location that
//! listens inbound, over what it listens over (`listening::listens`); one
//! that fetches from its far end, and each Send Port, outbound to the far
//! end's port over TCP, as every far end serves over the SSH File Transfer
//! Protocol. An opening of a port says that port. An opening whose Location
//! is bound at no port, a folder, is said by none: nothing on the machine
//! stands between. That the file and the cluster's agree is
//! `Firewall::agrees`, which the System Tests and the estate's tests ask.

use std::process::ExitCode;

use xmip_audit::program_audit::ProgramAudit;
use xmip_configure::XmipConfigurationDocument;
use xmip_configure::placed::{Placed, Placement};
use xmip_firewall::{Direction, Firewall, Opening, Place};
use xmip_runtime::linked::LinkedTransport;
use xmip_runtime::registration::REFUSED;
use xmip_transport::Carrier;

use crate::arguments::Arguments;
use crate::audit;
use crate::listening::{listens, port_of};

/// Print the openings, or refuse in words.
pub fn print(audit: &ProgramAudit, arguments: &Arguments) -> ExitCode {
    match opened(arguments) {
        Ok(lines) => {
            for line in lines {
                println!("{line}");
            }
            ExitCode::SUCCESS
        }
        Err(problem) => {
            audit::fail(audit, "openings", &format!("xmip-service: {problem}"));
            ExitCode::from(REFUSED)
        }
    }
}

/// The node's openings, a line each, its Locations bound as `--slice`
/// binds them; none where the cluster's file names no firewall.
fn opened(arguments: &Arguments) -> Result<Vec<String>, String> {
    let node = arguments
        .node
        .as_deref()
        .ok_or("--openings needs --node, the node whose openings it prints")?;
    let (cluster, firewall) = crate::slice::bound(arguments)?;
    let Some(firewall) = firewall else {
        return Ok(Vec::new());
    };
    // Sliced as `--slice` slices it, the cluster named where the file names
    // none, and read as the node reads it.
    let sliced = match arguments.cluster.as_deref() {
        Some(name) => xmip_configure::slice_named(&cluster, node, name)?,
        None => xmip_configure::slice(&cluster, node)?,
    };
    let document = xmip_configure::parse_toml(&sliced)?;
    Ok(rules(&document, &firewall, &crate::built::transports()))
}

/// Each opening of `firewall` the node `document` configures meets, as its
/// machine's rule, once each, in the firewall's order.
fn rules(
    document: &XmipConfigurationDocument,
    firewall: &Firewall,
    linked: &[LinkedTransport],
) -> Vec<String> {
    let node = document.service.node_name.as_str();
    let mut said: Vec<String> = Vec::new();
    for opening in firewall.openings().iter().filter(|one| one.node() == node) {
        if let Some(line) = rule(document, opening, linked)
            && !said.contains(&line)
        {
            said.push(line);
        }
    }
    said
}

/// `opening` as its node's machine's rule: none where its Location is not
/// bound on the node at a port.
fn rule(
    document: &XmipConfigurationDocument,
    opening: &Opening,
    linked: &[LinkedTransport],
) -> Option<String> {
    let far_end = opening.far_end();
    let path = match &opening.place {
        Place::Port(port) => {
            let carrier = if opening.protocol.eq_ignore_ascii_case("udp") {
                Carrier::Udp
            } else {
                Carrier::Tcp
            };
            return Some(format!(
                "{} {port}/{carrier} {far_end}",
                opening.direction.word()
            ));
        }
        Place::Path(path) => path,
    };
    let node = document.service.node_name.as_str();
    let placed = match opening.direction {
        Direction::Inbound => Placed::Receive,
        Direction::Outbound => Placed::Send,
    };
    let location = document
        .applications
        .iter()
        .flat_map(|application| match placed {
            Placed::Receive => &application.receive_locations,
            _ => &application.send_ports,
        })
        .filter(|bound| bound.node == node)
        .map(|bound| &bound.location)
        .find(|location| folded(placed, &location.name, node) == *path)?;
    let port = port_of(&location.address)?;
    let listening = if placed == Placed::Receive {
        listens(linked, location)
    } else {
        None
    };
    Some(match listening {
        Some(carrier) => format!("inbound {port}/{carrier} {far_end}"),
        None => format!("outbound {port}/tcp {far_end}"),
    })
}

/// The Location `name`'s path, as placement folds it (`Placement::folded`).
fn folded(placed: Placed, name: &str, node: &str) -> String {
    let placement = Placement {
        placed,
        application: String::new(),
        name: name.to_string(),
        node: node.to_string(),
        port: None,
    };
    placement.folded()
}

#[cfg(test)]
mod tests {
    use std::path::{Path, PathBuf};

    use xmip_file::temporary::Folder;

    use super::*;

    /// The cluster's file and, where `firewall`, the firewall it names,
    /// written into `folder`: one Receive Location behind Party-A's opening
    /// on the receiving node, one Send Port behind it on the sending one.
    fn written(folder: &Path, firewall: bool) -> (PathBuf, String, String) {
        let cluster = xmip_configure::fixture::test_cluster();
        let receiving = cluster.with_role("receiving").name.clone();
        let sending = cluster.with_role("sending").name.clone();
        let named = if firewall {
            "[environment]\nfirewall = \"firewall.toml\"\n"
        } else {
            ""
        };
        let file = format!(
            "[nodes.{receiving}]\nroles = \"receiving\"\ncapabilities = [\"firewall-party-a\"]\n\
             [nodes.{sending}]\nroles = \"sending\"\ncapabilities = [\"firewall-party-a\"]\n\
             [[xmip_applications]]\nname = \"Orders\"\n\
             [[xmip_applications.receive_ports]]\nname = \"In\"\n\
             [[xmip_applications.receive_locations]]\nname = \"From A\"\nreceive_port = \"In\"\n\
             depth = \"light\"\nrequires = [\"firewall-party-a\"]\n\
             [[xmip_applications.send_ports]]\nname = \"To A\"\n\
             requires = [\"firewall-party-a\"]\n{named}"
        );
        let openings = format!(
            "[[openings]]\ncapability = \"firewall-party-a\"\ndirection = \"inbound\"\n\
             from = \"sender-a\"\nto = \"{receiving}\"\nprotocol = \"http\"\npath = \"from-a\"\n\n\
             [[openings]]\ncapability = \"firewall-party-a\"\ndirection = \"outbound\"\n\
             from = \"{sending}\"\nto = \"receiver-a\"\nprotocol = \"sftp\"\npath = \"to-a\"\n\n\
             [[openings]]\ncapability = \"firewall-party-a\"\ndirection = \"inbound\"\n\
             from = \"sender-a\"\nto = \"{receiving}\"\nprotocol = \"udp\"\nport = 5140\n"
        );
        let path = folder.join("cluster.xmip");
        std::fs::write(&path, file).expect("the cluster's file");
        std::fs::write(folder.join("firewall.toml"), openings).expect("the firewall");
        (path, receiving, sending)
    }

    fn asked(path: &Path, node: &str, more: &[&str]) -> Arguments {
        let mut line = vec![
            "--configuration".to_string(),
            path.display().to_string(),
            "--node".to_string(),
            node.to_string(),
        ];
        line.extend(more.iter().map(ToString::to_string));
        line.push("--openings".to_string());
        Arguments::parse(line.into_iter()).expect("reads")
    }

    /// Bound as the environment binds it, each node is told its openings at
    /// the ports its Locations are bound at: the receiving node's listening
    /// port inbound from the sender, the sending node's far end's port
    /// outbound, and an opening of a port as it names it.
    #[test]
    fn each_opening_is_said_at_the_port_its_location_is_bound_at() {
        let folder = Folder::new("service-openings");
        let (path, receiving, sending) = written(&folder, true);
        let nodes = format!("{receiving},{sending}");
        let bind = [
            "--cluster",
            "openings",
            "--bind",
            "receiver-b,receiver-a",
            "--listen",
            "--nodes",
            &nodes,
        ];
        assert_eq!(
            opened(&asked(&path, &receiving, &bind)).expect("opened"),
            ["inbound 7480/tcp sender-a", "inbound 5140/udp sender-a"]
        );
        assert_eq!(
            opened(&asked(&path, &sending, &bind)).expect("opened"),
            ["outbound 7422/tcp receiver-a"],
            "the receiver its opening names, not the first of its turn"
        );
    }

    /// A cluster's file naming no firewall opens nothing of its own; one
    /// naming a firewall not beside it is refused in words.
    #[test]
    fn no_firewall_says_nothing_and_a_missing_one_is_refused() {
        let folder = Folder::new("service-openings-none");
        let (path, receiving, _) = written(&folder, false);
        assert_eq!(
            opened(&asked(&path, &receiving, &[])).expect("opened"),
            Vec::<String>::new()
        );
        let (path, receiving, _) = written(&folder, true);
        std::fs::remove_file(folder.join("firewall.toml")).expect("removed");
        let refused = opened(&asked(&path, &receiving, &[])).expect_err("refused");
        assert!(
            refused.contains("firewall.toml could not be read"),
            "{refused}"
        );
    }
}
