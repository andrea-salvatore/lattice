# Rattle and AnTT Notes (Agent Reference)

Full assessment: `docs/RATTLE_FEASIBILITY.md`.

## External toolchain

- Rattle/AnTT is an external research-preview Bazel module resolved with `--override_module=rattle=/path/to/rattle/rattle`; it is not bundled in this repository. Verified checkout commit: `3237c1496bb7566637d2bacf51c67d8c984d4e56`.
- Rattle/AnTT are not security-audited; they are part of the trusted base for proofs/builds.
- Bazel 9.4.0 verified. On Fedora 45 inside the Bazel sandbox, `ccache` fails with a read-only filesystem error; use `CCACHE_DISABLE=1` and `--action_env=CCACHE_DISABLE=1` while keeping the sandbox enabled (never add `--no-sandbox`/`spawn_strategy=local`).

## Capabilities used

- `#![dialect(Rust)]` application modules compiled with `rattle_library`, `rattle_binary`, `rattle_test`; safety/typing verdict + tests (not functional proof). Supported: modules, structs/enums, collections, `Option`/`Result`, formatting, string methods, integer/float arithmetic, `std::fs`, `std::env`, `std::io`, `std::time`, `std::thread`, `std::net` UDP/TCP, limited `std::os::linux::{clock_gettime,exit_group}`.
- `#![targets("x86_64-linux")]` verified core with `#[total]`, `requires`/`ensures` contracts, AnTT specs in `core/specs/Lib.antt` and proof tactics in `core/proofs/Lib.antt`; `//core:lattice_core` runs the proof checker.

## Gaps and responses

- **No process spawn / kill / `prctl(PR_SET_PDEATHSIG)`** in tested std surface: minimal POSIX shell launcher handles build/process lifecycle and PID/token-verified stop; Rattle binary is single-process.
- **No ready SHA-256/JSON modules** in tested std: implement FIPS 180-4 SHA-256 (`sha256.rt`) and deterministic JSON parser/serializer (`json.rt`) in Rattle, tested.
- **No SQLite/DB driver needed**: Rattle-native `lattice.storage.v4` structured JSON records + hash-chained audit.
- **No GUI bindings; second GUI language forbidden**: complete terminal CLI/TUI; no GTK/WebKit/HTTP Workbench.
- **GPU driver tools / perf counters** would require spawning external processes or privileged interfaces: not implemented; GPU explicit `unavailable`.
- **Real fault injection** unsafe/unavailable: simulated-only model on abstract Twin values.
- **AnTT proof scope**: feasible for bounded pure integer/table contracts; current perimeter = 12 core contract functions / 17 `ensures`. I/O, parsing, storage, CLI/TUI, reports, model validity and causality are outside proof perimeter and must never be marked `PROVED`.

## Verification rules

- `PROVED` requires certificate consistency (`formal::verify_certificate`): schema, core counts matching `core/src/lib.rt`, `core_build_exit_code: 0`, and SHA-256/bytes of every listed evidence/source file. Verification reports `certificate_hash_kind: canonical-document-sha256`, `certificate_hash_sha256` (canonical JSON document) and `certificate_file_sha256` (raw file bytes) separately; neither is a signature and verification does not re-run the proof checker. Evidence/certificate regeneration uses POSIX shell + `/usr/bin/jq` + Rattle only (no Python).
- Fresh test commands use `--nocache_test_results`; evidence must record whether steps were fresh or cached.
- Upstream Rattle `//...` full suite is not green at the recorded checkout: the final run exited 1 after 2,077,323 ms with 4,086 tests passed and 6 FFI test targets failing to build in the external checkout. The six targets are four `//tests/ffi/callbacks` targets (`callbacks_test`, `callbacks.baseline_test`, `callbacks.o3_test`, `callbacks.o3_crates_test`) failing because `tests/ffi/callbacks/callers.c` declares `void call_once(void *)` conflicting with glibc `void call_once(once_flag *, void (*)(void))`, and two `//tests/ffi/images` static targets (`static_test`, `static_movable_test`) failing CppLink with missing `-lc`, `-lstdc++` and `-lm`. LATTICE has no FFI/foreign usage. Do not patch the external checkout or claim it green; report the real status separately from LATTICE targets.
- Preserve root historical sealed `reports/` byte-for-byte; it is local-only, excluded from publication by root-anchored `/reports/`, and never tracked or published.
