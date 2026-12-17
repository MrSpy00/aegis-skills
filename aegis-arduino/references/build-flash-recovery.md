# Build, Flash, OTA and Recovery

## 1. What a build actually produces

| Output | Purpose |
|---|---|
| `firmware.bin` | the app image only |
| `bootloader.bin` | second-stage loader, offset differs per chip |
| `partitions.bin` | partition table |
| `boot_app0.bin` | OTA selector (ESP32 Arduino, when OTA is used) |
| `littlefs.bin` / `spiffs.bin` | filesystem image |
| `firmware.elf` | symbols for panic decoding — keep it next to the binary and its version |
| merged `.bin` | everything at fixed offsets, flashed at `0x0` |

Keep the ELF. Without it a backtrace is a list of hex numbers.

## 2. Partitions (ESP32 family)

`partitions.csv` format: `Name, Type, SubType, Offset, Size[, Flags]`. Typical 8 MB layout:

```csv
# Name,   Type, SubType, Offset,   Size,     Flags
nvs,      data, nvs,     0x9000,   0x5000,
otadata,  data, ota,     0xe000,   0x2000,
app0,     app,  ota_0,   0x10000,  0x300000,
app1,     app,  ota_1,   0x310000, 0x300000,
coredump, data, coredump,,         0x10000,
littlefs, data, spiffs,  ,         0x1F0000,
```

Rules that prevent late-stage pain:

- With OTA you need **two** app slots (`app0`, `app1`) and `otadata`; a single-app layout
  cannot roll back.
- Offsets left empty are auto-placed by the build; do not mix manual and auto carelessly.
- The app must fit its slot with headroom (10 % minimum) or the next feature bricks the update.
- `coredump` is small and worth every byte when a field unit panics.
- Changing the table invalidates OTA compatibility; ship a factory image for the transition.

Board menu options (flash size, partition scheme, PSRAM, USB CDC) are part of the binary
identity. Capture the full FQBN/menu string or the resolved PIO config with every build.

## 3. Build flags worth knowing

| Flag | Effect |
|---|---|
| `-DCORE_DEBUG_LEVEL=0..5` | Arduino-ESP32 log verbosity |
| `-DARDUINO_USB_CDC_ON_BOOT=1` + `-DARDUINO_USB_MODE=1` | `Serial` becomes native USB CDC (S3/S2/C3) |
| `-DARDUINO_LOOP_STACK_SIZE=<bytes>` | enlarge `loopTask` stack (default 8 KB) |
| `-DBOARD_HAS_PSRAM` | enable PSRAM support in the core |
| `-DCONFIG_BT_NIMBLE_MAX_CONNECTIONS=<n>` | NimBLE connection ceiling |
| `-fno-exceptions -fno-rtti` | size reduction when the codebase does not use them |

`ESP_ARDUINO_VERSION_MAJOR` / `ESP_ARDUINO_VERSION_VAL(3,0,0)` let one source tree support
core 2.x and 3.x. Guard version-specific calls instead of forking the file.

## 4. esptool

Two command spellings exist in the wild: v4 uses underscores (`write_flash`), v5 uses
hyphens (`write-flash`) and keeps the old names as aliases for a while. Check
`esptool version` and use the form that version documents.

```bash
esptool --chip esp32s3 --port <PORT> flash-id
esptool --chip esp32s3 --port <PORT> read-flash 0x0 0x800000 backup.bin
esptool --chip esp32s3 --port <PORT> erase-flash
esptool --chip esp32s3 --port <PORT> --baud 921600 write-flash -z \
  --flash-mode dio --flash-freq 80m --flash-size 8MB 0x0 merged.bin
esptool --chip esp32s3 --port <PORT> verify-flash 0x0 merged.bin
```

- Bootloader offsets differ: ESP32 classic `0x1000`, ESP32-S3/C3/C6 `0x0`. Wrong offset =
  silent brick until erased.
- `--before no-reset` works **only** when the chip is already in download mode. If firmware
  is running, use `default-reset`; if the board has no auto-reset wiring, hold BOOT, tap
  RESET, release BOOT, then use `no-reset`.
- `--after watchdog-reset` (or `hard-reset`) makes the new image start immediately.
- `-z` compresses; `--flash-mode qio` is not valid on every module — `dio` is the safe one.
- A successful write prints a hash and "Hash of data verified." A subsequent
  `Cannot configure port` / `OSError(22)` is the device re-enumerating, not a failed flash.
- Back up before erase. If the user has no backup, say so and get an explicit OK.

## 5. Merged factory image

One file at `0x0` containing bootloader + partitions + boot_app0 + app (+ filesystem if you
want a true factory state). Build it with the toolchain's own merge command — in esptool
v5 `merge-bin`, v4 `merge_bin` — passing the same `--flash-mode/-freq/-size` you will use to
write it, and a chip-appropriate `--target-offset 0x0`. Verify the result by writing and
reading back, not by trusting the merge.

Typical ESP32 Arduino merge order (offsets vary by chip — confirm with `board details` or
the build's `.map`/log): bootloader, partitions, boot_app0, app, filesystem.

## 6. OTA

- `ArduinoOTA` (LAN, IDE) and `Update`/`httpUpdate` (pull from a server) are different
  mechanisms; a device can support one and not the other.
- Validate before switching: size fits the inactive slot, image magic/version correct,
  and only then `Update.end(true)`.
- With rollback partitions enabled, the new image must mark itself valid
  (`esp_ota_mark_app_valid_cancel_rollback()`) or the bootloader reverts it.
- OTA needs the network stack already working; do not put OTA behind the feature that the
  update is supposed to fix.
- Always keep a physical recovery path (USB/boot pin) for field units.

## 7. Recovery ladder (nothing works)

Work from cheapest to most invasive; stop as soon as a stage proves the device alive.

1. **Cable/port**: data cable, direct port (no hub), driver present, another port name appears.
2. **Download mode**: hold BOOT + tap RESET; `esptool chip-id`. If this works, the hardware
   is fine and the firmware is the problem.
3. **Read flash ID**: `flash-id` gives chip + size; a mismatch with the build explains boot loops.
4. **Erase**: `erase-flash`, then write the known-good merged image. This destroys NVS and
   the filesystem — say so before doing it.
5. **Full factory image**: bootloader + partitions + app at correct offsets, verify.
6. **Serial boot log**: 115200 on the console UART (or native USB) during reset; a boot loop
   message names the failing stage (`invalid header`, `wrong magic`, `rst:0x3 (SW_RESET)`).
7. **USB-JTAG** (S3/C3): the built-in JTAG can halt the core even when the app is dead.
8. **Hardware**: measure 3.3 V, check the EN/BOOT pull-ups, replace the cable/board.
9. **Bootloader re-burn** via ISP/SWD/UF2 as a last resort; verify fuse/option bytes first.

AVR: `avrdude` + the board's programmer definition; a bad fuse setting can require a
high-voltage programmer, so do not touch fuses casually.
RP2040: hold BOOTSEL, plug in, copy the `.uf2`; `picotool info -a` reads the running image.
STM32: BOOT0 high + reset enters the ROM bootloader (UART/USB DFU); ST-Link SWD always wins
if the pins are enabled.

## 8. Size and performance budgets

- App: measure after every dependency addition; a radio stack plus TLS plus a filesystem
  eats hundreds of KB.
- IRAM/DRAM: DMA-capable buffers and ISRs compete; check the linker's region report, not
  just the total.
- Boot time: measure from reset to first useful serial line; a 3 s boot is a product bug on
  a battery device.
- Flash wear: NVS/Preferences writes are per-key; do not log to flash in a loop.
