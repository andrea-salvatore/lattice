# LATTICE Research Note

This document collects research questions, method, observed results and limits of the experimental LATTICE platform. LATTICE establishes no causal conclusions and does not certify the physical truth of measurements: results describe what sensors and tests reported in a specific execution.

## 1. Research questions

1. **Controlled observability:** can inventory and telemetry be collected read-only and unprivileged from `/proc`, `/sys` and `/etc/os-release`, declaring every missing value `unavailable` instead of inventing it?
2. **Empirical Digital Twin:** can a linear model calibrated on a single real execution predict the CPU time of a deterministic workload on the same host? With what error and epistemic labels?
3. **Data-nature separation:** do observation (`OBSERVED`), derivation (`DERIVED`), simulation (`SIMULATED`), assumption (`ASSUMED`) and formal proof (`PROVED`) remain distinguishable in all artifacts and the terminal interface?
4. **Reproducible integrity:** can an artifact bundle with canonical hashing, manifest and Merkle root be verified independently and reproduced without overwriting previous evidence?
5. **Bounded formal verification:** which properties of the arithmetic kernel can be proved with Rattle/AnTT, and which necessarily remain tested or unverified?
6. **Responsible experimentation:** can workloads, comparisons, simulated fault injection and descriptive analysis be offered without destructive effects or unsupported causal claims?

## 2. Method

### 2.1 Demo pipeline (Hardware Reality vs Digital Twin)

Implemented in Rattle under `app/src/`:

1. Observe real host state read-only in-process (`observer::capture`), with structural and verified-core validation; missing values remain `null`/`unavailable`.
2. Validate metrics and relationships with the Rattle verified core; abort if hardware validation fails.
3. Run a deterministic bounded in-process CPU calibration workload (`integer_lcg`, single-thread loop, explicit limits) and measure process CPU and monotonic wall time.
4. Estimate the linear cost per iteration from the measured point and simulate the target workload through the verified primitive `predict_runtime_ns`.
5. Run the controlled target experiment with pre/post `/proc/stat` snapshots, optional sample gap, and real target CPU timing; save experiment documents.
6. Compute simulated-vs-observed CPU time error in nanoseconds and ppm via verified core `abs_diff_u64`/`relative_error_ppm`, with tolerance decision via `within_tolerance_ppm`. Aggregated `/proc/stat` diagnostics are descriptive, not acceptance criteria.
7. Copy the verification certificate when present, verify it against current core source and listed files (reporting canonical-document SHA-256 and raw-file SHA-256 separately), render an English Markdown report from executed JSON only, write and self-verify the SHA-256/Merkle manifest.

The default tolerance is 200,000 ppm (20%). `OUT_OF_TOLERANCE` is a valid experimental result, not a pipeline error. A single calibration does not estimate uncertainty and does not demonstrate causality.

### 2.2 Experimental modules (Rattle)

- **Digital Twin (`twin.rt`)**: integer least-squares CPU calibration, multi-domain statuses with `calibrated`/`observed`/`unavailable`, simulation via verified core, validation and what-if. Uncalibrated domains never produce numbers.
- **Workloads (`workloads.rt`)**: bounded CPU LCG, memory touch, private temporary-file storage, loopback UDP, concurrent CPU threads; deterministic seeds, explicit bounds, intensive authorization above 64 MiB; GPU explicitly `unavailable`.
- **Simulated Fault Injection (`faults.rt`)**: eight deterministic scenarios over abstract Twin values; always `SIMULATED`, `host_effects: none`.
- **Descriptive Causal Analysis (`causal.rt`)**: timelines, exact-timestamp correlation, median/MAD anomalies, baseline/series comparison, `SPECULATIVE` hypotheses; `causal_claim: not_established`.

## 3. Results

### 3.1 Historical result (sealed v0.2.0 baseline)

The sealed historical bundle `reports/demo_manual_20261226T111136Z` (local-only, preserved byte-for-byte, excluded from publication by the root-anchored `/reports/` rule, original language/historical, not current Rattle output) records: elapsed `7.20 s`, core `lattice_core/1.0.0`, simulated CPU time `2.040.076.000 ns`, observed CPU time `2.110.168.452 ns`, error `33.216 ppm`, tolerance `200.000 ppm`, result `WITHIN_TOLERANCE`, certificate copied yes, Merkle root `f031b89a97074d19d0d7bd342c76079f819e75a9a82a67e87dbb16b01c541eb1`. These values describe one historical single-host run, not general Twin accuracy.

Fresh Rattle demo runs produce new English bundles outside `reports/` with their own reported values; see the generated bundle `report.md` for actual current numbers. No historical bundle was modified or regenerated.

### 3.2 Interpretation

- `SIMULATED` values derive from the linear model and verified core primitive; `OBSERVED` values derive from the workload process and counter readings; comparison is `DERIVED`.
- Any deviation can depend on frequency, cache, contention, temperature, other processes or measurement noise; LATTICE does **not** establish which factors caused a difference. Hypotheses are speculative and require controlled experiments.
- Manifest verification shows artifacts match the manifest; it does not prove authenticity or physical truth.
- The Rattle/AnTT build proves only the enumerated 12 core contracts; it does not prove the CLI, TUI, observer, storage or other application modules.

## 4. Hypotheses and next experiments

Speculative hypotheses to test with controlled experiments and replications:

- **H1 — Warm-up/frequency:** repeat calibration and target runs in randomized order with pauses, recording available frequency/thermal values; compare intra-session dispersion.
- **H2 — Contention:** run the same target with and without a controlled background workload, measuring the difference with a control group.
- **H3 — Multi-point model:** calibrate the Twin over several iteration levels and validate on an unused level, reporting empirical spread without calling it a confidence interval.
- **H4 — Cache effect:** compare workloads with different working sets to test whether the linear model is insufficient; requires dedicated cache workloads/metrics not yet implemented.
- **H5 — Cross-host reproducibility:** repeat the pipeline on different hosts with the same protocol and record differences; source authenticity remains unverified.

None of these hypotheses is established by current data. Correlations computed by `causal.rt` are descriptive and do not establish causation.

## 5. Research limitations

- One calibration point and one target execution per demo; no statistical uncertainty estimate.
- The LCG workload is a simple integer loop, not a representative benchmark of real applications; Rattle thread concurrency has no strong isolation guarantees.
- The Twin does not model thermal, power, NUMA or cache hit/miss behavior; uncalibrated domains remain `unavailable`; physical validity is `UNVERIFIED`.
- Kernel/driver/sensor sources are not authenticated and may report coherent false values within plausibility bounds.
- Real fault injection is not implemented by safety design.
- Rattle/AnTT are external research previews not security-audited; no formal properties beyond the 12 core contracts have been proved.
- Storage has advisory locks (`records.lock`, `audit.lock`) for cooperating writers, atomic synced JSON writes and audit head validation, but no transactions, encryption, signatures, retention/compaction, large-series streaming or PDF export; advisory locks are not multi-user security. The terminal UI has no graphical plots or multi-user authentication.
- The local repository is not under Git; history is tracked by sealed historical bundles (local-only, excluded from publication by `/reports/`), regenerated verification evidence and current workspace files.
