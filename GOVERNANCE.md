# Project governance

Agent Session Manager (ASM) is an independent, MIT-licensed open-source project maintained at [nshkrdotcom/agent_session_manager](https://github.com/nshkrdotcom/agent_session_manager). This document describes its maintainer-led governance, contribution process, and security decision-making practices.

## 1. Maintainer and responsibilities

ASM currently has one core maintainer: **[@nshkrdotcom](https://github.com/nshkrdotcom)**, the project creator and principal maintainer. This is consistent with the maintainer listed in [mix.exs](https://github.com/nshkrdotcom/agent_session_manager/blob/main/mix.exs) and the ownership of the published [Hex package](https://hex.pm/packages/agent_session_manager).

The core maintainer is responsible for:

- Technical and architectural direction, API design, compatibility decisions, and the maintenance roadmap.
- Triage of issues, review and integration of contributions, testing, documentation, and release management.
- Security intake, vulnerability triage, coordinated disclosure, and prioritization of remediation.
- Maintaining the threat model and security roadmap, and coordinating fixes with related projects and upstream maintainers.
- Managing project infrastructure, package publishing access, and the use of project-directed funding.

There is no separate security committee, steering committee, or formal voting body. Security responsibilities are currently part of the core maintainer's role. The maintainer has final decision authority and may seek advice or delegate a bounded review without transferring ownership.

## 2. Architecture and project boundaries

ASM's governance follows the library's technical responsibility boundary. The project owns its provider-neutral session/run contract, capability reporting, event and control semantics, and integration validation. The lower execution components and provider SDKs retain ownership of their transport, process invocation, native controls, and other provider-specific mechanics. Host applications retain responsibility for end-user authorization, deployment isolation, and application policy.

Changes that cross these boundaries should be coordinated with the owners of the affected projects rather than duplicating policy or implying security guarantees that ASM cannot enforce. Refer to [THREAT_MODEL.md](THREAT_MODEL.md) and the [execution plane alignment guide](guides/execution-plane-alignment.md).

## 3. Contributions and decision process

Contributions are welcome through [GitHub issues](https://github.com/nshkrdotcom/agent_session_manager/issues) and [pull requests](https://github.com/nshkrdotcom/agent_session_manager/pulls). Contributors should discuss substantial API, dependency, architecture, or security-semantic changes before investing heavily in implementation. Suspected vulnerabilities should follow the private process in [SECURITY.md](SECURITY.md), not public issue discussion.

The expected contribution process is:

1. Describe the problem, intended behavior, and affected providers/lanes. Include a minimal reproduction where appropriate.
2. Keep changes focused and consistent with the repository's boundary and provider-neutral API design.
3. Add or update tests and documentation, including negative tests for security-sensitive behavior. Use synthetic data or mock runtimes in public tests; never commit real secrets or private transcripts.
4. Run the applicable local checks in the repository's supported environment. The existing `mix ci` alias is the standard broad verification entry point; optional live provider tests require a controlled environment and explicit authorization.
5. The maintainer reviews correctness, maintainability, compatibility, boundary ownership, and security impact before accepting or declining the contribution.

Contributions are made under the project's [MIT license](LICENSE); submit only work that you have the right to contribute. No additional contributor agreement is established by this document.

For routine changes the maintainer may decide directly. Significant architectural or compatibility decisions should have a public rationale in an issue, pull request, guide, or changelog entry. For urgent security fixes the maintainer may use a private review path and disclose the rationale once safe. Where a decision is disputed, participants should focus on reproducible behavior, project constraints, and technical evidence. Respectful, constructive participation is expected.

## 4. Security review and releases

The maintainer is responsible for applying the [security policy](SECURITY.md). Security-sensitive changes include authorization and handoff logic, session identity, approval routing, provider option normalization, lane capability claims, execution placement, subprocess cleanup, host tools, and event redaction or persistence.

For such changes, the intended review process is to:

- Identify affected threat-model entries and state what is enforced by ASM versus by an external component.
- Examine failure paths, privilege escalation, capability downgrade, timeouts, replay, and sensitive-data handling where applicable.
- Add reproducible regression evidence before claiming a security property, distinguishing mock/contract tests from live-provider evidence.
- Seek an independent reviewer when feasible for high-impact changes, especially changes to authorization, execution policy, or release integrity. The single-maintainer structure means independent approval cannot be guaranteed for every change.
- Record release-impact and compatibility information. Use private advisories when an undisclosed vulnerability requires confidential handling.

ASM uses versioned Hex releases and a [changelog](CHANGELOG.md). The maintainer should publish from a known reviewed source state, validate the intended dependency set and package contents, and document any security-relevant upgrade requirements. Existing version and dependency contracts are defined in `mix.exs`; proposed release hardening is tracked in the security roadmap. A passing ordinary test suite is not a substitute for targeted security evidence.

Repository and package-publishing access should be protected with strong authentication, least privilege, and documented recovery procedures. Additional maintainers must receive only the privileges needed for their role. Third-party CI or automation must not receive publishing secrets merely to run tests.

## 5. Stewardship, sustainability, and funding

The project is intended to remain available under its open-source license. Donations, sponsorships, grants, and other funding can support maintainer time, security review, infrastructure, dependency maintenance, and documentation. The [GitHub Sponsors page](https://github.com/sponsors/nshkrdotcom) provides a public route for sponsorship.

Funding does not confer automatic merge rights, access to confidential vulnerability reports, or unilateral control over technical decisions. The maintainer should disclose material conflicts of interest that affect project decisions, separate restricted grant funds from unrestricted project support where required, and report project-level deliverables without publishing sensitive personal or financial information.

Any funding-dependent activities in [SECURITY_ROADMAP.md](SECURITY_ROADMAP.md) are planned objectives, not a representation that funding has been awarded.

## 6. Additional maintainers and continuity

Contributors may become reviewers or maintainers based on sustained, constructive participation, demonstrated technical judgment, familiarity with project boundaries, and willingness to follow the security and disclosure policy. Appointment is made by the current maintainer and recorded publicly with the assigned role and authority. Access to private advisories and publishing systems is delegated separately and only when needed.

The project recognizes single-maintainer dependency as a continuity risk. The intended mitigations are reproducible release instructions, documented security triage, a public issue and roadmap history, and an eventual trusted backup maintainer or succession arrangement. Recovery and succession plans must not require sharing plaintext credentials. No existing backup maintainer or formal succession arrangement is asserted here.

If the maintainer becomes unavailable, the project license remains unchanged. Any transfer of official repository or package ownership must follow GitHub and Hex ownership procedures and be communicated clearly to users; forks are not automatically official releases.

## 7. Changes to governance

This document may be updated through a public repository change reviewed by the core maintainer. Changes affecting contributor rights, project ownership, security reporting, or release authority should be documented and communicated. Revisit governance when the maintainer team or funding model materially changes.

Related documents: [Security policy](SECURITY.md), [Threat model](THREAT_MODEL.md), and [Security roadmap](SECURITY_ROADMAP.md).
