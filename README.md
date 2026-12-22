# eFirmware

[![CI](https://github.com/embeddedos-org/eFirmware/actions/workflows/ci.yml/badge.svg)](https://github.com/embeddedos-org/eFirmware/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![C11](https://img.shields.io/badge/C-11-blue.svg)](https://en.wikipedia.org/wiki/C11_(C_standard_revision))

Firmware image toolkit for the EoS stack: a small C11 library and a host
utility (`efwtool`) that build, inspect and verify the firmware container that
[eBoot](https://github.com/embeddedos-org/eBoot) loads. The header has a slot
for a signature, but eFirmware does not create or check signatures.

> **Status: early.** One vertical slice is implemented and tested — the image
> container plus its SHA-256 and CRC-32 primitives, and the `efwtool` host
> utility. The device-side update agent, transports and board bring-up layers
> described in [Roadmap](#roadmap) are **not written yet**. The CI badge above
> reflects real workflow status; there is no coverage badge because coverage is
> not yet measured.

## Where it fits in EoS

eFirmware sits in the boot and firmware layer of EoS, next to eBoot. It owns
the firmware image format and packaging. eBoot owns boot policy and signature
checks. The planned device-side update path (staging, trial boot, recovery)
is meant to combine eFirmware packaging with eBoot activation, and is not
built yet.

## What is implemented

| Component | State | Evidence |
|---|---|---|
| `efw_sha256` — streaming SHA-256 (FIPS 180-4) | Working | 4 NIST vectors + streaming-equivalence and padding-boundary tests |
| `efw_crc32` — CRC-32/ISO-HDLC, table-free (a standalone primitive; the image container and `efwtool` use SHA-256) | Working | Published check values + chunk-boundary independence |
| `efw_image` — 156-byte container, header version 1 with the same field offsets as eBoot's header (eBoot accepts it only when Ed25519-signed; see [Image format](#image-format)) | Working | Round-trip, per-bit tamper detection, malformed-header rejection |
| `efwtool` — `pack` / `inspect` / `verify` | Working | ctest checks for argument parsing and the largest payload; end-to-end round trip in CI, cross-checked against `sha256sum` |
| Device-side verify examples for ESP32-S3 and STM32F4 ([`examples/`](examples)) | Example code | Both built and run on the host by ctest, against ESP-IDF stand-ins or a test-owned buffer; not run on hardware by CI |
| Board profiles for NuMaker-GestureAI-M55M1 and ESP32-S31 ([`docs/board-profiles/`](docs/board-profiles/README.md)) | Design notes only | Proposed flash and slot layouts (the ESP32-S31 flash map is a stub until Espressif publishes the geometry); no code uses them |
| Update agent, transports, board bring-up | **Not started** | — |

## Build

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel
ctest --test-dir build --output-on-failure --no-tests=error
```

Requires CMake 3.15+ and a C11 compiler to build. No external dependencies.
The `ctest --test-dir` commands in this repository's documentation need CMake
3.20+. An older `ctest` ignores `--test-dir`, looks for tests in the current
directory, finds none and exits 0 as if the suite passed; `--no-tests=error`
turns that into a failure from 3.17 on, and 3.15 and 3.16 ignore it too. With
CMake 3.15 to 3.19, run `ctest --output-on-failure` from inside the build
directory instead.

The suite registers 18 ctest tests: four unit-test programs (`efw_sha256`,
`efw_crc32`, `efw_image`, and `efw_abi`, which pins the header byte layout),
two host builds of the board examples, and twelve `efwtool` command-line
checks.

Tests are **on by default** for host builds and switch off only when
cross-compiling, where there is no machine to run them on. Warnings are errors
by default (`-Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wsign-conversion`).

| Option | Default | Effect |
|---|---|---|
| `EFW_BUILD_TESTS` | `ON` (host) | Build and register the ctest suite |
| `EFW_BUILD_TOOLS` | `ON` | Build the `efwtool` utility |
| `EFW_HARDENING` | `ON` | `-fstack-protector-strong`, `_FORTIFY_SOURCE=2` |
| `EFW_WERROR` | `ON` | Treat warnings as errors |
| `EFW_SANITIZE` | `OFF` | ASan + UBSan on host builds |

## Using efwtool

```sh
# Pack a payload into an image
./build/tools/efwtool/efwtool pack firmware.bin firmware.img \
    --load 0x08010000 --entry 0x08010100 --version 1.2.3

# Show the header
./build/tools/efwtool/efwtool inspect firmware.img

# Verify payload integrity against the header digest
./build/tools/efwtool/efwtool verify firmware.img && echo intact
```

`pack` also takes `--flags N` to set `EFW_IMG_FLAG_*` bits; it always adds
`EFW_IMG_FLAG_HASH_SHA256`. Numbers may be decimal, `0x` hex or leading-`0`
octal and must fit in 32 bits. `--version` must be exactly `M.m.p`. A malformed
value is refused with exit code 2 and no image is written. Payloads are
limited to 64 MiB.

`verify` exits non-zero on a digest mismatch, a length mismatch, or a
malformed header, so it can gate a release step directly.

## Board examples

| Example | What it shows |
|---|---|
| [`examples/stm32f4`](examples/stm32f4/README.md) | `pack-stm32f4.sh` packs with load `0x08010000` / entry `0x08010100`; `verify_stm32f4.c` parses and verifies the image straight from memory-mapped flash |
| [`examples/esp32s3`](examples/esp32s3/README.md) | `pack-esp32s3.sh` packs with load and entry `0x10000`; `verify_esp32s3.c` maps flash with the ESP-IDF `spi_flash_mmap()` API and verifies the image |

The pack scripts call the `efwtool` in `build/` by default; set `EFWTOOL` to
use a different binary. The flashing commands in the example READMEs
(`esptool.py`, `st-flash`, OpenOCD) are reference steps and are not run by CI.

## Image format

An image file is a 156-byte little-endian header followed by the payload. The
field offsets match `eos_image_header_t` in `eBoot/include/eos_image.h`, and
eBoot's `eos_image_parse_header()` accepts header version 1. What works
between the two today:

- **eBoot refuses an image that `efwtool pack` makes.** It has no signature
  (`sig_type` 0), and eBoot's `eos_image_verify_signature()` refuses every image
  that is not Ed25519-signed, with `EOS_ERR_SIGNATURE` (-4).
- **An Ed25519-signed eFirmware image passes eBoot's image checks** (header
  parse, payload integrity, signature). eFirmware does not sign (see
  [What this does not do](#what-this-does-not-do)), but you can sign outside
  and attach the signature with `efw_image_attach_signature()`.
  eBoot verifies the signature over header bytes 0..91, so those bytes must
  be final when you sign: attach a 64-byte placeholder first, which sets
  `sig_type` 3, `sig_len` 64 and `EFW_IMG_FLAG_SIGNED`, serialise, then sign the
  first 92 bytes and attach the real signature. The key must be one the eBoot
  build trusts.
- **eFirmware cannot read an eBoot-signed image.** eBoot's header is now
  version 2 (`EOS_IMAGE_HDR_VERSION 2`), which its signing tool
  `tools/sign_image.py` writes. Version 2 puts `tlv_len` and `tlv_hash` in
  the 30 bytes this format keeps as `reserved`, and signs the whole header
  prefix. `efw_image_parse()` accepts version 1 only, so `efwtool inspect` and
  `efwtool verify` reject such an image with `ERR_VERSION`.

| Offset | Size | Field | Notes |
|---|---|---|---|
| 0 | 4 | `magic` | `0x454F5349` ("EOSI") |
| 4 | 2 | `hdr_version` | `1` |
| 6 | 2 | `hdr_size` | `156` |
| 8 | 4 | `image_size` | Payload bytes, excluding the header |
| 12 | 4 | `load_addr` | |
| 16 | 4 | `entry_addr` | |
| 20 | 4 | `image_version` | `0xMMmmpppp` |
| 24 | 4 | `flags` | `EFW_IMG_FLAG_*` |
| 28 | 32 | `hash` | SHA-256 of the payload |
| 60 | 1 | `sig_type` | `efw_sig_type_t` |
| 61 | 1 | `sig_len` | Bytes of `signature` in use |
| 62 | 30 | `reserved` | Must be zero |
| 92 | 64 | `signature` | |

Changing any constant above is an on-the-wire format change and must be
matched in eBoot.

## What this does not do

Being explicit, because integrity and authenticity are easy to conflate:

- **`efw_image_verify()` checks integrity, not authenticity.** It confirms the
  payload matches the digest in its own header. An attacker who rewrites both
  the payload and the header passes this check.
- **No signing is implemented.** `efw_image_attach_signature()` stores a
  signature a caller computed elsewhere; nothing here generates or validates
  one. Callers that must reject unsigned images have to test
  `EFW_IMG_FLAG_SIGNED` and verify the signature with their own key material.
- **No anti-rollback.** `EFW_ERR_ANTI_ROLLBACK` exists for wire compatibility
  with eBoot; no version-monotonicity check is performed here.

## Roadmap

Not yet started, in dependency order:

1. Signature generation and verification (Ed25519), closing the authenticity gap.
2. Device-side update agent — slot management, staging, commit and rollback.
3. Transports implementing eBoot's `eos_fw_transport_ops_t` (UART XMODEM/YMODEM, USB DFU, network).
4. Board bring-up and peripheral drivers.
5. Anti-rollback and version policy.

## Layout

```
include/efw/        public headers (types, SHA-256, CRC-32, image)
src/                library implementation
tools/efwtool/      host utility
tests/              ctest suite, dependency-free harness, ESP-IDF stubs
examples/           ESP32-S3 and STM32F4 pack scripts and device-side verify code
boards/             machine-readable board geometry (YAML) matching the profiles
docs/               board profiles, bring-up notes, wiki pages
```

## Documentation

- [CHANGELOG.md](CHANGELOG.md) — what changed, including fixed defects.
- [SECURITY.md](SECURITY.md) — threat model, what is and is not mitigated,
  and how to report a vulnerability.
- [TESTING.md](TESTING.md) — how the test suite is organised.
- [docs/board-profiles/](docs/board-profiles/README.md) — per-board flash
  maps and slot layouts (proposed), with the sourcing rule they follow.
- [docs/esp-idf-v6.1-bringup.md](docs/esp-idf-v6.1-bringup.md) and
  [docs/esp32-p4-lp-spi-errata.md](docs/esp32-p4-lp-spi-errata.md) —
  Espressif bring-up notes. eFirmware has no ESP32-P4 code yet.
- [docs/wiki/](docs/wiki/Home.md) — navigation pages for the GitHub wiki.
- Public API reference: the Doxygen comments in [`include/efw/`](include/efw).

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Every change must keep `ctest` green
and the build warning-free; CI enforces both on Linux, macOS and Windows in
Debug and Release, plus an ASan/UBSan run.

## License

MIT — see [LICENSE](LICENSE). Copyright (c) 2024-2026 EmbeddedOS (EoS)
Research Foundation.
