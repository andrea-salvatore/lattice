# LATTICE Threat Model and Trust Boundaries

This threat model describes LATTICE 0.3.0: a single-host, read-only Linux observation and research platform implemented in Rattle with a terminal interface. It covers the Physical Observer, bounded workloads, Digital Twin, Experiment Laboratory, simulated-only Fault Injection, Formal Verification registry, Rattle-native structured-file storage, Integrity tooling and descriptive Causal Analysis. It does not claim to be a security product and does not promise detection of compromised kernels, firmware, drivers or sensors.

## 1. Scope, assumptions and non-goals

**In scope:** correctness of the pure Rattle core transformations within their stated contracts; robustness of the Rattle application against malformed `/proc`/`/sys` input, malformed stored/imported documents, missing sources and failed I/O; containment of bounded workloads (limits, explicit intensive authorization, dedicated temporary files, loopback-only networking); integrity evidence against modification relative to manifests and the local audit chain; clarity of epistemic labels and separation of `PROVED`/`TESTED`/`ASSUMED`/`UNVERIFIED`/`FAILED`.

**Out of scope:** multi-user isolation; resistance to a local attacker with the same user privileges or root; kernel/driver/firmware security; authentication of local processes; confidentiality of local hardware data; certification or compliance; system-level denial-of-service protection; toolchain integrity beyond recorded hashes and commit identifiers; cryptographic authenticity of bundles/certificates; real fault injection.

Assumptions:

- The host is Linux x86_64 with readable `/proc`, `/sys` and `/etc/os-release` without elevated privileges.
- The operator runs trusted code from the project directory and is the sole user of the local store and terminal application.
- Bazel, the external Rattle/AnTT checkout and the Rattle compiler are correct and not malicious (trusted base). Rattle/AnTT are external research previews, not security-audited.
- Workloads run in-process with user privileges; there is no sandbox, container or VM isolation for workloads.
- No real fault injection or privileged operation is performed.

## 2. Assets to protect

- Integrity and traceability of captures, counter snapshots, workload results, experiments, models, simulations, comparisons, analyses, reports, manifests and the verification certificate.
- Correctness of epistemic labels (`OBSERVED`, `DERIVED`, `SIMULATED`, `ASSUMED`, `UNAVAILABLE`, `PROVED`, `TESTED`, `UNVERIFIED`, `FAILED`) and separation between proof, test, assumption and unverified claims.
- Host availability: workloads stay bounded, interruptible and explicitly authorized when intensive; fault injection stays simulated only.
- Local privacy: captures contain system metadata and metrics but no raw hostname, MAC address, serial number or clear-text hardware UUID; hostname is redacted, machine-id is never emitted in clear text and contributes only to the SHA-256 `system_id` pseudonym, and nothing is sent over the network.
- User trust in verification claims and terminal output: no mock or static telemetry is presented as a live measurement; unavailable sources are explicit.
- Integrity of the local structured-file store, hash-chained audit log and sealed bundles.

## 3. Actors and threats considered

| Threat | Example | Current control | Residual risk |
|---|---|---|---|
| Malformed observer input | Truncated numeric fields, missing files, non-numeric `/proc` values, huge values | Bounded reads, total parsing, typed observations validated against verified core tables and plausibility bounds, explicit `null`/`unavailable` | Kernel or firmware can report structurally valid false values |
| Out-of-range or inconsistent values | `available > total`, implausible frequency or temperature | Core validation bounds (`MetricKind::validate`, `max_plausible`), derived memory guard, relation checks | Bounds are engineering plausibility limits, not physical guarantees |
| Malformed stored or imported JSON | Truncated JSON, wrong types, unknown schema versions, oversized arrays, non-string keys | Rattle JSON parser limits, schema-version checks, runtime validators in each module, safe path checks | A structurally valid document can still contain false values |
| Artifact tampering | Editing `report.md` or JSON after sealing | SHA-256, byte counts, canonical hashing, Merkle root, manifest verification rejecting missing/extra/modified/symlink/escaping paths | An attacker who can rewrite both artifacts and manifest can create a coherent bundle; no signature or external root exists |
| Non-authentic baseline | Manifest/certificate replaced before use | Hashes recorded inside bundle; certificate copied byte-for-byte and hashed in the manifest; certificate verification checks schema, core counts and listed file hashes | Integrity is not authenticity: without a signature or trusted root, origin cannot be proven |
| Forged or malformed certificate | Invented `PROVED` status, wrong core counts, stale hashes | `formal::verify_certificate` requires schema, English metadata, core counts matching current `core/src/lib.rt`, `core_build_exit_code: 0` and recomputed SHA-256/bytes of every listed evidence/source file | A forged certificate with internally consistent hashes is not distinguishable without an external anchor; contents describe auditable evidence, not a signature |
| Compromised toolchain or cache | Altered Rattle compiler or Bazel cache | External Rattle commit and build logs recorded; local build; `CCACHE_DISABLE=1`; sandbox kept enabled | Build-environment attacker not detected; bit-for-bit reproducibility not demonstrated |
| Excessive privileges | Requesting root to read sensors | Observer runs as the invoking user (`euid`/`is_root` recorded), read-only, no privilege escalation, launcher/installer/test engine never use sudo | Root-only sources remain missing/unavailable, not fatal |
| Same-user local attacker | Modifying input files, environment, `bazel-bin`, store files | Validation, manifest hashes, audit chain verification, launcher session token verification before signalling | No IPC authentication, no process hardening against same user; rewriting the whole audit chain/store is not detected relative to itself |
| Lying kernel, drivers, sensors or firmware | `/proc/meminfo` or `/sys` reports false values | `OBSERVED`/`DERIVED` labels, plausibility validation, source notes | Not detectable: physical authenticity is `UNVERIFIED` |
| Resource exhaustion / workload abuse | Huge iteration counts or sizes, long loops, excessive concurrency | CPU loop capped at 50,000,000 iterations, memory/storage > 64 MiB requires explicit `--intensive`/`--allow-intensive`, storage uses a dedicated temporary file removed before return, network restricted to loopback UDP, bounded sample counts | An authorized workload can still affect scheduling, temperature and measurements; no isolation |
| Undesired workload writes or network | Writing system files or contacting remote hosts | Storage workload only touches a private temp file; network workload only sends UDP to loopback `127.0.0.1`; no subprocess or shell command execution | OS/runtime bug could still have unintended effects |
| Real fault injection | Network/disk/kernel faults | Not implemented. Eight deterministic scenarios operate only on abstract Twin values with `simulated_only: true`, `host_effects: none`, `no_real_fault_injected: true` | Future real injection would require sandboxing, limits, explicit confirmation and dedicated tests |
| Data leakage | Sending metrics externally, logging secrets | No outbound network; no telemetry upload; observer does not collect raw hostname/MAC/serial; logs/evidence sanitize personal paths and identifiers | Local data can still reveal hardware details; review before sharing bundles/stores |
| Path traversal / symlink in bundle verification | `../`, symlink to outside file, extra or duplicate entry | Manifest verification enforces safe relative paths, rejects symlinks/duplicates/missing files and recomputes hashes/root | Local filesystem TOCTOU races between check and read |
| Store/session tampering | Overwriting records, editing sealed sessions, corrupting/removing/staling the audit head | Immutable JSON records, insert refuses existing IDs, advisory locks (`records.lock`, `audit.lock`) for cooperating writers, atomic synced JSON writes with unique temp names, audit hash chain with missing/corrupt/stale head detection, empty-store genesis check, filename/sequence validation, entry rollback on head-save failure, sealed session writes rejected, explicit lifecycle rewrites audited | Local store is unencrypted and unsigned; advisory locks are not a security boundary; same-user attacker rewriting the whole chain is not detected |
| Correlation presented as causation | Hypothesis without experiment | Causal module labels outputs `DERIVED`/`SPECULATIVE` with `causal_claim: not_established` and `causal_interpretation: none` | A reader can ignore labels; the software cannot prevent that |
| Misinterpretation of proof claims | Declaring `PROVED` for the application or Twin | Certificate/registry restrict `PROVED` to enumerated core contracts; application modules are `TESTED`; registry never promotes modules automatically | A reader can misread the perimeter; docs, terminal output and reports repeat the scope |

## 4. Trust zones

| Zone | Trust | Notes |
|---|---|---|
| Verified core `lattice_core` | Limited to 12 contract functions accepted by Rattle/AnTT | Pure total functions with no I/O; AnTT specs and proof tactics are part of the trusted base. `PROVED` requires a consistent certificate and passing `//core:lattice_core` build. |
| Rattle application (`app/src/*.rt`: Observer, workloads, Twin, experiments, faults, formal registry, storage, integrity, causal, reports, config, CLI, TUI) | Not formally proved; `TESTED` | Rattle safety/typing verdict plus 54 tests in `//app:lattice_app_test`; storage locking/atomic writes/audit-head tests, formal canonical-vs-raw hash test and observer privacy/provenance test included; assumptions declared; no whole-program proof. |
| POSIX shell layer (`bin/lattice`, `scripts/*.sh`) | Not formally proved; tested by execution | Lifecycle/build/test orchestration only; no application logic; no Python. |
| Kernel, drivers, sensors, firmware | Untrusted / outside perimeter | LATTICE validates format and plausibility, not coherent lies. |
| Input/output files and local store | Untrusted until validated/hashed | Manifests and audit chain detect modification relative to themselves; no external signature. |
| Bazel/Rattle/AnTT toolchain and cache | Trusted base | Commit identifiers and logs recorded, not cryptographically attested. |
| Local operator | Trusted to execute code | Can read/modify any file in their account and run terminal commands. |

## 5. Integrity, authenticity, truth and causality

- **Integrity:** artifact bytes match manifest size/SHA-256 and Merkle root; the hash-chained audit log detects modification, reordering or gaps relative to the local chain. This is what `lattice security verify`, `lattice security audit` and `app/src/integrity.rt`/`storage.rt` check.
- **Authenticity:** origin attributable to a subject. LATTICE 0.3.0 does **not** establish it: there are no signatures, keys or external trusted roots.
- **Truth:** value correctly describes physical reality. LATTICE **does not** establish it: sensors/drivers/firmware/kernel can return coherent false values. The Digital Twin outputs `SIMULATED`, never measurements; physical validity is `UNVERIFIED`.
- **Causality:** causal analysis is descriptive (`DERIVED`); hypotheses are `SPECULATIVE` with `causal_claim: not_established`.

## 6. Operational security

- No root execution; `euid` and `is_root` are recorded in observations.
- No modifications to kernel, firmware, BIOS/UEFI, drivers, voltages, frequencies or system configuration.
- No real fault injection and no destructive stress tests: workloads are in-process, bounded, interruptible, require explicit intensive authorization above 64 MiB (or via flag), use only a private temporary file for storage, restrict network to loopback UDP, and report GPU as `unavailable`.
- Writes are restricted to new/empty demo/test output directories, the Rattle-native store under the XDG data root, private temporary files for storage workloads, explicit CLI output paths, and the user's Desktop report from the test engine. Existing non-empty demo directories are refused.
- CPU workloads can momentarily raise power draw and temperature and are affected by other processes; they are not representative of all applications.
- The terminal application opens no network listener; there is no HTTP server, WebSocket, GUI or browser interface in this release.
- Launcher/installer/test engine use per-user XDG runtime/config/data/state paths; the launcher stops only its own PID/token-verified session and never uses broad `pkill` or sudo.
- Logs, bundles and the store may contain CPU model, kernel version, storage/network interface metadata and metrics: local data. Do not share bundles or the store without reviewing their contents. Raw hostnames, MAC addresses, serials and clear-text hardware UUIDs are not collected; `system_id` is a truncated pseudonym, not anonymization.

## 7. Release checklist

- [ ] Review Rattle/AnTT commit, license and threat model; keep external checkout unmodified.
- [ ] Build `//core:lattice_core` and run `//core:lattice_core_test` fresh, build/run `//app:lattice_rattle` and `//app:lattice_app_test` fresh with `--override_module=rattle=...`, `CCACHE_DISABLE=1` and sandbox enabled; record logs in English evidence.
- [ ] Run `lattice formal verify`, `lattice doctor`, `lattice security overview`; regenerate certificate/evidence from genuine runs after any change.
- [ ] Run a fresh demo into a new directory and verify its manifest with `lattice security verify`.
- [ ] Confirm root sealed historical bundles under `reports/` are byte-for-byte unchanged, documented as historical, local-only and excluded from publication by `/reports/` (never tracked or published).
- [ ] Confirm `formal verify` reports distinct canonical-document and raw-file SHA-256 values and does not claim signature/authenticity; evidence/certificate generated with POSIX shell + `/usr/bin/jq` + Rattle only.
- [ ] Validate JSON schemas where applicable and update `PROJECT_STATUS.md`, `CHANGELOG.md`, `VERIFICATION.md`, `AUDIT_MATRIX.md`.
- [ ] Confirm no elevated privileges, no writes outside dedicated directories, no arbitrary shell commands, no outbound network calls and no Python reintroduced.
- [ ] Do not use "secure" or "formally verified" without perimeter and logs; do not claim the upstream Rattle full suite is green if it is not.
