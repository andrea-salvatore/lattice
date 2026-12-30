# LATTICE Terminal Workbench

The LATTICE Workbench in 0.3.0 is a **terminal application** implemented entirely in Rattle (`app/src/cli*.rt`, `tui.rt`, `main.rt`). There is no HTTP server, browser UI, GUI toolkit or second GUI language in this release. The interactive Terminal UI covers all 12 Workbench areas and delegates every action to the same real services used by the non-interactive CLI.

## 1. Launching

```bash
lattice                 # interactive TUI through the unified launcher
lattice dev             # interactive TUI with development banner and paths
lattice --help          # current binary command index, or launcher usage fallback (no build/toolchain)
lattice <subsystem> ... # non-interactive subcommands
./bin/lattice           # from the project directory
```

The launcher builds the Rattle binary when missing/stale, validates Bazel/Rattle, records a PID/token-verified session under the XDG runtime directory and prevents duplicate sessions. `-h`/`--help`/`help` uses an already-built current binary if present, otherwise prints launcher usage without building or requiring Bazel/Rattle. `lattice stop` stops only that verified session; `lattice status [--json]` reports it.

## 2. Interactive areas (12)

| # | Area | What it displays / does | Underlying implementation |
|---:|---|---|---|
| 1 | **Overview** | Live observer summary, storage/audit status, certificate status, quick actions | `observer.rt`, `storage.rt`, `formal.rt` |
| 2 | **Hardware Explorer** | Read-only system/inventory/observations table with availability, quality, epistemic label, bounds; JSON capture option | `observer.rt`, `cli_observe.rt` |
| 3 | **Live Telemetry** | Real textual telemetry samples read from `/proc` and `/sys` at chosen interval/samples | `observer.rt`, `cli_observe.rt` |
| 4 | **Digital Twin** | Calibrate CPU from measured workload, simulate target, validate against observed run or supplied ns, what-if targets, multi-domain status | `twin.rt`, `workloads.rt` |
| 5 | **Experiment Laboratory** | Run bounded workload experiments with pre/post `/proc/stat` snapshots, list/show records, compare two experiments (or report `NOT_COMPARABLE`) | `experiments.rt` |
| 6 | **Fault Injection Laboratory** | List 8 simulated scenarios, project effect on abstract Twin values (always `simulated_only: true`, `host_effects: none`) | `faults.rt` |
| 7 | **Formal Verification** | Property registry with status counts, core contract inventory from `core/src/lib.rt`, certificate verification | `formal.rt` |
| 8 | **Security & Integrity** | Security overview, audit-chain verification, storage report, verify/seal bundle, Merkle proof, certificate verification | `security.rt`, `integrity.rt`, `storage.rt` |
| 9 | **Causal Analysis** | Descriptive statistics, exact-timestamp correlation, median/MAD anomalies, baseline comparison, timeline, speculative hypotheses (never causal claims) | `causal.rt` |
| 10 | **Research Workbench** | Local research entry list/add/status (`open`, `supported`, `refuted`, `inconclusive`, `archived`) stored and audited | `storage.rt` |
| 11 | **Reports & Sessions** | Session list/show/create/seal; English Markdown report listing/rendering; sealed bundle index and verification | `storage.rt`, `report.rt`, `integrity.rt` |
| 12 | **Settings** | Show/path/keys/set/reset `lattice.config.v1` settings with strict validation | `config.rt` |

All statuses are displayed explicitly: `available`, `unavailable`, `calibrated`, `observed`, `assumed`, `simulated`, `derived`, `PROVED`, `TESTED`, `ASSUMED`, `UNVERIFIED`, `FAILED`. Missing data is never plotted or printed as zero; GPU execution and unsupported sensors appear as `unavailable` with a reason.

## 3. Non-interactive commands

The same services are available as subcommands (`lattice <command> --help` for details):

- `overview`/`dashboard`; `hardware`/`observe`/`observer`; `telemetry`/`live`
- `twin [status|calibrate|simulate|validate|what-if]`
- `experiments [list|run|show|compare]`
- `faults [list|simulate]`
- `formal [inventory|verify|certificate|core]`
- `security [overview|audit|storage|verify|seal|proof|certificate]`
- `causal [analyze|correlate|compare|hypothesis|timeline|help]`
- `research [list|add|status]`
- `reports [list|verify|session|show]`
- `sessions [list|show|create|seal]`
- `settings [show|path|keys|set|reset]`
- `workloads [list|run]`
- `doctor [--json]`; `demo [options]`; `tui|ui|interactive [--dev]`; `version`, `help`

Most commands support `--json`; exit codes are `0` success, `1` runtime/verification failure and `2` usage error. See [`PROTOCOL.md`](PROTOCOL.md) for the complete interface reference.

## 4. Data and session model

The store is Rattle-native `lattice.storage.v4` under `$LATTICE_DATA_DIR/store`, `$XDG_DATA_HOME/lattice/store` or `~/.local/share/lattice/store`. It holds immutable JSON records in collections (`hosts`, `sessions`, `snapshots`, `workloads`, `experiments`, `models`, `simulations`, `comparisons`, `faults`, `causal`, `research`, `reports`, `artifacts`, `events`) and a SHA-256 hash-chained audit log (`audit/head.json`, `audit/entries/<seq>.json`). Cooperating writers use advisory locks (`records.lock`, `audit.lock`); JSON files are written atomically via a unique sibling temporary path plus `sync_all()` and rename; audit verification rejects missing/corrupt/stale/inconsistent heads and corrupt entries. Sessions can be active or sealed; sealing is audited. No SQLite, external database, Python runtime or network listener is involved.

Configuration is `lattice.config.v1` at `$LATTICE_CONFIG_FILE`, `$XDG_CONFIG_HOME/lattice/config.json` or `~/.config/lattice/config.json`. Invalid values are rejected; unknown legacy keys are ignored with warnings during lenient load.

## 5. Known limitations

- No GUI, browser interface, PDF export, graphical plots, HTTP API or multi-user authentication exists in this release.
- Live telemetry is sampled on demand; there is no persistent telemetry daemon.
- Thermal/power/NUMA domains are not modeled; uncalibrated Twin domains stay `unavailable`; physical validity is `UNVERIFIED`.
- GPU telemetry/execution is unavailable; the app does not spawn external driver tools.
- Fault injection is simulated only; real faults are not implemented by design.
- Causal analysis is descriptive and never establishes causation.
- The store is single-host, unsigned and tamper-evident relative to its audit chain; advisory locks coordinate cooperating writers only, with no transactions, encryption, signatures, retention policy or multi-user security.
