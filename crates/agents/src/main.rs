use std::env;
use std::io::{self, Write};
use std::process::ExitCode;

fn main() -> ExitCode {
    let mut args = env::args_os().skip(1);
    if args.next().as_deref() != Some("discover".as_ref()) || args.next().is_some() {
        eprintln!("Usage: shell-agents discover");
        return ExitCode::from(2);
    }

    let path = env::var_os("PATH");
    let snapshot = shell_agents::discover(path.as_deref());
    match write_snapshot(io::stdout().lock(), &snapshot) {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) if error.kind() == io::ErrorKind::BrokenPipe => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("Could not write agent discovery snapshot: {error}");
            ExitCode::FAILURE
        }
    }
}

fn write_snapshot(mut output: impl Write, snapshot: &shell_agents::Snapshot) -> io::Result<()> {
    serde_json::to_writer(&mut output, snapshot)?;
    writeln!(output)
}
