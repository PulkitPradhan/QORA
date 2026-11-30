#!/usr/bin/env bash
set -euo pipefail

directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if [[ ${1:-} != --private-bus ]]; then
    exec "$directory/../../scripts/nested" "$directory/run.sh" --private-bus
fi

work=$(mktemp -d)
pid=
monitor_pid=
cleanup() {
    if [[ -n $monitor_pid ]]; then
        kill "$monitor_pid" 2>/dev/null || true
        wait "$monitor_pid" 2>/dev/null || true
    fi
    if [[ -n $pid ]]; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    fi
    if [[ $1 != 0 ]]; then
        cat "$work/log" >&2
    fi
    rm -rf -- "$work"
}
trap 'cleanup "$?"' EXIT

export QT_QPA_PLATFORM=wayland
mkdir -p "$work/config/surfaces" "$work/config/components"
cp "$directory/shell.qml" "$work/config/shell.qml"
cp "$directory/../../ui/surfaces/Notifications.qml" "$work/config/surfaces/"
cp "$directory/../../ui/components/NotificationCard.qml" "$work/config/components/"
cp "$directory/../../ui/components/ActionButton.qml" "$work/config/components/"
quickshell --path "$work/config/shell.qml" >"$work/log" 2>&1 &
pid=$!

dbus() {
    local method=$1
    shift
    gdbus call --session --dest org.freedesktop.Notifications \
        --object-path /org/freedesktop/Notifications \
        --method "org.freedesktop.Notifications.$method" "$@"
}

ready=false
for _ in {1..40}; do
    if dbus GetServerInformation >/dev/null 2>&1; then
        ready=true
        break
    fi
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.05
done
[[ $ready == true ]] || { echo "Notification server did not register" >&2; exit 1; }

ipc() {
    quickshell ipc --pid "$pid" call notification-test "$1"
}
expect() {
    local expected=$1 actual
    actual=$(ipc "$2")
    [[ $actual == "$expected" ]] || {
        printf 'Expected %s to return %s, got %s\n' "$2" "$expected" "$actual" >&2
        exit 1
    }
}
notify() {
    dbus Notify TestApp "$1" "" "$2" "Plain message" "[]" "$3" "$4"
}

reply=$(notify 0 "Original" "{}" 0)
[[ $reply =~ ^\(uint32\ ([0-9]+),\)$ ]]
id=${BASH_REMATCH[1]}
expect 1 unread
expect 1 banners
[[ $(notify "$id" "Replacement" "{}" 0) == "$reply" ]]
expect 1 unread
expect 1 banners
expect Replacement newestBanner
dbus CloseNotification "$id" >/dev/null
expect 0 banners

notify 0 "Expiring" "{}" 250 >/dev/null
expect 1 banners
sleep 0.6
expect 0 banners
expect 2 unread
expect 2 historySize

stdbuf -oL gdbus monitor --session --dest org.freedesktop.Notifications \
    --object-path /org/freedesktop/Notifications >"$work/signals" &
monitor_pid=$!
for _ in {1..40}; do
    if rg -q 'is owned' "$work/signals"; then break; fi
    sleep 0.05
done
rg -q 'is owned' "$work/signals"
reply=$(dbus Notify TestApp 0 "" "Action test" "" "['open', 'Open']" '{}' 0)
[[ $reply =~ ^\(uint32\ ([0-9]+),\)$ ]]
id=${BASH_REMATCH[1]}
ipc invokeFirst >/dev/null
for _ in {1..40}; do
    if rg -q "ActionInvoked \(uint32 $id, 'open'\)" "$work/signals"; then break; fi
    sleep 0.05
done
rg -q "ActionInvoked \(uint32 $id, 'open'\)" "$work/signals"
expect 0 banners

for i in {1..7}; do
    notify 0 "Burst $i" "{}" 0 >/dev/null
done
expect 3 banners
ipc mute >/dev/null
expect 0 banners
notify 0 "Critical alert" "{'urgency': <byte 2>}" 0 >/dev/null
expect 1 banners
ipc toggleCenter >/dev/null
expect 0 unread
expect 0 banners

if rg 'QML .*Error|TypeError|ReferenceError|Binding loop|Unable to assign' "$work/log"; then
    exit 1
fi
echo "Notification delivery, replacement, closure, expiry, stacking, actions, DND and center passed"
