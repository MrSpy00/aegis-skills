# Environment and Toolchains

Everything here is discovered at runtime. A path that worked on one machine is a bug
report waiting to happen on the next.

## 1. Discovery ladder (run before any build)

`scripts/env-report.ps1` performs the whole ladder and prints a table or JSON. The manual
equivalent, in increasing cost:

```powershell
Get-Command pio, platformio, esptool, python, arduino-cli -ErrorAction SilentlyContinue
[System.IO.Ports.SerialPort]::GetPortNames()
Get-ChildItem "$env:LOCALAPPDATA\Arduino15\packages" -Directory -ErrorAction SilentlyContinue
Get-ChildItem "$env:USERPROFILE\.platformio\platforms" -Directory -ErrorAction SilentlyContinue
```

| Fact | Where it actually lives |
|---|---|
| Core versions installed for Arduino | `%LOCALAPPDATA%\Arduino15\packages\<vendor>\hardware\<arch>\<version>` |
| Arduino user libraries | `%USERPROFILE%\Documents\Arduino\libraries` (IDE) or `directories.user` from `arduino-cli config dump` |
| Arduino CLI config | `%LOCALAPPDATA%\Arduino15\arduino-cli.yaml` (`arduino-cli config dump` shows the truth) |
| PlatformIO platforms/packages | `%USERPROFILE%\.platformio\platforms` / `packages` |
| Project-local PIO deps | `<project>\.pio\libdeps\<env>` — this is what the build really uses |
| Ports | `arduino-cli board list`, `pio device list`, OS device manager |

Three independent copies of the same core can coexist: IDE-bundled, `Arduino15`, and
PlatformIO's `packages`. Never transfer a conclusion ("this API exists") from one to
another; check the version the build actually resolves.

## 2. Arduino CLI

Absent from PATH more often than not. Check PATH → the persisted user/machine PATH (a new
install is invisible to a running agent) → `arduino` MCP `arduino_cli_doctor` → IDE bundle
(`%LOCALAPPDATA%\Programs\Arduino IDE\resources\app\lib\backend\resources\arduino-cli.exe`)
→ install (announce it; `aegis-installer` owns machine changes).

For portable `arduino-cli` installs extracted under the user's app root, append that
directory to the **user** PATH. It reads the same `%LOCALAPPDATA%\Arduino15` data dir as
Arduino IDE 2.x, so existing cores appear without a re-download (`arduino-cli core list`).
Without a custom `arduino-cli.yaml`, `config dump` returns `{}` (defaults) — do not create
a config file unless needed.

Smoke test that proves the toolchain, not just the binary: compile one AVR sketch
(`arduino:avr:uno`) and one ESP32 sketch (`esp32:esp32:esp32`) with `--warnings all`.
Both must print a size line, not just exit 0.

```bash
arduino-cli version
arduino-cli config dump                       # the only reliable source of directories
arduino-cli core update-index
arduino-cli core search esp32
arduino-cli core install esp32:esp32@3.3.12   # pin it
arduino-cli core list
arduino-cli board list --format json
arduino-cli board details --fqbn esp32:esp32:esp32s3 --format json
arduino-cli lib search NimBLE
arduino-cli lib install "NimBLE-Arduino@2.5.1"
arduino-cli compile --fqbn esp32:esp32:esp32s3 --warnings all --export-binaries sketch/
arduino-cli upload -p <PORT> --fqbn esp32:esp32:esp32s3 sketch/
arduino-cli monitor -p <PORT> -c baudrate=115200
```

Useful flags that are easy to miss: `--build-path` (reuse objects), `--build-property`
(extra `-D`), `--export-binaries` (puts the image where you can flash it by hand),
`--programmer` (ISP/DFU), `--input-dir` (precompiled), `--only-compilation-database`
(for clang tooling), `--clean`.

FQBN anatomy: `vendor:arch:board[:menu=value,...]`. Board options (flash size, partition
scheme, PSRAM, USB CDC) are **menu options**; the same board with different options is a
different binary. Capture the full FQBN in every report.

Boards without an FQBN match show as unknown in `board list` but still have a port. Detect
the chip instead of guessing: `esptool --port <PORT> chip-id` / `flash-id`.

`board list` matches USB VID/PID, and one port can be listed under several cores at once.
Treat the suggested FQBN as a **hint**, never as board identity: ESP32 native-USB boards
(`VID_303A`) match every ESP32-family core, and vendor variants with their own `boards.txt`
(e.g. M5StickS3-style firmware) are not in any core at all. Those build through the
project's PlatformIO environment, not through a generic FQBN.

## 3. Arduino IDE 2.x

The IDE is a GUI over the same CLI. When it misbehaves, the CLI underneath is the
diagnostic surface; its `arduino-cli.yaml` is the same file. Do not try to automate the
GUI when `arduino-cli` can do the job. The bundle's core list may differ from the CLI's
if `directories.data` differs — compare `config dump` before blaming the code.

## 4. PlatformIO

The project's `platformio.ini` is the source of truth. Read it before building; do not add
a second configuration layer.

```ini
[env:board]
platform = espressif32@6.9.0          ; pin the platform, never float in a released project
board = esp32-s3-devkitc-1
framework = arduino
board_build.flash_size = 8MB
board_build.psram_type = opi
board_build.partitions = partitions.csv
board_build.filesystem = littlefs
build_flags = -DCORE_DEBUG_LEVEL=3 -DARDUINO_USB_CDC_ON_BOOT=1
lib_deps = h2zero/NimBLE-Arduino@^2.5.1
monitor_speed = 115200
monitor_filters = esp32_exception_decoder, log2file
upload_speed = 921600
```

Commands:

```bash
pio system info
pio project config                 # resolved, merged config for every env
pio run -e <env>                   # build
pio run -e <env> -t upload         # build + upload
pio run -e <env> -t buildfs        # filesystem image
pio run -e <env> -t uploadfs
pio run -e <env> -t clean
pio run -e <env> -t compiledb      # compile_commands.json
pio device list
pio pkg list -e <env>
pio pkg outdated
pio debug -e <env>                 # if a debug probe is configured
```

Facts that cost time when forgotten:

- `lib_deps` resolves into `.pio/libdeps/<env>`; the same library name at a different
  version in another env is a different build. `pio pkg list` shows what won.
- `board_build.partitions` accepts a CSV path or a named scheme from the platform; a
  custom CSV must have the same total size as flash or the build fails late.
- Flags are per-env. A `-D` added at `[env]` level silently changes every board.
- `platform_packages` can pin the toolchain separately from the platform.
- The project's own custom targets (`-t build-firmware`, `-t merge`) live in
  `extra_scripts`; read them before inventing an esptool invocation by hand.

## 5. ESP-IDF and vendor SDKs

If the project has `idf.py`, `CMakeLists.txt` + `sdkconfig`, or a vendor IDE project, the
framework is not Arduino and `arduino-cli` is the wrong answer. Route to the project's own
build (`idf.py build flash monitor`, `sdkconfig.defaults`) and treat Arduino-specific
guidance as reference only. Mixed projects (Arduino-as-component) exist; identify which
one owns `app_main` before touching the build.

## 6. Version pinning and reproducibility

- Pin the core/platform and the libraries that touch hardware or radios. "Latest" is a
  release-time decision, not a build-time one.
- Record: platform/board/core version, library versions (`pio pkg list`, `arduino-cli lib list`),
  toolchain version (`esptool version`, `xtensa-esp32s3-elf-gcc --version`), and the exact
  build command.
- A binary without its version tuple cannot be reproduced; a bug report without it is a
  guess.

## 7. Offline, registry and Windows failures

| Symptom | Cause | Fix |
|---|---|---|
| `UnknownPackageError` / LPM resolver loops | a dependency's manifest declares `depends=owner/pkg` and the registry is unreachable or rate-limited | pin local paths or use `lib_extra_dirs`; retry with a clean cache; check the manifest of the *transitive* dependency |
| Compile works, upload "port busy" | another terminal/monitor holds the port | close sessions (`serial_close_session`), check `serial_list_sessions`, kill the monitor |
| Port disappears after upload | normal re-enumeration | wait 3–5 s, re-list; do not re-flash blindly |
| `UnicodeEncodeError` during esptool progress | console codepage vs UTF-8 progress bar | `set PYTHONIOENCODING=utf-8` (or `$env:PYTHONIOENCODING='utf-8'`) |
| `Cannot configure port ... OSError(22)` right after a successful write | device reset and re-enumerated mid-command | benign if the hash was written; verify separately |
| `esptool` cannot connect, works when BOOT held | auto-reset circuit not wired (or wrong `--before`) | `--before no-reset` while manually in bootloader, else `default-reset` |
| Cores installed but `board list` empty | wrong `directories.data`, or a driver issue (CH340/CP210x/native CDC) | `config dump`, reinstall driver, try another cable (data vs charge-only) |
| Two Python installs, `esptool` missing in one | PATH ordering | call the interpreter explicitly: `<python> -m esptool ...` |

Windows specifics: COM ports above 9 need `\\.\COM10` in some APIs (pyserial handles it,
raw Win32 calls do not). A USB hub, a charge-only cable and a 500 mA port are the three
most common "the board is dead" causes. Native USB-CDC boards re-enumerate on every reset;
bridged boards (CP210x/CH340) keep the same port.

## 8. CI shape

Cache the core/platform directory keyed on the pinned version; install cores explicitly;
build every target board as a separate job with `--warnings all` (Arduino CLI) or
`pio run -e <env>`; archive the `.bin`/`.uf2` plus the version tuple; never publish a
binary from a dirty tree without recording the commit.
