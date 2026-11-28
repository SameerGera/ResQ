# ResQsense ESP32-C6 firmware

HW-02 implements the [frozen v1 app contract](../docs/HW-01.md).
Firmware compilation, upload and every real-sensor result remain pending.

## Toolchain

- PlatformIO Core 6.1.18. Platform pin: pioarduino Espressif32
  `55.03.31-1`, Arduino-ESP32 3.3.1, ESP-IDF 5.5.1.
- Environment `smartelex_c6_pico`. The generic
  `esp32-c6-devkitc-1` Arduino target is a compatibility base for this
  SmartElex ESP32-C6-MINI-1-N4, with explicit 4 MB DIO settings and native
  USB Serial/JTAG CDC. No vendor-specific PlatformIO board ID is assumed.
- Uses Arduino HardwareSerial, Wire and Wi-Fi, ESP-IDF RNG and timer, and
  nonblocking lwIP sockets. No third-party sensor library is linked.
  The ncmreynolds LD2410 family library was evaluated, but the D-specific
  format and baud are used directly. Oxullo Arduino-MAX30100 1.2.1 was
  evaluated, but this firmware uses bounded I²C reads and explicit FIFO,
  overflow, contact and sample validity handling. Both low-level
  drivers are implemented against the manufacturer documents.

## Proposed wiring, unverified on the assembly

Keep both sensor flags false until continuity, voltage and pin labels are
checked on the actual revisions. The firmware never initializes the
disabled sensor buses. GPIO numbers are also overridable in local config.

| Signal | Proposed connection | Electrical requirement |
| --- | --- | --- |
| Radar TX → ESP RX | Radar TX to Pico D18 / GPIO18 | Probe the radar output and confirm 3.3 V logic before a direct link. Use level translation if the actual revision requires it. |
| ESP TX → radar RX | Pico D19 / GPIO19 is reserved for UART1 TX. Leave the radar RX wire unconnected for the read-only firmware. | No radar commands are issued. D19 is driven only when radar wiring is enabled. |
| Radar power | Radar supply pin to a verified regulated source, ground to common GND | Hi-Link lists 3.0–3.6 V or 4.5–5.5 V and about 50 mA typical. Use the range applicable to the module revision and supply headroom. |
| MAX30100 SDA | Pico D6 / GPIO6 to breakout SDA | Verify pull-ups and logic on both sides. Use a bidirectional level translator if the breakout does not expose an ESP-compatible I²C bus. |
| MAX30100 SCL | Pico D7 / GPIO7 to breakout SCL | Same as SDA. Use documented breakout power, ground and pull-ups. |
| MAX30100 power | Confirmed breakout supply and common GND | Bare chip uses nominal 1.8 V core and 3.3 V LED supply. Breakout VIN and pull-up rails vary. Establish them from the actual PCB before connecting. |
| MAX30100 interrupt | Left unconnected | FIFO is polled. |

Do not connect 5 V logic or pull-ups directly to ESP32 GPIO. The proposed
pins leave GPIO4, 5, 8, 9 and 15 straps, GPIO12/13 USB, UART0 GPIO16/17,
Pico expander GPIO22/23 and flash routing alone. Use USB-C with a data
cable. The SmartElex manual notes the reset button is disabled on this
Pico. If native USB download fails, use Espressif's GPIO9 download-mode
procedure and power-cycle the board with GPIO9 released after upload.
Use a separately verified supply arrangement for sensors and join grounds.

LD2410D UART is **115200 8N1** by the D V1.01 protocol. Its document
does not publish a supported baud-change table. Set `local.radarBaud`
only if the attached module's actual setting is known.
MAX30100 uses 7-bit I²C address `0x57`, fast-mode bus at 400 kHz and both
optical channels at 100 SPS. Opt-in polls at 5 ms with a 4 ms Wire timeout
and reads at most six FIFO samples per poll.

## Operation and limits

- Radar validates report framing, mode, length, tail and target. Normal
  and the documented 35-byte engineering payload are accepted. A lack
  of fresh reports invalidates radar after 350 ms. Only sustained
  healthy absence for at least 2 seconds rearms detection.
- Optical rejects failed I²C transfers, wrong part ID, FIFO overruns,
  clipped IR and stale samples. It clears signal state after a gap, uses
  IR hysteresis to track contact, and estimates heart rate only after
  three consistent pulsatile periods. ADC contact thresholds (8000/6000)
  and signal gates are provisional. Check contact and estimates as an
  engineering prototype on the actual breakout.
- Estimated SpO₂ uses red/IR normalized pulsatility and only evaluates a
  locally supplied, independently calibrated quadratic over its valid
  ratio range. Without that curve, SpO₂ stays `null`. Enable
  `local.spo2` using the confirmed ratio bounds and coefficients in
  `OpticalCalibration`. No default saturation conversion is claimed.
- Both sensors are serviced independently of requests. One loop publishes
  a complete snapshot every 1000 ms. Values expire from actual sample
  age. A 128-bit hex boot ID uses ESP32 hardware RNG after Wi-Fi starts.
  The per-boot sequence wraps at 65536 and advances only on publication.
  Repeated successful GETs for a snapshot reuse its bytes.
- One station and one handled socket at a time. HTTP accepts only the
  exact GET route, enforces a 1536-byte header cap and a 900 ms session
  deadline, and closes connections after serving. A 750 ms probe-wide
  minimum between successful GET admissions throttles the one station
  across reconnects and IP changes. Excess GETs receive 429 and
  `Retry-After: 1`. The JSON buffer is 768 bytes. Requests never run
  sensor acquisition or serialization.
- The AP starts only with an explicit 8–63 character local passphrase
  and checks the driver-reported WPA2/WPA3-compatible mode. The passphrase
  stays out of versioned source and logs. It is part of the local build
  and should be protected with the binary. v1 still uses plaintext HTTP
  without application-level telemetry authenticity. No cloud or HMAC.
  It cannot signal individual sample ages within the v1 JSON schema.

## Radar UART format check

The hardware-team reference sketch reads `distance:<cm>` at 115200
baud. The [ESPHome field report](https://github.com/esphome/esphome/issues/16370)
also shows `OFF`. Select the format observed on the actual module.
The default `RadarProtocol::binary` preserves typed target states,
immediate eligible detection and the two-second healthy absence rearm.
Neither path sends radar configuration commands.

Confirm power, common ground and UART logic levels first. Keep the
default RX18/TX19 unless confirmed wiring requires other approved pins.
The sketch's GPIO4/5 are ESP32-C6 strapping pins. Its proposed I²C18/19
also overlaps the default UART. Leave `radarOut = -1` unless the OUT
signal is electrically verified on a free supported input. OUT is
sampled only by the diagnostic. Leave `opticalWiringConfirmed = false`.

Set `local.radarWiringConfirmed = true` and
`local.radarProtocol = RadarProtocol::probe` in `include/local_config.h`
after checking the wiring. Build, upload and open the serial monitor using
the commands below. Reset the board with the monitor open, then move and
remove a target within ten seconds. The single `Radar probe 10s` line
reports frame and record counts, the first 16 bytes in hex, last ASCII
distance and optional OUT levels. All radar telemetry is unavailable in
probe mode. Select `RadarProtocol::binary` for valid binary frames or
`RadarProtocol::ascii` for valid text records, then rebuild and upload.
Mixed or zero parser counts are inconclusive.

ASCII accepts complete LF or CRLF records with positive distances up to
65534 cm, or exact `OFF` for absence. A fresh distance record emits
`health=1`, `target=255`, null typed distances and energies, and no
detection episode. The v1 app cannot display generic distance or alert
on unclassified presence. A fresh `OFF` emits `target=0`. Sparse
messages become stale after 350 ms and may fall between 1 Hz snapshots.
UART silence or an OUT level cannot establish valid absence.

## Human verification

Run from the ResQsense repository root. Enter your own passphrase in the
new local header before building. Keep sensor flags false for the first
ESP32-only boot. Then enable each bus after confirming its wiring and
repeat build and upload. Do not overwrite an existing local config.

```powershell
Set-Location firmware
# If the existing Python 3.12 virtual environment needs PlatformIO:
& .\.venv\Scripts\python.exe -m pip install "platformio==6.1.18"
if (!(Test-Path include/local_config.h)) {
    Copy-Item include/local_config.example.h include/local_config.h
}
notepad include/local_config.h
& .\.venv\Scripts\python.exe -m platformio run -e smartelex_c6_pico
& .\.venv\Scripts\python.exe -m platformio device list
$probePort = Read-Host 'SmartElex Pico COM port'
& .\.venv\Scripts\python.exe -m platformio run -e smartelex_c6_pico -t upload --upload-port $probePort
& .\.venv\Scripts\python.exe -m platformio device monitor -e smartelex_c6_pico -p $probePort
```

1. Check supplies, logic levels, grounds and pins against the table.
2. Boot with sensors disabled. Confirm the USB boot log and the protected
   AP. With no password configured the AP should stay off.
3. With radar enabled, check moving and stationary readings. Keep a
   target present and verify that its episode stays fixed. Remove it
   until the radar reports two continuous seconds of healthy no-target
   frames, then re-enter and verify one new episode.
4. With optical enabled, confirm candidate/acquiring, valid stable pulse,
   poor-signal behavior and removal. Confirm no live optical numbers after
   release. SpO₂ remains null unless independently calibrated.
5. Join `ResQsense-01` on the inspection client and run these requests.
   Rapid requests can be throttled. Across allowed requests about one
   second apart, verify complete v1 snapshots, independently reported
   sensor health, sequence changes only at publication, and null fields.
6. Interrupt Wi-Fi, reboot and isolate each sensor in separate tests.
   Verify recovery, new boot identity, and continued operation of the
   healthy sensor. Use the existing Flutter APK's **Connect to Probe**
   control and check detection, acknowledgement and local history.

```powershell
curl.exe --include --max-time 3 http://192.168.4.1/telemetry
curl.exe --include --max-time 3 http://192.168.4.1/telemetry http://192.168.4.1/telemetry
```

Optional deterministic tests if a host C++17 compiler is available:

```powershell
g++ -std=c++17 -Iinclude test/pure_logic.cpp -o "$env:TEMP/resqsense-pure.exe"
& "$env:TEMP/resqsense-pure.exe"
```

## Sources

- [SmartElex Pico board manual and pinout](https://robu-prod-media.s3.ap-south-1.amazonaws.com/uploads/2025/10/SmartElex-ESP32-C6-Mini-1-N4-Pico-Development-Board-1.pdf)
- [Espressif ESP32-C6 datasheet](https://www.espressif.com/sites/default/files/documentation/esp32-c6_datasheet_en.pdf) and [USB Serial/JTAG reference](https://docs.espressif.com/projects/esp-idf/en/stable/esp32c6/api-guides/usb-serial-jtag-console.html)
- [PlatformIO ESP32-C6 target](https://docs.platformio.org/en/latest/boards/espressif32/esp32-c6-devkitc-1.html), [pioarduino version matrix](https://github.com/pioarduino/platform-espressif32) and [pinned platform](https://github.com/pioarduino/platform-espressif32/releases/tag/55.03.31-1)
- [Hi-Link LD2410D product](https://hlktech.net/index.php?cateid=768&id=1376), [Hi-Link LD2410D protocol V1.01](https://www.rajguruelectronics.com/Product/33427/190126150221.01.pdf), and [LD2410 family Arduino library](https://github.com/ncmreynolds/ld2410)
- [Analog Devices MAX30100](https://www.analog.com/en/products/max30100.html), [MAX30100 datasheet](https://www.analog.com/media/en/technical-documentation/data-sheets/max30100.pdf), and [Arduino-MAX30100 driver](https://github.com/oxullo/Arduino-MAX30100)
- [Espressif Wire](https://docs.espressif.com/projects/arduino-esp32/en/latest/api/i2c.html), [Arduino Wi-Fi SoftAP](https://docs.espressif.com/projects/arduino-esp32/en/latest/api/wifi.html), and [ESP32-C6 RNG](https://docs.espressif.com/projects/esp-idf/en/stable/esp32c6/api-reference/system/random.html)
