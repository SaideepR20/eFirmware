# eFirmware: Data flow

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

## Data objects and formats

| Object | Format | Defined in | Cross-repository contract |
| --- | --- | --- | --- |
| Payload | Opaque bytes, at most 64 MiB for `efwtool` | [`tools/efwtool/main.c`](../../tools/efwtool/main.c) (`EFW_TOOL_MAX_PAYLOAD`) | none |
| Image header | 156 bytes, little-endian, header version 1: magic `0x454F5349`, `hdr_version`, `hdr_size`, `image_size`, `load_addr`, `entry_addr`, `image_version`, `flags`, 32-byte SHA-256, `sig_type`, `sig_len`, 30 reserved bytes, 64-byte signature | [`include/efw/efw_image.h`](../../include/efw/efw_image.h), pinned by [`tests/test_abi.c`](../../tests/test_abi.c) | EC16 (authority to be named by the EI05 ADR) |
| Image file | Serialised header followed by the payload | [`tools/efwtool/main.c`](../../tools/efwtool/main.c) (`cmd_pack`) | EC16 |
| Parsed header | `efw_image_header_t` in memory | [`include/efw/efw_image.h`](../../include/efw/efw_image.h) | none |
| Payload digest | SHA-256, 32 bytes, stored at header offset 28 | [`src/efw_image.c`](../../src/efw_image.c) | EC16 |
| Signature bytes | Up to 64 bytes supplied by the caller with a `sig_type`; stored at header offset 92 | `efw_image_attach_signature()` in [`src/efw_image.c`](../../src/efw_image.c) | EC16 (signature semantics owned outside this repository) |
| Image version | `0xMMmmpppp` packed into a 32-bit field | `EFW_VERSION_MAKE` in [`include/efw/efw_types.h`](../../include/efw/efw_types.h) | EC16 |
| Status code | Signed integer, 0 to -18 | [`include/efw/efw_types.h`](../../include/efw/efw_types.h) | EC17 applies to runtime components; no mapping yet |
| `inspect` report | Plain text lines on standard output, one field per line | `cmd_inspect` in [`tools/efwtool/main.c`](../../tools/efwtool/main.c) | none; CI parses the `sha256` line ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), job `round-trip`) |
| Board geometry | YAML, design notes | [`boards/esp32-s31.yaml`](../../boards/esp32-s31.yaml), [`boards/numaker-gestureai-m55m1.yaml`](../../boards/numaker-gestureai-m55m1.yaml) | none; no code reads these files |

eBoot's header is version 2 and places `tlv_len` and `tlv_hash` in the bytes that version 1 keeps reserved (eBoot `include/eos_image.h` at `37bab41`). The README records this in its "Image format" section ([`README.md`](../../README.md)).

## Flow diagram

Current state. The dashed edge to eBoot is a manual flashing step outside this repository.

```mermaid
flowchart LR
  P[("payload.bin")] --> PACK["efwtool pack"]
  ARGS["--load, --entry, --version, --flags"] --> PACK
  PACK --> BUILD["efw_image_build: SHA-256 of payload"]
  BUILD --> SER["efw_image_serialize: 156 bytes LE"]
  SER --> IMG[("image file = header + payload")]
  IMG --> INS["efwtool inspect"]
  IMG --> VER["efwtool verify"]
  INS --> PARSE["efw_image_parse"]
  VER --> PARSE
  PARSE --> CHECK["efw_image_verify: length and digest"]
  CHECK --> OUT["exit code and text report"]
  IMG -.->|"st-flash, OpenOCD or esptool.py, manual"| FLASH[("device flash slot")]
  FLASH -.-> EXV["example verify snippet"]
  EXV -.-> EBOOT["eBoot boot path"]
```

Target flow (from `architecture.md` §10 and end-to-end flow stage 11), not implemented:

```mermaid
flowchart LR
  REL["signed release and release record"] --> MAN["authenticated manifest"]
  MAN --> UPD["eos-updated or device update agent (Z4)"]
  UPD --> COMPAT["compatibility, resources, rollback floor, security epoch"]
  COMPAT --> STAGE["stage to approved region"]
  STAGE --> TRIAL["trial boot by eBoot"]
  TRIAL --> CONF{"required function healthy?"}
  CONF -->|"yes"| COMMIT["confirm and write update ledger entry"]
  CONF -->|"no"| RECOVER["recover to authorized compatible set and write incident record"]
```

## Persistence

- **Files only.** `efwtool pack` writes one image file; `inspect` and `verify` read one file into memory ([`tools/efwtool/main.c`](../../tools/efwtool/main.c), `read_file`). No database, cache or configuration file exists.
- **Device flash.** The examples read an image from a memory-mapped slot and do not write flash ([`examples/stm32f4/verify_stm32f4.c`](../../examples/stm32f4/verify_stm32f4.c), [`examples/esp32s3/verify_esp32s3.c`](../../examples/esp32s3/verify_esp32s3.c)). Slot layouts, update-state regions and A/B schemes appear only in the proposed board profiles ([`docs/board-profiles/`](../../docs/board-profiles)).
- **CI artifacts.** No job uploads an artifact ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)).

## Provenance and evidence records produced

At `61e8827` the repository produces no provenance or evidence record:

- No component manifest, SBOM or provenance statement (EC07).
- No release record or signature over a release (ADR-205 decision 1, release signing authority).
- No typed test receipt (ADR-208 decision 2, EC06). CI reports the ctest exit status with `--no-tests=error` ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)); that is a pass or fail per job, not a receipt.
- The image header itself carries a payload digest and the version fields; that is integrity data inside the artifact, not provenance about how it was built.

## Current state

The repository moves data in one direction on a host: payload in, image file out, then a read-back check. All formats are fixed-size or line-based and defined in the headers listed above. Nothing crosses a network.

## Target state (v10.2.1)

- **EC16** names one header authority through the EI05 ADR and carries "header version, length, digest, signature, target ID, compatibility" with shared v1 and v2 vectors, and rejects a wrong version, key, length, digest or target (contract index, `minimum_semantics` and `negative_test`).
- **EC09** carries a programming request and an installation transaction with exact target and artifact, operation, maintenance authorisation, compatibility, trial and recovery, and target-ID readback (contract index).
- **ADR-205 and ADR-208 records.** Releases carry digests, a component manifest (EC07) and typed evidence; stage 11 outputs include an update ledger entry and an incident record on failure (end-to-end flow).

## Gaps

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| EC16 fields "target ID" and "compatibility" have no place in header version 1; version 2 is rejected | [`include/efw/efw_image.h`](../../include/efw/efw_image.h); contract index EC16 | EI05 |
| No EC09 programming request or installation transaction format | No such data object in [`include/efw/`](../../include/efw) | EI10 |
| No component manifest or provenance (EC07) | No release workflow in [`.github/workflows/`](../../.github/workflows) | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| No typed evidence receipts (ADR-208, EC06) | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) records job status only | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| Status codes not mapped to EC17 (namespace, retryability) | [`include/efw/efw_types.h`](../../include/efw/efw_types.h); EC17 home is open decision OD-4 | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
