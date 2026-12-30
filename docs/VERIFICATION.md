# LATTICE Verification

LATTICE keeps formal proof, empirical testing, assumptions and unverified claims strictly separate. Only the enumerated pure Rattle/AnTT contracts of `lattice_core` may be reported as `PROVED`. No whole-program proof is claimed.

## 1. Proof perimeter (`PROVED`)

Source: `core/src/lib.rt`; specification vocabulary: `core/specs/Lib.antt`; proof tactic: `core/proofs/Lib.antt`; proof-checking build target: `//core:lattice_core` (Rattle/AnTT). The proof checker accepts the contracts in that build; the build exit code is recorded in the verification certificate (`core_build_exit_code: 0`).

Current core source inventory (also shown by `lattice formal core` / `lattice formal inventory`):

| Contract function | Requires | Ensures | Scope |
|---|---:|---:|---|
| `MetricKind::from_code` | 0 | 1 | Metric code → kind mapping |
| `MetricKind::code` | 0 | 1 | Kind → stable code |
| `MetricKind::unit` | 0 | 1 | Kind → canonical unit |
| `MetricKind::max_plausible` | 0 | 1 | Input-plausibility upper bound |
| `MetricKind::validate` | 0 | 1 | Raw value within declared bound |
| `Unit::code` | 0 | 1 | Unit → stable code |
| `memory_used_kib` | 1 | 3 | total − available under availability bound |
| `ratio_ppm` | 3 | 2 | Truncated part/total ppm under bounds |
| `predict_runtime_ns` | 2 | 2 | Truncated linear work × cost prediction |
| `abs_diff_u64` | 0 | 1 | Total absolute difference |
| `relative_error_ppm` | 3 | 2 | Truncated relative error under bounds |
| `within_tolerance_ppm` | 4 | 1 | Exact inclusive tolerance comparison |

Totals: **12 contract functions, 17 `ensures` clauses, 13 `requires` clauses, 12 total functions** (every core function has a contract). `//core:lattice_core_test` adds **9 Rattle tests** covering codes, units, validation bounds, memory subtraction, ppm ratio, linear prediction, absolute difference, relative error and tolerance boundaries.

Limits of this proof:

- Covers only these pure functions and their stated contracts/specs. It does not prove I/O, parsers, observer capture, storage, JSON, SHA-256/Merkle, CLI, TUI, reports, shell scripts, calibration assumptions, workload representativeness, Twin validity, physical truth or causality.
- The specification/proof-checker frontend and automatic tactic are in the trusted base, together with Rattle/AnTT and Bazel.
- `MAX_PLAUSIBLE` bounds are declared LATTICE validation limits, not physical measurement guarantees.

## 2. Application verification (`TESTED`)

All application services are Rattle code in `app/src/*.rt` with the Rattle safety/typing verdict and tests in `//app:lattice_app_test` (**54 tests**). Evidence from the final fresh execution: **54 passed, 0 failed**. Modules covered include JSON parsing/canonical serialization and atomic synced saves with unique temporary names and cleanup, SHA-256 FIPS vectors, Merkle/manifest verification, observer metrics/privacy/provenance, bounded workloads (including explicit GPU unavailability), Twin calibration/simulation/validation, experiments/comparison, simulated faults, formal registry/never-upgrades-application-to-PROVED and certificate canonical-document vs raw-file SHA-256 distinction, audit chain/storage including advisory locks (`records.lock`, `audit.lock`), missing/corrupt/stale audit head detection, genesis/name checks and concurrent appends, research entries, configuration, causal statistics/hypotheses, reports and demo bundle behavior.

Application modules are `TESTED`, not formally proved. Shell launcher, installer and test engine behavior is verified by execution (syntax checks, arbitrary-CWD root resolution, launcher help fallback without toolchain/binary, session registration/status/stop, scope setup, sanitization with an unresolved project root, `NOT EXECUTED` prerequisite reported as overall `BLOCKED`, Desktop report) and is `TESTED` by execution only, not part of `//app:lattice_app_test`.

## 3. Trust boundaries and statuses

- `PROVED`: enumerated core contracts only, and only when certificate consistency holds.
- `TESTED`: Rattle application tests and executed shell checks.
- `OBSERVED`: read-only `/proc`/`/sys` values and process timing; kernel/firmware/driver/sensor authenticity is `ASSUMED`/`UNVERIFIED`.
- `DERIVED`: arithmetic/tolerance comparisons using verified core primitives; no causal claim.
- `SIMULATED`: Twin predictions and all fault scenarios (`host_effects: none`).
- `ASSUMED`: model assumptions (approximately constant LCG cost per iteration on same host/runtime; comparable host conditions) and environment/toolchain assumptions.
- `UNVERIFIED`: physical authenticity, general Digital Twin accuracy beyond measured host/workload/session, causality, whole-program functional proof, and upstream Rattle full-suite health.
- `FAILED`: any check that executes and fails; never silently promoted.
- Execution/report statuses: `PASSED`, `SKIPPED`, `BLOCKED`, `NOT EXECUTED`; any `NOT EXECUTED` prerequisite in the test engine yields an overall `BLOCKED` result (exit 1), not `INCOMPLETE`.

## 4. Verification certificate and evidence

Certificate path: `docs/verification/verification_certificate.v1.json`. Schema: `schemas/lattice.verification_certificate.v1.schema.json`.

Required contents:

- `schema_version: lattice.verification_certificate.v1`, English `generated_at_utc`, `project`, `scope_summary`, sanitized `environment`;
- `components` with `name`/`status`/`scope` and `excluded_scope`;
- `core_contract_function_count: 12`, `core_ensures_clause_count: 17`, `core_requires_clause_count: 13`, `core_build_exit_code: 0`;
- `evidence_files` and `source_files`: relative paths, byte counts and SHA-256 of actual files on disk.

`lattice formal verify` (and `lattice security certificate`, `lattice doctor`, and the demo `certificate_status`) checks the certificate schema, recomputes core contract counts from `core/src/lib.rt`, requires `core_build_exit_code == 0`, and hashes every listed evidence/source file. It does **not** re-run the proof checker; the proof-checking build log/evidence is what records that run. Its output distinguishes two values: `certificate_hash_sha256` with `certificate_hash_kind: canonical-document-sha256` (SHA-256 of the canonical parsed JSON document) and `certificate_file_sha256` (SHA-256 of the raw certificate file bytes). Neither value is a signature or proves authenticity. Evidence/certificate generation uses POSIX shell + `/usr/bin/jq` + Rattle only (no Python) and sanitizes paths (`<PROJECT_ROOT>`, `<RATTLE_MODULE>`, `<HOME>`).

Evidence files in `docs/verification/evidence/`: environment facts, core proof build log, core tests log, app build log, app tests log, source/schema/build-output SHA-256 inventories (all listed with byte counts and SHA-256 in the certificate), plus a final `verification_checks.log` recording fresh `formal verify`, `doctor`, `security overview`, demo and bundle-verification runs executed against the final certificate. Logs that contain the certificate's own hash or status are kept as final verification checks rather than embedded in the certificate's `evidence_files` list, avoiding self-referential hashes. Stale old-version/Python/Italian logs are replaced by fresh English evidence from genuine final runs. The final regenerated certificate records `generated_at_utc: 2026-12-30T09:12:18.783Z` and `lattice formal verify` checks `63` evidence/source files.

## 5. Fresh versus cached execution

Bazel may reuse cached actions. Tests are executed fresh when `--nocache_test_results` is passed (`FRESH=1`, `--fresh`, or direct Bazel commands). The shared engine `scripts/lattice_test_completo.sh` parses Bazel `Executed N out of M` and `(cached)` markers to label each check as cached, fresh, or mixed, and separates LATTICE targets from the external upstream Rattle `//...` suite. Final verification evidence records whether each step was fresh or cached; `//core:lattice_core_test` and `//app:lattice_app_test` are run fresh for the final evidence with `--nocache_test_results`. In the final evidence run the `//core:lattice_core` proof-checking build exited 0 with its unchanged core actions served from Bazel's action cache (1 action cache hit, recorded verbatim in `core_build.log`), and the `//app:lattice_rattle` build exited 0 after executing 10 linux-sandbox actions.

Recorded engine executions on 2026-12-29 (before the final hardening changes; the final fresh core/app test executions and evidence regeneration of 2026-12-30 are recorded in `docs/verification/evidence/` and the certificate): the copied standalone `SOLO_LATTICE=1 JOBS=2` run passed (10 passed, 1 upstream skipped; cached test results labeled `CACHED`); the installed launcher `test --fresh` run passed (fresh tests labeled `FRESH`, 10 passed, 1 skipped; systemd scope applied); `NO_SCOPE=1` passed with the `disabled-by-request` fallback reported; `lattice test --full` passed all 10 LATTICE checks and reported the external upstream Rattle `//...` check as `FAILED` (exit 1, 2,077,323 ms, 4,086 tests passed and 6 failed to build in the external checkout), with exit code 1 and an honest overall `FAILED` summary.

## 6. Upstream Rattle suite

The external Rattle checkout at the recorded commit is not green for its full `//...` suite: the final run exited 1 after 2,077,323 ms, with 4,086 tests passing and 6 FFI test targets failing to build in the external checkout. The six failing targets are four `//tests/ffi/callbacks` targets (`callbacks_test`, `callbacks.baseline_test`, `callbacks.o3_test`, `callbacks.o3_crates_test`), which fail compiling `tests/ffi/callbacks/callers.c` because `void call_once(void *)` conflicts with glibc `void call_once(once_flag *, void (*)(void))`, and two `//tests/ffi/images` static targets (`static_test`, `static_movable_test`), which fail CppLink because `/usr/bin/ld.bfd` cannot find static `-lc`, `-lstdc++` and `-lm`. LATTICE has no FFI/foreign usage, does not modify the external checkout, does not hide this result, and reports upstream `//...` separately in `lattice test --full` / `SOLO_LATTICE=0`. This is an unresolved upstream toolchain issue, not a LATTICE target failure.

## 7. Historical sealed evidence

`reports/demo_manual_20261226T111136Z` and older bundles are local-only historical sealed evidence preserved byte-for-byte, including original language and v0.2.0 values (elapsed `7.20 s`, core `lattice_core/1.0.0`, simulated `2.040.076.000 ns`, observed `2.110.168.452 ns`, error `33.216 ppm`, tolerance `200.000 ppm`, `WITHIN_TOLERANCE`, certificate copied yes, Merkle root `f031b89a97074d19d0d7bd342c76079f819e75a9a82a67e87dbb16b01c541eb1`). They are not current Rattle evidence, are not modified or regenerated, and root `reports/` is excluded from publication by the root-anchored `/reports/` rule in `.gitignore` (never tracked, committed or published).
