# eFirmware: Dependency graph

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

## Build and runtime dependencies

The library and `efwtool` use only the C standard library. [`CMakeLists.txt`](../../CMakeLists.txt) contains no `find_package`, `FetchContent` or `ExternalProject` call, and [`README.md`](../../README.md) states "No external dependencies". Nothing is vendored: the two ESP-IDF headers in [`tests/esp_idf_stub/`](../../tests/esp_idf_stub) are repository-written stand-ins under `SPDX-License-Identifier: MIT`, not copies of ESP-IDF.

| Dependency | Kind | Version and where it is pinned |
| --- | --- | --- |
| CMake | Build | Minimum 3.15, `cmake_minimum_required(VERSION 3.15)` in [`CMakeLists.txt`](../../CMakeLists.txt); upper bound not pinned |
| C compiler (GCC, Clang or MSVC) | Build | C11 required, `CMAKE_C_STANDARD 11` and `CMAKE_C_STANDARD_REQUIRED ON` in [`CMakeLists.txt`](../../CMakeLists.txt); compiler versions not pinned (CI uses whatever the runner image provides) |
| C standard library | Runtime (library and tool) | `<stdint.h>`, `<stddef.h>`, `<string.h>`; the tool also uses `<stdio.h>`, `<stdlib.h>`, `<errno.h>` ([`tools/efwtool/main.c`](../../tools/efwtool/main.c)) |
| ctest | Test | Ships with CMake; invoked with `--no-tests=error` in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| ESP-IDF stand-ins | Test | Repository-local headers [`tests/esp_idf_stub/esp_partition.h`](../../tests/esp_idf_stub/esp_partition.h) and [`tests/esp_idf_stub/spi_flash_mmap.h`](../../tests/esp_idf_stub/spi_flash_mmap.h), written to the ESP-IDF v5 API (their file comments) |
| ESP-IDF | Example target only | Not vendored or pinned. [`docs/esp-idf-v6.1-bringup.md`](../../docs/esp-idf-v6.1-bringup.md) sets v6.1 as the baseline and asks to "Pin v6.1 in bring-up docs and CI"; [`boards/esp32-s31.yaml`](../../boards/esp32-s31.yaml) names `esp_idf: v6.1`; no workflow installs ESP-IDF (gap 24) |
| `st-flash`, OpenOCD, `esptool.py` | Reference flashing steps | Not pinned and not run by CI ([`README.md`](../../README.md), "Board examples") |
| `actions/checkout` | CI | Major tag `@v4` in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) (four jobs) |
| `reusable-approval-gate.yml`, `reusable-workflow-guard.yml` | CI, from `embeddedos-org/.github` | Branch `@master` in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| `linked-issue-policy.yml` | CI, from `embeddedos-org/.github` | Commit `9c70a2440f2cfca5551523fc0a18d7e77bf31ab3` in [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml), passed again as `policy_ref` |
| GitHub-hosted runners | CI | `ubuntu-latest`, `macos-latest`, `windows-latest` (floating labels) in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| `sha256sum`, `dd`, `awk`, `grep`, `head`, `/dev/urandom` | CI round trip | Runner image tools, jobs `round-trip` and `stm32f4-example` |
| POSIX `sh` | Example pack scripts | [`examples/stm32f4/pack-stm32f4.sh`](../../examples/stm32f4/pack-stm32f4.sh), [`examples/esp32s3/pack-esp32s3.sh`](../../examples/esp32s3/pack-esp32s3.sh) (`set -eu`) |

There is no lock file because there are no third-party packages. The only version source is `project(eFirmware VERSION 0.1.0 ...)` in [`CMakeLists.txt`](../../CMakeLists.txt), which also sets the `efw` library `VERSION`.

## Organisation repositories consumed and consuming

| Repository | Direction | Relation | Evidence |
| --- | --- | --- | --- |
| eBoot | Format peer | eFirmware mirrors eBoot's `eos_image_header_t` and status numbering at header version 1; no build dependency | [`include/efw/efw_types.h`](../../include/efw/efw_types.h), [`tests/test_abi.c`](../../tests/test_abi.c); eBoot `tests/unit/test_image_abi.c` at `37bab41` duplicates eFirmware's layout numbers |
| `.github` | Consumed | Reusable approval gate, workflow guard and linked-issue policy; workflow allowlist in `governance/workflows.json` | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml) |
| ebuild | Consuming | `ebuild package` builds and runs `efwtool` from a checkout of branch `master`; `pack()` in `ebuild/build/firmware_image.py` builds the `efwtool pack` argument list | ebuild `ebuild/deps/__init__.py` (`DEFAULT_EFIRMWARE_REPO_URL`, `"efirmware"` entry) and `ebuild/build/firmware_image.py` at `d30ae52` |
| embeddedos-stack | Consuming (catalogue) | Lists eFirmware in `ecosystem.json` and `build-matrix.json`; `ecosystem.json` records `buildCommand: make all` and `testCommand: make test` | embeddedos-stack at `bf799e0` |
| ePhysicalAI-PCB-Hardware-Designs | Target source of board facts | ADR-206 decision 1: board descriptors are derived from it with its board ID; eFirmware's [`boards/`](../../boards) are not | ADR-206; EI34 (gap 18) |
| eos | Target owner of HAL, drivers and board descriptors; payload side of the handoff | ADR-206 decision 3; the bring-up note cites eos `boards/generic-esp32s31.yaml` | [`docs/esp-idf-v6.1-bringup.md`](../../docs/esp-idf-v6.1-bringup.md); gap 19 |
| eos, eSec, EoSim | Target only | `eos-updated` integration, keys and trust epoch, bench programming (EI19, EI10, EI21) | organisation `architecture.md` §5.1; end-to-end flow stages 8 and 11 |
| eAI | Target only | Update code moves from eAI to eFirmware (EI20); model update share (V1020, gap 21) | ADR-207 decision 4; register V1020 |

## Dependency diagram

```mermaid
flowchart LR
  subgraph BUILD["Build and test inputs"]
    CMAKE["CMake 3.15 or later"]
    CC["C11 compiler"]
    LIBC["C standard library"]
    STUB["tests/esp_idf_stub (ESP-IDF v5 API)"]
  end
  subgraph CI["CI inputs"]
    CO["actions/checkout at v4"]
    GATE[".github reusable-approval-gate at master"]
    GUARD[".github reusable-workflow-guard at master"]
    LIP[".github linked-issue-policy at 9c70a24"]
  end
  EFW["eFirmware: efw + efwtool"]
  CMAKE --> EFW
  CC --> EFW
  LIBC --> EFW
  STUB --> EFW
  CO --> EFW
  GATE --> EFW
  GUARD --> EFW
  LIP --> EFW
  EFW -->|"efwtool from branch master"| EBUILD["ebuild package"]
  EFW -->|"catalogue entry"| STACK["embeddedos-stack"]
  EBOOT["eBoot"] <-->|"header layout v1 mirrored, EC16"| EFW
  EFW -.->|"target: eos-updated, EI19"| EOS["eos"]
  EAI["eAI"] -.->|"target: update code, EI20"| EFW
  HWR["ePhysicalAI-PCB-Hardware-Designs"] -.->|"target: board facts with board ID, ADR-206"| EFW
  ESPIDF["ESP-IDF v6.1 (doc baseline, not pinned)"] -.-> EFW
```

## Licence notes

- The repository is MIT ([`LICENSE`](../../LICENSE), copyright 2024-2026 EmbeddedOS (EoS) Research Foundation). Source files carry `SPDX-License-Identifier: MIT`, including the ESP-IDF stand-ins in [`tests/esp_idf_stub/`](../../tests/esp_idf_stub).
- No third-party source is vendored. ESP-IDF, `st-flash`, OpenOCD and `esptool.py` are used outside the build under their own licences; licence compatibility for a device build was not checked.
- The board profiles quote vendor-published facts and name their sources ([`docs/board-profiles/README.md`](../../docs/board-profiles/README.md), "The sourcing rule"). Hardware rights labels are EI03's subject and are not applied here.

## Current state

- Zero third-party build or runtime dependencies; the toolchain floor is CMake 3.15 and C11 ([`CMakeLists.txt`](../../CMakeLists.txt)).
- Two downstream consumers exist in organisation code (ebuild and the embeddedos-stack catalogue), and both reference eFirmware by branch or by name, not by a release, because no release exists.
- The format relation with eBoot is a mirrored layout with an ABI pin test on each side, not a shared schema or vector set.
- CI pins one reusable workflow by commit and two by branch; `actions/checkout` is pinned by major tag.

## Target state (v10.2.1)

- **Pinned consumption.** Builds use the pinned component revision unless the user records an override, and component URLs come from one pin source (EB:B01 acceptance criteria).
- **Component release (EC07).** Artifact bytes, API, schema and ABI range, dependency and licence data, and a single version source; checked by embeddedos-stack and ebuild (contract index EC07; EI27).
- **Shared vectors with eBoot (EC16).** One header authority and shared v1 and v2 good and bad vectors that pass in both repositories' `ci.yml` (ADR-205 verification table, EI05).
- **Supply chain on release.** Manifest, SBOM and provenance in the allowlisted `release.yml`, with actions pinned by commit (EB:B13 acceptance criteria).
- **Derived board descriptors.** Any board descriptor eFirmware keeps carries the hardware repository's board ID and a pinned hardware commit (ADR-206 decision 1; EI34 pattern).

## Gaps

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| ebuild consumes eFirmware from branch `master`, not a pinned revision | ebuild `ebuild/deps/__init__.py` at `d30ae52` | EB:B01 |
| No release or component manifest for consumers to pin (EC07) | No tags on the remote; [`CHANGELOG.md`](../../CHANGELOG.md) `[Unreleased]` | [eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24), EI27; tag: [eFirmware#23](https://github.com/embeddedos-org/eFirmware/issues/23) |
| embeddedos-stack records `make all` and `make test`; this repository has no Makefile and builds with CMake | embeddedos-stack `ecosystem.json` at `bf799e0`; [`CMakeLists.txt`](../../CMakeLists.txt) | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| No shared v1 and v2 vector set with eBoot | [`tests/test_abi.c`](../../tests/test_abi.c) pins version 1 only | EI05 |
| The `efwtool` command line that ebuild calls has no contract-index row; EI29's list of unlisted interfaces omits it | ebuild `ebuild/build/firmware_image.py` at `d30ae52`; contract index; EI29 acceptance criteria | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (gap 22, design package) |
| ESP-IDF version inconsistent: v6.1 baseline and CI pin requested by the bring-up note, v5 API in the stand-ins, no ESP-IDF in CI | [`docs/esp-idf-v6.1-bringup.md`](../../docs/esp-idf-v6.1-bringup.md) "Baseline rule"; [`tests/esp_idf_stub/esp_partition.h`](../../tests/esp_idf_stub/esp_partition.h), [`tests/esp_idf_stub/spi_flash_mmap.h`](../../tests/esp_idf_stub/spi_flash_mmap.h); [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) | CI pin and build: [eFirmware#25](https://github.com/embeddedos-org/eFirmware/issues/25) (cross build for a selected target); version wording: gap 24 |
| Board descriptors not derived from the hardware repository | [`boards/`](../../boards); ADR-206 decision 1; EI34 owners | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (gap 18, design package) |
