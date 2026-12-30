# LATTICE Data and Interfaces (Agent Reference)

Full details: `docs/DATA_MODEL.md` and `docs/PROTOCOL.md`.

## Storage

Rattle-native `lattice.storage.v4` (`format: rattle-native-json-files`), default root `$LATTICE_DATA_DIR/store` → `$XDG_DATA_HOME/lattice/store` → `~/.local/share/lattice/store` (or `storage_root` setting). Layout:

```text
<store>/meta.json                        schema lattice.storage.v4, sqlite_used=false, python_runtime_used=false
<store>/records/<collection>/<id>.json   immutable lattice.stored_record.v4 wrappers (explicit audited rewrites for session seal/research status)
<store>/audit/head.json                  latest sequence + hash
<store>/audit/entries/<seq>.json         SHA-256 hash-chained lattice.audit_entry.v4 entries
<store>/records.lock                     advisory lock file for insert/rewrite writers
<store>/audit.lock                       advisory lock file for audit append writers
<store>/workloads/scratch/               temporary storage-workload files (removed after run)
```

Collections: `hosts`, `sessions`, `snapshots`, `workloads`, `experiments`, `models`, `simulations`, `comparisons`, `faults`, `causal`, `research`, `reports`, `artifacts`, `events`. Inserts refuse existing IDs; audit chain genesis hash is SHA-256 of `LATTICE-AUDIT-GENESIS-V1`; `verify_audit` checks every link, filename/sequence consistency and head validity (rejecting missing/corrupt/stale/mismatched heads and checking empty stores against genesis); a failed head save removes the appended entry. Cooperating writers use advisory `records.lock`/`audit.lock` (not multi-user security); JSON writes use a unique sibling temp path `{path}.tmp.{pid}.{monotonic_ns}`, `sync_all()` and atomic rename with cleanup on failure. No SQLite, Python, DB server, transactions, encryption, signatures or retention.

## Configuration

`lattice.config.v1` at `LATTICE_CONFIG_FILE` → `$XDG_CONFIG_HOME/lattice/config.json` → `~/.config/lattice/config.json`. Keys: `language` (`en`), `tolerance_ppm`, `calibration_iterations`, `target_iterations`, `sample_gap_ms`, `telemetry_interval_ms`, `telemetry_samples`, `default_workload`, `default_workload_units`, `fault_magnitude_milli`, `fault_scenario`, `simulated_only_faults` (always true), `max_jobs`, `storage_root`, `theme` (`terminal|monochrome|compact`), `auto_seal_sessions`, `note`. Invalid values rejected on `set`; lenient load ignores unknown legacy keys with warnings. No secrets.

## Interfaces (no network protocol)

- **Unified launcher `bin/lattice`**: `lattice`/`dev` (interactive under session wrapper), `stop`, `status [--json]`, `demo`, `test [--full] [--fresh] [--no-scope]`, `doctor [--json]`, `install`, `-h`/`--help`/`help` (current built binary help or launcher usage fallback without building/toolchain), `--version`; delegates application subcommands to `bazel-bin/app/lattice_rattle`.
- **Rattle binary CLI**: global `help`, `version`, `tui|ui|interactive [--dev]`, `dev`, `doctor`, `demo`, `workloads [list|run]`; subsystems `overview`/`dashboard`, `hardware`/`observe`/`observer`, `telemetry`/`live`, `twin [status|calibrate|simulate|validate|what-if]`, `experiments`/`experiment`/`lab [list|run|show|compare]`, `faults`/`fault`/`fault-injection [list|simulate]`, `formal`/`verification [inventory|verify|certificate|core]`, `security`/`integrity [overview|audit|storage|verify|seal|proof|certificate]`, `causal`/`causality [analyze|correlate|compare|hypothesis|timeline|help]`, `research [list|add|status]`, `reports`/`report [list|verify|session|show]`, `sessions`/`session [list|show|create|seal]`, `settings`/`config [show|path|keys|set|reset]`.
- **Exit codes**: 0 success/verification passed; 1 runtime/verification failure; 2 usage error.
- **JSON output**: `--json` emits compact canonical JSON; top-level `schema_version`, UTC timestamps `YYYY-MM-DDTHH:MM:SS.mmmZ`; missing values `null` or explicit `unavailable` with reason.
- **Session runtime files**: `$LATTICE_RUNTIME_DIR` → `$XDG_RUNTIME_DIR/lattice` → `${TMPDIR:-/tmp}/lattice-runtime-<uid>`; session record has PID, random token, wrapper PID, binary, project root, log path. Logs under `$LATTICE_LOG_DIR` → `$XDG_STATE_HOME/lattice/logs`.

## Document families

Observation `lattice.observer.capture.v2` (redacted hostname, machine-id only contributes to SHA-256 `system_id`, read-only provenance fields); counter snapshot `lattice.counter_snapshot.v2`; workload `lattice.workload_result.v2`; Twin model/simulation/validation `lattice.twin_model.v2` / `lattice.twin_simulation.v2` / `lattice.twin_validation.v2`; experiment `lattice.experiment.run.v2`, comparison `lattice.experiment.comparison.v2`; faults `lattice.fault_simulation.v1`; causal `lattice.causal_analysis.v1`/`causal_timeline.v1`/`causal_hypothesis.v1`; formal inventory `lattice.formal_inventory.v1`; certificate `lattice.verification_certificate.v1` (verification reports canonical-document SHA-256 and raw-file SHA-256 separately; neither is a signature); manifest `lattice.integrity_manifest.v1`; demo result `lattice.demo_result.v2`. Legacy schemas under `schemas/` document older generations; runtime Rattle validators are authoritative. No schema proves authenticity, physical truth or causality.
