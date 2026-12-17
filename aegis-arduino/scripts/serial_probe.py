#!/usr/bin/env python3
"""One-shot serial probe: send commands, capture what came back, no port hardcoded.

Usage:
  python serial_probe.py --list
  python serial_probe.py --port COM7 --cmd "info" --cmd "free" --wait 1.5
  python serial_probe.py --port COM7 --listen 5
  python serial_probe.py --self-test

Exit codes: 0 ok, 2 no port/pyserial, 3 open failed.
"""
import argparse
import sys
import time


def list_ports():
    try:
        from serial.tools import list_ports as lp
    except ImportError:
        print("pyserial missing: pip install pyserial", file=sys.stderr)
        return 2
    found = list(lp.comports())
    for p in found:
        print(f"{p.device}\t{p.description}")
    if not found:
        print("(no serial ports visible)")
    return 0 if found else 2


def probe(port, baud, commands, wait, listen, show_hex):
    try:
        import serial
    except ImportError:
        print("pyserial missing: pip install pyserial", file=sys.stderr)
        return 2
    try:
        ser = serial.Serial(port, baud, timeout=0.1)
    except Exception as exc:  # port busy, wrong name, driver
        print(f"open {port} failed: {exc}", file=sys.stderr)
        return 3

    buf = bytearray()
    try:
        if listen:
            end = time.time() + listen
            while time.time() < end:
                buf += ser.read(ser.in_waiting or 1)
        for cmd in commands:
            ser.write(cmd.encode() + b"\r\n")
            ser.flush()
            end = time.time() + wait
            while time.time() < end:
                buf += ser.read(ser.in_waiting or 1)
    finally:
        ser.close()

    if show_hex:
        print(buf.hex(" "))
    else:
        print(buf.decode(errors="replace"))
    return 0 if buf else 4


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--port", help="serial device, e.g. COM7 or /dev/ttyACM0")
    ap.add_argument("--baud", type=int, default=115200)
    ap.add_argument("--cmd", action="append", default=[], help="command to send (repeatable)")
    ap.add_argument("--wait", type=float, default=1.5, help="seconds to read after each command")
    ap.add_argument("--listen", type=float, default=0, help="seconds to only listen before sending")
    ap.add_argument("--hex", action="store_true", dest="show_hex")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--self-test", action="store_true")
    args = ap.parse_args()

    if args.self_test:
        return list_ports()
    if args.list:
        return list_ports()
    if not args.port:
        ap.error("--port is required (or use --list)")
    if not args.cmd and not args.listen:
        ap.error("nothing to do: give --cmd or --listen")
    return probe(args.port, args.baud, args.cmd, args.wait, args.listen, args.show_hex)


if __name__ == "__main__":
    sys.exit(main())
