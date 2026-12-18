# Transport and headers (HD1-HD4)

Headers can be set in the framework (`next.config.js` `headers()`, `helmet` for Express), the host (`vercel.json`, Netlify `_headers`, Cloudflare), or the web server (nginx, Apache `.htaccess`, Caddy). Check all three: a header set in the code may be overridden or missing in production. If a staging or live URL is available, `curl -sI <url>` shows what is actually sent.

## HD1 HTTPS and HSTS

- HTTP redirects to HTTPS with a 301, on every host name.
- No hard-coded `http://` URLs for scripts, styles, images, API calls or forms (mixed content).
- Cookies have the `Secure` flag.
- HSTS: `Strict-Transport-Security: max-age=63072000; includeSubDomains` (two years). Start with a short `max-age` if unsure that every subdomain supports HTTPS.
- `preload` is a separate decision: it puts the domain into browsers' built-in lists and is slow to undo. Recommend it only when the user confirms every subdomain is HTTPS-only, and point them to the preload requirements at hstspreload.org.

## HD2 Content-Security-Policy

A CSP tells the browser which scripts may run. It is the main backup against XSS.

**Pages rendered on the server** (Next.js, Express, Django, Laravel): use a strict, nonce-based policy. The server generates a new random nonce per response and adds it to each `<script>` tag.

```http
Content-Security-Policy: script-src 'nonce-RANDOM' 'strict-dynamic'; object-src 'none'; base-uri 'none'; frame-ancestors 'none'
```

**Static sites** (no server to make a nonce): list the allowed sources, or use hashes of inline scripts.

```http
Content-Security-Policy: default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; object-src 'none'; base-uri 'self'; form-action 'self'; frame-ancestors 'none'
```

Add each third-party origin the site really uses (analytics, payments, fonts, embeds) to the matching directive. Avoid `'unsafe-inline'` and `'unsafe-eval'` in `script-src`.

**Rollout:** send `Content-Security-Policy-Report-Only` first, watch the reports, then switch to enforcing. For reports, `report-to` with a `Reporting-Endpoints` header replaces the deprecated `report-uri`; send both until `report-to` is supported everywhere the users are.

## HD3 Other security headers

Source: OWASP HTTP Headers Cheat Sheet.

| Header | Value |
|---|---|
| `X-Content-Type-Options` | `nosniff` |
| `Referrer-Policy` | `strict-origin-when-cross-origin` |
| `Permissions-Policy` | turn off what the site does not use, for example `camera=(), microphone=(), geolocation=()` |
| Framing | CSP `frame-ancestors 'none'` (or `'self'`); `X-Frame-Options: DENY` only as a fallback for old browsers |
| `Cross-Origin-Opener-Policy` | `same-origin`, unless the site relies on popups that talk back to it (some OAuth and payment flows) |
| `X-XSS-Protection` | do not set it, or set `0`; the old filter caused problems and is gone from modern browsers |

## HD4 CORS

CORS decides which other sites may read your API's responses from a browser. It does not protect against CSRF and does not replace authentication.

**Findings:**
- `Access-Control-Allow-Origin: *` on an API that returns private data.
- The request's `Origin` reflected back without checking it, especially together with `Access-Control-Allow-Credentials: true`.
- Origin checks with `includes`/`endsWith` that accept `evil-example.com` or `example.com.evil.net`.
- `null` origin allowed.

**Fix:** compare against an exact list; send no CORS headers for other origins; add `Vary: Origin`.

```ts
const ALLOWED = new Set(["https://example.com", "https://app.example.com"]);

export function corsHeaders(origin: string | null): Record<string, string> {
  if (!origin || !ALLOWED.has(origin)) return { Vary: "Origin" }; // no CORS for unknown origins
  return {
    "Access-Control-Allow-Origin": origin,
    "Access-Control-Allow-Credentials": "true",
    "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE",
    "Access-Control-Allow-Headers": "Content-Type, Authorization",
    Vary: "Origin",
  };
}
```

Add `http://localhost:<port>` only in development configuration, never in the production list.
