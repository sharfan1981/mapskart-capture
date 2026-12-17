# Supabase backend

Migrations, demo seed, Edge Functions and database tests for Mapskart
Capture.

- `migrations/`: schema, row-level security, sync RPCs, photo storage,
  phone sign-in support (password-change flag, tag high-water).
- `seed/demo.sql`: a demo organisation, project, zones and species list.
- `functions/plantnet_identify/`: the Pl@ntNet species-ID proxy. The phone
  sends leaf photos here, so the Pl@ntNet key stays on the server.
- `test/`: Dart tests that run against a real Postgres (Supabase) database.

## Applying the migrations

Push all the migrations together; they apply in file-name order
(`20261214000100_schema`, `20261214000200_rls`, `20261214000300_sync`,
`20261214000400_storage`, `20261215000100_phone`,
`20261216000100_dashboard`, `20261217000100_service_role_grants`,
`20261217000200_phone_species_checks`):

```sh
supabase link --project-ref <your project ref>
supabase db push
```

Do not apply them one by one to a live project. Until the RLS migration
(`20261214000200_rls.sql`) has run, the tables have no row-level security,
and anyone with the anon key can read and write them.

### PostGIS caveat

The schema creates PostGIS in the `extensions` schema
(`create extension if not exists postgis with schema extensions`). If
PostGIS is already installed in the `public` schema of your project, that
statement does nothing and the migrations fail on `extensions.geography`.
Move it first (Dashboard > Database > Extensions, disable and re-enable it in
`extensions`, or `drop extension postgis; create extension postgis with
schema extensions;` on a project with no PostGIS data yet).

## Deploying the Pl@ntNet function

`plantnet_identify` forwards photos to Pl@ntNet with the key held as a
Supabase secret. Only signed-in users can call it. `verify_jwt` (on, the
default) is not enough by itself: it only checks the token's signature, and
the public anon key passes that. So the function also asks Supabase Auth
(`/auth/v1/user`) who the token belongs to, and answers 401
`{"error":"unauthorized"}` unless it is a real user.

1. Set the key (from my.plantnet.org) as a secret, in your own shell:

   ```sh
   supabase secrets set PLANTNET_API_KEY=your-key-from-my.plantnet.org
   ```

2. Deploy the function:

   ```sh
   supabase functions deploy plantnet_identify --remote
   ```

   If the CLI asks for Docker, deploy without it:
   `supabase functions deploy plantnet_identify --remote --use-api`.

- Without the secret the function answers 503 `{"error":"not_configured"}`,
  and the app shows "Photo ID needs a Pl@ntNet API key". The app shows the
  same when the function isn't deployed (Supabase answers 404).
- No match is 200 `{"results":[]}`. If Pl@ntNet refuses the key, the function
  answers 502 `{"error":"bad_key"}`.
- The phone sends the Pl@ntNet flora as `project` (`PLANTNET_PROJECT` in
  `config/secrets.json`, default `k-malesia`).
- Tests (need [Deno](https://deno.com)):
  `deno test supabase/functions/plantnet_identify/`.

## Deploying the admin_users function

`admin_users` is how the web dashboard's Users & access screen creates
collector accounts, invites people by email, adds existing people to a
project and resets passwords. It uses the service role, which Supabase sets
for every Edge Function (`SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_URL`,
`SUPABASE_ANON_KEY`): there is no secret to set, and the key never reaches the
browser.

The function answers 401 `{"error":"unauthorized"}` unless the token belongs
to a real user, and 403 `{"error":"needs_aal2"}` unless that user has passed
the 2-step (TOTP) check. Then a Super Admin may do anything, and an Admin
may only work on `user` people of a project they administer; anyone else gets
403 `{"error":"forbidden"}`.

It needs the dashboard migration (`next_collector_code`,
`on_auth_password_change`). Deploy it after that migration, with the user's
go-ahead:

```sh
supabase functions deploy admin_users --remote --use-api
```

- Invitations by email send the person to the dashboard's base URL (for
  example `https://<user>.github.io/<repo>/dashboard/`), passed as
  `redirect_to` and used only when it is on the caller's own origin. The
  invite session then lands on "Choose a new password". Add the dashboard's
  address to Authentication > URL Configuration > Redirect URLs, or Supabase
  falls back to the Site URL.
- A reset sets the new password first, then `must_change_password = true`, so
  the person must choose their own password at the next sign-in. If the flag
  can't be set, it answers 500 `{"error":"flag_failed"}`: the temporary
  password works, and the dashboard still shows it with a warning.
- An Admin (not a Super Admin) may reset only a User of a project they
  administer who is an Admin nowhere and whose every membership is in the
  Admin's own organisation(s).
- Tests (need [Deno](https://deno.com)):
  `deno test supabase/functions/admin_users/`.

## Demo seed

After the migrations, run `seed/demo.sql` once with the service role: paste
it into the Supabase SQL editor, or run it with `psql` against your project.
It is safe to run again.

It creates no people. To make your first Super Admin, follow the steps in
the comment at the top of `seed/demo.sql`:

1. Authentication > Add user: your email address and a password (choose it
   yourself; do not put it in the repository).
2. In the SQL editor, insert their `profiles` row with `is_super_admin`:

   ```sql
   insert into public.profiles
     (id, display_name, email, is_super_admin, must_change_password)
   select id, split_part(email, '@', 1), email, true, false
     from auth.users
    where email = '<your email>'
   on conflict (id) do update set is_super_admin = true;
   ```

3. Sign in to the dashboard and set up the 2-step check (authenticator app)
   when it asks. From there you add Admins and Users.

## Running the database tests

```sh
cd supabase/test
dart pub get
export MAPSKART_DB_URL='postgresql://...'   # in your own shell only
dart test .
```

- `MAPSKART_DB_URL` must be the **direct** connection string (port 5432),
  not the transaction pooler on port 6543: the tests use `set local role`
  and transaction-scoped settings, which the pooler does not keep.
- Set it in your own shell. Never commit it, and never put it in a file in
  the repository (`.env` included).
- Without `MAPSKART_DB_URL` every test is skipped.
- Each test runs in a transaction that is always rolled back, so the
  database is left as it was. Use a development project, not production.
