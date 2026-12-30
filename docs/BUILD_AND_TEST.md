# Building, Testing and Diagnostics

Target environment: Fedora Linux 45 Workstation x86_64 with POSIX `/bin/sh`, coreutils, `find`, `sed`, `awk`, Bazel 9.4.0 and an external Rattle/AnTT MODULE checkout. No Python is required for build, tests, launcher, demo or installer. Evidence/certificate regeneration uses POSIX shell + `/usr/bin/jq` + Rattle only (no Python). No sudo/global package installs are used.

## 1. Prerequisites

- Readable `/proc` and `/sys`; ordinary user privileges.
- Bazel (verified with 9.4.0) on `PATH` or `LATTICE_BAZEL=/path/to/bazel`.
- Rattle checkout containing `MODULE.bazel` at the recorded commit `3237c1496bb7566637d2bacf51c67d8c984d4e56`. Discovery order: `LATTICE_RATTLE_MODULE`, `RATTLE_MODULE`, `RATTLE_DIR`, `~/rattle/rattle`, `~/rattle`, or launcher `--override_module=rattle=<path>`.
- `systemd-run --user` (optional) for resource-scoped verification; fallback is reported honestly.
- `xdg-user-dir` (optional) for Desktop report location; fallbacks are used.

`MODULE.bazel` declares `bazel_dep(name = "rattle", version = "0.0.0")` and no machine-specific paths. Supply `--override_module=rattle=/path/to/rattle/rattle` at invocation time.

## 2. Direct Bazel commands

```bash
# Core proof check / build (Rattle/AnTT)
CCACHE_DISABLE=1 bazel build //core:lattice_core \
  --override_module=rattle=/path/to/rattle/rattle \
  --action_env=CCACHE_DISABLE=1

# Core fresh tests
CCACHE_DISABLE=1 bazel test //core:lattice_core_test --test_output=summary \
  --nocache_test_results \
  --override_module=rattle=/path/to/rattle/rattle \
  --action_env=CCACHE_DISABLE=1

# Application binary
CCACHE_DISABLE=1 bazel build //app:lattice_rattle \
  --override_module=rattle=/path/to/rattle/rattle \
  --action_env=CCACHE_DISABLE=1

# Application fresh tests
CCACHE_DISABLE=1 bazel test //app:lattice_app_test --test_output=summary \
  --nocache_test_results \
  --override_module=rattle=/path/to/rattle/rattle \
  --action_env=CCACHE_DISABLE=1
```

`CCACHE_DISABLE=1` and `--action_env=CCACHE_DISABLE=1` avoid ccache failures inside the Bazel sandbox. Keep the Bazel sandbox enabled; do not add `--spawn_strategy=local` or `--no-sandbox`. Do not use `bazel clean --expunge` without an explicit reason.

Binary path: `bazel-bin/app/lattice_rattle`. Useful direct invocations:

```bash
bazel-bin/app/lattice_rattle --help
bazel-bin/app/lattice_rattle doctor
bazel-bin/app/lattice_rattle demo --out-dir /tmp/lattice-demo-$(date +%s)
```

When invoking the binary directly, set `LATTICE_ROOT=/path/to/Lattice` (or run inside the project) so relative project files (`core/src/lib.rt`, certificate, `reports/`) resolve. The unified launcher sets `LATTICE_ROOT`, `LATTICE_BINARY`, `LATTICE_BAZEL` and `LATTICE_RATTLE_MODULE` automatically.

## 3. Unified launcher

```bash
./bin/lattice --version
./bin/lattice doctor
./bin/lattice doctor --json
./bin/lattice --help
./bin/lattice install          # or scripts/install_launcher.sh
```

The launcher rebuilds the Rattle binary when missing or older than `app/src`, `core/src`, `app/BUILD.bazel`, `core/BUILD.bazel` or `MODULE.bazel`. Force with `LATTICE_REBUILD=1`. Build logs go to XDG state `lattice/logs/build.log`; lifecycle events to `launcher.log`. `-h`/`--help`/`help` prints current binary help if an already-built current binary exists and otherwise prints launcher usage without building or requiring Bazel/Rattle; `--version` and application commands ensure the binary.

## 4. Shared Fedora 45 verification engine

`scripts/lattice_test_completo.sh` is the single engine used by `lattice test`, `lattice test --full` and direct invocation. It is executable from any working directory, copyable standalone to `~/lattice_test_completo.sh`, and contains no application logic or Python.

```bash
# Default: LATTICE-only, upstream Rattle //... reported SKIPPED
SOLO_LATTICE=1 JOBS=2 ./scripts/lattice_test_completo.sh

# Fresh tests, copied standalone
cp scripts/lattice_test_completo.sh ~/lattice_test_completo.sh
FRESH=1 JOBS=2 ~/lattice_test_completo.sh

# Full mode: LATTICE checks + separate external upstream Rattle //...
./scripts/lattice_test_completo.sh --full
lattice test
lattice test --full
lattice test --fresh
```

Options and environment:

| Setting | Meaning |
|---|---|
| `--full`, `SOLO_LATTICE=0` | Run LATTICE checks and separately run upstream Rattle `//...` in the external checkout |
| default / `SOLO_LATTICE=1` / `--lattice-only` | LATTICE targets only; upstream `//...` recorded `SKIPPED` |
| `--fresh`, `FRESH=1` | Pass `--nocache_test_results` to Bazel test invocations |
| `--no-scope`, `NO_SCOPE=1` | Skip systemd user scope; report limits fallback honestly |
| `JOBS=N` | Explicit Bazel jobs; default is RAM-proportional (~1 job per 4 GiB capped by logical CPUs, using `getconf _NPROCESSORS_ONLN`) |
| `LATTICE_ROOT` | Project root override; otherwise resolved from script location, CWD, installed `lattice`, or bounded HOME search for a copied script |
| `LATTICE_BAZEL`, `LATTICE_RATTLE_MODULE`/`RATTLE_MODULE`/`RATTLE_DIR` | Tool overrides |
| `LATTICE_TEST_ROOT`, `LATTICE_TEST_BAZEL`, `LATTICE_TEST_RATTLE` | Engine-specific overrides (also set internally during systemd scope re-exec); they take precedence over the generic variables above |

### Resource limits

When a systemd user manager is available, the engine probes and re-executes itself once inside `systemd-run --user --scope --quiet --nice=10 -p CPUQuota=90% -p MemoryHigh=<80% RAM bytes> -p MemoryMax=<90% RAM bytes> -p IOWeight=50`. The explicit `JOBS` value is preserved across re-exec. If `systemd-run`, the user manager or scope properties are unavailable, the engine continues without scope limits and states the fallback reason. It never uses sudo. It never invokes `bazel clean --expunge`.

### Checks and status vocabulary

The report records each check with ID, category, command, exit code, duration, error output and `PASSED`, `FAILED`, `BLOCKED`, `SKIPPED` or `NOT EXECUTED`. Checks include:

- preflight project files, Bazel availability, Rattle checkout;
- `//core:lattice_core` proof-checking build;
- `//core:lattice_core_test`;
- `//app:lattice_rattle` build;
- `//app:lattice_app_test`;
- smoke: binary version, `doctor`, bounded demo + `security verify`;
- in full mode only: external upstream Rattle `//...` suite.

The engine distinguishes cached from fresh execution per check (Bazel cache-hit markers versus `Executed N`/output), keeps LATTICE targets separate from upstream Rattle, and computes an overall summary (exit 1 on any `FAILED`, `BLOCKED` or `NOT EXECUTED`; any `NOT EXECUTED` prerequisite yields overall `BLOCKED` rather than `INCOMPLETE`; skipped upstream does not fail LATTICE-only mode). Sanitization helpers tolerate an unresolved project root.

### Report output

An English Markdown report is written as `lattice_test_report_<UTC>.md` on the user's Desktop resolved through `xdg-user-dir DESKTOP`, `~/.config/user-dirs.dirs`, `~/Desktop`, `~/desktop`, or created `~/Desktop`; if Desktop is unavailable, it falls back to `${XDG_STATE_HOME:-~/.local/state}/lattice/reports`. A copy is preserved under `${XDG_STATE_HOME:-~/.local/state}/lattice/logs/test-reports/`. The report includes sanitized OS/kernel/CPU/RAM/Bazel/Rattle/Python-usage/JOBS/resource-limit facts, each command and output, exit code, duration, cached/fresh classification, skipped/not-executed checks and final summary with `PASSED`/`FAILED`/`BLOCKED`/`SKIPPED`/`NOT EXECUTED`. Paths are sanitized to `<PROJECT_ROOT>`, `<RATTLE_MODULE>`, `<HOME>` and the report omits usernames, hostnames, MAC addresses, UUIDs and serials.

## 5. Diagnostics

```bash
./bin/lattice doctor            # text checks
./bin/lattice doctor --json     # machine-readable lattice.doctor.v1
lattice overview               # live host + storage + audit + certificate summary
lattice formal inventory       # property registry
lattice formal verify          # certificate schema/core counts/hashed files; canonical-document vs raw-file SHA-256
lattice security overview      # storage, audit, certificate, core source hash
lattice security audit         # verify hash-chained audit entries
lattice security storage       # storage report/counts
```

`doctor` checks required files (core, proofs, app, launcher, test engine, certificate), Bazel/Rattle/binary resolution provided by the launcher, observer capture validation, storage init/audit, certificate verification, config validity and terminal-only status. Exit code 0 when no failures; warnings do not fail.

Logs: launcher at `$XDG_STATE_HOME/lattice/logs/launcher.log` (default `~/.local/state/lattice/logs/`), build at `build.log`, active session log in the same directory, runtime session at `$XDG_RUNTIME_DIR/lattice/session` (fallback `/tmp/lattice-runtime-<uid>`).

## 6. Upstream Rattle full suite

In `--full` mode the engine runs `bazel test //...` in the external Rattle checkout with the same `JOBS`, `CCACHE_DISABLE=1`, sandbox and fresh flag. At the recorded checkout the suite is not green: the final run exited 1 after 2,077,323 ms, with 4,086 tests passing and 6 FFI test targets failing to build in the external checkout. The six failing targets are four `//tests/ffi/callbacks` targets (`callbacks_test`, `callbacks.baseline_test`, `callbacks.o3_test`, `callbacks.o3_crates_test`), failing to compile `tests/ffi/callbacks/callers.c` because `void call_once(void *)` conflicts with glibc `void call_once(once_flag *, void (*)(void))`, and two `//tests/ffi/images` static targets (`static_test`, `static_movable_test`), failing CppLink because `/usr/bin/ld.bfd` cannot find `-lc`, `-lstdc++` and `-lm`. LATTICE has no FFI/foreign usage and reports the real exit code/status without hiding the failures or claiming upstream `//...` green. The external checkout is not modified.

## 7. Troubleshooting

- **Bazel/Rattle missing:** install Bazel, set `LATTICE_BAZEL`, and point `RATTLE_MODULE`/`LATTICE_RATTLE_MODULE` to the Rattle MODULE directory (contains `MODULE.bazel`).
- **ccache failure in sandbox:** ensure `CCACHE_DISABLE=1` and `--action_env=CCACHE_DISABLE=1`; the launcher and test engine already set both.
- **Doctor certificate failure:** regenerate evidence/certificate after any core source, schema/README, launcher/script or listed evidence change using POSIX shell + `/usr/bin/jq` + Rattle only; never hand-edit hashes. `formal verify` reports `certificate_hash_sha256` (canonical-document-sha256) and `certificate_file_sha256` (raw file bytes) separately; neither is a signature and the proof checker is not re-run by verification.
- **Scope fallback:** check `systemctl --user is-system-running` and systemd cgroup delegation; use `--no-scope` to run explicitly without limits and record the fallback.
- **Desktop report missing:** look under `~/.local/state/lattice/reports` and `~/.local/state/lattice/logs/test-reports`.
