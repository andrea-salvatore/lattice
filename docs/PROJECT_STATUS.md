# LATTICE Project Status

Status date: 2026-12-30. Version: `0.3.0` (`lattice` app version `0.3.0-rattle`, module version `0.3.0`). Repository: local workspace, **no Git repository** in this directory.

## Implemented and verified

| Area | State | Evidence / notes |
|---|---|---|
| Rattle-only application migration | Implemented, `TESTED` | All services/CLI/TUI/storage/integrity/tests live in `app/src/*.rt`; Python application layers/scripts/tests removed; no Python runtime dependency. |
| Verified Rattle core | `PROVED` confined to core | `core/src/lib.rt`: 12 contract functions, 17 `ensures`, 13 `requires`; `//core:lattice_core` proof-checking build exits 0 (final build; unchanged core actions were served from Bazel's action cache at the final verification run, recorded verbatim in `core_build.log`); `//core:lattice_core_test`: 9 passed, 0 failed (fresh execution with `--nocache_test_results` 2026-12-30). |
| Rattle application tests | `TESTED` | `//app:lattice_app_test`: 54 passed, 0 failed (fresh execution 2026-12-30), including atomic JSON save, storage advisory locks/audit head validation/concurrent appends, formal canonical-vs-raw hash distinction and observer privacy/provenance tests. |
| Physical observer | `TESTED` | Read-only `/proc`, `/sys`, `/etc/os-release`; 11 typed metrics validated by core; hostname redacted, machine-id contributes only to pseudonymous SHA-256 `system_id`, no MAC/serial; explicit privacy and read-only provenance fields tested. |
| Bounded workloads | `TESTED` | CPU LCG, memory touch, scratch-file storage, loopback UDP, concurrent; explicit bounds and intensive authorization; GPU unavailable. |
| Digital Twin | `TESTED`, validity `UNVERIFIED` | Single-host integer least-squares CPU calibration, verified-core simulation/validation, what-if, observed/calibrated/unavailable domains; no thermal/power/NUMA/cache hit/miss claims. |
| Experiment Laboratory | `TESTED` | Real pre/post `/proc/stat` snapshots, bounded workloads, stored experiments, descriptive comparisons with `NOT_COMPARABLE` when needed. |
| Simulated Fault Injection | `TESTED`, simulated only | 8 scenarios on abstract Twin values; `host_effects: none`, `no_real_fault_injected: true`; unknown scenarios rejected. |
| Formal Verification registry | `TESTED` | Source inventory, property registry, certificate verification with `certificate_hash_kind: canonical-document-sha256`, canonical-document `certificate_hash_sha256` and raw-file `certificate_file_sha256`; never promotes application modules to `PROVED`. |
| Security & Integrity | `TESTED` | Pure Rattle SHA-256, canonical hashing, Merkle tree/proofs, manifest seal/verify, audit chain and head validation, storage overview. Tamper-evident, not signed. |
| Rattle-native storage v4 | `TESTED` | Immutable JSON records, sessions, research entries, hash-chained audit with missing/corrupt/stale head detection and genesis/name checks; advisory `records.lock`/`audit.lock` for cooperating writers; atomic JSON writes use unique `{path}.tmp.{pid}.{monotonic_ns}` names, `sync_all()` and cleanup; `sqlite_used: false`, `python_runtime_used: false`. |
| Descriptive Causal Analysis | `TESTED` | Stats, exact-timestamp Pearson correlation, median/MAD anomalies, series compare, timelines, speculative hypotheses; no causal claims. |
| Research / Reports & Sessions / Settings | `TESTED` | Research CRUD/status, session lifecycle, English Markdown reports, read-only historical bundle index, strict JSON config. |
| Terminal application | `TESTED` | 12-area interactive TUI + non-interactive CLI subcommands, tables, live textual telemetry, JSON output; no mocks/static telemetry. |
| Unified launcher & installer | `TESTED` by execution | `bin/lattice`, `scripts/install_launcher.sh`, terminal desktop entry; arbitrary-CWD root resolution, duplicate-session guard, token-verified stop, XDG paths, no sudo; `-h`/`--help`/`help` uses a current already-built binary or launcher usage fallback without building or requiring Bazel/Rattle. |
| Fedora 45 test engine | `TESTED` by execution | `scripts/lattice_test_completo.sh`: systemd user scope applied (`CPUQuota=90%`, 80%/90% memory limits, `Nice=10`, `IOWeight=50`); copied standalone `SOLO_LATTICE=1 JOBS=2` run PASSED (10 passed, 1 skipped upstream; cached tests labeled `CACHED`); installed launcher `test --fresh` run PASSED (fresh tests labeled `FRESH`, 10 passed, 1 skipped upstream); `NO_SCOPE=1` run PASSED with `disabled-by-request` fallback reported; Desktop reports generated. `lattice test --full` ran all 10 LATTICE checks PASSED and honestly reported external upstream Rattle `//...` FAILED (exit 1, 2,077,323 ms; 4,086 tests passed, 6 FFI targets failed to build). Mixed cached/executed output classifier fixed and validated; sanitization helpers tolerate an empty resolved root, and any `NOT EXECUTED` prerequisite now yields overall `BLOCKED` (exit 1). |
| Documentation/localization | Implemented | README, master spec, docs, agent instructions, schemas and evidence rewritten in English for Rattle-only architecture. README includes a status snapshot, table of contents, Fedora 45 quick start and GitHub-readiness guidance; `.env.example` documents safe launcher/engine placeholders; `.gitignore` verified in an isolated Git test (preserves evidence logs/inventories, schemas, `MODULE.bazel.lock`, templates and certificate; ignores secrets, caches and local artifacts; root `reports/` excluded by `/reports/`, nested `reports/` not ignored). Root historical `reports/` is local-only, kept unchanged, never tracked/published. |

## Verified environment

- Fedora Linux 45 Workstation x86_64, kernel `7.3.11-300.fc45.x86_64`, 8 logical CPUs, ~15.4 GiB RAM.
- Bazel 9.4.0; external Rattle/AnTT checkout at commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`.
- Host system Python, if present, is **not used** by LATTICE build, tests, demo, launcher, installer or evidence generation.
- `systemd-run --user --scope --nice=10 -p CPUQuota=90% -p MemoryHigh=... -p MemoryMax=... -p IOWeight=50` works on this host; the test engine reports scope status honestly (applied in the final standalone and `lattice test --fresh` runs, preserving explicit `JOBS=2`).
- Final certificate generated `2026-12-30T09:12:18.783Z`; `lattice formal verify` checks `63` evidence/source files, reports canonical-document and raw-file SHA-256 values and passes; `lattice doctor` reports 0 failures and 0 warnings on the verified host. Evidence/certificate generation used POSIX shell + `/usr/bin/jq` + Rattle only.

## Known limitations and unresolved items

- Only the enumerated 12 core contract functions are `PROVED`; no whole-program proof and no general Digital Twin physical-validity proof.
- Observer readings are kernel-reported and assumed truthful; physical authenticity is `UNVERIFIED`.
- Twin covers the calibrated single-thread LCG workload only; thermal, power, NUMA, cache behavior, contention, transfers and latency/throughput are not modeled; uncalibrated domains remain `unavailable`.
- GPU execution and external driver-tool telemetry are unavailable; no synthetic data is produced.
- Fault injection is simulated only; real faults are not implemented.
- Causal analysis is descriptive; no causal effect is established.
- Integrity is tamper-evident relative to manifests/audit chain, not a signature; same-user attacker and multi-user isolation are outside the boundary. Storage uses advisory locks for cooperating writers, atomic synced JSON writes and audit head validation, but has no transactions, encryption, signatures or retention policy.
- No GUI, HTTP server, browser UI, PDF export, continuous telemetry daemon, SQLite backend or Python runtime exists.
- Upstream Rattle full `//...` suite in the external checkout is not green at the recorded commit: the final `lattice test --full` run reported exit 1 after 2,077,323 ms, with 4,086 tests passed and 6 FFI test targets failing to build externally. Four `callbacks` targets fail compiling `tests/ffi/callbacks/callers.c` due to a conflicting `call_once` declaration against glibc (`void call_once(once_flag *, void (*)(void))`); two `images` static targets fail CppLink with missing static `-lc`, `-lstdc++` and `-lm`. LATTICE has no FFI usage; unresolved upstream, reported honestly and checkout unmodified.
- Root historical sealed `reports/` bundles remain original-language/historical, local-only, excluded from publication by `/reports/`, and are not regenerated, re-sealed, tracked or published.
