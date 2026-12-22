# Secrets and config (SC1-SC4)

## SC1 Secrets in client code

Any variable with a public prefix is copied into the JavaScript bundle as plain text: `NEXT_PUBLIC_`, `VITE_`, `REACT_APP_`, `PUBLIC_` (SvelteKit, Astro), `EXPO_PUBLIC_`, `NUXT_PUBLIC_`.

Search the source and the built output (`dist/`, `build/`, `.next/static/`, `out/`):
- Public-prefixed variables whose name contains `KEY`, `SECRET`, `TOKEN`, `PASSWORD`, `PRIVATE`, `SERVICE`.
- Known key shapes: `sk-` and `sk-proj-` (OpenAI), `sk-ant-` (Anthropic), `AIza` (Google), `sk_live_` / `rk_live_` (Stripe secret / restricted), `AKIA` (AWS), `ghp_` / `github_pat_` (GitHub), `xox` (Slack), `-----BEGIN` (private keys), `sb_secret_` and `service_role` (Supabase), `mongodb+srv://`, `postgres://` with a password.
- Hard-coded strings in API calls from the browser (`Authorization: Bearer ...`).

**Public by design** (not a finding by themselves): Supabase anon/publishable key, Firebase web config, Stripe publishable key (`pk_`), a Google Maps key restricted by HTTP referrer. Their safety depends on the database rules (AC1) and key restrictions.

**Must stay on the server:** Supabase secret and service-role keys, database passwords, LLM API keys, email/SMS provider keys, Stripe secret keys, JWT and session signing secrets.

**Fix:** move the value to a server-only environment variable and call the third party from a server route; the browser calls your route.

```ts
// Browser: calls your own route, no key in the bundle
const res = await fetch("/api/summary", { method: "POST", body: JSON.stringify({ text }) });

// Server route (app/api/summary/route.ts): reads the key from a server-only variable
const key = process.env.OPENAI_API_KEY; // no public prefix
```

## SC2 Secrets in git history

A file deleted later is still in history. Check:

```bash
git log --all --oneline -- "*.env" "*.env.*" "*credentials*.json" "*serviceAccount*.json" "*.pem" "*.key" "*.p12"
git log --all --oneline --name-only -G "BEGIN ([A-Z]+ )*PRIVATE KEY"
git log --all --oneline --name-only -G "(sk|rk)_live_|sb_secret_|sk-ant-|sk-proj-|AKIA[0-9A-Z]{16}|gh[pousr]_|github_pat_"
```

These list only commits and file names. Do not add `-p` and do not open the commit with `git show`: both print the secret (Rule 3). Add the key shapes of the providers the project uses. If gitleaks or trufflehog is installed, prefer it, and run gitleaks with `--redact` (check `gitleaks --help` for the subcommand of the installed version). Do not install tools in Phase 1 without asking.

`.env.example` files with placeholder values are fine; report only real values.

**Fix order:**
1. Revoke the key at the provider and create a new one. A key that was ever pushed counts as leaked, even in a private repo.
2. Add the file to `.gitignore`.
3. Optional, with separate approval: rewrite history with `git filter-repo`. This changes every commit hash; everyone must re-clone, and forks and old clones still have the key. That is why step 1 comes first.

## SC3 Files exposed on the server

Common when a site is uploaded by FTP or copied to a server by hand. Check what the web root contains and what the server config blocks:
- `.git/` (the whole source and history can be downloaded from `/.git/`)
- `.env`, `config.php.bak`, `*.sql` dumps, `backup.zip`, `node_modules/`, `composer.json`
- Source maps (`*.map`) in production, which reveal the original source
- Directory listing turned on (`autoindex on` in nginx, `Options +Indexes` in Apache)
- phpinfo pages, test scripts, admin tools (phpMyAdmin, Adminer) on a public URL

On a live site the user owns, a plain GET is safe to run with their OK: `curl -sI https://example.com/.git/HEAD` and `curl -sI https://example.com/.env` should return 403 or 404.

**Fix:** keep only build output in the web root; block dotfiles in the server config (nginx: `location ~ /\.(?!well-known/) { deny all; }`; `/.well-known/` stays open because certificate renewal with Let's Encrypt uses it); turn off directory listing; do not deploy source maps publicly.

## SC4 Debug mode and defaults

- Framework debug mode on in production (`DEBUG = True` in Django, `APP_DEBUG=true` in Laravel, Flask debug, Express without `NODE_ENV=production`).
- Default or sample admin passwords, default database users.
- Database or admin panels reachable from the internet without a firewall rule.
- Verbose framework banners (`X-Powered-By`) - Low on their own.
