# Rattle and AnTT Feasibility Assessment

Assessment of the external Rattle/AnTT checkout used by LATTICE 0.3.0 (commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`, research preview). Rattle and AnTT are not bundled in this repository and are supplied through Bazel `--override_module=rattle=<path>`.

## 1. Observed Rattle capabilities used

- **Rust-dialect application crate (`#![dialect(Rust)]`):** compiles application modules and binary through `rattle_library`, `rattle_binary`, `rattle_test`; produces safety/typing verdict; supports modules, structs, enums, `Vec`, `BTreeMap`, `Option`/`Result`, `matches!`, format widths/alignment, string methods, `i128`/`u128` arithmetic, loops, float operations for correlation, `std::fs`, `std::env`, `std::io` stdin/stdout, `std::time`, `std::thread`, `std::net` UDP/TCP sockets and limited `std::os::linux` (`clock_gettime`, `exit_group`).
- **Verified core (`#![targets("x86_64-linux")]`):** pure Rattle functions with `#[total]`, `requires`/`ensures` contracts, external AnTT specifications (`core/specs/Lib.antt`) and proof tactics (`core/proofs/Lib.antt`); Bazel build runs the proof checker and emits theorem/typing outputs.
- **Bazel integration:** external MODULE resolved via `--override_module`; `CCACHE_DISABLE=1`/`--action_env=CCACHE_DISABLE=1` required in sandboxed actions on the verified host.

## 2. Gaps that shaped the architecture

| Needed capability | Rattle status observed | LATTICE response |
|---|---|---|
| Spawn child processes, redirect signals, `kill`, `prctl(PR_SET_PDEATHSIG)` | Not exposed by the tested Rattle std surface | Minimal POSIX shell launcher owns build/process lifecycle; no Python. Rattle binary is single process. |
| Process CPU/monotonic clocks | `std::os::linux::clock_gettime` available | Implemented in `time.rt` for workload timing. |
| SHA-256 and JSON | No ready SHA-256/JSON modules in tested `std` surface | Implemented pure Rattle SHA-256/FIPS vectors (`sha256.rt`) and deterministic JSON parser/serializer (`json.rt`). |
| Structured database | No SQLite/Rattle DB driver needed or used | Rattle-native `lattice.storage.v4` immutable JSON records + hash-chained audit log + advisory locks/atomic synced writes/audit head validation. |
| GUI toolkit | No Rattle GUI binding; another GUI language forbidden | Complete terminal TUI + CLI; no GUI, HTTP Workbench or GTK/WebKit. |
| External GPU driver tools / perf counters | Would require spawning external processes | Not implemented; GPU explicit `unavailable`, metrics limited to readable `/proc` and `/sys`. |
| System-wide fault injection | Kernel/device interfaces not exposed and unsafe | Simulated-only fault lab on abstract Twin values (`host_effects: none`). |
| Full OS package/system integration | Out of scope for Rattle std | Launcher/installer shell scripts use only XDG per-user paths; no sudo. |

## 3. Shell boundary justification

The POSIX shell layer (`bin/lattice`, `scripts/lattice_test_completo.sh`, `scripts/install_launcher.sh`) exists strictly because Rattle lacks process-control/build-orchestration APIs needed for:

1. Project-root resolution and dependency/Bazel validation.
2. Building the Rattle binary via Bazel when missing/stale.
3. Starting the Rattle TUI, saving foreground stdin on fd 3, registering a PID+random-token session, trapping signals and cleaning up children.
4. Re-verifying `/proc/<pid>/environ` and cmdline before stopping only this project's process.
5. Re-executing the test engine inside a `systemd-run --user --scope` for CPU/memory/nice/I/O-weight limits.
6. Installing a per-user symlink, config migration and terminal desktop entry.

No application behavior is implemented in shell; all data, algorithms, storage, reports, CLI and TUI are in Rattle. Python is not used anywhere.

## 4. AnTT feasibility and proof perimeter

- Pure bounded integer/table functions with clear mathematical specs are feasible to prove with the automatic tactic on this checkout; LATTICE proves 12 metric/arithmetic contract functions (17 `ensures`).
- Large I/O/parsing/storage/CLI/TUI workflows are not realistically provable with the current AnTT surface and are intentionally outside the proof perimeter; they rely on Rattle's safety/typing verdict plus tests.
- `PROVED` claims depend on the current certificate matching core source counts and a passing `//core:lattice_core` build; Rattle/AnTT themselves are trusted base (research preview, not security-audited). Certificate verification reports canonical-document SHA-256 (`certificate_hash_sha256`) and raw-file SHA-256 (`certificate_file_sha256`) separately; neither is a signature and verification does not re-run the proof checker. Evidence/certificate generation uses POSIX shell + `/usr/bin/jq` + Rattle only (no Python).

## 5. Upstream test-suite status

The external Rattle checkout's full `//...` suite is not green at the recorded commit: in the final `lattice test --full` run it exited 1 after 2,077,323 ms, with 4,086 tests passing and 6 FFI test targets failing to build in the external checkout. The six failing targets are four `//tests/ffi/callbacks` targets (`callbacks_test`, `callbacks.baseline_test`, `callbacks.o3_test`, `callbacks.o3_crates_test`), which fail compiling `tests/ffi/callbacks/callers.c` because `void call_once(void *)` conflicts with glibc `void call_once(once_flag *, void (*)(void))`, and two `//tests/ffi/images` static targets (`static_test`, `static_movable_test`), which fail CppLink because `/usr/bin/ld.bfd` cannot find static `-lc`, `-lstdc++` and `-lm`. LATTICE has no FFI/foreign usage; it does not modify the external checkout, does not hide the failure, and separates upstream `//...` from LATTICE targets in `lattice test --full`. This remains an unresolved upstream toolchain issue, reported honestly.
