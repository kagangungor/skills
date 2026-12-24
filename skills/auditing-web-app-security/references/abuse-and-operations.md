# Abuse, cost and operations (OP1-OP9)

## OP1 Rate limits

Every endpoint an attacker gains from calling many times needs a limit, and each finding says what the attacker gains.

| Endpoint | What an attacker gains | Starting point |
|---|---|---|
| Login | password guessing | 5 failures per account per 15 minutes, plus a per-IP limit |
| Password reset, OTP, magic link, contact form | email/SMS bills, spam from your domain | 3-5 per hour per address and per IP |
| Signup | fake accounts | per IP, plus a CAPTCHA or email verification |
| AI, image processing, exports | your bill, outages | per user per minute and per day |
| Public API | scraping, outages | per IP or per key |

These numbers are starting points; adjust to real traffic. Limits must live where all server instances share them (Redis, Upstash, the database, or the platform's firewall) - an in-memory counter does not work on serverless or multiple instances. Over the limit: `429 Too Many Requests` with a `Retry-After` header.

## OP2 Cost caps and budget alerts

- A daily cap per user on anything that costs money per call (LLM, SMS, email, maps, image generation).
- Budget alerts at the cloud and API providers (for example at 50%, 90% and 100% of the monthly budget) and a hard spending limit where the provider offers one. These are dashboard settings: list them as **Not sure** for the user to check.
- Retries have a maximum count and exponential backoff; no function triggers itself in a loop (a storage upload that triggers a function that writes to the same bucket).

## OP3 Webhooks

- Verify the provider's signature over the **raw** request body, before parsing JSON. Use the provider's SDK (`stripe.webhooks.constructEvent`, Svix for Clerk and Resend).
- Reject old events: the SDKs check the timestamp (Stripe's default tolerance is 5 minutes).
- Process each event once: store the event id with a **unique constraint** and insert it first. A "check, then insert" in two steps lets two parallel deliveries both pass.
- Save the event id and the event's database changes in **one transaction**. If handling fails, the id is rolled back too, the route answers with a 5xx, and the provider sends the event again.
- Look for a `catch` that answers `200` to every error: when the database is down, the event is lost and the customer paid for nothing.

```ts
// Throws on a bad signature: answer 400
const event = stripe.webhooks.constructEvent(rawBody, signature, process.env.STRIPE_WEBHOOK_SECRET!);

await db.$transaction(async (tx) => {
  // id is the primary key. In SQL: INSERT ... ON CONFLICT DO NOTHING
  const { count } = await tx.webhookEvent.createMany({ data: [{ id: event.id }], skipDuplicates: true });
  if (count === 0) return; // already processed
  await handleEvent(event, tx); // database changes only
});
return new Response("OK", { status: 200 }); // reached only when nothing failed
```

Emails and calls to other services cannot be rolled back: queue them in the same transaction and send them after it commits.

## OP4 Dependencies and supply chain

OWASP Top 10:2025 A03, Software Supply Chain Failures.

- Run the package manager's audit: `npm audit`, `pnpm audit`, `yarn npm audit`, `bun audit`, `pip-audit`, `composer audit`. Report Critical and High findings in packages that reach production.
- A lock file is committed, and deploys install from it (`npm ci`, `pnpm install --frozen-lockfile`).
- New or unknown packages: check the exact name (typosquatting), download counts, the repository, and `postinstall` scripts.
- Scripts loaded from a CDN have `integrity` (SRI) and `crossorigin` attributes, or are self-hosted.
- Abandoned packages with known issues: suggest a maintained replacement.

Update in small steps: patch and minor versions first, then major versions one at a time with tests.

## OP5 Logging and alerts

OWASP Top 10:2025 A09, Security Logging and Alerting Failures.

- Logged: failed and successful logins, password and email changes, permission errors, admin actions, webhook signature failures.
- Never logged: passwords, tokens, API keys, full card numbers, session cookies, whole request bodies or headers. Search for `console.log(req.body)`, `console.log(req.headers)`, logging of `user` objects that contain hashes.
- Someone gets an alert when errors or failed logins spike. If nothing would notice an attack, that is a finding.

## OP6 Backups and restore

- Automatic database backups (point-in-time recovery where the host offers it) and backups of uploaded files.
- At least one copy outside the main provider account or region for important data.
- A restore has been tested, and written down. An untested backup is a **Not sure** at best.
- Destructive migrations (`DROP`, `TRUNCATE`, dropping columns) are reviewed before they run in production.

## OP7 Account and data deletion

Users can delete their account, and deletion reaches everything: profile, uploaded files, related records, and copies at third parties (email list, analytics, payment customer). Records the law requires you to keep (invoices) are kept but separated from the profile. A grace period with soft delete before the hard delete is common. This matters for KVKK (Turkey) and GDPR (EU) compliance.

## OP8 CI/CD pipelines

Sources: OWASP GitHub Actions Security and CI/CD Security Cheat Sheets, GitHub's secure use reference. Applies when the repository builds or deploys itself: `.github/workflows/*.yml`, `.gitlab-ci.yml` and similar. A pipeline holds deploy keys, so whoever controls it controls production.

Look for:
- **Outside code running with secrets:** `pull_request_target`, `workflow_run` or `issue_comment` workflows that check out and run the pull request's code. On a public repository anyone can open one. Critical when secrets or a write token are reachable.
- **Script injection:** `${{ github.event.* }}` or `${{ github.head_ref }}` (a title, a comment, a branch name) directly inside `run:`. Pass it through `env:` and use the quoted shell variable.
- **Token permissions:** no `permissions:` block, or `write-all`. Start from `permissions: {}` and grant each job what it needs.
- **Third-party actions** referenced by a tag or branch (`@v4`, `@main`), which their owner can move. Pin them to a full commit SHA, and let Dependabot or Renovate propose updates after a delay of a few days.
- **Secrets:** written in the workflow file, printed to the log, given to a whole job instead of one step, or passed on with `secrets: inherit`. Prefer short-lived OIDC credentials over stored cloud keys.
- **Self-hosted runners on a public repository:** outsiders may run code on that machine.
- **AI assistants in a workflow** that read issues or pull requests while holding secrets or a write token (AI1).

```yaml
permissions: {}
jobs:
  test:
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@<full commit SHA> # the version it stands for
        with:
          persist-credentials: false
      - env:
          TITLE: ${{ github.event.pull_request.title }}
        run: echo "$TITLE"
```

The pipeline should also run the dependency audit (OP4) and a secret scan on every pull request. Branch protection, approval before a production deploy, and approval for outside contributors' workflows are repository settings: mark them **Not sure** and tell the user where to look.

## OP9 Email sent from the domain (SPF, DKIM, DMARC)

Without these DNS records, others can send email that appears to come from the domain, and the app's own emails (password resets, receipts) may land in spam. Applies to every domain the user owns, including ones that send no email.

| Record | What it does | Check |
|---|---|---|
| SPF | lists the servers allowed to send for the domain | exactly one `v=spf1` record, ends in `~all` or `-all`, never `+all`, at most 10 DNS lookups |
| DKIM | signs each email | turned on at every service that sends email. The record's name depends on the provider, so if you cannot find it, mark **Not sure** and point to the provider's panel |
| DMARC | says what to do with email that fails the checks, and where to send reports | a `v=DMARC1` record at `_dmarc.<domain>` with `p=` and `rua=` |

These are public DNS records, so reading them is safe in Phase 1:

```bash
nslookup -type=TXT example.com 1.1.1.1
nslookup -type=TXT _dmarc.example.com 1.1.1.1
```

A timeout or "No response from server" is a failed lookup, not a missing record: try another resolver (`8.8.8.8`) before you report it.

**Fix, in this order:** a wrong step here can stop the user's real email.
1. List every service that sends email for the domain: mailbox, app emails, newsletter, invoicing.
2. Set up SPF and DKIM for all of them.
3. Publish DMARC with `p=none` and read the reports. `p=none` only watches; it blocks nothing.
4. When all real email passes, move to `p=quarantine`, then `p=reject`. Before `p=reject`, every service must sign with DKIM, because SPF alone breaks when an email is forwarded. If people at the domain write to mailing lists, `p=reject` can block their messages.

A domain that never sends email can go straight to `v=spf1 -all` and `v=DMARC1; p=reject`.

The current DMARC standard is RFC 9989 (May 2026). It dropped the `pct` tag, so do not suggest a gradual rollout with `pct=`; `t=y` marks a policy as being tested. Gmail requires SPF or DKIM from every sender, and all three from those who send about 5,000 or more emails a day to Gmail accounts.

Risk: Medium when the domain sends logins, resets or payment emails, otherwise Low.
