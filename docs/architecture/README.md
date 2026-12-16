# eFirmware: Architecture document set

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

This directory holds the eFirmware architecture set required by the organisation [architecture template](https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/architecture-template.md). The [adoption map](https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/adoption-map.md) assigns eFirmware the **full set** variant (EI17). The adoption map names no section of the organisation `architecture.md` as a seed for this repository, so the set is written from the repository's own code and from the eFirmware rows of the organisation design: the ownership table (`architecture.md` §2), layer L2 (§1.2), trust zone Z4 (§5.3), the minimal deployment unit `eos-updated` (§5.1), the update loop (§10), the component catalog clusters "Firmware/OTA/flashing" and "Model management", the capability register entries that name eFirmware as an owner, the baseline flow matrix, contracts EC09 and EC16, and stages 4, 8, 9 and 11 of the [end-to-end flow](https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/end-to-end-flow.md).

Every "Current state" section describes only what `master` contains at commit `61e8827` and cites repository paths. Every "Target state (v10.2.1)" section describes what the organisation design asks and cites the ADR, contract, backlog item or open decision it comes from. Nothing in this set is ratified.

## Role in the ecosystem

| Field | Value | Source |
| --- | --- | --- |
| Role (adoption map) | Firmware update and image handling | adoption map, eFirmware row |
| Runtime layer | L2 Firmware and platform adaptation ("Boot ROM interface, eBoot, eFirmware, board support package (BSP), storage, flash, HAL, drivers, recovery") | organisation `architecture.md` §1.2 |
| Engineering plane touched | EP4 engineering backends: "eFirmware (image packaging and update integration)" | end-to-end flow, stage 4 |
| Product family | EoS Core ("Boot, kernel or RTOS adaptation, HAL, drivers, storage, control") | organisation `architecture.md` §1.1 |
| Service family | B lifecycle: "local eFirmware/eBoot + later eFleet" | component catalog, "Mapping the 12 service families" |
| Trust zone named for eFirmware | Z4 maintenance and updater (`eos-updated`, "eFirmware and eBoot integration") | organisation `architecture.md` §5.1 and §5.3 |
| Target responsibility | "Image tools and packaging, update and install integration, compatible protected programming" | organisation `architecture.md` §2 |
| Explicitly not owned | "Second boot authority, unilateral signing, arbitrary writes" | organisation `architecture.md` §2 |
| Current role in code | C11 static library `efw` (SHA-256, CRC-32, 156-byte image container) and the host utility `efwtool` (`pack`, `inspect`, `verify`), project version 0.1.0 | [`CMakeLists.txt`](../../CMakeLists.txt), [`include/efw/`](../../include/efw), [`tools/efwtool/main.c`](../../tools/efwtool/main.c) |

## Audited maturity

**Alpha**, from the Phase 1 audit of 2026-12-15 as printed in the adoption map. This set does not raise or lower that rating. The repository labels itself "Status: early" in [`README.md`](../../README.md) and says the device-side update agent, transports and board bring-up are "not written yet". The gate floor for G3 and G4 is Beta for update components including eFirmware (`architecture.md` §11).

## Document index

| File | What it covers |
| --- | --- |
| [SYSTEM-OVERVIEW.md](SYSTEM-OVERVIEW.md) | Purpose, scope, context diagram, build targets, design placement |
| [COMPONENT-DESIGN.md](COMPONENT-DESIGN.md) | One subsection per subsystem (17), public interfaces, extension points |
| [DATA-FLOW.md](DATA-FLOW.md) | Payload, image header (EC16), image file, board geometry, flow-matrix rows, persistence, provenance |
| [DEPENDENCY-GRAPH.md](DEPENDENCY-GRAPH.md) | Toolchain, CI and organisation neighbours; pins and where they are pinned; licences |
| [EXECUTION-FLOW.md](EXECUTION-FLOW.md) | Entry points, sequences, CI jobs and commands, end-to-end stages, diagrams 05, 07 and 08 |
| [ERROR-HANDLING.md](ERROR-HANDLING.md) | Status codes, exit codes, messages, pass and fail semantics, recovery |
| [SECURITY-ARCHITECTURE.md](SECURITY-ARCHITECTURE.md) | Assets, zones (ADR-207), forbidden flows, controls present and required |

```mermaid
flowchart LR
  R["README.md (this file)"] --> SO["SYSTEM-OVERVIEW"]
  SO --> CD["COMPONENT-DESIGN"]
  CD --> DF["DATA-FLOW"]
  CD --> DG["DEPENDENCY-GRAPH"]
  CD --> EF["EXECUTION-FLOW"]
  EF --> EH["ERROR-HANDLING"]
  SO --> SA["SECURITY-ARCHITECTURE"]
  R --> TR["Design-flow traceability (this file)"]
```

### Subsystem coverage

Subsystems found with `git ls-files` at `61e8827` (74 tracked files before this set). The library is split into its four modules because each is an independent unit with its own header, source and test. Nothing is vendored, generated by the build or third-party; `llms-full.txt` is a checked-in concatenation of other documents. The first pass described 11 of these 17 subsystems in its component table; this pass gives every one a subsection.

| # | Subsystem | Path | Where described | Status |
| --- | --- | --- | --- | --- |
| 1 | Status codes and version encoding | [`include/efw/efw_types.h`](../../include/efw/efw_types.h), `efw_status_str()` in [`src/efw_image.c`](../../src/efw_image.c) | COMPONENT-DESIGN "S1"; ERROR-HANDLING | Described |
| 2 | SHA-256 | [`include/efw/efw_sha256.h`](../../include/efw/efw_sha256.h), [`src/efw_sha256.c`](../../src/efw_sha256.c) | COMPONENT-DESIGN "S2"; SECURITY-ARCHITECTURE | Described |
| 3 | CRC-32 | [`include/efw/efw_crc32.h`](../../include/efw/efw_crc32.h), [`src/efw_crc32.c`](../../src/efw_crc32.c) | COMPONENT-DESIGN "S3" | Described |
| 4 | Image container | [`include/efw/efw_image.h`](../../include/efw/efw_image.h), [`src/efw_image.c`](../../src/efw_image.c) | COMPONENT-DESIGN "S4"; DATA-FLOW; ERROR-HANDLING | Described |
| 5 | `efwtool` host utility | [`tools/efwtool/`](../../tools/efwtool) | COMPONENT-DESIGN "S5"; EXECUTION-FLOW; ERROR-HANDLING | Described |
| 6 | Build system | [`CMakeLists.txt`](../../CMakeLists.txt), [`tools/efwtool/CMakeLists.txt`](../../tools/efwtool/CMakeLists.txt) | COMPONENT-DESIGN "S6"; DEPENDENCY-GRAPH | Described |
| 7 | Test suite | [`tests/`](../../tests) | COMPONENT-DESIGN "S7"; ERROR-HANDLING | Described |
| 8 | STM32F4 example | [`examples/stm32f4/`](../../examples/stm32f4) | COMPONENT-DESIGN "S8"; EXECUTION-FLOW | Described |
| 9 | ESP32-S3 example | [`examples/esp32s3/`](../../examples/esp32s3) | COMPONENT-DESIGN "S9" | Described |
| 10 | Board geometry files | [`boards/`](../../boards) | COMPONENT-DESIGN "S10"; DATA-FLOW | Described; no home in the design (gap 18) |
| 11 | Board profiles | [`docs/board-profiles/`](../../docs/board-profiles) | COMPONENT-DESIGN "S11"; DATA-FLOW | Described; partly conflicts (gaps 18, 20, 21) |
| 12 | Vendor bring-up notes | [`docs/esp-idf-v6.1-bringup.md`](../../docs/esp-idf-v6.1-bringup.md), [`docs/esp32-p4-lp-spi-errata.md`](../../docs/esp32-p4-lp-spi-errata.md), [`docs/npu-interconnect-direction.md`](../../docs/npu-interconnect-direction.md) | COMPONENT-DESIGN "S12" | Described; home is eos per ADR-206 (gap 19) |
| 13 | CI workflows and pull-request template | [`.github/`](../../.github) | COMPONENT-DESIGN "S13"; EXECUTION-FLOW | Described |
| 14 | Wiki pages | [`docs/wiki/`](../../docs/wiki) | COMPONENT-DESIGN "S14" | Described |
| 15 | Agent and process documents | [`.ai/`](../../.ai), [`AGENTS.md`](../../AGENTS.md), [`CLAUDE.md`](../../CLAUDE.md), [`HANDOFF.md`](../../HANDOFF.md), [`MEMORY.md`](../../MEMORY.md), [`MODES.md`](../../MODES.md), [`ORCHESTRATION.md`](../../ORCHESTRATION.md), [`QUALITY.md`](../../QUALITY.md), [`TASKS.md`](../../TASKS.md) | COMPONENT-DESIGN "S15" | Described |
| 16 | Policy and status documents | [`README.md`](../../README.md), [`SECURITY.md`](../../SECURITY.md), [`CONTRIBUTING.md`](../../CONTRIBUTING.md), [`TESTING.md`](../../TESTING.md), [`VERIFY.md`](../../VERIFY.md), [`CHANGELOG.md`](../../CHANGELOG.md), [`CODEOWNERS`](../../CODEOWNERS), [`LICENSE`](../../LICENSE) | COMPONENT-DESIGN "S16" | Described |
| 17 | Machine-readable documentation index | [`llms.txt`](../../llms.txt), [`llms-full.txt`](../../llms-full.txt) | COMPONENT-DESIGN "S17" | Described |

## Design-flow traceability

Rule 8 of the template. Each row names a design element that places a responsibility on eFirmware (or that eFirmware appears in), its state at `61e8827`, and the evidence path or the reason. "Implemented" means code and a test exist here; "partial" means some of the responsibility is in code; "not implemented" means the design assigns it and nothing here carries it. Register entries are written with their register ID (B04, HW16, V1020); flow-matrix flows are written "flow F18" so they are not confused with register IDs F01 to F12.

```mermaid
flowchart LR
  subgraph DESIGN["Organisation design elements"]
    CAT["Catalog: Firmware/OTA/flashing; Model management"]
    REG["Register: B04 S2-02 S2-52 HW16 HW18 V1020 V1040"]
    FLW["Flows F18 F19 F20 F21 (carry); F30 F31 F32 (deny)"]
    CON["Contracts: EC16 EC09 EC07 EC17 EC06"]
  end
  subgraph REPO["eFirmware at 61e8827"]
    IMG["efw_image: header v1 build, parse, verify"]
    TOOL["efwtool pack, inspect, verify"]
    BRD["boards/ and docs/board-profiles: proposed slot maps"]
    NONE["no update agent, no eos-updated, no programming path"]
  end
  CAT --> IMG
  CAT --> NONE
  REG --> NONE
  REG -.->|"proposal only"| BRD
  FLW --> NONE
  CON --> IMG
  CON --> TOOL
```

| Design element | Kind | eFirmware's part (design) | State | Evidence or reason |
| --- | --- | --- | --- | --- |
| Firmware/OTA/flashing | Catalog cluster | Implementation home "eFirmware/eBoot": "package + maintenance approval -> installed trial/result"; acceptance "G4 interruption and health-confirm tests" | Partial | Packaging only: [`src/efw_image.c`](../../src/efw_image.c), [`tools/efwtool/main.c`](../../tools/efwtool/main.c). No maintenance approval, install, trial or result path; [`README.md`](../../README.md) "Not started" |
| Model management | Catalog cluster | Implementation home "eAI/eFirmware": "signed compatible model -> admitted candidate" | Not implemented | No model code. A model-slot proposal exists only as design notes in [`docs/board-profiles/numaker-gestureai-m55m1.md`](../../docs/board-profiles/numaker-gestureai-m55m1.md) and [`boards/numaker-gestureai-m55m1.yaml`](../../boards/numaker-gestureai-m55m1.yaml) (`model_slot`). eFirmware's share is not defined in the design (gap 21) |
| Board, memory, storage | Catalog cluster | Home "ePhysicalAI-PCB-Hardware-Designs + eos"; eFirmware not named | Not applicable, but eFirmware holds board geometry | [`boards/`](../../boards), [`docs/board-profiles/`](../../docs/board-profiles); ADR-206 decision 1 places board facts in the hardware repository (gap 18) |
| Boot ROM/root/bootloader | Catalog cluster | Home "vendor/eBoot"; eFirmware not named | Not applicable | The image header is consumed by eBoot (EC16); eFirmware has no boot code |
| Build/SDK/CI | Catalog cluster | Home "ebuild/.github/EoStudio"; ebuild consumes `efwtool` | Not applicable (consumed) | ebuild drives `efwtool` from `ebuild/build/firmware_image.py` (ebuild default branch, read on 2026-12-16); no contract row (gap 22) |
| B04 OTA orchestration | Register | Owner "eFirmware + eBoot + local updater; eFleet rollout later"; v10 gate G4; "Verify signer and compatibility, interrupt staging/activation, recover a known authorized configuration" | Not implemented | No update agent or updater code in [`src/`](../../src); no backlog item cites B04 (gap 23); substance tracked by EI19, EI05, EB:B13 |
| S2-02 OTA Management Server | Register | Owners include "eFirmware + eBoot + local updater" (refs B04, B09, F02) | Not implemented | Same as B04; server-side parts belong to ebuild and stack release and eFleet (deferred) |
| S2-52 eIoT | Register | Owners include "eFirmware + eBoot + local updater" for the B04 part | Not implemented | Same as B04 |
| HW16 Authorized flashing paths | Register | Owner "eFirmware/ePhysicalAI-PCB-Hardware-Designs"; gates G1, G4; "Correct target/image and logged verification; no unauthorized write" | Not implemented | No programming code. The example READMEs list vendor flashing commands as reference steps that CI does not run ([`examples/stm32f4/README.md`](../../examples/stm32f4/README.md), [`examples/esp32s3/README.md`](../../examples/esp32s3/README.md)); tracked by EI10 and EI21 |
| HW18 A/B or alternative recovery | Register | Owner "eBoot/eFirmware"; gate G4; "Interruptions at tested stages restore authorized operable configuration" | Not implemented | A/B slot maps are proposals in [`docs/board-profiles/numaker-gestureai-m55m1.md`](../../docs/board-profiles/numaker-gestureai-m55m1.md); no code. Gap 23 |
| V1020 Model and weight update continuity | Register | Owner "eAI/eFirmware"; gates G4, G5 | Not implemented | No model update code; gap 21 |
| V1040 Irreversible security state and rollback ordering | Register | Owner "eBoot/eSec/eFirmware"; gate G4 | Not implemented | `EFW_ERR_ANTI_ROLLBACK` is defined for wire compatibility and returned by no function ([`include/efw/efw_types.h`](../../include/efw/efw_types.h), [`src/efw_image.c`](../../src/efw_image.c)); gap 23 |
| J02 Model deployment, CP10 Lifecycle and migration | Register (related) | J02 owner "eAI admission + local updater"; CP10 refs B04 | Not implemented | The local updater (`eos-updated`, EI19) does not exist; eFirmware is not named as owner of either entry |
| flow F18 Z1 authorized operator to Z4 updated | Flow (carry, target) | `updated` receives exact manifest and maintenance approval | Not implemented | No `eos-updated`; EI19 |
| flow F19 Z6 artifact service to Z4 updated | Flow (carry, target) | `updated` verifies metadata, digest, size and trust epoch | Partial (primitive only) | Digest check exists as a library primitive: `efw_image_verify()` in [`src/efw_image.c`](../../src/efw_image.c); no manifest, signer or epoch handling; EI19 |
| flow F20 Z4 updated to Z0 boot/update path | Flow (produce, target) | Qualified install protocol into a compatible safe maintenance state | Not implemented | No install code; EI19, EI10; zone placement of the device side is ambiguous in the design (gap 17) |
| flow F21 Z0 boot/update path to Z4 updated | Flow (carry, target) | Actual slot, version and health trial result | Not implemented | No result path; EI19 |
| flow F24 Z5 CI to Z5 independent signer | Flow (produce, target) | eFirmware `ci.yml` results feed a reviewed release intake | Not implemented | No release lane ([eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24), EI27) |
| flow F27 Z4 factory role to Z1 enrollment | Flow | Enrolment is eSec's; eFirmware programs, it does not enrol | Not applicable | EC09 programming precedes flow F27; no programming code (EI10) |
| flow F30 Z2 ordinary or Z3 to Z4 activation or slot write | Flow (must deny) | `updated` refuses activation or slot writes without the separate maintenance role | Not implemented | No updater exists to enforce it; required control in SECURITY-ARCHITECTURE; EI19 |
| flow F31 Z5 coding agent or CI identity to production signing key | Flow (must deny) | eFirmware CI never reaches a signing key | Implemented for today's scope | [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) and [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml) request read-only permissions and no secrets; no signing code |
| flow F32 Z6 cloud or fleet to Z0 actuator | Flow (must deny) | The Z6 to Z4 to Z0 update path carries artifacts, never actuator commands | Not implemented | No update path yet; required control |
| flow F28, F29, F33, F34 | Flow (must deny) | None: eFirmware has no Z3 code, key store, audit store, model worker or MQTT path | Not applicable | [`src/`](../../src) holds three hashing and container files |
| `diagrams/00-end-to-end-flow.mmd` | Diagram | Nodes `S4` (native build), `S8` and `FAC` (factory programming), `S9` (deploy), `S11` and `UPD` (update and recovery), `RECOV` | Partial | `S4`: packaging exists; `S8`, `S9`, `S11`: not implemented |
| `diagrams/02-ownership-and-dependencies.mmd` | Diagram | Node `RT` "eos, eBoot, eFirmware, eNet, eIPC, eSec" feeding `BUILD` | Partial | ebuild consumes `efwtool`; eFirmware consumes no contract-index schema |
| `diagrams/04-hardware-authorization.mmd` | Diagram | Node `PKG` "Signed release manifest; separate factory or flash approval" (eFirmware is the flash-approval consumer) | Not implemented | No programming path; EI10 |
| `diagrams/05-build-dag.mmd` | Diagram | Node `FW` "Firmware native build" then `VERIFY` "artifact manifests" | Partial | Host build only; no cross build ([eFirmware#25](https://github.com/embeddedos-org/eFirmware/issues/25)); no packaging node in the DAG (gap 22) |
| `diagrams/06-runtime.mmd` | Diagram | Node `UPD` "eos-updated: maintenance Z4"; edges `FLEET -> UPD` and `UPD -> C` | Not implemented | EI19 |
| `diagrams/07-update-feedback.mmd` | Diagram | Nodes `STAGE`, `COMP`, `REJECT`, `TRIAL`, `COMMIT`, `REC` | Not implemented | EI19, EI05 |
| `diagrams/08-qualification-lanes.mmd` | Diagram | Lanes `E1` (G1-G2 device, boot, storage) and `E2` (G3-G4 lifecycle) | Not implemented | No hardware run; no cross build |
| `diagrams/09-storage-and-silicon.mmd` | Diagram | Node `BOOT` "eBoot or qualified upstream boot per target ADR + eFirmware, EC15 and EC16"; `STORE` "image slots" | Partial | EC16 v1 header in [`include/efw/efw_image.h`](../../include/efw/efw_image.h); slot layouts are proposals only |
| `baseline/diagrams/01-system.mmd`, `04-daemon-readiness.mmd` | Diagram | Node `M` "Maintenance Z4" / "eos-updated maintenance only" | Not implemented | EI19 |
| `baseline/diagrams/03-storage.mmd` | Diagram | Node `U` "Verified staged update and recovery" | Not implemented | No update code |
| `baseline/diagrams/05-update.mmd` | Diagram | The update state machine (`Discovered` to `Committed`, `Recovery`, `ForwardRecovery`) | Not implemented | Only the integrity step of `Authenticated` has a primitive (`efw_image_verify()`) |
| `baseline/diagrams/06-control-authority.mmd` | Diagram | State `MAINTENANCE` ("authorized safe transition", "activate or recover") | Not implemented | No device-side agent |
| `baseline/diagrams/08-gates.mmd` | Diagram | Node `G4` "Lifecycle G4" | Not implemented | Beta floor not met (Alpha) |
| End-to-end stage 4 Native build | Stage | "eFirmware (image packaging and update integration)" | Partial | Packaging via `efwtool`; no cross-build job (stage 4 evidence lane) |
| End-to-end stage 7 Release | Stage | Each producer releases with an EC07 manifest | Not implemented | No tag, no `release.yml` ([eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24)) |
| End-to-end stage 8 Factory and provisioning | Stage | "eFirmware and eBoot (programming and installation)" | Not implemented | EI10, EI21 |
| End-to-end stage 9 Deploy | Stage | "eFirmware and eBoot (`updated` integration)" | Not implemented | EI19 |
| End-to-end stage 11 Update and recovery | Stage | "eFirmware (image format integration and install)" | Partial | Header v1 format only; no install |
| EC16 Firmware image format | Contract (producer) | "eFirmware tools" | Partial | Header v1 in [`include/efw/efw_image.h`](../../include/efw/efw_image.h), pinned by [`tests/test_abi.c`](../../tests/test_abi.c); no v2 reader, no shared vectors (EI05) |
| EC16 Firmware image format | Contract (consumer) | "eFirmware update agent" | Not implemented | No update agent |
| EC09 Programming and installation | Contract (co-producer) | With eBoot | Not implemented | EI10 |
| EC15 Boot-handoff ABI | Contract | Co-decides the authority in the EI05 ADR; not producer or consumer | Not applicable | No handoff code |
| EC07 Component release | Contract (producer) | Every producer repository | Not implemented | [eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24), EI27 |
| EC17 Status and error | Contract (producer) | All runtime components | Partial | Codes in [`include/efw/efw_types.h`](../../include/efw/efw_types.h) without namespace or retryability ([eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26)) |
| EC06 Test receipt | Contract (producer of evidence) | Typed results per ADR-208 | Not implemented | EI28, [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| EC01 profile `gateway.units[]` | Contract | Entry for `eos-updated` (owner, zone, readiness, restart) | Not implemented | EI19 |
| EC08 Stack lock | Contract (input to) | Locks pin "boot/images"; eFirmware images would be pinned there | Not implemented | No release to pin; ebuild uses branch `master` (EB:B01) |
| EC11 Model bundle and task | Contract | Producers eAI and eLLM; eFirmware not named | Not applicable today | See gap 21 for the model-update share |
| `efwtool` command line and `inspect` text output | Interface without an EC ID | Consumed by ebuild | Implemented, not contracted | [`tools/efwtool/main.c`](../../tools/efwtool/main.c); gap 22 |

Subsystems of this repository with no home in the design: the board geometry files and board profiles (gap 18) and the vendor bring-up notes (gap 19). Responsibilities the design gives eFirmware with no implementation: every row above marked "not implemented".

## Organisation ADRs

| ADR | eFirmware's role | Ratification status | Record in this repository |
| --- | --- | --- | --- |
| [ADR-205](https://github.com/embeddedos-org/.github/blob/master/decisions/ADR-205-separate-draft-evidence-generation-signing-and-field-authority.md) Separate drafting, evidence, protected generation, signing, manufacturing and field execution | R (image-format clause, clause 7) | ADR-205 is Proposed; eFirmware has not ratified | `decisions/RATIFY-ADR-205.md` does not exist at `61e8827`; the adoption issue tracks it |
| [ADR-207](https://github.com/embeddedos-org/.github/blob/master/decisions/ADR-207-runtime-domains-trust-zones-and-local-control-authority.md) Runtime domains, trust zones and local control authority | ref | Proposed; no reference record yet | `decisions/RATIFY-ADR-207.md` does not exist; the adoption issue tracks it |
| [ADR-209](https://github.com/embeddedos-org/.github/blob/master/decisions/ADR-209-envirosense-first-reference-product.md) EnviroSense first reference product | ref | Proposed; no reference record yet | `decisions/RATIFY-ADR-209.md` does not exist; the adoption issue tracks it |
| [ADR-208](https://github.com/embeddedos-org/.github/blob/master/decisions/ADR-208-typed-evidence-per-target-operation-and-artifact.md) Typed evidence per target, operation and artifact | Cited for pass and fail semantics (EI28 lists eFirmware) | Proposed | none required |
| [ADR-206](https://github.com/embeddedos-org/.github/blob/master/decisions/ADR-206-hardware-silicon-and-low-level-homes.md) Hardware, silicon and low-level homes | Not listed as ratifier or reference, but its decisions 1 and 3 bear on [`boards/`](../../boards), [`docs/board-profiles/`](../../docs/board-profiles) and the README roadmap | Proposed | none; gaps 18 and 19 |

The local consequences that the ADRs record for eFirmware:

- ADR-205 clause 7: "Keep the current header frozen with shared vectors until the EI05 ADR names the authority; parse it or reject it with a defined error; correct the README ownership claim."
- ADR-205 decision 1: field installation and update need "authenticated manifest, compatibility, rollback floor, maintenance mode" and are assigned to "Device-side eBoot and eFirmware (Z4)".
- ADR-207: "Record current home versus target owner for each role." ADR-207 decision 4 also moves update code from eAI to eFirmware (EI20).
- ADR-209: "Target adapter, boot and programming for the selected board" (the board is open decision OD-6, which eFirmware co-decides at G0).

## Contracts produced and consumed

| Contract | eFirmware's role (contract index) | Current binding in this repository |
| --- | --- | --- |
| EC16 Firmware image format | Producer ("eFirmware tools") and consumer ("eFirmware update agent"); authority to be named by the EI05 ADR | Header version 1 defined in [`include/efw/efw_image.h`](../../include/efw/efw_image.h) and pinned by [`tests/test_abi.c`](../../tests/test_abi.c); the update agent does not exist |
| EC09 Programming and installation | Co-producer with eBoot | No programming or installation code in this repository |
| EC07 Component release | Applies to every producer repository | No component manifest and no release yet |
| EC17 Status and error | Applies to all runtime components | Status codes in [`include/efw/efw_types.h`](../../include/efw/efw_types.h) mirror eBoot's numbering; no EC17 mapping |
| EC06 Test receipt | Evidence for every component (ADR-208) | No receipt; CI job status only |
| EC15 Boot-handoff ABI | Not a producer or consumer; eFirmware co-decides the authority in the EI05 ADR | none |
| (no EC ID) `efwtool` command line | Produced here, consumed by ebuild | [`tools/efwtool/main.c`](../../tools/efwtool/main.c); gap 22 |

## Backlog items owned

| Item | Title | eFirmware's share | GitHub issue |
| --- | --- | --- | --- |
| EI05 | Boot image/handoff and target program contract | Co-owner with eBoot and eos: image-header authority, shared v1 and v2 vectors, README format claim | [embeddedos-org/eBoot#262](https://github.com/embeddedos-org/eBoot/issues/262) |
| EI10 | Separated build/maintenance/factory/runtime authorities | Co-owner: programming and installation separation (EC09) | [embeddedos-org/eSec#22](https://github.com/embeddedos-org/eSec/issues/22) |
| EI17 | Architecture doc set wave 1 | This document set and the ratification records | [embeddedos-org/ebuild#571](https://github.com/embeddedos-org/ebuild/issues/571) |
| EI19 | Gateway base units | `eos-updated` (eFirmware and eBoot, Z4): owner, zone and first design record | [embeddedos-org/eos#629](https://github.com/embeddedos-org/eos/issues/629) |
| EI20 | eAI model admission and decomposition | Receives update code that moves out of eAI | [embeddedos-org/eAI#199](https://github.com/embeddedos-org/eAI/issues/199) |
| EI27 | Component release-lane conformance | One tag-triggered `release.yml` with checksums, SBOM, provenance and EC07 manifest | [embeddedos-org/.github#60](https://github.com/embeddedos-org/.github/issues/60) |
| EI28 | Typed results and not-run reporting | Typed results (EC06) for CI jobs | [embeddedos-org/.github#61](https://github.com/embeddedos-org/.github/issues/61) |
| EI33 | Owners for unassigned components and tracks | "The eFirmware roadmap item on signature generation is reconciled with ADR-205 decision 1" | [embeddedos-org/.github#63](https://github.com/embeddedos-org/.github/issues/63) |

## Repository-local ADRs and in-repository design documents

The repository has no `decisions/` or `docs/adr/` directory at `61e8827`, so there are no local ADRs. Ratification records go in `decisions/` (organisation [decisions README](https://github.com/embeddedos-org/.github/blob/master/decisions/README.md)). The documents below carry design statements and are reconciled with this set (rule 9).

| Document | What it decides or describes | Reconciliation |
| --- | --- | --- |
| [`README.md`](../../README.md) "Where it fits in EoS", "Image format", "Roadmap" | Format ownership; v1 and v2 interoperation with eBoot; planned signing, update agent, transports, board bring-up, anti-rollback | Image format section **agrees**. "Owns the firmware image format" **conflicts** with ADR-205 clause 7 (EI05). Roadmap item 1 (signature generation) **conflicts** with ADR-205 decision 1 (EI33). Roadmap item 4 (board bring-up and peripheral drivers) **conflicts** with ADR-206 decision 3 (gap 19) |
| [`TASKS.md`](../../TASKS.md) "Decisions" and "Open" | Tests on by default; explicit little-endian serialisation; table-free CRC-32; open tasks for signing, anti-rollback, update agent, transports, board bring-up | Decisions **agree** (they match [`CMakeLists.txt`](../../CMakeLists.txt) and [`src/efw_image.c`](../../src/efw_image.c)). Open tasks repeat the README roadmap conflicts (EI33, gap 19) |
| [`SECURITY.md`](../../SECURITY.md) "Threat model" | Integrity in scope; signing, encryption and anti-rollback not in scope here | **Agrees** with the split of authorities in ADR-205 (signing outside eFirmware; boot authentication in eBoot) |
| [`docs/board-profiles/README.md`](../../docs/board-profiles/README.md), [`numaker-gestureai-m55m1.md`](../../docs/board-profiles/numaker-gestureai-m55m1.md), [`esp32-s31.md`](../../docs/board-profiles/esp32-s31.md) | Per-board flash maps, A/B slots, update-state region, boot flow, TrustZone split, model slot | **Conflict.** Board facts belong to the hardware repository and descriptors are derived from it (ADR-206 decision 1, gap 18); the boot-flow sections specify slot selection and verification that the design gives to eBoot (`architecture.md` §2, end-to-end stage 11); the model slot has no contract (gap 21); "byte-compatible" wording (gap 20). The slot and trial-boot concepts **agree** with `architecture.md` §10 and hardware reference §5.3 |
| [`boards/esp32-s31.yaml`](../../boards/esp32-s31.yaml), [`boards/numaker-gestureai-m55m1.yaml`](../../boards/numaker-gestureai-m55m1.yaml) | Machine-readable geometry mirroring the profiles | **Conflict** with ADR-206 decision 1 (no board ID, not derived; gap 18) |
| [`docs/esp-idf-v6.1-bringup.md`](../../docs/esp-idf-v6.1-bringup.md) | ESP-IDF v6.1 as the Espressif bring-up baseline; "Pin v6.1 in bring-up docs and CI" | **Conflict** in placement (BSP and HAL bring-up is eos's per ADR-206 decision 3, gap 19) and with the ESP-IDF v5 stand-ins and the absence of an ESP-IDF pin in CI (gap 24) |
| [`docs/esp32-p4-lp-spi-errata.md`](../../docs/esp32-p4-lp-spi-errata.md) | Advisory for future ESP32-P4 SPI bring-up; states eFirmware has no ESP32-P4 code | **Conflict** in placement only (driver errata belong with eos drivers; gap 19) |
| [`docs/npu-interconnect-direction.md`](../../docs/npu-interconnect-direction.md) | Guidance for the accelerator HAL | **Conflict** in placement only (accelerator HAL is eos and eAI delegates per ADR-206 decision 3 and the catalog "Accelerator worker"; gap 19) |
| [`TESTING.md`](../../TESTING.md), [`VERIFY.md`](../../VERIFY.md) | Test matrix and last recorded run | **Conflict** with [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt) and [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) (suite counts and OS matrix; [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26)) |
| [`CLAUDE.md`](../../CLAUDE.md), [`CHANGELOG.md`](../../CHANGELOG.md), header comments in [`include/efw/efw_image.h`](../../include/efw/efw_image.h) and [`include/efw/efw_types.h`](../../include/efw/efw_types.h) | "Byte-compatible with eBoot" wording | **Conflict** with the README "Image format" section and the EC16 current-state record (gap 20) |
| [`.ai/`](../../.ai) role files, [`AGENTS.md`](../../AGENTS.md), [`ORCHESTRATION.md`](../../ORCHESTRATION.md), [`HANDOFF.md`](../../HANDOFF.md), [`MODES.md`](../../MODES.md), [`QUALITY.md`](../../QUALITY.md), [`MEMORY.md`](../../MEMORY.md) | Working process for agents and maintainers | **Agree**; no architecture statements. AGENTS.md and CLAUDE.md restate the workflow allowlist that [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) enforces |
| [`docs/wiki/`](../../docs/wiki) | Navigation pages generated from an older snapshot (commit `8861142`) | **Agrees**; navigation only, and the pages defer to the source tree |
| [`llms-full.txt`](../../llms-full.txt) | Concatenation of the board profiles and bring-up notes | **Follows** the documents it copies (same conflicts) |

## How to keep the set current

1. When a pull request changes `include/efw/`, `src/`, `tools/efwtool/`, `tests/`, `boards/`, `docs/board-profiles/` or `.github/workflows/`, update the matching file here and the "Last verified against" line in every file.
2. Re-check every cited path with `ls` or `rg` at the new commit; remove any statement whose evidence is gone. Re-run `git ls-files` and update the subsystem coverage table.
3. When the EI05 ADR is Accepted, rewrite the EC16 rows in DATA-FLOW and COMPONENT-DESIGN and close gaps 1 and 2.
4. When EI19 produces the `eos-updated` design record, update the traceability rows for flows F18 to F21 and F30 and the diagram rows for `diagrams/06` and `07`.
5. Move a gap to "closed" only with a cited path, CI job or release tag.
6. Run `npx -y markdownlint-cli2 "docs/architecture/*.md"` with the organisation configuration and a Mermaid parse check before merging.

## Organisation design

- Package: <https://github.com/embeddedos-org/.github/tree/master/docs/ecosystem>
- End-to-end flow: <https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/end-to-end-flow.md>
- Adoption issue: <https://github.com/embeddedos-org/eFirmware/issues/23>
- Backlog issues: [EI05 eBoot#262](https://github.com/embeddedos-org/eBoot/issues/262), [EI10 eSec#22](https://github.com/embeddedos-org/eSec/issues/22), [EI17 ebuild#571](https://github.com/embeddedos-org/ebuild/issues/571), [EI19 eos#629](https://github.com/embeddedos-org/eos/issues/629), [EI20 eAI#199](https://github.com/embeddedos-org/eAI/issues/199), [EI27 .github#60](https://github.com/embeddedos-org/.github/issues/60), [EI28 .github#61](https://github.com/embeddedos-org/.github/issues/61), [EI33 .github#63](https://github.com/embeddedos-org/.github/issues/63)

## Gap tracking

The gaps from the first pass that no existing backlog item covered are tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (one checklist; the P1 gaps have their own issues [eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24) and [eFirmware#25](https://github.com/embeddedos-org/eFirmware/issues/25)). Gaps found in the second pass (2026-12-16, design-flow traceability) are in the "Second pass" section of [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26); those whose fix belongs in the organisation design are tracked there by EI36 to EI40 in the [ecosystem backlog](https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/backlog/ecosystem-backlog.yaml) or by open decisions OD-13 to OD-16 ([open decisions](https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/open-decisions.md)).

## Gaps

Each file ends with its own Gaps table, which carries the detailed evidence. The full list, with the file that holds the evidence:

| # | Gap | Evidence | Tracked by |
| --- | --- | --- | --- |
| 1 | Header version 2 is rejected; version 1 is not formally frozen; no shared v1 and v2 good and bad vectors | Gaps table in DATA-FLOW, SYSTEM-OVERVIEW | EI05 |
| 2 | README says eFirmware "owns the firmware image format"; EC16 authority is named by the EI05 ADR | Gaps table in COMPONENT-DESIGN | EI05 |
| 3 | No device-side update agent, transports or `eos-updated`; flows F18 to F21 and the deny rule for flow F30 have no mechanism | Gaps table in SYSTEM-OVERVIEW, COMPONENT-DESIGN, DATA-FLOW | EI19 |
| 4 | No programming or installation transaction (EC09); HW16 not implemented | Gaps table in DATA-FLOW, EXECUTION-FLOW | EI10, EI21 |
| 5 | No `release.yml`, no component manifest (EC07), no tagged release | Gaps table in DEPENDENCY-GRAPH, EXECUTION-FLOW | [eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24), EI27; tag: [eFirmware#23](https://github.com/embeddedos-org/eFirmware/issues/23) |
| 6 | No `decisions/` directory or ratification records | Gaps table in SECURITY-ARCHITECTURE | [eFirmware#23](https://github.com/embeddedos-org/eFirmware/issues/23) |
| 7 | Consumers reference eFirmware by branch, not by pinned revision | Gaps table in DEPENDENCY-GRAPH | EB:B01 |
| 8 | No cross build for a selected target in `ci.yml` | Gaps table in SYSTEM-OVERVIEW, EXECUTION-FLOW | [eFirmware#25](https://github.com/embeddedos-org/eFirmware/issues/25) |
| 9 | README roadmap places signature generation in eFirmware; the design does not | Gaps table in SECURITY-ARCHITECTURE | EI33, [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 10 | Stack metadata records `make` commands; the repository builds with CMake | Gaps table in DEPENDENCY-GRAPH | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 11 | Receiving location for update code moved from eAI | Gaps table in COMPONENT-DESIGN | EI20 |
| 12 | Status codes not mapped to EC17 | Gaps table in DATA-FLOW, ERROR-HANDLING | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 13 | No typed evidence receipts (ADR-208, EC06) | Gaps table in DATA-FLOW, ERROR-HANDLING | EI28, [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 14 | `TESTING.md` and `VERIFY.md` disagree with the test registration and CI matrix | Gaps table in ERROR-HANDLING | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 15 | Standards tags in public headers without evidence | Gaps table in COMPONENT-DESIGN | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 16 | No named owner and backup | Gaps table in COMPONENT-DESIGN | OD-7 |
| 17 | The zone of the device-side eFirmware update agent is ambiguous in the design: Z4 in ADR-205 decision 1 and `architecture.md` §5.3, a Z0 "boot/update path" in flows F20 and F21, and `diagrams/06` shows `eos-updated` on the gateway only | Gaps table in SECURITY-ARCHITECTURE | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (design package) |
| 18 | eFirmware keeps its own board descriptors and board profiles; ADR-206 decision 1 and EI34 list only eos, EoSim and eBoot as holders of derived descriptors, the design names no owner for per-board slot maps, and neither board is an OD-6 option | Gaps table in COMPONENT-DESIGN, DATA-FLOW | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (design package) |
| 19 | README roadmap item 4, `TASKS.md` and the vendor bring-up notes place board bring-up, drivers and HAL guidance in eFirmware; ADR-206 decision 3 homes them in `eos/hal` and `eos/drivers` | Gaps table in COMPONENT-DESIGN | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 20 | "Byte-compatible with eBoot" wording remains in public header comments, `CLAUDE.md`, `CHANGELOG.md` and the board profiles after the README was corrected | Gaps table in COMPONENT-DESIGN | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 21 | eFirmware's share of "Model management" and V1020 is undefined: no backlog item, contract or diagram assigns it, and the M55M1 model-slot proposal is not tied to EC11 | Gaps table in DATA-FLOW | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (design package) |
| 22 | The `efwtool` command line consumed by ebuild has no contract-index row (EI29 does not list it) and diagram 05 has no image-packaging step | Gaps table in EXECUTION-FLOW, DEPENDENCY-GRAPH | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (design package) |
| 23 | No backlog item cites the register entries eFirmware co-owns (B04, HW16, HW18, V1020, V1040) | Traceability table in this file | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (design package) |
| 24 | ESP-IDF version is inconsistent: the bring-up note sets v6.1 and asks for a CI pin, the test stand-ins follow the v5 API, and no CI job pins or builds ESP-IDF | Gaps table in DEPENDENCY-GRAPH | CI part: [eFirmware#25](https://github.com/embeddedos-org/eFirmware/issues/25); wording: not filed |
