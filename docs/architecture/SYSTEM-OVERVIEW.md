# eFirmware: System overview

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

## Purpose and scope

eFirmware is the EoS firmware image toolkit in layer L2. Today it is a C11 static library (`efw`) and a host utility (`efwtool`) that build, inspect and verify a 156-byte firmware image header followed by a payload ([`README.md`](../../README.md), [`CMakeLists.txt`](../../CMakeLists.txt)).

In scope at `61e8827`:

- Streaming SHA-256 and constant-time digest comparison ([`src/efw_sha256.c`](../../src/efw_sha256.c), [`include/efw/efw_sha256.h`](../../include/efw/efw_sha256.h)).
- A table-free CRC-32/ISO-HDLC primitive that the image path does not use ([`src/efw_crc32.c`](../../src/efw_crc32.c)).
- Image header build, signature attach, serialise, parse and payload verify, header version 1 ([`src/efw_image.c`](../../src/efw_image.c), [`include/efw/efw_image.h`](../../include/efw/efw_image.h)).
- The `efwtool pack`, `inspect` and `verify` commands ([`tools/efwtool/main.c`](../../tools/efwtool/main.c)).
- Device-side verify examples for STM32F4 and ESP32-S3 that ctest builds and runs on the host only ([`examples/`](../../examples), [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt)).
- Proposed board flash maps as design notes, not used by code ([`docs/board-profiles/README.md`](../../docs/board-profiles/README.md), [`boards/`](../../boards)).

The organisation design gives eFirmware a wider target role: "Image tools and packaging, update and install integration, compatible protected programming" (`architecture.md` §2), the Z4 unit `eos-updated` together with eBoot (§5.1, EI19), and co-production of EC09 and EC16.

## Out of scope

- **Boot authority.** eBoot owns boot authentication, slot selection, recovery and handoff; the design forbids eFirmware becoming a "second boot authority" (`architecture.md` §2). eFirmware has no boot code.
- **Release signing.** ADR-205 assigns release signing to the release signer under `.github` release rules; `architecture.md` §2 lists "unilateral signing" as not owned by eFirmware. The repository attaches a signature that a caller supplies ([`include/efw/efw_image.h`](../../include/efw/efw_image.h), `efw_image_attach_signature()`) and generates none.
- **Boot-handoff record (EC15).** Produced by eBoot and consumed by eos. eFirmware only co-decides the authority under EI05.
- **Arbitrary flash writes** (`architecture.md` §2). The flashing commands in the example READMEs (`st-flash`, OpenOCD, `esptool.py`) are reference steps that CI does not run ([`examples/stm32f4/README.md`](../../examples/stm32f4/README.md), [`examples/esp32s3/README.md`](../../examples/esp32s3/README.md)).
- **Board bring-up and drivers.** Listed as not started in [`README.md`](../../README.md) ("Roadmap").

## Context diagram

Solid edges exist in code or CI at the cited commits. Dashed edges are target relations from the organisation design.

```mermaid
flowchart LR
  subgraph EFW["eFirmware (L2)"]
    LIB["efw library"]
    TOOL["efwtool CLI"]
    EX["examples: stm32f4, esp32s3"]
  end
  DEV["Developer or CI job"] -->|"payload.bin"| TOOL
  TOOL -->|"image file: 156-byte header v1 + payload"| IMG[("image file")]
  EBOOT["eBoot (boot authority)"] -.->|"EC16 header, authority per EI05 ADR"| LIB
  IMG -.->|"flashed by an external tool"| EBOOT
  EBUILD["ebuild package command"] -->|"runs efwtool from a master checkout"| TOOL
  GH[".github reusable workflows"] -->|"approval gate, workflow guard, linked-issue policy"| CI["ci.yml and pr-policy.yml"]
  STACK["embeddedos-stack"] -->|"lists eFirmware in ecosystem.json"| EFW
  EOS["eos (payload side)"] -.->|"eos-updated unit, Z4, EI19"| UPD["eos-updated (target, not implemented)"]
  UPD -.-> LIB
  ESEC["eSec (keys, trust epoch)"] -.->|"target"| UPD
  EAI["eAI"] -.->|"update code moves here, EI20"| EFW
  ESPIDF["ESP-IDF (external)"] -.->|"spi_flash_mmap API, host stand-ins in tests"| EX
```

Evidence for the solid edges: ebuild references eFirmware by branch `master` in `ebuild/deps/__init__.py` and drives `efwtool` from `ebuild/build/firmware_image.py` (ebuild at `d30ae52`); embeddedos-stack lists eFirmware in `ecosystem.json` (at `bf799e0`); this repository's [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) and [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml) call the `.github` reusable workflows.

## Deployment or build targets

| Target | Kind | Built by | Where it runs today |
| --- | --- | --- | --- |
| `efw` | Static library, hidden visibility | `add_library(efw STATIC ...)` in [`CMakeLists.txt`](../../CMakeLists.txt) | Host builds on Linux, macOS and Windows in CI ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), job `build-and-test`) |
| `efwtool` | Host executable | [`tools/efwtool/CMakeLists.txt`](../../tools/efwtool/CMakeLists.txt), option `EFW_BUILD_TOOLS` | Host, CI jobs `round-trip` and `stm32f4-example` on `ubuntu-latest` |
| Test programs (`efw_test_*`) | Host executables registered with ctest | [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt), option `EFW_BUILD_TESTS` (off when cross-compiling) | Host only |
| Device examples | Source files compiled into host tests | [`tests/test_example_stm32f4.c`](../../tests/test_example_stm32f4.c), [`tests/test_example_esp32s3.c`](../../tests/test_example_esp32s3.c) | Not built for a device by any job; hardware runs not verified |

No cross-compiled target is built in CI. The design's stage 4 evidence lane asks for "eos, eBoot and eFirmware `ci.yml`: cross builds for the selected target (job TBD)"; the target board is open decision OD-6.

## Current state

- One vertical slice exists: hashing primitives, the image container at header version 1 and `efwtool` ([`README.md`](../../README.md), "What is implemented").
- `efw_image_parse()` accepts header version 1 only and returns `EFW_ERR_VERSION` for any other value ([`src/efw_image.c`](../../src/efw_image.c)). eBoot defines `EOS_IMAGE_HDR_VERSION 2` in `include/eos_image.h` and its parser accepts header versions 1 and 2 (`core/image_verify.c`, eBoot at `37bab41`). An eFirmware version 1 header is therefore readable by eBoot, but a version 2 header written by eBoot is rejected by eFirmware; the end-to-end flow records this mismatch for stage 11.
- The update agent, transports and board bring-up are "Not started" ([`README.md`](../../README.md)).
- 18 ctest tests are registered ([`tests/CMakeLists.txt`](../../tests/CMakeLists.txt): four unit programs, two example programs, eleven `efwtool pack` argument checks and one largest-payload round trip). A local run while writing this set (macOS, Release) reported "100% tests passed, 0 tests failed out of 18"; that run is not a CI record.
- No release tag exists and [`CHANGELOG.md`](../../CHANGELOG.md) has only an `[Unreleased]` section.

## Target state (v10.2.1)

- **One image-header authority (EC16).** The EI05 ADR, decided jointly by eBoot, eos and eFirmware, names it. Until then eFirmware keeps the current header frozen with shared good and bad vectors and parses version 2 or rejects it with a defined error (ADR-205 clause 7, ADR-207 decision 7, EI05).
- **Update and install integration in Z4.** `eos-updated` stages and installs approved images in maintenance mode, holds no release-signing key and accepts no calls from ordinary workflows or agents (end-to-end flow, cross-stage authority table; EI19, EI10).
- **Programming and installation (EC09).** Exact target and artifact, target-ID readback, pinned digest, operator confirmation, trial and recovery, through the single programming owner chosen under EI21 (ADR-205 decision 6, EI10).
- **Update loop.** Authenticated manifest, compatibility, rollback floor and security epoch checks, staging only to approved regions, trial boot against required function, then confirm or recover (`architecture.md` §10; end-to-end flow stage 11).
- **Evidence.** Shared v1 and v2 image vectors in `ci.yml` (ADR-205 verification table), cross builds for the selected target (stage 4), typed results (ADR-208).
- **Gate floor.** G3 and G4 require Beta maturity for update components including eFirmware (`architecture.md` §11).

## Gaps

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| Header version 2 is rejected; no shared v1 and v2 vectors | [`src/efw_image.c`](../../src/efw_image.c) (`EFW_ERR_VERSION`), [`include/efw/efw_image.h`](../../include/efw/efw_image.h) (`EFW_IMAGE_HDR_VERSION 1u`); eBoot `include/eos_image.h` at `37bab41` | EI05 |
| No update agent, transports or `eos-updated` implementation | [`README.md`](../../README.md) "Not started"; [`src/`](../../src) holds three files | EI19 |
| No programming or installation transaction (EC09) | No such code in [`src/`](../../src) or [`tools/`](../../tools) | EI10 |
| No cross build for a selected target in CI | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) builds host targets only | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| No tagged release | [`CHANGELOG.md`](../../CHANGELOG.md) `[Unreleased]`; no tags on the remote | [eFirmware#23](https://github.com/embeddedos-org/eFirmware/issues/23) (key adoption action "first tagged release") |
