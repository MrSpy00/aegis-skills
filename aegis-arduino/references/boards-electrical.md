# Boards, Pins, Power and Buses

Numbers below are typical, not universal. The board file, the module schematic and the
MCU datasheet win over any table, including this one.

## 1. Family quick reference

| Family | Logic | Flash/RAM class | Programming | Notes that bite |
|---|---|---|---|---|
| AVR ATmega328P (Uno/Nano) | 5 V | 32 KB / 2 KB | USB bridge + bootloader, ISP | 2.5 KB used by bootloader; no native USB; `Serial` is UART0 |
| AVR ATmega2560 (Mega) | 5 V | 256 KB / 8 KB | same | more UARTs/SPI/I2C pins, still 5 V |
| ESP32 classic | 3.3 V | 4–16 MB / 520 KB SRAM | UART bridge or USB-JTAG | WiFi+BT share radio and RAM; strapping pins |
| ESP32-S3 | 3.3 V | 8–16 MB / 512 KB + PSRAM | native USB (GPIO19/20), USB-JTAG | octal PSRAM shares pins 33–37; USB CDC needs a boot flag |
| ESP32-C3/C6 | 3.3 V | 4 MB / 400 KB | native USB (C3) | single RISC-V core, fewer GPIOs, C6 has WiFi 6 + 802.15.4 |
| ESP8266 | 3.3 V | 1–16 MB / ~80 KB | UART bridge | only ~1 usable ADC pin, boot strapping, RF-sensitive supply |
| RP2040 (Pico) | 3.3 V | 2 MB / 264 KB | USB mass storage (UF2) or SWD | no EEPROM (flash-based), 3.3 V only, ADC 12-bit |
| STM32 (F103 etc.) | 3.3 V (5 V-tolerant pins on some) | 64–512 KB / 20–128 KB | ST-Link SWD, DFU, serial boot | 5 V tolerance is per-pin and per-family, not global |
| Teensy 4.x | 3.3 V | 1–8 MB / 512 KB–1 MB | HalfKay loader | 3.3 V only, very fast, Arduino-compatible core |

Never assume "Arduino = 5 V". A 3.3 V ESP32 fed 5 V logic on an input, or a 5 V AVR
driven by a 3.3 V signal with an undefined threshold, both "work" until they don't.

## 2. Pin and current rules

- **Per-pin current**: AVR absolute max ≈ 40 mA, design at ≤ 20 mA; ESP32 ≈ 40 mA sink/
  source absolute; RP2040 drive strength is configurable (2/4/8/12 mA). None of these
  drive a motor, relay, LED strip or speaker directly.
- **Total current**: every family has a package/VCC/GND total limit (AVR ≈ 200 mA across
  all pins). Sum your outputs; a "small" 8-LED bar can exceed it.
- **Inductive loads** need a flyback diode (relay/solenoid/motor); a MOSFET/transistor +
  gate resistor is the default, not an afterthought.
- **Inputs** need a defined level: pull-up/pull-down, never floating. Buttons get
  debounce in software or an RC network.
- **5 V ↔ 3.3 V**: use a level shifter (BSS138 board, TXS0108, or a resistor divider for
  one-way high→low at low speed). A series resistor is not a level shifter.
- **Analog**: ESP32 ADC is 12-bit but non-linear near the rails and shared with WiFi;
  AVR ADC wants a low-impedance source (< 10 kΩ) and a stable VREF. Calibrate, don't
  trust the nominal formula.

## 3. Strapping and boot pins (check before reusing)

Strapping pins are sampled at reset; pulling them the wrong way gives a board that
"randomly" fails to boot or enters download mode. Treat every pin marked strapping in the
datasheet as reserved unless the schematic proves otherwise.

- ESP32 classic: GPIO0 (boot), 2, 12 (flash voltage), 15 (silent boot log).
- ESP32-S3: GPIO0 (boot), 3 (JTAG source), 45 (VDD_SPI), 46 (ROM log). GPIO19/20 are the
  native USB D-/D+; GPIO43/44 default UART0 TX/RX. GPIO26–32 are SPI flash, 33–37 are
  used by octal PSRAM on N8R8-class modules.
- ESP32-C3: GPIO2, 8, 9 strapping; GPIO18/19 native USB; GPIO20/21 UART0.
- ESP32-C6: GPIO8/9/15 strapping family — verify against the datasheet for the exact part.
- ESP8266: GPIO0 (boot), 2, 15 (must be low at boot), 16 (deep-sleep wake).
- RP2040: BOOTSEL is the flash button; no strapping traps, but GP25 is the on-board LED and
  flash CS is GP1-ish on the Pico module — read the pinout.

Reserve UART0 for the console and the native USB pins for USB. A design that puts a sensor
on the console UART loses its debugging channel exactly when it is needed.

## 4. Memory: flash, RAM, PSRAM, DMA

Three different budgets, three different failure modes:

- **Flash** is partitioned (app, OTA slots, NVS, filesystem, coredump). "16 MB flash" does
  not mean a 16 MB app. See `build-flash-recovery.md`.
- **Internal SRAM** is where stacks, heap and **DMA buffers** must live. A large buffer in
  PSRAM cannot be fed to WiFi/BT DMA. Fragmentation kills long-running devices: allocating
  and freeing varying sizes slowly destroys the largest free block while total free looks fine.
- **PSRAM** is external, slower, and on ESP32-S3 octal parts costs GPIO33–37. Enable it via
  the board's PSRAM menu; `ps_malloc`/`heap_caps_malloc(..., MALLOC_CAP_SPIRAM)`.
- Check the *largest* free block, not only the total:
  `heap_caps_get_largest_free_block(MALLOC_CAP_INTERNAL | MALLOC_CAP_DMA | MALLOC_CAP_8BIT)`.

A radio stack allocated after a fragmentation-heavy boot is the classic "BLE init works on a
fresh boot, fails after a scan" bug.

## 5. Buses

**I2C** — two wires, pull-ups to the bus voltage (4.7 kΩ typical, 2.2 kΩ for 400 kHz+),
common ground, unique addresses. Symptoms of missing pull-ups: ACK never arrives, bus
sticks low, or works only with a short wire. Always ship an address scan (`Wire.begin()`,
probe 1–126) as the first diagnostic. Clock stretching is legal; a device that stretches
forever looks like a hang. Level-shift before the pull-ups, not after.

**SPI** — SCK/MOSI/MISO/CS, mode (CPOL/CPHA) must match the device, CS is active-low and
**every other device on the bus must be deasserted** while one talks. Shared-bus rules:

1. Park all CS pins HIGH before `SPI.begin()`; a floating CS lets a device drive MISO.
2. A module that shares a pin with UART (a common PN532/nRF24 wiring mistake) will kill the
   console the moment its CS is driven.
3. MISO stuck low with the module unplugged = the line is being held or the module is dead;
   read MISO with a pull-up before and after `pinMode(INPUT)` to distinguish.
4. Long wires and 8 MHz+ clocks do not mix. Drop the clock before rewriting the driver.

**UART** — TX→RX, RX→TX, common ground, matching logic level. 115200 8N1 is a default.
Garbage at the right baud usually means a clock/boot issue or the wrong pin; silence means
wiring or a disabled peripheral. Hardware flow control is optional and frequently absent on
modules that claim it.

**One-wire / addressable LEDs / IR** — timing-critical; disable interrupts only for the
short window the protocol needs, never around a whole frame, or WiFi/BLE will drop.

## 6. Power

- Budget: MCU idle (tens of mA) + radio bursts (ESP32 WiFi TX peaks 300–500 mA) + sensors +
  actuators. Add 50 % headroom; a 500 mA USB port is not a power supply for a motor.
- Decoupling: 100 nF per supply pin, 10–100 µF bulk near the radio. Modules sold without a
  capacitor (some nRF24 PA/LNA boards) brown out at max power; either add the cap or cap the
  PA level in software.
- LDO dropout: a 3.3 V LDO fed from a draining Li-ion (3.0–4.2 V) drops out near empty.
  Prefer a buck-boost for battery devices.
- Measure, don't guess: brownout resets (`ESP.getResetReason()`) and a scope on VCC during TX
  settle the argument faster than any code change.
- Reverse polarity and hot-plug protection are cheap; a dead board is not.

## 7. Board intake checklist

Before writing the first line of firmware, record:

1. Exact board/module marking (photo or silkscreen), and the FQBN it maps to.
2. MCU variant, flash size, PSRAM type (none / quad / octal).
3. Pin map with conflicts marked (console UART, USB, strapping, PSRAM/flash, LED, button).
4. Supply voltage and current source; logic levels of every attached module.
5. Buses and addresses/CS assignments; pull-ups present or missing.
6. Boot/reset circuit (auto-reset present? BOOT button reachable?).
7. What "success" means physically (a reading, a peer response, a movement).
