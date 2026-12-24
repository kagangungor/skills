# Auth and sessions (AU1-AU8)

If the project uses a managed auth provider (Supabase Auth, Firebase Auth, Clerk, Auth0, Auth.js with a provider), AU1, AU2 and most of AU7 and AU8 are handled by the provider: check its settings instead (allowed redirect URLs, code lifetime) and mark the code items N/A. Writing custom password auth is itself worth a note: a managed provider removes a whole class of mistakes.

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

- **Enumeration:** login, signup and password reset must not reveal whether an account exists. Compare the two cases: same message ("If this email is registered, we sent a link"), same status code, similar response time. See the example below.
- **Reset tokens:** random, single use, short expiry (for example 15-60 minutes), stored hashed, invalidated after a password change. The reset link uses a fixed base URL, not the request's `Host` header.
- **Email verification** before the account can act on other people's data or trigger emails.
- **Brute force:** rate limits per account and per IP on login, reset and OTP (OP1). Prefer slowing down over hard lockout, which lets an attacker lock users out.
- **Changing email or password** asks for the current password or a fresh login.

Login usually leaks through timing: when the account does not exist, the code returns early and skips the slow password hash. **Fix:** do the same work in both cases.

```ts
const user = await findUserByEmail(email);
// DUMMY_HASH: a real hash, created once with the same algorithm and settings
const ok = await argon2.verify(user?.passwordHash ?? DUMMY_HASH, password);
if (!user || !ok) return invalidLogin(); // one message, one status code
```

For password reset, answer first and send the email from a queue, so sending does not slow down only the real accounts. For signup, show "Check your email" in both cases and write to the existing owner instead. Some products choose to say "already registered" on signup because it is clearer; then a rate limit and a CAPTCHA on that form are the minimum, and the report says it is a known trade-off.

## AU6 MFA

Admin accounts and accounts with access to money or many users' data should have MFA. Hosting, domain, database and email provider accounts too - these are outside the code, so list them as a **Not sure** item for the user to confirm.

## AU7 Sign in with Google and other providers (OAuth / OpenID Connect)

Sources: OWASP OAuth 2.0 Cheat Sheet, RFC 9700, Google's OpenID Connect documentation. A maintained library or managed provider does most of this; check hand-written flows closely.

- **Redirect URLs** registered at the provider are exact addresses, with no wildcards and no leftover test domains. Only `localhost` may use `http`. An open redirect on your own site (IN5) can leak the login code.
- **Authorization code flow with PKCE** (`S256`). `response_type=token` (the implicit flow) is deprecated: report it.
- **`state` or `nonce`** is random, tied to the browser that started the login, used once and compared on return. Without it, or PKCE, an attacker can log a victim into the attacker's account.
- **ID token** checked on the server: signature, `iss`, `aud` (your client id) and `exp`. Never trust an email or user id that the browser posts after the login.
- **Users are matched by the provider's `sub`**, not by email, which can change.
- **Linking to an existing account by email** only when the provider marks the email as verified **and** the existing account has verified it too. Otherwise someone can register the victim's address first and share the account later. When in doubt, ask for a login to the existing account before linking.
- **Scopes:** only what the app uses. The client secret and refresh tokens stay on the server (SC1).

## AU8 One-time codes (SMS, email, authenticator app)

Source: OWASP Multifactor Authentication Cheat Sheet. A 6-digit code has only a million values, so the limits around it are the protection.

- Generated with a cryptographic random generator, not `Math.random()`.
- Short lifetime, for example 5-10 minutes, checked on the server.
- Works once: deleted on success. A resend creates a new code and cancels the old one.
- A strict limit on wrong attempts per code and per account, for example 5, after which the code is void. A limit only per IP is easy to get around.
- Tied to the account and the action it was sent for: a code for login does not confirm a payment.
- Never in the API response, the logs or the URL. Look for a debug field or a fixed test code such as `000000` that still works in production.
- Authenticator apps (TOTP): the seed is stored encrypted, and a code that was already accepted is refused the second time.
