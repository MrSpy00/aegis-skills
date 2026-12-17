# Wireless: BLE, WiFi and Sub-GHz Modules

Radio bugs look like software bugs and software bugs look like radio bugs. Separate the
layers: **configuration** (what the controller was told), **air** (what actually left the
antenna), **peer** (what another device did with it). Evidence is required for each layer.

## 1. BLE advertising: the part that is usually wrong

Legacy advertising data is **31 bytes** including the AD lengths and types. If the payload
fills all 31 bytes with manufacturer data, there is no room for the mandatory Flags AD — and
scanners silently discard the frame. Nothing errors; the packet simply does not appear.

PDU type is chosen by two independent settings, not by "advertising on":

| Connectable | Discoverable | Resulting PDU | Notes |
|---|---|---|---|
| yes | yes | `ADV_IND` | connectable, needs Flags AD |
| yes | no | `ADV_DIRECT_IND` | directed, needs a target address |
| no | yes | `ADV_SCAN_IND` | still scannable, still wants Flags |
| no | no | `ADV_NONCONN_IND` | pure broadcast, cannot be connected |

In Arduino-ESP32 with the peripheral role compiled in, NimBLE defaults to **connectable**.
Setting only the connectable mode to non-connectable can still leave you in `ADV_SCAN_IND`.
For a true broadcast, set both:

```cpp
pAdv->setConnectableMode(BLE_GAP_CONN_MODE_NON);
pAdv->setDiscoverableMode(BLE_GAP_DISC_MODE_NON);
```

Consequences of leaving it connectable: a phone that connects **stops the advertising
entirely**, and the "attack"/beacon silently dies. That is a behavioural bug, not a radio one.

`setAdvertisementData()` **replaces** everything previously added with
`addServiceUUID()`, `setAppearance()` etc. Build one `NimBLEAdvertisementData` and set it
once; do not wrap an already-complete AD array inside manufacturer data.

`start()` returns `bool`. Check it, and count only accepted starts.

## 2. Transmit power

- `NimBLEDevice::setPower()` takes **dBm**, while `ESP_PWR_LVL_*` constants are **indexes**.
  Passing `ESP_PWR_LVL_P9` to the dBm API requests +11 dBm and gets clamped unpredictably.
- On ESP32-S3, `esp_ble_tx_power_set()` has been observed to return `0xFF` and do nothing
  (enhanced-TX rework). Use `esp_ble_tx_power_set_enhanced(ESP_BLE_ENHANCED_PWR_TYPE_ADV, 0, level)`
  and fall back to the legacy call.
- **Read back** the effective level and, better, measure RSSI with a second radio. A
  configuration value is not an emitted power. On S3 the hardware ceiling is around +9 dBm;
  asking for +21 is clamped, not granted.

## 3. Timing

- Legacy advertising interval minimum is 20 ms. The controller emits the first event
  immediately after `start()`.
- If you restart advertising faster than the interval, you are **repeating the same address**,
  not adding frames. A dwell shorter than one interval (single-digit ms) yields the most
  distinct frames; 20 ms and above yields repeats.
- The device-side counter usually counts loop iterations. Airborne frames per second is a
  different number; measure it with a second radio and label which one you quote.

## 4. Addresses

- Public vs random is part of the identity. Forcing a random peer address to public (or the
  reverse) is the classic "connect fails only for some devices" bug. Preserve the type from
  the scan result (`NimBLEAddress(addr, type)`).
- Random address types are encoded in the top two bits: static random `11`, resolvable
  private `01`, non-resolvable private `00`. A "random" address built with `0x02` is
  non-resolvable private and the controller may refuse to advertise it. Static random:
  `(mac[0] & 0x3F) | 0xC0`.
- Rotate addresses only between advertising sessions; changing mid-session confuses peers.

## 5. Scanning and identity

- Active scan returns scan responses (names); passive scan returns advertisements only.
- A device without a name is not "MAC-only garbage": keep identity and display separate.
  Never overwrite an empty name with the address — that hides the fact that GATT has not
  been queried yet.
- Resolution ladder: advertisement name → service/manufacturer data (Fast Pair `0xFE2C`,
  Apple `0x004C`, Samsung `0x0075`, Microsoft `0x0006`) → GATT `0x2A00` (device name),
  `0x2A24` (model), `0x2A29` (manufacturer) → appearance.
- Deduplicate on address **plus** address type; two devices can share a string name.

## 6. Connections and teardown

- `NimBLEClient::connect(address, deleteAttributes = true, async = false, exchangeMTU = true)`.
  The old `type` parameter is gone; the type lives in `NimBLEAddress`.
- Keep a registry of live clients. `NimBLEDevice::deleteClient()` on an object you still
  reference is a use-after-free, and it will surface as a panic in an unrelated menu.
- Teardown order: stop advertising/scanning → disconnect → delete clients → clear registry →
  `deinit()` → wait (~100 ms) before re-init. A global scan pointer left dangling makes the
  next scan touch freed memory.
- Advertise-and-hold is cheaper than start/stop per loop iteration; restart only when the
  payload or address must change.
- BLE **cannot** drop another device's existing link. Only jamming can, and jamming is
  illegal outside an authorized shielded test. Report capability honestly:
  "own links only, not other devices'".

## 7. WiFi + BLE coexistence

They share one radio and one internal DMA pool on ESP32. Symptoms of overcommit: BLE init
fails after WiFi connects, scans return nothing, or the device panics in the IPC task.

- Check the largest internal DMA-capable block before starting the second stack.
- Do not run a scan and a high-rate advertisement simultaneously and then blame the peer.
- AP+STA coexists but throughput and latency both drop; measure, do not assume.
- Wi-Fi power save adds latency to everything; disable it only when the power budget allows.
- On C6/H2 the 802.15.4 radio is a third contender for the same front end.

## 8. Sub-GHz and NFC modules

**nRF24L01+**

- Channel *n* is **2400 + n MHz**. BLE advertising channels are 2402/2426/2480 → nRF
  channels **2 / 26 / 80**. `{37,38,39}` is a classic and completely wrong mapping.
- PA/LNA modules without a bulk capacitor brown out at max power: cap the PA level or add
  the capacitor. `isChipConnected()` false + all registers `0x00`/`0xFF` means "not talking",
  not "variant unknown".
- `isPVariant()` on a dead MISO can return a false positive: two equal reads are not proof.
- Shared SPI: park every other CS high *after* UART/console init; a CS parked on the UART TX
  pin kills the console permanently.
- 2–10 MHz SPI is plenty; long dupont wires at 8 MHz+ produce intermittent register reads.

**CC1101**

- SPI + GDO0/GDO2; frequency band and `PATABLE` depend on the module variant. Verify the
  crystal (26 MHz vs 27 MHz) before trusting frequency math.
- Antenna matching matters more than register tuning; a mismatched module transmits poorly
  and receives worse.

**PN532**

- Mode is selected by DIP switches (I2C/SPI/UART) — the same board in the wrong mode looks
  dead. IRQ pin behavior differs per mode.
- 3.3 V only, and its CS line is frequently routed onto a pin that doubles as UART TX on
  small dev boards. Check the pin map before enabling.

## 9. Legal and ethical boundary

Radio transmission is regulated. Jamming, spoofing public infrastructure, intercepting
third-party traffic and replaying credentials are illegal in most jurisdictions regardless
of intent, and "it is my device" only covers your device. Test on your own hardware, in a
shielded or low-power lab setup, within the band and power limits your national telecom
authority allows. For security research, get written scope, keep captures minimal, and
report findings privately.

When a test shows "exposed but not exploited", say exactly that. A capability boundary
honestly reported is worth more than a fake success.
