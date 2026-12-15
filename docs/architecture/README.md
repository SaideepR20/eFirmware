# eFirmware: Architecture document set

- Status: Proposed
- Last verified against: master at 61e8827
- Organisation design: EoS v10.2.1 (`.github/docs/ecosystem/`)

This directory holds the eFirmware architecture set required by the organisation [architecture template](https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/architecture-template.md). The [adoption map](https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/adoption-map.md) assigns eFirmware the **full set** variant (EI17). The adoption map names no section of the organisation `architecture.md` as a seed for this repository, so the set is written from the repository's own code and from the eFirmware rows of the organisation design: the ownership table (`architecture.md` §2), layer L2 (§1.2), trust zone Z4 (§5.3), the minimal deployment unit `eos-updated` (§5.1), the update loop (§10), contracts EC09 and EC16, and stages 4, 8, 9 and 11 of the [end-to-end flow](https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/end-to-end-flow.md).

Every "Current state" section describes only what `master` contains at commit `61e8827` and cites repository paths. Every "Target state (v10.2.1)" section describes what the organisation design asks and cites the ADR, contract, backlog item or open decision it comes from. Nothing in this set is ratified.

## Role in the ecosystem

| Field | Value | Source |
| --- | --- | --- |
| Role (adoption map) | Firmware update and image handling | adoption map, eFirmware row |
| Runtime layer | L2 Firmware and platform adaptation ("Boot ROM interface, eBoot, eFirmware, board support package (BSP), storage, flash, HAL, drivers, recovery") | organisation `architecture.md` §1.2 |
| Engineering plane touched | EP4 engineering backends: "eFirmware (image packaging and update integration)" | end-to-end flow, stage 4 |
| Product family | EoS Core ("Boot, kernel or RTOS adaptation, HAL, drivers, storage, control") | organisation `architecture.md` §1.1 |
| Trust zone named for eFirmware | Z4 maintenance and updater (`eos-updated`, "eFirmware and eBoot integration") | organisation `architecture.md` §5.1 and §5.3 |
| Target responsibility | "Image tools and packaging, update and install integration, compatible protected programming" | organisation `architecture.md` §2 |
| Explicitly not owned | "Second boot authority, unilateral signing, arbitrary writes" | organisation `architecture.md` §2 |
| Current role in code | C11 static library `efw` (SHA-256, CRC-32, 156-byte image container) and the host utility `efwtool` (`pack`, `inspect`, `verify`), project version 0.1.0 | [`CMakeLists.txt`](../../CMakeLists.txt), [`include/efw/`](../../include/efw), [`tools/efwtool/main.c`](../../tools/efwtool/main.c) |

## Audited maturity

**Alpha**, from the Phase 1 audit of 2026-12-15 as printed in the adoption map. This set does not raise or lower that rating. The repository labels itself "Status: early" in [`README.md`](../../README.md) and says the device-side update agent, transports and board bring-up are "not written yet".

## Document index

| File | What it covers |
| --- | --- |
| [SYSTEM-OVERVIEW.md](SYSTEM-OVERVIEW.md) | Purpose, scope, context diagram, build targets |
| [COMPONENT-DESIGN.md](COMPONENT-DESIGN.md) | Library modules, `efwtool`, examples, public interfaces, extension points |
| [DATA-FLOW.md](DATA-FLOW.md) | Payload, image header (EC16), image file, digests, persistence, provenance |
| [DEPENDENCY-GRAPH.md](DEPENDENCY-GRAPH.md) | Toolchain, CI and organisation neighbours; pins; licences |
| [EXECUTION-FLOW.md](EXECUTION-FLOW.md) | Entry points, sequences, CI flow, end-to-end flow stages |
| [ERROR-HANDLING.md](ERROR-HANDLING.md) | Status codes, exit codes, pass and fail semantics, recovery |
| [SECURITY-ARCHITECTURE.md](SECURITY-ARCHITECTURE.md) | Assets, trust boundaries, controls present and required |

```mermaid
flowchart LR
  R["README.md (this file)"] --> SO["SYSTEM-OVERVIEW"]
  SO --> CD["COMPONENT-DESIGN"]
  CD --> DF["DATA-FLOW"]
  CD --> DG["DEPENDENCY-GRAPH"]
  CD --> EF["EXECUTION-FLOW"]
  EF --> EH["ERROR-HANDLING"]
  SO --> SA["SECURITY-ARCHITECTURE"]
```

## Organisation ADRs

| ADR | eFirmware's role | Ratification status | Record in this repository |
| --- | --- | --- | --- |
| [ADR-205](https://github.com/embeddedos-org/.github/blob/master/decisions/ADR-205-separate-draft-evidence-generation-signing-and-field-authority.md) Separate drafting, evidence, protected generation, signing, manufacturing and field execution | R (image-format clause, clause 7) | ADR-205 is Proposed; eFirmware has not ratified | `decisions/RATIFY-ADR-205.md` does not exist at `61e8827`; the adoption issue tracks it |
| [ADR-207](https://github.com/embeddedos-org/.github/blob/master/decisions/ADR-207-runtime-domains-trust-zones-and-local-control-authority.md) Runtime domains, trust zones and local control authority | ref | Proposed; no reference record yet | `decisions/RATIFY-ADR-207.md` does not exist; the adoption issue tracks it |
| [ADR-209](https://github.com/embeddedos-org/.github/blob/master/decisions/ADR-209-envirosense-first-reference-product.md) EnviroSense first reference product | ref | Proposed; no reference record yet | `decisions/RATIFY-ADR-209.md` does not exist; the adoption issue tracks it |
| [ADR-208](https://github.com/embeddedos-org/.github/blob/master/decisions/ADR-208-typed-evidence-per-target-operation-and-artifact.md) Typed evidence per target, operation and artifact | Cited for pass and fail semantics only (not in eFirmware's adoption row) | Proposed | none required |

The local consequences that the ADRs record for eFirmware:

- ADR-205 clause 7: "Keep the current header frozen with shared vectors until the EI05 ADR names the authority; parse it or reject it with a defined error; correct the README ownership claim."
- ADR-207: "Record current home versus target owner for each role." ADR-207 decision 4 also moves update code from eAI to eFirmware (EI20).
- ADR-209: "Target adapter, boot and programming for the selected board" (the board is open decision OD-6).

## Contracts produced and consumed

| Contract | eFirmware's role (contract index) | Current binding in this repository |
| --- | --- | --- |
| EC16 Firmware image format | Producer ("eFirmware tools") and consumer ("eFirmware update agent"); authority to be named by the EI05 ADR | Header version 1 defined in [`include/efw/efw_image.h`](../../include/efw/efw_image.h) and pinned by [`tests/test_abi.c`](../../tests/test_abi.c); the update agent does not exist |
| EC09 Programming and installation | Co-producer with eBoot | No programming or installation code in this repository |
| EC07 Component release | Applies to every producer repository | No component manifest and no release yet |
| EC17 Status and error | Applies to all runtime components | Status codes in [`include/efw/efw_types.h`](../../include/efw/efw_types.h) mirror eBoot's numbering; no EC17 mapping |
| EC15 Boot-handoff ABI | Not a producer or consumer; eFirmware co-decides the authority in the EI05 ADR | none |

## Backlog items owned

| Item | Title | eFirmware's share | GitHub issue |
| --- | --- | --- | --- |
| EI05 | Boot image/handoff and target program contract | Co-owner with eBoot and eos: image-header authority, shared v1 and v2 vectors, README format claim | [embeddedos-org/eBoot#262](https://github.com/embeddedos-org/eBoot/issues/262) |
| EI10 | Separated build/maintenance/factory/runtime authorities | Co-owner: programming and installation separation (EC09) | [embeddedos-org/eSec#22](https://github.com/embeddedos-org/eSec/issues/22) |
| EI17 | Architecture doc set wave 1 | This document set and the ratification records | [embeddedos-org/ebuild#571](https://github.com/embeddedos-org/ebuild/issues/571) |
| EI19 | Gateway base units | `eos-updated` (eFirmware and eBoot, Z4): owner, zone and first design record | [embeddedos-org/eos#629](https://github.com/embeddedos-org/eos/issues/629) |
| EI20 | eAI model admission and decomposition | Receives update code that moves out of eAI | [embeddedos-org/eAI#199](https://github.com/embeddedos-org/eAI/issues/199) |

## Repository-local ADRs

None. The repository has no `decisions/` or `docs/adr/` directory at `61e8827`. Ratification records go in `decisions/` (organisation [decisions README](https://github.com/embeddedos-org/.github/blob/master/decisions/README.md)).

## How to keep the set current

1. When a pull request changes `include/efw/`, `src/`, `tools/efwtool/`, `tests/CMakeLists.txt` or `.github/workflows/`, update the matching file here and the "Last verified against" line in every file.
2. Re-check every cited path with `ls` or `rg` at the new commit; remove any statement whose evidence is gone.
3. When the EI05 ADR is Accepted, rewrite the EC16 rows in DATA-FLOW and COMPONENT-DESIGN and close the first two gaps in the table below.
4. Move a gap to "closed" only with a cited path, CI job or release tag.
5. Run `npx -y markdownlint-cli2 "docs/architecture/*.md"` with the organisation configuration before merging.

## Organisation design

- Package: <https://github.com/embeddedos-org/.github/tree/master/docs/ecosystem>
- End-to-end flow: <https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/end-to-end-flow.md>
- Adoption issue: <https://github.com/embeddedos-org/eFirmware/issues/23>
- Backlog issues: [EI05 eBoot#262](https://github.com/embeddedos-org/eBoot/issues/262), [EI10 eSec#22](https://github.com/embeddedos-org/eSec/issues/22), [EI17 ebuild#571](https://github.com/embeddedos-org/ebuild/issues/571), [EI19 eos#629](https://github.com/embeddedos-org/eos/issues/629), [EI20 eAI#199](https://github.com/embeddedos-org/eAI/issues/199)

## Gap tracking

The gaps in this set that no existing backlog item covered are tracked in [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) (one checklist; P1 gaps have their own linked issues). Organisation-level gaps found in the same pass became backlog items EI27 to EI35 in the [ecosystem backlog](https://github.com/embeddedos-org/.github/blob/master/docs/ecosystem/backlog/ecosystem-backlog.yaml).

## Gaps

Each file ends with its own Gaps table, which carries the detailed evidence. The full list, in priority order, with the file that holds the evidence:

| # | Gap | Evidence | Tracked by |
| --- | --- | --- | --- |
| 1 | Header version 2 is rejected; version 1 is not formally frozen; no shared v1 and v2 good and bad vectors | Gaps table in DATA-FLOW, SYSTEM-OVERVIEW | EI05 |
| 2 | README says eFirmware "owns the firmware image format"; EC16 authority is named by the EI05 ADR | Gaps table in COMPONENT-DESIGN | EI05 |
| 3 | No device-side update agent, transports or `eos-updated` design beyond this set | Gaps table in SYSTEM-OVERVIEW, COMPONENT-DESIGN | EI19 |
| 4 | No programming or installation transaction (EC09) | Gaps table in DATA-FLOW, EXECUTION-FLOW | EI10 |
| 5 | No tagged release, no `release.yml`, no component manifest (EC07) | Gaps table in DEPENDENCY-GRAPH, EXECUTION-FLOW | Tag: [eFirmware#23](https://github.com/embeddedos-org/eFirmware/issues/23); `release.yml` and EC07 manifest: untracked |
| 6 | No `decisions/` directory or ratification records | Gaps table in SECURITY-ARCHITECTURE | [eFirmware#23](https://github.com/embeddedos-org/eFirmware/issues/23) |
| 7 | Consumers reference eFirmware by branch, not by pinned revision | Gaps table in DEPENDENCY-GRAPH | EB:B01 |
| 8 | No cross build for a selected target in `ci.yml` | Gaps table in SYSTEM-OVERVIEW, EXECUTION-FLOW | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 9 | README roadmap places signature generation in eFirmware; the design does not | Gaps table in SECURITY-ARCHITECTURE | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 10 | Stack metadata records `make` commands; the repository builds with CMake | Gaps table in DEPENDENCY-GRAPH | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 11 | Receiving location for update code moved from eAI | Gaps table in COMPONENT-DESIGN | EI20 |
| 12 | Status codes not mapped to EC17 | Gaps table in DATA-FLOW, ERROR-HANDLING | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 13 | No typed evidence receipts (ADR-208, EC06) | Gaps table in DATA-FLOW, ERROR-HANDLING | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 14 | `TESTING.md` and `VERIFY.md` disagree with the test registration and CI matrix | Gaps table in ERROR-HANDLING | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 15 | Standards tags in public headers without evidence | Gaps table in COMPONENT-DESIGN | [eFirmware#26](https://github.com/embeddedos-org/eFirmware/issues/26) |
| 16 | No named owner and backup | Gaps table in COMPONENT-DESIGN | OD-7 |
