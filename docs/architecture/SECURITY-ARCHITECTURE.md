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
| CI configuration | Decides which checks gate a merge | [`.github/workflows/`](../../.github/workflows) |
| Release-signing keys and device trust anchors | Authenticity of shipped images | Not held in this repository; owned by the release signer and eSec in the design (ADR-205, `architecture.md` §5.3) |

## Trust boundaries and zones

ADR-207 keeps seven trust zones Z0 to Z6. Today eFirmware code runs only in Z5 (developer hosts and CI) and produces artifacts that later reach the device boot path; the design names eFirmware for Z4 (maintenance updater and factory programming).

```mermaid
flowchart LR
  subgraph Z5["Z5 engineering and CI"]
    DEVW["developer workstation: efwtool pack"]
    PRCI["pull-request CI: runs only after approval"]
    PUSHCI["push CI on master"]
  end
  subgraph Z5S["Z5 isolated release signing (target)"]
    SIGN["release signer under eSec release policy"]
  end
  subgraph Z4["Z4 maintenance and factory (target)"]
    UPD["eos-updated or device update agent"]
    FAC["factory programming, EC09"]
  end
  subgraph L2["Device boot path"]
    EBOOT["eBoot: boot authentication and selection"]
  end
  DEVW -->|"image file, untrusted until authenticated"| B1{{"boundary: artifact leaves the build host"}}
  PRCI --> B1
  PUSHCI --> B1
  SIGN -.->|"signed release, target"| UPD
  B1 -.->|"target path"| SIGN
  UPD -.->|"stage approved image"| EBOOT
  FAC -.->|"exact target, exact artifact"| EBOOT
```

| Boundary | What crosses it | Who decides today |
| --- | --- | --- |
| External contributor to repository | Pull-request code | Maintainer review; CI/CD jobs wait for an approving review ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml), `approval` job) |
| Build host to artifact consumer | The image file | The consumer; `efwtool verify` reports payload integrity against the header digest ([`tools/efwtool/main.c`](../../tools/efwtool/main.c)) |
| Untrusted bytes to parser | Header bytes from a file or flash | `efw_image_parse()` validates the header before it is returned ([`src/efw_image.c`](../../src/efw_image.c)) |
| Artifact to device boot | Image in a flash slot | eBoot, which owns boot authentication (`architecture.md` §2) |

The board profiles propose TrustZone partitions for two boards; they are design notes and no code implements them ([`docs/board-profiles/numaker-gestureai-m55m1.md`](../../docs/board-profiles/numaker-gestureai-m55m1.md), [`docs/board-profiles/esp32-s31.md`](../../docs/board-profiles/esp32-s31.md)).

## Identities, keys and signing

- The repository holds no keys, certificates or signing identity, and no workflow requests secrets ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) sets `permissions: contents: read`; [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml) sets read-only permissions).
- `efw_image_attach_signature()` stores signature bytes produced elsewhere, with a `sig_type` from `efw_sig_type_t` shared with eBoot, and sets `EFW_IMG_FLAG_SIGNED` ([`src/efw_image.c`](../../src/efw_image.c)). The README describes how an externally produced Ed25519 signature is attached for eBoot ([`README.md`](../../README.md), "Image format").
- ADR-205 decision 1 assigns release signing to the release signer under `.github` release rules and field installation to device-side eBoot and eFirmware (Z4). ADR-205 decisions 8 and 9 keep signing identities out of pull-request CI and out of reach of autonomous agents.

## Supply-chain controls

| Control | Path |
| --- | --- |
| No third-party build or runtime dependencies | [`CMakeLists.txt`](../../CMakeLists.txt) |
| Workflow files limited to the organisation allowlist, enforced by the reusable workflow guard | `workflow-guard` job in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| Pull-request CI/CD only after an approving review | `approval` job in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) |
| Linked-issue policy called by commit SHA, on `pull_request` with read-only permissions | [`.github/workflows/pr-policy.yml`](../../.github/workflows/pr-policy.yml) |
| Review owners for image, hashing and workflow paths | [`CODEOWNERS`](../../CODEOWNERS) |

## Controls present today

| Control | Path | Test evidence |
| --- | --- | --- |
| SHA-256 payload digest recorded at build and checked on verify | [`src/efw_image.c`](../../src/efw_image.c) | [`tests/test_image.c`](../../tests/test_image.c) (every single-bit payload flip), `round-trip` job with `sha256sum` cross-check |
| Constant-time digest comparison | `efw_sha256_equal()` in [`src/efw_sha256.c`](../../src/efw_sha256.c) | [`tests/test_sha256.c`](../../tests/test_sha256.c) |
| Hash context cleared after `efw_sha256_final()` | [`src/efw_sha256.c`](../../src/efw_sha256.c) | not verified by a dedicated test |
| Header validation before the parsed header is returned | `efw_image_parse()` in [`src/efw_image.c`](../../src/efw_image.c) | [`tests/test_image.c`](../../tests/test_image.c) |
| Byte-by-byte little-endian serialisation, no struct copies to the wire | [`src/efw_image.c`](../../src/efw_image.c) | [`tests/test_abi.c`](../../tests/test_abi.c) |
| Strict CLI argument parsing; no image written on a malformed value | [`tools/efwtool/main.c`](../../tools/efwtool/main.c) | [`tests/efwtool_cli.cmake`](../../tests/efwtool_cli.cmake) via [`tests/CMakeLists.txt`](../../tests/CMakeLists.txt) |
| Input size limits in `efwtool` | `EFW_TOOL_MAX_PAYLOAD`, `EFW_TOOL_MAX_IMAGE` in [`tools/efwtool/main.c`](../../tools/efwtool/main.c) | [`tests/efwtool_max_size.cmake`](../../tests/efwtool_max_size.cmake) |
| Compiler hardening and strict warnings | `EFW_HARDENING`, `EFW_WERROR` in [`CMakeLists.txt`](../../CMakeLists.txt) | Every CI build |
| AddressSanitizer and UndefinedBehaviorSanitizer run | `sanitizers` job in [`.github/workflows/ci.yml`](../../.github/workflows/ci.yml) | CI |
| Security review triggers for crypto, format and parsing changes | [`SECURITY.md`](../../SECURITY.md), "Review triggers" | process, not automated |

## Controls the design requires

These are design requirements from the organisation package, stated generically.

- **Authenticated installation.** Field installation and update need an authenticated manifest, compatibility checks, a rollback floor and maintenance mode (ADR-205 decision 1; `architecture.md` §10; EB:B13 signed updates).
- **One image-header authority with shared vectors.** Good and bad vectors for every frozen header version pass in eBoot and eFirmware `ci.yml`; a wrong version, key, length, digest or target is rejected (ADR-205 decision 7 and verification table; EC16; EI05).
- **Separated authorities.** Build, release signing, factory programming and field installation never share a credential; no agent, pull request or browser can sign or program irreversibly (ADR-205 decisions 1, 8 and 9; EI10).
- **Programming safeguards.** Target-ID readback, a pinned artifact digest and operator confirmation, each aborting before any write, through one programming owner (ADR-205 decision 6; EC09; EI10; EI21).
- **Z4 updater limits.** `eos-updated` stages and installs approved images in maintenance mode, holds no release-signing key and accepts no calls from ordinary workflows or agents (end-to-end flow, cross-stage authority table; EI19; ADR-207).
- **Release supply chain.** Manifest, SBOM and provenance from the allowlisted `release.yml`, actions pinned by commit, signing kept out of pull-request CI (EB:B13; ADR-205 decision 8).
- **Profile admission.** A component with open private P0 or P1 security findings cannot enter a profile until they are fixed or owner-accepted (ADR-207 decision 9; EI15).

## Current state

eFirmware provides integrity primitives, header validation and build hardening on the host, and relies on the organisation CI gates for change control. Keys, signing and boot authentication are outside the repository by design, and the Z4 update path does not exist yet ([`README.md`](../../README.md), "What is implemented").

## Target state (v10.2.1)

eFirmware becomes the image-format and installation integration point in Z4, working with eBoot (boot authentication) and eSec (keys and trust epoch), under the separated authorities of ADR-205 and the zone rules of ADR-207, with shared EC16 vectors and EC09 programming safeguards verified in `ci.yml`.

## Gaps that are not security findings

| Gap | Evidence | Tracked by |
| --- | --- | --- |
| No ADR-205 ratification record (clause 7) or ADR-207 reference record | No `decisions/` directory at `61e8827` | [eFirmware#23](https://github.com/embeddedos-org/eFirmware/issues/23) |
| README roadmap item 1 places signature generation in eFirmware; `architecture.md` §2 lists "unilateral signing" as not owned by eFirmware and ADR-205 assigns release signing to the release signer | [`README.md`](../../README.md), "Roadmap" | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| No release workflow, SBOM or provenance for consumers | [`.github/workflows/`](../../.github/workflows) holds `ci.yml` and `pr-policy.yml` only | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| No EC09 programming path to carry the required safeguards | No such code in [`src/`](../../src) or [`tools/`](../../tools) | EI10 |
