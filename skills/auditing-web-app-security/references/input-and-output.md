# Input and output (IN1-IN6)

## IN1 Server-side validation

Client-side validation is for the user's convenience; it protects nothing. Every API route and server action validates its input on the server with a schema: type, length, range, allowed values. Unknown fields are dropped (see AC4).

```ts
import { z } from "zod";

export const CreateOrder = z.object({
  productId: z.string().uuid(),
  quantity: z.number().int().min(1).max(100),
  note: z.string().max(500).optional(),
  // no price: the server reads it from the database
});
```

Equivalents: Valibot, Joi, Yup (JS); Pydantic (Python); Laravel validation (PHP). Also set a request body size limit.

## IN2 Injection

- **SQL:** user input concatenated into queries (`+`, template literals, `f"..."`, `.format`, `sprintf`). Also raw-query escape hatches in ORMs: `$queryRawUnsafe`, `knex.raw` with interpolation, `sequelize.query` with interpolation. **Fix:** parameters (`$1`, `?`) or the ORM's safe API.
- **Dynamic identifiers:** column names, sort order and table names cannot be parameters - map them through an allowlist.
- **NoSQL:** request objects passed straight into MongoDB queries (`{ email: req.body.email }` where the body sends `{ "$ne": null }`). Validate types first (IN1).
- **Commands:** `exec`, `execSync`, `child_process` with a shell, `os.system`, `subprocess(..., shell=True)` with user input. **Fix:** no shell, pass arguments as an array.
- **Email headers:** user input in `To`, `Subject` or other headers of contact forms - strip line breaks.

## IN3 XSS

- React/Vue/Svelte/Angular escape output by default. Look for the escape hatches: `dangerouslySetInnerHTML`, `v-html`, `{@html}`, `[innerHTML]`, `innerHTML`, `outerHTML`, `insertAdjacentHTML`, `document.write`, `eval`, `new Function`.
- Markdown or rich text rendered to HTML without sanitizing.
- User-supplied URLs in `href` or `src`: allow only `https:`, `http:` and `mailto:` - this blocks `javascript:` URLs.
- Server templates with escaping turned off (`|safe`, `{!! !!}`, `<%- %>`).

**Fix:** render as text; if HTML is required, sanitize with DOMPurify and a narrow allowlist of tags and attributes. A strict CSP (HD2) limits the damage when a bug slips through.

## IN4 File uploads

- Size limit enforced on the server (and on the proxy, for example nginx `client_max_body_size`).
- Check the real type from the file's first bytes (magic bytes), not the extension or the client's `Content-Type`.
- Never use the user's file name as the path: generate a random name (UUID) and keep the original only as metadata. This prevents path traversal (`../../`).
- Store uploads outside the web root or in object storage (S3, R2, Supabase Storage), never where the server can execute them (a `.php` upload in a PHP folder runs as code).
- SVG and HTML files can carry scripts: serve them with `Content-Disposition: attachment` or from a separate domain, or reject them.
- Private files use signed, expiring URLs, and the bucket rules are checked like AC1.

## IN5 Open redirects

Parameters such as `?next=`, `?redirect=`, `?returnTo=`, `?url=` that send the user anywhere make phishing look legitimate and can leak OAuth codes. **Fix:** accept only relative paths that start with a single `/` (reject `//evil.com` and `/\evil.com`) or an allowlist of hosts.

## IN6 Error messages and failing closed

- Production responses never contain stack traces, SQL errors, file paths, table names or environment values. Show a generic message with a reference id; log the details on the server.
- **Fail closed:** when a permission check, signature check or external call throws, the request is denied - never allowed by default. Look for `catch` blocks that swallow errors in auth code and continue. (OWASP Top 10:2025 A10, Mishandling of Exceptional Conditions.)
