# Auth and sessions (AU1-AU6)

If the project uses a managed auth provider (Supabase Auth, Firebase Auth, Clerk, Auth0, Auth.js with a provider), AU1 and AU2 are mostly handled by the provider: check its settings instead and mark the code items N/A. Writing custom password auth is itself worth a note: a managed provider removes a whole class of mistakes.

## AU1 Password storage

Source: OWASP Password Storage Cheat Sheet.

| Algorithm | Minimum settings |
|---|---|
| Argon2id (preferred) | 19 MiB memory, 2 iterations, 1 degree of parallelism |
| scrypt | N=2^17, r=8, p=1 |
| bcrypt (legacy systems) | work factor 10 or more; input is limited to 72 bytes, so cap password length or pre-handle long input |
| PBKDF2 (when FIPS is required) | HMAC-SHA-256 with 600,000 iterations |

**Findings:** plain text, encryption instead of hashing, `md5`, `sha1`, `sha256` or any fast hash, with or without salt.

**Migration:** keep the old hash, and on the user's next successful login re-hash the password they typed with the new algorithm; store which algorithm each row uses.

## AU2 Password rules

Source: NIST SP 800-63B-4.
- Minimum 15 characters when the password is the only factor; minimum 8 when it is part of MFA.
- Allow at least 64 characters, and all Unicode characters.
- No composition rules (no "must contain a symbol").
- No forced periodic changes; force a change only when there is evidence of compromise.
- Check new passwords against a list of breached and common passwords.

## AU3 Session cookies and tokens

- Session cookies: `HttpOnly`, `Secure`, `SameSite=Lax` (or `Strict`). The `__Host-` name prefix pins the cookie to the exact host.
- Tokens in `localStorage` can be read by any script that runs on the page, so an XSS bug turns into a stolen session. `HttpOnly` cookies prevent theft of the token, but XSS can still act as the user, so XSS (IN3) matters either way. Cookies need CSRF protection (AU4).
- Issue a new session id at login and on privilege change (prevents session fixation).
- Logout invalidates the session on the server, not only in the browser.
- JWTs: verify the signature with a fixed algorithm list (never accept `alg: none`), check `exp`, keep access tokens short-lived and rotate refresh tokens. The signing secret is long, random and server-only.

## AU4 CSRF

When the browser sends cookies automatically, another site can make the user's browser send a request to your app. Source: OWASP CSRF Prevention Cheat Sheet.

1. Use the framework's built-in CSRF protection where it exists (Django, Rails, Laravel, Next.js Server Actions check the origin).
2. Otherwise, a synchronizer token (stateful apps) or a signed double-submit cookie (stateless apps).
3. Fetch Metadata: reject state-changing requests where `Sec-Fetch-Site` is `cross-site`; fall back to checking `Origin`/`Referer` when the header is missing.
4. `SameSite` cookies are an extra layer, not the whole defense.
5. Never change state on `GET`.

Not affected: APIs authenticated only by an `Authorization` header that the browser does not add on its own.

## AU5 Login, signup and reset flows

- **Enumeration:** login, signup and password reset return the same message and similar timing whether the account exists or not ("If this email is registered, we sent a link").
- **Reset tokens:** random, single use, short expiry (for example 15-60 minutes), stored hashed, invalidated after a password change. The reset link uses a fixed base URL, not the request's `Host` header.
- **Email verification** before the account can act on other people's data or trigger emails.
- **Brute force:** rate limits per account and per IP on login, reset and OTP (OP1). Prefer slowing down over hard lockout, which lets an attacker lock users out.
- **Changing email or password** asks for the current password or a fresh login.

## AU6 MFA

Admin accounts and accounts with access to money or many users' data should have MFA. Hosting, domain, database and email provider accounts too - these are outside the code, so list them as a **Not sure** item for the user to confirm.
