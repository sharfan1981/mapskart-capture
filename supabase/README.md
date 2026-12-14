# Supabase backend

Migrations, demo seed and database tests for Mapskart Capture.

- `migrations/`: schema, row-level security, sync RPCs, photo storage,
  phone sign-in support (password-change flag, tag high-water).
- `seed/demo.sql`: a demo organisation, project, zones and species list.
- `test/`: Dart tests that run against a real Postgres (Supabase) database.

## Applying the migrations

Push all five migrations together (they apply in file-name order:
`...0100_schema`, `...0200_rls`, `...0300_sync`, `...0400_storage`,
`20261215000100_phone`):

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

## Demo seed

After the migrations, run `seed/demo.sql` once with the service role: paste
it into the Supabase SQL editor, or run it with `psql` against your project.
It is safe to run again.

It creates no people. To make your first Super Admin, follow the steps in
the comment at the top of `seed/demo.sql` (add the user in Authentication,
then insert their `profiles` row with `is_super_admin = true`).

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
