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
| `verify_esp32s3_image()` | Example device-side function | [`examples/esp32s3/verify_esp32s3.c`](../../examples/esp32s3/verify_esp32s3.c) |
| `pack-stm32f4.sh`, `pack-esp32s3.sh` | Shell wrappers around `efwtool pack` (`EFWTOOL` overrides the binary) | [`examples/stm32f4/pack-stm32f4.sh`](../../examples/stm32f4/pack-stm32f4.sh), [`examples/esp32s3/pack-esp32s3.sh`](../../examples/esp32s3/pack-esp32s3.sh) |
| CMake configure, build and ctest | Build and test | [`CMakeLists.txt`](../../CMakeLists.txt), [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt) |
| `cmake -P` scripts | Test drivers run by ctest | [`tests/efwtool_cli.cmake`](../../tests/efwtool_cli.cmake), [`tests/efwtool_max_size.cmake`](../../tests/efwtool_max_size.cmake) |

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

The STM32F4 snippet maps the application slot, parses the header, bounds `image_size` against the slot length, verifies the digest and only then reports the image as bootable ([`examples/stm32f4/verify_stm32f4.c`](../../examples/stm32f4/verify_stm32f4.c)). It is exercised on the host by `efw_example_stm32f4` ([`tests/test_example_stm32f4.c`](../../tests/test_example_stm32f4.c)). The ESP32-S3 snippet does the same after `esp_partition_find_first()` and `spi_flash_mmap()`, and releases the mapping by its handle ([`examples/esp32s3/verify_esp32s3.c`](../../examples/esp32s3/verify_esp32s3.c), exercised by `efw_example_esp32s3`).

### ebuild packaging call

```mermaid
sequenceDiagram
  participant EB as ebuild package
  participant CK as cached eFirmware checkout (branch master)
  participant T as efwtool
  EB->>EB: find_efwtool: PATH, then the checkout build dir
  alt not found
    EB->>CK: cmake -S checkout -B build, cmake --build
  end
  EB->>T: efwtool pack payload output --version V [--load A] [--entry E]
  T-->>EB: exit 0 and image, or exit 1 or 2
  EB->>EB: fail if no image file was written
  EB->>T: efwtool verify image
  T-->>EB: verdict line
```

Source: ebuild `ebuild/build/firmware_image.py` (`find_efwtool()`, `pack()` with default version `0.0.0`, `verify()`) and `ebuild/deps/__init__.py` at `d30ae52`. This is the only cross-repository execution path into eFirmware today, and it is not covered by a contract (gap 22).

## Build, test and release flow

Both workflow files are on the organisation allowlist (`ci.yml`, `pr-policy.yml` in `governance/workflows.json` of `embeddedos-org/.github`; [`AGENTS.md`](../../AGENTS.md) lists the full allowlist: `ci.yml`, `pr-policy.yml`, `codeql.yml`, `scorecard.yml`, `scheduled.yml`, `release.yml`, `docs.yml`).

```mermaid
flowchart TB
  EV["push to master or main, pull_request, pull_request_review, workflow_dispatch"] --> APP["approval: reusable-approval-gate"]
  EV --> WG["workflow-guard: reusable-workflow-guard"]
  APP -->|"approved"| BT["build-and-test: 3 OS x Debug and Release, ctest --no-tests=error"]
  APP -->|"approved"| SAN["sanitizers: ASan and UBSan on ubuntu-latest"]
  APP -->|"approved"| RT["round-trip: pack, inspect, verify, sha256sum cross-check, flipped-bit rejection"]
  APP -->|"approved"| STM["stm32f4-example: pack script, verify, load address check"]
  PR["pull_request opened, edited, reopened, synchronize"] --> POL["pr-policy: linked-issue-policy pinned by SHA"]
  REL["release.yml (absent)"]:::absent
  classDef absent stroke-dasharray: 5 5
```

| Job | File | Runner | Commands (from the workflow) |
| --- | --- | --- | --- |
| `approval` | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) | reusable | `uses: embeddedos-org/.github/.github/workflows/reusable-approval-gate.yml@master`; skipped for a review that is not an approval |
| `workflow-guard` | `ci.yml` | reusable | `uses: .../reusable-workflow-guard.yml@master`; runs on every pull request and push |
| `build-and-test` | `ci.yml` | `ubuntu-latest`, `macos-latest`, `windows-latest` x `Debug`, `Release` (`fail-fast: false`) | `cmake -S . -B build -DCMAKE_BUILD_TYPE=<type>`; `cmake --build build --config <type> --parallel`; `ctest --test-dir build --build-config <type> --output-on-failure --no-tests=error` |
| `sanitizers` | `ci.yml` | `ubuntu-latest` | `cmake -S . -B build -DCMAKE_BUILD_TYPE=Debug -DEFW_SANITIZE=ON`; build; `ctest --test-dir build --output-on-failure --no-tests=error` |
| `round-trip` | `ci.yml` | `ubuntu-latest` | Release build; `head -c 65536 /dev/urandom > payload.bin`; `efwtool pack payload.bin fw.img --load 0x08010000 --entry 0x08010100 --version 1.2.3`; `inspect`; `verify`; compare `sha256sum` with the `inspect` `sha256` line; flip byte 200 of a copy with `dd` and require `verify` to fail |
| `stm32f4-example` | `ci.yml` | `ubuntu-latest` | `cmake --build build --target efwtool`; `pack-stm32f4.sh payload.bin stm32f4.img --version 1.0.0`; `inspect`; `verify`; `grep -q "0x08010000"` on the `inspect` output |
| `policy` | [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml) | reusable | `uses: .../linked-issue-policy.yml@9c70a2440f2cfca5551523fc0a18d7e77bf31ab3`; concurrency group per pull request with `cancel-in-progress` |
| Release | none | none | No `release.yml`, no tag, no published artifact |

`ci.yml` sets `permissions: contents: read` at the top level and grants `pull-requests: read` only to `approval`; concurrency cancels superseded runs except on push.

## Place in the end-to-end flow

| Stage | What the design names for eFirmware | Current state in this repository |
| --- | --- | --- |
| Stage 4: Native build (EP4) | "eFirmware (image packaging and update integration)"; outputs include "boot images and firmware images"; contracts EC15 and EC16; evidence lane "eFirmware `ci.yml`: cross builds for the selected target (job TBD)" | Host packaging through `efwtool`; ebuild drives it; no cross build job |
| Stage 7: Release (EP6) | Every producer releases through the allowlisted `release.yml` with an EC07 manifest | No release lane ([eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24)) |
| Stage 8: Factory and provisioning | "eFirmware and eBoot (programming and installation)"; EC09, EC15, EC16; EI10, EI05, EI21 | No programming or installation code |
| Stage 9: Deploy | "eFirmware and eBoot (`updated` integration)"; EI19 | `eos-updated` not implemented |
| Stage 11: Update and recovery | "eFirmware (image format integration and install)"; flows F18 to F21 and F30; evidence lane "eBoot and eFirmware `ci.yml`: shared v1 and v2 image vectors, good and bad (job TBD)" | Header version 1 only; no vector job; no update agent |
| Stage 12: Feedback and change | Issues, ADRs and a new plan | Issues and the linked-issue policy exist ([`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml)); no local ADRs |

## Place in the design diagrams 05, 07 and 08

```mermaid
flowchart LR
  subgraph D05["diagrams/05-build-dag.mmd"]
    HSI["HSI and board bindings"] --> FW["FW: Firmware native build"]
    ENV["Pinned host, tools, SDK"] --> FW
    FW --> PKG["image packaging: efwtool pack (not a node in diagram 05)"]
    PKG --> VERIFY["VERIFY: test suites + artifact manifests"]
    VERIFY --> REL["REL: release candidate + SBOM + provenance"]
  end
  subgraph D07["diagrams/07-update-feedback.mmd"]
    STAGE["STAGE: distribution + local staging"] --> COMP{"COMP: compatibility, authority, maintenance mode"}
    COMP --> TRIAL["TRIAL: trial boot and health"]
    TRIAL --> COMMIT["COMMIT: confirm + ledger EI12"]
    TRIAL --> REC["REC: authorized recovery"]
  end
  subgraph D08["diagrams/08-qualification-lanes.mmd"]
    E1["E1: G1-G2 device, boot, storage"] --> E2["E2: G3-G4 identity, link, lifecycle"]
  end
  PKG -.->|"signed image (target)"| STAGE
```

| Diagram | Node | eFirmware's place | State |
| --- | --- | --- | --- |
| 05 build DAG | `FW` | The library and tool build here; image packaging happens between `FW` and `VERIFY` but the diagram has no packaging node | Host build only (no `HSI` input, no pinned SDK, no cross target); gap 22 |
| 05 build DAG | `VERIFY`, `REL` | ctest results; no artifact manifest; no release candidate | Partial (`VERIFY`), not implemented (`REL`) |
| 07 update and feedback | `STAGE`, `COMP`, `REJECT`, `TRIAL`, `COMMIT`, `REC` | `eos-updated` and the device-side agent carry these steps with eBoot | Not implemented (EI19) |
| 07 update and feedback | `TEST` "Build, affected tests and evidence in allowlisted workflows" | `ci.yml` jobs above | Partial (no typed evidence, EI28) |
| 08 qualification lanes | `E1` (G1-G2) | Cross build, image vectors and a real board boot with eBoot | Not implemented (OD-6 open; [eFirmware#25](https://github.com/embeddedos-org/eFirmware/issues/25), EI05) |
| 08 qualification lanes | `E2` (G3-G4) | Coherent signed update, interruption and health-confirm tests (catalog "Firmware/OTA/flashing" acceptance) | Not implemented (EI19, EI10, EB:B13) |

## Current state

- One CLI and a static library; every run is a short-lived host process ([`tools/efwtool/main.c`](../../tools/efwtool/main.c)).
- CI runs on push, on approved pull requests and on manual dispatch, all inside the two allowlisted files ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml)).
- ebuild is the only organisation caller and runs `efwtool` from a `master` checkout.
- No release flow exists.

## Target state (v10.2.1)

- Stage 4: a cross build for the selected board in `ci.yml` once open decision OD-6 picks it (end-to-end flow stage 4).
- Stage 7: one green release from the allowlisted `release.yml`, with signing kept out of pull-request CI (ADR-205 decision 8, EB:B13, EI27).
- Stage 8: programming through the single owner chosen under EI21, with target-ID readback, pinned digest and operator confirmation that abort before any write (ADR-205 decision 6 and verification table; EI10).
- Stage 9 and 11: `eos-updated` in Z4 with readiness and negative tests in `ci.yml` (EI19), and shared v1 and v2 good and bad image vectors in `ci.yml` (ADR-205 verification table, EI05). The update state machine in `baseline/diagrams/05-update.mmd` is the reference sequence.

## Gaps

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| No shared image-vector job in `ci.yml` (stage 11 evidence lane) | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) | EI05 |
| No cross build for a selected target (stage 4 evidence lane) | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml); `EFW_BUILD_TESTS` off when cross-compiling in [`CMakeLists.txt`](../../CMakeLists.txt) | [eFirmware#25](https://github.com/embeddedos-org/eFirmware/issues/25) |
| No `release.yml` and no tagged release | [`.github/workflows/`](../../.github/workflows) holds `ci.yml` and `pr-policy.yml` only | [eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24), EI27; tag: [eFirmware#23](https://github.com/embeddedos-org/eFirmware/issues/23) |
| No programming path for stage 8 | No such code in [`src/`](../../src) or [`tools/`](../../tools) | EI10 |
| `eos-updated` absent for stages 9 and 11 | [`README.md`](../../README.md) "Not started" | EI19 |
| Diagram 05 has no image-packaging step between `FW` and `VERIFY`, and the `efwtool` interface ebuild calls has no contract row | `diagrams/05-build-dag.mmd`; contract index; ebuild `ebuild/build/firmware_image.py` at `d30ae52` | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (gap 22, design package) |
