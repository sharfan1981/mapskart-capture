// `admin_users` Edge Function: HTTP wiring only. The logic is in
// `handler.ts`. Creates collector accounts, invites by email, adds existing
// people to a project and resets passwords, with the service role.
//
// SUPABASE_URL, SUPABASE_ANON_KEY and SUPABASE_SERVICE_ROLE_KEY are set for
// every Edge Function. The service-role key never leaves this process.
//
// `verify_jwt` (the default) only checks the token's signature, and the
// public anon key passes that, so the handler asks Supabase Auth who the
// token belongs to, requires aal2, and then checks the caller's role.

import { createClient } from 'jsr:@supabase/supabase-js@2';

import {
  type AdminDb,
  type DbError,
  handle,
  type Role,
} from './handler.ts';

// The web dashboard calls this from a browser.
const CORS_HEADERS: Record<string, string> = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function withCors(res: Response): Response {
  const headers = new Headers(res.headers);
  for (const [k, v] of Object.entries(CORS_HEADERS)) headers.set(k, v);
  return new Response(res.body, { status: res.status, headers });
}

const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
const anonKey = Deno.env.get('SUPABASE_ANON_KEY') ?? '';
const client = createClient(
  supabaseUrl,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
  { auth: { persistSession: false, autoRefreshToken: false } },
);

function dbError(
  e: { code?: string; message: string } | null,
): DbError | null {
  return e === null ? null : { code: e.code, message: e.message };
}

/** The service-role client as the narrow interface the handler uses. */
const db: AdminDb = {
  auth: {
    admin: {
      createUser: (attrs) => client.auth.admin.createUser(attrs),
      inviteUserByEmail: (email, options) =>
        client.auth.admin.inviteUserByEmail(email, options),
      updateUserById: (id, attrs) => client.auth.admin.updateUserById(id, attrs),
      deleteUser: (id) => client.auth.admin.deleteUser(id),
    },
  },
  async isSuperAdmin(userId) {
    const { data, error } = await client
      .from('profiles')
      .select('is_super_admin')
      .eq('id', userId)
      .maybeSingle();
    if (error) throw new Error(error.message);
    return data?.is_super_admin === true;
  },
  async profileOf(userId) {
    const { data, error } = await client
      .from('profiles')
      .select('display_name')
      .eq('id', userId)
      .maybeSingle();
    if (error) throw new Error(error.message);
    return data === null ? null : { display_name: data.display_name as string | null };
  },
  async membershipsOf(userId) {
    const { data, error } = await client
      .from('project_members')
      .select('project_id, role')
      .eq('user_id', userId);
    if (error) throw new Error(error.message);
    return (data ?? []).map((m) => ({
      project_id: m.project_id as string,
      role: m.role as Role,
    }));
  },
  async organisationOf(projectId) {
    const { data, error } = await client
      .from('projects')
      .select('organisation_id')
      .eq('id', projectId)
      .maybeSingle();
    if (error) throw new Error(error.message);
    return data === null ? null : (data.organisation_id as string);
  },
  async insertProfile(row) {
    const { error } = await client.from('profiles').insert(row);
    return dbError(error);
  },
  async setMustChangePassword(userId, value) {
    const { error } = await client
      .from('profiles')
      .update({ must_change_password: value })
      .eq('id', userId);
    return dbError(error);
  },
  async insertMember(row) {
    const { error } = await client.from('project_members').insert(row);
    return dbError(error);
  },
  async nextCollectorCode(projectId, name) {
    const { data, error } = await client.rpc('next_collector_code', {
      p_project: projectId,
      p_name: name,
    });
    return {
      code: typeof data === 'string' ? data : null,
      error: dbError(error),
    };
  },
};

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: CORS_HEADERS });
  }
  if (req.method !== 'POST') {
    return withCors(
      new Response(JSON.stringify({ error: 'invalid' }), {
        status: 405,
        headers: { 'Content-Type': 'application/json' },
      }),
    );
  }
  let body: unknown;
  try {
    body = await req.json();
  } catch {
    body = undefined; // handle() answers 400 invalid
  }
  const res = await handle(
    body,
    {
      authorization: req.headers.get('Authorization'),
      origin: req.headers.get('Origin'),
    },
    { db, fetch, supabaseUrl, anonKey },
  );
  return withCors(res);
});
