---
name: securing-supabase-tables
description: Row Level Security (RLS) and type-safety rules for Supabase projects. Use when creating or changing Supabase tables, views, migrations or RLS policies, writing code that queries Supabase with supabase-js, handling Supabase keys, or reviewing a Supabase project's security - even if the user only asks for "a new table" or "a quick query".
compatibility: Checks use the Supabase CLI, the Supabase MCP server, or access to the Supabase dashboard.
---

# Securing Supabase tables

With Supabase, the browser talks to the database directly using the public anon key. The only thing that stops one user from reading or changing another user's rows is Row Level Security (RLS). A table without RLS in an exposed schema (normally `public`) is open to anyone who has the project URL.

## Rules

1. **Enable RLS in the same migration that creates the table.** Never leave it for later.
   ```sql
   create table public.notes (
     id uuid primary key default gen_random_uuid(),
     user_id uuid not null references auth.users (id) on delete cascade,
     body text not null
   );
   alter table public.notes enable row level security;

   create policy "Users read own notes" on public.notes
     for select to authenticated using ((select auth.uid()) = user_id);
   create policy "Users add own notes" on public.notes
     for insert to authenticated with check ((select auth.uid()) = user_id);
   ```
   RLS on with no policy blocks everyone; add one policy per operation the app needs (`select`, `insert`, `update`, `delete`). Wrapping `auth.uid()` in `select` lets Postgres evaluate it once per query instead of once per row.
2. **No `using (true)` on writes.** Use it on `select` only when the data is meant to be public, and say so to the user.
3. **Views:** create them with `with (security_invoker = true)`. Otherwise a view runs as its owner and skips the RLS of the tables under it.
4. **The `service_role` key bypasses RLS.** Use it only in server code (API routes, edge functions). Never put it in client code or in an env var the bundler exposes (`NEXT_PUBLIC_*`, `VITE_*`, `EXPO_PUBLIC_*`).
5. **Generated types, not hand-written ones.** Generate them from the schema and pass them to the client, so a renamed column breaks the build instead of production:
   With the Supabase CLI (or the Supabase MCP `generate_typescript_types` tool):
   ```bash
   supabase gen types typescript --project-id <project-id> > src/types/database.types.ts
   ```
   ```ts
   const supabase = createClient<Database>(url, anonKey)
   ```
   Regenerate after every migration. Do not silence type errors with `any` or `as`.

## Before you say it is done

1. Run the Supabase security advisor (dashboard → Advisors, or the Supabase MCP `get_advisors` tool with type `security`). Fix every RLS-related warning, or tell the user why one stays.
2. Every table you created or changed has RLS enabled and a policy for each operation the app uses.
3. Types were regenerated after the last migration and the project type-checks.

If you cannot run one of these checks, tell the user which one and why.

## Common mistakes

- Turning RLS off "to make it work" when a query returns no rows. Empty results with RLS on usually mean a missing or wrong policy; fix the policy.
- An `update` policy without a matching `select` policy: the update finds no visible rows and silently changes nothing.
- Testing only while signed in as the owner. Also test as a signed-out user and as a second user.
