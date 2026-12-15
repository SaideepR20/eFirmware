# eFirmware: Execution flow

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

## Entry points

| Entry point | Kind | Path |
| --- | --- | --- |
| `efwtool` `main()` dispatching to `cmd_pack`, `cmd_inspect`, `cmd_verify` | Host CLI | [`tools/efwtool/main.c`](../../tools/efwtool/main.c) |
| `efw_*` functions | Library calls, linked statically | [`include/efw/`](../../include/efw), [`src/`](../../src) |
| `verify_stm32f4_image()` | Example device-side function | [`examples/stm32f4/verify_stm32f4.c`](../../examples/stm32f4/verify_stm32f4.c) |
| ESP32-S3 verify function | Example device-side function | [`examples/esp32s3/verify_esp32s3.c`](../../examples/esp32s3/verify_esp32s3.c) |
| `pack-stm32f4.sh`, `pack-esp32s3.sh` | Shell wrappers around `efwtool pack` | [`examples/stm32f4/pack-stm32f4.sh`](../../examples/stm32f4/pack-stm32f4.sh), [`examples/esp32s3/pack-esp32s3.sh`](../../examples/esp32s3/pack-esp32s3.sh) |
| CMake configure, build and ctest | Build and test | [`CMakeLists.txt`](../../CMakeLists.txt), [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt) |

There is no boot entry, service start or daemon. No code runs on a device in CI.

## Main sequence diagrams

### Pack

```mermaid
sequenceDiagram
  participant U as User or CI
  participant T as efwtool pack
  participant L as efw library
  participant F as File system
  U->>T: pack payload out --load --entry --version --flags
  T->>T: parse_u32 and parse_version, exit 2 on a malformed value
  T->>F: read payload, limit 64 MiB
  T->>L: efw_image_build(params, payload)
  L->>L: efw_sha256 over payload, set HASH_SHA256 flag
  L-->>T: EFW_OK and header
  T->>L: efw_image_serialize(header)
  L-->>T: 156 bytes
  T->>F: write header then payload
  T-->>U: packed ... exit 0
```

### Inspect and verify

```mermaid
sequenceDiagram
  participant U as User or CI
  participant T as efwtool verify
  participant L as efw library
  participant F as File system
  U->>T: verify image
  T->>F: read image, limit 64 MiB plus 156 bytes
  T->>L: efw_image_parse(buffer, length)
  alt header rejected
    L-->>T: EFW_ERR_NO_IMAGE, EFW_ERR_VERSION or EFW_ERR_INVALID
    T-->>U: not a valid image, exit 1
  else header accepted
    L-->>T: EFW_OK and parsed header
    T->>L: efw_image_verify(header, payload)
    L-->>T: EFW_OK, EFW_ERR_NO_IMAGE or EFW_ERR_CRC
    T-->>U: OK and digest with exit 0, or FAILED with exit 1
  end
```

`inspect` follows the same parse step and then prints the header fields without checking the payload digest ([`tools/efwtool/main.c`](../../tools/efwtool/main.c), `cmd_inspect`).

### Example device-side check

The STM32F4 snippet maps the application slot, parses the header, bounds `image_size` against the slot length, verifies the digest and only then reports the image as bootable ([`examples/stm32f4/verify_stm32f4.c`](../../examples/stm32f4/verify_stm32f4.c)). It is exercised on the host by `efw_example_stm32f4` ([`tests/test_example_stm32f4.c`](../../tests/test_example_stm32f4.c)).

## Build, test and release flow

Both workflow files are on the organisation allowlist (`ci.yml`, `pr-policy.yml` in `governance/workflows.json` of `embeddedos-org/.github`).

```mermaid
flowchart TB
  EV["push to master or main, pull_request, pull_request_review, workflow_dispatch"] --> APP["approval: reusable-approval-gate"]
  EV --> WG["workflow-guard: reusable-workflow-guard"]
  APP -->|"approved"| BT["build-and-test: 3 OS x Debug and Release, ctest --no-tests=error"]
  APP -->|"approved"| SAN["sanitizers: ASan and UBSan on ubuntu-latest"]
  APP -->|"approved"| RT["round-trip: pack, inspect, verify, sha256sum cross-check, flipped-bit rejection"]
  APP -->|"approved"| STM["stm32f4-example: pack script, verify, load address check"]
  PR["pull_request opened, edited, reopened, synchronize"] --> POL["pr-policy: linked-issue-policy pinned by SHA"]
  REL["release.yml"]:::absent
  classDef absent stroke-dasharray: 5 5
```

| Stage | Where | Notes |
| --- | --- | --- |
| Approval gate | `approval` job in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) | Pull-request CI/CD jobs wait for an approving review |
| Workflow guard | `workflow-guard` job | Fails when `.github/workflows/` holds a file outside the allowlist |
| Build and unit tests | `build-and-test` job | `ubuntu-latest`, `macos-latest`, `windows-latest` in Debug and Release |
| Sanitizers | `sanitizers` job | `-DEFW_SANITIZE=ON` on `ubuntu-latest` |
| End-to-end | `round-trip` and `stm32f4-example` jobs | `ubuntu-latest` only |
| Linked issue | `policy` job in [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml) | Uses `pull_request`, read-only permissions |
| Release | none | No `release.yml`, no tag, no published artifact |

## Place in the end-to-end flow

| Stage | What the design names for eFirmware | Current state in this repository |
| --- | --- | --- |
| Stage 4: Native build (EP4) | "eFirmware (image packaging and update integration)"; outputs include "boot images and firmware images"; contracts EC15 and EC16; evidence lane "eFirmware `ci.yml`: cross builds for the selected target (job TBD)" | Host packaging through `efwtool`; ebuild drives it; no cross build job |
| Stage 8: Factory and provisioning | "eFirmware and eBoot (programming and installation)"; EC09, EC15, EC16; EI10, EI05, EI21 | No programming or installation code |
| Stage 9: Deploy | "eFirmware and eBoot (`updated` integration)"; EI19 | `eos-updated` not implemented |
| Stage 11: Update and recovery | "eFirmware (image format integration and install)"; evidence lane "eBoot and eFirmware `ci.yml`: shared v1 and v2 image vectors, good and bad (job TBD)" | Header version 1 only; no vector job; no update agent |

## Current state

- One CLI and a static library; every run is a short-lived host process ([`tools/efwtool/main.c`](../../tools/efwtool/main.c)).
- CI runs on push, on approved pull requests and on manual dispatch, all inside the two allowlisted files ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml)).
- No release flow exists.

## Target state (v10.2.1)

- Stage 4: a cross build for the selected board in `ci.yml` once open decision OD-6 picks it (end-to-end flow stage 4).
- Stage 8: programming through the single owner chosen under EI21, with target-ID readback, pinned digest and operator confirmation that abort before any write (ADR-205 decision 6 and verification table; EI10).
- Stage 9 and 11: `eos-updated` in Z4 with readiness and negative tests in `ci.yml` (EI19), and shared v1 and v2 good and bad image vectors in `ci.yml` (ADR-205 verification table, EI05).
- Release: one green release from the allowlisted `release.yml`, with signing kept out of pull-request CI (ADR-205 decision 8, EB:B13).

## Gaps

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| No shared image-vector job in `ci.yml` (stage 11 evidence lane) | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) | EI05 |
| No cross build for a selected target (stage 4 evidence lane) | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml); `EFW_BUILD_TESTS` off when cross-compiling in [`CMakeLists.txt`](../../CMakeLists.txt) | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| No `release.yml` and no tagged release | [`.github/workflows/`](../../.github/workflows) holds `ci.yml` and `pr-policy.yml` only | Tag: [eFirmware#23](https://github.com/embeddedos-org/eFirmware/issues/23); `release.yml` lane: untracked |
| No programming path for stage 8 | No such code in [`src/`](../../src) or [`tools/`](../../tools) | EI10 |
| `eos-updated` absent for stages 9 and 11 | [`README.md`](../../README.md) "Not started" | EI19 |
