# LATTICE Security and Trust (Agent Reference)

Full documents: `docs/SECURITY_AND_TRUST.md`, `docs/THREAT_MODEL.md`, `docs/ENGINEERING_STANDARDS.md`.

## Trust boundary

- **Verified core `lattice_core`:** `PROVED` limited to 12 enumerated pure Rattle/AnTT contracts (17 `ensures`/13 `requires`); requires consistent certificate and passing `//core:lattice_core` build. Bounds are engineering plausibility limits, not physical guarantees.
- **Rattle app (`app/src/*.rt`):** `TESTED` (54 tests), Rattle safety verdict; not formally proved. Tests cover atomic JSON saves, storage advisory locks/audit head validation/concurrent appends, certificate canonical-document vs raw-file SHA-256 distinction and observer privacy/provenance fields.
- **POSIX shell (`bin/lattice`, `scripts/*.sh`):** lifecycle/build/test only, tested by execution, no application logic, no Python.
- **Kernel/drivers/sensors/firmware:** untrusted; authenticity/physical truth `UNVERIFIED`.
- **Toolchain Bazel/Rattle/AnTT/cache:** trusted base, commit/logs recorded, not cryptographically attested. External checkout not modified.
- **Workspace:** not a Git repository; no commits/remotes; no history rewrite or publication without authorization.

## Operational rules

- Read-only observation; no sudo/global installs/privileged daemon; no firmware/kernel/driver/voltage/frequency writes.
- Bounded in-process workloads; explicit `--intensive`/`--allow-intensive` >64 MiB memory/storage; private temp file for storage; loopback UDP only; GPU `unavailable`; no outbound network/subprocess calls.
- Fault injection simulated only (`simulated_only: true`, `host_effects: none`); unknown scenario rejected.
- No GUI/HTTP/WebSocket/SQLite/Python runtime in 0.3.0.
- Launcher session isolation: random token in `LATTICE_SESSION_TOKEN`, verified in `/proc/<pid>/environ` and cmdline before signalling; wrapper traps INT/TERM/HUP/EXIT; stop TERM then re-verified KILL; no `pkill`/sudo; XDG runtime/config/data/state paths; logs preserved. `-h`/`--help`/`help` uses a current already-built binary or launcher usage fallback without building or requiring the toolchain/binary.
- Storage: advisory `records.lock`/`audit.lock` coordinate cooperating writers only (not multi-user security); JSON writes use unique `{path}.tmp.{pid}.{monotonic_ns}` names, `sync_all()` and atomic rename with cleanup; audit verification rejects missing/corrupt/stale/mismatched heads, validates empty-store genesis and filename/sequence consistency, and rolls back an appended entry if head saving fails; no transactions, encryption, signatures or retention.
- Installer per-user: legacy backup, symlink `~/.local/bin/lattice`, clean `lattice.config.v1`, terminal desktop entry; no sudo/Python.

## Integrity, authenticity, truth, causality

- Integrity: Rattle SHA-256, canonical JSON, domain-separated Merkle tree, manifests, bundle verification (missing/extra/modified/duplicate/symlink/path escape), hash-chained audit log. Tamper-evident relative to stored evidence; not authenticated.
- Authenticity: not demonstrated (no signatures/trusted root).
- Physical truth: not demonstrated.
- Causality: causal analysis is descriptive only; hypotheses `SPECULATIVE`, `causal_claim: not_established`.

## Evidence/privacy/hygiene

- Observer does not collect raw hostname/MAC/serial/clear-text hardware UUID; hostname is redacted, machine-id contributes only to the SHA-256 `system_id` pseudonym, and read-only provenance fields (`sources.read_only`, `adapter.mode`, `epistemic_class`, UTC capture time) are explicit and tested.
- New evidence/reports English only; sanitize paths to `<PROJECT_ROOT>`/`<RATTLE_MODULE>`/`<HOME>` and omit usernames/hostnames/MACs/UUIDs/serials/tokens/secrets.
- Never hand-edit hashes; regenerate evidence/certificate from genuine final fresh runs using POSIX shell + `/usr/bin/jq` + Rattle only (no Python). Certificate verification reports canonical-document SHA-256 (`certificate_hash_sha256`, kind `canonical-document-sha256`) and raw-file SHA-256 (`certificate_file_sha256`) separately; neither is a signature and verification does not re-run the proof checker.
- Preserve root `reports/` and historical sealed bundles byte-for-byte (original language/historical); verify against baseline checksums (71 files). Root `reports/` is local-only, excluded from publication by root-anchored `/reports/` in `.gitignore`, and never tracked or published.
- Keep `.env.example` placeholders only; never auto-load `.env`; `.gitignore` targeted (preserves evidence logs/inventories, schemas, `MODULE.bazel.lock`, templates and certificate; excludes root `/reports/`; nested `reports/` not ignored; not broad on `*.jsonl`/`*.csv`/`*.bin`/`/config.json`/`*.pem`); scan secrets without printing values or rewriting history.
- Upstream Rattle `//...` suite is not green at the recorded checkout: final run exit 1 after 2,077,323 ms, 4,086 tests passed, 6 FFI targets failed to build (four `callbacks` targets due to `call_once` conflicting with glibc, two static `images` targets missing `-lc`/`-lstdc++`/`-lm`); LATTICE has no FFI usage, checkout unmodified, reported honestly.
