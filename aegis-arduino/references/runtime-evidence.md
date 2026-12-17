# Runtime Evidence: serial, panics, memory, soak

A firmware claim needs an observation from the device. This file is how to get one that is
hard to fake.

## 1. Design the console before you need it

A line-based command console is the cheapest debugger you will ever build:

```text
info            firmware version, build date, chip, flash/PSRAM size, reset reason
free            heap/PSRAM free and largest block, per-capability
options         list the current menu/state machine entries
options <n>     enter an entry (the actual risky path)
nav next|prev|sel|esc   drive the UI without hands
cfg             dump the persisted config with its schema version
reboot          controlled restart
```

Rules: one command per line, `\r\n` terminated, bounded response time, no command that can
block the main loop forever. A console that can enter and leave every risky path turns a
"sometimes crashes" report into a repeatable test.

When the UI is a screen and the bug is visual, dump the framebuffer over serial
(`display dump`) instead of photographing the device.

## 2. Logging that survives

- Levels: error/warn/info/debug; compile debug out of release builds.
- Never log from an ISR; queue a flag and log from the loop.
- Timestamp with `millis()` deltas, not absolute values, and print the reset reason at boot.
- Log the *decision*, not the sentiment: `"adv start failed rc=0 len=31"` beats `"BLE ok"`.
- A log line that can only appear on success is a claim, not evidence. Print both branches.

## 3. Panics and coredumps (ESP32)

Typical panic line:

```text
Guru Meditation Error: Core  0 panic'ed (LoadProhibited). Exception was unhandled.
Core  0 register dump: ...
Backtrace: 0x4200a1b2:0x3fcebd50 0x4200a3c4:0x3fcebd70 ...
```

Decode the backtrace with the matching ELF:

```bash
xtensa-esp32s3-elf-addr2line -pfiaC -e firmware.elf 0x4200a1b2 0x4200a3c4
```

PlatformIO can do it live: `monitor_filters = esp32_exception_decoder`.
Arduino IDE 2 has an exception decoder too; either way, **the ELF must match the binary**.

Coredump to flash (partition `coredump`):

```bash
esptool --chip esp32s3 --port <PORT> read-flash <offset> <size> coredump.bin
# then, with ESP-IDF available:
esp-coredump info --core coredump.bin --offline
```

An all-`0xFF` dump region means **no crash happened**. That is a valid, useful result — it
rules out the firmware and points at power, wiring or the peer device.

Common panic causes and what they usually mean:

| Panic | Usual cause |
|---|---|
| `LoadProhibited` / `StoreProhibited` | null/dangling pointer, use-after-free, freed client object |
| `IllegalInstruction` | corrupted function pointer, wrong chip/board build, flash corruption |
| `IntegerDivideByZero` | unchecked divisor from a sensor or peer |
| `Stack canary watchpoint triggered` | recursion, large stack buffers, tiny task stack, wrong core |
| `Task watchdog got triggered` | blocking call in loop, infinite wait on a peripheral |
| `Brownout detector was triggered` | supply droop under radio TX or motor start |
| `rst:0x7 (TG0WDT_SYS_RESET)` / `0x8` | watchdog reset from a hung task |

`esp_reset_reason()` / `rtc_get_reset_reason()` at boot tells power-on vs software vs panic vs
watchdog vs deep-sleep. Persist it in RTC memory or NVS if the next boot would erase it.

## 4. Memory

```cpp
ESP.getFreeHeap();
ESP.getMinFreeHeap();                    // watermark since boot
ESP.getHeapSize();
heap_caps_get_free_size(MALLOC_CAP_INTERNAL);
heap_caps_get_largest_free_block(MALLOC_CAP_INTERNAL | MALLOC_CAP_DMA);
ESP.getFreePsram();
uxTaskGetStackHighWaterMark(nullptr);    // remaining stack of the current task
```

Interpretation:

- Total free falling while largest block stays healthy = leak.
- Largest block falling while total free is stable = fragmentation.
- A radio failing only after N connect/disconnect cycles = leaked client/attribute memory.
- PSRAM free but internal DMA pool empty = the buffer must move, not grow.

Pin radio stacks to a known core and give the loop task enough stack
(`ARDUINO_LOOP_STACK_SIZE`); the second core's IPC task is a favorite overflow victim.

## 5. Timing and liveness

- Replace `delay()` with a state machine + `millis()` deltas; subtract unsigned
  (`now - last`) so wrap is handled.
- `micros()` wraps ~71 min; do not store absolute start times for long tests.
- Waits on hardware need a timeout and a counter, never `while (!ready) {}`.
- Feed the watchdog only from a point that proves the system is healthy; feeding it inside a
  hung loop converts a crash into a silent freeze.
- A counter incremented per loop iteration is **not** a packet count, an attempt count or a
  success count. If the number will appear in a report, count the thing you name.

## 6. Soak and regression

Minimum before calling a fix done:

1. Fresh boot, run the feature, leave it, return to the menu — 5 to 10 times.
2. Compare free heap / largest block / PSRAM before and after each cycle.
3. Read the reset reason and the coredump region after the run.
4. Re-run the previously failing scenario in the same session, not only after a reboot.
5. If the bug is radio-related, repeat at distance and with the peer's screen on/off.

A fix that survives one happy path and no soak is a hypothesis, not a repair.

## 7. Independent measurement

Self-reported counters are the weakest evidence in embedded work; the device's own loop can
count attempts while nothing reaches the air. Use a second observer:

- phone/tablet with a BLE scanner or a protocol analyzer app,
- a second board with a sniffer sketch,
- a logic analyzer or scope on the bus/antenna line,
- a host script over serial/USB that timestamps what actually arrived.

Then reconcile: device says `sent=600`, observer says `~30 unique frames/s`. Both can be
true; the report must say which one it is quoting. Measure dwell, distance and RSSI when
range matters, and record the antenna/orientation.

## 8. Symptom → instrument

| Symptom | First instrument |
|---|---|
| Boot loop | serial boot log at 115200, reset reason, flash ID |
| Random resets | reset reason + scope on VCC during TX |
| "Works after reboot only" | heap largest block, radio init return codes, stale stack state |
| Bus hang | I2C scanner, scope on SCL/SDA, SPI mode/CS check |
| Garbage serial | baud/clock, wrong UART pins, native-CDC flag |
| Feature dead but no error | add a branch log to every early return; count actual successes |
| Slow loop | `micros()` around each subsystem, log the top three |
