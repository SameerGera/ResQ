# ResQsense - Active Execution Context

Public product overview: `README.md`. This file and `contribution-ledger.md`
keep verification status, defects and deferred work. Do not paste that
inventory into the public README.

## HW-04

- HW-04R confirmed the persisted binary/ASCII runtime, configuration and
  bounded UART probe. Added parser and mapping regressions and documented
  bench mode selection in `firmware/README.md`. Optical remains disabled
  by default and in the current local configuration.
- ASCII distance provides unclassified presence. JSON v1 leaves the
  target unknown and typed measurements null, so the app cannot display
  that distance or raise a detection alarm in ASCII mode.
- All 240 protected application paths matched the original HW-04
  entry-state SHA-256 manifest digest. Compilation, tests, upload and
  physical UART identification remain PENDING.
- Publish preparation excludes the local Python environment, PlatformIO
  outputs, credential header and hardware-team reference sketch.

## HW-02

- Standalone firmware implemented in `firmware/`. See `firmware/README.md`
  for the exact environment, proposed wiring, sources and staged verification.
- Radar uses the D protocol's 115200 baud default. Both sensor buses are
  opt-in pending wiring checks. Optical thresholds are provisional and
  SpO2 remains null pending a locally calibrated curve.
- Source-only review checked the frozen JSON field names and build/config
  paths. All 240 protected application paths matched the entry digest.
  Firmware compilation, tests, flashing and physical behavior remain PENDING.

## HW-01

- Protocol extracted from the frozen Flutter decoder and HTTP client.
  The human approved the production frontend for MVP.
- The missing hardware-team firmware blocked HW-01 implementation.
  HW-02 authorized standalone implementation. The contract and original
  verification gates remain in `docs/HW-01.md`.

## CP-07B

- Implemented at source. The human confirmed CP-07A installed and launched.
  The CP-07B APK and on-device screenshot comparison are PENDING.
- The five production destinations use the supplied Stitch tokens and nine
  HTML variants. The original exports and reference project were preserved.
- No protected backend changes appeared in the checkpoint-entry or final Git
  status. The scoped final diff was empty. The transient entry hash file was
  unavailable from a subsequent shell.
- Missing bundled fonts use offline platform fallbacks. Probe details use
  the actual SSID and HTTP endpoint. Disconnect is shown in place of Pause
  because it is the existing supported action.

## CP-07A

- Implemented at source. Human reports successful application compilation
  before integration. Final SEC-QA test-suite and CP-07A runtime results
  remain PENDING.
- Production `lib/main.dart` now uses the supplied design in `lib/frontend/`
  with one app-owned repository. `lib/main_wifi_diagnostic.dart` is independent.
- Frontend limitations are documented in `docs/FRONTEND_CONTRACT.md`.
  Backend files, diagnostic, dependencies, configuration and existing tests
  remain frozen. Backend lock persisted in AGENTS.md and checkpoint instructions.
- CP-07A human verification commands remain in the contribution ledger.

## SEC-QA-03

- Human `flutter test` reported 95 passed and 1 failed in approximately
  8 seconds. Previous failures were absent. The remaining failure was
  the oversized-body `decodeRejected` assertion.
- The oversized fixture now completes early stream cancellation inside
  the fake-async zone. The original `Stream.value` cancellation used a
  shared root-zone future that the test pump did not drain.
- Production transport is unchanged. The targeted human rerun is PENDING.

## SEC-QA-02

- Source corrections applied. Human `flutter test` before this patch
  reported 58 passed and 8 failures in approximately 35 seconds.
  SEC-QA-01 remains PARTIAL. The SEC-QA-02 rerun is PENDING.
- Detection validates nullable inputs before constructing the boot key
  or updating episode tracking. The detection test imports the
  production result type and checks that a stale packet cannot consume
  a later eligible alert.
- The four Wi-Fi tests explicitly dispatch the initial zero-duration
  poll timer under Flutter's fake clock. Production transport is unchanged.
- Run the affected-test command recorded in the SEC-QA-02 ledger entry.

## SEC-QA-01 handoff

- Status: source corrections and targeted regression cases implemented.
  Analysis, tests, debug APK and physical probe acceptance are PENDING.
- At SEC-QA-01 the active backend included CP-03M SoftAP transport, CP-04
  optical assessment, CP-05 recovery and CP-06 SQLite.
- Active diagnostic: `lib/main_wifi_diagnostic.dart`.
- Findings and regression scope: `contribution-ledger.md` (SEC-QA-01).
  Exact commands and device procedure: `docs/SECURITY.md`.

## Pending and blocked

- Preserve prior Android build failures, including the obsolete BLE-entry
  failure. Human reports a successful pre-integration build. The CP-07A
  production and diagnostic builds are PENDING.
- Provisional firmware JSON and sensor acquisition semantics need confirmation.
  Telemetry authentication is BLOCKED on a firmware agreement and provisioning.
  Cross-process anti-replay, firmware rate limiting and advisory review are pending.
- SQLite startup waits at most two seconds for recent-history hydration before
  connecting. If the wait expires, the app monitors without restored deduplication
  and reports a storage error. SQLite execution and durability remain PENDING.

## Git

- Local `main` HEAD `baca759` (`firmware for esp`) at documentation
  rewrite. DOC-README changed `README.md`, `context.md`,
  `contribution-ledger.md` only; uncommitted. App and firmware paths
  were not edited in that pass. No staging, commit or push.
- STOP. Physical/app verification remains human-owned. CP-07B remains
  unauthorized unless a later prompt grants it.
