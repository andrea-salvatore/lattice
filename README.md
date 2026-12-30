# LATTICE

**Low-level Architecture, Testing, Telemetry, Intelligence & Computational Engineering**

**Verified Cyber-Physical Intelligence Platform — Rattle-only terminal edition (0.3.0)**

*Observe. Understand. Simulate. Verify.*

LATTICE is an experimental single-host cyber-physical intelligence platform and research workbench. Its current architecture is **Rattle-only**: the terminal application, observer, Digital Twin, bounded workloads, experiment engine, simulated-only fault injection, formal verification registry, security and integrity services, Rattle-native structured-file storage, descriptive causal analysis, reports, sessions, configuration, CLI and interactive terminal interface are implemented in Rattle (`app/src/*.rt`). Selected pure integer/table contracts are specified and checked with Rattle/AnTT in the verified core (`core/`). A minimal POSIX shell layer (`bin/lattice`, `scripts/*.sh`) is used only for OS lifecycle and build/test operations that Rattle does not expose.

> **Status:** experimental research preview, not a security, physical-accuracy or conformity certification. Only the **12 enumerated Rattle/AnTT core contract functions (17 `ensures` clauses)** are `PROVED`, and only when the verification certificate matches the current core source. Every application module is `TESTED` or `UNVERIFIED`; no whole-program proof is claimed. Physical authenticity of observations, general Digital Twin accuracy, causal claims and kernel/firmware truthfulness remain `UNVERIFIED` or `ASSUMED`.

**No Python runtime, SQLite database, HTTP Workbench or GUI backend is used or shipped.** Historical sealed reports under `reports/` are local-only, preserved byte-for-byte as historical artifacts, and excluded from publication by the root-anchored `/reports/` rule in `.gitignore`; they are never tracked, committed or published. All new reports, logs and documentation are English.

## Contents

- [Status snapshot](#status-snapshot)
- [Quick start (Fedora 45)](#quick-start-fedora-45)
- [Overview](#overview)
- [Rattle-only architecture](#rattle-only-architecture)
- [Rattle/AnTT foundation](#rattleantt-foundation)
- [Components](#components)
- [Trust boundaries](#trust-boundaries)
- [Requirements](#requirements)
- [Fedora 45 installation](#fedora-45-installation)
- [Launcher usage](#launcher-usage)
- [Terminal application and 12-area parity](#terminal-application-and-12-area-parity)
- [Testing, demo and diagnostics](#testing-demo-and-diagnostics)
- [Historical sealed demo evidence](#historical-sealed-demo-evidence)
- [Repository hygiene and GitHub readiness](#repository-hygiene-and-github-readiness)
- [Repository structure](#repository-structure)
- [Documentation](#documentation)
- [Limitations](#limitations)
- [Roadmap](#roadmap)
- [License](#license)

## Status snapshot

Verified on Fedora Linux 45 Workstation x86_64 on 2026-12-30. See [`docs/VERIFICATION.md`](docs/VERIFICATION.md), [`docs/PROJECT_STATUS.md`](docs/PROJECT_STATUS.md) and [`docs/AUDIT_MATRIX.md`](docs/AUDIT_MATRIX.md) for evidence and detailed limits.

| Item | Current verified state |
|---|---|
| Application language | Rattle (`#![dialect(Rust)]`) for all application logic; POSIX shell only for OS lifecycle/build/test |
| Removed surfaces | No Python runtime/backend/test engine, SQLite, HTTP server, browser UI, GUI toolkit or continuous daemon |
| Verified core | `//core:lattice_core` proof-checking build exits 0; **12 contract functions, 17 `ensures`, 13 `requires`** (`PROVED` confined to these contracts) |
| Fresh core tests | `//core:lattice_core_test`: **9 passed, 0 failed** |
| Fresh application tests | `//app:lattice_app_test`: **54 passed, 0 failed**; `//app:lattice_rattle` builds |
| Verification registry | `PROVED=12`, `TESTED=9`, `ASSUMED=2`, `UNVERIFIED=4`, `FAILED=0` (27 entries) |
| Certificate | `docs/verification/verification_certificate.v1.json`, generated `2026-12-30T09:12:18.783Z`; `lattice formal verify` checks `63` evidence/source files and reports both canonical-document and raw-file SHA-256 values |
| LATTICE test engine | `lattice test` / copied standalone / `--fresh` / `--no-scope`: **10 PASSED, 0 FAILED, 1 SKIPPED** (upstream Rattle `//...` skipped in LATTICE-only mode) |
| Full test engine | `lattice test --full`: all **10 LATTICE checks PASSED**; external upstream Rattle `//...` **FAILED** (exit 1, 2,077,323 ms; 4,086 tests passed, 6 FFI tests failed to build in the external checkout); overall exit 1 reported honestly |
| CLI/TUI/launcher smoke | CLI subsystem smoke **83 passed, 0 failed**; TUI smoke all 12 areas present; launcher lifecycle **22 passed, 0 failed** |
| Repository hygiene | Secret/leak scans clean; targeted `.gitignore` verified in an isolated temporary Git test (root `reports/` ignored via `/reports/`, nested `reports/` not ignored); sealed root `reports/` (71 files) byte-for-byte baseline unchanged and never published |
| Git state | Local workspace, **not a Git repository**; no commits, remotes or publication were created |

## Quick start (Fedora 45)

```bash
cd /path/to/Lattice

# Point to the external Rattle/AnTT checkout (defaults to ~/rattle/rattle)
export RATTLE_MODULE=/path/to/rattle/rattle

# Build/validate through the unified launcher
./bin/lattice --version
./bin/lattice doctor

# Install the launcher for the current user (no sudo, no Python)
./bin/lattice install
# Ensure ~/.local/bin is on PATH, then:
lattice
lattice --help
```

`lattice` opens the interactive 12-area terminal workbench. Use `lattice <subsystem> ...` for non-interactive commands, `lattice test` for LATTICE checks, `lattice test --full` to also run the external upstream Rattle suite, and `lattice demo --out-dir /tmp/lattice-demo-$(date +%s)` for a fresh single-host demo bundle.

## Overview

LATTICE observes a Linux host read-only, calibrates a Digital Twin model on a real bounded workload, executes a separate target workload, compares simulated and observed CPU time with exact integer arithmetic, and records evidence with SHA-256 and Merkle integrity. The same services are available through non-interactive CLI commands and an interactive 12-area terminal workbench.

The unified `lattice` launcher resolves the project root from any working directory, validates dependencies, builds the compiled Rattle binary when needed, manages a verified interactive session, and delegates application commands to that binary. The terminal application writes only to explicit user paths and XDG directories; it never modifies sealed historical bundles.

### Problem and objectives

Cyber-physical experiments often mix measured data, simulated estimates and assumptions without keeping their epistemic status distinct. Claims of verification are frequently disconnected from the exact contracts and evidence actually checked. LATTICE addresses this with a small formally checked pure core, explicit status labels (`PROVED`, `TESTED`, `ASSUMED`, `UNVERIFIED`, `FAILED`), explicit observation/simulation/derivation labels, tamper-evident manifests and a single auditable application language.

Objectives:

- Observe real hardware state read-only without root privileges and without inventing missing values.
- Run bounded, interruptible workloads and controlled single-host experiments.
- Build and validate a Digital Twin with exact integer arithmetic and explicit limits.
- Inject faults only as deterministic simulations with `host_effects: none`.
- Keep formal proof claims restricted to enumerated core contracts checked by Rattle/AnTT.
- Preserve integrity evidence and historical sealed bundles without manual hash edits.
- Provide a complete English terminal application backed only by Rattle services.
- Make repository hygiene, secret scanning and documentation verifiable and reproducible.

## Rattle-only architecture

```text
/proc, /sys, /etc/os-release (read-only)
                  |
                  v
      Rattle application (app/src/*.rt)
      observer · workloads · Digital Twin · experiments · simulated faults
      formal registry · security/integrity · storage v4 · causal analysis
      reports · sessions · research · settings · CLI · 12-area terminal UI
                  |
                  v
      Verified Rattle core (core/src/lib.rt + core/specs, core/proofs)
      pure integer contracts · Rattle/AnTT proof obligations
                  |
                  v
      Minimal POSIX shell bootstrap (bin/lattice, scripts/*.sh)
      root resolution · Bazel/Rattle discovery · build · PID/token session lifecycle
      shared test engine (lattice_test_completo.sh) · per-user installer
```

- **Application layer:** Rattle (`#![dialect(Rust)]`) modules under `app/src/` implement all I/O, parsing, serialization, SHA-256/Merkle, storage, algorithms, calculations, CLI, interactive terminal menus, tables, telemetry, configuration and tests.
- **Verified core:** `core/src/lib.rt` contains pure total integer/table functions with AnTT specifications (`core/specs/Lib.antt`) and proofs (`core/proofs/Lib.antt`). It performs no I/O.
- **Shell boundary:** `bin/lattice` and `scripts/*.sh` contain no application logic. Rattle lacks exposed process-spawn/kill/PDEATHSIG and full stdlib OS process APIs, so the POSIX shell handles launcher lifecycle, Bazel invocation, systemd scope setup and test orchestration. Python is never used, including as an adapter or hidden engine.
- **Storage:** Rattle-native structured-file storage (`lattice.storage.v4`, immutable JSON records and SHA-256 hash-chained audit log under XDG data paths). Cooperating writers use advisory lock files (`records.lock`, `audit.lock`), JSON writes use a unique sibling temporary path plus file sync before atomic rename, and audit verification rejects missing/corrupt/stale heads and corrupt entries. No SQLite is used (`sqlite_used: false`, `python_runtime_used: false`).
- **Interfaces:** one compiled Rattle binary (`//app:lattice_rattle`) for CLI and interactive TUI; shell launcher for build/lifecycle/test/install. There is no HTTP server, browser UI or native GUI.

## Rattle/AnTT foundation

`core/src/lib.rt` defines the verified contracts for metric codes/units/validation bounds, memory arithmetic, ppm ratios, linear runtime prediction, absolute difference, relative error and tolerance decisions. `bazel build //core:lattice_core` invokes the Rattle/AnTT proof checker and emits a safety/typing/proof verdict. The current core has **12 contract functions with 17 `ensures` clauses** and 13 `requires` clauses. `//core:lattice_core_test` contains 9 Rattle tests. Application code is checked by Rattle's safety verdict and covered by `//app:lattice_app_test` (54 tests); it is `TESTED`, not functionally proved.

`PROVED` is reported only when `docs/verification/verification_certificate.v1.json` matches the current core contract counts and records `core_build_exit_code: 0`, with evidence hashes verified against disk. See [`docs/VERIFICATION.md`](docs/VERIFICATION.md).

## Components

| Component | Implementation | Status |
|---|---|---|
| Verified Rattle core | `core/src/lib.rt`, `core/specs/Lib.antt`, `core/proofs/Lib.antt` | 12 contracts / 17 ensures `PROVED` by Rattle/AnTT; 9 Rattle tests |
| Physical observer | `app/src/observer.rt` | Read-only `/proc`, `/sys`, `/etc/os-release`; redacted hostname, no MAC/serial collection, explicit privacy/provenance fields; `TESTED` |
| Bounded workloads | `app/src/workloads.rt` | `cpu`, `memory`, `storage`, `network` (loopback), `concurrent`; `gpu` explicitly unavailable; `TESTED` |
| Digital Twin | `app/src/twin.rt` | Calibration, simulation, validation, what-if, explicit unavailable domains; physical validity `UNVERIFIED` |
| Experiment Laboratory | `app/src/experiments.rt` | Bounded runs, counters, comparisons (`NOT_COMPARABLE` when units differ), stored records; `TESTED` |
| Fault Injection Laboratory | `app/src/faults.rt` | 8 deterministic scenarios, `SIMULATED`, `host_effects: none`; `TESTED` |
| Formal Verification | `app/src/formal.rt` | Property registry, core source inventory, certificate verification with distinct canonical-document and raw-file SHA-256; no automatic promotion; `TESTED` |
| Security & Integrity | `app/src/security.rt`, `app/src/integrity.rt`, `app/src/sha256.rt` | Bundle verify/seal, Merkle inclusion proofs, SHA-256, manifest checks, audit overview; `TESTED` |
| Storage & sessions | `app/src/storage.rt` | `lattice.storage.v4` immutable JSON records, sessions, research entries, advisory locks for cooperating writers, hash-chained audit with head validation, atomic synced JSON writes, settings; `TESTED` |
| Causal Analysis | `app/src/causal.rt` | Descriptive statistics, exact-timestamp correlation, anomalies, comparisons, speculative hypotheses; `causal_claim: not_established` |
| Reports & Sessions | `app/src/report.rt`, `app/src/cli_assurance.rt` | Markdown report rendering, session reports, read-only historical bundle index; `TESTED` |
| Research Workbench | `app/src/storage.rt`, `app/src/cli_assurance.rt` | Local notes/hypotheses/questions CRUD with tags and statuses; `TESTED` |
| Settings | `app/src/config.rt` | Validated JSON config at XDG config path with explicit defaults; `TESTED` |
| Terminal application | `app/src/cli*.rt`, `app/src/tui.rt`, `app/src/main.rt` | CLI subcommands, tables, live textual telemetry, 12-area interactive menu; `TESTED` |
| Launcher and installer | `bin/lattice`, `scripts/install_launcher.sh`, `packaging/lattice.desktop.in` | POSIX shell lifecycle/bootstrap only; help uses an already-built current binary or falls back to launcher usage without building or requiring the toolchain; per-user install; terminal desktop entry |
| Verification engine | `scripts/lattice_test_completo.sh` | Shared by `lattice test` and `lattice test --full`; resource-scoped, Desktop report |

## Trust boundaries

- **PROVED:** only the enumerated pure contracts of `lattice_core` accepted by the Rattle/AnTT proof checker when the certificate is consistent. Not I/O, parsers, storage, algorithms, application behavior, Twin validity or causality.
- **TESTED:** Rattle application modules covered by `//app:lattice_app_test`; shell launcher and test engine behavior verified by execution.
- **OBSERVED:** read-only kernel-reported `/proc` and `/sys` values and measured process timings. Kernel/firmware/driver/sensor truthfulness is `ASSUMED`/`UNVERIFIED`.
- **SIMULATED:** Twin predictions and every fault scenario. No real fault is injected.
- **DERIVED:** comparisons and tolerance decisions using verified core arithmetic; no causal claim.
- **UNVERIFIED:** general Digital Twin physical validity beyond the measured host/workload/session, physical authenticity, causality, whole-program proof, and upstream Rattle full-suite health.

Integrity manifests and Merkle roots detect changes relative to the manifest; without an external trusted root or signature they do not prove authenticity. The certificate is a hashed evidence snapshot, not a signature. A local attacker with the same user privileges is outside the defended boundary.

## Requirements

- Fedora Linux 45 Workstation x86_64 (other modern Linux x86_64 distributions may work but are not the verified target).
- Readable `/proc` and `/sys` (no root required).
- Bazel 9.4.0 and a local Rattle/AnTT checkout (not bundled and not on the Bazel Central Registry). The verified checkout commit is `3237c1496bb7566637d2bacf51c67d8c984d4e56`.
- POSIX `/bin/sh`, coreutils, `find`, `sed`, `awk`.
- No Python is required at runtime or for build, tests, demo, launcher or installer. Current evidence and certificate under `docs/verification/` are regenerated using POSIX shell + `/usr/bin/jq` + Rattle only (no Python).

## Fedora 45 installation

```bash
# From the LATTICE project directory
cd /path/to/Lattice

# Optional: point to the external Rattle checkout (defaults to ~/rattle/rattle)
export RATTLE_MODULE=/path/to/rattle/rattle

# Build and run the Rattle application binary through the launcher
./bin/lattice --version
./bin/lattice doctor

# Install the launcher for the current user (no sudo, no Python)
./bin/lattice install
# or: ./scripts/install_launcher.sh

# Ensure ~/.local/bin is on PATH, then:
lattice --help
```

`lattice install` creates `~/.local/bin/lattice -> <project>/bin/lattice`, backs up and migrates legacy `~/.config/lattice/config.json` to a clean `lattice.config.v1` file (mode 0600), and installs a terminal desktop entry at `~/.local/share/applications/lattice.desktop` (`Terminal=true`, `Icon=utilities-terminal`). No administrator rights or system package installation are used.

## Launcher usage

```bash
lattice                           # interactive 12-area terminal workbench
lattice dev                       # development session with diagnostics banner
lattice stop                      # stop only this project's verified session
lattice status [--json]           # session status (PID/token verified)
lattice demo [options]            # fresh single-host demo bundle (new/empty dir)
lattice test                      # LATTICE checks (SOLO_LATTICE=1 default)
lattice test --full               # LATTICE checks + separate upstream Rattle //...
lattice test --fresh              # force fresh Bazel test execution
lattice test --no-scope           # skip systemd user scope and report fallback
lattice doctor [--json]           # dependencies, core, Bazel/Rattle, storage, certificate
lattice --help                    # current Rattle binary help, or launcher usage fallback (no build/toolchain needed)
lattice <subsystem> ...           # non-interactive subsystem access
```

Launcher safety: project root is resolved through symlinks from any CWD; missing core files/Bazel/Rattle are reported with diagnostics; duplicate sessions are refused; session state uses `$XDG_RUNTIME_DIR/lattice` (fallback under `/tmp`), logs use XDG state paths; `stop` verifies `/proc/<pid>/environ` session token, binary command line and project root before TERM, escalating to KILL only after re-verification; `SIGINT`/`SIGTERM`/`SIGHUP`/EXIT trigger wrapper cleanup; no `sudo` and no broad `pkill`. The wrapper shell contains no second application implementation: it `exec`s the compiled Rattle binary for all application commands.

Environment overrides:

- Launcher/toolchain: `LATTICE_RATTLE_MODULE`/`RATTLE_MODULE`/`RATTLE_DIR`, `LATTICE_BAZEL`, `LATTICE_REBUILD`, `LATTICE_ROOT`, `LATTICE_BINARY`, `LATTICE_DATA_DIR`, `LATTICE_CONFIG_FILE`, `LATTICE_RUNTIME_DIR`, `LATTICE_LOG_DIR`, and XDG variables.
- Test engine: `SOLO_LATTICE`, `FRESH`, `NO_SCOPE`, `JOBS`, `LATTICE_ROOT`, `LATTICE_BAZEL`, `LATTICE_RATTLE_MODULE`, plus engine-specific `LATTICE_TEST_ROOT`, `LATTICE_TEST_BAZEL`, `LATTICE_TEST_RATTLE`.
- `.env.example` documents safe disabled placeholders; `.env` files are never auto-loaded.

## Terminal application and 12-area parity

Interactive menu areas and non-interactive access (all backed by real Rattle services):

| # | Area | Commands |
|---|---|---|
| 1 | Overview | `lattice overview [--json]` |
| 2 | Hardware Explorer | `lattice hardware [--out file.json] [--json]` |
| 3 | Live Telemetry | `lattice telemetry [--samples N] [--interval-ms N] [--json]` |
| 4 | Digital Twin | `lattice twin [status|calibrate|simulate|validate|what-if]` |
| 5 | Experiment Laboratory | `lattice experiments [run|list|show|compare]` |
| 6 | Fault Injection Laboratory (simulated only) | `lattice faults [list|simulate]` |
| 7 | Formal Verification | `lattice formal [inventory|verify|certificate|core]` |
| 8 | Security & Integrity | `lattice security [overview|audit|storage|verify|seal|proof|certificate]` |
| 9 | Causal Analysis (descriptive only) | `lattice causal [analyze|correlate|compare|hypothesis|timeline]` |
| 10 | Research Workbench | `lattice research [list|add|status]` |
| 11 | Reports & Sessions | `lattice reports [list|verify|session|show]`, `lattice sessions [list|show|create|seal]` |
| 12 | Settings | `lattice settings [show|path|keys|set|reset]` |

Additional subsystem: `lattice workloads [list|run]`. Unavailable features (for example GPU workload execution, unsupported causal causation, missing sensors) are reported explicitly; there are no mock data, fabricated graphs or static telemetry. There is no GUI in this release. Full command/exit-code details are in [`docs/PROTOCOL.md`](docs/PROTOCOL.md) and [`docs/WORKBENCH.md`](docs/WORKBENCH.md).

## Testing, demo and diagnostics

The shared test engine is `scripts/lattice_test_completo.sh` (executable from any CWD and copyable to `~/lattice_test_completo.sh`):

```bash
# LATTICE-only mode (default; upstream Rattle //... reported SKIPPED)
SOLO_LATTICE=1 JOBS=2 ./scripts/lattice_test_completo.sh

# Fresh test execution
FRESH=1 ./scripts/lattice_test_completo.sh --fresh

# Full mode: LATTICE checks plus separate upstream Rattle //... suite
./scripts/lattice_test_completo.sh --full

# Quick commands through the launcher
lattice test
lattice test --full
lattice doctor
lattice formal verify
lattice security overview
lattice demo --out-dir /tmp/lattice-demo-$(date +%s)
```

Resource policy: when a systemd user manager is available, the engine re-executes itself in a transient user scope with `CPUQuota=90%`, `MemoryHigh` 80% of RAM, `MemoryMax` 90% of RAM, `Nice=10` and `IOWeight=50`; otherwise it reports the fallback honestly. `JOBS` defaults to RAM-proportional jobs (~1 per 4 GiB capped by logical CPUs) and can be overridden (for example `JOBS=2`). Bazel sandbox remains enabled, `CCACHE_DISABLE=1` and `--action_env=CCACHE_DISABLE=1` are used, no `sudo`, no global package installs, no system Python changes and no `bazel clean --expunge`. The engine parses Bazel `Executed N out of M` summaries and cache markers to label cached, fresh, or mixed results, separates LATTICE targets from the upstream Rattle `//...` suite, sanitizes reports safely even when the project root is unresolved, and writes an English Markdown report with statuses `PASSED`, `FAILED`, `BLOCKED`, `SKIPPED`, `NOT EXECUTED` to the Desktop via `xdg-user-dir DESKTOP` (with fallbacks) plus an XDG state copy; any `NOT EXECUTED` prerequisite is reported as overall `BLOCKED`, not `INCOMPLETE`.

Final test results (2026-12-30):

- Fresh core tests: **9 passed, 0 failed**; fresh application tests: **54 passed, 0 failed**; core proof-checking build exits 0.
- `lattice test`, copied standalone `SOLO_LATTICE=1 JOBS=2` and `--fresh` runs: **10 PASSED, 0 FAILED, 1 SKIPPED** (upstream); cached and fresh labels reported accurately, including `MIXED (FRESH + CACHED)` classification.
- `--no-scope`: **PASSED** with the `disabled-by-request` fallback reported honestly.
- `lattice test --full`: all **10 LATTICE checks PASSED**; external upstream Rattle `//...` **FAILED** (exit 1, 2,077,323 ms; 4,086 tests passed, 6 FFI test targets failed to build in the external checkout); overall status `FAILED`, exit 1, reported honestly and never claimed green.

`lattice demo` writes a new English bundle to a new or empty directory (default under XDG data `demos/`), including observed capture, validation, calibration workload, Twin model/simulation, pre/post counters, target experiment, comparison, report, certificate copy and integrity manifest. It refuses non-empty directories and never touches `reports/`.

Diagnostics:

```bash
lattice doctor                    # required files, Bazel/Rattle, storage, certificate
lattice doctor --json             # machine-readable lattice.doctor.v1
lattice formal inventory          # property registry and status counts
lattice formal verify             # certificate schema/core counts/hashed files; canonical-document and raw-file SHA-256
lattice formal core               # core contract inventory
lattice security overview         # storage, audit, certificate, core source hash
lattice security audit            # verify hash-chained audit entries
lattice security storage          # storage report/counts
```

### Historical sealed demo evidence

`reports/demo_manual_20261226T111136Z` and all older bundles under `reports/` are local-only, preserved byte-for-byte as sealed historical evidence, excluded from publication by the root-anchored `/reports/` rule, and never tracked or published (some historical reports remain in their original Italian language and are not modified). The recorded `demo_manual` values are:

| Item | Historical value |
|---|---|
| Elapsed | `7.20 s` |
| Core | `lattice_core/1.0.0` |
| Simulated CPU time | `2.040.076.000 ns` |
| Observed CPU time | `2.110.168.452 ns` |
| Error | `33.216 ppm` |
| Tolerance | `200.000 ppm` |
| Result | `WITHIN_TOLERANCE` |
| Certificate copied | yes |
| Merkle root | `f031b89a97074d19d0d7bd342c76079f819e75a9a82a67e87dbb16b01c541eb1` |

`lattice demo` is a separate, fresh single-host demonstration and is not a general Digital Twin accuracy claim.

## Repository hygiene and GitHub readiness

- **Language:** all active source identifiers, comments, errors, CLI/TUI text, tests, schemas, certificates, documentation and agent instructions are English. Sealed historical `reports/` bundles are the only exception; they are local-only, preserved byte-for-byte and never published.
- **Secrets and local reports:** `.env.example` contains disabled placeholders only; `.env` files are never auto-loaded. Targeted `.gitignore` rules exclude real `.env` files, credentials, private keys, local state, Bazel outputs (`bazel-*`), local captures/logs, local database artifacts and Python bytecode/cache directories while preserving `.env.example`/templates, `.gitkeep` placeholders, `MODULE.bazel.lock`, schemas, verification evidence logs/inventories and the certificate. Root `reports/` is explicitly excluded from publication by the root-anchored `/reports/` rule (nested `reports/` directories are not ignored); it is local-only, never tracked, committed or published.
- **Validation:** `.gitignore` behavior was tested in an isolated temporary Git repository (expected files tracked, expected artifacts ignored, root `/reports/` ignored, nested `reports/` not ignored, no suspicious paths staged); active files were scanned for secrets/personal paths without printing values; root `reports/` checksums match the original baseline (71 files).
- **Git state:** this workspace is not a Git repository and has no remote. No `git init`, commit, push, release or publication has been performed; publication requires explicit authorization. When publishing, review `git status --ignored` before the first commit and never rewrite history or commit real secrets.

## Repository structure

```text
app/                    Rattle terminal application: all services, CLI, TUI and tests (app/src/*.rt)
core/                   verified Rattle core: core/src/lib.rt, AnTT specs/proofs, 9 Rattle tests
bin/lattice             unified POSIX shell launcher (bootstrap/lifecycle only)
scripts/                lattice_test_completo.sh, install_launcher.sh
packaging/              terminal desktop entry template
schemas/                JSON Schema Draft 2020-12 contracts and README
docs/                   architecture, verification, threat model, demo, CLI/TUI, data, status, roadmap
docs/verification/      English verification certificate and hashed evidence logs
reports/                local-only historical sealed bundles (excluded by /reports/; never modified or published)
artifacts/ data/        empty local work directories (.gitkeep only)
LATTICE_project_instructions_md/  permanent English Rattle-only project instructions for future agents
LATTICE_MASTER_SPEC.md  master engineering specification
README.md CHANGELOG.md CONTRIBUTING.md LICENSE NOTICE MODULE.bazel BUILD.bazel .gitignore .env.example
```

## Documentation

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — implemented Rattle-only architecture and data flow.
- [`docs/ARCHITECTURE_DECISIONS.md`](docs/ARCHITECTURE_DECISIONS.md) — architectural decision record.
- [`docs/VERIFICATION.md`](docs/VERIFICATION.md) — proof perimeter, evidence, fresh/cached status and limits.
- [`docs/BUILD_AND_TEST.md`](docs/BUILD_AND_TEST.md) — build, test engine, Fedora 45 resource limits and diagnostics.
- [`docs/DEMO.md`](docs/DEMO.md) — fresh demo and historical sealed bundle.
- [`docs/WORKBENCH.md`](docs/WORKBENCH.md) — terminal workbench areas and CLI mapping.
- [`docs/PROTOCOL.md`](docs/PROTOCOL.md) — CLI, exit codes, JSON documents and internal interfaces.
- [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md) — epistemic labels, storage v4, configuration, hashes and schemas.
- [`docs/SECURITY_AND_TRUST.md`](docs/SECURITY_AND_TRUST.md), [`docs/THREAT_MODEL.md`](docs/THREAT_MODEL.md) — trust boundaries, integrity versus authenticity, repository hygiene.
- [`docs/RATTLE_FEASIBILITY.md`](docs/RATTLE_FEASIBILITY.md) — observed Rattle/AnTT capabilities, shell boundary and upstream status.
- [`docs/AUDIT_MATRIX.md`](docs/AUDIT_MATRIX.md), [`docs/PROJECT_STATUS.md`](docs/PROJECT_STATUS.md), [`docs/ROADMAP.md`](docs/ROADMAP.md), [`docs/RESEARCH.md`](docs/RESEARCH.md), [`docs/ENGINEERING_STANDARDS.md`](docs/ENGINEERING_STANDARDS.md), [`docs/TECHNOLOGY_DECISIONS.md`](docs/TECHNOLOGY_DECISIONS.md).
- [`docs/verification/verification_certificate.v1.json`](docs/verification/verification_certificate.v1.json), [`schemas/README.md`](schemas/README.md), [`CONTRIBUTING.md`](CONTRIBUTING.md), [`CHANGELOG.md`](CHANGELOG.md), [`LICENSE`](LICENSE), [`NOTICE`](NOTICE).

## Limitations

- Only 12 pure `lattice_core` contract functions are `PROVED`; the application is not functionally proved and no whole-program proof is claimed.
- Digital Twin modeling is single-host and workload-specific; thermal, power, NUMA and cache hit/miss behavior are not modeled; uncalibrated domains remain `unavailable`. Physical validity is `UNVERIFIED`.
- Workloads are bounded in-process tests; GPU is unavailable; no remote network targets, real storage queue-depth tuning or intrusive stress testing is performed.
- Fault injection is simulated only. Real-host fault injection is intentionally not implemented.
- Causal analysis is descriptive; no causal effect is established.
- Integrity is tamper-evident relative to manifests/audit chain, not signed; no external trusted root or multi-user authentication exists. The store uses advisory locks for cooperating writers and audit head validation, but it is not a transactional database and has no encryption or retention policy.
- Root `reports/` historical sealed bundles are local-only, excluded from publication by `/reports/`, and never tracked or published.
- There is no GUI, HTTP server, browser UI, PDF export, continuous telemetry daemon or SQLite backend in this Rattle-only release.
- The upstream Rattle full `//...` suite is an external checkout concern: in final verification `lattice test --full` passed all 10 LATTICE checks and reported the upstream check `FAILED` (exit 1, 2,077,323 ms; 4,086 tests passed, 6 FFI tests failed to build in the external checkout); it is reported separately and never claimed green.
- Historical sealed bundles under `reports/` are frozen (including original language), excluded from publication, and are not regenerated or published.

## Roadmap

- Expand meaningful Rattle/AnTT proofs for additional pure parsers/arithmetic without claiming whole-program proof.
- Add more Digital Twin domains only when real observations and validation exist; never invent unavailable values.
- Extend storage queries/retention and report formats while preserving `lattice.storage.v4` compatibility and hash-chain verification.
- Improve launcher/test-engine diagnostics and cross-distribution fallbacks while keeping Rattle-only application logic.
- Investigate the external upstream Rattle `//...` suite failure separately; do not patch the toolchain or weaken sandboxing.

## License

Original LATTICE source code and documentation are licensed under the Apache License, Version 2.0 (see [`LICENSE`](LICENSE) and [`NOTICE`](NOTICE)). Rattle/AnTT are external research software from Anthropic PBC, not bundled in this repository, used at the recorded commit under their upstream Apache License 2.0; no affiliation or endorsement is implied.
