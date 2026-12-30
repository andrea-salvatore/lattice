# LATTICE Demo — Hardware Reality vs Digital Twin

`lattice demo` is a fresh, separate, single-host demonstration implemented entirely in the Rattle terminal application (`app/src/demo.rt`, `cli_assurance.rt`, `observer.rt`, `workloads.rt`, `twin.rt`, `report.rt`, `integrity.rt`, `formal.rt`). It compares a Digital Twin prediction with a measured execution of a deterministic bounded CPU workload. It is not a general Digital Twin accuracy claim, not a benchmark of all applications and not a whole-program proof.

## 1. What the demo does

1. **Validates output path:** creates a new or empty directory only; refuses a file, non-empty directory or empty path. Default directory: `$LATTICE_DATA_DIR/demos/` (or `$XDG_DATA_HOME/lattice/demos/` or `~/.local/share/lattice/demos/`) named `demo_<UTC>_<pid>`. It never writes into `reports/`.
2. **Observes real host state:** read-only `observer::capture` and core validation; saves `capture_initial.json` and `core_validation_initial.v1.json`. Aborts if hardware validation fails.
3. **Calibrates:** runs a real bounded in-process Rattle integer LCG CPU workload (default 500,000 iterations, seed 20261228), saves `workload_calibration.v1.json`, fits one measured point through the origin with exact integer arithmetic, builds the multi-domain Twin model, saves `twin_model.v2.json`.
4. **Simulates:** predicts target workload CPU time through the verified core primitive `predict_runtime_ns` (default 2,000,000 iterations), saves `twin_simulation.v2.json`.
5. **Runs controlled target experiment:** optional `sample_gap_ms` (default 200 ms), pre `/proc/stat` snapshot, real target LCG run, post snapshot; saves `counter_snapshot_pre.v1.json`, `counter_snapshot_post.v1.json`, `experiment_counters.v1.json`, `experiment.v1.json` (Rattle-native `lattice.experiment.v1` document with Rattle workload/timings, safety and epistemic labels).
6. **Compares:** validates simulation vs observed CPU time via verified `relative_error_ppm` and `within_tolerance_ppm` (default tolerance 200,000 ppm = 20%); saves `twin_validation.v2.json` with `WITHIN_TOLERANCE` or `OUT_OF_TOLERANCE`.
7. **Certificate:** copies `docs/verification/verification_certificate.v1.json` when present to `verification_certificate.v1.json`, verifies it against current core source and listed evidence/source hashes (reporting canonical-document SHA-256 and raw-file SHA-256 separately), saves `certificate_status.v1.json`.
8. **Report:** renders English Markdown `report.md` from executed JSON data only (no invented numbers or upgraded labels).
9. **Seal and verify:** writes and immediately verifies `integrity_manifest.v1.json` (SHA-256 + Merkle root) covering every file except the manifest. Fails if verification fails.
10. **Best-effort store record:** creates a Rattle-native storage session with snapshot, model, simulation, experiment and report reference. The bundle remains valid if the store is read-only/unavailable, with a store warning.

No Python process, SQLite database, HTTP service, GUI backend or external driver tool is invoked.

## 2. Usage

```bash
lattice demo
lattice demo --out-dir /tmp/lattice-demo-$(date +%s)
lattice demo --out-dir /tmp/lattice-demo-custom \
  --calibration-iterations 500000 --target-iterations 2000000 \
  --tolerance-ppm 200000 --sample-gap-ms 200 --json

# Direct binary (set LATTICE_ROOT or run from project)
bazel-bin/app/lattice_rattle demo --out-dir /tmp/lattice-demo-direct
```

Options:

| Option | Default | Meaning |
|---|---|---|
| `--out-dir DIR`, `--out DIR` | XDG data `demos/demo_<UTC>_<pid>` | New or empty output directory |
| `--calibration-iterations N` | settings `calibration_iterations` (500,000) | 1..10,000,000 |
| `--target-iterations N` | settings `target_iterations` (2,000,000) | 1..10,000,000 |
| `--tolerance-ppm N` | settings `tolerance_ppm` (200,000) | 0..1,000,000 |
| `--sample-gap-ms N` | settings `sample_gap_ms` (200) | 0..10,000 |
| `--json` | off | Machine-readable summary `lattice.demo_result.v2` |
| `--include-gpu-telemetry` | off | Prints a truthful note that external driver-tool GPU telemetry is unavailable; never invents data |

Output summary fields: `out_dir`, `session_id`, `store_session_id`, `store_error`, `calibration_iterations`, `target_iterations`, `predicted_cpu_time_ns`, `observed_cpu_time_ns`, `relative_error_ppm`, `tolerance_ppm`, `status`, `merkle_root_sha256`, `manifest_verified`, `certificate_copied`, `certificate_ok`, `report_path`, `elapsed_ms`, `note`.

Verify a bundle independently:

```bash
lattice security verify /tmp/lattice-demo-<timestamp>
lattice reports verify /tmp/lattice-demo-<timestamp>
lattice security proof /tmp/lattice-demo-<timestamp> report.md
```

`security verify` is read-only, validates manifest paths (no symlinks/escape), hashes all artifacts, recomputes the Merkle root and reports errors. Integrity detects change relative to the manifest; it is not a signature.

## 3. Epistemic interpretation

- Capture and workload timings are `OBSERVED`; kernel/firmware/sensor truthfulness is `ASSUMED`/`UNVERIFIED`.
- The calibration cost, memory used, host busy ratio, relative error and tolerance decision are `DERIVED` using verified core primitives.
- The Twin CPU prediction is `SIMULATED`; calibration uses one workload/host/session.
- `WITHIN_TOLERANCE` is a declared engineering criterion (default 20%), not a physical law or model-validity proof. A different run, load, frequency or thermal state can change the result.
- Only the 12 enumerated core contract functions are `PROVED`; the application and demo workflow are `TESTED`.

## 4. Historical sealed demo evidence

`reports/demo_manual_20261226T111136Z` and all older bundles under root `reports/` are local-only historical sealed evidence from the earlier v0.2.0 baseline, preserved byte-for-byte and excluded from publication by the root-anchored `/reports/` rule in `.gitignore` (never tracked, committed or published). Some historical reports remain in their original Italian language and must not be rewritten. Their recorded values are historical, not current Rattle demo output:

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

New `lattice demo` runs produce new English bundles outside `reports/` (the default output directory is under XDG data); they do not modify, re-seal, track or publish historical bundles.
