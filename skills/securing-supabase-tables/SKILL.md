---
name: securing-supabase-tables
description: Row Level Security (RLS), access grant and type-safety rules for Supabase projects. Use when creating or changing Supabase tables, views, database functions, Storage buckets, migrations or RLS policies, writing code that queries Supabase with supabase-js, handling Supabase keys, or reviewing a Supabase project's security - even if the user only asks for "a new table" or "a quick query".
compatibility: Checks use the Supabase CLI, the Supabase MCP server, or access to the Supabase dashboard.
---

# Securing Supabase tables

With Supabase, the browser talks to the database directly using a public key (the publishable key, `sb_publishable_...`; in older projects the `anon` key). Two layers protect the data:

- **Grants** decide whether a role (`anon` = signed out, `authenticated` = signed in) can reach a table at all.
- **Row Level Security (RLS)** decides which rows that role can see or change. It is the only thing that stops one user from reading another user's rows.

A table in an exposed schema (normally `public`) that is granted to `anon` and has no RLS is open to anyone who opens the site.

## Rules

1. **Grants, RLS and policies go in the same migration that creates the table.** Never leave them for later.
   ```sql
   create table public.notes (
     id uuid primary key default gen_random_uuid(),
     user_id uuid not null references auth.users (id) on delete cascade,
     body text not null
   );
   grant select, insert on public.notes to authenticated;
   alter table public.notes enable row level security;

   create policy "Users read own notes" on public.notes
     for select to authenticated using ((select auth.uid()) = user_id);
   create policy "Users add own notes" on public.notes
     for insert to authenticated with check ((select auth.uid()) = user_id);
   ```
   RLS on with no policy blocks everyone; add one policy per operation the app needs (`select`, `insert`, `update`, `delete`). Wrapping `auth.uid()` in `select` lets Postgres evaluate it once per query instead of once per row.

   Supabase no longer exposes new `public` tables automatically: without a `grant`, supabase-js gets error `42501` (permission denied) before RLS is even checked. Grant each role only the operations it needs, to `anon` only when signed-out visitors need the table, and to `service_role` when server code uses the table through the secret key. Tables from before this change keep their old automatic grants, so on those RLS is the only protection.
2. **No `using (true)` on writes.** Use it on `select` only when the data is meant to be public, and say so to the user.
3. **Views:** create them with `with (security_invoker = true)`. Otherwise a view runs as its owner and skips the RLS of the tables under it.
4. **The secret key (`sb_secret_...`) and the older `service_role` key bypass RLS.** Use them only in server code (API routes, edge functions). Never put them in client code or in an env var the bundler exposes (`NEXT_PUBLIC_*`, `VITE_*`, `EXPO_PUBLIC_*`).
   Use the publishable and secret keys in new code. Supabase is retiring the `anon` and `service_role` keys: if the project still uses them, tell the user and point to https://supabase.com/docs/guides/getting-started/migrating-to-new-api-keys. Do not switch keys in a running project without approval.
5. **`security definer` functions skip RLS.** They run with their creator's rights, and in an exposed schema anyone can call them through the API. Prefer `security invoker` (the default). When `definer` is really needed: keep the function in a schema that is not exposed, or check the caller inside it (`auth.uid()`) and limit who can run it:
   ```sql
   create function public.my_note_count() returns bigint
     language sql security definer set search_path = ''
     as $$ select count(*) from public.notes where user_id = (select auth.uid()) $$;
   revoke execute on function public.my_note_count() from public, anon;
   grant execute on function public.my_note_count() to authenticated;
   ```
   Always set `search_path = ''` and write schema names in full inside the function.
6. **Storage has its own rules.** Files are protected by policies on `storage.objects`. A public bucket serves every file to anyone who has its path, whatever the policies say, so personal files go in a private bucket. Put each user's files in a folder named after their id and check that folder in the policy:
   ```sql
   create policy "Users upload to own folder" on storage.objects
     for insert to authenticated with check (
       bucket_id = 'documents' and (storage.foldername(name))[1] = (select auth.uid())::text
     );
   ```
   Add matching `select`, `update` and `delete` policies for what the app does. A policy that checks only `bucket_id` lets every user reach every file in the bucket.
7. **Never decide permissions from `user_metadata`.** Users can edit it themselves, so a role stored there lets anyone make themselves admin. Keep roles in `app_metadata` or in a table users cannot write to. Values in the token stay old until it is refreshed.
8. **Generated types, not hand-written ones.** Generate them from the schema and pass them to the client, so a renamed column breaks the build instead of production:
   With the Supabase CLI (or the Supabase MCP `generate_typescript_types` tool):
   ```bash
   supabase gen types typescript --project-id <project-id> > src/types/database.types.ts
   ```
   ```ts
   const supabase = createClient<Database>(url, publishableKey)
   ```
   Regenerate after every migration. Do not silence type errors with `any` or `as`.

## Before you say it is done

1. Run the Supabase security advisor (dashboard → Advisors, or the Supabase MCP `get_advisors` tool with type `security`). Fix every RLS-related warning, or tell the user why one stays.
2. Every table you created or changed has RLS enabled, plus a grant and a policy for each operation the app uses.
3. Every `security definer` function and Storage bucket you touched follows rules 5 and 6.
4. Types were regenerated after the last migration and the project type-checks.

If you cannot run one of these checks, tell the user which one and why.

## Common mistakes

- Turning RLS off "to make it work" when a query returns no rows. Empty results with RLS on usually mean a missing or wrong policy; fix the policy.
- Answering a `42501` error with a grant on all tables or to `anon`. Grant the one operation on the one table, to the role that needs it.
- An `update` policy without a matching `select` policy: the update finds no visible rows and silently changes nothing.
- Testing only while signed in as the owner, or in the dashboard's SQL Editor, which skips RLS by default. Test through the app, and also as a signed-out user and as a second user.
