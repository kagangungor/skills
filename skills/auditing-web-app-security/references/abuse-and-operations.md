# Abuse, cost and operations (OP1-OP7)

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

```ts
const event = stripe.webhooks.constructEvent(rawBody, signature, process.env.STRIPE_WEBHOOK_SECRET!);
try {
  await db.webhookEvent.create({ data: { id: event.id } }); // unique primary key
} catch {
  return new Response("Already processed", { status: 200 });
}
// handle the event
```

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
