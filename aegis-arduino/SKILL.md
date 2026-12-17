---
name: aegis-arduino
description: Portable entrypoint for Arduino and embedded firmware work - AVR, ESP32/ESP32-S3/C3/C6, ESP8266, RP2040, STM32, Teensy - through PlatformIO, Arduino CLI, Arduino IDE, ESP-IDF or vendor toolchains. Use when a task involves sketches, boards, pins, wiring, power, sensors, buses (I2C/SPI/UART), flash or partition layout, upload and boot failures, serial debugging, coredumps and panics, heap/PSRAM/DMA limits, BLE/WiFi/radio modules, OTA, or shipping firmware.
version: 1.1.0
author: aegisCode
metadata: {triggers: "arduino, esp32, esp32-s3, esp32c3, esp8266, avr, atmega, rp2040, stm32, teensy, platformio, pio, arduino-cli, arduino ide, sketch, ino, fqbn, esptool, flash, partition, ota, bootloader, baud, serial monitor, i2c, spi, uart, gpio, pinout, psram, dma, heap, nimble, ble, wifi, nrf24, cc1101, pn532, firmware, gömülü, mikrodenetleyici, kart, pano, lehim, kablolama"}
---

# aegis-arduino — Embedded Firmware Entrypoint

One portable router for every Arduino-class task. It exists for three reasons:
the same board/port/toolchain question gets asked in every session, the toolchain on
disk is **not** the default one an agent assumes, and a firmware claim that was never
measured is a lie with a build log attached.

Read the routing table, load **one** reference for depth, then act.

---

## 0. Five hard rules

1. **Discover, never assume.** Board, port, FQBN, toolchain, core version and pin map
   are *measured* in this session, not remembered. No hardcoded `COM*`, no hardcoded
   install path, no hardcoded library version. `scripts/env-report.ps1` does it in one shot.
2. **A return value is not a result.** `start()`, `write()`, `connect()`, `upload()` returning
   true proves the call was accepted, not that the effect happened. Require an
   independent observation: a byte on the wire, a peer response, a decoded frame, a
   register readback, a second radio. Otherwise report `NO RESPONSE` / `NOT SUPPORTED` /
   `EXPOSED (not exploited)`.
3. **Root cause before patch.** Panics, failed uploads, dead buses and "random" BLE
   failures follow `superpowers:systematic-debugging`. Three failed fixes means the
   architecture is wrong, not that you need a fourth.
4. **Voltage and current are physical facts.** Never drive a load from a GPIO, never
   feed 5 V logic into a 3.3 V part, never assume a module's supply is quiet enough.
   Check the datasheet or the schematic before wiring advice.
5. **Authorized hardware only.** Radio jamming, spoofing and firmware extraction are for
   devices you own or are contracted to test. See `references/wireless-ble-rf.md` and
   `references/field-lessons.md` for the legal and honesty boundaries.

---

## 1. Step 0 — measure the environment

```powershell
# Windows host (PowerShell 5.1+). Prints OS, python, PlatformIO, arduino-cli, esptool, ports, cores.
powershell -NoProfile -ExecutionPolicy Bypass -File <skill-dir>/scripts/env-report.ps1         # table
powershell -NoProfile -ExecutionPolicy Bypass -File <skill-dir>/scripts/env-report.ps1 -Json   # JSON
```

`<skill-dir>` is this skill's own directory — resolve it, never paste an absolute path.

If the script cannot run, reproduce its essentials by hand:

```powershell
$pioCore = if ($env:PLATFORMIO_CORE_DIR) { $env:PLATFORMIO_CORE_DIR } else { "$env:USERPROFILE\.platformio" }
Get-Command pio, platformio, esptool, python, arduino-cli -ErrorAction SilentlyContinue | Select Source
Get-ChildItem "$env:LOCALAPPDATA\Arduino15\packages" -Directory            # cores present
Get-ChildItem (Join-Path $pioCore 'platforms') -Directory                  # PIO platforms
[System.IO.Ports.SerialPort]::GetPortNames()                               # ports
```

`arduino-cli` is frequently **not on PATH** even when its cores are installed
(Arduino IDE 2.x bundles its own binary; `Arduino15` persists after an uninstall).
Resolution ladder, in order:

1. `Get-Command arduino-cli` (current process PATH).
2. `ARDUINO_CLI_PATH` — the standard explicit override; set it when a client or a script
   needs one exact binary.
3. The **persisted** user and machine PATH from `[Environment]::GetEnvironmentVariable`.
   A binary installed after the agent started is invisible to step 1 until a restart; this
   is the step that finds it. `scripts/env-report.ps1` does it for you.
4. `arduino` MCP `arduino_cli_doctor` → reports availability and install instructions.
5. `arduino` MCP `install_arduino_cli` (asks before changing the machine; the user owns
   that decision — announce it, do not silently install).
6. The IDE-bundled binary: search `%LOCALAPPDATA%\Programs\Arduino IDE` and
   `%PROGRAMFILES%\Arduino*` for `arduino-cli.exe` (bundled under `resources\app\lib\backend\resources`).
7. No CLI needed at all: PlatformIO is the build/upload path, `arduino` MCP for discovery.

Current state (verified): arduino-cli **1.6.0** is installed as a portable binary on the
user PATH, shares `%LOCALAPPDATA%\Arduino15` with the IDE, and has no config overrides
(`config dump` → `{}`). If `Get-Command` still misses it in a long-running session, use the
full path or the persisted-PATH lookup instead of reinstalling.

Whichever exists, **pin what you used in the report**: name + version + path.

---

## 2. Step 1 — intake gate

Do not write code before these are known or explicitly marked as an assumption with a
verification step. Ask at most one round of questions; unanswered items become labelled
assumptions, never silent guesses.

| Field | Why it changes the build |
|---|---|
| Exact board / module marking | FQBN, flash size, PSRAM type, pin map, USB bridge vs native CDC |
| MCU + core version | API availability (`ESP_ARDUINO_VERSION_MAJOR`), partition defaults, breaking changes |
| Supply and logic level | 3.3 V vs 5 V, level shifters, current budget, brownout risk |
| Framework / toolchain | PlatformIO (`platformio.ini`), Arduino CLI, IDE, ESP-IDF, vendor SDK |
| Peripherals + buses | Pin conflicts, strapping pins, shared SPI, DMA-capable pins |
| Proof stage required | compiles / boots / talks / measures / survives soak / ships |
| Physical constraints | enclosure, connectors, battery, thermal, cable length |

`references/boards-electrical.md` has the family-by-family detail; `references/environment-and-toolchains.md`
has toolchain selection and version pinning.

---

## 3. Routing table — task to reference and specialist

Load **one** reference (progressive disclosure). Add a skill only when the task truly spans it.

| Task | Read | Pair with |
|---|---|---|
| Toolchain choice, versions, offline/registry problems, CI | `references/environment-and-toolchains.md` | `aegis-installer`, `arduino-cli-skill` |
| Board family, pin map, voltage/current, power budget, buses | `references/boards-electrical.md` | `hardware-security` (only for authorized probing) |
| Build flags, partitions, merged images, esptool, OTA, brick recovery | `references/build-flash-recovery.md` | `arduino-cli-skill`, `arduino` MCP |
| Serial CLI, logs, coredump/panic, heap/watchdog/brownout, soak tests | `references/runtime-evidence.md` | `superpowers:systematic-debugging`, `arduino-serial-monitor` |
| BLE/WiFi/radio modules (nRF24, CC1101, PN532), RF measurement | `references/wireless-ble-rf.md` | `protocol-reverse`, `radio-sdr`, `wifi-wireless` |
| "It works on the bench but not in the field" / repeated root causes | `references/field-lessons.md` | `superpowers:systematic-debugging` |
| New project or feature | this file | `superpowers:brainstorming` → `superpowers:writing-plans`, `arduino-project-builder` |
| Code patterns (non-blocking, state machine, filtering, config) | this file | `arduino-code-generator` |
| Pre-release review | this file | `arduino-embedded-project-review`, `aegis-reviewer` |
| Firmware security testing (authorized) | `references/wireless-ble-rf.md` | `firmware-pentest`, `hardware-security`, `reverse-engineering` |
| Docs, README, release notes | this file | `docs-generator`, `aegis-summary` |
| Library/API fact check | — | `context7` (see §6), `firecrawl` for issues/errata |
| Hard lifecycle/memory bug | `references/runtime-evidence.md` | `sequential-thinking`, `memory` |

The legacy `arduino-*` skills are **secondary**: parts of that bundle ship empty
reference files and point at skills that are not installed. Verify a file exists before
citing it; `aegis-arduino` is the entrypoint.

---

## 4. Step 2 — the build loop

Never skip a stage, and never claim a later stage from an earlier one.

```
intake → compile (size budget) → flash → boot proof → protocol proof → soak → report
```

1. **Compile** with the project's own toolchain (`platformio.ini` env or `--fqbn`).
   Read the size line; compare against the partition's app slot, not the chip's total flash.
2. **Flash** with the exact offsets the image was built for. Merged single image at `0x0`
   for factory flash; `write-flash` per region otherwise. Verify (`verify-flash`) when the
   tool supports it. A checksum in your notes beats "it looked fine".
3. **Boot proof**: a deterministic line on serial within a bounded time (e.g. `boot ok v0.4.0`).
   Wait on the pattern, not on a fixed sleep.
4. **Protocol proof**: the actual feature did the actual thing — sensor returns plausible
   values, peer accepts the frame, register reads back what was written.
5. **Soak**: repeat the entering/leaving of the risky path 5–10 times; watch free heap
   (internal + PSRAM), reset reason, and the coredump region.
6. **Report** using §7.

Commands, flag meanings and platform quirks: `references/build-flash-recovery.md`.

---

## 5. Serial work

The device's serial console is the primary instrument. Use sessions, not one-shot reads.

- `arduino` MCP: `serial_open_session` → `serial_write` / `serial_read` / `serial_expect`
  → `serial_close_session`. It owns the port lock; a second opener will fail.
- Scripted probe (one command, capture output, no port hardcoded):
  `python scripts/serial_probe.py --port <PORT> --cmd "info" --wait 1.5`
- Windows: set `PYTHONIOENCODING=utf-8` before any tool that prints progress bars with
  non-ASCII characters; otherwise you get `UnicodeEncodeError` mid-flash.

Rules: 115200 8N1 is a default, not a law. Garbage characters = wrong baud, wrong clock,
or a boot ROM talking. `while (!Serial)` hangs forever on boards whose `Serial` is a
native USB CDC that is not enumerated (ESP32-S3/S2/C3 with `ARDUINO_USB_CDC_ON_BOOT=1`).

---

## 6. Knowledge and tool map

**MCP `arduino` (21 tools)** — discovery and safe I/O:
`arduino_cli_doctor`, `install_arduino_cli`, `list_connected_boards`, `list_serial_ports`,
`detect_hardware`, `get_board_details`, `list_supported_boards`, `ensure_core_installed`,
`list_board_reference`, `search_board_reference`, `safety_preflight`, `compile_sketch`,
`upload_sketch`, `upload_and_wait_ready`, `read_serial_snapshot`, `serial_open_session`,
`serial_read`, `serial_write`, `serial_expect`, `serial_list_sessions`, `serial_close_session`.

**MCP `context7`** — API truth before you write code. Verified library ids:
`/arduino/arduino-cli`, `/espressif/arduino-esp32`, `/h2zero/nimble-arduino`,
`/websites/arduino_cc` (Arduino docs). Query one concept per call, pass the **core
version** the project actually uses.

**MCP `firecrawl` / `jina`** — errata, GitHub issues, upstream commits, CVE lookups.
**MCP `sequential-thinking`** — multi-layer lifecycle bugs (stack teardown, DMA, dual-core).
**MCP `memory` / `supermemory`** — decisions, measured numbers, board quirks worth keeping.
**MCP `artemis`** — when the BLE peer is an Android phone: real pairing and app behavior.
**MCP `filesystem` / `git` / `shell`** — codebase, history, builds.

**Local CLIs** (discover paths, do not hardcode): `pio`/`platformio`, `esptool`,
`python` + `pyserial`, `arduino-cli` when present, `git`, `gh`.
PlatformIO and the ESP32 core can coexist; they do **not** share libraries or cores.

**Skills that actually add value here:** `superpowers:systematic-debugging`,
`superpowers:verification-before-completion`, `aegis-reviewer`, `aegis-analyzer`,
`aegis-installer` (toolchain/MCP repair), `hardware-security`, `firmware-pentest`,
`radio-sdr`, `wifi-wireless`, `protocol-reverse`, `docs-generator`.

---

## 7. Report contract

Every firmware report, in this order:

1. **What was asked** and what was actually built/changed.
2. **Environment**: board + FQBN, core/platform version, toolchain + version, port.
3. **Build**: command, binary size vs partition slot, warnings that matter.
4. **Flash**: image, offset, verify result.
5. **Evidence**: the serial lines, register reads or peer observations, quoted.
6. **What is NOT proven**, in plain words, plus the next test that would prove it.
7. **Rollback**: how to get back to the previous known-good image.

Never let a green counter, a "success" string in your own code, or a compiled binary
stand in for stage 4 evidence. If the honest answer is "the module is not detected",
write that and stop; a fabricated success costs more than a failed test.

---

## 8. Boundaries

- Do not install or upgrade a toolchain, core or MCP server without saying so first
  (`aegis-installer` owns machine changes).
- Do not erase flash before a backup exists, unless the user said the device is disposable.
- Do not invent pin maps, current limits or datasheet numbers. Cite the board file,
  the datasheet, or mark it unknown.
- Do not keep an experiment as production code without tests or at least a repeatable
  measurement (see `superpowers:verification-before-completion`).
- Turkish or English to the user; keep code identifiers and log lines ASCII.

---

## References

| File | Contents |
|---|---|
| `references/environment-and-toolchains.md` | arduino-cli / IDE / PIO / ESP-IDF, discovery ladder, version pinning, offline and registry failures, CI |
| `references/boards-electrical.md` | AVR, ESP32 family, ESP8266, RP2040, STM32, Teensy; pins, strapping, PSRAM, buses, power and protection |
| `references/build-flash-recovery.md` | build flags, partition tables, merged images, esptool v4 vs v5, OTA, brick and bootloader recovery, size budgets |
| `references/runtime-evidence.md` | serial console design, logging, panic/coredump decode, heap/PSRAM/DMA, watchdog, brownout, soak and second-radio measurement |
| `references/wireless-ble-rf.md` | BLE advertising reality, TX power, scan/name resolution, teardown, WiFi coexistence, nRF24/CC1101/PN532 bus etiquette, RF law |
| `references/field-lessons.md` | Transferable root causes measured on real hardware, each with the check that catches it early |
