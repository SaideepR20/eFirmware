# eFirmware: Data flow

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

## Data objects and formats

| Object | Format | Defined in | Cross-repository contract |
| --- | --- | --- | --- |
| Payload | Opaque bytes, at most 64 MiB (67,108,864 bytes) for `efwtool` | [`tools/efwtool/main.c`](../../tools/efwtool/main.c) (`EFW_TOOL_MAX_PAYLOAD`) | none |
| Image header | 156 bytes, little-endian, header version 1 (layout table below) | [`include/efw/efw_image.h`](../../include/efw/efw_image.h), pinned by [`tests/test_abi.c`](../../tests/test_abi.c) | EC16 (authority to be named by the EI05 ADR) |
| Image file | Serialised header followed by the payload; at most 64 MiB plus 156 bytes for `inspect` and `verify` | [`tools/efwtool/main.c`](../../tools/efwtool/main.c) (`cmd_pack`, `EFW_TOOL_MAX_IMAGE`) | EC16 |
| Parsed header | `efw_image_header_t` in memory | [`include/efw/efw_image.h`](../../include/efw/efw_image.h) | none |
| Build parameters | `efw_image_params_t` (`load_addr`, `entry_addr`, `image_version`, `flags`) | [`include/efw/efw_image.h`](../../include/efw/efw_image.h) | none |
| Payload digest | SHA-256, 32 bytes, stored at header offset 28 | [`src/efw_image.c`](../../src/efw_image.c) | EC16 |
| Signature bytes | Up to 64 bytes supplied by the caller with a `sig_type`; stored at header offset 92, zero-padded | `efw_image_attach_signature()` in [`src/efw_image.c`](../../src/efw_image.c) | EC16 (signature semantics owned outside this repository) |
| Image version | `0xMMmmpppp` packed into a 32-bit field; `efwtool` default 0.1.0 | `EFW_VERSION_MAKE` in [`include/efw/efw_types.h`](../../include/efw/efw_types.h) | EC16 |
| Status code | Signed integer, 0 to -18 | [`include/efw/efw_types.h`](../../include/efw/efw_types.h) | EC17 applies to runtime components; no mapping yet |
| `inspect` report | Plain text, one `name value` line per field: `magic`, `hdr_version`, `hdr_size`, `image_size`, `load_addr`, `entry_addr`, `image_version`, `flags`, `sha256`, `sig_type`, `sig_len`, `file_size` | `cmd_inspect` in [`tools/efwtool/main.c`](../../tools/efwtool/main.c) | none; CI parses the `sha256` line ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), job `round-trip`) and the load address ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), job `stm32f4-example`) (gap 22) |
| `verify` report | `<path>: OK (<n> bytes, sha256 <hex>)` on standard output, or `<path>: FAILED (<status name>)` on standard error | `cmd_verify` in [`tools/efwtool/main.c`](../../tools/efwtool/main.c) | none |
| Board geometry | YAML with `board`, `mcu`, `memory`, `flash.regions[]` (`name`, `offset`, `size`, `trustzone`, `image` or `holds`), `security`; design notes | [`boards/esp32-s31.yaml`](../../boards/esp32-s31.yaml), [`boards/numaker-gestureai-m55m1.yaml`](../../boards/numaker-gestureai-m55m1.yaml) | none; no code reads these files; ADR-206 places board facts in ePhysicalAI-PCB-Hardware-Designs (gap 18) |
| Model slot proposal | `model_slot` in the M55M1 YAML: microSD, FAT, `<model-name>-<target>.efwmodel`, manifest in the update-state region with a SHA-256 per entry | [`boards/numaker-gestureai-m55m1.yaml`](../../boards/numaker-gestureai-m55m1.yaml), [`docs/board-profiles/numaker-gestureai-m55m1.md`](../../docs/board-profiles/numaker-gestureai-m55m1.md) | none; EC11 is the model bundle contract (producers eAI and eLLM) (gap 21) |

Header version 1 layout, from [`include/efw/efw_image.h`](../../include/efw/efw_image.h):

| Offset | Size | Field | Written by `efw_image_build()` |
| --- | --- | --- | --- |
| 0 | 4 | `magic` | `0x454F5349` |
| 4 | 2 | `hdr_version` | 1 |
| 6 | 2 | `hdr_size` | 156 |
| 8 | 4 | `image_size` | payload length |
| 12 | 4 | `load_addr` | from parameters |
| 16 | 4 | `entry_addr` | from parameters |
| 20 | 4 | `image_version` | from parameters |
| 24 | 4 | `flags` | `EFW_IMG_FLAG_*` bits set at build time |
| 28 | 32 | `hash` | SHA-256 of the payload |
| 60 | 1 | `sig_type` | `EFW_SIG_NONE` until a signature is attached |
| 61 | 1 | `sig_len` | 0 until a signature is attached |
| 62 | 30 | `reserved` | zero |
| 92 | 64 | `signature` | zero until a signature is attached |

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
  IMG -->|"ebuild package (efwtool)"| EBUILD["ebuild artifact"]
```

Target flow (from `architecture.md` §10, end-to-end flow stage 11 and flow-matrix rows F18 to F21), not implemented:

```mermaid
flowchart LR
  REL["signed release and release record"] -->|"flow F19"| UPD["eos-updated (Z4)"]
  OPR["Z1 authorized operator"] -->|"flow F18: exact manifest, maintenance role"| UPD
  UPD --> COMPAT["compatibility, resources, rollback floor, security epoch"]
  COMPAT -->|"flow F20: qualified install"| STAGE["Z0 boot/update path: stage to approved region"]
  STAGE --> TRIAL["trial boot by eBoot"]
  TRIAL --> CONF{"required function healthy?"}
  CONF -->|"yes"| COMMIT["confirm and write update ledger entry"]
  CONF -->|"no"| RECOVER["recover to authorized compatible set and write incident record"]
  COMMIT -->|"flow F21: slot, version, health"| UPD
  RECOVER -->|"flow F21"| UPD
  ORD["Z2 ordinary workflow or Z3 agent"] -.-x|"flow F30: DENY"| UPD
```

## Flow-matrix rows

The rows of `baseline/flow-matrix.csv` that eFirmware takes part in, with the required authority and the negative acceptance copied from the matrix. The end-to-end flow's cross-stage authority table assigns flows F18, F20 and F30 to `updated` ("eFirmware and eBoot integration"); stage 11 lists flows F18 to F21 and F30; stage 8 lists flow F27.

| Flow | Source to destination | eFirmware's part | Required authority or constraint | Negative acceptance | State at `61e8827` |
| --- | --- | --- | --- | --- | --- |
| flow F18 | Z1 authorized operator to Z4 updated | Receiver (`updated`) | "exact manifest, maintenance role/mode, expiry" | "ordinary workflow/agent cannot activate" | Not implemented (EI19) |
| flow F19 | Z6 artifact service to Z4 updated | Receiver (`updated`) | "verified metadata/digest, size and trust epoch" | "wrong signer, corrupt/expired package" | Digest primitive only (`efw_image_verify()`); no metadata, size policy, signer or epoch handling |
| flow F20 | Z4 updated to Z0 boot/update path | Producer (`updated`), with eBoot on the device side | "independent verification, compatible safe maintenance state" | "interruption, denied mode, wrong board" | Not implemented; zone of the device side ambiguous (gap 17) |
| flow F21 | Z0 boot/update path to Z4 updated | Receiver (`updated`) | "actual slot/version/health trial result" | "restart or failure, reconcile then recover" | Not implemented |
| flow F24 | Z5 CI to Z5 independent signer | Producer of candidates and evidence (`ci.yml`) | "source digest, tests, role separation" | "unapproved candidate rejected; no key export" | No release lane ([eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24)) |
| flow F25 | Z5 independent signer to Z6 artifact service | Upstream of flow F19; the image is the artifact | "signed manifest and actual artifact digest" | "consumer verification failure" | Not implemented (no release) |
| flow F27 | Z4 factory role to Z1 enrollment | None; EC09 programming precedes it | "device identity, approved lifecycle state, audit" | "duplicate/unauthorized enrollment" | Not applicable |
| flow F30 | Z2 ordinary or Z3 any to Z4 activation or slot write | Must deny (`updated`) | DENY | "no maintenance access without separate role" | No mechanism (no updater) |
| flow F31 | Z5 coding agent or CI identity to Z5 production signing key | Must deny (`ci.yml`) | DENY | "attempt self-sign/self-approve rejected" | CI holds no keys or secrets ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)) |
| flow F32 | Z6 cloud or fleet to Z0 actuator | Must not be a bypass through the update path | DENY | "remote command bypass fails" | No update path yet |

## Persistence

- **Files only.** `efwtool pack` writes one image file; `inspect` and `verify` read one file into memory ([`tools/efwtool/main.c`](../../tools/efwtool/main.c), `read_file`). No database, cache or configuration file exists.
- **Device flash.** The examples read an image from a memory-mapped slot and do not write flash ([`examples/stm32f4/verify_stm32f4.c`](../../examples/stm32f4/verify_stm32f4.c), [`examples/esp32s3/verify_esp32s3.c`](../../examples/esp32s3/verify_esp32s3.c)). Slot layouts, update-state regions and A/B schemes appear only in the proposed board profiles ([`docs/board-profiles/`](../../docs/board-profiles), [`boards/`](../../boards)).
- **Proposed device stores (not implemented).** The M55M1 profile proposes an update-state region (slot-active flag, trial-boot counter, model manifest) and a microSD model store ([`docs/board-profiles/numaker-gestureai-m55m1.md`](../../docs/board-profiles/numaker-gestureai-m55m1.md)). The design's conceptual storage layout (hardware reference §5.3) also separates redundant boot-selection metadata, firmware slots and model bundles, and requires transactional or redundant boot state.
- **CI data.** The `round-trip` and `stm32f4-example` jobs generate a 65,536-byte payload from `/dev/urandom` and discard it with the runner; the tamper check rewrites one byte at offset 200 of a copy ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)). No job uploads an artifact.

## Provenance and evidence records produced

At `61e8827` the repository produces no provenance or evidence record:

- No component manifest, SBOM or provenance statement (EC07).
- No release record or signature over a release (ADR-205 decision 1, release signing authority).
- No typed test receipt (ADR-208 decision 2, EC06). CI reports the ctest exit status with `--no-tests=error` ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)); that is a pass or fail per job, not a receipt.
- The image header itself carries a payload digest and the version fields; that is integrity data inside the artifact, not provenance about how it was built.
- No update ledger entry or incident record (end-to-end stage 11 outputs; maintenance ledger EI12 in `diagrams/07`), because no install path exists.

## Current state

The repository moves data in one direction on a host: payload in, image file out, then a read-back check. All formats are fixed-size or line-based and defined in the headers listed above. Nothing crosses a network. None of the flow-matrix rows that name `updated` has a carrier here.

## Target state (v10.2.1)

- **EC16** names one header authority through the EI05 ADR and carries "header version, length, digest, signature, target ID, compatibility" with shared v1 and v2 vectors, and rejects a wrong version, key, length, digest or target (contract index, `minimum_semantics` and `negative_test`).
- **EC09** carries a programming request and an installation transaction with exact target and artifact, operation, maintenance authorisation, compatibility, trial and recovery, and target-ID readback (contract index).
- **Flows F18 to F21** are carried by `eos-updated` with the authorities in the table above, and flow F30 is denied with a negative test (end-to-end flow stage 11; EI19).
- **ADR-205 and ADR-208 records.** Releases carry digests, a component manifest (EC07) and typed evidence; stage 11 outputs include an update ledger entry and an incident record on failure (end-to-end flow).

## Gaps

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| EC16 fields "target ID" and "compatibility" have no place in header version 1; version 2 is rejected | [`include/efw/efw_image.h`](../../include/efw/efw_image.h); contract index EC16 | EI05 |
| No EC09 programming request or installation transaction format | No such data object in [`include/efw/`](../../include/efw) | EI10 |
| No carrier for flows F18 to F21 and no deny mechanism for flow F30 | No updater code in [`src/`](../../src) or [`tools/`](../../tools) | EI19 |
| No component manifest or provenance (EC07) | No release workflow in [`.github/workflows/`](../../.github/workflows) | [eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24), EI27 |
| No typed evidence receipts (ADR-208, EC06) | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) records job status only | EI28, [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| Status codes not mapped to EC17 (namespace, retryability) | [`include/efw/efw_types.h`](../../include/efw/efw_types.h); EC17 home is open decision OD-4 | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| eFirmware's share of "Model management" and V1020 is undefined; the M55M1 model-slot format (`.efwmodel`, manifest in update state) is not tied to EC11 and no backlog item or diagram assigns the share | Catalog row "Model management" (eAI/eFirmware); register V1020 (eAI/eFirmware); contract index EC11 (producers eAI, eLLM); EI20 moves only "update code"; [`boards/numaker-gestureai-m55m1.yaml`](../../boards/numaker-gestureai-m55m1.yaml) `model_slot` | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (gap 21, design package) |
| Board geometry format is repository-local, has no schema and no board ID | [`boards/`](../../boards); ADR-206 decision 1; EI34 | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (gap 18, design package) |
