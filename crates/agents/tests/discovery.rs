use std::fs;
use std::os::unix::fs::{PermissionsExt, symlink};
use std::path::{Path, PathBuf};
use std::process::Command;
use std::sync::atomic::{AtomicUsize, Ordering};

use serde_json::Value;

struct Fixture(PathBuf);

impl Fixture {
    fn new() -> Self {
        static NEXT_ID: AtomicUsize = AtomicUsize::new(0);
        let id = NEXT_ID.fetch_add(1, Ordering::Relaxed);
        let path = std::env::temp_dir().join(format!("shell-agents-{}-{id}", std::process::id()));
        fs::create_dir(&path).unwrap();
        Self(path)
    }

    fn file(&self, name: &str, mode: u32) -> PathBuf {
        let path = self.0.join(name);
        fs::write(&path, "#!/bin/sh\nprintf called > executed\n").unwrap();
        fs::set_permissions(&path, fs::Permissions::from_mode(mode)).unwrap();
        path
    }
}

impl Drop for Fixture {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

fn discover(directory: &Path) -> Value {
    let output = Command::new(env!("CARGO_BIN_EXE_shell-agents"))
        .arg("discover")
        .env("PATH", directory)
        .current_dir(directory)
        .output()
        .unwrap();
    assert!(output.status.success(), "{:?}", output);
    serde_json::from_slice(&output.stdout).unwrap()
}

fn agent<'a>(snapshot: &'a Value, id: &str) -> &'a Value {
    snapshot["agents"]
        .as_array()
        .unwrap()
        .iter()
        .find(|entry| entry["id"] == id)
        .unwrap_or_else(|| panic!("missing discovery record for {id}"))
}

#[test]
fn executable_detection_does_not_run_the_agent() {
    let fixture = Fixture::new();
    fixture.file("codex", 0o700);

    let snapshot = discover(&fixture.0);

    assert_eq!(snapshot["version"], 1);
    assert_eq!(agent(&snapshot, "codex")["installation"], "detected");
    assert_eq!(agent(&snapshot, "codex")["quota"], "unavailable");
    assert!(!fixture.0.join("executed").exists());
}

#[test]
fn non_executable_files_and_directories_do_not_count() {
    let fixture = Fixture::new();
    fixture.file("codex", 0o600);
    fs::create_dir(fixture.0.join("claude")).unwrap();

    let snapshot = discover(&fixture.0);

    assert_eq!(agent(&snapshot, "codex")["installation"], "not_found");
    assert_eq!(agent(&snapshot, "claude")["installation"], "not_found");
}

#[test]
fn executable_symlink_aliases_are_supported() {
    let fixture = Fixture::new();
    symlink(fixture.file("app", 0o700), fixture.0.join("cursor")).unwrap();
    symlink(fixture.0.join("missing"), fixture.0.join("gemini")).unwrap();

    let snapshot = discover(&fixture.0);

    assert_eq!(agent(&snapshot, "cursor")["installation"], "detected");
    assert_eq!(agent(&snapshot, "gemini")["installation"], "not_found");
}

#[test]
fn remote_providers_have_no_executable_requirement() {
    let fixture = Fixture::new();
    let snapshot = discover(&fixture.0);

    let openrouter = agent(&snapshot, "openrouter");
    assert_eq!(openrouter["installation"], "not_applicable");
    assert_eq!(openrouter["quota"], "unavailable");
}

#[test]
fn rejects_unknown_subcommands() {
    let output = Command::new(env!("CARGO_BIN_EXE_shell-agents"))
        .arg("collect")
        .output()
        .unwrap();
    assert!(!output.status.success());
    assert!(output.stdout.is_empty());
}
