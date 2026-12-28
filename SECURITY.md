# Security policy

Agent Session Manager (ASM) is an MIT-licensed Elixir/OTP library for running and coordinating AI agent CLI sessions. Its security policy covers the `agent_session_manager` package and code maintained in this repository.

## Supported versions

Security fixes are prioritized for the latest non-retired stable release on [Hex](https://hex.pm/packages/agent_session_manager). The current release at the time this policy was introduced is **0.19.0** (2026-12-26).

| Release | Security support |
| --- | --- |
| Latest non-retired stable release | Prioritized for investigation and fixes |
| `main` | Investigated; fixes may land here before a package release |
| Older stable releases | Best effort; backports considered based on severity, compatibility, and maintainer capacity |
| Retired releases | Not supported; upgrade to a non-retired release |

ASM is maintained by a single core maintainer. This policy is not a commercial support agreement. If an older version is affected, the preferred remediation is an upgrade to a compatible patched release of ASM and its relevant dependencies. Consult the [changelog](CHANGELOG.md) before upgrading across minor versions.

## Reporting a vulnerability

Please report suspected vulnerabilities **privately** before publishing exploit details, opening a public issue, or submitting a public pull request.

1. Open the [repository security advisories page](https://github.com/nshkrdotcom/agent_session_manager/security/advisories).
2. Select **Report a vulnerability**, if available, to submit a private report to the maintainer. See [GitHub's private reporting instructions](https://docs.github.com/en/code-security/how-tos/report-and-fix-vulnerabilities/report-privately).
3. If the private reporting option is unavailable, open a [GitHub issue](https://github.com/nshkrdotcom/agent_session_manager/issues/new) titled `Request for private security contact`. Include no vulnerability details, credentials, exploit code, affected user data, or sensitive logs. The maintainer can arrange a private reporting channel.

The security contact is the core maintainer, [@nshkrdotcom](https://github.com/nshkrdotcom). Please do not send live API keys, authentication tokens, account identifiers, proprietary prompts, or unredacted customer data. Use synthetic test data and redact secrets before sharing diagnostics.

### Useful information to include in a private report

- A concise description of the suspected vulnerability, its prerequisites, and its security impact.
- ASM version or commit, Elixir/OTP and OS versions, and the relevant `mix.lock` dependency versions.
- Provider and effective runtime lane (`:core`, `:sdk`, or a provider-specific lane); provider CLI/SDK version.
- Whether the affected flow is standalone or governed, local or externally placed, and its relevant permission, approval, and execution configuration.
- A minimal, reproducible example using a disposable workspace, mock transport, or test account. Indicate whether the observed action happened before or after an approval or policy event.
- Sanitized events or error output, expected versus actual behavior, and any known workaround.
- Whether the issue is already public or known to be exploited; optional contact and disclosure/credit preferences.

A report need not contain a complete proof of concept to be considered. Please distinguish confirmed behavior from suspected impact.

## Scope and security expectations

Reports of particular interest include:

- Unauthorized execution or weakening of approval, capability, or permission semantics.
- Confused-deputy behavior, stale or mismatched authority references, credential exposure, and unsafe governed handoffs.
- Incorrect routing or reuse of session, run, approval, continuation, or host-tool identifiers.
- Unintended subprocess invocation, workspace escape attributable to ASM, unsafe argument/option propagation, or failure to respect the selected execution boundary.
- Sensitive information disclosed by events, telemetry, errors, or runtime metadata.
- Resource exhaustion, incorrect cancellation, or process lifecycle failures with a meaningful security impact.
- Compromised or vulnerable package dependencies, build tooling, or release artifacts.

The project does not claim to be an operating-system sandbox, a tenant authorization service, or a general prompt-injection prevention product. A provider executing tools under explicitly permissive configuration is not, by itself, evidence of an ASM vulnerability. Incorrect behavior relative to a documented boundary or a misleading claim of enforcement is in scope.

Issues confined to a provider's CLI, optional SDK, external execution service, or operating system should also be reported to the relevant upstream maintainer. If ASM's integration contributes to the impact, report that component here so remediation can be coordinated. See [THREAT_MODEL.md](THREAT_MODEL.md) for the responsibility boundary.

## Coordinated disclosure

The maintainer intends to handle reports through the following process:

| Stage | Target |
| --- | --- |
| Acknowledgment | Within 7 calendar days |
| Initial triage and scope assessment | Within 14 calendar days of receipt, when sufficient information is available |
| Remediation planning | Prioritized by exploitability, affected configurations, data exposure, and downstream impact |
| Disclosure | Coordinate timing with the reporter and affected upstream/downstream maintainers; aim for disclosure or an agreed status update within 90 days |

These are best-effort targets, not guaranteed resolution deadlines. Critical or actively exploited issues may require accelerated disclosure; complex cross-project issues may require an agreed extension. Reporters are encouraged to follow up privately if a response is delayed.

For confirmed vulnerabilities, the maintainer will aim to reproduce the issue, identify affected versions and configurations, develop a fix or mitigation with regression coverage, and publish an advisory when appropriate. Advisories should include impact, affected and fixed versions, mitigations, and credit if requested. A CVE may be requested through GitHub's advisory process when appropriate. Public advisories will be listed on the [security advisories page](https://github.com/nshkrdotcom/agent_session_manager/security/advisories).

## Responsible research

Good-faith security research using systems, credentials, and data that the researcher owns or is authorized to use is welcome. Use isolated environments and avoid service disruption, accessing other users' information, or testing third-party infrastructure without permission. Stop and report accidental exposure rather than collecting additional sensitive data. This policy does not grant authorization to test any third-party provider or deployment.

## Operational guidance for integrators

- Keep ASM, its transitive dependencies, provider CLIs, and optional SDKs up to date as a compatible set.
- Run agents under dedicated, least-privilege identities and restrict filesystem, process, and network access outside ASM.
- Use explicit, trusted execution configuration; do not expose runtime options, approval endpoints, or credential materialization to untrusted input.
- Require a verified preventive control when an action must be blocked. Observed tool events are not equivalent to pre-execution authorization.
- Apply bounded concurrency, deadlines, and resource quotas; treat cancellation acknowledgment and verified cleanup as separate conditions.
- Minimize access to prompts, transcripts, events, telemetry, and logs; rotate credentials if compromise is suspected.

Related documents: [Threat model](THREAT_MODEL.md), [Governance](GOVERNANCE.md), and [Security roadmap](SECURITY_ROADMAP.md).
