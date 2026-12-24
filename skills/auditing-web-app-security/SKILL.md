---
name: auditing-web-app-security
description: Audits a website, web app or API for security problems - leaked keys, broken access control, weak auth and sessions, CSRF, injection and XSS, price and payment tampering, missing headers, abuse and cost limits, unsafe CI/CD pipelines, exposed files on the server - and reports each finding with file:line evidence; changes code only for findings the user approves. Use when the user asks for a security review, audit, pentest or hardening of a web project, before deploying or launching one, or asks whether it is safe to go live.
compatibility: Works on any web stack. Uses git and the project's package manager when present. Optional - gitleaks or trufflehog for git history, curl for checks against a local or staging URL.
---

# Auditing web app security

A pre-launch security audit in three phases: **report, fix, verify**. The report is read-only. Code changes happen only after the user approves each finding. Attack tests run only against local or staging environments.

The checklist follows the OWASP Top 10:2025 and the OWASP Cheat Sheets. Details, patterns to search for and fix examples are in `references/`; read the file for an area when you audit that area.

## Rules

1. **Phase 1 changes nothing.** No edits, no installs, no migrations, no commits. Only read, search and run read-only commands (`git log`, `npm audit`).
2. **Evidence or "not sure".** Every finding has a `file:line` (or a command and its output). If the code does not show it either way (a setting in a hosting panel, a database rule you cannot see), mark the item **Not sure** and say what the user must check and where.
3. **Never print a secret.** When you find a key or password, show the first 4 characters and the location, never the full value.
4. **Mark N/A honestly.** A static site has no login, so most auth items are N/A. Say why in one line instead of skipping silently.
5. **No attacks on production.** Requests that send forged tokens, other users' IDs, large payloads or bursts of traffic go only to `localhost` or a staging URL the user names, and only after the user says yes (see `references/attack-tests.md`).
6. **A leaked key is rotated first.** Rewriting git history does not un-leak a key that was pushed. Tell the user to revoke and replace it at the provider first; history cleanup is optional and needs separate approval.

## Phase 1: Audit and report

1. **Map the project.** Stack and framework, where it is hosted, what it has: login (own or through Google and others), database, file uploads, payments, coupons or credits, webhooks, email/SMS, AI features, admin pages, CI/CD workflows. This decides which checklist items apply.
2. **Walk the checklist** below, area by area, using the matching reference file.
3. **Write the report** in the format below. Order findings by risk, Critical first.

## Phase 2: Fix (only with approval)

1. Ask the user which findings to fix. Group related fixes and say what each one could break (for example a strict CSP blocking a third-party script).
2. Fix the approved items in the smallest change that closes the hole. For Supabase tables and RLS, follow the `securing-supabase-tables` skill if it is installed.
3. After each group, run the project's build and tests.

## Phase 3: Verify and hand over

1. Re-check every fixed item. Run the attack tests that apply, local or staging only, with approval.
2. List what must change **outside the code**: server config (nginx/Apache/Caddy), environment variables and keys to rotate, database migrations, hosting panel settings, DNS. Say which files to upload to the server.

## Checklist

| Area | Items | Reference |
|---|---|---|
| Secrets and config | SC1 secrets in client code · SC2 secrets in git history · SC3 files exposed on the server (`.git/`, `.env`, backups, source maps) · SC4 debug mode and default settings in production | `references/secrets-and-config.md` |
| Access control | AC1 database rules (RLS, Firestore rules) · AC2 checks only in the UI / IDOR · AC3 admin and internal routes · AC4 mass assignment (role, price, owner sent by the client) · AC5 SSRF | `references/access-control.md` |
| Auth and sessions | AU1 password storage · AU2 password rules · AU3 session cookies and tokens · AU4 CSRF · AU5 login, signup and reset flows (enumeration, reset tokens, email verification) · AU6 MFA for admins · AU7 sign in with Google and others (OAuth) · AU8 one-time codes | `references/auth-and-sessions.md` |
| Input and output | IN1 server-side validation · IN2 SQL/NoSQL/command injection · IN3 XSS · IN4 file uploads · IN5 open redirects · IN6 error messages and failing closed | `references/input-and-output.md` |
| Business logic and payments | BL1 amounts and quantities · BL2 payment confirmation · BL3 one-time and limited things (coupons, stock, balances) · BL4 order of steps · BL5 giveaways and abuse | `references/business-logic.md` |
| Transport and headers | HD1 HTTPS and HSTS · HD2 CSP · HD3 other security headers · HD4 CORS | `references/headers-and-cors.md` |
| Abuse, cost and operations | OP1 rate limits · OP2 cost caps and budget alerts · OP3 webhooks · OP4 dependencies and supply chain · OP5 logging and alerts · OP6 backups and restore · OP7 account and data deletion · OP8 CI/CD pipelines · OP9 email from the domain (SPF, DKIM, DMARC) | `references/abuse-and-operations.md` |
| AI features | AI1 prompt injection and tool permissions · AI2 model output handling · AI3 secrets in prompts · AI4 unbounded cost | `references/ai-features.md` |

## Report format

One block per finding:

```markdown
### [Critical] AC2: Any logged-in user can delete any project
- **Where:** `app/api/projects/[id]/route.ts:42`
- **Problem:** The DELETE handler checks that the user is logged in, not that they own the project.
- **Impact:** User A can delete user B's projects by changing the id in the URL.
- **Fix:** Load the project and compare `project.ownerId` with the session user before deleting.
```

Risk levels:
- **Critical:** exploitable now by anyone, leads to data theft, account takeover or money loss (leaked secret key, open database, IDOR on private data).
- **High:** exploitable with a little effort or a logged-in account (missing CSRF protection, stored XSS, no rate limit on login).
- **Medium:** makes another attack easier or worse (missing CSP, verbose errors, weak password rules).
- **Low:** hardening and hygiene (missing `Permissions-Policy`, no budget alert).

End the report with a summary:

```markdown
## Summary
- Critical: 1 · High: 2 · Medium: 3 · Low: 1
- Clean: SC1, SC2, AC1, ... (one line of evidence each)
- Not sure: OP6 Backups - not visible in the code; check the database host's backup settings.
- N/A: AU1-AU8 - static site with no login.
```

## Common mistakes

- Calling a public key a leak. The Supabase anon/publishable key, the Firebase web config and a referrer-restricted Maps key are meant to be public; they are safe only if the database rules are right, so check AC1 instead.
- Trusting `NODE_ENV` or a hidden button as protection. Only server-side checks count.
- Stopping at "the input is validated". A quantity of `-1` is a valid number; check the business rule too (BL1).
- Treating SameSite cookies as complete CSRF protection. They are one layer; see AU4.
- Adding `'unsafe-inline'` to `script-src` to make a CSP work. It removes most of the protection against XSS.
- Reporting "no rate limit" without saying what an attacker gains (password guessing, an SMS bill, AI costs).
