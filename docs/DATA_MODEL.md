# LATTICE Data Model and Epistemic Provenance

This document describes data produced and stored by LATTICE 0.3.0. Format descriptions in `schemas/` are readable contracts; the responsible Rattle module validates inputs at runtime. A valid format never proves physical truth or authenticity.

## 1. Epistemic labels

| Label | Meaning | Examples |
|---|---|---|
| `OBSERVED` | Read from an identified source or measured by a bounded execution. Not necessarily physically authentic. | `/proc/meminfo`, `/proc/stat`, `/sys` readings; `CLOCK_PROCESS_CPUTIME_ID` timing |
| `DERIVED` | Computed from observations with traceable arithmetic. | memory used, host busy ppm, calibration cost, relative error, tolerance decision |
| `SIMULATED` | Produced by a model or simulated fault. | Twin CPU prediction, fault projection |
| `ASSUMED` | Declared model/environment assumption, not measured. | constant LCG cost per iteration; kernel `/proc` truthfulness |
| `UNAVAILABLE` | Source absent, unreadable or outside Rattle capabilities. | missing thermal zone, GPU telemetry/execution |
| `PROVED` | Covered by an enumerated Rattle/AnTT core contract check and consistent certificate. | only the 12 core contract functions |
| `TESTED` | Covered by executed tests; not a formal proof. | Rattle application modules |
| `UNVERIFIED` | Not established. | physical authenticity, general Twin accuracy, causality, whole-program proof |
| `FAILED` | Attempted check did not pass. | certificate/audit/bundle verification failure |

Correlation never becomes causation; a test never becomes proof; a simulation never becomes an observation; an unavailable value is never zero.

## 2. Observation document

`observer::capture` emits `lattice.observer.capture.v2` with:

- `schema_version`, `captured_at_utc`, `session_id`, `system_id` (32-hex SHA-256 prefix of hostname+machine-id; machine-id is never emitted in clear text and contributes only to this pseudonym), `hostname: "redacted (privacy policy)"`;
- `system`: OS pretty name, kernel, architecture, hostname policy, `system_id`;
- `inventory`: CPU model/counts/frequency/cache, memory totals/swap, thermal maximum and zone count, block storage capacity/root filesystem, network interface count/names, DRM GPU discovery, power/battery availability, process count, privileges (euid/is_root), relationship checks;
- `observations`: 11 typed metrics with `metric`, `kind_code`, `unit_code`, `value` (or `null`), `unit`, `availability`, `quality`, `epistemic`, `validation_bound`, `validation_status`, `note`;
- optional `/proc/stat` CPU counter snapshot;
- `adapter` (`name`, `version`, `language`, `mode: read_only`), `epistemic_class: OBSERVED`, `sources` (`read_only: true` plus read-only paths), `privacy` note under inventory/network (explicitly "hostname redacted", "MAC addresses not collected") and source diagnostics/notes.

Metric kinds validated by the verified core: CPU logical/online count, current/max frequency kHz, thermal milli-°C, memory total/available/used KiB, CPU busy ppm, load1 milli, uptime seconds. Reading failures remain `null`/`unavailable`; MAC addresses, serial numbers and clear-text hardware UUIDs are not collected, and network interface entries carry `mac_address: not_collected`.

Raw `/proc` values are untrusted input. Fixed-frequency conversion, parsing and core validation catch malformed/out-of-range values; kernel/firmware/sensor truthfulness remains assumed/unverified.

## 3. Workload, Twin, experiment and fault documents

- **Workload result** (`lattice.workload_result.v2`): `workload` kind (`cpu_integer_lcg`, `memory_touch`, `storage_temp_file`, `network_loopback_udp`, `concurrent_cpu_lcg`, `gpu_unavailable`), `units`, optional `unit_name`, `seed`, `checksum`, `cpu_time_ns`, `wall_time_ns`, `availability`, `epistemic`, `host_effects`, `safety`, and explicit `reason` when unavailable.
- **Twin model** (`lattice.twin_model.v2`, model id `lattice.twin.multidomain`, version `2.1.0-rattle`): `host_context`, `capture_hash`, and `domains` (`cpu` calibrated; `cache`, `memory`, `storage`, `network`, `gpu`, `power` observed or unavailable; `concurrency`, `contention`, `transfer`, `latency_throughput` unavailable). Each domain has `availability`, `epistemic_class`, `model`, `parameters`, `calibration`, `assumptions`, `limitations`, `reason`.
- **Twin simulation** (`lattice.twin_simulation.v2`): `target_work_units`, `cost_ps_per_unit`, `predicted_cpu_time_ns`, `formula`, `computed_by: lattice_core::predict_runtime_ns`, `model_hash_sha256`, `epistemic_class: SIMULATED`.
- **Twin validation** (`lattice.twin_validation.v2`): observed/predicted ns, signed and absolute error, `relative_error_ppm`, `tolerance_ppm`, `within_tolerance`, `status` (`WITHIN_TOLERANCE`/`OUT_OF_TOLERANCE`), epistemic `DERIVED`.
- **Experiment run** (`lattice.experiment.run.v2`): objective, kind, status, timestamps, duration, config/hash, workload result, pre/post counters, `counter_derivation` (host-busy ppm via verified core when available), limitations.
- **Experiment comparison** (`lattice.experiment.comparison.v2`): `COMPARED` only for same workload kind and units; otherwise `NOT_COMPARABLE` with reason. `causal_interpretation: none`.
- **Fault simulation** (`lattice.fault_simulation.v1`): scenario id/description, affected domain, parameters, baseline/projected values, `projected_status`, `projected_effect`, `simulated_only: true`, `host_effects: none`, `no_real_fault_injected: true`, `epistemic_class: SIMULATED`.

## 4. Storage v4 (`app/src/storage.rt`)

Default root: `$LATTICE_DATA_DIR/store` → `$XDG_DATA_HOME/lattice/store` → `~/.local/share/lattice/store`, or `storage_root` from settings when configured.

```text
<store>/
  meta.json                       lattice.storage.v4, format rattle-native-json-files
  records/<collection>/<id>.json  immutable stored_record.v4 wrappers (except explicit audited lifecycle rewrites)
  audit/head.json                 latest sequence and entry hash
  audit/entries/<00000001>.json   SHA-256 hash-chained audit entries
  records.lock                    advisory lock file for insert/rewrite writers
  audit.lock                      advisory lock file for audit append writers
  workloads/scratch/              temporary scratch directory for storage workload files
```

Collections: `hosts`, `sessions`, `snapshots`, `workloads`, `experiments`, `models`, `simulations`, `comparisons`, `faults`, `causal`, `research`, `reports`, `artifacts`, `events`.

- `meta.json` records `schema_version: lattice.storage.v4`, `format`, `created_at_utc`, `sqlite_used: false`, `python_runtime_used: false`.
- IDs are generated from UTC compact time, process id, monotonic samples and SHA-256; valid record/collection names are restricted to safe ASCII tokens.
- `insert_record` refuses to overwrite existing IDs and takes advisory lock `records.lock`; explicit lifecycle rewrites (`rewrite_record`, session seal/research status) take the same lock. `record_artifact` writes a `lattice.stored_record.v4` wrapper containing `record_id`, `collection`, `session_id`, `title`, `recorded_at_utc` and `document`, then appends an audit entry.
- Audit entry schema `lattice.audit_entry.v4`; genesis hash is SHA-256 of `LATTICE-AUDIT-GENESIS-V1`. `append_audit` takes advisory lock `audit.lock`, reads and validates the head, writes the entry atomically, then updates `audit/head.json`; if head saving fails the appended entry is removed. Entries become visible before the head advances so that crash window is detected by `verify_audit`.
- `verify_audit` recalculates every entry hash/chain link, rejects missing/unreadable/malformed/stale/mismatched heads (checking an empty initialized store against the genesis head), validates filename/sequence consistency and rejects corrupt/unreadable entries. Tampering is detected relative to the chain, not signed.
- JSON writes use `json::save_atomic`: a unique sibling temporary path `{path}.tmp.{pid}.{monotonic_ns}`, `sync_all()` on the temporary file, atomic rename and temporary-file cleanup on write/sync/rename failure.
- Sessions have `active`/`sealed` states; sealing records timestamp and appends audit. Sealed sessions remain stored.
- Research entries (`kind`, `title`, `content`, `tags`, `status` among `open|supported|refuted|inconclusive|archived`) and status updates are audited.
- No SQLite database, external DB process, Python, transactions, encryption, signatures or retention/compaction exists. The store is single-host with advisory locks for cooperating writers only (not multi-user security); atomic synced file writes are used.

## 5. Configuration (`app/src/config.rt`)

- Schema `lattice.config.v1`; path `LATTICE_CONFIG_FILE` → `$XDG_CONFIG_HOME/lattice/config.json` → `~/.config/lattice/config.json`.
- Keys: `language` (default `en`), `tolerance_ppm` [0,1,000,000], `calibration_iterations` [1,10,000,000], `target_iterations` [1,50,000,000], `sample_gap_ms` [0,10,000], `telemetry_interval_ms` [100,60,000], `telemetry_samples` [1,1000], `default_workload` (`cpu|memory|storage|network|concurrent|gpu`), `default_workload_units` [1,50,000,000], `fault_magnitude_milli` [0,100,000], `fault_scenario` (one of the 8 scenarios), `simulated_only_faults` (always true), `max_jobs` [1,64], `storage_root` (absolute, no `..`), `theme` (`terminal|monochrome|compact`), `auto_seal_sessions` (bool), `note`.
- Default path values are resolved at read time so environment overrides work. `load_lenient` overlays valid stored keys on defaults and returns warnings for unknown keys/invalid values rather than failing diagnostics.
- Settings contain no credentials or secrets. The installer migrates legacy config after backing it up with mode 0600.

## 6. Hashing, canonicalization and bundles

- `sha256.rt` implements FIPS 180-4 SHA-256 and Merkle helpers in Rattle.
- Canonical JSON (`lattice.canonical_json.v1`): UTF-8, object keys sorted (`BTreeMap`), no whitespace, no NaN/Infinity.
- Domain-separated hashes: document `LATTICE-DOCUMENT-CANONICAL-JSON-V1\0`, leaf `LATTICE-MERKLE-LEAF-V1\0`, node `LATTICE-MERKLE-NODE-V1\0`, empty leaf/tree domains.
- Algorithm string: `sha256-binary-padded-empty-leaf-v1`; manifest schema `lattice.integrity_manifest.v1`; filename `integrity_manifest.v1.json`; Merkle proof schema `lattice.merkle_proof.v1`.
- Verification checks containment/safe relative paths, rejects symlinks/missing/duplicate entries, validates byte counts/SHA-256, recomputes root, and detects modified/added/removed artifacts.
- Manifests detect change relative to stored hashes; they are not signatures and do not establish authenticity without an external trusted root.

## 7. Reports, certificates and sealed bundles

- **Demo bundle files** (fresh): `capture_initial.json`, `core_validation_initial.v1.json`, `workload_calibration.v1.json`, `twin_model.v2.json`, `twin_simulation.v2.json`, `counter_snapshot_pre.v1.json`, `counter_snapshot_post.v1.json`, `experiment_counters.v1.json`, `experiment.v1.json`, `twin_validation.v2.json`, `verification_certificate.v1.json` (copy when present), `certificate_status.v1.json`, `report.md`, `integrity_manifest.v1.json`. Exact current document schema versions are defined by `demo.rt`; legacy filenames such as `workload_calibration.v1.json` are preserved for bundle compatibility while their contents are Rattle-native `lattice.workload_result.v2`.
- **Verification certificate** at `docs/verification/verification_certificate.v1.json`: schema, generated time, project/scope, sanitized environment, `components`, `excluded_scope`, `core_contract_function_count`, `core_ensures_clause_count`, `core_requires_clause_count`, `core_build_exit_code`, `evidence_files` and `source_files` entries with relative path/bytes/SHA-256, and notes. Verification output reports `certificate_hash_kind: canonical-document-sha256` with `certificate_hash_sha256` (canonical JSON document hash) separately from `certificate_file_sha256` (raw certificate file bytes); neither is a signature and verification does not re-run the proof checker. See `schemas/lattice.verification_certificate.v1.schema.json`.
- **Historical sealed bundles** under root `reports/` (including `reports/demo_manual_20261226T111136Z`) are local-only, read-only, byte-for-byte preserved, excluded from publication by the root-anchored `/reports/` rule, and never tracked or published; they may contain original historical Italian reports and older schema generations. New reports/evidence are English.
- No schema validation proves authenticity, physical truth or the correctness of conclusions.
