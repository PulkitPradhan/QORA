#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
if [[ ! -x "$root/scripts/shell" ]]; then
    echo "Missing executable shell launcher" >&2
    exit 1
fi
"$root/scripts/shell" --help | grep -q 'restart'
if "$root/scripts/shell" invalid-operation >/dev/null 2>&1; then
    echo "Invalid operation was accepted" >&2
    exit 1
fi
