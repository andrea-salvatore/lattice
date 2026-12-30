# LATTICE JSON Schemas

This directory contains versioned JSON Schema Draft 2020-12 format contracts for LATTICE documents. Schemas describe **document shape**; they do not prove that an observed value is physically true or authentic. Runtime validation in the Rattle application is the authoritative defense against malformed input.

The repository is a Rattle-only v0.3.0 release. Some schemas below describe legacy v1/v2 document generations retained for historical compatibility (including documents in the sealed historical `reports/` bundles, which are local-only, preserved byte-for-byte and excluded from publication by the root-anchored `/reports/` rule in `.gitignore`). Those legacy schema files no longer contain Python runtime fields. Current Rattle code emits Rattle-native documents whose `schema_version` and required fields are listed in the source modules under `app/src/` and documented in [`docs/DATA_MODEL.md`](../docs/DATA_MODEL.md).

## Format contracts

| Schema | Document family | Status / notes |
|---|---|---|
| `lattice.observer.capture.v1.schema.json` | `lattice.observer.capture.v1` | Legacy capture contract from the earlier observer generation. Current Rattle observer emits `lattice.observer.capture.v2` including `inventory`, `observations`, `privacy` and optional counter snapshot. |
| `lattice.observer.counter_snapshot.v1.schema.json` | `lattice.observer.counter_snapshot.v1` | Legacy `/proc/stat` snapshot contract. Current Rattle code emits `lattice.counter_snapshot.v2`. |
| `lattice.experiment_counters.v1.schema.json` | `lattice.experiment_counters.v1` | Pre/post counter bundle; still emitted by the Rattle demo with embedded snapshot objects. |
| `lattice.workload_result.v1.schema.json` | `lattice.workload_result.v1` | Legacy deterministic `integer_lcg` result format, kept for compatibility; current Rattle workloads emit `lattice.workload_result.v2`. |
| `lattice.twin_model.v1.schema.json` | `lattice.twin_model.v1` | Legacy linear workload model format. Current Rattle Twin emits `lattice.twin_model.v2` and `lattice.twin_simulation.v2`. |
| `lattice.experiment.v1.schema.json` | `lattice.experiment.v1` | Legacy single-experiment demo metadata format. Current Experiment Laboratory emits `lattice.experiment.run.v2`. |
| `lattice.comparison.v1.schema.json` | `lattice.comparison.v1` | Legacy demo comparison format. Current Twin/experiment comparisons use the Rattle v2 documents. |
| `lattice.assurance.v1.schema.json` | `lattice.assurance.v1` | Legacy assurance summary format. Current security overview emits `lattice.security_report.v1`. |
| `lattice.integrity_manifest.v1.schema.json` | `lattice.integrity_manifest.v1` | Active SHA-256/Merkle bundle manifest contract used by `integrity.rt` and sealed bundles. |
| `lattice.verification_certificate.v1.schema.json` | `lattice.verification_certificate.v1` | Active verification certificate contract: component statuses, sanitized environment, core contract counts, core proof-build exit code and hashed evidence/source inventories. |
| `lattice.workload_result.v2.schema.json` | `lattice.workload_result.v2` | Extended multi-kind workload result format; the current Rattle `workloads.rt` emits a compatible subset (`workload`, `units`, `availability`, timings, `epistemic`). |
| `lattice.experiment_engine.v2.schema.json` | `lattice.experiment.*.v2` | Extended controlled-experiment format; current Rattle experiments emit `lattice.experiment.run.v2` and `lattice.experiment.comparison.v2`. |
| `lattice.twin_model.v2.schema.json` | `lattice.twin_model.v2` | Multi-domain Twin model/simulation format; current Rattle Twin model contains calibrated/observed/unavailable domains and uses verified core arithmetic. |
| `lattice.fault_simulation.v1.schema.json` | `lattice.fault_simulation.v1` | Active simulated-only fault scenario contract (`simulated_only: true`, `host_effects: none`). |
| `lattice.causal_analysis.v1.schema.json` | `lattice.causal_analysis.v1` | Descriptive causal-analysis contract; current output always carries `causal_claim: not_established` or `causal_interpretation: none`. |
| `lattice.formal_inventory.v1.schema.json` | `lattice.formal_inventory.v1` | Formal property registry format; `PROVED` is limited to enumerated core contracts. |
| `lattice.artifact_log.v1.schema.json` | `lattice.artifact_log.v1` | Legacy JSON artifact-log format; current evidence generation writes sha256sum-compatible text inventories instead. |

## Compatibility and limitations

- Current Rattle storage emits `lattice.storage.v4` immutable record wrappers (`lattice.stored_record.v4`) and `lattice.audit_entry.v4` audit entries. Those storage-internal schemas are documented in [`docs/DATA_MODEL.md`](../docs/DATA_MODEL.md) and tested in `app/src/storage.rt`; there is no dedicated file for them here. Cooperating store writers use advisory locks (`records.lock`, `audit.lock`), JSON files are written atomically with a unique temporary path and sync, and audit verification checks head presence, validity and consistency.
- `schema_version` is bound to the exact document generation. Unknown or mismatched versions are rejected by the responsible Rattle service.
- The certificate schema permits additional explanatory fields. `lattice formal verify` checks the certificate schema, core contract counts against `core/src/lib.rt`, `core_build_exit_code: 0`, and the bytes/SHA-256 of every entry in `evidence_files` and `source_files`. Its output reports two different hashes: `certificate_hash_sha256` is the canonical JSON document SHA-256 (`certificate_hash_kind: canonical-document-sha256`), while `certificate_file_sha256` hashes the raw certificate file bytes. Neither hash is a signature, and verification does not re-run the proof checker.
- Schema validation does not prove authenticity, physical truth or correctness of conclusions. See [`docs/DATA_MODEL.md`](../docs/DATA_MODEL.md) and [`docs/VERIFICATION.md`](../docs/VERIFICATION.md).
