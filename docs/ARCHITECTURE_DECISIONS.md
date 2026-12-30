# LATTICE Architecture Decisions

These records describe the decisions effective for LATTICE 0.3.0. Older v0.2.0 Python/HTTP Workbench decisions are superseded and their code has been removed.

## ADR-001 — Rattle-only application architecture

**Decision:** All application code — CLI, interactive TUI, observers, storage, workloads, Digital Twin, experiments, faults, formal registry, security/integrity, causal analysis, reports, sessions, configuration and tests — is implemented in Rattle (`#![dialect(Rust)]`) under `app/src/`. Python is not a runtime, backend, adapter, hidden engine or test dependency.

**Rationale:** One auditable application language; no dual implementation to drift; aligns with the verified core and Rattle-only product requirement.

**Consequences:** JSON, SHA-256/Merkle, CLI and TUI are implemented in Rattle. Missing OS process APIs require a narrow POSIX shell bootstrap (ADR-003). Application code is safety-checked and tested, not functionally proved. Future agents must not reintroduce Python.

## ADR-002 — Verified core limited to enumerated pure contracts

**Decision:** `core/src/lib.rt` holds pure integer/table functions with AnTT specifications and proofs. `PROVED` is reported only for enumerated core contract functions (currently 12 functions, 17 `ensures` clauses) when the verification certificate matches current core source and records a passing `//core:lattice_core` build.

**Rationale:** Keep proof claims honest and mechanically checkable. I/O, parsing, storage, algorithms, model validity and causality remain outside the proof perimeter.

**Consequences:** Application modules are `TESTED`/`UNVERIFIED`; no whole-program proof is claimed. Contracts must stay total and bounded so proof obligations are meaningful.

## ADR-003 — Minimal POSIX shell boundary for OS lifecycle/build

**Decision:** Use `bin/lattice` and `scripts/*.sh` only for operations Rattle lacks: project-root discovery, Bazel/Rattle discovery and invocation, process launch, PID/token-verified stop, signal/child cleanup, systemd user-scope setup, per-user install and test orchestration.

**Rationale:** Rattle exposes no process spawn/kill/PDEATHSIG API and no full OS process-control stdlib. Rebuilding a process supervisor in another language would violate Rattle-only.

**Consequences:** Shell scripts must stay lifecycle-only and must contain no application logic. `lattice`/`lattice dev` wrap the foreground Rattle TUI with a session file, random token verified through `/proc/<pid>/environ`, binary command line and project root; `stop` never uses broad `pkill` or sudo.

## ADR-004 — Rattle-native structured-file storage instead of SQLite

**Decision:** Replace SQLite/Python storage with `lattice.storage.v4`: immutable JSON records per collection plus a SHA-256 hash-chained audit log and `meta.json` under the XDG data root. Metadata records `sqlite_used: false` and `python_runtime_used: false`.

**Rationale:** SQLite was tied to the removed Python layer; Rattle has filesystem APIs sufficient for single-host structured records. Keeping a database engine solely by inertia would add a dependency with no demonstrated need.

**Consequences:** The store is single-host and tamper-evident relative to its audit chain, not a signature, transaction system or multi-user database. Cooperating writers use advisory lock files (`records.lock` for insert/rewrite, `audit.lock` for audit append); `json::save_atomic` writes a unique sibling temporary path `{path}.tmp.{pid}.{monotonic_ns}`, syncs the temporary file with `sync_all()` and atomically renames it, cleaning up on failure. Audit verification rejects missing/corrupt/stale heads, checks empty stores against the genesis head, validates filename/sequence consistency and rolls back the appended entry if head saving fails. List queries scan JSON files; retention/compaction, encryption and signatures are not implemented, and advisory locks provide no multi-user security.

## ADR-005 — Terminal-only workbench with 12-area parity

**Decision:** Provide a complete English terminal interface: non-interactive CLI subcommands and a line-oriented interactive menu covering Overview, Hardware Explorer, Live Telemetry, Digital Twin, Experiment Laboratory, Fault Injection Laboratory, Formal Verification, Security & Integrity, Causal Analysis, Research Workbench, Reports & Sessions and Settings.

**Rationale:** The Rattle-only target requires a complete terminal application with no GUI language, HTTP Workbench or browser dependency. All TUI actions call the same real services as CLI commands.

**Consequences:** No GUI exists in this release. Missing capabilities (for example GPU execution or unsupported sensors) are reported as unavailable, never mocked. Tables are textual; live telemetry prints real samples from `/proc`/`/sys`.

## ADR-006 — Simulated-only fault injection

**Decision:** Fault scenarios (`delay`, `packet_loss`, `buffer_corruption`, `io_error`, `resource_saturation`, `component_unavailable`, `crash`, `malformed_input`) operate only on abstract Digital Twin predictions and always emit `simulated_only: true`, `host_effects: none`, `no_real_fault_injected: true`.

**Rationale:** Real host/kernel/device fault injection is dangerous and outside the safety boundary of a read-only research tool.

**Consequences:** Fault outputs are `SIMULATED`; unknown scenarios are rejected with usage error. No privileged mechanism exists to inject real faults.

## ADR-007 — Causal analysis is descriptive only

**Decision:** Provide timelines, exact-timestamp correlation without interpolation, median/MAD anomaly detection, baseline comparison and `SPECULATIVE` hypotheses with `causal_claim: not_established`/`causal_interpretation: none`.

**Rationale:** Observational single-host data cannot establish causation. Conflating correlation with causation violates epistemic standards.

**Consequences:** Users must run controlled experiments to test hypotheses. Reports never label descriptive output as causal proof.

## ADR-008 — Integrity is tamper-evident, not authentication

**Decision:** Implement SHA-256, canonical document hashing with domain separation, binary-padded Merkle trees, manifest sealing and verification in Rattle. State clearly that manifests/roots detect change relative to the stored manifest and do not prove authenticity without an external trusted root or signature.

**Rationale:** Verifiable artifact bundles within the same-user threat model; no key-management or signing infrastructure is assumed.

**Consequences:** A local attacker with the same privileges is outside the defended boundary. Manual hash edits are forbidden.

## ADR-009 — Historical sealed reports frozen byte-for-byte

**Decision:** Preserve root `reports/` and every older sealed bundle unchanged, including original historical language and values. New demos and test reports go to XDG data/output directories, never into `reports/`. Root `reports/` is local-only and excluded from publication by the root-anchored `/reports/` rule in `.gitignore` (nested `reports/` directories are not ignored); it is never tracked, committed or published.

**Rationale:** Sealed evidence has historical value and must not be rewritten to look like new output, and these historical bundles contain machine-specific local data that must not be published.

**Consequences:** Historical sealed reports (including `reports/demo_manual_20261226T111136Z`) are documented as historical; all new documentation/evidence is English. Baseline checksums are verified before delivery (71 files, unchanged).

## ADR-010 — Shared Fedora 45 test engine with resource limits

**Decision:** One shared POSIX shell engine `scripts/lattice_test_completo.sh` serves `lattice test`, `lattice test --full` and direct invocation from any CWD or copied path (`~/lattice_test_completo.sh`). It applies a systemd user scope when available, keeps Bazel sandboxing, uses `CCACHE_DISABLE=1`, reports cached vs fresh execution, separates LATTICE targets from external upstream Rattle `//...`, and writes a sanitized English Markdown report on the Desktop with fallbacks.

**Rationale:** Reproducible Fedora 45 verification without sudo, global installs or Python; bounded CPU/memory usage; honest statuses `PASSED`, `FAILED`, `BLOCKED`, `SKIPPED`, `NOT EXECUTED`.

**Consequences:** Scope fallback is reported honestly. Sanitization helpers tolerate an empty resolved project root and any `NOT EXECUTED` prerequisite yields overall `BLOCKED` (exit 1) rather than `INCOMPLETE`. Upstream Rattle `//...` is external and not green at the recorded commit (final run: exit 1 after 2,077,323 ms, 4,086 tests passed, 6 FFI test targets failed to build externally: four `//tests/ffi/callbacks` targets fail because `tests/ffi/callbacks/callers.c` declares `void call_once(void *)` conflicting with glibc `void call_once(once_flag *, void (*)(void))`, and two `//tests/ffi/images` static targets fail CppLink with missing `-lc`, `-lstdc++` and `-lm`); LATTICE has no FFI/foreign usage, does not patch the external checkout and does not claim it green.

## ADR-011 — English localization with historical exception

**Decision:** All source identifiers/comments/docstrings/errors/UI/tests/configs/schemas/docs/agent instructions and all new evidence/reports are English. Historical sealed demo reports remain unchanged as the only exception.

**Rationale:** GitHub-ready international documentation and consistent terminal UX.

**Consequences:** Evidence/certificate generation uses POSIX shell + `/usr/bin/jq` + Rattle only (no Python), sanitizes paths (`<PROJECT_ROOT>`, `<RATTLE_MODULE>`, `<HOME>`) and regenerates stale Italian evidence from genuine final runs. Certificate verification distinguishes canonical-document SHA-256 (`certificate_hash_sha256`) from raw-file SHA-256 (`certificate_file_sha256`) and states that neither is a signature.

## ADR-012 — Per-user installer, no privileged install

**Decision:** `lattice install` / `scripts/install_launcher.sh` installs a symlink at `~/.local/bin/lattice`, migrates legacy config after a private backup, writes clean `lattice.config.v1`, and installs a terminal desktop entry (`Terminal=true`, `Icon=utilities-terminal`).

**Rationale:** Per-user XDG convention; no sudo, package manager or system Python changes.

**Consequences:** PATH must include `~/.local/bin`. No GUI application is installed; desktop entry opens the terminal workbench.
