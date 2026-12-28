# ASM threat model

**Baseline:** ASM 0.19.0 (released 2026-12-26); public `main` documentation and selected source reviewed 2026-12-28.  
**Owner:** [@nshkrdotcom](https://github.com/nshkrdotcom).  
**Status:** Initial living threat model. Documented behavior is distinguished from security objectives and planned verification. This is not a completed security audit or a certification of deployed systems.

## 1. Purpose and scope

Agent Session Manager (ASM) is a provider-neutral Elixir/OTP session and run orchestration library. Its current provider families are Claude, Codex, Amp, Grok, and Antigravity. ASM mediates agent runs, events, lifecycle controls, approvals, and continuation state while relying on lower-level execution components and provider runtimes for actual process and tool execution.

This model addresses ASM's library API, session/run state, backend selection, execution configuration, authorization handoffs, host-tool interaction where available, event projection, cancellation, recovery, inference endpoint descriptors, and build/release chain. It considers interactions with lower dependencies and upstream applications without claiming ownership of their implementation.

Security-sensitive changes to these surfaces should update this model and the related tests. See [SECURITY.md](SECURITY.md) for reporting vulnerabilities.

## 2. Assets and security objectives

| Asset | Security objective |
| --- | --- |
| Provider credentials, leases, authentication assertions, authority references | Limit exposure and use to the authorized provider account, context, operation, and lifetime. |
| Workspace, source code, local files, processes, and external resources | Preserve the caller's authorized execution boundaries; avoid unintended actions. |
| Prompts, tool arguments/results, events, and session/checkpoint state | Preserve integrity and confidentiality appropriate to the host's data policy. |
| Session, run, approval, continuation, and tool-call identities | Prevent accidental or unauthorized cross-session/cross-context routing and replay. |
| Permission posture, effective lane, capability and placement information | Keep security-relevant semantics explicit and truthful; avoid silent weakening. |
| Availability, concurrency capacity, and execution budget | Bound resource consumption and limit lingering work after cancellation or failure. |
| Source, dependencies, package artifacts, release credentials | Protect integrity of software distributed to downstream users. |

## 3. Architecture and trust boundaries

```mermaid
flowchart TD
    U[Untrusted prompts, files, and tool data] --> H[Host application and trusted policy]
    H -->|Authorized run configuration and controls| A[ASM public API]
    A --> S[ASM session server]
    S --> R[ASM run server and event pipeline]
    R --> B{Effective provider backend}
    B --> C[Core lane: cli_subprocess_core]
    B --> D[Optional provider SDK lane]
    C --> E[Execution surface / provider CLI]
    D --> E
    E --> P[Provider services, workspace and external tools]
    P --> E
    E --> R
    R -->|Events, results, approval requests| H
    H -->|Authorized approval decisions| S
    X[External runtime authority and placement] -->|Validated refs and execution surface| A
    R --> T[Host-managed logging, telemetry and storage]
```

The diagram is logical, not a network topology. A provider may run locally or use a separately supplied execution surface. A hosted provider may receive prompt or workspace data. The exact connections depend on the provider and effective lane.

| Boundary | Trust assumption and owner |
| --- | --- |
| User/content to host | Model output and retrieved content are untrusted. The host authenticates users, determines tenant authorization, and owns business policy. |
| Host to ASM | Host code and configuration are trusted to exercise library APIs. An ASM session ID or process reference is not a substitute for user authentication. |
| ASM to core/SDK | ASM validates and routes its normalized contract; core and SDK implementations own provider invocation, transport details, and provider-native control behavior. |
| Runtime authority/placement to execution surface | External authority issuance, target selection, attach grants, and isolation are provided by the owning execution layer. ASM must preserve the validated context and must not enlarge authority. |
| Provider/CLI to events and host callbacks | Output is untrusted data even from an authenticated CLI. A request to perform a privileged action is not evidence of authorization. |
| Events to observability/storage | Host applications control access, retention, and redaction. Runtime metadata, errors, prompts, and transcripts may contain sensitive content. |
| Build to published package | Maintainer identity, dependencies, toolchain, artifact content, and publishing credentials must be protected. |

ASM is not an OS sandbox, VM tenant-isolation mechanism, secrets vault, network policy engine, or provider authentication service. Erlang process separation alone is not a hostile multi-tenant security boundary. A malicious process with equivalent OS/BEAM privileges is outside the ordinary library trust model. Deployments requiring adversarial isolation must supply an independently enforced execution boundary.

## 4. Current security-relevant behavior

The following baseline comes from the [README](https://github.com/nshkrdotcom/agent_session_manager/blob/main/README.md), linked guides and selected implementation files. It records behavior, not a claim that every combination is independently verified.

- **Execution policy:** [PolicyPlug](https://github.com/nshkrdotcom/agent_session_manager/blob/main/lib/asm/execution/policy_plug.ex) distinguishes blocking from recording. A nonempty `allowed_tools` policy can block where `:host_tools` demonstrates an actual host interception path. Elsewhere an out-of-policy tool event is recorded and the run continues. An empty list is not deny-all. Missing capability evidence is not evidence of prevention.
- **Capability and permission semantics:** [Common and partial provider features](guides/common-and-partial-provider-features.md) documents lane capabilities and provider-specific permission mappings. A common permission name does not guarantee equivalent sandbox strength. Bypass modes deliberately reduce provider restrictions. Strict common preflight does not make arbitrary native overrides safe.
- **Approvals:** [Approval and interrupt guidance](guides/approvals-and-interrupts.md) and [Session.Server](https://github.com/nshkrdotcom/agent_session_manager/blob/main/lib/asm/session/server.ex) describe routing through the session's pending-approval index; the timeout path denies and removes stale approval routing. The host remains responsible for authenticating the person or service issuing a decision.
- **Governed authorization:** [RuntimeAuth](https://github.com/nshkrdotcom/agent_session_manager/blob/main/lib/asm/runtime_auth.ex) contains reference-based handoff validation, including checks for missing or mismatched references, invalid replay mode, and unusable account authority. Correct binding to an authenticated external authority is an integration obligation; validation of references is not standalone authentication.
- **Placement:** Transport placement is separate from execution policy. ASM carries an `execution_surface`; the execution layer owns isolation and transport mechanics. See [execution plane alignment](guides/execution-plane-alignment.md).
- **Lifecycle:** The README describes owner-scoped sessions and finite run deadlines. The 0.19.0 attempt API separates cancellation from cleanup evidence; local transport closure is not proof of remote termination, termination of every descendant, or cessation of billing.
- **Inference endpoint:** [Inference endpoint guide](guides/inference-endpoints.md) describes the narrower completion/streaming seam. Treat it separately from agent-loop and host-tool execution; external authentication and quotas remain host responsibilities.
- **Engineering baseline:** [mix.exs](https://github.com/nshkrdotcom/agent_session_manager/blob/main/mix.exs) defines a `mix ci` alias that includes formatting, warning checks, atom and secret guards, Credo, tests, and Dialyzer. These checks are useful but do not constitute a security audit. Current status of their enforcement in hosted CI is not asserted here.

### Critical rule for integrators

**Do not grant access based on a capability that only reports an action after it has occurred.** When prevention is required, the host must resolve the effective lane, verify its actual interception capability or an independently enforced restriction, and refuse admission if the requirement is not met. Generic ASM policy and provider-native controls are not interchangeable.

## 5. Threat actors and misuse cases

Potential actors include a malicious end user; hostile prompt, repository, or tool content; a compromised or misbehaving provider runtime; an unauthorized caller of an application exposing ASM; a faulty or compromised dependency; and an attacker targeting the package publishing process. Legitimate users can also accidentally select unsafe permissions, reuse an inappropriate session, or overexpose telemetry.

The following is a qualitative risk register. Priority reflects potential impact and the importance of verifying a boundary, not a finding of an exploitable vulnerability. **P0** means highest verification priority; **P1** means important follow-on verification.

| ID | Threat / failure mode | Potential impact | Required control or verification | Priority |
| --- | --- | --- | --- | --- |
| ASM-T01 | Agent or external content induces an unauthorized tool or process action | Data loss, modification, disclosure, unexpected external actions | Treat content as untrusted; verified pre-execution approval where available; external least-privilege sandbox; negative tool-admission tests. | P0 |
| ASM-T02 | Capability or lane selection weakens required prevention, including fallback | Action permitted despite host policy | Evaluate effective capability before execution; prove failure or explicit rejection for security-critical unsupported configurations; test native vs event-only lanes. | P0 |
| ASM-T03 | Approval collision, stale response, cross-run routing, or timeout race | Wrong action authorized or cancellation bypassed | Bind decision to the live session/run/request; expire requests; authenticate approvers in host; test concurrency, duplicate, late, and foreign responses. | P0 |
| ASM-T04 | Stale, mismatched, replayed, or overprivileged governed authority | Cross-account or cross-context execution | Validate trusted issuer context, target/operation/account/lease binding and revocation; negative handoff and continuation tests. | P0 |
| ASM-T05 | Secrets leak through options, handoff metadata, logs, event payloads, errors, or callback responses | Credential theft or sensitive data disclosure | Reference-based handoffs, minimal materialization, redaction tests using canaries, restricted sinks, rotation/revocation procedures. | P0 |
| ASM-T06 | Untrusted configuration alters executable, argv, cwd, env, or placement | Unintended command or access outside the intended workspace | Trusted config ingress; strict validation; lower-layer invocation and filesystem confinement; adversarial option/placement contract tests. | P0 |
| ASM-T07 | Cancellation, timeout, owner death, or partial startup leaves active work | Lingering processes, unauthorized continued activity, resource or cost impact | Bounded lifecycle and cleanup receipts; verify relevant local/remote termination separately; prevent resource reuse until required cleanup is established. | P0 |
| ASM-T08 | Session resume or checkpoint reuses wrong identity or repeats side effects | Cross-context data exposure, duplicate actions, corrupted state | Verify provider/tenant/workspace binding at host boundary; authorize resumed operations; explicit replay semantics; negative continuation tests. | P1 |
| ASM-T09 | Oversized or malformed event, input, or structured output exhausts resources or corrupts projections | Availability loss or incorrect host decisions | Bound queues, event sizes and time; validate schemas; property tests for unknown/malformed fields, atom growth and terminal-state behavior. | P1 |
| ASM-T10 | Dependency, CLI binary, native helper, build or publishing chain compromise | Downstream compromise | Review lockfile, vulnerability scanning, trusted CLI distribution, package inventory, artifact verification and protected publisher access. | P0 |
| ASM-T11 | Endpoint consumer invokes functionality or data outside its authorized scope | Policy bypass, data exposure or unexpected costs | Test completion/streaming scope and unsupported request rejection; host authentication, request budgets and per-context access control. | P1 |
| ASM-T12 | Privileged provider-native extension bypasses assumptions of common API | Broader actions than host intended | Separate extension-specific policy and capability evidence; review trusted overrides; integration tests at each promoted native boundary. | P1 |

## 6. Verification invariants

The following are objectives to prove continuously. Existing source behavior supports parts of them; complete test coverage is not asserted.

1. A security-required precondition is not converted into a weaker posture by lane selection, fallback, unsupported options, or provider-native translation.
2. A denied, expired, duplicate, or foreign approval cannot authorize a different active action through ASM's routing boundary.
3. A governed handoff does not acquire a wider scope or use an invalid or mismatched credential/account binding; only the designated materialization boundary receives necessary secrets.
4. Untrusted provider content cannot rewrite trusted configuration or grant itself permission; observed tool events remain distinct from authorized calls.
5. Cancellation and cleanup reporting do not claim stronger evidence than is actually available; queues and run lifetimes remain bounded when configured.
6. Persisted or projected event/session state is scoped correctly; malformed input does not cause uncontrolled atom creation or unbounded growth within the tested limits.
7. Releases are traceable to reviewed source and dependencies, with documented mitigations and advisories for confirmed security issues.

For each invariant, maintain a trace from threat ID to a negative test or documented external control. Mark unsupported provider/transport combinations explicitly instead of treating them as passes. The [security roadmap](SECURITY_ROADMAP.md) provides the initial work plan.

## 7. Deployment assumptions and residual risk

Integrators must configure appropriate OS identities, provider credentials, sandboxing, workspace and network boundaries, tenant authorization, event retention, concurrency quotas, timeouts and recovery policies. Do not put production credentials or unrelated repositories into an agent's accessible environment. A provider may operate independently of ASM after receiving a request; termination and data handling depend on provider and transport contracts.

Even with correct integration, agent output may be misleading or adversarial, external systems may fail, provider capabilities may change, and malicious or compromised dependencies may violate assumptions. A tool-name allowlist cannot validate all arguments or external side effects. Provider-specific behavior must be tested on the actual versions and isolation configuration in use.

## 8. Maintenance and source references

Revisit this model after changes to runtime authority, session control, host tools, provider lanes, option ingress, placement, event schemas, or release dependencies; otherwise review at least quarterly on a best-effort basis. Record the version/commit, affected threat IDs, evidence, and residual risks in the relevant change or release notes. Keep actionable undisclosed vulnerability details private.

Sources for the initial baseline:

- [Published package and version history](https://hex.pm/packages/agent_session_manager)
- [Repository README](https://github.com/nshkrdotcom/agent_session_manager/blob/main/README.md) and [changelog](CHANGELOG.md)
- [Provider backends](guides/provider-backends.md), [lane selection](guides/lane-selection.md), and [common and partial provider features](guides/common-and-partial-provider-features.md)
- [Approvals and interrupts](guides/approvals-and-interrupts.md) and [execution plane alignment](guides/execution-plane-alignment.md)
- [Event model and result projection](guides/event-model-and-result-projection.md)
- [PolicyPlug](https://github.com/nshkrdotcom/agent_session_manager/blob/main/lib/asm/execution/policy_plug.ex), [RuntimeAuth](https://github.com/nshkrdotcom/agent_session_manager/blob/main/lib/asm/runtime_auth.ex), [Session.Server](https://github.com/nshkrdotcom/agent_session_manager/blob/main/lib/asm/session/server.ex), and [Mix configuration](https://github.com/nshkrdotcom/agent_session_manager/blob/main/mix.exs)

See also [SECURITY.md](SECURITY.md) and [GOVERNANCE.md](GOVERNANCE.md).
