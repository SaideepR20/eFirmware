# eFirmware: Component design

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

## Component table

Owner is taken from [`CODEOWNERS`](../../CODEOWNERS). Named owners and backups are open decision OD-7. "Design home" says where the organisation design places the responsibility (catalog cluster, register entry or ADR); "none" means the design does not place it in eFirmware.

| # | Component | Path | Responsibility | Owner | Design home |
| --- | --- | --- | --- | --- | --- |
| S1 | Types and status codes | [`include/efw/efw_types.h`](../../include/efw/efw_types.h); `efw_status_str()` in [`src/efw_image.c`](../../src/efw_image.c) | Status codes `EFW_OK` to `EFW_ERR_DEBUG_LOCKED` (0 to -18) numbered like eBoot's `eos_types.h`; version packing `0xMMmmpppp` | `@embeddedos-org/maintainers` | EC17 (status and error), EC16 (version field) |
| S2 | SHA-256 | [`include/efw/efw_sha256.h`](../../include/efw/efw_sha256.h), [`src/efw_sha256.c`](../../src/efw_sha256.c) | Streaming FIPS 180-4 digest; constant-time `efw_sha256_equal()` | `@embeddedos-org/maintainers` | EC16 digest field; flow F19 "verified metadata/digest" |
| S3 | CRC-32 | [`include/efw/efw_crc32.h`](../../include/efw/efw_crc32.h), [`src/efw_crc32.c`](../../src/efw_crc32.c) | Table-free CRC-32/ISO-HDLC; not used by the image path | `@embeddedos-org/maintainers` | none (no consumer in the design) |
| S4 | Image container | [`include/efw/efw_image.h`](../../include/efw/efw_image.h), [`src/efw_image.c`](../../src/efw_image.c) | Build, attach signature, serialise, parse and verify the 156-byte header version 1 | `@embeddedos-org/maintainers` | Catalog "Firmware/OTA/flashing"; EC16 producer |
| S5 | `efwtool` | [`tools/efwtool/main.c`](../../tools/efwtool/main.c) | Host CLI `pack`, `inspect`, `verify`; 64 MiB payload limit; strict argument parsing | `@embeddedos-org/maintainers` | End-to-end stage 4 (packaging); no EC row (gap 22) |
| S6 | Build system | [`CMakeLists.txt`](../../CMakeLists.txt), [`tools/efwtool/CMakeLists.txt`](../../tools/efwtool/CMakeLists.txt) | One static library, one tool, five options, warning and hardening flags | `@embeddedos-org/maintainers` | Diagram 05 node `FW`; catalog "Build/SDK/CI" (ebuild drives it) |
| S7 | Test harness and suites | [`tests/`](../../tests) | Dependency-free checks; ABI pin; CLI checks in CMake script mode; ESP-IDF stand-ins | `@embeddedos-org/maintainers` | ADR-208 evidence; EC16 negative tests (partial) |
| S8 | STM32F4 example | [`examples/stm32f4/`](../../examples/stm32f4) | Pack script with load `0x08010000`; memory-mapped verify snippet | `@embeddedos-org/maintainers` | none directly; illustrates the EC16 consumer side |
| S9 | ESP32-S3 example | [`examples/esp32s3/`](../../examples/esp32s3) | Pack script with load `0x10000`; verify through `spi_flash_mmap()` | `@embeddedos-org/maintainers` | none directly |
| S10 | Board geometry files | [`boards/`](../../boards) | YAML geometry and proposed slot regions for NuMaker-GestureAI-M55M1 and ESP32-S31 | `@embeddedos-org/maintainers` | none: ADR-206 decision 1 homes board facts in ePhysicalAI-PCB-Hardware-Designs (gap 18) |
| S11 | Board profiles | [`docs/board-profiles/`](../../docs/board-profiles) | Proposed flash maps, boot flow, TrustZone split, model slot | `@embeddedos-org/maintainers` | Partly: slot concepts match HW18 and hardware reference §5.3; board facts and boot flow do not belong here (gap 18) |
| S12 | Vendor bring-up notes | [`docs/esp-idf-v6.1-bringup.md`](../../docs/esp-idf-v6.1-bringup.md), [`docs/esp32-p4-lp-spi-errata.md`](../../docs/esp32-p4-lp-spi-errata.md), [`docs/npu-interconnect-direction.md`](../../docs/npu-interconnect-direction.md) | ESP-IDF baseline, peripheral errata, accelerator HAL guidance | `@embeddedos-org/maintainers` | none: ADR-206 decision 3 homes HAL and drivers in eos (gap 19) |
| S13 | CI workflows and PR template | [`.github/workflows/`](../../.github/workflows), [`.github/PULL_REQUEST_TEMPLATE.md`](../../.github/PULL_REQUEST_TEMPLATE.md) | Build, test, sanitizers, round trips, workflow guard, linked-issue policy | `@srpatcha` per [`CODEOWNERS`](../../CODEOWNERS) for workflows | Allowlisted workflows; flow F31 deny |
| S14 | Wiki pages | [`docs/wiki/`](../../docs/wiki) | Navigation pages for the GitHub wiki | `@embeddedos-org/maintainers` | not applicable |
| S15 | Agent and process documents | [`.ai/`](../../.ai), [`AGENTS.md`](../../AGENTS.md), [`CLAUDE.md`](../../CLAUDE.md), [`HANDOFF.md`](../../HANDOFF.md), [`MEMORY.md`](../../MEMORY.md), [`MODES.md`](../../MODES.md), [`ORCHESTRATION.md`](../../ORCHESTRATION.md), [`QUALITY.md`](../../QUALITY.md), [`TASKS.md`](../../TASKS.md) | Roles, handoffs and working rules for agents and maintainers | `@embeddedos-org/maintainers` | ADR-205 decision 9 constrains agents; not otherwise placed |
| S16 | Policy and status documents | [`README.md`](../../README.md), [`SECURITY.md`](../../SECURITY.md), [`CONTRIBUTING.md`](../../CONTRIBUTING.md), [`TESTING.md`](../../TESTING.md), [`VERIFY.md`](../../VERIFY.md), [`CHANGELOG.md`](../../CHANGELOG.md), [`CODEOWNERS`](../../CODEOWNERS), [`LICENSE`](../../LICENSE) | Public status, threat model, contribution and review rules | `@embeddedos-org/maintainers` | EI16 claims rule; template rule 2 |
| S17 | Machine-readable documentation index | [`llms.txt`](../../llms.txt), [`llms-full.txt`](../../llms-full.txt) | Index and concatenation of documents for tools | `@embeddedos-org/maintainers` | EI33 names the `.github` llms.txt drift check as unowned |

## Subsystems

Each subsection gives path, responsibility, public interface (names read from the code), internal structure, dependencies, the tests that exist for it, and its design home.

### S1 Types and status codes

- **Path:** [`include/efw/efw_types.h`](../../include/efw/efw_types.h); `efw_status_str()` in [`src/efw_image.c`](../../src/efw_image.c).
- **Responsibility:** the scalar types, the status-code space and the version encoding shared by every module and by eBoot.
- **Public interface:** macros `EFW_OK` and `EFW_ERR_GENERIC` to `EFW_ERR_DEBUG_LOCKED` (19 values, 0 to -18); `const char *efw_status_str(int status)`; `EFW_VERSION_MAKE(major, minor, patch)`, `EFW_VERSION_MAJOR(v)`, `EFW_VERSION_MINOR(v)`, `EFW_VERSION_PATCH(v)` (8-bit major, 8-bit minor, 16-bit patch).
- **Internal structure:** header-only except `efw_status_str()`, a `switch` that returns a static string and `"ERR_UNKNOWN"` for any other value. The header comment states that the numbering is "identical to eos_types.h" so a status "may cross the eFirmware/eBoot boundary unchanged".
- **Dependencies:** `<stddef.h>`, `<stdint.h>`.
- **Tests:** `efw_image` checks the status strings ([`tests/test_image.c`](../../tests/test_image.c), section "status strings"); the version round trip through the packing macros is checked in the same file.
- **Design home:** EC17 needs namespaced codes, retryability and an unknown-code rule ([eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26)).

### S2 SHA-256

- **Path:** [`include/efw/efw_sha256.h`](../../include/efw/efw_sha256.h), [`src/efw_sha256.c`](../../src/efw_sha256.c).
- **Responsibility:** the only digest used by the image container and `efwtool`.
- **Public interface:** `efw_sha256_ctx_t` (`state[8]`, `bitlen`, `buf[64]`, `buf_len`); `efw_sha256_init()`, `efw_sha256_update()`, `efw_sha256_final()`, one-shot `efw_sha256()`, and `efw_sha256_equal()` (returns non-zero when equal); constants `EFW_SHA256_DIGEST_LEN` (32) and `EFW_SHA256_BLOCK_LEN` (64).
- **Internal structure:** the FIPS 180-4 round constants `K[64]` and a static `sha256_compress()`; `efw_sha256_final()` pads, writes the big-endian digest and clears the context with `memset`. `efw_sha256_equal()` ORs the byte differences over all 32 bytes before deciding.
- **Dependencies:** `<string.h>` only.
- **Tests:** [`tests/test_sha256.c`](../../tests/test_sha256.c): NIST example vectors, padding lengths 55, 56 and 64, byte-at-a-time streaming equivalence, one million `a`, constant-time comparison correctness (first-byte and last-byte difference), zero-length update. CI cross-checks the digest against `sha256sum` (job `round-trip` in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)).
- **Design home:** EC16 digest field; the integrity half of flow F19.

### S3 CRC-32

- **Path:** [`include/efw/efw_crc32.h`](../../include/efw/efw_crc32.h), [`src/efw_crc32.c`](../../src/efw_crc32.c).
- **Responsibility:** a CRC-32/ISO-HDLC primitive. Neither the image container nor `efwtool` calls it ([`README.md`](../../README.md), "What is implemented").
- **Public interface:** `uint32_t efw_crc32_update(uint32_t crc, const void *data, size_t len)` (pass 0 for the first chunk) and `uint32_t efw_crc32(const void *data, size_t len)`.
- **Internal structure:** bitwise loop with polynomial `0xEDB88320`; no lookup table, chosen to save flash ([`src/efw_crc32.c`](../../src/efw_crc32.c) file comment; [`TASKS.md`](../../TASKS.md) "Decisions").
- **Dependencies:** none beyond `<stdint.h>` and `<stddef.h>`.
- **Tests:** [`tests/test_crc32.c`](../../tests/test_crc32.c): published check values, every chunk boundary, NULL with zero length, single-bit change.
- **Design home:** none. `EFW_SIG_CRC32` exists as a `sig_type` value shared with eBoot ([`include/efw/efw_image.h`](../../include/efw/efw_image.h)), but no code here produces a CRC signature.

### S4 Image container

- **Path:** [`include/efw/efw_image.h`](../../include/efw/efw_image.h), [`src/efw_image.c`](../../src/efw_image.c).
- **Responsibility:** the on-flash header format at version 1 and the integrity check of a payload against it.
- **Public interface:** constants `EFW_IMAGE_MAGIC` (`0x454F5349`, "EOSI"), `EFW_IMAGE_HDR_VERSION` (1), `EFW_IMAGE_HDR_SIZE` (156), `EFW_IMAGE_SIG_MAX` (64), `EFW_IMAGE_RESERVED` (30); flags `EFW_IMG_FLAG_ENCRYPTED`, `_COMPRESSED`, `_DEBUG`, `_RTOS`, `_LINUX`, `_SIGNED`, `_HASH_SHA256` (bits 0 to 6); `efw_sig_type_t` (`EFW_SIG_NONE`, `EFW_SIG_CRC32`, `EFW_SIG_SHA256`, `EFW_SIG_ED25519`, `EFW_SIG_ECDSA`); types `efw_image_header_t` and `efw_image_params_t`; functions `efw_image_build()`, `efw_image_attach_signature()`, `efw_image_serialize()`, `efw_image_parse()`, `efw_image_verify()`.
- **Internal structure:** static `put_u16`, `put_u32`, `get_u16`, `get_u32` write and read each field byte by byte in little-endian order, so the wire format never depends on host struct padding. `efw_image_build()` zeroes the header, fills it from the parameters and hashes the payload. `efw_image_parse()` runs its header checks in a fixed order before it writes the caller's header (diagram below). `efw_image_verify()` checks the length, then the digest with `efw_sha256_equal()`.
- **Dependencies:** S1, S2, `<string.h>`.
- **Tests:** [`tests/test_image.c`](../../tests/test_image.c) (build, argument rejection, empty payload, serialise and parse round trip, documented byte offsets, reserved bytes zero, every single-bit payload flip, malformed headers, signature attach including the size limit and zero padding); [`tests/test_abi.c`](../../tests/test_abi.c) (field offsets, total size, field widths, shared constants, serialised bytes against the struct).
- **Design home:** EC16 producer; catalog "Firmware/OTA/flashing" (packaging half). Version 2 is not read (EI05).

```mermaid
flowchart TD
  IN["efw_image_parse(buf, len, out)"] --> CHK{"fixed-order header checks in src/efw_image.c"}
  CHK -->|"missing argument or bad field"| EI["EFW_ERR_INVALID"]
  CHK -->|"too short or wrong magic"| EN["EFW_ERR_NO_IMAGE"]
  CHK -->|"unsupported header version"| EV["EFW_ERR_VERSION"]
  CHK -->|"all checks pass"| OK["copy fields to *out, EFW_OK"]
```

### S5 `efwtool`

- **Path:** [`tools/efwtool/main.c`](../../tools/efwtool/main.c), built by [`tools/efwtool/CMakeLists.txt`](../../tools/efwtool/CMakeLists.txt).
- **Responsibility:** the host packaging and checking tool that developers, CI and ebuild call.
- **Public interface:** `efwtool pack <payload> <output> [--load ADDR] [--entry ADDR] [--version M.m.p] [--flags N]`, `efwtool inspect <image>`, `efwtool verify <image>`; exit codes 0, 1 and 2 (ERROR-HANDLING). The `inspect` output is one `name value` line per field (`magic`, `hdr_version`, `hdr_size`, `image_size`, `load_addr`, `entry_addr`, `image_version`, `flags`, `sha256`, `sig_type`, `sig_len`, `file_size`); CI parses the `sha256` line. There is no option to attach a signature.
- **Internal structure:** `main()` dispatches to `cmd_pack()`, `cmd_inspect()` or `cmd_verify()`. Helpers: `read_file()` (size-limited whole-file read), `parse_u32()` (`strtoull` base 0, whole string, at most 32 bits, first character a digit), `parse_version()` (`sscanf` with `%n`, exactly `M.m.p`, 8/8/16-bit ranges), `load_image()` (read plus `efw_image_parse()`), `print_hex()`. Limits `EFW_TOOL_MAX_PAYLOAD` (64 MiB) and `EFW_TOOL_MAX_IMAGE` (64 MiB plus 156 bytes). The default image version is 0.1.0.
- **Dependencies:** S4 (through `efw`), the C standard library (`<errno.h>`, `<stdio.h>`, `<stdlib.h>`, `<string.h>`).
- **Tests:** 12 ctest entries in [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt) driven by [`tests/efwtool_cli.cmake`](../../tests/efwtool_cli.cmake) (one accepted argument set and ten rejected values, each checking exit code 2, the `bad <option>` message and that no image was written) and [`tests/efwtool_max_size.cmake`](../../tests/efwtool_max_size.cmake) (a 67,108,864-byte payload through `pack`, `inspect` and `verify`); CI jobs `round-trip` and `stm32f4-example`.
- **Design home:** stage 4 packaging. ebuild drives it from `ebuild/build/firmware_image.py`; the command line has no EC row (gap 22).

```mermaid
flowchart LR
  M["main(argc, argv)"] -->|"pack"| P["cmd_pack"]
  M -->|"inspect"| I["cmd_inspect"]
  M -->|"verify"| V["cmd_verify"]
  M -->|"other or none"| U["usage(), exit 2"]
  P --> PA["parse_u32 / parse_version"]
  P --> RF["read_file(limit 64 MiB)"]
  P --> B["efw_image_build + efw_image_serialize"]
  I --> L["load_image: read_file(limit 64 MiB + 156) + efw_image_parse"]
  V --> L
  V --> VR["efw_image_verify"]
```

### S6 Build system

- **Path:** [`CMakeLists.txt`](../../CMakeLists.txt), [`tools/efwtool/CMakeLists.txt`](../../tools/efwtool/CMakeLists.txt), [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt).
- **Responsibility:** one CMake project (`eFirmware`, `VERSION 0.1.0`, `LANGUAGES C`) producing `efw`, `efwtool` and the tests.
- **Public interface:** options `EFW_BUILD_TESTS` (default ON unless `CMAKE_CROSSCOMPILING`), `EFW_BUILD_TOOLS` (ON), `EFW_HARDENING` (ON), `EFW_WERROR` (ON), `EFW_SANITIZE` (OFF); target `efw` with `PUBLIC` include directory `include/`; target `efwtool`.
- **Internal structure:** C11 required; GCC and Clang get `-Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wsign-conversion -Wstrict-prototypes -Wmissing-prototypes` (and `-Werror`), MSVC gets `/W4` (and `/WX`); hardening adds `-fstack-protector-strong` and `_FORTIFY_SOURCE=2` outside Debug; sanitizers add `-fsanitize=address,undefined` on non-cross GCC or Clang builds. `C_VISIBILITY_PRESET hidden` on `efw`. A configure summary prints every option.
- **Dependencies:** CMake 3.15 or later; a C11 compiler.
- **Tests:** every CI build exercises it; there is no dedicated test of the options.
- **Design home:** diagram 05 node `FW`. No cross-compile toolchain file or target is in the repository ([eFirmware#25](https://github.com/embeddedos-org/eFirmware/issues/25)). The project version is the only version source; no release consumes it yet (EI27).

### S7 Test harness and suites

- **Path:** [`tests/`](../../tests).
- **Responsibility:** the evidence for every implemented claim in [`README.md`](../../README.md).
- **Public interface:** ctest names `efw_sha256`, `efw_crc32`, `efw_image`, `efw_abi`, `efw_example_esp32s3`, `efw_example_stm32f4`, `efwtool_pack_accepts_valid_args`, ten `efwtool_pack_rejects_*` entries and `efwtool_max_size_payload_round_trip` (18 in total).
- **Internal structure:** [`tests/efw_test.h`](../../tests/efw_test.h) provides `EFW_CHECK`, `EFW_CHECK_EQ_INT`, `EFW_CHECK_MEM_EQ` and `EFW_TEST_REPORT` over two static counters; each binary exits non-zero on any failed check. The example tests `#include` the example source: [`tests/test_example_esp32s3.c`](../../tests/test_example_esp32s3.c) supplies `esp_partition_find_first`, `spi_flash_mmap` and `spi_flash_munmap` stand-ins over a 4 KiB buffer and counts live mappings and wrong-handle unmaps; [`tests/test_example_stm32f4.c`](../../tests/test_example_stm32f4.c) points `flash_map()` at a test-owned slot and exercises the slot-length bound. [`tests/esp_idf_stub/`](../../tests/esp_idf_stub) holds the two stand-in headers.
- **Dependencies:** S1 to S5, S8, S9; CMake script mode for the CLI checks.
- **Tests:** this is the test subsystem; CI runs it in six build configurations plus a sanitizer build ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)).
- **Design home:** ADR-208 evidence. No shared EC16 vectors with eBoot (EI05), no typed receipts (EI28).

```mermaid
flowchart LR
  subgraph UNIT["Unit programs"]
    T1["efw_sha256"]
    T2["efw_crc32"]
    T3["efw_image"]
    T4["efw_abi"]
  end
  subgraph EXT["Example programs"]
    T5["efw_example_stm32f4"]
    T6["efw_example_esp32s3 + esp_idf_stub"]
  end
  subgraph CLI["CMake script checks"]
    T7["efwtool_pack_accepts_valid_args"]
    T8["efwtool_pack_rejects_* (10)"]
    T9["efwtool_max_size_payload_round_trip"]
  end
  T1 --> S2["S2 SHA-256"]
  T2 --> S3["S3 CRC-32"]
  T3 --> S4["S4 image container"]
  T4 --> S4
  T5 --> S8["S8 STM32F4 example"]
  T6 --> S9["S9 ESP32-S3 example"]
  T7 --> S5["S5 efwtool"]
  T8 --> S5
  T9 --> S5
```

### S8 STM32F4 example

- **Path:** [`examples/stm32f4/`](../../examples/stm32f4) (`pack-stm32f4.sh`, `verify_stm32f4.c`, `README.md`).
- **Responsibility:** show how a device maps an application slot and checks an image before handing it to eBoot.
- **Public interface:** `int verify_stm32f4_image(void)` (0 when verified, -1 otherwise); overridable macros `STM32F4_FLASH_BASE` (`0x08000000`), `STM32F4_APP_OFFSET` (`0x00010000`, first 64 KiB reserved for eBoot), `STM32F4_APP_MAX_LEN` (`0x00070000`); `pack-stm32f4.sh <payload> <output> [--version] [--load] [--entry]` with defaults load `0x08010000`, entry `0x08010100`, version `0.0.0`, and `EFWTOOL` override.
- **Internal structure:** `flash_map()` and `flash_unmap()` helpers; parse, slot-length bound, digest verify, then one `printf` line per outcome.
- **Dependencies:** S4; a memory-mapped flash.
- **Tests:** `efw_example_stm32f4`; CI job `stm32f4-example` runs the pack script and checks the load address in the `inspect` output.
- **Design home:** illustrates the EC16 consumer side. It is not the device-side update agent and does not write flash.

### S9 ESP32-S3 example

- **Path:** [`examples/esp32s3/`](../../examples/esp32s3) (`pack-esp32s3.sh`, `verify_esp32s3.c`, `README.md`).
- **Responsibility:** the same check on ESP-IDF, through the SPI-flash mmap API.
- **Public interface:** `int verify_esp32s3_image(void)`; `pack-esp32s3.sh` with defaults load and entry `0x10000` (factory application partition offset in the default ESP-IDF partition table).
- **Internal structure:** `flash_map()` calls `esp_partition_find_first(ESP_PARTITION_TYPE_APP, ESP_PARTITION_SUBTYPE_APP_FACTORY, ...)` and `spi_flash_mmap()`, keeping the `spi_flash_mmap_handle_t` in a static; `flash_unmap()` releases the mapping by that handle.
- **Dependencies:** S4; ESP-IDF on a device; the stand-ins in [`tests/esp_idf_stub/`](../../tests/esp_idf_stub) on the host.
- **Tests:** `efw_example_esp32s3`. No CI job packs with this script.
- **Design home:** none directly. The ESP-IDF version it targets is inconsistent with the bring-up note (gap 24; the CI part is eFirmware#25).

### S10 Board geometry files

- **Path:** [`boards/numaker-gestureai-m55m1.yaml`](../../boards/numaker-gestureai-m55m1.yaml), [`boards/esp32-s31.yaml`](../../boards/esp32-s31.yaml).
- **Responsibility:** machine-readable copies of the board profiles.
- **Public interface:** top-level keys `board`, `vendor`, `mcu`, `cpu`, `memory`, `flash` (`geometry`, `regions[]` with `name`, `offset`, `size`, `trustzone`, `image` or `holds`), `security`; the M55M1 file adds `npu`, `sram_partition_proposal`, `model_slot` and `peripherals`; the ESP32-S31 file adds `radios`, `wired`, `io`, `kits`, `toolchain` and keeps `flash.regions` empty until the vendor publishes the geometry.
- **Internal structure:** two independent files; no schema.
- **Dependencies:** none. No code, test or workflow reads them (`rg` over [`src/`](../../src), [`tools/`](../../tools), [`tests/`](../../tests) and [`.github/`](../../.github) finds no reference).
- **Tests:** none.
- **Design home:** none in eFirmware. ADR-206 decision 1 says board descriptors are derived from ePhysicalAI-PCB-Hardware-Designs and carry its board ID; EI34 lists eos, EoSim and eBoot only (gap 18).

### S11 Board profiles

- **Path:** [`docs/board-profiles/README.md`](../../docs/board-profiles/README.md), [`numaker-gestureai-m55m1.md`](../../docs/board-profiles/numaker-gestureai-m55m1.md), [`esp32-s31.md`](../../docs/board-profiles/esp32-s31.md).
- **Responsibility:** per-board design notes in a fixed eight-part format with a "sourcing rule" (vendor facts marked sourced; eFirmware layouts marked proposed; unsourced geometry stays a stub).
- **Public interface:** documents only. The M55M1 profile proposes an eBoot secure loader region (128 KiB), Slot A and Slot B (832 KiB each, `efw_image`), and a 256 KiB update-state region holding the slot-active flag, trial-boot counter and model manifest; a boot flow with trial boot and fallback; an SRAM split proposal; and a microSD model slot with `<model-name>-<target>.efwmodel` files. The ESP32-S31 profile keeps flash map, security partitioning and slot layout as stubs.
- **Internal structure:** README plus one file per board, mirrored by S10.
- **Dependencies:** S4 (slot images are `efw_image`), eBoot (boot flow), vendor sources listed in each profile.
- **Tests:** none; no code uses the layouts ([`README.md`](../../README.md), "Design notes only").
- **Design home:** the A/B slot and trial-boot concepts match register HW18 and hardware reference §5.3; the board facts, the boot-flow description of eBoot's behaviour and the model slot are not placed in eFirmware by the design (gaps 18 and 21).

```mermaid
flowchart LR
  subgraph FLASH["M55M1 2 MiB internal flash (proposed, not used by code)"]
    L0["0x000000-0x01FFFF: eBoot secure loader, 128 KiB"]
    SA["0x020000-0x0EFFFF: Slot A efw_image, 832 KiB"]
    SB["0x0F0000-0x1BFFFF: Slot B efw_image, 832 KiB"]
    US["0x1C0000-0x1FFFFF: update state, 256 KiB"]
  end
  SD[("microSD: model files .efwmodel")]
  L0 -->|"select active slot"| SA
  L0 -->|"fallback"| SB
  US -->|"slot-active flag, trial counter"| L0
  US -->|"model manifest"| SD
```

### S12 Vendor bring-up notes

- **Path:** [`docs/esp-idf-v6.1-bringup.md`](../../docs/esp-idf-v6.1-bringup.md), [`docs/esp32-p4-lp-spi-errata.md`](../../docs/esp32-p4-lp-spi-errata.md), [`docs/npu-interconnect-direction.md`](../../docs/npu-interconnect-direction.md).
- **Responsibility:** guidance for future Espressif bring-up (ESP-IDF v6.1 as the baseline, chip-revision naming, the S31 dual-core workaround), an LP-SPI peripheral advisory for ESP32-P4, and a direction note for the accelerator HAL.
- **Public interface:** documents only. The errata note itself states that eFirmware has no ESP32-P4 SPI code.
- **Internal structure:** three independent notes; the S31 profile and [`boards/esp32-s31.yaml`](../../boards/esp32-s31.yaml) cite the bring-up note.
- **Dependencies:** vendor release notes; eos board descriptors cited in the text.
- **Tests:** none.
- **Design home:** none in eFirmware. BSP, HAL, drivers and accelerator interfaces are homed in eos and eAI delegates (ADR-206 decision 3; catalog "BSP/HAL", "Drivers", "Accelerator worker") (gap 19).

### S13 CI workflows and pull-request template

- **Path:** [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml), [`.github/PULL_REQUEST_TEMPLATE.md`](../../.github/PULL_REQUEST_TEMPLATE.md).
- **Responsibility:** change control and automated evidence.
- **Public interface:** jobs `approval`, `workflow-guard`, `build-and-test`, `sanitizers`, `round-trip`, `stm32f4-example` in `ci.yml`; job `policy` in `pr-policy.yml`. The template requires a same-repository closing issue and a checklist item "Image-format compatibility with eBoot is preserved or explicitly documented".
- **Internal structure and commands:** see EXECUTION-FLOW "Build, test and release flow".
- **Dependencies:** the `.github` reusable workflows and `actions/checkout@v4` (DEPENDENCY-GRAPH).
- **Tests:** the workflow guard checks the file set against the organisation allowlist.
- **Design home:** allowlisted workflows (EI18, EB:B13); flow F31 deny (no secrets, read-only permissions).

### S14 Wiki pages

- **Path:** [`docs/wiki/`](../../docs/wiki) (`Home.md`, `Getting-Started.md`, `Development.md`, `FAQ.md`, `Security.md`, `_Sidebar.md`).
- **Responsibility:** navigation for the GitHub wiki.
- **Public interface:** documents only. [`docs/wiki/Home.md`](../../docs/wiki/Home.md) records an inspected source commit `8861142` and says the source tree is authoritative.
- **Dependencies and tests:** none.
- **Design home:** not applicable.

### S15 Agent and process documents

- **Path:** [`.ai/`](../../.ai) (ten role files: architect, backend, docs, frontend, performance, planner, release, reviewer, security, testing), [`AGENTS.md`](../../AGENTS.md), [`CLAUDE.md`](../../CLAUDE.md), [`HANDOFF.md`](../../HANDOFF.md), [`MEMORY.md`](../../MEMORY.md), [`MODES.md`](../../MODES.md), [`ORCHESTRATION.md`](../../ORCHESTRATION.md), [`QUALITY.md`](../../QUALITY.md), [`TASKS.md`](../../TASKS.md).
- **Responsibility:** working rules for agents and maintainers; [`TASKS.md`](../../TASKS.md) also carries the open task list and three recorded decisions.
- **Public interface:** documents only. [`AGENTS.md`](../../AGENTS.md) and [`CLAUDE.md`](../../CLAUDE.md) forbid new workflow files outside the allowlist; [`.ai/release.md`](../../.ai/release.md) forbids preparing a release with FAIL or NOT RUN items.
- **Dependencies and tests:** none.
- **Design home:** ADR-205 decision 9 keeps signing and irreversible programming out of reach of agents; these documents give agents no such role. The open tasks repeat the roadmap items that conflict with the design (EI33, gap 19).

### S16 Policy and status documents

- **Path:** [`README.md`](../../README.md), [`SECURITY.md`](../../SECURITY.md), [`CONTRIBUTING.md`](../../CONTRIBUTING.md), [`TESTING.md`](../../TESTING.md), [`VERIFY.md`](../../VERIFY.md), [`CHANGELOG.md`](../../CHANGELOG.md), [`CODEOWNERS`](../../CODEOWNERS), [`LICENSE`](../../LICENSE).
- **Responsibility:** public status, threat model, review triggers, test matrix, change history, review owners and licence.
- **Public interface:** documents only.
- **Dependencies and tests:** [`TESTING.md`](../../TESTING.md) and [`VERIFY.md`](../../VERIFY.md) describe tests that [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt) registers, with differing counts ([eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26)).
- **Design home:** EI16 claims rule and template rule 2. Reconciliation is in [README.md](README.md#repository-local-adrs-and-in-repository-design-documents).

### S17 Machine-readable documentation index

- **Path:** [`llms.txt`](../../llms.txt) (23 lines), [`llms-full.txt`](../../llms-full.txt) (393 lines).
- **Responsibility:** an index and a checked-in concatenation of the board profiles and bring-up notes for tools.
- **Public interface:** documents only. No workflow in this repository regenerates or checks it.
- **Design home:** EI33 records the `.github` llms.txt drift check as needing an owner.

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
| `efw_image_parse` | `efw_image.h` | Structural header checks (length, magic, version, sizes) before returning the header |
| `efw_image_verify` | `efw_image.h` | Checks payload length against `image_size` and the SHA-256 digest |
| `efw_status_str` | `efw_types.h` | Static name for every status code; `ERR_UNKNOWN` otherwise |

The `efwtool` command line is a second interface:

```text
efwtool pack    <payload> <output> [--load ADDR] [--entry ADDR] [--version M.m.p] [--flags N]
efwtool inspect <image>
efwtool verify  <image>
```

ebuild's `package` command drives this command line (ebuild `ebuild/build/firmware_image.py` at `d30ae52`, function `pack()` building the `efwtool pack` argument list), so the CLI is a de facto cross-repository interface without an EC ID (gap 22).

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
  DOCS["boards/ + docs/board-profiles: design notes, no code reads them"]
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
  DOCS -.->|"slot images are efw_image"| I
```

## Extension points

- **Header fields reserved for change.** The 30 `reserved` bytes at offsets 62 to 91 must be zero in version 1 ([`include/efw/efw_image.h`](../../include/efw/efw_image.h), `EFW_IMAGE_RESERVED`). eBoot's version 2 places `tlv_len` and `tlv_hash` there (eBoot `include/eos_image.h` at `37bab41`). Any change is an on-the-wire format change that must stay aligned with the EC16 authority.
- **Flags and signature type.** `EFW_IMG_FLAG_*` bits and `efw_sig_type_t` values are shared with eBoot ([`include/efw/efw_image.h`](../../include/efw/efw_image.h)); any new value must stay aligned with the EC16 authority.
- **Platform glue in examples.** `flash_map()` and `flash_unmap()` in [`examples/stm32f4/verify_stm32f4.c`](../../examples/stm32f4/verify_stm32f4.c) are overridable with macros so a host test can point them at a buffer.
- **Build options.** `EFW_BUILD_TESTS`, `EFW_BUILD_TOOLS`, `EFW_HARDENING`, `EFW_WERROR`, `EFW_SANITIZE` ([`CMakeLists.txt`](../../CMakeLists.txt)).
- **Transport interface (planned by the README).** The README roadmap plans transports implementing eBoot's `eos_fw_transport_ops_t`; no code exists ([`README.md`](../../README.md), "Roadmap"). In the design, the transport for flow F19 is "HTTPS or controlled offline import" and for flow F20 a "qualified install protocol".

## Current state

- Three library modules and one CLI, all C11, built as one static library and one executable ([`CMakeLists.txt`](../../CMakeLists.txt)).
- The image module mirrors eBoot's header field for field at version 1 and pins the byte layout in [`tests/test_abi.c`](../../tests/test_abi.c). eBoot carries a matching pin that duplicates eFirmware's numbers (eBoot `tests/unit/test_image_abi.c` at `37bab41`).
- No module stores state between calls; there are no globals in [`src/`](../../src) beyond constant tables.
- The examples are compiled on the host against stand-ins in [`tests/esp_idf_stub/`](../../tests/esp_idf_stub) or a test-owned buffer; they are not built for a device.
- Four document subsystems (S10 to S12, S17) describe board geometry and bring-up that no code here uses.

## Target state (v10.2.1)

| Target component | Responsibility | Source |
| --- | --- | --- |
| Header reader for every frozen version | Parse version 2 or reject it with a defined error, against shared good and bad vectors | ADR-205 clause 7, EC16, EI05 |
| `eos-updated` integration (with eBoot) | Z4 maintenance unit on the gateway: stage and install approved images; owner, backup, zone, readiness and restart in `gateway.units[]` of the EC01 profile; flows F18 to F21, deny flow F30 | `architecture.md` §5.1, EI19 |
| Device-side update agent | Consumer of EC16 ("eFirmware update agent"); authenticated manifest, compatibility, rollback floor, staging, trial boot, confirm or recover | contract index EC16, `architecture.md` §10, register B04, HW18, V1040 |
| Programming and installation contract | EC09 co-producer with eBoot; uses the single programming owner from EI21 | EC09, EI10, ADR-205 decision 6, register HW16 |
| Update code received from eAI | A home for the update code that moves out of eAI | ADR-207 decision 4, EI20 |
| Model and weight update share | The eFirmware part of "Model management" and V1020, not yet defined | catalog; register V1020 (gap 21) |

The design does not say whether the device-side update agent and `eos-updated` are one component or two, or which repository hosts the gateway unit's code (`architecture.md` §5.1 names "eFirmware and eBoot integration"). That choice belongs in the EI19 design record, and it depends on the zone question in gap 17.

## Gaps

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| No reader for header version 2 and no frozen-version vectors | [`src/efw_image.c`](../../src/efw_image.c), [`tests/test_abi.c`](../../tests/test_abi.c) | EI05 |
| No update agent or `eos-updated` component; host for the gateway unit undecided | [`README.md`](../../README.md) "Not started"; `architecture.md` §5.1 | EI19 |
| No receiving location for update code moved from eAI | No module or plan in this repository | EI20 |
| `efwtool` CLI consumed by ebuild without a versioned contract or pinned revision | ebuild `ebuild/deps/__init__.py` (branch `master`) at `d30ae52` | EB:B01 (pin); contract row: gap 22, tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| No named owner and backup | [`CODEOWNERS`](../../CODEOWNERS) uses a team; backlog `backup_owner` is null for every eFirmware item | OD-7 |
| README says eFirmware "owns the firmware image format and packaging"; the design names one EC16 authority through the EI05 ADR | [`README.md`](../../README.md), "Where it fits in EoS"; ADR-205 ratification row for eFirmware | EI05 |
| Public headers carry "ISO/IEC 25000 \| ISO/IEC/IEEE 15288:2023" tags with no conformance evidence in the repository | [`include/efw/efw_image.h`](../../include/efw/efw_image.h) line 3, [`include/efw/efw_types.h`](../../include/efw/efw_types.h) line 3 | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| Board descriptors and board profiles held here are not derived from the hardware repository and carry no board ID; ADR-206 decision 1 and EI34 do not list eFirmware; the design names no owner for per-board slot maps; neither board is an OD-6 option | [`boards/`](../../boards), [`docs/board-profiles/`](../../docs/board-profiles); ADR-206 decision 1; EI34 acceptance criteria; OD-6 options | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (gap 18, design package) |
| README roadmap item 4 and [`TASKS.md`](../../TASKS.md) plan "Board bring-up and peripheral drivers" here, and S12 holds HAL and driver bring-up notes; ADR-206 decision 3 homes HAL and drivers in `eos/hal` and `eos/drivers` | [`README.md`](../../README.md) "Roadmap" item 4; [`TASKS.md`](../../TASKS.md) "Open"; [`docs/esp32-p4-lp-spi-errata.md`](../../docs/esp32-p4-lp-spi-errata.md), [`docs/npu-interconnect-direction.md`](../../docs/npu-interconnect-direction.md) | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (gap 19) |
| "Byte-compatible with eBoot" wording remains after the README was corrected (closed [eFirmware#7](https://github.com/embeddedos-org/eFirmware/issues/7)) | [`include/efw/efw_image.h`](../../include/efw/efw_image.h) lines 9-11, [`include/efw/efw_types.h`](../../include/efw/efw_types.h) line 10, [`CLAUDE.md`](../../CLAUDE.md) line 10, [`CHANGELOG.md`](../../CHANGELOG.md) line 16, [`TASKS.md`](../../TASKS.md) line 5, [`docs/board-profiles/numaker-gestureai-m55m1.md`](../../docs/board-profiles/numaker-gestureai-m55m1.md), [`docs/board-profiles/esp32-s31.md`](../../docs/board-profiles/esp32-s31.md) | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (gap 20) |
