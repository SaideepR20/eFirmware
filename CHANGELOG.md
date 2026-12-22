# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `efw_sha256` — streaming SHA-256 (FIPS 180-4) with constant-time digest
  comparison. Verified against four NIST vectors, a streaming-equivalence
  check, and the 55/56/63/64-byte padding boundaries.
- `efw_crc32` — CRC-32/ISO-HDLC, table-free. Verified against published check
  values and for chunk-boundary independence.
- `efw_image` — 156-byte firmware container, byte-compatible with eBoot's
  `eos_image_header_t`. Build, serialise, parse and verify, with rejection of
  malformed headers (bad magic, unknown header version, wrong header size,
  oversized `sig_len`) and per-bit payload tamper detection.
- `efwtool` — host utility with `pack`, `inspect` and `verify` subcommands.
- CI across Linux, macOS and Windows in Debug and Release, an ASan/UBSan job,
  and an end-to-end round trip that cross-checks the recorded digest against
  `sha256sum` and confirms a tampered image is rejected.

### Fixed

- A build configured without `CMAKE_BUILD_TYPE` (the plain
  `cmake -S <src> -B <build>` the example READMEs use) no longer fails on
  glibc hosts. `EFW_HARDENING` defined `_FORTIFY_SOURCE=2` for every
  configuration but Debug, including the empty one, which has no `-O`;
  glibc's `<features.h>` then warns that it needs optimisation, and
  `EFW_WERROR` made that fatal for every source file. It is now defined for
  Release, RelWithDebInfo and MinSizeRel only. A new `efw_build_flags` test
  fails wherever it reaches an unoptimised build.
- Both `ctest` invocations in CI now pass `--no-tests=error`. `ctest` exits 0
  when it finds no tests at all, so the six `build-and-test` matrix legs and
  the ASan/UBSan job reported the same green for "the suite passed" and for
  "there was no suite to run". The sibling repos already set the flag.
- `examples/stm32f4/verify_stm32f4.c` and `examples/esp32s3/verify_esp32s3.c`
  now bound the payload with `image_size > flash_len - EFW_IMAGE_HDR_SIZE`
  instead of `EFW_IMAGE_HDR_SIZE + image_size > flash_len`. On the 32-bit
  targets these examples are written for, that sum is evaluated in 32-bit
  arithmetic and wraps: an `image_size` of `0xFFFFFFFF` summed to 155, compared
  as "fits", and `efw_image_verify()` then hashed 4 GiB from 156 bytes into the
  slot — a 4 GiB out-of-bounds read in the pre-boot path, reached before any
  authenticity decision, so a corrupt or hostile image in the slot was enough
  to trigger it. `efw_image_parse()` has already required
  `flash_len >= EFW_IMAGE_HDR_SIZE` by that point, so the subtraction cannot
  underflow. A new `efw_example_stm32f4` test builds the example on the host
  against a buffer it owns; because a host `size_t` is 64-bit and so cannot
  show the wrap by itself, the test also reproduces the old and new comparisons
  in `uint32_t`.
- `efwtool pack` now refuses a malformed `--load`, `--entry`, `--flags` or
  `--version` value and exits 2 without writing an image. It used to keep the
  parsed prefix or truncate the value, and wrote an image with a wrong header
  field. `--load`, `--entry` and `--flags` must now be a single decimal, `0x`
  hex or leading-`0` octal number that fits in 32 bits; values that were
  accepted before and are now refused include trailing text (`0x0801000G`),
  more than 32 bits, a sign (`-1`, `+5`), spaces before or after the number,
  a bare `0x` (was 0) and `08`/`09` (were 0). `--version` must be exactly
  `M.m.p` (`1.2.3x` and `1.2.3.4` were read as 1.2.3).
- `efwtool inspect` and `efwtool verify` now open an image made from the
  largest payload `efwtool pack` accepts (64 MiB). They applied the 64 MiB
  limit to the whole file, header included, so an image whose payload was
  within 155 bytes of the limit was packed but then refused as too large.
- `examples/esp32s3/verify_esp32s3.c` now keeps the handle that
  `spi_flash_mmap()` returns and passes it to `spi_flash_munmap()`. It passed
  `NULL` for the handle, which ESP-IDF writes through, and then passed the
  mapped pointer to `spi_flash_munmap()`, which takes the handle, so the
  example did not compile against ESP-IDF's prototypes. A new
  `efw_example_esp32s3` test builds the example on the host against
  stand-ins for those calls.

### Not yet implemented

Signature generation and verification, the device-side update agent,
transports, board bring-up, and anti-rollback. See the README roadmap.
