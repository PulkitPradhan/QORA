use std::env;
use std::ffi::OsStr;
use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};

use serde::Serialize;

const SCHEMA_VERSION: u32 = 1;

struct Provider {
    id: &'static str,
    name: &'static str,
    executables: &'static [&'static str],
}

const PROVIDERS: &[Provider] = &[
    Provider {
        id: "codex",
        name: "Codex",
        executables: &["codex"],
    },
    Provider {
        id: "claude",
        name: "Claude Code",
        executables: &["claude"],
    },
    Provider {
        id: "antigravity",
        name: "Antigravity",
        executables: &["agy", "antigravity"],
    },
    Provider {
        id: "gemini",
        name: "Gemini CLI",
        executables: &["gemini"],
    },
    Provider {
        id: "copilot",
        name: "GitHub Copilot",
        executables: &["copilot"],
    },
    Provider {
        id: "cursor",
        name: "Cursor",
        executables: &["cursor-agent", "cursor"],
    },
    Provider {
        id: "opencode",
        name: "OpenCode",
        executables: &["opencode"],
    },
    Provider {
        id: "openrouter",
        name: "OpenRouter",
        executables: &[],
    },
    Provider {
        id: "ollama",
        name: "Ollama",
        executables: &["ollama"],
    },
];

#[derive(Debug, Serialize)]
pub struct Snapshot {
    version: u32,
    agents: Vec<Agent>,
}

#[derive(Debug, Serialize)]
struct Agent {
    id: &'static str,
    name: &'static str,
    installation: Installation,
    quota: Quota,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "snake_case")]
enum Installation {
    Detected,
    NotFound,
    NotApplicable,
}

#[derive(Debug, Serialize)]
#[serde(rename_all = "snake_case")]
enum Quota {
    Unavailable,
}

/// Reports tools in absolute PATH directories without launching them.
pub fn discover(path: Option<&OsStr>) -> Snapshot {
    let directories: Vec<PathBuf> = path
        .into_iter()
        .flat_map(env::split_paths)
        .filter(|directory| directory.is_absolute())
        .collect();
    let agents = PROVIDERS
        .iter()
        .map(|provider| {
            let installation = if provider.executables.is_empty() {
                Installation::NotApplicable
            } else if directories.iter().any(|directory| {
                provider
                    .executables
                    .iter()
                    .any(|name| has_execute_bits(&directory.join(name)))
            }) {
                Installation::Detected
            } else {
                Installation::NotFound
            };
            Agent {
                id: provider.id,
                name: provider.name,
                installation,
                quota: Quota::Unavailable,
            }
        })
        .collect();
    Snapshot {
        version: SCHEMA_VERSION,
        agents,
    }
}

fn has_execute_bits(path: &Path) -> bool {
    path.metadata()
        .is_ok_and(|metadata| metadata.is_file() && metadata.permissions().mode() & 0o111 != 0)
}
