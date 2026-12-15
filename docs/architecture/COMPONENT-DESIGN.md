# eFirmware: Component design

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

## Component table

Owner is taken from [`CODEOWNERS`](../../CODEOWNERS). Named owners and backups are open decision OD-7.

| Component | Path | Responsibility | Owner |
| --- | --- | --- | --- |
| Types and status codes | [`include/efw/efw_types.h`](../../include/efw/efw_types.h); `efw_status_str()` in [`src/efw_image.c`](../../src/efw_image.c) | Status codes `EFW_OK` to `EFW_ERR_DEBUG_LOCKED` (0 to -18) numbered like eBoot's `eos_types.h`; version packing `0xMMmmpppp` | `@embeddedos-org/maintainers` |
| SHA-256 | [`include/efw/efw_sha256.h`](../../include/efw/efw_sha256.h), [`src/efw_sha256.c`](../../src/efw_sha256.c) | Streaming FIPS 180-4 digest; constant-time `efw_sha256_equal()` | `@embeddedos-org/maintainers` |
| CRC-32 | [`include/efw/efw_crc32.h`](../../include/efw/efw_crc32.h), [`src/efw_crc32.c`](../../src/efw_crc32.c) | Table-free CRC-32/ISO-HDLC; not used by the image path | `@embeddedos-org/maintainers` |
| Image container | [`include/efw/efw_image.h`](../../include/efw/efw_image.h), [`src/efw_image.c`](../../src/efw_image.c) | Build, attach signature, serialise, parse and verify the 156-byte header version 1 | `@embeddedos-org/maintainers` |
| `efwtool` | [`tools/efwtool/main.c`](../../tools/efwtool/main.c) | Host CLI `pack`, `inspect`, `verify`; 64 MiB payload limit; strict argument parsing | `@embeddedos-org/maintainers` |
| Test harness and suites | [`tests/efw_test.h`](../../tests/efw_test.h), [`tests/`](../../tests) | Dependency-free checks; ABI pin; CLI checks in CMake script mode | `@embeddedos-org/maintainers` |
| STM32F4 example | [`examples/stm32f4/`](../../examples/stm32f4) | Pack script with load `0x08010000`; memory-mapped verify snippet | `@embeddedos-org/maintainers` |
| ESP32-S3 example | [`examples/esp32s3/`](../../examples/esp32s3) | Pack script with load `0x10000`; verify through `spi_flash_mmap()` | `@embeddedos-org/maintainers` |
| Board profiles | [`docs/board-profiles/`](../../docs/board-profiles), [`boards/`](../../boards) | Proposed flash maps and slot layouts for NuMaker-GestureAI-M55M1 and ESP32-S31; design notes only | `@embeddedos-org/maintainers` |
| CI workflows | [`.github/workflows/`](../../.github/workflows) | Build, test, sanitizers, round trips, workflow guard, linked-issue policy | `@srpatcha` per [`CODEOWNERS`](../../CODEOWNERS) |

## Public interfaces

The library interface is the four headers under [`include/efw/`](../../include/efw), exported through `target_include_directories(efw PUBLIC ...)` in [`CMakeLists.txt`](../../CMakeLists.txt).

| Function | Header | Contract (from the Doxygen comments) |
| --- | --- | --- |
| `efw_sha256_init`, `efw_sha256_update`, `efw_sha256_final`, `efw_sha256` | `efw_sha256.h` | Streaming digest; `data` may be NULL only when `len` is 0 |
| `efw_sha256_equal` | `efw_sha256.h` | Non-zero when equal; time independent of where digests differ |
| `efw_crc32_update`, `efw_crc32` | `efw_crc32.h` | Running CRC; pass 0 for the first chunk |
| `efw_image_build` | `efw_image.h` | Fills a header for a payload and sets `EFW_IMG_FLAG_HASH_SHA256`; signature fields zeroed |
| `efw_image_attach_signature` | `efw_image.h` | Stores caller-supplied signature bytes up to 64; sets `EFW_IMG_FLAG_SIGNED` |
| `efw_image_serialize` | `efw_image.h` | Writes exactly 156 little-endian bytes; reserved bytes zero |
| `efw_image_parse` | `efw_image.h` | Checks length, magic, header version 1, header size 156 and `sig_len` at most 64 |
| `efw_image_verify` | `efw_image.h` | Checks payload length against `image_size` and the SHA-256 digest |
| `efw_status_str` | `efw_types.h` | Static name for every status code; `ERR_UNKNOWN` otherwise |

The `efwtool` command line is a second interface:

```text
efwtool pack    <payload> <output> [--load ADDR] [--entry ADDR] [--version M.m.p] [--flags N]
efwtool inspect <image>
efwtool verify  <image>
```

ebuild's `package` command drives this command line (ebuild `ebuild/build/firmware_image.py` at `d30ae52`), so the CLI is a de facto cross-repository interface without an EC ID.

## Component diagram

```mermaid
flowchart TB
  subgraph PUB["include/efw (public API)"]
    T["efw_types.h: status codes, version macros"]
    S["efw_sha256.h"]
    C["efw_crc32.h"]
    I["efw_image.h: header v1, flags, sig types"]
  end
  subgraph SRC["src (static library efw)"]
    SC["efw_sha256.c"]
    CC["efw_crc32.c"]
    IC["efw_image.c: build, attach, serialize, parse, verify, status_str"]
  end
  TOOL["tools/efwtool/main.c"]
  TESTS["tests: unit, ABI pin, CLI checks"]
  EX["examples: stm32f4, esp32s3 verify snippets"]
  I --> S
  I --> T
  C --> T
  S --> T
  IC --> I
  SC --> S
  CC --> C
  TOOL --> IC
  TESTS --> IC
  TESTS --> SC
  TESTS --> CC
  TESTS --> EX
  EX --> IC
```

## Extension points

- **Header fields reserved for change.** The 30 `reserved` bytes at offsets 62 to 91 must be zero in version 1 ([`include/efw/efw_image.h`](../../include/efw/efw_image.h), `EFW_IMAGE_RESERVED`). eBoot's version 2 places `tlv_len` and `tlv_hash` there (eBoot `include/eos_image.h` at `37bab41`). Any change is an on-the-wire format change that must stay aligned with the EC16 authority.
- **Flags and signature type.** `EFW_IMG_FLAG_*` bits and `efw_sig_type_t` values are shared with eBoot ([`include/efw/efw_image.h`](../../include/efw/efw_image.h)); any new value must stay aligned with the EC16 authority.
- **Platform glue in examples.** `flash_map()` and `flash_unmap()` in [`examples/stm32f4/verify_stm32f4.c`](../../examples/stm32f4/verify_stm32f4.c) are overridable with macros so a host test can point them at a buffer.
- **Build options.** `EFW_BUILD_TESTS`, `EFW_BUILD_TOOLS`, `EFW_HARDENING`, `EFW_WERROR`, `EFW_SANITIZE` ([`CMakeLists.txt`](../../CMakeLists.txt)).
- **Transport interface (planned by the README).** The README roadmap plans transports implementing eBoot's `eos_fw_transport_ops_t`; no code exists ([`README.md`](../../README.md), "Roadmap").

## Current state

- Three library modules and one CLI, all C11, built as one static library and one executable ([`CMakeLists.txt`](../../CMakeLists.txt)).
- The image module mirrors eBoot's header field for field at version 1 and pins the byte layout in [`tests/test_abi.c`](../../tests/test_abi.c). eBoot carries a matching pin that duplicates eFirmware's numbers (eBoot `tests/unit/test_image_abi.c` at `37bab41`).
- No module stores state between calls; there are no globals in [`src/`](../../src) beyond constant tables.
- The examples are compiled on the host against stand-ins in [`tests/esp_idf_stub/`](../../tests/esp_idf_stub) or a test-owned buffer; they are not built for a device.

## Target state (v10.2.1)

| Target component | Responsibility | Source |
| --- | --- | --- |
| Header reader for every frozen version | Parse version 2 or reject it with a defined error, against shared good and bad vectors | ADR-205 clause 7, EC16, EI05 |
| `eos-updated` integration (with eBoot) | Z4 maintenance unit on the gateway: stage and install approved images; owner, backup, zone, readiness and restart in `gateway.units[]` of the EC01 profile | `architecture.md` §5.1, EI19 |
| Device-side update agent | Consumer of EC16 ("eFirmware update agent"); authenticated manifest, compatibility, rollback floor, staging, trial boot, confirm or recover | contract index EC16, `architecture.md` §10 |
| Programming and installation contract | EC09 co-producer with eBoot; uses the single programming owner from EI21 | EC09, EI10, ADR-205 decision 6 |
| Update code received from eAI | A home for the update code that moves out of eAI | ADR-207 decision 4, EI20 |

The design does not say whether the device-side update agent and `eos-updated` are one component or two, or which repository hosts the gateway unit's code (`architecture.md` §5.1 names "eFirmware and eBoot integration"). That choice belongs in the EI19 design record.

## Gaps

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| No reader for header version 2 and no frozen-version vectors | [`src/efw_image.c`](../../src/efw_image.c), [`tests/test_abi.c`](../../tests/test_abi.c) | EI05 |
| No update agent or `eos-updated` component; host for the gateway unit undecided | [`README.md`](../../README.md) "Not started"; `architecture.md` §5.1 | EI19 |
| No receiving location for update code moved from eAI | No module or plan in this repository | EI20 |
| `efwtool` CLI consumed by ebuild without a versioned contract or pinned revision | ebuild `ebuild/deps/__init__.py` (branch `master`) at `d30ae52` | EB:B01 |
| No named owner and backup | [`CODEOWNERS`](../../CODEOWNERS) uses a team; backlog `backup_owner` is null for every eFirmware item | OD-7 |
| README says eFirmware "owns the firmware image format and packaging"; the design names one EC16 authority through the EI05 ADR | [`README.md`](../../README.md), "Where it fits in EoS"; ADR-205 ratification row for eFirmware | EI05 |
| Public headers carry "ISO/IEC 25000 \| ISO/IEC/IEEE 15288:2023" tags with no conformance evidence in the repository | [`include/efw/efw_image.h`](../../include/efw/efw_image.h) line 3, [`include/efw/efw_types.h`](../../include/efw/efw_types.h) line 3 | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
