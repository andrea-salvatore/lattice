# LATTICE Project Status (Agent Reference)

Status date: 2026-12-30. Version 0.3.0, Rattle-only application (`0.3.0-rattle`), core `lattice_core/1.0.0`.

## Current state

- **Rattle-only migration complete:** all Python application layers, tests, scripts and tooling removed (`PY_REMAINING=0`); app/CLI/TUI/services/storage/integrity/reports/config/tests all in `app/src/*.rt`. POSIX shell only for lifecycle/build/test.
- **Core:** 12 contract functions, 17 `ensures`, 13 `requires`; `//core:lattice_core` proof-checking build exits 0; `//core:lattice_core_test` 9/9 fresh pass. `PROVED` confined to these contracts.
- **Application tests:** `//app:lattice_app_test` 54/54 fresh pass, including atomic JSON saves (unique temp names, `sync_all()`, cleanup), storage advisory `records.lock`/`audit.lock`, audit head/genesis/filename/sequence validation and concurrent appends, formal canonical-document vs raw-file SHA-256 distinction and observer privacy/provenance fields; CLI/TUI/subsystem smoke executed; bounded workloads, demo, doctor, security/formal checks exercised.
- **Launcher/installer/test engine:** implemented and executed; per-user install at `~/.local/bin/lattice` with terminal desktop entry; launcher `-h`/`--help`/`help` uses current built binary help or launcher usage fallback without building/toolchain; shared Fedora 45 engine `scripts/lattice_test_completo.sh` with systemd user scope, `SOLO_LATTICE`/`JOBS`, cached-vs-fresh distinction, LATTICE vs upstream separation, safe sanitization with empty root, `NOT EXECUTED` prerequisite -> overall `BLOCKED`, sanitized Desktop report.
- **Documentation/localization:** README, docs, instructions, schemas rewritten in English for Rattle-only architecture; root `reports/` sealed historical bundles unchanged byte-for-byte, local-only and excluded from publication by root-anchored `/reports/` (never tracked/published).
- **Evidence/certificate:** English sanitized evidence and `docs/verification/verification_certificate.v1.json` (generated `2026-12-30T09:12:18.783Z`) regenerated from genuine final runs using POSIX shell + `/usr/bin/jq` + Rattle only; `lattice formal verify` checks `63` evidence/source files, reports canonical-document and raw-file SHA-256 separately and passes; must stay consistent with current source/evidence.
- **Executed verification:** installed launcher lifecycle test PASS=22 FAIL=0; 12-area/subsystem CLI smoke PASS=83 FAIL=0; TUI smoke all 12 areas PASS; copied standalone `SOLO_LATTICE=1 JOBS=2` engine run PASSED (10 passed, 1 upstream skipped, cached labels); installed launcher `test --fresh` PASSED (fresh labels, systemd scope applied); `NO_SCOPE=1` PASSED with fallback reported; `lattice test --full` ran all 10 LATTICE checks PASSED and reported upstream Rattle `//...` FAILED (exit 1 after 2,077,323 ms, 4,086 passed, 6 FFI targets failed to build: four `callbacks` targets due to `call_once` conflicting with glibc, two static `images` targets missing `-lc`/`-lstdc++`/`-lm`).

## Verified environment

Fedora Linux 45 Workstation x86_64, kernel `7.3.11-300.fc45.x86_64`, 8 logical CPUs, ~15.4 GiB RAM, Bazel 9.4.0, external Rattle/AnTT checkout commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`. Host system Python may exist but is never invoked by LATTICE.

## Known limitations / open items

- Only enumerated core contracts are `PROVED`; no whole-program proof; app is `TESTED`.
- Twin physical validity/generalization `UNVERIFIED`; thermal/power/NUMA/cache models absent; uncalibrated domains `unavailable`.
- Observer sources are kernel-reported; physical authenticity `UNVERIFIED`; no raw hostname/MAC/serial collection.
- GPU execution/telemetry unavailable; faults simulated only; causal analysis descriptive only.
- Integrity tamper-evident relative to manifests/audit chain, not signed/authenticated; storage uses advisory locks for cooperating writers (not multi-user security), atomic synced JSON writes and audit head validation, with no transactions, encryption, signatures or retention.
- No GUI/HTTP/SQLite/Python/PDF export/telemetry daemon.
- External upstream Rattle full `//...` suite is not green at the recorded checkout (final run: exit 1 after 2,077,323 ms, 4,086 tests passed, 6 FFI test targets failed to build: four `//tests/ffi/callbacks` targets fail compiling `callers.c` because `void call_once(void *)` conflicts with glibc `void call_once(once_flag *, void (*)(void))`, and two `//tests/ffi/images` static targets fail CppLink with missing `-lc`, `-lstdc++`, `-lm`); LATTICE has no FFI usage, reports honestly in `lattice test --full`, checkout unmodified.
- Historical sealed root `reports/` bundles remain original-language/historical, local-only, unmodified and excluded from publication by `/reports/` (never tracked/published).
- No Git repository/remote; no commit/push/publish without authorization.
