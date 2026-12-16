-- The service role (used only inside Edge Functions, e.g. admin_users) needs
-- table access of its own. It bypasses RLS, but not table privileges, and
-- newer Supabase projects no longer give it any on tables created by
-- `postgres`: the hosted default ACL grants it only truncate, references,
-- trigger and maintain. The local stack still grants everything, so the
-- tests passed while the live admin_users function was refused reading
-- `profiles` and answered 500.
--
-- Grant what the server-side code uses, for the tables that exist and for
-- any a later migration adds.

grant select, insert, update, delete on all tables in schema public
  to service_role;
grant usage, select on all sequences in schema public to service_role;

alter default privileges for role postgres in schema public
  grant select, insert, update, delete on tables to service_role;
alter default privileges for role postgres in schema public
  grant usage, select on sequences to service_role;
