# ASM security roadmap

**Baseline:** ASM 0.19.0, 2026-12-28.  
**Accountable maintainer:** [@nshkrdotcom](https://github.com/nshkrdotcom).  
**Status:** Proposed, living work plan; milestones are targets and may change with findings, maintainer capacity, and funding. No grant award, completed independent audit, or completed milestone is implied.

## Objective

Strengthen Agent Session Manager's session orchestration and execution integration contracts without duplicating provider or lower-layer security responsibilities. Make security-critical behavior testable, capability-aware, and accurately communicated to downstream integrators.

The roadmap prioritizes prevention where ASM has a real decision point, truthful reporting where it does not, protection of authorization context and secrets, reliable lifecycle evidence, and secure dependency/release practices. See [THREAT_MODEL.md](THREAT_MODEL.md) for threat IDs, assumptions, and residual risks.

## Baseline and operating constraints

ASM already includes security-relevant functionality and quality checks. The initial work should validate and extend them rather than recreate them:

- `ASM.Execution.PolicyPlug` implements capability-dependent blocking versus observation; provider-native behavior varies by lane.
- `ASM.RuntimeAuth` includes governed reference handoff validation; session approval and timeout semantics are documented.
- The 0.19.0 attempt API introduces separate cancellation and cleanup observation; these observations must retain their actual scope.
- `mix ci` includes atom/secret guard scripts, formatting, compilation, Credo, tests, and Dialyzer. `stream_data`, Mox, and other test dependencies are already declared in [mix.exs](https://github.com/nshkrdotcom/agent_session_manager/blob/main/mix.exs).

Existing feature behavior is described in the [README](https://github.com/nshkrdotcom/agent_session_manager/blob/main/README.md), [changelog](CHANGELOG.md), [provider feature guide](guides/common-and-partial-provider-features.md), and [approvals guide](guides/approvals-and-interrupts.md). The first milestone will establish a reproducible evidence baseline, including which checks run automatically and which provider combinations are exercised. The roadmap does not assume those checks are absent or already comprehensive.

## Milestone 1 — Security baseline and reporting (first 30 days)

Time windows below are relative to adoption of this roadmap or the start of a funded security initiative, rather than fixed calendar promises. The disclosure process is intended to begin immediately upon adoption.

| ID | Deliverable | Acceptance evidence | Threats |
| --- | --- | --- | --- |
| S01 | Adopt security policy, governance, threat model, and roadmap; enable private vulnerability reporting and verify maintainer notifications. | Four root documents; reporting path and a notification check confirmed by maintainer; private reporting remains distinct from public issues. | All |
| S02 | Inventory ASM entry points, data and authority flows, supported provider lanes, sensitive fields, and dependency ownership. | Versioned capability/trust-boundary inventory; list of tested and unsupported combinations; named upstream ownership. | T01–T12 |
| S03 | Establish reproducible baseline and prioritize findings. | Baseline `mix ci` result, dependency advisory scan, review of existing security tests, and prioritized backlog mapped to threat IDs; confidential issues kept private. | All |
| S04 | Protect maintainer access and document release/recovery process. | Verify MFA and recovery options for GitHub/Hex; inventory publishing privileges and credentials without recording secrets; documented release checklist. | T10 |

## Milestone 2 — Targeted verification and hardening (by month 6)

| ID | Deliverable | Acceptance evidence | Threats |
| --- | --- | --- | --- |
| S05 | Effective-lane security conformance matrix. | Cover Claude, Codex, Amp, Grok, and Antigravity for each actually supported core/SDK lane, including the Codex app-server host-tool seam where available. Distinguish blocking, observation, unsupported and unverified behavior. Regression cases demonstrate that an event-only lane is not advertised as preventive. | T01, T02, T12 |
| S06 | Approval and host-tool admission regression suite. | Tests for allow/deny, expiration, late and duplicate replies, unknown/foreign IDs, concurrent routing, and cancellation races. Where host interception exists, prove denied calls cause no synthetic side effect. Verify unsupported combinations fail or record according to the documented contract. | T01–T03 |
| S07 | Runtime authority and credential boundary suite. | Negative cases for missing/mismatched refs, invalid replay mode, revoked or rotated authority, context/target mismatch and expired materialization. Use canary secrets to exercise error, event, telemetry, inspection and callback paths; document actual external revocation obligations. | T04, T05, T08 |
| S08 | Execution ingress and lifecycle verification. | Mock or disposable tests for unsafe option/configuration ingress, malformed placement data, owner death, queue/deadline expiry, failed startup, cancellation, and blocked cleanup. Distinguish transport closure from descendant/remote termination. Verify cleanup claims against the owning lower layer. | T06, T07, T08 |
| S09 | Adversarial input and resource testing. | Property-based tests for event and option schema boundaries, oversized/malformed inputs, unknown fields, atom growth, bounded queue/subscriber behavior and terminal event projection. Test endpoint request scope and security-relevant host-tool payload handling with synthetic fixtures. | T05, T09, T11, T12 |
| S10 | Continuous dependency and release inventory. | Run an ecosystem-appropriate advisory scanner against the Hex lockfile and selected optional integration profiles on a schedule and before releases; document disposition of relevant findings. Generate an SPDX or CycloneDX SBOM (or equivalent documented dependency inventory while SBOM tooling is evaluated). | T10 |

For S05–S09, use deterministic offline fixtures as the default. Run provider-backed verification in disposable, authorized environments only, with scoped credentials, explicit opt-in, and versioned evidence. Passing a mock test does not certify a live provider or an external transport. Where a control belongs upstream, track the corresponding upstream issue or documented external control rather than duplicating it in ASM.

## Milestone 3 — Independent validation and sustainable releases (by month 12)

| ID | Deliverable | Acceptance evidence | Threats |
| --- | --- | --- | --- |
| S11 | Independent, scoped review of priority security boundaries, subject to resources. | Reviewer scope and findings recorded privately as appropriate; documented dispositions; retest evidence for remediated issues. If review cannot be funded, record that limitation and remaining work. | T01–T08, T10 |
| S12 | Release integrity and advisory workflow. | Document clean build/package inspection, source version and checksum verification, dependency review, and publishing authorization. Evaluate available Hex/GitHub provenance or attestation mechanisms; publish verifiable provenance where supported. Rehearse a synthetic private advisory and patched-release flow. | T10 |
| S13 | Integrator security guidance and reusable patterns. | Publish configuration and capability guidance covering safe execution placement, approvals, event-only semantics, credential hygiene, cleanup evidence, and upgrade guidance. Share reusable test patterns with relevant SDK/core maintainers. | All |
| S14 | Publish a non-sensitive security progress report and refresh roadmap. | Public summary of completed controls, evidence, remaining limitations, upstream dependencies, and next priorities. No private exploit details or claims of certification. | All |

## Measurement and exit criteria

Establish baseline counts at S03 instead of inventing current coverage or vulnerability totals. Track progress in a public issue or milestone for each non-sensitive work item; track vulnerability details privately.

| Measure | Target |
| --- | --- |
| Threat coverage | Every threat in the initial model has a linked test, documented external control, or tracked residual-risk decision by month 6. |
| Lane evidence | Every supported provider/lane in the reviewed capability inventory is classified; untested and unsupported combinations are explicitly marked. |
| Security regressions | Every confirmed ASM security defect fixed during the initiative has a regression test where feasible, or a documented reason and alternative validation. |
| Dependency review | Advisory checks on a recurring basis and at release time; relevant findings triaged with rationale, mitigation or remediation owner. |
| Release traceability | Each release during the hardened workflow has a known source version, dependency review, and recorded package validation. |
| Disclosure | Private intake operational; track acknowledgment and triage against the best-effort targets in [SECURITY.md](SECURITY.md). |
| Independent review | Review results and remediation status recorded if funded and feasible; no claim of an audit when one has not taken place. |

A milestone is complete only when its acceptance evidence exists, remaining risks are recorded, and any user-facing claim matches the evidence. Critical findings take precedence over this schedule.

## Resource plan (conditional funding scenario)

The following illustrative allocation assumes a $10,000 security grant, if awarded. It is a proposed allocation, not a statement of funds received, vendor commitments, or an approved budget.

| Work area | Proposed allocation | Related deliverables |
| --- | ---: | --- |
| Maintainer security engineering, threat modeling and remediation | $4,000 | S02–S08, S13 |
| Adversarial, property-based and cross-provider conformance testing | $2,000 | S05–S09 |
| Dependency review, automated checks, CI/release integrity | $1,500 | S03–S04, S10, S12 |
| Independent scoped review and remediation validation | $1,500 | S11 |
| Test infrastructure, disclosure documentation and monitoring | $1,000 | S01, S09, S13–S14 |
| **Total** | **$10,000** | |

Funding would primarily buy protected maintainer time and targeted external validation. If resources are constrained, prioritize private reporting, authorization and permission semantics, secret exposure, and release integrity before broadening the live-provider matrix. The exact allocation should be revisited as findings and review costs become clearer.

## Ongoing maintenance

- Review security reports promptly under the disclosure policy; escalate credible active exploitation.
- Review provider and dependency changes when they alter permission semantics, authentication, runtime capabilities, or lifecycle behavior.
- Reassess the threat model and open security work at least quarterly on a best-effort basis.
- Revisit this roadmap when new provider capabilities, funding, or material security findings change priorities.
- Coordinate cross-project fixes with the component owners. Publish safe guidance and tests that downstream users can reuse.

See [SECURITY.md](SECURITY.md), [THREAT_MODEL.md](THREAT_MODEL.md), and [GOVERNANCE.md](GOVERNANCE.md).
