# Claude Agent Notes — LATTICE

Follow `AGENTS.md` in this directory and the root `README.md` / `docs/` as authoritative project documentation.

Key points for this repository (0.3.0):

- Rattle-only application under `app/src/`; verified pure core under `core/`; minimal POSIX shell lifecycle/build/test only (`bin/lattice`, `scripts/*.sh`). No Python, SQLite, HTTP Workbench, GUI or second implementation.
- Terminal application only: 12 Workbench areas via CLI subcommands and interactive TUI.
- Keep epistemic classes distinct (`PROVED` only for enumerated core contracts with consistent certificate; application `TESTED`; assumptions/unverified/failed honest). Never claim whole-program proof, causality, authenticity or general Twin accuracy.
- Preserve root `reports/` byte-for-byte (historical Italian sealed bundles); it is local-only, excluded from publication by root-anchored `/reports/`, and never tracked or published. New docs/evidence/reports must be English and sanitized of personal paths/identifiers. Observer redacts hostname and machine-id contributes only to the SHA-256 `system_id` pseudonym.
- Never hand-edit hashes/certificates; regenerate evidence from genuine fresh builds/tests/demo using POSIX shell + `/usr/bin/jq` + Rattle only (no Python). Certificate verification reports canonical-document SHA-256 and raw-file SHA-256 separately; neither is a signature and verification does not re-run the proof checker.
- Storage uses advisory locks (`records.lock`, `audit.lock`) for cooperating writers, atomic synced JSON writes, and audit head validation; keep these boundaries honest (no transactions/encryption/signatures/retention, locks are not multi-user security). Launcher help falls back to usage without toolchain/binary; test engine sanitizes with unresolved root and reports `NOT EXECUTED` prerequisites as overall `BLOCKED`.
- Safe commands: `bin/lattice doctor`, `bin/lattice formal verify`, `bin/lattice security overview`, `bin/lattice test`, `bin/lattice test --full`, direct Bazel with `--override_module=rattle=<path> --action_env=CCACHE_DISABLE=1` and sandbox enabled.
- No Git repository; do not commit/push/publish or modify external Rattle checkout without explicit authorization. Report upstream Rattle `//...` honestly (final external run exit 1, 2,077,323 ms, 4,086 passed, 6 FFI targets failed to build: four `callbacks` with a `call_once` glibc conflict and two static `images` missing `-lc`/`-lstdc++`/`-lm`; LATTICE has no FFI usage).
