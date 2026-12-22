# Access control (AC1-AC5)

Broken access control is the first item of the OWASP Top 10:2025. Every check that matters must run on the server, per request.

## AC1 Database rules

When the browser talks to the database directly (Supabase, Firebase), the rules are the only protection.

- **Supabase / Postgres:** every table in an exposed schema has RLS enabled and policies limited to the owner. Look for tables without `enable row level security`, policies with `using (true)` on private data, and a secret key (`sb_secret_...` or `service_role`) used in client code. For details, use the `securing-supabase-tables` skill if it is installed.
- **Firestore / Firebase Storage / Realtime Database:** look for `allow read, write: if true;`, rules that only check `request.auth != null` (any logged-in user can read everyone's data), and test-mode rules with an expiry date.

```js
// Firestore: deny by default, owner-only access, role field cannot be changed by the user
match /databases/{database}/documents {
  match /{document=**} { allow read, write: if false; }
  match /users/{userId} {
    allow read: if request.auth != null && request.auth.uid == userId;
    allow update: if request.auth != null && request.auth.uid == userId
      && !request.resource.data.diff(resource.data).affectedKeys().hasAny(['role', 'isAdmin']);
  }
}
```

Rules that live only in a dashboard are not visible in the code: mark **Not sure** and tell the user where to look.

## AC2 Checks only in the UI (IDOR)

A hidden button is not a permission check. For each route that reads or changes a record by id, check that the server compares the record's owner (or team) with the session user.

Search: route handlers with `params.id`, `req.params.id`, `[id]` folders, `findUnique({ where: { id } })`, `delete`, `update` - then look for an ownership check before the action.

**Fix:** one shared helper, used by every route:

```ts
export async function getOwnedProject(projectId: string, userId: string) {
  const project = await db.project.findUnique({ where: { id: projectId } });
  if (!project || project.ownerId !== userId) {
    throw new HttpError(404); // 404 also hides whether the record exists
  }
  return project;
}
```

Better still: put the owner in the query (`where: { id, ownerId: userId }`).

## AC3 Admin and internal routes

`/admin`, `/internal`, `/debug`, `/api/admin/*`, API docs (Swagger), queue dashboards, test endpoints. Each must check the role on the server, not only in a layout or middleware that some routes skip. Check that middleware `matcher` patterns really cover every protected path. Remove test endpoints from production.

## AC4 Mass assignment

The server must not accept fields the user should not control: `role`, `isAdmin`, `ownerId`, `userId`, `price`, `balance`, `credits`, `isVerified`, `plan`.

Look for `...req.body` or the whole body passed to `create`/`update`. **Fix:** pick allowed fields with a schema (IN1); take the user id from the session and the price from the database.

## AC5 SSRF

The server fetches a URL that the user supplies (link previews, "import from URL", image proxies, webhooks the user configures, PDF rendering of user HTML). An attacker points it at internal addresses: `http://169.254.169.254/` (cloud metadata), `localhost`, `10.x`, `192.168.x`.

**Fix:** allow only `https`, resolve the hostname and reject private, loopback and link-local addresses, do not follow redirects blindly (re-check each hop), set a timeout and a size limit. Prefer an allowlist of domains when possible.
