# LATTICE Overview (Agent Reference)

LATTICE 0.3.0 is a **Verified Cyber-Physical Intelligence Platform** for a single Linux host, implemented in Rattle with a terminal interface (CLI + interactive TUI). It observes real host state read-only, runs bounded workloads, calibrates and validates a workload-specific Digital Twin, runs controlled experiments, simulates fault scenarios without host effects, maintains formal-verification status, seals/verifies integrity evidence, offers descriptive causal analysis and stores everything in Rattle-native structured files.

## What exists

- **Terminal application** (`app/src/`): English-only CLI and line-oriented TUI covering 12 areas: Overview, Hardware Explorer, Live Telemetry, Digital Twin, Experiment Laboratory, Fault Injection Laboratory, Formal Verification, Security & Integrity, Causal Analysis, Research Workbench, Reports & Sessions, Settings. All actions call real Rattle services; unavailable features are explicit.
- **Verified core** (`core/`): 12 pure total Rattle/AnTT contract functions (17 `ensures`, 13 `requires`) with metric tables, memory subtraction, ppm ratio, linear runtime prediction, absolute difference, relative error and tolerance decision. `PROVED` applies only here with a consistent certificate and passing `//core:lattice_core` build.
- **Physical Observer**: read-only in-process `/proc`, `/sys`, `/etc/os-release` capture with 11 typed metrics validated by core; hostname redacted, machine-id never emitted in clear text and contributes only to pseudonymous SHA-256 `system_id`, no raw hostname/MAC/serial; explicit read-only provenance fields tested.
- **Bounded workloads**: CPU LCG, memory touch, private temp-file storage, loopback UDP, concurrent threads; explicit bounds and intensive authorization >64 MiB; GPU `unavailable`.
- **Digital Twin**: integer least-squares CPU calibration from measured workloads; simulation via verified `predict_runtime_ns`; validation via verified `relative_error_ppm`/`within_tolerance_ppm`; multi-domain statuses with uncalibrated domains `unavailable`; physical validity `UNVERIFIED`.
- **Experiment Laboratory / Fault Injection**: pre/post `/proc/stat` snapshots and stored comparisons; 8 simulated-only fault scenarios on abstract Twin values (`host_effects: none`).
- **Security & Integrity / Storage**: pure Rattle SHA-256, canonical hashing, domain-separated Merkle tree, manifest seal/verify, inclusion proofs; Rattle-native `lattice.storage.v4` immutable JSON records with hash-chained audit log, advisory `records.lock`/`audit.lock` for cooperating writers, atomic synced JSON writes (unique temp names + `sync_all()` + cleanup), audit head/genesis/filename/sequence validation; sessions and research entries; certificate verification distinguishes canonical-document SHA-256 from raw-file SHA-256.
- **Causal Analysis**: descriptive timelines, exact-timestamp correlation, median/MAD anomalies, comparisons, speculative hypotheses; never causation.
- **Unified launcher / installer / test engine**: POSIX shell only for lifecycle/build/test; `bin/lattice` (help fallback to launcher usage without toolchain/binary), `scripts/install_launcher.sh`, `scripts/lattice_test_completo.sh` (safe sanitization, `NOT EXECUTED` prerequisite -> overall `BLOCKED`); evidence/certificate regenerated with POSIX shell + `/usr/bin/jq` + Rattle only.

## What does not exist

No Python runtime/backend/adapter/test engine; no SQLite database; no HTTP server/WebSocket/browser Workbench; no GUI/GTK/WebKit shell; no real fault injection; no GPU driver-tool telemetry/execution; no continuous telemetry daemon; no signatures/external trusted root; no Git repository/remote in the current workspace. Historical sealed bundles under root `reports/` remain original-language/historical, byte-for-byte unchanged, local-only and excluded from publication by `/reports/` (never tracked/published). External upstream Rattle `//...` is not green at the recorded commit (exit 1, 2,077,323 ms, 4,086 passed, 6 FFI targets failed to build: four `callbacks` targets with a `call_once` glibc conflict and two static `images` targets missing `-lc`/`-lstdc++`/`-lm`; LATTICE has no FFI usage, checkout unmodified).

## Key docs

`README.md`, `docs/ARCHITECTURE.md`, `docs/BUILD_AND_TEST.md`, `docs/PROTOCOL.md`, `docs/DATA_MODEL.md`, `docs/DEMO.md`, `docs/VERIFICATION.md`, `docs/PROJECT_STATUS.md`, `docs/THREAT_MODEL.md`, `docs/WORKBENCH.md`, `docs/RATTLE_FEASIBILITY.md`.
