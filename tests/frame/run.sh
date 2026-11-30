#!/usr/bin/env bash
set -euo pipefail

test_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo=$(cd -- "$test_dir/../.." && pwd)
if [[ ${1:-} != --nested ]]; then
    exec "$repo/scripts/nested" "$test_dir/run.sh" --nested
fi

fixture="$XDG_RUNTIME_DIR/frame-test"
mkdir -p "$fixture/surfaces"
cp "$test_dir/shell.qml" "$fixture/shell.qml"
cp "$repo/ui/surfaces/DesktopFrame.qml" "$fixture/surfaces/DesktopFrame.qml"

log="$fixture/wayland.log"
WAYLAND_DEBUG=client qs --no-color -p "$fixture/shell.qml" > "$log" 2>&1 &
shell_pid=$!
cleanup() {
    kill "$shell_pid" 2>/dev/null || true
    wait "$shell_pid" 2>/dev/null || true
}
trap cleanup EXIT

for ((i=0; i<40; i++)); do
    if hyprctl layers | grep -q 'namespace: qora-frame'; then
        pixels=$(grim - | magick - -format '%[hex:p{2,2}] %[hex:p{150,2}] %[hex:p{15,15}] %[hex:p{150,150}]' info:)
        read -r corner edge arc desktop <<< "$pixels"
        if [[ $corner == 23A468 && $edge == 23A468 && $desktop == 263440 &&
              $arc != "$edge" && $arc != "$desktop" ]]; then
            break
        fi
    fi
    sleep 0.1
done
if ((i == 40)); then
    echo "Frame pixels did not show a rounded, antialiased opening: ${pixels:-no capture}" >&2
    tail -20 "$log" >&2
    exit 1
fi

# Identify the frame by its layer-shell namespace, then inspect the region
# attached to that surface in the actual client-to-compositor exchange.
awk '
    /get_layer_surface.*"qora-frame"/ {
        split($0, fields, /[(), ]+/)
        for (i = 1; i <= length(fields); i++) {
            if (fields[i] ~ /^zwlr_layer_surface_v1#/) layer = fields[i]
            if (fields[i] ~ /^wl_surface#/) surface = fields[i]
        }
    }
    /create_region/ {
        split($0, fields, /[() ]+/)
        for (i = 1; i <= length(fields); i++)
            if (fields[i] ~ /^wl_region#/) empty[fields[i]] = 1
    }
    /wl_region#[0-9]+\.(add|subtract)/ {
        if (match($0, /wl_region#[0-9]+/))
            empty[substr($0, RSTART, RLENGTH)] = 0
    }
    layer && index($0, layer ".set_exclusive_zone(-1)") { ignoresReservations = 1 }
    surface && index($0, surface ".set_input_region(") {
        if (match($0, /wl_region#[0-9]+/))
            passesInput = empty[substr($0, RSTART, RLENGTH)]
    }
    END { exit !(ignoresReservations && passesInput) }
' "$log"

echo "Verified frame pixels, empty input region and exclusive-zone mode on nested Hyprland."
