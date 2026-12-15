# eFirmware Agent Guide

This repository contains the C11 firmware image library and the `efwtool` host utility used to create and inspect containers consumed by eBoot. Keep changes compatible with the 156-byte image format documented in `README.md`; changes to that wire format require a corresponding eBoot update or an explicit compatibility decision.

## Repository layout

- `include/efw/`: public C API and image-format types.
- `src/`: SHA-256, CRC-32, and image container implementation.
- `tools/efwtool/`: host-side `pack`, `inspect`, and `verify` CLI.
- `tests/`: dependency-free CTest executables for hashes, images, and ABI layout.
- `.github/workflows/ci.yml`: Linux, macOS, Windows, sanitizer, and round-trip CI.

## Build and validate

Use the documented host build from the repository root:

```sh
cmake -S . -B build -DCMAKE_BUILD_TYPE=Debug -DEFW_SANITIZE=ON
cmake --build build --parallel
ctest --test-dir build --output-on-failure
```

For a release-equivalent build, omit `-DEFW_SANITIZE=ON` and select `Release`. The project has no external library dependencies. Host tests are enabled by default; warnings are errors by default. There is no separate formatter or linter command in the current manifests, so do not invent one.

## Change expectations

- Add a test that fails against the broken behavior before changing implementation logic.
- Preserve C11 compatibility, SPDX headers, warning-free builds, and Doxygen documentation for public functions.
- Treat changes to `src/efw_sha256.c`, `src/efw_image.c`, `include/efw/`, parsing, digest comparisons, field widths, and status-code values as security-review triggers.
- Report exploitable defects privately as directed by `SECURITY.md`; do not open a public issue.
- Keep pull requests focused, document validation, and link a real issue from this repository with a closing keyword.
- Do not add GitHub Actions workflow files. This repository may only have the workflow files listed in governance/workflows.json in embeddedos-org/.github (ci.yml, pr-policy.yml, codeql.yml, scorecard.yml, scheduled.yml, release.yml, docs.yml). Add a job to one of those files; CI's workflow-guard job fails on any other file.

## Existing collaboration model

# Agent Responsibilities

Planner
- Understand the request.
- Break work into tasks.
- Assign work.

Architect
- Design structure.
- Choose patterns.

Backend
- APIs
- Database
- Business logic

Frontend
- UI
- Components
- Accessibility

Testing
- Unit, integration, functional, end-to-end
- Acceptance, smoke, regression
- (Security, performance, and UI/UX testing belong to those roles — see
  `TESTING.md`)

Security
- Authentication
- Validation
- Secrets

Performance
- Profiling
- Optimization
- Scalability

Reviewer
- Final review
- Verify requirements
- Merge findings

Documentation
- README
- API docs
- Changelog

Release
- Release notes
- Deployment preparation
- Rollback guidance

---

## Working instructions

Each role's instructions live in `.ai/<role>.md`. Read yours before acting.

| Role | File |
|---|---|
| Planner | `.ai/planner.md` |
| Architect | `.ai/architect.md` |
| Backend | `.ai/backend.md` |
| Frontend | `.ai/frontend.md` |
| Testing | `.ai/testing.md` |
| Security | `.ai/security.md` |
| Performance | `.ai/performance.md` |
| Documentation | `.ai/docs.md` |
| Reviewer | `.ai/reviewer.md` |
| Release | `.ai/release.md` |

**Developer** is the implementation function, split here into **Backend** and
**Frontend** because the skills and review criteria differ. Where a source
refers to a single Developer role, it maps to both.

## Standing rules

- **A role does only its own work.** Scope creep across roles defeats the
  separation that makes review meaningful.
- **No role approves its own work.** The Reviewer is a different role than the
  implementer, always.
- Handoffs follow `HANDOFF.md` and carry all nine required fields.

These assignments are this project's convention, not a claim about which
arrangement is best in general. Different models and agent frameworks have
different strengths — adjust the split when evidence from this codebase
warrants it.
