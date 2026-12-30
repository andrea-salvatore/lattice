# Changelog

The format follows a chronological version log. Dates are UTC.

## [Unreleased] — final hardening and documentation/GitHub-readiness refinements (2026-12-30)

### Added / hardened

- **JSON atomic writes (`app/src/json.rt`):** `save_atomic` now writes to a unique sibling path `{path}.tmp.{pid}.{monotonic_ns}`, opens the temporary file for write and calls `sync_all()` before rename, and removes the temporary file on write, sync or rename failure. Added a test confirming replacement and absence of leftover temporary files.
- **Storage advisory locking and audit head validation (`app/src/storage.rt`):** cooperating writers use advisory file locks (`records.lock` for insert/rewrite, `audit.lock` for audit append); audit verification rejects missing, unreadable, malformed, stale or inconsistent heads, checks zero-entry stores against the genesis head and rejects filename/sequence mismatches; a failed head save rolls back the appended entry file. Added tests for empty-store genesis verification, missing/corrupt/stale heads and corrupt entries, and concurrent audit appends.
- **Certificate hash semantics (`app/src/formal.rt`, `app/src/cli_assurance.rt`):** certificate verification reports `certificate_hash_kind: canonical-document-sha256` with `certificate_hash_sha256` (canonical JSON document hash) separately from `certificate_file_sha256` (raw file bytes), expands the verification note to state that hashes are not signatures and the proof checker is not re-run, and labels both hashes in `formal verify` output. Added a test distinguishing the two hashes.
- **Observer privacy/provenance clarity (`app/src/observer.rt`):** privacy text now states explicitly that hostname is redacted and machine-id contributes only to the SHA-256 `system_id` pseudonym; provenance fields (`sources.read_only`, `adapter.mode`, `epistemic_class`, UTC capture timestamp) are asserted by a new test.
- **Launcher help fallback (`bin/lattice`):** `--help`/`-h`/`help` uses the Rattle binary help only when a current executable already exists; otherwise it prints launcher usage without calling `ensure_binary`, without building and without failing when Bazel/Rattle are unavailable.
- **Test engine hardening (`scripts/lattice_test_completo.sh`):** sanitization helpers tolerate an empty resolved project root; an overall status with any `NOT EXECUTED` prerequisite is reported as `BLOCKED` (exit 1) rather than `INCOMPLETE`; removed unused `LATTICE_SUMMARY`.
- **Root `reports/` publication exclusion (`.gitignore`, docs):** root historical `reports/` is explicitly excluded from publication by the root-anchored `/reports/` rule (nested `reports/` directories are not ignored), remains local-only and byte-for-byte preserved, and is never tracked or published. Updated active docs/instructions to remove claims that `.gitignore` preserves `reports/`.
- **Fresh verification and evidence:** regenerated English sanitized evidence and certificate from final core/app builds and fresh tests (core 9 tests, application **54 tests**), plus final verification checks, using POSIX shell + `/usr/bin/jq` + Rattle only; certificate/evidence timestamp `2026-12-30T09:12:18.783Z` (`63` checked files).
- **Upstream FFI diagnostics recorded:** external upstream Rattle `//...` final run exit 1 after 2,077,323 ms with 4,086 tests passed and 6 FFI test targets failing to build: four `callbacks` targets fail compiling `tests/ffi/callbacks/callers.c` due to conflicting `call_once` declaration versus glibc (`void call_once(once_flag *, void (*)(void))`), and two `images` targets fail CppLink with missing static `-lc`, `-lstdc++` and `-lm`. LATTICE contains no FFI/foreign usage, does not modify the external checkout and reports the failure honestly.

### Changed

- **`README.md`:** restructured for GitHub publication with a table of contents, verified status snapshot, Fedora 45 quick start, complete launcher/test-engine environment overrides, final test results (including honest external upstream failure), repository-hygiene section and documentation index; aligned with 54 application tests, storage locking/head validation, synced atomic JSON writes, canonical-vs-raw certificate hashes, observer privacy/provenance, launcher help fallback and root `/reports/` exclusion.
- **`.gitignore`:** explicit root `/reports/` exclusion; targeted local Python bytecode/test/lint caches (without ignoring `.py` source), local database artifacts, additional editor directories and explicit preservation of `docs/verification/evidence/*.log` and inventories; verified in an isolated temporary Git repository without touching any Git history or remote.
- **`.env.example`:** documented safe disabled placeholders for launcher, XDG, Rattle/Bazel and shared test-engine overrides (`LATTICE_TEST_ROOT`, `LATTICE_TEST_BAZEL`, `LATTICE_TEST_RATTLE`), with no secrets.
- **Documentation consistency:** replaced stale "passing summary" wording for the external upstream Rattle `//...` suite with the recorded final result (exit 1, 4,086 tests passed, 6 FFI test targets failed to build, with the exact `callbacks` glibc/`call_once` and `images` missing-static-library diagnostics) across active docs, schemas and agent references; aligned all active docs with 54 application tests, 9 core tests, advisory store locking/head validation, JSON atomic sync, canonical-document vs raw-file certificate hash distinction, observer privacy/provenance fields, launcher help fallback, test-engine sanitize/`BLOCKED` fixes and root `/reports/` publication exclusion.

## [0.3.0] — 2026-12-28 — Rattle-only terminal platform

Complete migration to a Rattle-only terminal application. The Python application/backend/adapter/orchestration/test/evidence layers, SQLite storage, HTTP Workbench, browser UI and native GUI shell from the 0.2.0 baseline were removed; LATTICE 0.3.0 is a single-host Rattle CLI + interactive TUI with a minimal POSIX shell lifecycle/build/test boundary.

### Added

- **Rattle-only application (`app/src/*.rt`)**: Physical Observer, bounded workloads, Digital Twin, Experiment Laboratory, simulated-only Fault Injection, Formal Verification registry, Security & Integrity, Rattle-native storage v4, descriptive Causal Analysis, reports, sessions, research workbench, settings, CLI and TUI all implemented in Rattle (`#![dialect(Rust)]`). Input/output, parsing, hashing and application logic contain no Python.
- **Terminal application parity**: line-oriented interactive TUI and non-interactive CLI covering 12 areas — Overview, Hardware Explorer, Live Telemetry, Digital Twin, Experiment Laboratory, Fault Injection Laboratory, Formal Verification, Security & Integrity, Causal Analysis, Research Workbench, Reports & Sessions, Settings — with textual tables, dashboards, live `/proc`/`/sys` telemetry, `--json` output where supported and exit codes `0`/`1`/`2`. All TUI actions call the same real Rattle services as CLI subcommands.
- **Pure Rattle JSON and SHA-256/Merkle (`json.rt`, `sha256.rt`, `integrity.rt`)**: deterministic canonical JSON parser/serializer with bounds, FIPS 180-4 SHA-256, domain-separated canonical hashing, Merkle inclusion proofs, manifest sealing/verification, bundle verification rejecting missing/extra/modified/duplicate/symlink/escaping paths.
- **Rattle-native structured-file storage (`storage.rt`)**: `lattice.storage.v4` (`format: rattle-native-json-files`) with immutable JSON records in 14 collections under the XDG data root, sessions, research entries, `meta.json` recording `sqlite_used: false` and `python_runtime_used: false`, and a SHA-256 hash-chained audit log (`audit/entries/<seq>.json`, `audit/head.json`) with verification. No SQLite, external database or Python.
- **Verified core expansion (`core/src/lib.rt`, `core/specs/Lib.antt`, `core/proofs/Lib.antt`)**: 12 pure total contract functions with 17 `ensures` and 13 `requires` clauses — metric kind codes/units/bounds/validation, `memory_used_kib`, `ratio_ppm`, `predict_runtime_ns`, `abs_diff_u64`, `relative_error_ppm`, `within_tolerance_ppm`. `PROVED` applies only to these enumerated contracts under a consistent certificate and passing `//core:lattice_core` build. `//core:lattice_core_test` adds 9 Rattle tests.
- **Rattle application tests (`//app:lattice_app_test`)**: 54 tests covering JSON parse/canonical serialization and atomic synced saves, SHA-256/Merkle, observer privacy/provenance/validation, bounded workloads (including explicit GPU unavailability), Twin calibration/simulation/validation, experiments/comparison, simulated faults, formal registry/certificate and canonical-vs-raw file hash checks, storage/audit including advisory locking, head validation and concurrent appends, configuration, causal statistics/hypotheses, reports and demo behavior.
- **Digital Twin and experiment updates**: integer least-squares CPU calibration from real measured LCG points, simulation via verified `predict_runtime_ns`, validation via verified `relative_error_ppm`/`within_tolerance_ppm`, multi-domain model statuses with uncalibrated domains `unavailable`, what-if targets; experiments with pre/post `/proc/stat` snapshots and `NOT_COMPARABLE` comparison.
- **Simulated-only fault injection**: 8 deterministic scenarios (`delay`, `packet_loss`, `buffer_corruption`, `io_error`, `resource_saturation`, `component_unavailable`, `crash`, `malformed_input`) over abstract Twin values; always `simulated_only: true`, `host_effects: none`, `no_real_fault_injected: true`; unknown scenarios rejected with exit 2.
- **Unified POSIX shell launcher/installer** (`bin/lattice`, `scripts/install_launcher.sh`, `packaging/lattice.desktop.in`): resolves project root through symlinks from any CWD; validates dependencies/core/Bazel/Rattle; rebuilds when binary missing/stale with `CCACHE_DISABLE=1`; prevents duplicate sessions; owns `dev`, `stop`, `status [--json]`, `test`, `install`; delegates app commands to `bazel-bin/app/lattice_rattle`; records PID + random token + wrapper PID + binary/cmdline/project root under XDG runtime, verifies `/proc/<pid>/environ` and cmdline before signalling, traps INT/TERM/HUP/EXIT, escalates TERM→KILL only after re-verification; never uses sudo or broad `pkill`; per-user install at `~/.local/bin/lattice` with legacy backup, clean `lattice.config.v1` and terminal desktop entry (`Terminal=true`, `Icon=utilities-terminal`).
- **Shared Fedora 45 test engine** (`scripts/lattice_test_completo.sh`): one POSIX shell engine for `lattice test`, `lattice test --full` and direct/copied invocation (`~/lattice_test_completo.sh`); systemd user-scope limits where available (`CPUQuota=90%`, `MemoryHigh=80%` RAM, `MemoryMax=90%` RAM, `Nice=10`, `IOWeight=50`) with honest fallback; RAM-proportional jobs (~1 per 4 GiB capped by logical CPUs, `getconf _NPROCESSORS_ONLN`), `JOBS`/`SOLO_LATTICE`/`FRESH`/`NO_SCOPE`; cached-vs-fresh labeling; separates LATTICE targets from external upstream Rattle `//...`; statuses `PASSED`/`FAILED`/`BLOCKED`/`SKIPPED`/`NOT EXECUTED`; sanitized English Markdown Desktop report (`xdg-user-dir DESKTOP` with fallbacks) including environment, commands, outputs, exit codes, durations, errors and summary.
- **English documentation and schemas**: rewritten `README.md`, `LATTICE_MASTER_SPEC.md`, `CONTRIBUTING.md`, all `docs/*.md`, all `LATTICE_project_instructions_md/*.md`, `schemas/README.md`; removed Python runtime fields from legacy v1 schemas and aligned `lattice.verification_certificate.v1.schema.json` with `formal.rt` checks (core counts, `core_build_exit_code`, hashed `evidence_files`/`source_files`).
- **Regenerated evidence and certificate**: English sanitized logs/inventories under `docs/verification/evidence/` and `docs/verification/verification_certificate.v1.json` produced from genuine final core/app builds, fresh tests, smoke/formal/doctor/security/demo runs using shell + Rattle only, with paths sanitized to `<PROJECT_ROOT>`/`<RATTLE_MODULE>`/`<HOME>` and no usernames/hostnames/MACs/UUIDs/serials.

### Modified / removed

- **Removed Python layers**: `lattice/`, `adapter/`, `tests/`, `cli/`, `scripts/*.py`, root snapshot script and all `__pycache__` removed (`PY_REMAINING=0`). No Python runtime, backend, adapter, test runner or hidden engine remains.
- **Removed SQLite/HTTP/Graphical surfaces**: SQLite session store, `ThreadingHTTPServer` Workbench, browser assets, GTK4/WebKit6 shell, Python launcher/installer/GUI probes removed. No GUI, HTTP API or second GUI language exists in 0.3.0.
- **`MODULE.bazel`**: version `0.3.0`; no machine-specific paths; `bazel_dep(name = "rattle", version = "0.0.0")` resolved via explicit `--override_module=rattle=<path>` (not in BCR).
- **`BUILD.bazel` / app/core build files**: Rattle library/binary/test targets for the terminal application and core; no Python rules.
- **`.gitignore` and `.env.example`**: targeted secret/credential patterns preserving `.env.example`/templates and `docs/verification/evidence/*.log`, not broadly ignoring `*.jsonl`/`*.csv`/`*.bin`/`/config.json`/`*.pem`; root `/reports/` explicitly excluded from publication; safe placeholders only; `.env` never auto-loaded.
- **`lattice.config.v1`** at `$LATTICE_CONFIG_FILE` / `$XDG_CONFIG_HOME/lattice/config.json` / `~/.config/lattice/config.json`: strict validated settings (`language`, `tolerance_ppm`, `calibration_iterations`, `target_iterations`, `sample_gap_ms`, `telemetry_interval_ms`, `telemetry_samples`, `default_workload`, `default_workload_units`, `fault_magnitude_milli`, `fault_scenario`, `simulated_only_faults`, `max_jobs`, `storage_root`, `theme`, `auto_seal_sessions`, `note`); installer migrates legacy config after private backup.
- **Historical sealed `reports/`**: preserved byte-for-byte (71 files, including `reports/demo_manual_20261226T111136Z`), documented as historical/original-language, local-only and excluded from publication by root-anchored `/reports/`; never tracked or published. New demos/reports go to XDG output directories and are English.

### Verified in this version

- `//core:lattice_core` proof-checking build exits 0; `lattice formal core`/`inventory` report 12 contract functions, 17 `ensures`, 13 `requires`.
- `//core:lattice_core_test` fresh: **9 passed, 0 failed**; `//app:lattice_app_test` fresh: **54 passed, 0 failed**; `//app:lattice_rattle` builds with `CCACHE_DISABLE=1`, sandbox enabled and Rattle override.
- `lattice formal verify`, `lattice doctor`, `lattice security overview` and fresh-demo certificate verification pass with the regenerated certificate/evidence (generated `2026-12-30T09:12:18.783Z`; `63` checked files).
- Launcher/installer/test engine executed from arbitrary CWD and installed/copied paths; duplicate-session refusal, verified stop, Desktop report output and systemd user-scope limits verified. Copied standalone `SOLO_LATTICE=1 JOBS=2` PASSED (10/0/SKIPPED 1, cached labels), installed launcher `test --fresh` PASSED (fresh labels), and `NO_SCOPE=1` PASSED with fallback reported. Test-engine classifier corrected to label mixed cached/executed output accurately; sanitization and `NOT EXECUTED` → overall `BLOCKED` handling hardened; certificate/evidence regenerated for the updated script (`2026-12-30T09:12:18.783Z`).
- External upstream Rattle `//...` full suite was executed through `lattice test --full`: all 10 LATTICE checks passed, while the external upstream check FAILED with exit 1 after 2,077,323 ms (4086 tests passed, 6 FFI tests failed to build in the external checkout). LATTICE reports this honestly and does not modify the external checkout.

### Known limits

- Only the 12 enumerated core contract functions are `PROVED` (when the certificate is consistent); the Rattle application is `TESTED`, not formally proved. No whole-program proof.
- Digital Twin physical validity/generalization is `UNVERIFIED`; the Twin covers the calibrated single-thread LCG workload only; thermal, power, NUMA, cache hit/miss, contention and transfers are not modeled; uncalibrated domains remain `unavailable`.
- Observer readings are kernel-reported and assumed truthful; physical authenticity is `UNVERIFIED`. Raw hostnames, MAC addresses, serials and clear-text hardware UUIDs are not collected; `system_id` is pseudonymous.
- GPU execution/telemetry unavailable; fault injection simulated only; causal analysis descriptive only; integrity tamper-evident but not signed/authenticated; store is single-host with advisory locks for cooperating writers, atomic synced JSON writes and audit head validation, but no transactions, encryption, signatures or retention policy; no GUI/HTTP/SQLite/Python/PDF export/telemetry daemon.
- Historical sealed `reports/` bundles remain original-language/historical, local-only and excluded from publication by `/reports/`, are never regenerated, tracked or published; the workspace is not a Git repository and has not been committed/published.

## [0.2.0] — 2026-12-26 (historical baseline; superseded by 0.3.0)

Historical Python/GUI baseline entry, preserved in English translation for project history. Its implementation (Python orchestration, SQLite storage v3, HTTP Workbench, GTK4/WebKit6 GUI shell, Python test/evidence scripts) has been completely removed in 0.3.0; it is not present or supported in the current release.

### Added (historical)

- Verified core tolerance operations (`abs_diff_u64`, `relative_error_ppm`, `within_tolerance_ppm`) with AnTT specs, bringing the core to 9 contract properties.
- Core protocol v1 operations and Python client, storage schema `lattice.storage.v3`, extended Linux observer, Digital Twin v2 multi-domain, bounded workloads v2, Experiment Engine v2, simulated fault injection, static Formal Verification registry, descriptive causal analysis, 12-section loopback HTTP Research Workbench, unified Python launcher with optional native GUI shell, Python artifact collector/schema validator, 17 schemas, 227 Python tests, documentation and repository hygiene.

### Verified in this version (historical)

- Rattle core: 9 contract properties accepted by the proof checker; `//core:lattice_core_test` 9/9 fresh; `//cli:lattice_core_cli` built with local Rattle override and `CCACHE_DISABLE=1`.
- Python suite: 227 tests passing (historical, about 39 s on the reference host); schemas validated with `jsonschema` 4.26.0.
- Historical sealed demo `reports/demo_manual_20261226T111136Z`: elapsed `7.20 s`, core `lattice_core/1.0.0`, simulated `2.040.076.000 ns`, observed `2.110.168.452 ns`, error `33.216 ppm`, tolerance `200.000 ppm`, `WITHIN_TOLERANCE`, certificate copied yes, Merkle root `f031b89a97074d19d0d7bd342c76079f819e75a9a82a67e87dbb16b01c541eb1`.
- Upstream Rattle: `//compiler:proved` and `//compiler:verdicts` passed with `CCACHE_DISABLE=1`; external full `//...` suite was not green (exit 1 despite a 374-test pass summary).

### Known limits (historical)

- Only enumerated core contracts were `PROVED`; Python/observer/Twin/Workbench/GUI were tested or unverified. Twin lacked thermal/power/NUMA/cache hit-miss models; no real fault injection; integrity lacked signatures/external trusted root; upstream Rattle preview not security-audited; no Git repository/remote.

## [0.1.0] — 2026-12-25 (historical foundation; superseded)

First experimental LATTICE foundation: **Hardware Reality vs Digital Twin**.

### Added (historical)

- Rattle core `lattice_core` in `core/src/lib.rt` with domain types, units, metric codes, plausibility bounds, `memory_used_kib`, `ratio_ppm`, `predict_runtime_ns`; AnTT specs/proofs in `core/specs/Lib.antt` and `core/proofs/Lib.antt`.
- Protocol v1 wrapper in `cli/src/main.rt` (Rattle Rust dialect, safety verdict only) and Python client.
- Read-only Linux adapter reading `/proc` and `/sys`, Python pipeline for initial capture/validation/calibration/simulation/experiment/comparison/assurance/report/manifest, bounded CPU `integer_lcg` workload, SHA-256/Merkle integrity tooling, report scripts and JSON schemas.
- Apache License 2.0 (`LICENSE`, `NOTICE`), docs and initial verification evidence.

### Verified in this version (historical)

- `//core:lattice_core` built with Rattle theorem/typing checks; core tests passed; `//cli:lattice_core_cli` built and exercised by Python tests; Python suite passed.
- Historical demo 2026-12-25 compared simulated 309,388,000 ns vs observed 254,566,890 ns, relative error 215,350 ppm against a 200,000 ppm threshold (`OUTSIDE_TOLERANCE`); that historical bundle is not in the current `reports/` directory and was not recreated.

### Known limits (historical)

- Only the Rattle core contracts were `PROVED`; CLI, adapter, Python orchestration, model, report and tooling were tested, not formally verified.
- Digital Twin v0 covered only a single-thread linear workload with one calibration; no cache/frequency/temperature/contention modeling; hashes did not establish authenticity or physical truth; no UI/faults/causal engine/stress testing; Rattle/AnTT were unaudited research previews; 0.1.0 used an absolute `local_path_override` for Rattle, later replaced by `--override_module`.
