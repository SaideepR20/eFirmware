# eFirmware: Error handling

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

## Error model and codes

Library functions return `int` status codes defined in [`include/efw/efw_types.h`](../../include/efw/efw_types.h). The numbering is "identical to eos_types.h" in eBoot, so "a status may cross the eFirmware/eBoot boundary unchanged" (header comment). `efw_status_str()` in [`src/efw_image.c`](../../src/efw_image.c) returns a static name for each code (`"OK"`, `"ERR_INVALID"`, ...) and `"ERR_UNKNOWN"` for anything else.

| Code | Value | Returned by the library today |
| --- | --- | --- |
| `EFW_OK` | 0 | All functions on success |
| `EFW_ERR_INVALID` | -2 | NULL arguments; NULL payload with non-zero length; `efw_image_build()` with a payload longer than `0xFFFFFFFF` bytes; header size other than 156; `sig_len` above 64; NULL or zero-length signature |
| `EFW_ERR_CRC` | -3 | `efw_image_verify()` on a SHA-256 mismatch (the name is shared with eBoot; the check is SHA-256, not CRC) |
| `EFW_ERR_NO_IMAGE` | -5 | `efw_image_parse()` on a short buffer or wrong magic; `efw_image_verify()` on a payload length that differs from `image_size` |
| `EFW_ERR_VERSION` | -10 | `efw_image_parse()` on a header version other than 1 |
| `EFW_ERR_FULL` | -11 | `efw_image_attach_signature()` with more than 64 bytes |
| Other codes (-1, -4, -6 to -9, -12 to -18) | | Defined for wire compatibility with eBoot; not returned by any function in [`src/`](../../src) |

Check order matters for which code a caller sees: `efw_image_parse()` runs its checks in a fixed order and stops at the first failure, so a short buffer is reported before a version mismatch (COMPONENT-DESIGN, S4 diagram). `efw_image_verify()` tests length before digest, so a truncated or padded payload is reported as `EFW_ERR_NO_IMAGE`, not `EFW_ERR_CRC` ([`tests/test_image.c`](../../tests/test_image.c), "a truncated or padded payload is a length mismatch").

The SHA-256 and CRC-32 functions return `void` or a value and have no error path; their contracts restrict NULL to zero-length input ([`include/efw/efw_sha256.h`](../../include/efw/efw_sha256.h), [`include/efw/efw_crc32.h`](../../include/efw/efw_crc32.h)). `efw_sha256_update()` and `efw_crc32_update()` return without change for a zero length or NULL data ([`src/efw_sha256.c`](../../src/efw_sha256.c), [`src/efw_crc32.c`](../../src/efw_crc32.c)).

`efwtool` maps outcomes to process exit codes ([`tools/efwtool/main.c`](../../tools/efwtool/main.c)):

| Exit code | Meaning |
| --- | --- |
| 0 | Command succeeded; for `verify`, length and digest match |
| 1 | File could not be read or written, file over the size limit, header rejected, build failed, or `verify` failed |
| 2 | Usage error: no command, unknown command or option, missing argument, or a malformed `--load`, `--entry`, `--flags` or `--version` value; no image is written |

Messages written to standard error (exact prefixes from [`tools/efwtool/main.c`](../../tools/efwtool/main.c)):

| Situation | Message | Exit |
| --- | --- | --- |
| Input cannot be opened | `efwtool: cannot open <path>: <strerror>` | 1 |
| Input over the limit | `efwtool: <path> is larger than the <n> byte limit` | 1 |
| Short read | `efwtool: short read on <path>` | 1 |
| Malformed number or version | `efwtool: bad --load '<v>', expected a 32-bit number` (same for `--entry`, `--flags`); `efwtool: bad --version '<v>', expected M.m.p` | 2 |
| Unknown option | `efwtool: unknown option <opt>` | 2 |
| Missing arguments | `efwtool pack: need <payload> <output>`, `efwtool inspect: need <image>`, `efwtool verify: need <image>` | 2 |
| Build failed | `efwtool: build failed: <status name>` | 1 |
| Output cannot be written | `efwtool: cannot write <path>: <strerror>`; `efwtool: short write on <path>` | 1 |
| Header rejected | `efwtool: <path> is not a valid image: <status name>` | 1 |
| Verify failed | `<path>: FAILED (<status name>)` | 1 |

The device examples return 0 when the image is verified and -1 otherwise, and print one `efw:` line per outcome (`no application flash slot`, `bad image header`, `image overruns application slot`, `payload digest mismatch -- refusing to boot`, `image vX.Y.Z verified, entry 0x...`) ([`examples/stm32f4/verify_stm32f4.c`](../../examples/stm32f4/verify_stm32f4.c), [`examples/esp32s3/verify_esp32s3.c`](../../examples/esp32s3/verify_esp32s3.c)).

```mermaid
flowchart TD
  START["efwtool verify image"] --> READ{"file readable and within limit?"}
  READ -->|"no"| E1["stderr message, exit 1"]
  READ -->|"yes"| PARSE{"efw_image_parse"}
  PARSE -->|"EFW_ERR_NO_IMAGE"| E1
  PARSE -->|"EFW_ERR_VERSION"| E1
  PARSE -->|"EFW_ERR_INVALID"| E1
  PARSE -->|"EFW_OK"| VER{"efw_image_verify"}
  VER -->|"EFW_ERR_NO_IMAGE: length differs"| E1F["FAILED (status name), exit 1"]
  VER -->|"EFW_ERR_CRC: digest differs"| E1F
  VER -->|"EFW_OK"| OK["OK with digest, exit 0"]
```

## Timeouts and retries

None. Every operation is a bounded, synchronous computation over an in-memory buffer or a single file read, with no network or device I/O ([`src/`](../../src), [`tools/efwtool/main.c`](../../tools/efwtool/main.c)). No ctest timeout is set in [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt). `EFW_ERR_TIMEOUT` exists only for wire compatibility. The only timeouts on the eFirmware path are in the consumer: ebuild runs the eFirmware configure and build with 600 s and 1800 s limits and treats a timeout as "not found" (ebuild `ebuild/build/firmware_image.py` at `d30ae52`, `find_efwtool()`).

## Pass, fail and not run

ADR-208 decision 3: an unexpected timeout, missing tool, skipped or incomplete result is never a pass.

| Situation | Treatment today | Evidence |
| --- | --- | --- |
| ctest finds no tests | Fails the job | `--no-tests=error` on every ctest call in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml); the fix is recorded in [`CHANGELOG.md`](../../CHANGELOG.md) |
| A unit check fails | Test binary exits non-zero | [`tests/efw_test.h`](../../tests/efw_test.h) (`EFW_TEST_REPORT`) |
| A CLI check gets the wrong exit code, message or output file | `message(FATAL_ERROR ...)` fails the test | [`tests/efwtool_cli.cmake`](../../tests/efwtool_cli.cmake), [`tests/efwtool_max_size.cmake`](../../tests/efwtool_max_size.cmake) |
| The 64 MiB test payload has the wrong size | `message(FATAL_ERROR ...)` before any `efwtool` step | [`tests/efwtool_max_size.cmake`](../../tests/efwtool_max_size.cmake) |
| A tampered image is accepted in the round trip | Job exits 1 | `round-trip` job in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| Pull request not yet approved | CI/CD jobs are skipped, not reported as passed; only the workflow guard runs | `approval` job and `if: needs.approval.outputs.approved == 'true'` in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| Cross-compiled build | Tests are off because nothing can run them; this is "not run", not a pass | `CMAKE_CROSSCOMPILING` branch in [`CMakeLists.txt`](../../CMakeLists.txt) |
| Categories without a test | Recorded as NOT RUN with a reason | [`TESTING.md`](../../TESTING.md), [`VERIFY.md`](../../VERIFY.md) |

No job uses `continue-on-error` or `|| true` ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)). The shell steps in `round-trip` and `stm32f4-example` start with `set -euo pipefail`.

## Recovery and rollback

The library and `efwtool` hold no state to roll back. `efwtool pack` writes the output file directly; on a short write it reports the error and exits 1, and the partial file is left for the caller to remove ([`tools/efwtool/main.c`](../../tools/efwtool/main.c), `cmd_pack`). Malformed arguments are rejected before any file is opened for writing. ebuild treats "exit 0 but no image file" as an error (`pack()` in ebuild `ebuild/build/firmware_image.py` at `d30ae52`).

Device-side recovery (trial boot, confirm, recover to an authorized compatible state) does not exist in this repository. It belongs to the update agent and `eos-updated`, which are not started ([`README.md`](../../README.md)). The design's recovery states are `Recovery`, `AuthorizedPrevious` and `ForwardRecovery` in `baseline/diagrams/05-update.mmd` and `REC` in `diagrams/07-update-feedback.mmd`; register HW18 and V1040 set the acceptance ("Interruptions at tested stages restore authorized operable configuration"; "Power-cut/trial failure retains authorized recovery, incompatible schema and forbidden epoch rejected").

## Logging

`efwtool` prints results to standard output and errors to standard error with an `efwtool:` prefix or the image path ([`tools/efwtool/main.c`](../../tools/efwtool/main.c)). The library does not log. The examples print one line per outcome with `printf` ([`examples/stm32f4/verify_stm32f4.c`](../../examples/stm32f4/verify_stm32f4.c)). There is no structured log format.

## Current state

- A small closed set of status codes is returned; the rest of the eBoot-mirrored range is reserved.
- `efwtool` separates usage errors (2) from operational failures (1), with a fixed message per situation.
- CI treats an empty test set as a failure and has no soft-fail steps.
- No timeouts, retries, recovery or structured logging, because no long-running or device-side path exists.

## Target state (v10.2.1)

- **EC17 status and error.** Stable namespaced codes, unknown-code handling, retryability and side effects, with a negative test for a success code on a failure path (contract index EC17; home of the contract is open decision OD-4).
- **EC16 negative tests.** A wrong version, key, length, digest or target is rejected (contract index EC16); a version that is not parsed is rejected "with a defined error" (ADR-205 ratification row for eFirmware).
- **EC09 aborts.** A target-ID mismatch, wrong digest or missing confirmation aborts before any write (ADR-205 verification table, EI10).
- **Update recovery.** Do not overwrite the only recoverable image, do not silently reinstall a revoked image, and recover to an authorized compatible state after a failed trial boot (end-to-end flow stage 11, `architecture.md` §10, hardware reference §5.3); negative acceptance of flows F20 ("interruption, denied mode, wrong board") and F21 ("restart or failure, reconcile then recover").
- **Typed results.** Receipts record pass, fail, blocked, not run, unsupported or cancelled separately (ADR-208 decision 2, EC06, EI28).

## Gaps

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| Status codes have no EC17 namespace, retryability or unknown-code rule | [`include/efw/efw_types.h`](../../include/efw/efw_types.h) | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| No update recovery path (trial boot, confirm, recover); HW18 and V1040 not implemented | [`README.md`](../../README.md) "Not started" | EI19 |
| No typed receipts distinguishing not run from pass | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) | EI28, [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| `TESTING.md` lists three suites and `VERIFY.md` records "out of 3" and says CI runs all four gate steps on Linux, macOS and Windows; [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt) registers 18 tests and the sanitizer and round-trip jobs run on `ubuntu-latest` only | [`TESTING.md`](../../TESTING.md), [`VERIFY.md`](../../VERIFY.md), [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
