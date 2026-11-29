# ResQsense - Active Execution Context

Public product overview: `README.md`. This file and `contribution-ledger.md`
keep verification status, defects and deferred work. Do not paste that
inventory into the public README.

## HW-COMPAT-04

- PARTIAL. The Cursor reference and operational paths share UART1 startup,
  OUT configuration, buffer and drain. The COM3 capture establishes parser
  rejection of `distance:0`. Its sensor-side meaning remains unresolved.
- Fixed shared ASCII framing, elapsed freshness after rejected input and
  SoftAP buffering, and the GPIO6 race that could falsely rearm an episode.
  The same health and sample drive diagnostics and the JSON snapshot. The
  Flutter integration test now completes teardown outside the fake clock.
- Host C++ 10/10, Flutter 105/105 and SQLite migration 1/1 passed. Analysis
  found 0 errors, 0 warnings and 26 infos. The pinned ESP32 build and
  debug APK build hit managed-environment blockers recorded in the ledger.
- Validate the new firmware on the confirmed UART1 RX4/TX5, 115200 8N1,
  OUT6 assembly in reference ASCII mode with diagnostics enabled. Compare
  distance and episode on USB, HTTP and the app. Short OFF bursts plus
  silence cannot qualify for rearm. Optical stays disabled. Implementation
  and verification locks restored. Publishing remains paused.

## HW-COMPAT-03R

- Monitor on COM3 showed `Radar fault: persistent-invalid-ascii` before any distance line. A rejected line now prints once as `Radar rejected: [...]`. Health stays unknown until a real `distance:` or `OFF` record; eight later rejects can still fault.
- VERIFIED SOFTWARE — PHYSICAL VALIDATION PENDING. Operational ASCII
  no longer treats a 2 s startup miss as a latched radar fault, holds a
  positive distance for 2 s so the 1 Hz snapshot can include it, and
  does not treat a short OFF burst plus silence as verified absence.
- Flutter was not modified. Flutter tests were skipped on human
  instruction. The debug APK completed anyway:
  `build/app/outputs/flutter-apk/app-debug.apk`. `local_config.h` was not overwritten.
  No flash, install, or Git mutation. Publishing remains paused.
- Physical gates A–E in the contribution ledger are PENDING. A quiet
  radar and a disconnected radar can both look like silence plus GPIO6
  LOW. Do not call that state healthy absence.

## HW-COMPAT-03

- The operational reference ASCII and reference probe paths already
  shared the 2 s settle, UART1 RX4/TX5 at 115200 8N1, default RX buffer,
  and OUT6 pull-down. When enabled, synchronous AP startup previously
  preceded the first UART drain and could consume the startup window.
  The old timeout alone cannot distinguish silence from incomplete input.
- Both paths now share the bounded UART drain and ASCII parser call.
  The reference startup services UART once before AP startup and
  restarts only a still-pending startup window after AP returns.
  Operational diagnostics are default-off via `radarAsciiDiagnostics`.
- Three OFF records followed by a 27 s gap do not demonstrate two seconds
  of continuously fresh absence. Staleness and low OUT cannot rearm.
  The 350 ms cutoff, episode rules and telemetry contract are unchanged.
- Nine host regression functions passed. Pinned firmware compilation was
  blocked before compile by PlatformIO cache permissions. Local config
  unchanged; upload and capture remain human-owned. Publishing paused.

## HW-COMPAT-02

- Human reports two successful physical ASCII probe captures on UART1
  RX4/TX5, 115200 8N1, OUT6 with pull-down. About six valid distance
  records per second and positive OUT were observed. Wi-Fi was intended
  on the second run; coexistence and operational end-to-end behavior
  are not yet established.
- Operational mode is `RadarProtocol::ascii` with
  `radarReferenceAscii=true` and both reference probe flags false.
  This reuses the 2 s nonblocking settle, default UART buffer, optional
  OUT6 pull-down, and UART-before-AP startup. Local config is unchanged.
- JSON v1 optional generic presence/distance flows through existing
  freshness and alarm ownership. Valid ASCII uses the existing episode
  rules and 350 ms expiry. SQLite v2 adds two nullable detection columns
  and the radar UI shows generic distance separately.
- Preserve the optical-disabled configuration. Publishing remains paused.
  Physical acceptance requires genuine live distance, one alarm per
  episode, acknowledgement, repeated OFF rearm, SQLite history, and
  interrupted-input recovery. Actual software command results are in
  the contribution ledger.

## HW-COMPAT-01

- Human reports RX4/TX5 received thousands of bytes with the incomplete
  prefix `Error: flashDat`, then zero bytes in later captures. Neither
  parser accepted measurements. OUT6 was LOW and USB disconnected once.
  The prefix does not establish what the full error says.
- Added an opt-in reference probe that matches the UART/OUT startup order,
  2 s settling interval and OUT pull-down. It logs bounded raw and error
  lines and reference-style OUT timing. Optional isolation keeps Wi-Fi off
  for that probe boot. Electrical confirmation and enabling the profile
  are human-owned. The local config is unchanged.
- Eight host test functions passed. Pinned firmware build exited 1 at
  the PlatformIO lock before compilation. Upload and physical verification
  are pending. Production and Flutter locks remain in force.

## HW-FIX-02

- The human reported a ready UART with zero bytes on RX18/TX19 and
  identified the assembly as RX4/TX5 with an OUT connection on D6.
  The default pin allowlist excludes GPIO4/5 because they are straps.
- Enabled a default-off, exact RX4/TX5 exception via
  `radarGpio45StrapsConfirmed`. The local header is unchanged. Enable
  the flag only after verifying logic levels and reset strap behavior.
  Keep probe mode, 115200 baud, OUT disabled, and optical disabled.
- Seven host regression functions passed with a synthetic opted-in
  header. The actual unconfirmed header failed the intended assertion.
  The single pinned build attempt exited 1 at PlatformIO's lock-file
  permission check. No firmware compile, upload or physical verification.

## HW-DEBUG-03

- The previous probe stopped UART after one ten-second report and skipped
  all periodic diagnostics if UART setup failed. That explains a source
  path to a silent late monitor; COM3 enumeration and physical UART are
  still unverified.
- Probe mode now attempts one bounded USB CDC summary per second, including
  zero-byte, disabled and UART-start failure cases. Effective local source
  uses probe, radar enabled, optical disabled, RX18/TX19, 115200 and no OUT.
  Optical-disabled polling returns before any I2C activity.
- Seven host regression functions passed. The pinned build exited 1
  before compiling because the managed shell could not write
  `.platformio/platforms.lock`. Verify the new image using unrestricted
  PowerShell and attach to the runtime USB Serial/JTAG port after ten seconds.
- No flashing, Git, production telemetry changes, or Flutter changes.
  Publishing remains paused.

## HW-FINAL

- PARTIAL. Corrected ASCII parser acceptance of text-like fragments inside
  recognized LD2410D binary report envelopes. Added an embedded-text and
  recovery regression to the existing host suite. All six test functions
  passed with the installed MinGW g++.
- Pinned ESP32-C6 build was blocked before compilation. The default
  PlatformIO cache denied its lock, and a writable-cache retry could not
  resolve GitHub for the required Arduino-ESP32 3.3.1 download. No new
  firmware artifact or memory-usage result. The existing binaries predate
  this verification attempt.
- The v1 app accepts typed radar and ASCII absence. Generic ASCII distance
  still has unknown target and cannot drive app alarms. Durable history has
  no separate generic distance field, so the contract extension was stopped
  at the schema boundary. No Flutter or local configuration edits.
- Local radar mode remains binary at 115200 8N1, UART1 RX18/TX19,
  with OUT disabled. Physical mode, cadence, sensor behavior and fresh
  build verification are pending. Locks restored. Publishing stays paused.

## HW-DEBUG-02

- Implemented bounded LD2410D engineering-frame compatibility and early
  rejection of impossible binary prefixes. UART1 startup now verifies
  the driver and logs its outcome. The ten-second probe additionally
  counts rejected parser events. Vendor and synthetic regressions added.
- Explicit binary, ASCII and probe modes remain available. Use the
  passive bench probe to identify installed-module output before selecting
  a production mode. The local configuration still selects binary.
  Supply, wiring and RX delivery were investigation assumptions.
- ASCII distance remains healthy generic presence with unknown target and
  null typed fields on JSON v1. Generic presence alarms require a separate
  contract checkpoint. See HW-DEBUG-02 in the contribution ledger.
- Host tests, pinned firmware build and runtime verification are PENDING.
  Firmware and application locks apply again. REL-02 remains paused.

## HW-DEBUG-01

- Source trace complete. The shared Overview/Live radar widget reports
  `Radar error` when the latest fresh device status carries radar health
  `2` and no target is being displayed. Radar data expiry alone cannot
  generate that health. Detailed findings are in the contribution ledger.
- Local source enables radar in binary mode on UART1, GPIO18 RX and
  GPIO19 TX, at 115200 8N1. The flashed settings, module format, signal,
  supply and actual wiring remain unconfirmed. Disabled acquisition and
  normal probe mode expose unknown health and unavailable measurements.
- Capture existing startup logs and HTTP telemetry. Confirm the radar
  supply, logic levels, ground and RX route before any wiring change or
  diagnostic upload. Use the bounded probe only if the format stays
  unresolved. Production implementation modifications: 0.
- REL-02 publishing is paused. Await explicit correction authorization.

## REL-02R

- Source publication remains blocked in the managed shell. Local `main`,
  cached `origin/main`, and the matching local `FETCH_HEAD` record point to
  `35e3a85`. The retry could not write `.git/FETCH_HEAD`, and the live
  remote query could not resolve `github.com`. No staging, commit, or push.
- Confirmed 155 tracked paths under the obsolete `resqFrontend/` tree are
  removed from the worktree. Ten Stitch design exports are present in
  `docs/stitch_resqsense_ui_ux_design_system/`. Leave the new untracked
  `firmware.zip` out of the release and preserve it locally. The prior
  credential checks and the current exclusion rules cover the intended paths.
- Resume in unrestricted PowerShell. Fetch and establish fast-forward
  eligibility before explicit staging, staged-diff review, commit, push,
  and live hash confirmation. Human verification status is recorded below.

## REL-02

- Source publication is authorized and blocked. Local `main` and the
  cached `origin/main` both point to `35e3a85`. Fetch could not write
  `.git/FETCH_HEAD`, and the read-only remote query could not resolve
  `github.com`. The live remote tip and fast-forward eligibility remain
  unconfirmed. No files were staged, committed, or pushed.
- The worktree contains the approved MVP changes and reference-app cleanup.
  The Android launcher label is `ResQ`. The targeted checks found no
  credential or generated artifact candidates in the index and nonignored
  release paths, and no matching sensitive filenames in reachable local
  history. Firmware provisioning, local SDK and signing configuration,
  caches, and build outputs are excluded.
- The human approved the frontend and reported 0 analysis errors, 0 warnings,
  and 26 informational diagnostics. Final regression, Android and firmware
  builds, and physical validation remain PENDING. REL-02 is source
  publication only. Backend and firmware locks apply.

## QA-01

- Human analysis reported 1,397 issues, predominantly inside the
  independent reference app. Removed that app from the working tree.
  Its nine Stitch HTML exports and design guide are preserved under
  `docs/stitch_resqsense_ui_ux_design_system/`.
- Archived the original tree, including ignored release APKs and debug
  symbols, in `%LOCALAPPDATA%/Temp/ResQsense-QA-01-resqFrontend`.
- Fixed both alarm-test callback return warnings and targeted frontend
  lints. Framework deprecations and backend informational lints are
  deferred. Human analyzer and regression reruns remain PENDING.

## OPT-01A

- OPT-03 implemented as two awaited direct SQLite inserts with the same
  conflict policies. History verification is PENDING. The complete
  backend lock applies again.
- OPT-01 is deferred pending a human-provided baseline trace. All other
  optimizations remain deferred.

## OPT-00

- Source-only assessment complete. The prioritized manifest is in
  `docs/IMPLEMENTATION_PLAN.md`. The smallest follow-up candidate is
  to suppress covered-shell telemetry builds while App Info is open.
  Freshness timers and SQLite writes merit separate approval. Profile
  before changing firmware scheduling or distribution dependencies.
- Human reports ESP32 flashing, SoftAP operation and application
  connectivity. Physical radar acquisition remains unresolved. Optical
  acquisition is disabled. No performance measurements or verification
  ran in this checkpoint. Production code and dependencies are unchanged.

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

## Git at DOC-README handoff

- Local `main` HEAD `baca759` (`firmware for esp`) at documentation
  rewrite. DOC-README changed `README.md`, `context.md`,
  `contribution-ledger.md` only; uncommitted. App and firmware paths
  were not edited in that pass. No staging, commit or push.
- STOP. Physical/app verification remains human-owned. CP-07B remains
  unauthorized unless a later prompt grants it.
