# Field Lessons — Root Causes Worth Reusing

Each entry is a failure class that has been measured on real hardware, generalized so it can
be checked in any codebase. The pattern matters more than the specific board.

## 1. A call returning true is not an effect

`start()`, `connect()`, `write()`, `send()` and `upload()` report that the request was
accepted. They do not report that the peer received, parsed or acted on anything.

**Check:** for every user-visible "success", name the independent observation that proves it
(peer response, register readback, airborne frame seen by a second radio, decoded image). If
you cannot name one, the status must be `NO RESPONSE` / `NOT SUPPORTED` / `EXPOSED (not exploited)`.

## 2. The default advertising PDU is connectable

A peripheral-role build defaults to `ADV_IND`. A broadcast payload that fills 31 bytes leaves
no room for the Flags AD, and scanners drop the frame without an error. A peer that connects
stops advertising entirely.

**Check:** set both connectable and discoverable modes to non for pure broadcast; leave room
for Flags; verify from a second device that the address cannot be connected to.

## 3. Configuration is not emission

TX power setter returned an error code (`0xFF`) and nothing was applied; the requested value
was also clamped by hardware. The only truth is a readback plus a measured RSSI.

**Check:** read back every radio parameter you set; measure at least once with an independent
receiver. Log `requested` and `effective` separately.

## 4. Dwell must respect the interval

Restarting advertising faster than the advertising interval repeats the same address instead
of producing new frames; slower than the interval wastes time. The sweet spot is just under
one interval.

**Check:** if a "rate" looks high but the observer sees few unique frames, compare the loop
period with the protocol interval.

## 5. A counter counts what you increment

A `sent++` in the main loop counts iterations, not packets, attempts or successes. A watchdog
counter counting wall-clock time turned every run green even when the radio was absent.

**Check:** increment only after the operation's own success condition, and name the variable
after exactly what it counts. Cross-check against the independent observer.

## 6. Random address bits are semantic

A random BLE address with the wrong top bits (non-resolvable private instead of static random)
is rejected or filtered. Forcing a peer's address type to public breaks some devices only.

**Check:** build static-random addresses with the top two bits set; preserve the address type
returned by the scan; never normalize types silently.

## 7. Identity ≠ display string

Writing the MAC address into an empty name field hides the fact that name resolution never
ran, and turns "unknown device" into a fake identity.

**Check:** keep `address`, `addressType`, `name`, `model`, `source` as separate fields; only
populate `name` from a protocol source, and show "unknown" when it is empty.

## 8. Teardown order causes the next session's crash

Freeing a client while a registry still references it, freeing the scan object and leaving a
global pointer, or de-initializing before disconnecting: the crash appears later, in a
different feature.

**Check:** define and document one teardown order; null every global pointer; add a short
settle delay; test init → use → deinit → re-init ten times.

## 9. Shared-bus pins fight each other

A CS line parked on a UART TX pin, a sibling device left selected, a floating CS driving
MISO — all produce "the whole board died" symptoms from one SPI init.

**Check:** park all CS high after console init; verify with a scope or by reading MISO with a
pull-up before and after `pinMode(INPUT)`.

## 10. A dead line looks like a valid variant

`isPVariant()`-style checks that compare two reads can return "yes" on a bus that always
returns `0x00` or `0xFF`.

**Check:** require a chip-present check first (`isChipConnected()` on nRF24), then compare
registers. All-`0xFF` or all-`0x00` means "not responding", not "unknown variant".

## 11. NVS schema drift silently discards user settings

Two code paths disagreed on a version field; every save looked like first boot, and the next
boot rewrote defaults. A loader that clamps a legitimately-zero value adds a silent
per-operation cost.

**Check:** one schema constant used by both load and save; migrate explicitly; never clamp a
value the UI allows; log the loaded schema version at boot.

## 12. A board without an RTC must not pretend to know the time

Reading an uninitialized clock and marking it "set" produces plausible wrong timestamps
forever.

**Check:** report `Clock not set` until a real time source (NTP, RTC, user) is available; do
not fabricate dates.

## 13. Watchdog resets hide the hang

Feeding the watchdog inside a long loop converts a hang into a reboot loop with no evidence.

**Check:** feed only from a state that proves liveness; log the reset reason and the last
checkpoint (RTC memory) at boot.

## 14. Brownout is a power bug, not a firmware bug

Radio TX peaks and motor starts pull the rail down; the SoC resets cleanly and the log looks
random.

**Check:** reset reason + scope on VCC during the exact failing action; add bulk capacitance
or cap the radio's PA level before touching code.

## 15. The coredump region is evidence too

An empty (all-`0xFF`) coredump partition proves the firmware did not panic — useful when the
real fault is power or a peer device.

**Check:** read the region after a field report; decode with symbols when it is not empty;
keep the ELF next to the binary.

## 16. Modal state must be cleared on every exit

A menu/protocol state machine that resets its variables only on the happy path leaks flags
into the next session; after a reboot everything "works again".

**Check:** single exit path that clears state, or an explicit `reset()` at entry; test
enter/leave ten times without reboot.

## 17. A UI must not lie about capability

Showing "attacked", "connected" or "success" because a button was pressed is worse than
showing an error. Silent capability gaps are discovered by the user at the worst moment.

**Check:** every status line traces to an observation; unsupported modes refuse explicitly
("needs an NRF24 module — not detected") instead of running and reporting success.

## 18. Measure with the second radio before optimizing

The device's own numbers can improve while the air gets quieter. Only an independent
receiver can distinguish "faster" from "repeating".

**Check:** one measurement before and after any radio change, same distance, same orientation,
recorded numbers.

## 19. Windows build/flash friction is predictable

Missing `PYTHONIOENCODING` breaks progress bars; a stale monitor holds the port; a hub or a
charge-only cable makes the board vanish; `no-reset` only works in download mode.

**Check:** the recovery ladder in `build-flash-recovery.md` before reflashing blindly.

## 20. Honesty is a technical requirement

Every fabricated success costs a debugging session later, because the next test starts from a
false premise. Report what was measured, what was not, and what would prove it.
