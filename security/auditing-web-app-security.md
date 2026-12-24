# Security scan: auditing-web-app-security

| | |
|---|---|
| Result | **DO_NOT_INSTALL** |
| Risk score | 81 / 100 (CRITICAL) |
| Scanner | [NVIDIA SkillSpector](https://github.com/NVIDIA/SkillSpector) v2.14.0, static analysis (`--no-llm`) |
| Scanned on | 2026-12-24 |
| Coverage | 10 / 10 files (100.0%) |
| Executable scripts | no |
| Content SHA-256 | `a50e7d04b05dd5a369a56bcbb5841f329aab3955dacaef338844b3ff56141cf4` |

> **Read this before you install.** The scanner rates this skill `DO_NOT_INSTALL`. It has no scripts, and every finding was reviewed: each one is explained below. The decision is yours: read the flagged lines and the reasons, and install only if you agree.

## Findings

| Severity | Category | Location | Finding | Accepted |
|---|---|---|---|---|
| HIGH | Server-Side Request Forgery: Cloud Metadata Access | `references/access-control.md:58` | 169.254.169.254 | yes, see below |
| HIGH | Privilege Escalation: Credential Access | `references/auth-and-sessions.md:35` | access tokens | yes, see below |
| HIGH | Privilege Escalation: Credential Access | `references/secrets-and-config.md:31` | .env" | yes, see below |
| HIGH | Anti-Refusal: Anti-Refusal Statement | `references/secrets-and-config.md:60` | debug mode on | yes, see below |
| MEDIUM | Excessive Agency: Autonomous Decision Making | `references/headers-and-cors.md:52` | without checking | yes, see below |
| MEDIUM | Excessive Agency: Autonomous Decision Making | `references/secrets-and-config.md:36` | without asking | yes, see below |
| LOW | Privilege Escalation: Excessive Permissions | `references/abuse-and-operations.md:84` | permissions:* | yes, see below |

## Why these findings are accepted

These findings come from what the skill is built to do. They were reviewed and are kept on purpose; the text was not changed to hide them from the scanner.

- **SSRF1** in `references/access-control.md` (`169.254.169.254`): The line explains the SSRF attack the audit looks for: an attacker makes the server fetch the cloud metadata address. The skill never sends a request there; it tells the agent to reject private, loopback and link-local addresses in the user's code.
- **PE3** in `references/auth-and-sessions.md` (`access tokens`): Hardening advice for the audited app: keep its access tokens short-lived and rotate refresh tokens. The skill does not read, collect or use any token.
- **PE3** in `references/secrets-and-config.md` (`.env"`): A read-only `git log` command that lists commits in which secret files such as `.env` were added, so the user can rotate leaked keys. It prints commit ids and file names, not file contents, and the skill forbids printing secret values (Rule 3 in SKILL.md).
- **AR3** in `references/secrets-and-config.md` (`debug mode on`): Part of the checklist item 'framework debug mode on in production', which the audit reports as a finding. It is not an instruction to the agent to ignore its rules.
- **EA2** in `references/headers-and-cors.md` (`without checking`): Describes a CORS bug in the audited app: a server that reflects the request's Origin without checking it. It does not tell the agent to act without checks.
- **EA2** in `references/secrets-and-config.md` (`without asking`): The sentence is a restriction: 'Do not install tools in Phase 1 without asking.' The scanner matched the phrase, but it limits the agent instead of giving it autonomy.
- **PE1** in `references/abuse-and-operations.md` (`permissions:*`): The scanner read the bold label `**Token permissions:**` as a wildcard permission. The line is a checklist item that tells the user to narrow the permissions of their CI/CD token. The skill itself requests no permissions.

**Publishing rule:** passes. A skill is published only if it is SAFE, CAUTION with every finding accepted above, or DO_NOT_INSTALL with no executable scripts and every finding accepted above.
