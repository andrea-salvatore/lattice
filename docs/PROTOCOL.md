# LATTICE Interfaces and Protocol

LATTICE has no network protocol (no HTTP server, WebSocket, browser UI or GUI IPC). Its interfaces are the unified POSIX shell launcher, the compiled Rattle terminal binary/CLI, the Rattle-native file store and sealed JSON/Markdown bundles.

## 1. Unified launcher (`bin/lattice`)

| Command | Behavior |
|---|---|
| `lattice` | Launch interactive 12-area Rattle terminal workbench in foreground under session wrapper |
| `lattice dev` | Launch interactive TUI in development mode with diagnostics banner and runtime/config/storage paths |
| `lattice stop` | Verify and stop only this project's active session (TERM, then re-verified KILL) |
| `lattice status [--json]` | Show session status; JSON schema `lattice.launcher_status.v1` |
| `lattice test [--full] [--fresh] [--no-scope]` | Delegate to `scripts/lattice_test_completo.sh` |
| `lattice doctor [--json]` | Delegate to Rattle binary diagnostics |
| `lattice demo [options]` | Delegate to Rattle binary fresh demo |
| `lattice install` | Delegate to `scripts/install_launcher.sh` (per-user, no sudo) |
| `lattice --help`, `-h` | Use current already-built Rattle binary help if present, otherwise print launcher usage without building or requiring Bazel/Rattle |
| `lattice --version` | Delegate to Rattle binary (ensures build) |
| `lattice <subsystem> ...` | Delegate to compiled Rattle binary |
| `help` | Launcher usage text |

Launcher owns only OS lifecycle/bootstrap. Application commands are `exec`ed to `bazel-bin/app/lattice_rattle`; no second application implementation exists in shell.

### Session safety

- Runtime dir: `$LATTICE_RUNTIME_DIR` → `$XDG_RUNTIME_DIR/lattice` → `${TMPDIR:-/tmp}/lattice-runtime-<uid>`.
- Session file records PID, random token, project root, binary, command, start time, wrapper PID and log file. A lock directory prevents concurrent starts.
- `status` and `stop` verify `/proc/<pid>/environ` contains `LATTICE_SESSION_TOKEN=<token>` and `/proc/<pid>/cmdline` matches the project binary/`lattice_rattle`; `stop` also checks the recorded project root. Mismatched/stale records are cleaned without signalling the unrelated process.
- Stop sends SIGTERM, waits up to ~5 s, and escalates to SIGKILL only after re-verifying PID/token/binary. Wrapper traps INT/TERM/HUP/EXIT to clean its child and session file. No `pkill`, no sudo.
- Logs: `$LATTICE_LOG_DIR` → `$XDG_STATE_HOME/lattice/logs` (default `~/.local/state/lattice/logs`) with `launcher.log`, `build.log`, session log.

### Launcher environment

`LATTICE_RATTLE_MODULE`/`RATTLE_MODULE`/`RATTLE_DIR`, `LATTICE_BAZEL`, `LATTICE_REBUILD=1`, `LATTICE_ROOT`, `LATTICE_BINARY`, `LATTICE_DATA_DIR`, `LATTICE_CONFIG_FILE`, `LATTICE_RUNTIME_DIR`, `LATTICE_LOG_DIR`, XDG variables. `.env.example` documents safe placeholders; `.env` files are never auto-loaded.

## 2. Rattle binary CLI

Binary: `bazel-bin/app/lattice_rattle`. Application version `0.3.0-rattle`; core version `lattice_core/1.0.0`.

Global commands: `help|--help|-h`, `version|--version|-V`, `tui|ui|interactive [--dev]`, `dev|--dev`, `doctor [--json]`, `demo [options]`, `workloads [list|run]`, plus subsystem dispatch (aliases shown in parentheses):

| Subsystem | Subcommands (default first where noted) |
|---|---|
| `overview` (`dashboard`) | live overview text or `--json` (`lattice.overview.v1`) |
| `hardware` (`observe`, `observer`) | read-only capture table or `--json`; `--out FILE` saves capture |
| `telemetry` (`live`) | `--samples N` [1,1000], `--interval-ms N` [100,60000], `--json` |
| `twin` | `status` (default), `calibrate [--iterations N] [--seed N]`, `simulate [--model ID|PATH] [--target N]`, `validate (--run | --observed-ns N) [--simulation ID|PATH] [--iterations N] [--tolerance-ppm N]`, `what-if --targets N,N,... | --target N` |
| `experiments` (`experiment`, `lab`) | `list` (default), `run [--objective TEXT] [--kind K] [--units N] [--seed N] [--tolerance-ppm N] [--intensive]`, `show <record_id>`, `compare <baseline_id> <candidate_id>` |
| `faults` (`fault`, `fault-injection`) | `list` (default), `simulate [--scenario ID] [--simulation ID|PATH | --predicted-ns N] [--magnitude-milli N] [--seed N]` |
| `formal` (`verification`) | `inventory` (default), `verify`, `certificate`, `core` |
| `security` (`integrity`) | `overview` (default), `audit`, `storage`, `verify <bundle_dir>`, `seal <bundle_dir> [--title TEXT] [--overwrite]`, `proof <bundle_dir> <relative_artifact>`, `certificate` |
| `causal` (`causality`) | `analyze (--experiments | --series FILE) [--metric NAME]`, `correlate --series-a FILE --series-b FILE`, `compare --baseline FILE --candidate FILE`, `hypothesis --observation TEXT --cause TEXT [--evidence FILE]`, `timeline (--events FILE and/or --series FILE)`, `help` (default) |
| `research` | `list` (default), `add --title TEXT [--kind K] [--content TEXT] [--tags a,b] [--status S]`, `status <entry_id> <open|supported|refuted|inconclusive|archived>` |
| `reports` (`report`) | `list` (default), `verify <bundle_dir>`, `session --session ID [--out FILE]`, `show <report_record_id>` |
| `sessions` (`session`) | `list` (default), `show <session_id>`, `create --label TEXT`, `seal <session_id>` |
| `settings` (`config`) | `show` (default), `path`, `keys`, `set <key> <value>`, `reset` |
| `workloads` (`workload`) | `list` (default), `run [--kind K] [--units N] [--seed N] [--intensive]` |

Common options where supported: `--json`, `--session ID`. JSON errors are emitted to stdout with a clear error message; runtime/usage details go to stderr where appropriate.

### Exit codes

| Code | Meaning |
|---:|---|
| `0` | Success; verification passed (`formal verify`, `doctor` without failures, `security verify`/`audit`/`proof`, `reports verify`) |
| `1` | Runtime error, invalid stored data, failed verification or doctor failures |
| `2` | Usage error: unknown command/subcommand/option, missing required argument, invalid bounded value |

### JSON document conventions

- Top-level documents include `schema_version` and UTC timestamps formatted `YYYY-MM-DDTHH:MM:SS.mmmZ`.
- Object keys are sorted deterministically (`BTreeMap`) matching canonical JSON for hashing.
- Missing values are `null` or explicit `"unavailable"` plus a reason, never invented zeros.
- `--json` outputs compact canonical JSON on one line.

## 3. Internal interfaces

- **Verified-core calls:** `app/src/*.rt` calls `lattice_core::{MetricKind, Unit helpers, memory_used_kib, ratio_ppm, predict_runtime_ns, abs_diff_u64, relative_error_ppm, within_tolerance_ppm}` only after direct precondition guards at call sites (bounded values, non-zero observed/total, availability ≤ total, tolerance ≤ 1,000,000).
- **Storage API (`storage.rt`):** `init`, `insert_record`, `load_record`, `list_ids`, `list_records`, `append_audit`, `verify_audit`, `storage_report`, `create_session`, `get_session`, `seal_session`, `list_sessions`, `record_snapshot`, `record_artifact`, `record_research`, `update_research_status`. Cooperating writers are serialized by advisory `records.lock`/`audit.lock`; JSON writes in `json.rt` use unique sibling temporary names plus `sync_all()` and rename; `verify_audit` rejects missing/corrupt/stale/mismatched heads, validates filename/sequence consistency and checks empty stores against the genesis head.
- **Integrity API (`integrity.rt`/`security.rt`):** canonical JSON hashing, SHA-256 bytes/hex, manifest write/verify, bundle seal/verify, Merkle inclusion proof, audit/overview.
- **Formal verification output (`formal.rt`/`cli_assurance.rt`):** `formal verify` checks certificate schema, core counts, `core_build_exit_code: 0` and listed file hashes, and reports `certificate_hash_kind: canonical-document-sha256`, `certificate_hash_sha256` (canonical JSON document) and `certificate_file_sha256` (raw file bytes) separately; it does not re-run the proof checker and neither hash is a signature.
- **Config API (`config.rt`):** `defaults`, `validate_value`, `load_lenient`, `load`, `save`, `set`, `reset`, `config_path`, `effective_storage_root`, `known_keys`.

## 4. Testing and demo interfaces

- `lattice test [--full] [--fresh] [--no-scope]` delegates to script flags.
- `scripts/lattice_test_completo.sh` options/env: `--full`, `--lattice-only`/`--solo`, `--fresh`, `--no-scope`, `SOLO_LATTICE=1|0`, `JOBS=N`, `FRESH=1`, `NO_SCOPE=1`, `LATTICE_ROOT`, `LATTICE_BAZEL`, `LATTICE_RATTLE_MODULE`/`RATTLE_MODULE`/`RATTLE_DIR`, and engine-specific `LATTICE_TEST_ROOT`, `LATTICE_TEST_BAZEL`, `LATTICE_TEST_RATTLE`. Statuses in report: `PASSED`, `FAILED`, `BLOCKED`, `SKIPPED`, `NOT EXECUTED`; any `NOT EXECUTED` prerequisite yields overall `BLOCKED` (exit 1). Sanitization helpers tolerate an unresolved project root.
- `lattice demo` options: `--out-dir`/`--out`, `--calibration-iterations`, `--target-iterations`, `--tolerance-ppm`, `--sample-gap-ms`, `--json`, `--include-gpu-telemetry` (prints unavailable note).
- Sealed bundle verification: `lattice security verify <dir>` / `lattice reports verify <dir>`; Merkle proof: `lattice security proof <dir> <relative-path>`.
