# LATTICE Architecture

LATTICE 0.3.0 is a **Rattle-only** single-host cyber-physical intelligence platform with a terminal user interface. It observes Linux host state read-only, runs bounded workloads, calibrates and simulates a workload-specific Digital Twin, executes controlled experiments, simulates faults without host effects, verifies integrity evidence, and records everything in Rattle-native structured-file storage.

No Python runtime, SQLite database, HTTP server, browser Workbench or GUI backend is used or shipped. Historical sealed bundles under root `reports/` are local-only, preserved byte-for-byte, excluded from publication by the root-anchored `/reports/` rule in `.gitignore` (never tracked or published), and are not part of the active runtime.

## 1. Component map

```text
+----------------------------------------------------------------------+
| Terminal UI (app/src/tui.rt) and CLI (app/src/cli*.rt)               |
| 12 Workbench areas + workloads + doctor + demo + version/help        |
+----------------------------------+-----------------------------------+
| Rattle application services      | app/src/*.rt                       |
| observer, workloads, twin,       |                                    |
| experiments, faults, formal,     |                                    |
| security/integrity, storage v4,  |                                    |
| causal, reports, config, JSON,   |                                    |
| SHA-256, time, utilities         |                                    |
+----------------+----------------------------------+------------------+
| verified core  | pure integer contracts and tables | core/src/lib.rt  |
|                | AnTT specs/proofs                 | core/specs, proofs|
+----------------+-----------------------------------+------------------+
| POSIX shell boundary: bin/lattice, scripts/*.sh                       |
| root resolution, Bazel/Rattle discovery, build, process lifecycle,    |
| test-engine orchestration, per-user installation                      |
+----------------------------------------------------------------------+
```

### Rattle application (`app/src/`)

All application logic is implemented in Rattle (`#![dialect(Rust)]`):

| Module | Responsibility |
|---|---|
| `main.rt`, `lib.rt`, `cli.rt` | Entry point, module declarations, argument dispatch and help |
| `cli_common.rt` | CLI helpers, tables, JSON error output, storage/session resolution |
| `cli_observe.rt` | Overview, Hardware Explorer, Live Telemetry, workloads, doctor |
| `cli_twin.rt` | Digital Twin, Experiment Laboratory, simulated Fault Injection |
| `cli_assurance.rt` | Formal Verification, Security & Integrity, Causal Analysis, Research Workbench, Reports & Sessions, Settings, demo |
| `tui.rt` | Line-oriented interactive menu for the 12 Workbench areas |
| `observer.rt` | Read-only `/proc`, `/sys`, `/etc/os-release` observation and validation; redacted hostname, machine-id only contributes to SHA-256 `system_id` pseudonym, explicit privacy/provenance fields |
| `workloads.rt` | Bounded in-process CPU, memory, temporary-file storage, loopback UDP and concurrent workloads; explicit GPU unavailability |
| `twin.rt` | Integer least-squares CPU calibration, multi-domain model, simulation via verified core, validation, what-if |
| `experiments.rt` | Pre/post `/proc/stat` snapshots, bounded workload execution, experiment comparison |
| `faults.rt` | Eight deterministic fault scenarios applied only to abstract Twin values |
| `formal.rt` | Property registry, core source contract inventory, certificate verification with distinct canonical-document SHA-256 and raw-file SHA-256 |
| `security.rt`, `integrity.rt`, `sha256.rt` | Security overview, bundle seal/verify, Merkle proof, SHA-256, canonical hashing |
| `storage.rt` | Rattle-native `lattice.storage.v4` immutable JSON records, hash-chained audit log, advisory locks (`records.lock`, `audit.lock`), audit head validation |
| `causal.rt` | Timelines, exact-timestamp correlation, median/MAD anomalies, series comparison, speculative hypotheses |
| `report.rt` | English Markdown demo/session reports from supplied JSON only |
| `config.rt` | `lattice.config.v1` JSON settings with strict value validation |
| `json.rt`, `time.rt`, `util.rt` | Deterministic JSON (atomic saves use unique `{path}.tmp.{pid}.{monotonic_ns}`, `sync_all()` and cleanup), clocks/sleep, paths/parsers/IDs |
| `demo.rt` | Fresh single-host demo bundle generation and sealing |

Rattle application code receives the Rattle safety/typing verdict and is covered by `//app:lattice_app_test`. It is not functionally proved and never reported as `PROVED`.

### Verified core (`core/`)

`core/src/lib.rt` contains pure total integer/table functions with no I/O: metric kind codes, units, plausibility bounds, memory subtraction, integer ppm ratio, linear runtime prediction, absolute difference, relative error and tolerance decision. `core/specs/Lib.antt` defines the mathematical vocabulary and `core/proofs/Lib.antt` selects the automatic proof tactic.

The Rattle/AnTT proof-checking build target is `//core:lattice_core`. The current source has **12 contract functions with 17 `ensures` clauses and 13 `requires` clauses**. `//core:lattice_core_test` adds **9 Rattle tests**. `PROVED` is claimed only for these contracts and only while the verification certificate is consistent with the current core source and records a successful proof-checking build.

### POSIX shell boundary (`bin/lattice`, `scripts/*.sh`)

Rattle does not expose process spawn/kill or `prctl(PR_SET_PDEATHSIG)` in its current standard library. The minimal POSIX shell layer exists only for OS lifecycle and build/test operations that Rattle cannot perform itself:

- Resolve project root through symlinks from any CWD.
- Locate Bazel and the external Rattle checkout; build `//app:lattice_rattle` when missing or stale.
- Show launcher usage for `-h`/`--help`/`help` when no current built binary exists, without building or requiring Bazel/Rattle.
- Start/stop/status the interactive Rattle binary with a PID/token-verified session in XDG runtime paths.
- Configure security snapshots; delegate to the shared test engine.
- Install the per-user launcher, configuration and terminal desktop entry.

The shell contains no business logic, no telemetry algorithm, no storage implementation and no second application surface. Every application command `exec`s or delegates to the compiled Rattle binary or test engine. Python is never invoked.

## 2. Data flow

1. **Observation:** `observer::capture` reads `/proc` and `/sys`, builds typed `observations` validated against `lattice_core` tables, hashes hostname+machine-id into a 32-hex pseudonymous `system_id` (machine-id never emitted in clear text), redacts hostname, emits explicit read-only provenance fields, and does not collect raw hostnames, MAC addresses or serials.
2. **Workloads:** deterministic bounded operations execute inside the Rattle process; CPU time uses `CLOCK_PROCESS_CPUTIME_ID` and wall time `CLOCK_MONOTONIC`. Missing capabilities (GPU) are explicitly `unavailable`.
3. **Twin:** measured CPU calibration points feed an exact integer least-squares slope through the origin. Simulation calls verified `lattice_core::predict_runtime_ns`; validation calls `relative_error_ppm` and `within_tolerance_ppm`. Uncalibrated domains remain `unavailable`.
4. **Experiments:** pre/post `/proc/stat` snapshots, real workload, derived host busy ratio, record stored in `experiments`/`workloads` collections.
5. **Faults:** transform only an abstract Twin prediction; every result declares `simulated_only: true`, `host_effects: none`.
6. **Causal analysis:** computes descriptive statistics, exact-timestamp correlation, median/MAD anomalies, comparisons and `SPECULATIVE` hypotheses; it never establishes causation.
7. **Integrity:** `sha256.rt` and `integrity.rt` produce canonical document hashes, SHA-256 artifact manifests and domain-separated Merkle roots/inclusion proofs.
8. **Storage:** immutable JSON records plus SHA-256 hash-chained audit entries under the XDG data root; cooperating writers use advisory `records.lock`/`audit.lock`, JSON writes are atomic with unique temporary names and `sync_all()`, and audit verification validates missing/corrupt/stale heads and sequence consistency.
9. **Reports and demo:** Markdown and JSON rendered from executed documents only, bundled and sealed with a manifest; root `reports/` is never modified, tracked or published.

## 3. Storage and configuration

- Store root default: `$LATTICE_DATA_DIR/store`, else `$XDG_DATA_HOME/lattice/store`, else `~/.local/share/lattice/store`.
- Storage schema: `lattice.storage.v4`, format `rattle-native-json-files`. Collections: `hosts`, `sessions`, `snapshots`, `workloads`, `experiments`, `models`, `simulations`, `comparisons`, `faults`, `causal`, `research`, `reports`, `artifacts`, `events`.
- Immutable records are stored at `records/<collection>/<id>.json`; explicit lifecycle rewrites (session seal, research status) are audited. Audit entries are at `audit/entries/<seq>.json` with `audit/head.json`; verification recomputes the chain, rejects missing/corrupt/stale/mismatched heads, checks filename/sequence consistency and an empty store against the genesis head. Advisory lock files `records.lock`/`audit.lock` serialize cooperating writers only (not multi-user security); there is no transaction, encryption or retention layer.
- Config defaults to `$XDG_CONFIG_HOME/lattice/config.json` or `~/.config/lattice/config.json`, overridable with `LATTICE_CONFIG_FILE`. JSON schema `lattice.config.v1`; invalid values are rejected, unknown keys ignored with warnings.
- No SQLite, database server, Python process or network service is involved.

## 4. Interfaces and surfaces

- **Unified launcher:** `bin/lattice` (`lattice` command when installed). It delegates help/version/subsystems/doctor/demo to the Rattle binary (help falls back to launcher usage without toolchain/binary) and owns `dev`, `stop`, `status`, `test`, `install`.
- **Rattle binary:** `bazel-bin/app/lattice_rattle` (`//app:lattice_rattle`), with `--help` listing all commands.
- **Interactive TUI:** line-oriented menu covering 12 Workbench areas; each action delegates to the same service/CLI dispatcher.
- **Non-interactive CLI:** subsystem commands with `--json` where supported; exit codes `0` success, `1` runtime/verification failure, `2` usage error.
- **No network protocol:** there is no HTTP API, WebSocket, browser UI or GUI protocol. Loopback UDP is used only by the bounded network workload.

## 5. Resource and safety boundaries

- Workloads enforce explicit size/unit bounds; memory and storage workloads above 64 MiB require `--intensive`/`--allow-intensive`; CPU loops are capped at 50,000,000 iterations. No privileged operation, kernel module, device write, remote network target or real fault injection exists.
- The test engine runs under a systemd user scope when available (`CPUQuota=90%`, `MemoryHigh` 80% RAM, `MemoryMax` 90% RAM, `Nice=10`, `IOWeight=50`) and reports fallbacks honestly. Bazel sandboxing remains enabled.
- Demo and test outputs refuse to overwrite non-empty directories; sealed root `reports/` bundles are read-only, local-only and excluded from publication by `/reports/`.
