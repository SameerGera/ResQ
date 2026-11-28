# ResQsense security and verification

SEC-QA-01 status: source corrections implemented. Android execution,
firmware interoperability, advisory review and physical acceptance are pending.

## Threat model

The phone connects to a single ESP32 SoftAP and the app polls over
cleartext HTTP. A lookalike AP, an unexpected network route or a peer on
the local network can supply, observe or modify telemetry. SSID and IP
identify the expected route. Device identity is unauthenticated.
Locally stored detections and optical measurements are sensitive.

## Implemented controls

- The app uses only `http://192.168.4.1/telemetry`, bypasses proxies,
  refuses redirects and compressed responses, and scopes Android
  cleartext to that host. The diagnostic accepts the approved URI.
- One foreground request at a time and at least one second between
  starts. A three-second deadline covers connection, headers and body.
  The body cap is 16 KiB. HTTP 429 uses the longer of exponential
  backoff and a valid Retry-After, capped at five minutes. Cancelled
  requests cannot publish into a later session. Reconnect preserves
  any unexpired cooldown.
- The app validates envelope, sequence, boot ID and sensor fields.
  Duplicates and obsolete packets cannot extend freshness. In-process
  ordering survives reconnect and remembers the last 32 retired boot
  IDs. Alarm deduplication restores the most recent persisted episodes
  when SQLite initialization succeeds within the startup window.
- SQLite is in app-private storage. Android cloud backup is disabled
  and Android 12+ backup and device-transfer rules exclude database
  files. The launcher activity is exported for launch. The app
  declares Internet and vibration permissions. App diagnostics use
  fixed error text for native and storage failures and omit raw
  telemetry bodies.
- Publishing uses the repository's HTTPS remote. The project has no
  tracked publishing workflow or signing credentials. The Android
  release build no longer uses the debug signing key.

## Firmware-dependent controls and residual risks

- **BLOCKED — telemetry authentication.** Agree on per-device keys,
  secure provisioning and rotation, an unambiguous message format,
  and replay protection covering sessions and app restarts before
  adding HMAC-SHA256. HMAC supplies authenticity and integrity.
  Telemetry remains readable with cleartext HTTP.
- **PARTIAL — anti-replay.** Ordering is in memory, and a new boot ID
  is accepted as a reboot claim. Ordering cannot recognize a freshly
  forged packet, an evicted boot ID or an old packet on a fresh app
  process. Recent SQLite history helps suppress duplicate alarms when
  restored in time. A storage timeout or failure leaves deduplication
  limited to the current process.
- **PENDING — sample freshness.** Confirm sequence width, boot ID
  lifetime, contact/detection counters and how sensor sample age is
  reported. The app measures age since acceptance of an eligible
  publication. A new publication does not prove a new sensor sample.
- **PENDING — ESP32 enforcement.** Limit concurrent clients and
  requests per client on the firmware. Return HTTP 429 with
  Retry-After for excessive polling and serve current snapshots with
  `Cache-Control: no-store`. Client throttling cannot enforce a server
  policy.
- SQLite has no app-level encryption. A rooted or compromised phone
  can expose records. After abrupt process death, only committed
  writes survive. A stalled or unavailable store can leave events in
  memory and raises a diagnostic storage error.
- Password hashing is not applicable. Google OAuth is deferred.
- **PENDING — dependency advisories.** Review the current advisories
  for `pubspec.lock` using an up-to-date scanner. The checkpoint
  reviewed local versions, package resolution and Android plugin
  requirements.

## Human-owned publishing credentials

Create a short-lived fine-grained PAT only if needed. Select the
`SameerGera/ResQ` repository. Grant Contents read/write and Metadata
read. Add permissions only for a specific publishing operation that
requires them. Store the token in the OS credential manager and keep
it out of repository files, remote URLs, commands and logs. In any
future GitHub Actions publishing workflow, prefer the scoped
`GITHUB_TOKEN` and grant write permissions only to the publishing job.
Configure production signing separately with an access-controlled key.

## Human-owned verification

From the repository root:

```powershell
flutter pub get
flutter analyze
flutter test test/core/alarm_service_test.dart test/core/reliability_test.dart test/core/wifi_telemetry_service_test.dart test/data/history_codec_test.dart test/domain/assessment_engine_test.dart test/domain/detection_engine_test.dart test/protocol/json_telemetry_decoder_test.dart
flutter build apk --debug -t lib/main_wifi_diagnostic.dart
adb devices
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -n com.example.resqsense/.MainActivity
apkanalyzer manifest print build/app/outputs/flutter-apk/app-debug.apk
osv-scanner scan source -L pubspec.lock
```

1. Join the actual ESP32 AP in Android Wi-Fi settings and keep the
   connection if Android reports no Internet. Connect in the
   diagnostic. Record firmware version and confirm the endpoint,
   sequencing, valid channels and missing-field behavior. An
   unapproved endpoint must be rejected before a request is sent.
2. Trigger moving and stationary radar episodes and acknowledge one
   alarm. Presence must remain visible after acknowledgement. Drop
   Wi-Fi and rejoin the same powered device. Check retry timing and
   confirm no repeated alarm for the observed episode. Trigger a new
   episode, then power-cycle the ESP32 and verify that the new boot ID
   permits a fresh alert. Background and resume the app and
   disconnect while recovering. Confirm outputs stop and the display
   can sleep after monitoring ends.
3. With radar clear, test optical contact, loss of signal, stale
   telemetry and normal contact removal. Confirm lost live values,
   labeled history and interrupted records if the app backgrounds or
   the probe reboots before a valid contact end. Optical history and
   radar alerts should operate independently.
4. Confirm persisted counts, then force-stop without clearing data
   and reopen, using the commands below. Verify counts and rows
   survive, an active record becomes interrupted, and the latest
   stored detection does not replay its alarm. Record any storage
   errors, APK manifest differences, and advisory results.

```powershell
adb shell am force-stop com.example.resqsense
adb shell am start -n com.example.resqsense/.MainActivity
```
