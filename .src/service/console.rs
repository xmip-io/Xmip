//! The stop that arrives as a signal: Ctrl+C in a console on every platform
//! (and Ctrl+Break on Windows), SIGTERM and SIGHUP on Linux and macOS — the
//! way systemd and launchd stop a service — and, for a node a test started,
//! the end of its input. Each is the same drain.

use std::process::ExitCode;
use std::sync::mpsc;

use audit::program_audit::ProgramAudit;
use node::Purpose;
use runtime::registration::readiness;

use crate::arguments::{Arguments, Mode};
use crate::run::{self, StoppedBy, Told};
use crate::self_audit;

/// Run the node until a signal stops it.
pub(crate) fn run(program: &str, audit: &ProgramAudit, arguments: &Arguments) -> ExitCode {
    let by: StoppedBy = if arguments.mode == Mode::Console {
        "the console"
    } else {
        "the service manager"
    };
    let (tell, told) = mpsc::channel();
    // Taken before the node starts, so a stop during the start is not lost:
    // it waits in the channel and the node drains as soon as it serves.
    let stop = tell.clone();
    if let Err(error) = ctrlc::set_handler(move || {
        #[expect(
            clippy::let_underscore_must_use,
            reason = "a stop told after the node stopped listening finds it ending already"
        )]
        let _ = stop.send(Told::Stop(by));
    }) {
        self_audit::fail(
            audit,
            "start",
            &format!("{program}: cannot take the stop signal: {error}"),
        );
        return ExitCode::from(runtime::registration::REFUSED);
    }
    if arguments.mode == Mode::Console {
        println!("{program}: Ctrl+C stops the node");
    }
    // A test's rig, which has no console of its own to press Ctrl+Break
    // in, stops the node it started by ending its input: the same drain.
    if arguments.mode == Mode::Console && arguments.purpose == Purpose::Test {
        let ended = tell.clone();
        std::thread::spawn(move || {
            #[expect(
                clippy::let_underscore_must_use,
                reason = "input read to its end or failing ends the node the same"
            )]
            let _ = std::io::copy(&mut std::io::stdin().lock(), &mut std::io::sink());
            #[expect(
                clippy::let_underscore_must_use,
                reason = "a stop told after the node stopped listening finds it ending already"
            )]
            let _ = ended.send(Told::Stop("its input ending"));
        });
        println!("{program}: the end of its input stops the node, as its test ends it");
    }

    run::serve(
        program,
        audit,
        arguments,
        (&tell, &told),
        readiness::ready,
        readiness::stopping,
    )
    .code()
}
