#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

command -v qemu-system-x86_64 >/dev/null 2>&1 || {
    echo "[FAIL] qemu-system-x86_64 not found on PATH" >&2
    exit 1
}

make iso

TMPDIR="$(mktemp -d)"
LOG="$TMPDIR/serial.log"
QERR="$TMPDIR/qemu.err"
QMP="$TMPDIR/qmp.sock"
QPID=""

cleanup() {
    if [ -n "$QPID" ] && kill -0 "$QPID" 2>/dev/null; then
        kill "$QPID" 2>/dev/null || true
        wait "$QPID" 2>/dev/null || true
    fi
    rm -rf "$TMPDIR"
}
trap cleanup EXIT

qemu-system-x86_64 -cdrom rbos.iso -serial "file:$LOG" -display none -no-reboot \
    -device qemu-xhci,id=xhci0 \
    -device usb-mouse \
    -device usb-tablet \
    -qmp "unix:$QMP,server=on,wait=on" >"$QERR" 2>&1 </dev/null &
QPID=$!

python3 - "$QMP" "$LOG" <<'PY'
import json
import socket
import sys
import time

path = sys.argv[1]
log_path = sys.argv[2]
sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
sock.settimeout(15.0)
for _ in range(50):
    try:
        sock.connect(path)
        break
    except OSError:
        time.sleep(0.05)
else:
    raise SystemExit("unable to connect to QMP socket")

buffer = b""


def read_message():
    global buffer
    while b"\n" not in buffer:
        chunk = sock.recv(4096)
        if not chunk:
            raise SystemExit("QMP connection closed")
        buffer += chunk
    line, buffer = buffer.split(b"\n", 1)
    return json.loads(line.decode("utf-8"))


def read_reply():
    while True:
        message = read_message()
        if "return" in message or "error" in message:
            return message


read_message()
sock.sendall((json.dumps({"execute": "qmp_capabilities"}) + "\r\n").encode())
reply = read_reply()
if "error" in reply:
    raise SystemExit(reply)

for _ in range(1200):
    with open(log_path, "r", errors="replace") as serial:
        if "RBOS_L4_USB_HID_DRIVER_OK" in serial.read():
            break
    time.sleep(0.05)
else:
    raise SystemExit("USB xHCI HID driver did not initialize")

relative = {
    "execute": "input-send-event",
    "arguments": {
        "events": [
            {"type": "rel", "data": {"axis": "x", "value": 37}},
            {"type": "rel", "data": {"axis": "y", "value": -23}},
            {"type": "btn", "data": {"down": True, "button": "left"}},
            {"type": "btn", "data": {"down": False, "button": "left"}},
        ]
    },
}
sock.sendall((json.dumps(relative) + "\r\n").encode())
if "error" in read_reply():
    raise SystemExit("relative HID event injection failed")

time.sleep(0.3)

absolute = {
    "execute": "input-send-event",
    "arguments": {
        "events": [
            {"type": "abs", "data": {"axis": "x", "value": 12345}},
            {"type": "abs", "data": {"axis": "y", "value": 23456}},
        ]
    },
}
sock.sendall((json.dumps(absolute) + "\r\n").encode())
if "error" in read_reply():
    raise SystemExit("absolute HID event injection failed")
sock.close()
PY

for _ in $(seq 1 600); do
    if grep -q 'RBOS_L4_USB_HID_LIVE_OK' "$LOG" 2>/dev/null; then
        break
    fi
    if ! kill -0 "$QPID" 2>/dev/null; then
        break
    fi
    sleep 0.05
done

set +e
for _ in $(seq 1 900); do
    if ! kill -0 "$QPID" 2>/dev/null; then
        break
    fi
    sleep 0.05
done
if kill -0 "$QPID" 2>/dev/null; then
    echo "[FAIL] QEMU did not power off after the USB HID test" >&2
    cat "$LOG" >&2
    exit 1
fi
wait "$QPID"
QEMU_RC=$?
set -e
QPID=""

check_marker() {
    if ! grep -qF "$1" "$LOG"; then
        echo "[FAIL] $2" >&2
        cat "$LOG" >&2
        exit 1
    fi
}

check_marker 'RBOS_L4_USB_HID_DRIVER_OK' 'USB xHCI HID driver did not initialize'
check_marker 'RBOS_L4_USB_HID_FIELDS_OK' 'USB HID report descriptor field self-test failed'
check_marker 'RBOS_L4_USB_HID_DECODE_OK' 'USB HID report descriptor decoder self-test failed'
check_marker 'RBOS_L4_USB_HID_LIVE_OK' 'no live USB HID event reached the driver'
check_marker 'RBOS_L4_USB_HID_REPORT' 'USB HID interrupt transfer did not deliver a report'
check_marker 'RBOS_L4_USB_HID_EVENT' 'USB HID report did not decode into an input event'
check_marker 'RBOS_L4_BOOT_OK' 'Layer 4 boot marker missing'

if grep -Eq 'RBOS_L4_USB_HID_(FAIL|FIELDS_FAIL|DECODE_FAIL|LIVE_ABSENT)' "$LOG"; then
    echo "[FAIL] USB HID driver reported a failure" >&2
    cat "$LOG" >&2
    exit 1
fi

if ! grep -Eq 'RBOS_L4_USB_HID_OK .*DEVICES=2 .*MICE=1 .*TABLETS=1' "$LOG"; then
    echo "[FAIL] USB HID driver did not enumerate both the mouse and tablet" >&2
    cat "$LOG" >&2
    exit 1
fi

if [ "$QEMU_RC" -ne 0 ]; then
    echo "[FAIL] QEMU exited with status $QEMU_RC (expected clean ACPI poweroff)" >&2
    cat "$LOG" >&2
    exit 1
fi

echo "[PASS] usb-hid-mouse: xHCI enumeration, HID report decoding and live mouse/tablet events verified in headless QEMU"
