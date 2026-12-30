# LATTICE — Master Specification

**Verified Cyber-Physical Intelligence Platform — Rattle-only terminal edition (0.3.0)**

This document is the authoritative project specification for LATTICE 0.3.0. It describes the implemented Rattle-only architecture and the acceptance rules that govern further work. Historical v0.2.0 Python/SQLite/HTTP/GUI implementation and v0.1.0 baseline details are superseded; see `CHANGELOG.md` for history and `docs/` for detailed engineering documents.

## 1. Vision

LATTICE is a local, single-host research platform that helps an operator understand the relationship between a Linux machine's observed behavior, a calibrated Digital Twin, controlled experiments, simulated fault scenarios, formal verification status and integrity evidence. It must be epistemically honest: it distinguishes what was observed, derived, simulated, assumed, proved, tested, unverified or failed, and never upgrades one category into another.

The platform is intended for:

- read-only observation and inventory of real hardware/OS state;
- calibration and bounded simulation of a workload-specific Digital Twin;
- controlled, bounded experiments and comparisons;
- simulated-only fault exploration;
- mechanically checked formal contracts for a small pure core;
- tamper-evident bundles, audit trails and verification certificates;
- descriptive causal analysis with speculative hypotheses;
- research notes, sessions, reports and configurable terminal workflows.

## 2. General goals and acceptance criteria

1. **Rattle-only application**: all application logic, CLI, TUI, services, storage, integrity, reports, config and tests are Rattle (`#![dialect(Rust)]`). No Python as runtime, backend, adapter, hidden engine, test framework or GUI backend.
2. **Minimal OS boundary**: POSIX shell only for lifecycle/build/test operations Rattle lacks (root/dependency discovery, Bazel/Rattle invocation, process launch/signals, session verification, systemd user scope, per-user install, test orchestration). Shell scripts contain no application logic and no second app implementation.
3. **Complete terminal workbench**: CLI subcommands and line-oriented interactive TUI with parity for all 12 areas: Overview, Hardware Explorer, Live Telemetry, Digital Twin, Experiment Laboratory, Fault Injection Laboratory, Formal Verification, Security & Integrity, Causal Analysis, Research Workbench, Reports & Sessions, Settings. Real Rattle services only; unavailable features explicit; no mocks or static telemetry.
4. **Honest verification**: `PROVED` is claimed only for enumerated pure Rattle/AnTT core contracts with a consistent certificate and passing proof-checking build. Application modules are `TESTED` or `UNVERIFIED`; no whole-program proof is claimed.
5. **Safety**: read-only observation, bounded in-process workloads, loopback-only network, private temp file for storage workloads, simulated-only faults, no sudo/privileged operations, no destructive stress without explicit authorization.
6. **Data integrity**: Rattle-native structured-file storage with hash-chained audit log; SHA-256/Merkle manifests; sealed bundles; no manual hash edits; historical sealed reports preserved byte-for-byte.
7. **English localization**: all current source identifiers/comments/errors/UI/tests/configs/schemas/docs/instructions/reports/evidence are English. Only sealed historical `reports/` remain original-language/historical; root `reports/` is local-only, excluded from publication by root-anchored `/reports/`, and never tracked or published.
8. **Reproducible Fedora 45 verification**: one shared test engine for `lattice test`, `lattice test --full` and standalone/copied use; resource-limited via systemd user scope where available; cached vs fresh distinction; honest statuses and sanitized Desktop report; evidence/certificate generated using POSIX shell + `/usr/bin/jq` + Rattle only.
9. **GitHub-ready hygiene**: targeted `.gitignore` with explicit root `/reports/` exclusion, safe `.env.example`, no secrets/personal paths in current docs/evidence; no Git commit/push/publish without explicit authorization (workspace is not a Git repository).

## 3. What LATTICE must not claim to be

- Not a security product, certification, compliance tool or signed-attestation system.
- Not a whole-program formally verified system. Only enumerated pure core contracts are `PROVED`.
- Not a general physical simulator or a general Digital Twin accuracy claim. The demo compares one calibrated workload on one host/session.
- Not a real fault-injection framework; faults are simulated on abstract Twin values with `host_effects: none`.
- Not a causal inference system; analysis is descriptive with `SPECULATIVE` hypotheses and `causal_claim: not_established`.
- Not a network service, HTTP Workbench, browser UI, GUI application, SQLite/DB-backed service, telemetry daemon or Python application in 0.3.0.
- Not a guarantee of physical truth or kernel/sensor/driver/firmware authenticity (`UNVERIFIED`); not a signature/trusted-root system (integrity is tamper-evident relative to stored manifests/audit chain, not authenticated).
- Not a claim that external upstream Rattle `//...` is green when its recorded status is non-zero.

## 4. Architecture

```text
Terminal UI (app/src/tui.rt) + CLI (app/src/cli*.rt, main.rt)
        |
Rattle application services (app/src/*.rt)
  observer, workloads, twin, experiments, faults, formal,
  security, integrity, sha256, storage, causal, report, demo,
  config, json, time, util
        |
Verified Rattle core (core/src/lib.rt) + AnTT specs/proofs
        |
Minimal POSIX shell boundary (bin/lattice, scripts/*.sh)
  lifecycle, build, session, systemd user scope, installer, test engine
```

### 4.1 Verified core — Rattle and AnTT

- Files: `core/src/lib.rt`, `core/specs/Lib.antt`, `core/proofs/Lib.antt`, `core/BUILD.bazel`.
- Pure total functions, no I/O, `#[targets("x86_64-linux")]`; `#[total]`, `requires`/`ensures` contracts.
- 12 contract functions, 17 `ensures`, 13 `requires`: `MetricKind::{from_code, code, unit, max_plausible, validate}`, `Unit::code`, `memory_used_kib`, `ratio_ppm`, `predict_runtime_ns`, `abs_diff_u64`, `relative_error_ppm`, `within_tolerance_ppm`.
- `//core:lattice_core` runs the Rattle/AnTT proof checker; `//core:lattice_core_test` runs 9 Rattle tests.
- `PROVED` scope is limited to these contracts when the certificate matches current core counts and records `core_build_exit_code: 0`. Bounds are engineering plausibility limits, not physical guarantees.

### 4.2 Physical Intelligence Observer

- `app/src/observer.rt`: read-only in-process `/proc`, `/sys`, `/etc/os-release` capture.
- Emits `lattice.observer.capture.v2`: system facts, inventory (CPU counts/model/frequency/cache, memory/swap, thermal zones, block/root filesystem, network interfaces, DRM GPU discovery, power/battery availability, process count, privileges), 11 typed observations (`CpuLogical`, `CpuOnline`, `CpuCurrentKHz`, `CpuMaxKHz`, `TempMilliC`, `MemTotalKiB`, `MemAvailableKiB`, `MemUsedKiB`, `CpuBusyPpm`, `Load1Milli`, `UptimeSeconds`), optional `/proc/stat` snapshot, privacy and source diagnostics.
- Values carry `value` or `null`, `availability`, `quality`, `epistemic`, core `validation_bound`/`validation_status`, notes. Missing sources are `unavailable`, never zero.
- Privacy and provenance: raw hostname redacted (not collected); `system_id` is a truncated SHA-256 pseudonym; machine-id is never emitted in clear text and contributes only to `system_id`; MAC addresses, serials and clear-text hardware UUIDs are not collected. Explicit privacy text appears under network inventory; `sources.read_only`, `adapter.mode: read_only`, `epistemic_class: OBSERVED` and UTC capture timestamps are emitted and tested.

### 4.3 Digital Twin

- `app/src/twin.rt`: integer least-squares CPU calibration from real measured LCG workload points; simulation via verified `predict_runtime_ns`; validation via verified `relative_error_ppm` and `within_tolerance_ppm`; what-if targets; model id `lattice.twin.multidomain`, version `2.1.0-rattle`.
- Domains: `cpu` calibrated/observed; `cache`, `memory`, `storage`, `network`, `gpu`, `power` observed or `unavailable`; `concurrency`, `contention`, `transfer`, `latency_throughput` `unavailable`.
- Predictions are `SIMULATED`; validation is `DERIVED`; physical validity/generalization is `UNVERIFIED`. Tolerance (default 200,000 ppm) is a declared engineering criterion, not model-validity proof.

### 4.4 Bounded workloads and Experiment Laboratory

- `app/src/workloads.rt`: in-process CPU integer LCG (max 50,000,000 iterations), memory touch, temporary-file storage (removed before return), loopback UDP (127.0.0.1), concurrent CPU threads; deterministic seeds and explicit units. Memory/storage >64 MiB require `--intensive`/`--allow-intensive`. GPU returns `availability: unavailable` (no external driver process is spawned).
- `app/src/experiments.rt`: pre/post `/proc/stat` counter snapshots, real workload execution, host-busy derivation via verified core when available, stored experiment records, comparison with `COMPARED` only for same workload kind/units and `NOT_COMPARABLE` otherwise; `causal_interpretation: none`.

### 4.5 Fault Injection Laboratory (simulated only)

- `app/src/faults.rt`: 8 deterministic scenarios — `delay`, `packet_loss`, `buffer_corruption`, `io_error`, `resource_saturation`, `component_unavailable`, `crash`, `malformed_input`.
- Transforms only abstract Twin prediction/value; always emits `simulated_only: true`, `host_effects: none`, `no_real_fault_injected: true`, `epistemic_class: SIMULATED`. Unknown scenarios are rejected with exit code 2. No real host/device/network effects exist.

### 4.6 Formal Verification Engine

- `app/src/formal.rt`: dynamic registry of 12 core contract properties derived from `core/src/lib.rt` plus 15 registry entries for certificate consistency, observer parsing, JSON canonicalization, SHA-256/Merkle/manifest integrity, bounded workloads, Twin arithmetic/validation, storage audit chain, simulated-only faults, descriptive causality, unverified physical truth/Twin validity/causality/whole-program proof, and assumed host/toolchain trust. When certificate is consistent: 12 `PROVED`, 9 `TESTED`, 2 `ASSUMED`, 4 `UNVERIFIED`, 0 `FAILED` (27 total).
- Certificate verification checks schema, English metadata, current core contract counts, `core_build_exit_code == 0`, and byte counts/SHA-256 of every listed evidence/source file with safe relative paths. It reports `certificate_hash_kind: canonical-document-sha256`, `certificate_hash_sha256` (canonical JSON document hash) and `certificate_file_sha256` (raw file bytes) as distinct values, and states in its note that hashes are not signatures and the proof checker is not re-run. Application modules are never promoted to `PROVED`.

### 4.7 Security & Integrity Engine

- `app/src/sha256.rt`: pure Rattle FIPS 180-4 SHA-256 with standard test vectors.
- `app/src/integrity.rt`: canonical JSON (`BTreeMap` key order, no whitespace), domain-separated hashes, binary-padded Merkle tree, leaf/node domains, `lattice.integrity_manifest.v1`, Merkle inclusion proofs (`lattice.merkle_proof.v1`).
- `app/src/security.rt`: security overview, audit verification, storage report, bundle verify/seal, proof, certificate verification.
- Verification rejects symlinks, unsafe/escaping/duplicate paths, missing/modified/extra artifacts; recomputes bytes/hashes/root. Detect changes relative to manifest; not a signature or external authenticity proof.

### 4.8 Causal Analysis Engine (descriptive only)

- `app/src/causal.rt`: analyses, timelines, exact-timestamp Pearson correlation without interpolation, median/MAD anomalies, series comparison, summary statistics, `SPECULATIVE` hypotheses with `causal_claim: not_established` and `causal_interpretation: none`. Stored/audited outputs labelled `DERIVED`/`SPECULATIVE`. Correlation is never presented as causation.

### 4.9 Terminal Workbench / User Interface

- Interactive line-oriented TUI (`app/src/tui.rt`) and non-interactive CLI (`app/src/cli*.rt`) with 12-area parity.
- Textual tables/dashboards, live `/proc`/`/sys` telemetry sampling (`--samples`, `--interval-ms`), JSON output (`--json`) where supported, explicit statuses and unavailable reasons. No GUI, browser, HTTP API or static/mock telemetry.
- TUI actions invoke the same service/CLI dispatch as CLI commands.

### 4.10 Storage, sessions, reports and settings

- `app/src/storage.rt`: Rattle-native `lattice.storage.v4` (`format: rattle-native-json-files`), default root `$LATTICE_DATA_DIR/store` → `$XDG_DATA_HOME/lattice/store` → `~/.local/share/lattice/store` (or `storage_root`).
- Layout: `meta.json` (records `sqlite_used: false`, `python_runtime_used: false`), `records/<collection>/<id>.json` immutable `lattice.stored_record.v4` wrappers, `audit/head.json`, `audit/entries/<seq>.json` SHA-256 hash-chained `lattice.audit_entry.v4`, advisory lock files `records.lock` and `audit.lock`, `workloads/scratch/` temp dir.
- Concurrency and integrity: `records.lock` serializes cooperating insert/rewrite writers and `audit.lock` serializes cooperating audit appends (advisory `File::lock`); `json::save_atomic` writes to `{path}.tmp.{pid}.{monotonic_ns}`, syncs the temporary file with `sync_all()` and atomically renames, cleaning the temp file on failure; audit verification rejects missing/corrupt/stale heads, checks zero-entry stores against the genesis head, validates filename/sequence matching and rolls back the appended entry if head saving fails.
- Collections: `hosts`, `sessions`, `snapshots`, `workloads`, `experiments`, `models`, `simulations`, `comparisons`, `faults`, `causal`, `research`, `reports`, `artifacts`, `events`.
- Sessions: active/sealed; sealing audited; sealed sessions reject writes. Explicit audited lifecycle rewrites for session seal and research status. Research entries support kinds/tags/status (`open|supported|refuted|inconclusive|archived`) with audited updates.
- Reports (`report.rt`): English Markdown rendered only from supplied executed JSON; no invented numbers. Demo bundle and session reports.
- Config (`config.rt`): `lattice.config.v1` at `$LATTICE_CONFIG_FILE` / XDG config path; strict validated keys with defaults (`language`, `tolerance_ppm`, `calibration_iterations`, `target_iterations`, `sample_gap_ms`, `telemetry_interval_ms`, `telemetry_samples`, `default_workload`, `default_workload_units`, `fault_magnitude_milli`, `fault_scenario`, `simulated_only_faults`, `max_jobs`, `storage_root`, `theme`, `auto_seal_sessions`, `note`); lenient load ignores unknown legacy keys with warnings.

## 5. Data model and epistemic provenance

Classification:

| Class | Meaning |
|---|---|
| `OBSERVED` | Read from identified source or measured by bounded execution; not necessarily physically authentic. |
| `DERIVED` | Traceable computation from observations/measurements using verified or tested arithmetic. |
| `SIMULATED` | Model or simulated-fault output; never an observation. |
| `ASSUMED` | Declared model/environment assumption not measured. |
| `UNAVAILABLE` | Source/capability absent, unreadable or outside Rattle capabilities; never zero. |
| `PROVED` | Enumerated pure Rattle/AnTT core contracts only, with consistent certificate. |
| `TESTED` | Covered by executed tests; not a proof. |
| `UNVERIFIED` | Not established. |
| `FAILED` | Attempted check did not pass. |

Document schema generations are defined in `schemas/` and documented in `docs/DATA_MODEL.md`; runtime Rattle validators are authoritative. Current documents include `lattice.observer.capture.v2`, `lattice.counter_snapshot.v2`, `lattice.workload_result.v2`, `lattice.twin_model.v2`/`twin_simulation.v2`/`twin_validation.v2`, `lattice.experiment.run.v2`/`experiment.comparison.v2`, `lattice.fault_simulation.v1`, `lattice.causal_analysis.v1`/timeline/hypothesis, `lattice.formal_inventory.v1`, `lattice.verification_certificate.v1`, `lattice.integrity_manifest.v1`, `lattice.demo_result.v2`. Legacy v1 schemas remain as format contracts for older generations and contain no Python runtime fields. No schema proves authenticity, physical truth or causality.

## 6. Interfaces and trust boundaries

- **Unified launcher (`bin/lattice`)**: `lattice`/`dev` interactive session under PID+token wrapper; `stop`; `status [--json]`; `demo`; `test [--full] [--fresh] [--no-scope]`; `doctor [--json]`; `install`; `--help`; `--version`; subsystem delegation to compiled Rattle binary. Help uses an already-built current binary when present and otherwise falls back to launcher usage without building or requiring Bazel/Rattle; `--version` and application commands ensure/use the binary. None of the application logic lives in shell.
- **Rattle binary CLI**: `bazel-bin/app/lattice_rattle`; subcommands/aliases listed in `docs/PROTOCOL.md`; exit codes 0 success, 1 runtime/verification failure, 2 usage error.
- **Session isolation**: XDG runtime dir (`LATTICE_RUNTIME_DIR` → `$XDG_RUNTIME_DIR/lattice` → `${TMPDIR:-/tmp}/lattice-runtime-<uid>`), lock directory, session record with PID/token/wrapper PID/binary/root/log; `/proc/<pid>/environ` token + cmdline/root verification before signalling; TERM then re-verified KILL; wrapper traps INT/TERM/HUP/EXIT; no sudo/broad `pkill`.
- **Trust boundary**: kernel/drivers/sensors/firmware untrusted; inputs validated; Rattle/AnTT/Bazel trusted base; local store/bundles tamper-evident not signed; no external trusted root; same-user attacker out of scope.
- **No network protocol**: no HTTP/WebSocket listener; loopback UDP only inside bounded network workload. No secrets/config credentials.

## 7. Operational safety and resource management

- No root/sudo; no privileged daemon; read-only observer; no kernel/firmware/BIOS/driver/voltage/frequency writes.
- Workloads bounded/in-process/interruptible with explicit intensive authorization for >64 MiB memory/storage; storage only private temporary file removed before return; network loopback UDP only; GPU unavailable.
- Fault injection simulated only (8 deterministic scenarios over abstract Twin values).
- Writes limited to new/empty demo/test output dirs, XDG store, private temp file, explicit CLI output paths, Desktop report; non-empty dirs refused; sealed `reports/` never modified.
- Test engine systemd user scope where available: `CPUQuota=90%`, `MemoryHigh` 80% RAM, `MemoryMax` 90% RAM, `Nice=10`, `IOWeight=50`; `JOBS` default ≈1 per 4 GiB capped by logical CPUs (`getconf _NPROCESSORS_ONLN`); `CCACHE_DISABLE=1`; Bazel sandbox enabled; no `bazel clean --expunge`; no sudo/global installs; fallback reported honestly.

## 8. Main usage flows

### 8.1 First run / installation

`./bin/lattice --version`, `./bin/lattice doctor`, `./bin/lattice install` (or `scripts/install_launcher.sh`), then `lattice` from any directory (ensure `~/.local/bin` is on PATH). Installer is per-user: backup legacy launcher/config, symlink `~/.local/bin/lattice`, clean config, terminal desktop entry.

### 8.2 Analyzing a computer

`lattice overview`, `lattice hardware [--json]`, `lattice hardware --out capture.json`, `lattice telemetry --samples 5 --interval-ms 500`.

### 8.3 Creating and calibrating the Digital Twin

`lattice twin calibrate --iterations 500000`, `lattice twin status`, `lattice twin simulate --target 2000000`, `lattice twin validate --run`, `lattice twin what-if --targets 1000000,2000000,4000000`.

### 8.4 Reality vs Digital Twin experiment

`lattice demo --out-dir /tmp/lattice-demo-dir`; verify with `lattice security verify <dir>`, `lattice reports verify <dir>`, `lattice security proof <dir> report.md`.

### 8.5 Analyzing an anomaly (descriptive only)

`lattice causal analyze --experiments --metric cpu_busy_ppm`, `lattice causal correlate --series-a a.json --series-b b.json`, `lattice causal hypothesis --observation "..." --cause "..."`, `lattice causal timeline --events events.json`. Outputs remain descriptive/speculative.

### 8.6 Verifying a bundle / system

`lattice security overview`, `lattice security audit`, `lattice security verify <bundle_dir>`, `lattice security seal <bundle_dir>`, `lattice formal verify`, `lattice formal inventory`, `lattice formal core`, `lattice doctor --json`.

## 9. Foundational demo: Hardware Reality vs Digital Twin

- Implemented in `app/src/demo.rt`, `cli_assurance.rt`, `observer.rt`, `workloads.rt`, `twin.rt`, `report.rt`, `integrity.rt`, `formal.rt`.
- Creates a new/empty output directory (default `<XDG data>/demos/demo_<UTC>_<pid>`; never under `reports/`); observes real host state, validates via core, calibrates on real LCG workload, simulates target via `predict_runtime_ns`, runs real target experiment with pre/post `/proc/stat` snapshots, compares via `relative_error_ppm`/`within_tolerance_ppm`, copies/verifies certificate, writes English `report.md`, seals/verifies `integrity_manifest.v1.json`, best-effort store record.
- Bundle files: `capture_initial.json`, `core_validation_initial.v1.json`, `workload_calibration.v1.json`, `twin_model.v2.json`, `twin_simulation.v2.json`, `counter_snapshot_pre.v1.json`, `counter_snapshot_post.v1.json`, `experiment_counters.v1.json`, `experiment.v1.json`, `twin_validation.v2.json`, `verification_certificate.v1.json` (copied if present), `certificate_status.v1.json`, `report.md`, `integrity_manifest.v1.json`.
- `lattice demo` is a separate, single-host demonstration; `WITHIN_TOLERANCE`/`OUT_OF_TOLERANCE` under the declared ppm tolerance is an engineering result, not a general Twin accuracy claim or whole-program proof.
- Historical sealed `reports/demo_manual_20261226T111136Z` (unchanged, historical): elapsed `7.20 s`, core `lattice_core/1.0.0`, simulated `2.040.076.000 ns`, observed `2.110.168.452 ns`, error `33.216 ppm`, tolerance `200.000 ppm`, `WITHIN_TOLERANCE`, certificate copied yes, Merkle root `f031b89a97074d19d0d7bd342c76079f819e75a9a82a67e87dbb16b01c541eb1`. Historical values are not current Rattle demo output.

## 10. Current verified state (2026-12-30)

### 10.1 Verified environment

Fedora Linux 45 Workstation x86_64, kernel `7.3.11-300.fc45.x86_64`, 8 logical CPUs, ~15.4 GiB RAM; Bazel 9.4.0; external Rattle/AnTT checkout commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`; systemd user scopes available on the reference host. Host system Python may exist but is not used by any LATTICE flow.

### 10.2 Implemented and verified operations

- Rattle-only app/services/CLI/TUI/storage/integrity/reports/config/tests in `app/src/*.rt`; Python layers removed (`PY_REMAINING=0`); no SQLite/HTTP/GUI.
- Core: 12 contract functions/17 `ensures`/13 `requires`; `//core:lattice_core` proof build exits 0; `//core:lattice_core_test` fresh 9/9 passed.
- App: `//app:lattice_rattle` builds; `//app:lattice_app_test` fresh 54/54 passed; CLI/TUI all 12 areas + subsystem smoke verified with isolated XDG env dirs.
- Hardening verified by tests: JSON atomic saves use unique `{path}.tmp.{pid}.{monotonic_ns}` names, `sync_all()` and cleanup; storage uses advisory locks `records.lock`/`audit.lock`, validates missing/corrupt/stale/genesis audit heads and filename/sequence consistency, serializes concurrent audit appends and rolls back on head-save failure; formal verifier distinguishes canonical-document SHA-256 from raw-file SHA-256; observer tests assert privacy/provenance fields; launcher help falls back without toolchain/binary; test engine sanitizes with unresolved root and maps any `NOT EXECUTED` prerequisite to overall `BLOCKED`.
- Terminal workbench, launcher/installer (arbitrary CWD, installed copy, duplicate guard, verified stop, XDG paths, terminal desktop entry), shared Fedora 45 test engine (systemd scope, `SOLO_LATTICE`/`JOBS`, copied standalone run, cached/fresh/mixed classification, LATTICE vs upstream, Desktop report, sanitization, honest `--no-scope` fallback) verified by execution: standalone LATTICE-only PASSED (10/0/SKIPPED 1), installed launcher `--fresh` PASSED (fresh labels), `--no-scope` PASSED with fallback reported.
- Regenerated English sanitized evidence/certificate under `docs/verification/` (certificate generated `2026-12-30T09:12:18.783Z`; `formal verify` checks `63` files); `lattice formal verify`, `lattice doctor` (0 failures/0 warnings), `lattice security overview`, fresh demo certificate verification pass. Sealed root `reports/` baseline unchanged and local-only excluded from publication by `/reports/`.
- Test-engine classifier corrected to parse Bazel `Executed N out of M` plus cache markers so mixed full-suite output is labeled `MIXED (FRESH + CACHED)` rather than fully cached; certificate/source inventory regenerated for the updated script.
- External upstream Rattle full `//...` suite: executed via `lattice test --full` in 2,077,323 ms; all 10 LATTICE checks passed, upstream check `FAILED` with exit 1 (4,086 tests passed, 6 FFI test targets failed to build in the external checkout). The six targets are four `//tests/ffi/callbacks` targets (C compilation fails because `tests/ffi/callbacks/callers.c` declares `void call_once(void *)`, conflicting with glibc `void call_once(once_flag *, void (*)(void))`) and two `//tests/ffi/images` static targets (CppLink cannot find static `-lc`, `-lstdc++` and `-lm`); LATTICE has no FFI/foreign usage, reports the failure honestly and does not modify the checkout.

### 10.3 Remaining limitations and unverified areas

- Only enumerated core contracts `PROVED`; app `TESTED`; no whole-program proof.
- Twin physical validity/generalization `UNVERIFIED`; thermal/power/NUMA/cache-hit-miss/contention/transfer models absent; uncalibrated domains `unavailable`.
- Observer physical authenticity `UNVERIFIED`; kernel/driver coverage varies; no persistent daemon/non-Linux adapters; raw hostname/MAC/serial not collected.
- GPU workloads/telemetry unavailable; faults simulated only; causal analysis descriptive only; integrity not signed/authenticated; store is single-host with advisory locks for cooperating writers, atomic synced JSON writes and audit head validation, but no transactions, encryption, signatures or retention policy.
- Root `reports/` historical sealed bundles are local-only, excluded from publication by root-anchored `/reports/`, and never tracked or published.
- No GUI/HTTP/SQLite/Python/PDF export; upstream Rattle `//...` unresolved externally (six unrelated FFI test build failures documented); no Git repository/remote.

### 10.4 Operational and diagnostic status

`lattice doctor` checks required project files, Bazel/Rattle/binary, certificate verification, storage/audit, observer validation, config and terminal-only status. Logs in `$XDG_STATE_HOME/lattice/logs` (`launcher.log`, `build.log`, test reports), runtime session under `$XDG_RUNTIME_DIR/lattice`. Test reports written to Desktop via `xdg-user-dir DESKTOP` with fallbacks and copies under state logs.

## 11. Development roadmap

- **M0 (done for reproducible part):** audit, portable `MODULE.bazel`, ccache/sandbox bypass, shared test engine, fresh core/app verification, English docs/evidence; upstream `//...` remains external open item.
- **M1 (core/data model):** core contracts complete within perimeter; schemas aligned; Rattle-native storage v4; additional AnTT proofs for non-core code open (kept `TESTED`/`UNVERIFIED`).
- **M2 (observer):** read-only Rattle observer complete for Linux; persistent daemon/non-Linux/more hardware open.
- **M3 (Twin):** CPU calibration/simulation/validation/what-if complete; thermal/power/NUMA/cache models and independent physical validation open.
- **M4 (experiments/faults):** bounded workloads, snapshots, comparisons, 8 simulated faults complete; advanced workload types/scheduling/continuous telemetry open; real faults intentionally excluded.
- **M5 (security/integrity):** SHA-256/Merkle/manifest/audit chain complete locally; signatures/external trusted root open.
- **M6 (causal):** descriptive analysis complete; guided experiments/statistical tests open; no causal claims.
- **M7 (terminal workbench/launcher):** 12-area TUI + CLI parity, launcher/installer/test engine complete; advanced exports/filters/auth not implemented.

## 12. Quality and test requirements

- Core: `//core:lattice_core` proof-checking build must exit 0; `//core:lattice_core_test` fresh passes (9 tests); certificate core counts match `core/src/lib.rt`.
- Application: `//app:lattice_app_test` fresh passes (54 tests); CLI/TUI/subsystem smoke tests with isolated env dirs; negative checks for invalid inputs, unknown schema versions/scenarios, unauthorized intensive workloads, unsafe manifest paths/symlinks, tampered certificate/audit, corrupted/missing audit heads and atomic save leftovers.
- Shell: `sh -n` clean; root resolution from any CWD; help fallback without toolchain/binary; no bashisms; no sudo/broad `pkill`; `CCACHE_DISABLE=1`; sandbox enabled; systemd scope fallback honest; sanitization safe with unresolved root; any `NOT EXECUTED` prerequisite yields overall `BLOCKED`.
- Evidence: always fresh for final verification; record cached vs fresh; English/sanitized; no hand-edited hashes; root `reports/` unchanged, local-only and excluded from publication; evidence/certificate generated with POSIX shell + `/usr/bin/jq` + Rattle only.
- Definition of test statuses: `PASSED`, `FAILED`, `BLOCKED`, `SKIPPED`, `NOT EXECUTED`; overall test engine fails (exit 1) on `FAILED`, `BLOCKED` or `NOT EXECUTED` (the last reported as overall `BLOCKED`).

## 13. Repository structure

```text
Lattice/
  README.md                     GitHub-ready English overview
  LATTICE_MASTER_SPEC.md        this specification
  CHANGELOG.md, CONTRIBUTING.md, LICENSE, NOTICE
  MODULE.bazel, BUILD.bazel, .gitignore, .env.example
  app/                          Rattle application crate
    BUILD.bazel, src/*.rt       CLI, TUI, services, tests
  core/                         verified pure Rattle core
    BUILD.bazel, src/lib.rt, specs/Lib.antt, proofs/Lib.antt
  bin/lattice                   unified POSIX shell launcher
  scripts/
    install_launcher.sh         per-user installer
    lattice_test_completo.sh    shared Fedora 45 test engine
  packaging/lattice.desktop.in  terminal desktop entry template
  schemas/                      17 JSON Schema contracts + README
  docs/                         architecture, protocol, data model, demo,
                                verification, build/test, security/threat,
                                status, roadmap, audit matrix, workbench,
                                research, Rattle feasibility, ADRs, evidence
  reports/                      local-only sealed historical bundles (excluded by /reports/; never published)
  LATTICE_project_instructions_md/  agent instructions (English)
```

## 14. Implementation rules for development agents

1. Read `README.md`, `docs/ARCHITECTURE.md`, `docs/THREAT_MODEL.md`, `docs/BUILD_AND_TEST.md`, `docs/VERIFICATION.md` and `LATTICE_project_instructions_md/AGENTS.md` before editing.
2. Preserve Rattle-only architecture: no Python, SQLite, HTTP Workbench, browser/GUI shell or second implementation; shell only for OS lifecycle/build/test. Do not invent Rattle APIs; test availability against the external checkout.
3. Keep epistemic and verification statuses honest: never manually edit hashes/evidence; never promote `TESTED`/`ASSUMED`/`SIMULATED` to `PROVED`; never claim whole-program proof, general Twin accuracy, causality or authenticity.
4. Safety: bounded in-process workloads, intensive authorization, private temp storage file, loopback UDP only, simulated-only faults, no sudo/privileged/device/kernel/firmware writes, no destructive stress without authorization.
5. Preserve root sealed historical `reports/` byte-for-byte (including original language), local-only and excluded from publication by `/reports/`; never track or publish it. New docs/evidence/reports English and sanitized.
6. Run relevant builds/tests fresh and record actual results; report upstream Rattle `//...` honestly (including the six FFI build failures); do not patch the external checkout; no Git commit/push/publish without explicit authorization.
7. Update docs/schemas/changelog when behavior/formats change; keep evidence/certificate consistent after any change by regenerating from genuine final runs via POSIX shell + `/usr/bin/jq` + Rattle only.

## 15. Definition of Done

A change is done only when:

- implementation is complete in the correct Rattle/shell layer with no placeholders/mocks;
- tests/negative checks cover the new behavior and pass in a real run (fresh noted for verification evidence);
- schemas/docs/changelog/status/audit matrix/instructions are consistent with actual behavior and English-only (sealed historical reports excepted);
- safety/resource/privacy constraints hold (no sudo, no outbound network, bounded workloads, simulated-only faults, no personal identifiers in evidence/reports);
- `docs/verification/` evidence and `verification_certificate.v1.json` are regenerated via POSIX shell + `/usr/bin/jq` + Rattle only and pass `lattice formal verify`, `lattice doctor` and a fresh demo certificate check;
- root sealed `reports/` baseline is unchanged, historical status is documented, and it remains local-only excluded from publication by `/reports/`;
- actual results are reported, including failures, cache hits, limitations and unresolved upstream Rattle status (six FFI build failures in the external checkout).

## 16. Final outcome

LATTICE 0.3.0 is a launchable, GitHub-ready, fully English, Rattle-only Verified Cyber-Physical Intelligence Platform with a complete terminal application (CLI + 12-area TUI), a verified pure Rattle/AnTT core with honestly bounded `PROVED` scope, Rattle-native structured-file storage and integrity, simulated-only fault exploration, descriptive causal analysis, regenerated sanitized English evidence, safe per-user launcher/installer and a shared resource-limited Fedora 45 verification engine. Historical sealed bundles remain byte-for-byte preserved, and all unverified/limited/external conditions are documented transparently.
