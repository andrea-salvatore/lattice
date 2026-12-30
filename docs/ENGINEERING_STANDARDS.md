# LATTICE Engineering Standards

These rules apply to code, tests, schemas, documentation, evidence and generated artifacts in this repository.

## 1. Language and terminology

- All new source identifiers, comments, docstrings, error messages, CLI/TUI text, tests, configuration, schemas, certificates, reports, documentation and agent instructions are **English**.
- The only exception is historical sealed evidence under root `reports/`, which is local-only, preserved byte-for-byte (including original Italian reports) and excluded from publication by the root-anchored `/reports/` rule in `.gitignore` (never tracked or published). Never translate, regenerate, re-seal, track or publish sealed historical bundles.
- Use ASCII in code identifiers and prefer clear, direct English in user-facing messages.

## 2. Rattle-only rule

- All application logic lives in Rattle (`#![dialect(Rust)]`) under `app/src/` and in the verified core under `core/`.
- Do **not** introduce Python as runtime, backend, adapter, hidden engine, test framework, build helper, driver or GUI backend. Do not add another GUI implementation language or rebuild GTK/WebKit.
- A POSIX shell boundary is permitted only for OS lifecycle/build/test operations Rattle does not expose (process launch/signals, Bazel invocation, systemd scope, per-user install, test orchestration). Shell scripts contain no application/business logic.
- If a capability is unavailable in Rattle, state it explicitly (`unavailable`) and document the limitation; never invent APIs, mock results or call Python.

## 3. Epistemic discipline

Always distinguish:

- `OBSERVED` — read from an identified source or measured, not necessarily physically authentic;
- `DERIVED` — traceable computation from other data;
- `SIMULATED` — model/fault output;
- `ASSUMED` — declared assumption not measured;
- `PROVED` — enumerated Rattle/AnTT core contracts only, verified via certificate consistency;
- `TESTED` — covered by executed tests, not proof;
- `UNVERIFIED` — not established;
- `FAILED` — attempted check failed;
- `UNAVAILABLE` — absent capability/sensor, never zero or a synthetic value.

Never present correlation as causation, a test as proof, a simulation as observation, a declared tolerance as model validity, or an integrity manifest as authentication. No whole-program proof is claimed.

## 4. Safety and resource bounds

- Observer reads only `/proc`, `/sys` and `/etc/os-release`; no privilege, writes, subprocesses or network.
- Workloads stay inside the Rattle process, enforce bounds, require explicit intensive authorization above 64 MiB for memory/storage, use dedicated temporary files removed before return, and restrict network to loopback UDP. GPU execution is unavailable.
- Fault injection is simulated only (`simulated_only: true`, `host_effects: none`). Real fault injection, privileged operations, kernel/device writes and aggressive physical-host stress are forbidden without explicit authorization.
- Test-engine resource limits: systemd user scope when available (`CPUQuota=90%`, `MemoryHigh` 80% RAM, `MemoryMax` 90% RAM, `Nice=10`, `IOWeight=50`), RAM-proportional `JOBS`, no sudo, no global package installation, no bash-specific syntax in POSIX scripts, no `bazel clean --expunge` without explicit justification, Bazel sandbox kept enabled, `CCACHE_DISABLE=1` used.
- Do not run dangerous/aggressive physical-host stress tests without authorization.

## 5. Code and tests

- Keep modules focused and consistent with existing patterns in `app/src/*.rt`.
- Rattle safety verdict + `//app:lattice_app_test` check application code; `//core:lattice_core` performs AnTT proof checking and `//core:lattice_core_test` runs core tests. Run tests fresh when producing evidence (`--nocache_test_results`).
- Core functions must be total, bounded and have meaningful `requires`/`ensures` clauses; verified-core calls from application modules must guard preconditions directly at call sites.
- Unavailable features must return explicit unavailable documents with reasons, not mocks or zeros.
- Shell scripts must be POSIX `sh`, pass `sh -n`, resolve paths through symlinks, quote variables and avoid broad `pkill`/sudo.
- New behavior/defect fixes require tests or reproducible command-line verification; record actual evidence, not plans.

## 6. Data, integrity and evidence

- Storage is Rattle-native `lattice.storage.v4` immutable JSON records plus a SHA-256 hash-chained audit log, advisory lock files (`records.lock`, `audit.lock`) for cooperating writers, atomic synced JSON writes (`{path}.tmp.{pid}.{monotonic_ns}` + `sync_all()` + rename) and audit head validation. Do not reintroduce SQLite or a database backend; do not represent advisory locks as multi-user security.
- Never edit hashes manually. Regenerate evidence/certificate/SHA-256 inventories from actual files and genuine fresh runs after final source/doc/schema changes using POSIX shell + `/usr/bin/jq` + Rattle only (no Python). Certificate verification reports canonical-document SHA-256 and raw-file SHA-256 separately; neither is a signature.
- Sanitize evidence and reports: replace personal paths/usernames with `<PROJECT_ROOT>`, `<RATTLE_MODULE>`, `<HOME>`; do not emit hostnames, MAC addresses, UUIDs, serials, identifiers, tokens or secrets. Hostname is redacted in observer captures and machine-id contributes only to the SHA-256 `system_id` pseudonym.
- Mark historical evidence as historical; preserve root `reports/` and all older sealed bundles byte-for-byte; keep root `reports/` local-only, excluded from publication by `/reports/`, and never tracked or published. New evidence/reports are English.
- Never commit or publish without authorization; no Git repository exists in the current workspace.

## 7. Schemas and documentation

- Update schema files/docs when formats or behavior change. Keep docs truthful about implemented commands/features only.
- State limitations and unresolved upstream issues (for example Rattle full `//...` non-zero external status) honestly.
- Keep `.gitignore` targeted: preserve `.env.example`/templates, `docs/verification/evidence/*.log` and inventories, `MODULE.bazel.lock`, schemas and the certificate; do not ignore all JSONL/CSV/BIN/PEM or `/config.json` broadly; exclude root `reports/` via root-anchored `/reports/` (nested `reports/` not ignored); never commit credentials.
- Scan for secrets/local identifiers without printing secret values or rewriting history.
