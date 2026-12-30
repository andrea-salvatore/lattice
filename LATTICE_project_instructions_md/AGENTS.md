# Agent Instructions — LATTICE

LATTICE is a single-host, read-only Linux cyber-physical intelligence platform implemented in Rattle with a terminal interface (CLI + interactive TUI). This release (0.3.0) is **Rattle-only**.

## Hard constraints

1. **Rattle-only application.** All application logic — CLI, TUI, Physical Observer, bounded workloads, Digital Twin, Experiment Laboratory, simulated Fault Injection, Formal Verification registry, Security & Integrity, Rattle-native storage, descriptive Causal Analysis, reports, settings and tests — lives in Rattle under `app/src/` (and pure verified contracts in `core/`). Do not introduce Python as runtime, backend, adapter, hidden engine, test framework, build helper or GUI backend. A minimal POSIX shell layer (`bin/lattice`, `scripts/*.sh`) is allowed only for OS lifecycle/build/test operations Rattle lacks (process launch/signals, Bazel invocation, systemd user scope, per-user install, test orchestration); it must contain no application/business logic.
2. **No second GUI / HTTP Workbench.** There is no GUI, HTTP server, browser UI, WebKit/GTK shell, SQLite database or telemetry daemon in 0.3.0. Do not add another GUI implementation language. Missing capabilities must be reported explicitly as `unavailable`, never mocked.
3. **Epistemic honesty.** Keep `OBSERVED`, `DERIVED`, `SIMULATED`, `ASSUMED`, `UNAVAILABLE`, `PROVED`, `TESTED`, `UNVERIFIED`, `FAILED` distinct. `PROVED` applies only to enumerated pure Rattle/AnTT contracts in `core/src/lib.rt` when the verification certificate matches current source and `core_build_exit_code` is 0. Never claim whole-program proof, general Twin physical validity, authenticity or causality.
4. **Safety.** No sudo/global installs, no kernel/device/firmware/voltage/frequency writes, no real fault injection, no destructive/aggressive stress without explicit authorization. Workloads stay bounded/in-process; storage only private temp file; network loopback UDP; GPU explicitly unavailable. Fault injection is simulated only (`simulated_only: true`, `host_effects: none`).
5. **Evidence and history.** Preserve root `reports/` and all historical sealed bundles byte-for-byte (including original Italian language/values). Root `reports/` is local-only, excluded from publication by the root-anchored `/reports/` rule in `.gitignore` (nested `reports/` directories are not ignored), and must never be tracked, committed or published. Never edit hashes manually. Regenerate `docs/verification/` evidence/certificate from genuine fresh runs using POSIX shell + `/usr/bin/jq` + Rattle only (no Python) after final changes. Certificate verification reports canonical-document SHA-256 and raw-file SHA-256 separately; neither is a signature and verification does not re-run the proof checker. Sanitize personal paths/usernames/hostnames/MACs/UUIDs/serials in new evidence/docs/reports (observer redacts hostname and machine-id contributes only to SHA-256 `system_id`). New reports/evidence must be English.
6. **Language.** All identifiers, comments, error messages, CLI/TUI text, docs, schemas, tests and agent instructions are English. The only exception is sealed historical reports under `reports/`.
7. **No Git actions without authorization.** The workspace is not a Git repository; do not commit, push, initialize, publish or rewrite history unless explicitly authorized. Never expose secrets in output or scripts.

## Build and test

- Use Bazel with explicit Rattle override and ccache disabled in sandbox:
  - `bazel build //core:lattice_core --override_module=rattle=<PATH> --action_env=CCACHE_DISABLE=1`
  - `bazel test //core:lattice_core_test --test_output=summary --nocache_test_results --override_module=rattle=<PATH> --action_env=CCACHE_DISABLE=1`
  - `bazel build //app:lattice_rattle --override_module=rattle=<PATH> --action_env=CCACHE_DISABLE=1`
  - `bazel test //app:lattice_app_test --test_output=summary --nocache_test_results --override_module=rattle=<PATH> --action_env=CCACHE_DISABLE=1`
- Keep Bazel sandbox enabled. Do not use `bazel clean --expunge` without explicit justification.
- Shared verification engine: `scripts/lattice_test_completo.sh` (POSIX sh), also invoked by `lattice test` and `lattice test --full`; supports `SOLO_LATTICE=1`, `JOBS=2`, `FRESH=1`, `NO_SCOPE=1`, copyable to `~/lattice_test_completo.sh`. It sanitizes safely even with an unresolved root and reports any `NOT EXECUTED` prerequisite as overall `BLOCKED` (exit 1).
- Launcher: `bin/lattice` (install per-user with `lattice install` or `scripts/install_launcher.sh`). It delegates app commands to `bazel-bin/app/lattice_rattle` and owns only lifecycle/build; `-h`/`--help`/`help` uses a current built binary or launcher usage fallback without building or requiring the toolchain.
- Test suites: `//core:lattice_core_test` has 9 tests; `//app:lattice_app_test` has 54 tests covering atomic JSON saves, storage advisory locks/audit head validation/concurrent appends, formal canonical-vs-raw hash distinction and observer privacy/provenance fields among existing coverage.

## Working rules

- Read relevant files before modifying; follow existing Rattle module patterns (`app/src/*.rt`).
- Prefer targeted fixes and add/execute tests or reproducible CLI checks for every behavior change.
- Validate JSON schemas/runtime documents when format changes; keep `schemas/README.md` and `docs/DATA_MODEL.md` aligned.
- Never fabricate run output, proof status, test counts or evidence. Report upstream Rattle `//...` non-zero status honestly: final run exit 1 after 2,077,323 ms with 4,086 tests passed and 6 FFI test targets failing to build (four `callbacks` targets due to `call_once` conflicting with glibc; two static `images` targets missing `-lc`/`-lstdc++`/`-lm`); LATTICE has no FFI usage; do not patch the external checkout.
- Do not claim completion from plans: execute builds, tests, demo/security/formal/doctor checks and verify current evidence before reporting.
