# Contributing to LATTICE

LATTICE 0.3.0 is an experimental research project. Before modifying code, docs or evidence, read `README.md`, `docs/ARCHITECTURE.md`, `docs/ARCHITECTURE_DECISIONS.md`, `docs/ENGINEERING_STANDARDS.md`, `docs/THREAT_MODEL.md`, `docs/PROJECT_STATUS.md`, `docs/AUDIT_MATRIX.md`, `docs/VERIFICATION.md`, `docs/DATA_MODEL.md`, `docs/PROTOCOL.md` and `docs/BUILD_AND_TEST.md`. Agent instructions live in `LATTICE_project_instructions_md/`; keep them consistent with any architecture change.

The working tree is **not a Git repository**. It has no commits, remotes or published history. Do not initialize a repository, create commits, push, configure remotes or publish without explicit authorization.

## Non-negotiable rules

- **Rattle-only application.** All application logic lives in Rattle (`#![dialect(Rust)]`) under `app/src/`; pure verified contracts live in `core/` with AnTT specs/proofs. Do **not** reintroduce Python as runtime, backend, adapter, hidden engine, test runner, build helper or GUI backend. A minimal POSIX shell boundary (`bin/lattice`, `scripts/*.sh`) is permitted only for OS lifecycle/build/test operations Rattle lacks (root/dependency discovery, Bazel/Rattle build invocation, process launch/signals, PID/token-verified session stop, systemd user scope, per-user install, test orchestration). It must contain no application/business logic.
- **Terminal-only workbench.** There is no GUI, GTK/WebKit shell, HTTP server, browser UI, WebSocket or second GUI language in 0.3.0. Do not add one. Unavailable capabilities (for example GPU execution) must be explicit `unavailable` with a reason, never mocked or filled with static data.
- **Truthfulness of evidence.** Never declare `PROVED`, `TESTED`, or complete something without actual execution logs, tests or proofs. Allowed verification statuses: `PROVED`, `TESTED`, `ASSUMED`, `UNVERIFIED`, `FAILED`. `PROVED` applies only to enumerated pure Rattle/AnTT contracts in `core/src/lib.rt` when `docs/verification/verification_certificate.v1.json` matches current core source and records `core_build_exit_code: 0`. Never claim whole-program proof. Distinguish fresh vs cached results and `PASSED`/`FAILED`/`BLOCKED`/`SKIPPED`/`NOT EXECUTED`.
- **Epistemic boundaries.** Keep `OBSERVED`, `DERIVED`, `SIMULATED`, `ASSUMED`, `UNAVAILABLE` distinct from verification statuses. Correlation is not causation; a hash/manifest is not a signature; a test is not a proof; tolerance is not model validity; missing values are `unavailable`, never zero. Causal analysis is descriptive; fault injection is simulated only.
- **Rattle is not Rust.** Before editing `.rt` or `.antt` files, confirm the exact Rattle/AnTT API and syntax available in the external checkout commit referenced in `docs/RATTLE_FEASIBILITY.md`. Do not invent APIs, build rules or syntax. The tested Rattle standard surface lacks process spawn/kill/PDEATHSIG and ready SHA-256/JSON modules; those gaps are documented, not papered over.
- **Minimal verified core.** Deterministic, bounded integer/table logic that can be specified belongs in `core/src/lib.rt` with contracts and AnTT specs/proofs. Do not add I/O to core. Guard verified-core preconditions (`requires`) directly at call sites in `app/src/*.rt`. New `PROVED` claims require real specs/proofs/tests/logs and certificate consistency; otherwise mark `TESTED`/`UNVERIFIED`.
- **Operational safety.** Observation is read-only and unprivileged. Do not add device/kernel/firmware/BIOS/driver/voltage/frequency writes, real fault injection, privileged operations, sudo, global installs, destructive stress tests, outbound network calls or arbitrary shell execution. Workloads stay in-process and bounded: CPU loops ≤50,000,000 iterations; memory/storage >64 MiB requires explicit intensive authorization; storage uses a private temp file removed before return; network is loopback UDP only; GPU explicit `unavailable`. Fault scenarios (`delay`, `packet_loss`, `buffer_corruption`, `io_error`, `resource_saturation`, `component_unavailable`, `crash`, `malformed_input`) operate only on abstract Twin values with `simulated_only: true`, `host_effects: none`, `no_real_fault_injected: true`.
- **Untrusted input.** Validate observer values, stored/imported JSON, certificate fields, config values, causal series input and manifest entries for types, schema versions, bounds, byte/SHA-256 hashes, safe relative paths and symlinks. Never convert missing values to zero.
- **Language.** Code, identifiers, comments, error messages, CLI/TUI text, tests, schemas, certificates, reports, docs and agent instructions are English. The only exception is sealed historical evidence under `reports/`, preserved byte-for-byte even when originally Italian. New reports/evidence and regenerated certificate are English.
- **Dependencies.** No runtime dependencies beyond the Rattle standard library and the external Rattle/AnTT build module. Do not add Python, SQLite, HTTP frameworks, GUI toolkits or node tooling. Any new dependency needs clear motivation, pinned version, license and an ADR. Rattle/AnTT are external and not vendored.
- **Sealed evidence and historical reports.** Root `reports/` is local-only historical evidence: do not modify anything in it (including `reports/demo_manual_20261226T111136Z`), do not publish it, and keep it excluded from publication through the root-anchored `/reports/` rule in `.gitignore`. It must never be tracked or published. Do not hand-edit hashes. Regenerate `docs/verification/evidence/*` and `docs/verification/verification_certificate.v1.json` only after rerunning the complete genuine final flow described below, using POSIX shell + `/usr/bin/jq` + Rattle only (no Python). Sanitize personal paths/identifiers (`<PROJECT_ROOT>`, `<RATTLE_MODULE>`, `<HOME>`; no usernames/hostnames/MACs/UUIDs/serials/tokens). Keep `LICENSE`/`NOTICE` Apache-2.0 attribution.
- **Secrets and hygiene.** Never place secrets, credentials, tokens, private keys or real `.env` files in the workspace. `.env.example` is a safe placeholder template; `.env` is never auto-loaded. `.gitignore` uses targeted secret/credential patterns, preserves `.env.example`/templates, `docs/verification/evidence/*.log` and inventories, `MODULE.bazel.lock`, schemas and the certificate, and does not broadly ignore `*.jsonl`, `*.csv`, `*.bin`, `/config.json` or `*.pem`; it excludes local Python bytecode/cache artifacts, local database files and local logs, and explicitly excludes root `reports/` via `/reports/` (nested `reports/` directories are not ignored). Scan for secrets without printing secret values or rewriting history.

## Workflow

1. Define the requirement, affected component, acceptance criteria and required tests; update `docs/AUDIT_MATRIX.md` if feature status changes.
2. Implement the smallest complete change in the right module (`app/src/*.rt`, `core/`, or lifecycle-only shell). Include input validation, explicit bounds/error handling and unit/negative/integration tests. No mocks, fake buttons, placeholders or static telemetry in user flows.
3. If a stored/exchanged format changes, update or version a JSON Schema Draft 2020-12 file in `schemas/` and the runtime Rattle validator, add a negative test for unknown versions, update `schemas/README.md` and `docs/DATA_MODEL.md`, and record the decision in `docs/ARCHITECTURE_DECISIONS.md` if architectural. Storage schema is `lattice.storage.v4` (`rattle-native-json-files`).
4. Run the relevant checks from the project root (`RATTLE` = external Rattle MODULE checkout containing `MODULE.bazel`):

```bash
RATTLE=/path/to/rattle/rattle

CCACHE_DISABLE=1 bazel build //core:lattice_core \
  --override_module=rattle="$RATTLE" --action_env=CCACHE_DISABLE=1
CCACHE_DISABLE=1 bazel test //core:lattice_core_test --test_output=summary \
  --nocache_test_results \
  --override_module=rattle="$RATTLE" --action_env=CCACHE_DISABLE=1
CCACHE_DISABLE=1 bazel build //app:lattice_rattle \
  --override_module=rattle="$RATTLE" --action_env=CCACHE_DISABLE=1
CCACHE_DISABLE=1 bazel test //app:lattice_app_test --test_output=summary \
  --nocache_test_results \
  --override_module=rattle="$RATTLE" --action_env=CCACHE_DISABLE=1

./bin/lattice doctor
./bin/lattice formal verify
./bin/lattice security overview
```

Operational notes:

- `MODULE.bazel` has no absolute paths. Supply Rattle via `--override_module=rattle=<path>` (for `bazel_dep`); `--action_env=CCACHE_DISABLE=1` avoids `ccache: error: Read-only file system` in the sandbox while keeping the sandbox enabled. Do not use `--spawn_strategy=local`/`--genrule_strategy=local` as a shortcut and do not run `bazel clean --expunge` without explicit justification.
- `//core:lattice_core_test` has 9 Rattle tests; `//app:lattice_app_test` has 54 tests. Counts are verified in fresh runs; record fresh vs cached. The host system Python may exist but LATTICE never invokes it.
- Shell scripts must be POSIX `sh`, pass `sh -n`, resolve symlinks, quote variables and avoid sudo/broad `pkill`. Shared test engine: `scripts/lattice_test_completo.sh` (`SOLO_LATTICE=1 JOBS=2 FRESH=1`; `lattice test` and `lattice test --full` delegate to it). It uses systemd user scope where available and reports fallback honestly.
- Upstream external Rattle `//...` full suite is not green at the recorded checkout: the final run exited 1 after 2,077,323 ms because 6 FFI test targets failed to build in the external checkout (4,086 tests passed). Report the real result separately in `lattice test --full` and never modify the external checkout.

5. For a fresh demo and verification:

```bash
./bin/lattice demo --out-dir /tmp/lattice-demo-contrib-$(date +%s)
./bin/lattice security verify /tmp/lattice-demo-contrib-<timestamp>
./bin/lattice reports verify /tmp/lattice-demo-contrib-<timestamp>
./bin/lattice security proof /tmp/lattice-demo-contrib-<timestamp> report.md
```

The demo requires a new or empty directory and never writes into `reports/`. It is a separate single-host demonstration, not a general Digital Twin accuracy claim. Historical `reports/` bundles stay untouched.

6. Update docs, `CHANGELOG.md`, `docs/PROJECT_STATUS.md`, `docs/ROADMAP.md` and `docs/VERIFICATION.md`; update `docs/AUDIT_MATRIX.md`, `docs/ARCHITECTURE.md`, `docs/THREAT_MODEL.md`, `docs/DATA_MODEL.md`, `docs/WORKBENCH.md`/`docs/PROTOCOL.md` when relevant.
7. After any change affecting core source, evidence files or code, regenerate `docs/verification/evidence/*` and `docs/verification/verification_certificate.v1.json` as one final flow from genuine fresh runs (core build/tests, app build/tests, formal/doctor/security/demo checks, source/schema/build-output SHA-256 inventories) using POSIX shell + `/usr/bin/jq` + Rattle only. Never edit hashes manually. Confirm `lattice formal verify`, `lattice doctor`, and a fresh demo certificate check pass. Verify root `reports/` baseline checksums unchanged and excluded from publication.

## Reviews and changes

- Keep diffs small and scoped; inspect before overwriting; never modify sealed bundles or remove tests to get a green result.
- Include actual test/command results, including failures, cache hits and limits. Passing tests in one area do not upgrade another area's verification status.
- Declare partial/missing features as such; no mocks/placeholders in user flows; no automatic promotion of `TESTED`/`ASSUMED` to `PROVED`.
- Do not claim commits, remotes, releases or publication that do not exist.

## License

By contributing, you agree that your contributions are distributed under the project's Apache License 2.0 (see `LICENSE` and `NOTICE`). Do not include third-party code without compatible license and attribution. Rattle and AnTT are external software not included in this repository and distributed upstream under the Apache License 2.0.
