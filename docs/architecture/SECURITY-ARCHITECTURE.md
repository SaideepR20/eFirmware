# eFirmware: Security architecture

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

This file follows rule 4 of the organisation architecture template: it describes assets, trust boundaries, controls that exist and controls the design requires. Open security findings are tracked through private security advisories (backlog item EI15); this document does not describe them. Vulnerability reports go to the private channel in [`SECURITY.md`](../../SECURITY.md).

## Assets

| Asset | Why it matters | Where it lives today |
| --- | --- | --- |
| The firmware image (header and payload) | Decides what code runs on a device ([`SECURITY.md`](../../SECURITY.md), "Threat model") | Files produced by `efwtool pack`; device flash slots in the examples |
| Header fields that a consumer acts on | Load and entry addresses, sizes, version, flags, digest and signature fields | [`include/efw/efw_image.h`](../../include/efw/efw_image.h) |
| Image format definition (EC16) | A silent layout change would make a consumer misread images | [`include/efw/efw_image.h`](../../include/efw/efw_image.h), [`tests/test_abi.c`](../../tests/test_abi.c) |
| Library and tool source | Integrity of the hashing and parsing code | [`src/`](../../src), [`tools/efwtool/`](../../tools/efwtool) |
| CI configuration | Decides which checks run on a change | [`.github/workflows/`](../../.github/workflows) |
| Proposed slot and update-state layouts | Would decide where recovery state and images live on a device | Design notes only: [`docs/board-profiles/`](../../docs/board-profiles), [`boards/`](../../boards) |
| Release-signing keys and device trust anchors | Authenticity of shipped images | Not held in this repository; owned by the release signer and eSec in the design (ADR-205, `architecture.md` §5.3) |

## Trust boundaries and zones

ADR-207 keeps seven trust zones Z0 to Z6 (`architecture.md` §5.3, `diagrams/06-runtime.mmd`). Today eFirmware code runs only in Z5 (developer hosts and CI) and produces artifacts that later reach the device boot path; the design names eFirmware for Z4 (maintenance updater and the factory programming sub-role).

| Zone | Design definition (`architecture.md` §5.3) | eFirmware in this zone | State at `61e8827` |
| --- | --- | --- | --- |
| Z5 | Engineering, editor, CI and lab, with release review and signing outside agent and untrusted CI identity | `efwtool`, the library build, tests and CI | Present: [`tools/efwtool/main.c`](../../tools/efwtool/main.c), [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| Z5 (isolated signing) | Release signer under the release policy | None; eFirmware never signs | Not applicable; no signing code |
| Z4 | Maintenance and updater, factory provisioning and repair roles in separate subzones; target-specific authorized install only | `eos-updated` ("eFirmware and eBoot integration"); EC09 programming in the factory sub-role; ADR-205 decision 1 also places "Device-side eBoot and eFirmware" field installation here | Not implemented ("eFirmware update agent not started", `architecture.md` §5.3) |
| Z0 | Device-local controller, ingress and independent protection | The "boot/update path" that receives flow F20 and reports flow F21 (eBoot plus any device-side update agent) | Not implemented; the design does not say whether the device-side agent is Z0 or Z4 (gap 17) |
| Z6 | Site, fleet and cloud artifacts | Source of signed artifacts for flow F19 | Not applicable (eFleet deferred) |
| Z1, Z2, Z3 | Trust and audit; restricted local services; inference and agents | None; Z1 approves maintenance (flow F18); Z2 and Z3 must be denied activation (flow F30) | Not applicable |

```mermaid
flowchart LR
  subgraph Z5["Z5 engineering and CI"]
    DEVW["developer workstation: efwtool pack"]
    PRCI["pull-request CI: runs only after approval"]
    PUSHCI["push CI on master"]
  end
  subgraph Z5S["Z5 isolated release signing (target)"]
    SIGN["release signer under the release policy"]
  end
  subgraph Z6["Z6 artifact service (target)"]
    ART["signed artifacts"]
  end
  subgraph Z1["Z1 trust (target)"]
    OPR["authorized operator approval"]
  end
  subgraph Z4["Z4 maintenance and factory (target)"]
    UPD["eos-updated"]
    FAC["factory programming, EC09"]
  end
  subgraph Z0["Z0 device boot/update path"]
    EBOOT["eBoot: boot authentication and selection"]
  end
  subgraph Z23["Z2 ordinary services, Z3 agents"]
    ORD["workflows and agents"]
  end
  DEVW -->|"image file, untrusted until authenticated"| B1{{"boundary: artifact leaves the build host"}}
  PRCI --> B1
  PUSHCI --> B1
  B1 -.->|"flow F24 (target)"| SIGN
  SIGN -.->|"flow F25"| ART
  ART -.->|"flow F19"| UPD
  OPR -.->|"flow F18"| UPD
  UPD -.->|"flow F20"| EBOOT
  EBOOT -.->|"flow F21"| UPD
  FAC -.->|"exact target, exact artifact"| EBOOT
  ORD -.-x|"flow F30: DENY"| UPD
  PRCI -.-x|"flow F31: DENY"| SIGN
```

| Boundary | What crosses it | Who decides today |
| --- | --- | --- |
| External contributor to repository | Pull-request code | Maintainer review; CI/CD jobs wait for an approving review ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), `approval` job) |
| Build host to artifact consumer | The image file | The consumer; `efwtool verify` reports payload integrity against the header digest ([`tools/efwtool/main.c`](../../tools/efwtool/main.c)) |
| Untrusted bytes to parser | Header bytes from a file or flash | `efw_image_parse()` validates the header before it is returned ([`src/efw_image.c`](../../src/efw_image.c)) |
| Artifact to device boot | Image in a flash slot | eBoot, which owns boot authentication (`architecture.md` §2) |

The board profiles propose TrustZone partitions for two boards; they are design notes and no code implements them ([`docs/board-profiles/numaker-gestureai-m55m1.md`](../../docs/board-profiles/numaker-gestureai-m55m1.md), [`docs/board-profiles/esp32-s31.md`](../../docs/board-profiles/esp32-s31.md)).

## Forbidden flows eFirmware must deny

Flow-matrix rows F28 to F34 are forbidden. These are required controls for eFirmware components, stated generically (ADR-207; `baseline/flow-matrix.csv`; end-to-end flow cross-stage authority table).

| Flow | Forbidden path | Applies to eFirmware | Required control | Present today |
| --- | --- | --- | --- | --- |
| flow F28 | Z3 any to Z0 output or driver | No: eFirmware has no Z3 code and no output path | None beyond not adding such a path | Not applicable |
| flow F29 | Z3 any to Z1 key export or audit delete | No: eFirmware holds no keys or audit store | None | Not applicable |
| flow F30 | Z2 ordinary or Z3 any to Z4 activation or slot write | Yes: `eos-updated` and any slot writer | Activation and slot writes accepted only from the separate maintenance role, with a negative test ("no maintenance access without separate role") | No updater exists (EI19) |
| flow F31 | Z5 coding agent or CI identity to Z5 production signing key | Yes: eFirmware CI and agents | CI and agents never hold or reach a signing key; self-sign and self-approve are rejected | CI requests read-only permissions and no secrets ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml)); no signing code |
| flow F32 | Z6 cloud or fleet to Z0 actuator | Yes, as a constraint on the update path | The Z6 to Z4 to Z0 path carries signed artifacts only, never actuator commands ("remote command bypass fails") | No update path yet |
| flow F33 | Z3 model worker to arbitrary network or device node | No: no model worker here | None | Not applicable |
| flow F34 | MQTT any topic to Z0 raw actuation | No: no MQTT path here; an update must never be triggered by an MQTT message alone | Maintenance activation only through flow F18 | Not applicable today |

## Identities, keys and signing

- The repository holds no keys, certificates or signing identity, and no workflow requests secrets ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) sets `permissions: contents: read`; [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml) sets read-only permissions).
- `efw_image_attach_signature()` stores signature bytes produced elsewhere, with a `sig_type` from `efw_sig_type_t` shared with eBoot, and sets `EFW_IMG_FLAG_SIGNED` ([`src/efw_image.c`](../../src/efw_image.c)). The README describes how an externally produced Ed25519 signature is attached for eBoot ([`README.md`](../../README.md), "Image format").
- ADR-205 decision 1 assigns release signing to the release signer under the release policy and field installation to device-side eBoot and eFirmware (Z4). ADR-205 decisions 8 and 9 keep signing identities out of pull-request CI and out of reach of autonomous agents.

## Supply-chain controls

| Control | Path |
| --- | --- |
| No third-party build or runtime dependencies | [`CMakeLists.txt`](../../CMakeLists.txt) |
| Workflow files limited to the organisation allowlist, enforced by the reusable workflow guard | `workflow-guard` job in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| Pull-request CI/CD only after an approving review | `approval` job in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| Linked-issue policy called by commit SHA, on `pull_request` with read-only permissions | [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml) |
| Review owners for image, hashing and workflow paths | [`CODEOWNERS`](../../CODEOWNERS) |
| Pull-request checklist item for image-format compatibility and security review triggers | [`.github/PULL_REQUEST_TEMPLATE.md`](../../.github/PULL_REQUEST_TEMPLATE.md) |

## Controls present today

| Control | Path | Test evidence |
| --- | --- | --- |
| SHA-256 payload digest recorded at build and checked on verify | [`src/efw_image.c`](../../src/efw_image.c) | [`tests/test_image.c`](../../tests/test_image.c) (every single-bit payload flip), `round-trip` job with `sha256sum` cross-check |
| Constant-time digest comparison | `efw_sha256_equal()` in [`src/efw_sha256.c`](../../src/efw_sha256.c) | [`tests/test_sha256.c`](../../tests/test_sha256.c) |
| Hash context cleared after `efw_sha256_final()` | [`src/efw_sha256.c`](../../src/efw_sha256.c) | not verified by a dedicated test |
| Structural header validation before the parsed header is returned | `efw_image_parse()` in [`src/efw_image.c`](../../src/efw_image.c) | [`tests/test_image.c`](../../tests/test_image.c) |
| Byte-by-byte little-endian serialisation, no struct copies to the wire | [`src/efw_image.c`](../../src/efw_image.c) | [`tests/test_abi.c`](../../tests/test_abi.c) |
| Strict CLI argument parsing; no image written on a malformed value | [`tools/efwtool/main.c`](../../tools/efwtool/main.c) | [`tests/efwtool_cli.cmake`](../../tests/efwtool_cli.cmake) via [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt) |
| Input size limits in `efwtool` | `EFW_TOOL_MAX_PAYLOAD`, `EFW_TOOL_MAX_IMAGE` in [`tools/efwtool/main.c`](../../tools/efwtool/main.c) | [`tests/efwtool_max_size.cmake`](../../tests/efwtool_max_size.cmake) |
| Slot-length bound before digest check in the device examples | [`examples/stm32f4/verify_stm32f4.c`](../../examples/stm32f4/verify_stm32f4.c), [`examples/esp32s3/verify_esp32s3.c`](../../examples/esp32s3/verify_esp32s3.c) | [`tests/test_example_stm32f4.c`](../../tests/test_example_stm32f4.c), [`tests/test_example_esp32s3.c`](../../tests/test_example_esp32s3.c) |
| Compiler hardening and strict warnings | `EFW_HARDENING`, `EFW_WERROR` in [`CMakeLists.txt`](../../CMakeLists.txt) | Every CI build |
| AddressSanitizer and UndefinedBehaviorSanitizer run | `sanitizers` job in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) | CI |
| Security review triggers for crypto, format and parsing changes | [`SECURITY.md`](../../SECURITY.md), "Review triggers" | process, not automated |

## Controls the design requires

These are design requirements from the organisation package, stated generically.

- **Authenticated installation.** Field installation and update need an authenticated manifest, compatibility checks, a rollback floor and maintenance mode (ADR-205 decision 1; `architecture.md` §10; EB:B13 signed updates; register B04 "Verify signer and compatibility").
- **Maintenance authority on the update path.** `eos-updated` accepts an exact manifest only with the maintenance role, mode and expiry (flow F18), verifies metadata, digest, size and trust epoch of each artifact (flow F19), installs only into a compatible safe maintenance state (flow F20), reconciles actual slot, version and health results (flow F21), and denies flow F30 (end-to-end flow cross-stage authority table; EI19).
- **One image-header authority with shared vectors.** Good and bad vectors for every frozen header version pass in eBoot and eFirmware `ci.yml`; a wrong version, key, length, digest or target is rejected (ADR-205 decision 7 and verification table; EC16; EI05).
- **Separated authorities.** Build, release signing, factory programming and field installation never share a credential; no agent, pull request or browser can sign or program irreversibly (ADR-205 decisions 1, 8 and 9; EI10; flow F31).
- **Programming safeguards.** Target-ID readback, a pinned artifact digest and operator confirmation, each aborting before any write, through one programming owner (ADR-205 decision 6; EC09; EI10; EI21; register HW16 "no unauthorized write").
- **Recovery ordering.** Anti-rollback and security-epoch state is committed at the authenticated activation boundary so a failed trial keeps the previous authorized recovery image usable; revoked images are never silently reinstalled (hardware reference §5.3; register HW18, V1040).
- **Z4 updater limits.** `eos-updated` stages and installs approved images in maintenance mode, holds no release-signing key and accepts no calls from ordinary workflows or agents (end-to-end flow, cross-stage authority table; EI19; ADR-207).
- **Release supply chain.** Manifest, SBOM and provenance from the allowlisted `release.yml`, actions pinned by commit, signing kept out of pull-request CI (EB:B13; EI27; ADR-205 decision 8).
- **Profile admission.** A component enters a profile only after the G0 security admission check passes (ADR-207 decision 9).

## Current state

eFirmware provides integrity primitives, header validation and build hardening on the host, and runs its checks through the organisation reusable workflows. Keys, signing and boot authentication are outside the repository by design, and the Z4 update path does not exist yet ([`README.md`](../../README.md), "What is implemented"). Of the forbidden flows, only flow F31 has a present-day control in this repository (no keys or secrets in CI); flows F30 and F32 need the updater first.

## Target state (v10.2.1)

eFirmware becomes the image-format and installation integration point in Z4, working with eBoot (boot authentication) and eSec (keys and trust epoch), under the separated authorities of ADR-205 and the zone rules of ADR-207, carrying flows F18 to F21, denying flows F30, F31 and F32, with shared EC16 vectors and EC09 programming safeguards verified in `ci.yml`.

## Gaps that are not security findings

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| No ADR-205 ratification record (clause 7) or ADR-207 reference record | No `decisions/` directory at `61e8827` | [eFirmware#23](https://github.com/embeddedos-org/eFirmware/issues/23) |
| README roadmap item 1 places signature generation in eFirmware; `architecture.md` §2 lists "unilateral signing" as not owned by eFirmware and ADR-205 assigns release signing to the release signer | [`README.md`](../../README.md), "Roadmap"; [`TASKS.md`](../../TASKS.md) "Open" | EI33, [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| No release workflow, SBOM or provenance for consumers | [`.github/workflows/`](../../.github/workflows) holds `ci.yml` and `pr-policy.yml` only | [eFirmware#24](https://github.com/embeddedos-org/eFirmware/issues/24), EI27 |
| No EC09 programming path to carry the required safeguards | No such code in [`src/`](../../src) or [`tools/`](../../tools) | EI10 |
| No updater to carry flows F18 to F21 or deny flow F30 | No updater code in [`src/`](../../src) | EI19 |
| The zone of the device-side eFirmware update agent is ambiguous in the design: ADR-205 decision 1 places "Device-side eBoot and eFirmware" field installation in Z4 and `architecture.md` §5.3 lists "eFirmware update agent not started" under Z4, while flows F20 and F21 name a Z0 "boot/update path" and `diagrams/06-runtime.mmd` shows `eos-updated` only on the gateway; EI30 does not list it | ADR-205 decision 1 table; `architecture.md` §5.3; `baseline/flow-matrix.csv` rows F20, F21; `diagrams/06-runtime.mmd`; EI30 acceptance criteria | tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (gap 17, design package) |
