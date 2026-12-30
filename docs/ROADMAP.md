# LATTICE Roadmap and Milestone Status

The roadmap follows `LATTICE_MASTER_SPEC.md`. A milestone is complete only when code, tests, documentation and acceptance criteria are satisfied; partial items are marked as such. Items refer to the Rattle-only 0.3.0 architecture.

## M0 — Research, audit and stabilization

**Status:** implemented and verified for the reproducible part; upstream Rattle full-suite diagnosis remains external.

- [x] Repository and `LATTICE_project_instructions_md/` audit; no Git repository exists; no remote configured; temporary migration backups are not retained.
- [x] `MODULE.bazel` portable: no absolute paths; explicit Rattle override via `--override_module=rattle=...`.
- [x] ccache/sandbox diagnosis and safe bypass `CCACHE_DISABLE=1` with Bazel sandbox kept enabled.
- [x] Shared POSIX shell test engine `scripts/lattice_test_completo.sh` replacing Python test/evidence tooling; sanitized English reports (safe with empty root; any `NOT EXECUTED` prerequisite -> overall `BLOCKED`); POSIX shell + `/usr/bin/jq` + Rattle evidence generation.
- [x] Fresh Rattle core proof-check build, core tests and application tests (`//core:lattice_core`, `//core:lattice_core_test`, `//app:lattice_rattle`, `//app:lattice_app_test`).
- [x] Audit matrix (`docs/AUDIT_MATRIX.md`), English localization of docs/instructions, regenerated evidence and certificate.
- [ ] Full upstream Rattle `//...` suite health: external checkout is not green at the recorded commit (final run: exit 1 after 2,077,323 ms, 4,086 tests passed, 6 FFI test targets failed to build: four `callbacks` targets due to a `call_once` conflict with glibc and two static `images` targets missing `-lc`/`-lstdc++`/`-lm`); LATTICE has no FFI usage, does not modify the external checkout and reports it honestly.

## M1 — Core, contracts and data model

**Status:** core complete within stated perimeter; data model implemented in Rattle.

- [x] Existing Rattle contracts preserved and expanded to 12 contract functions (17 `ensures`, 13 `requires`); no proof invented.
- [x] JSON Schema format contracts consolidated (v1 historical compatibility + v2 current formats); Python fields removed from legacy schemas; runtime validators in Rattle are authoritative.
- [x] Entities and relations documented in `docs/DATA_MODEL.md` and implemented in `lattice.storage.v4` structured files with hash-chained audit, advisory locks (`records.lock`, `audit.lock`), atomic synced JSON writes with unique temp names and audit head/missing/corrupt/stale validation.
- [x] Runtime validation, bounds, safe paths, deterministic JSON and pure Rattle SHA-256/Merkle.
- [x] Provenance, hashes, manifests, audit chain linked to reports and certificates; `formal verify` reports canonical-document SHA-256 and raw-file SHA-256 separately.
- [ ] Additional Rattle/AnTT properties for parsers, serialization, data structures, integrity, Twin and experiments: not added; registry classifies them `TESTED`/`ASSUMED`/`UNVERIFIED`.

## M2 — Physical Observer

**Status:** implemented for Linux in Rattle; hardware coverage depends on kernel/driver/sysfs.

- [x] Read-only in-process capture of CPU counts/frequency, cache, memory/swap, thermal zones, block/root filesystem, network interfaces, DRM GPU presence, power/battery availability, process count and privileges where exposed.
- [x] Explicit `available`/`unavailable`/`degraded`/`unsupported` states; missing values never invented; hostname redacted, machine-id contributes only to pseudonymous `system_id`, no raw hostname/MAC/serial collection; read-only provenance fields tested.
- [x] Verified-core validation of 11 typed metrics and observation relations.
- [x] `/proc/stat` counter snapshots for experiments; bounded reads and privacy notes.
- [ ] Continuous persistent sampling daemon and non-Linux adapters.
- [ ] Thermal/power/fan sensors beyond readable `/sys` sources; broader heterogeneous hardware validation.

## M3 — Digital Twin

**Status:** CPU workload calibration and arithmetic complete; multi-domain physical modeling partial.

- [x] Single-host integer least-squares CPU calibration from measured LCG workloads; simulation calls verified `predict_runtime_ns`; validation calls `relative_error_ppm`/`within_tolerance_ppm`.
- [x] Multi-domain model status: `cpu` calibrated/observed; `cache`, `memory`, `storage`, `network`, `gpu`, `power` observed or unavailable; `concurrency`, `contention`, `transfer`, `latency_throughput` unavailable.
- [x] What-if targets and validation storage; uncalibrated domains never filled with invented numbers.
- [ ] Thermal/power/NUMA models, cache hit/miss modeling, independent multi-domain validation.
- [ ] Physical validity/generalization outside measured host/workload/session remains `UNVERIFIED`.

## M4 — Experiment Laboratory and Fault Injection

**Status:** implemented for bounded workloads, experiments and simulated faults; advanced scheduling partial.

- [x] Workloads `cpu`, `memory`, `storage`, `network` (loopback UDP), `concurrent`; bounded units, deterministic seed, explicit intensive authorization above 64 MiB; `gpu` reports `unavailable`.
- [x] Real pre/post `/proc/stat` snapshots, derived host-busy ratio via verified core, stored experiment records and comparison (`NOT_COMPARABLE` for incompatible kinds/units).
- [x] Simulated-only fault injection: 8 deterministic scenarios on abstract Twin values, `host_effects: none`; unknown scenarios rejected with usage error.
- [ ] Floating-point/vector/branch workloads, storage queue depth, NUMA, authorized remote network targets, mixed stress.
- [ ] Continuous telemetry during experiment execution and intermediate progress.
- [ ] Real fault injection remains deliberately unimplemented (would require sandboxing, limits, explicit confirmation and dedicated tests).

## M5 — Security & Integrity

**Status:** implemented and tested for the local perimeter; external authenticity not implemented.

- [x] Pure Rattle SHA-256, canonical JSON, domain-separated Merkle trees, manifest seal/verify, missing/added/modified/symlink/path-escape detection.
- [x] Rattle-native immutable JSON storage with hash-chained audit log, advisory locks for cooperating writers, atomic synced JSON writes, audit head/genesis/filename/sequence validation and concurrent append tests, session sealing, research entry auditing.
- [x] Read-only historical bundle index/verification under root `reports/`; historical bundles byte-for-byte preserved, local-only and excluded from publication by `/reports/` (never tracked/published).
- [ ] Digital signature / external trusted root for authenticity — not implemented.

## M6 — Intelligence and Causal Analysis

**Status:** implemented as descriptive analysis only; no causal claims.

- [x] Timelines, exact-timestamp Pearson correlation, median/MAD anomalies, baseline comparison, series statistics, speculative hypotheses with evidence/limitations.
- [x] Outputs labelled `DERIVED`/`SPECULATIVE` with `causal_claim: not_established`; stored records audited.
- [x] Integration with CLI, TUI and storage.
- [ ] Interactive baseline selection across sessions, formal statistical tests, guided experiment generation from hypotheses.
- [ ] No causal claim is or will be made without controlled experimental evidence.

## M7 — Terminal Workbench and Unified Launcher

**Status:** implemented as a complete terminal application with 12-area parity; no GUI.

- [x] Interactive line-oriented TUI covering Overview, Hardware Explorer, Live Telemetry, Digital Twin, Experiment Laboratory, Fault Injection Laboratory, Formal Verification, Security & Integrity, Causal Analysis, Research Workbench, Reports & Sessions and Settings.
- [x] All TUI actions call real Rattle services; non-interactive CLI subcommands with `--json` where supported; tables, dashboards and live textual telemetry; no mock/static data.
- [x] Unified launcher `bin/lattice`: arbitrary-CWD root resolution, dependency/core/Bazel validation, build when stale, help fallback (current binary or launcher usage without building/toolchain), duplicate-session guard, PID/token-verified stop, signal/child cleanup, XDG paths, no sudo/broad `pkill`, per-user install at `~/.local/bin/lattice` with terminal desktop entry.
- [x] Shared Fedora 45 test engine `scripts/lattice_test_completo.sh` with systemd user-scope resource limits, `SOLO_LATTICE`/`JOBS`, cached vs fresh distinction, safe sanitization, `NOT EXECUTED` prerequisite -> overall `BLOCKED`, sanitized Desktop report.
- [ ] Authentication/remote operation (not planned for single-host scope), advanced table filtering/sorting, JSON/PDF export beyond current Markdown/JSON outputs, persistent daemon telemetry.
- [ ] Optional future GUI only if explicitly authorized; none exists in 0.3.0.

## Prioritized next steps

1. Keep the verified certificate/evidence consistent with current core source after every change; add Rattle/AnTT properties only where real specifications and tests exist.
2. Validate Twin models against independent measurements and add thermal/power/NUMA models only with real data and declared assumptions.
3. Extend workloads and experiment scheduling within strict bounds; add continuous telemetry without compromising read-only guarantees.
4. Improve store lifecycle (retention/export/encryption) while retaining tamper-evidence, advisory-lock coordination, audit head validation and no external database dependency.
5. Follow upstream Rattle/AnTT changes; report upstream full-suite health honestly without patching the external checkout (six external FFI build failures at the recorded commit).
