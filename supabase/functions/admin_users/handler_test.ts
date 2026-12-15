// Run: deno test supabase/functions/admin_users/

import { assert, assertEquals } from 'jsr:@std/assert@1';

import {
  type AdminDb,
  type AuthError,
  type AuthResult,
  type DbError,
  handle,
  loginEmailFor,
  type Role,
} from './handler.ts';

const ORG = '00000000-0000-4000-8000-0000000000a1';
const OTHER_ORG = '00000000-0000-4000-8000-0000000000a2';
const PROJ_A = '00000000-0000-4000-8000-00000000000a';
const PROJ_B = '00000000-0000-4000-8000-00000000000b';
const PROJ_C = '00000000-0000-4000-8000-00000000000c'; // other organisation
const SUPER = '00000000-0000-4000-8000-000000000001';
const ADMIN_A = '00000000-0000-4000-8000-000000000002';
const COLLECTOR_A = '00000000-0000-4000-8000-000000000003';
const COLLECTOR_B = '00000000-0000-4000-8000-000000000004';
const OUTSIDER = '00000000-0000-4000-8000-000000000005';
const ADMIN_B = '00000000-0000-4000-8000-000000000006';
const NEW_ID = '00000000-0000-4000-8000-0000000000ff';

function b64url(obj: unknown): string {
  return btoa(JSON.stringify(obj))
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '');
}

/** `Bearer <jwt>` for [sub] with the given authenticator level. */
function bearer(sub: string, aal = 'aal2'): string {
  return `Bearer ${b64url({ alg: 'HS256' })}.${b64url({ sub, aal })}.sig`;
}

/** A fake fetch for `/auth/v1/user`: the anon token is no user. */
function fakeFetch(): typeof fetch {
  return ((input: string | URL | Request, init?: RequestInit) => {
    assert(String(input).endsWith('/auth/v1/user'));
    const auth = new Headers(init?.headers).get('Authorization') ?? '';
    if (auth.includes('anon')) {
      return Promise.resolve(new Response('{}', { status: 401 }));
    }
    const payload = auth.split('.')[1] ?? '';
    const sub = (JSON.parse(atob(payload.replace(/-/g, '+').replace(/_/g, '/')))
      .sub) as string;
    return Promise.resolve(
      new Response(JSON.stringify({ id: sub }), { status: 200 }),
    );
  }) as typeof fetch;
}

interface Member {
  project_id: string;
  user_id: string;
  role: Role;
}

/** A fake service-role client over in-memory tables; records the calls. */
function fakeDb(opts: {
  insertMemberErrors?: DbError[]; // consumed one per insertMember call
  profileError?: DbError;
  createError?: AuthError;
  throwOnMemberInsert?: boolean;
  codes?: string[]; // consumed one per next_collector_code call
  extraMembers?: Member[];
  flagError?: DbError;
} = {}) {
  const calls: string[] = [];
  const profiles = new Map<string, { display_name: string; is_super: boolean }>([
    [SUPER, { display_name: 'Sue', is_super: true }],
    [ADMIN_A, { display_name: 'Adam', is_super: false }],
    [COLLECTOR_A, { display_name: 'Farah K', is_super: false }],
    [COLLECTOR_B, { display_name: 'Bala', is_super: false }],
    [OUTSIDER, { display_name: 'Olly', is_super: false }],
    [ADMIN_B, { display_name: 'Bea', is_super: false }],
  ]);
  const members: Member[] = [
    { project_id: PROJ_A, user_id: ADMIN_A, role: 'admin' },
    { project_id: PROJ_A, user_id: COLLECTOR_A, role: 'user' },
    { project_id: PROJ_B, user_id: COLLECTOR_A, role: 'user' },
    { project_id: PROJ_B, user_id: COLLECTOR_B, role: 'user' },
    { project_id: PROJ_C, user_id: OUTSIDER, role: 'user' },
    { project_id: PROJ_B, user_id: ADMIN_B, role: 'admin' },
    { project_id: PROJ_A, user_id: ADMIN_B, role: 'user' },
    ...(opts.extraMembers ?? []),
  ];
  const projects = new Map([[PROJ_A, ORG], [PROJ_B, ORG], [PROJ_C, OTHER_ORG]]);
  const profileInserts: Record<string, unknown>[] = [];
  const memberInserts: Record<string, unknown>[] = [];
  const created: Record<string, unknown>[] = [];
  const invited: { email: string; options: { redirectTo?: string } }[] = [];
  const flagUpdates: boolean[] = [];
  const codes = [...(opts.codes ?? ['FK'])];
  const memberErrors = [...(opts.insertMemberErrors ?? [])];

  const ok = (): AuthResult => ({ data: { user: { id: NEW_ID } }, error: null });

  const db: AdminDb = {
    auth: {
      admin: {
        createUser: (attrs) => {
          calls.push('createUser');
          created.push(attrs);
          return Promise.resolve(
            opts.createError
              ? { data: { user: null }, error: opts.createError }
              : ok(),
          );
        },
        inviteUserByEmail: (email, options) => {
          calls.push('inviteUserByEmail');
          invited.push({ email, options });
          return Promise.resolve(ok());
        },
        updateUserById: () => {
          calls.push('updateUserById');
          return Promise.resolve({ data: { user: { id: 'x' } }, error: null });
        },
        deleteUser: (id) => {
          calls.push(`deleteUser:${id}`);
          return Promise.resolve({ error: null });
        },
      },
    },
    isSuperAdmin: (id) => Promise.resolve(profiles.get(id)?.is_super ?? false),
    profileOf: (id) => {
      const p = profiles.get(id);
      return Promise.resolve(p ? { display_name: p.display_name } : null);
    },
    membershipsOf: (id) =>
      Promise.resolve(
        members.filter((m) => m.user_id === id).map((m) => ({
          project_id: m.project_id,
          role: m.role,
        })),
      ),
    organisationOf: (id) => Promise.resolve(projects.get(id) ?? null),
    insertProfile: (row) => {
      calls.push('insertProfile');
      profileInserts.push(row);
      return Promise.resolve(opts.profileError ?? null);
    },
    setMustChangePassword: (_id, value) => {
      calls.push('setMustChangePassword');
      flagUpdates.push(value);
      return Promise.resolve(opts.flagError ?? null);
    },
    insertMember: (row) => {
      calls.push('insertMember');
      if (opts.throwOnMemberInsert) throw new Error('db down');
      memberInserts.push(row);
      return Promise.resolve(memberErrors.shift() ?? null);
    },
    nextCollectorCode: () => {
      calls.push('nextCollectorCode');
      return Promise.resolve({ code: codes.shift() ?? 'ZZ', error: null });
    },
  };
  return {
    db,
    calls,
    profileInserts,
    memberInserts,
    created,
    invited,
    flagUpdates,
  };
}

async function call(
  body: unknown,
  who: { sub: string; aal?: string; anon?: boolean },
  fake = fakeDb(),
  origin: string | null = 'https://dash.example.com',
) {
  const authorization = who.anon
    ? 'Bearer anon.key.sig'
    : bearer(who.sub, who.aal ?? 'aal2');
  const res = await handle(body, { authorization, origin }, {
    db: fake.db,
    fetch: fakeFetch(),
    supabaseUrl: 'https://x.supabase.co',
    anonKey: 'anon',
  });
  return { res, json: await res.json(), fake };
}

const staffBody = {
  action: 'create_collector',
  project_id: PROJ_A,
  display_name: 'Farah Kamal',
  role: 'user',
  staff_id: 'AR01',
  temp_password: 'temp-pass-1',
};

Deno.test('login_email_matches_dart_rule', () => {
  assertEquals(loginEmailFor(' AR01 '), 'ar01@staff.mapskart.com.my');
  assertEquals(loginEmailFor('Me@Example.com'), 'me@example.com');
});

Deno.test('rejects_anon_token', async () => {
  const { res, json } = await call(staffBody, { sub: '', anon: true });
  assertEquals(res.status, 401);
  assertEquals(json, { error: 'unauthorized' });
});

Deno.test('rejects_missing_token', async () => {
  const res = await handle(staffBody, { authorization: null, origin: null }, {
    db: fakeDb().db,
    fetch: fakeFetch(),
    supabaseUrl: 'https://x.supabase.co',
    anonKey: 'anon',
  });
  assertEquals(res.status, 401);
});

Deno.test('rejects_aal1_caller', async () => {
  const { res, json, fake } = await call(staffBody, {
    sub: SUPER,
    aal: 'aal1',
  });
  assertEquals(res.status, 403);
  assertEquals(json, { error: 'needs_aal2' });
  assertEquals(fake.calls, []);
});

Deno.test('admin_cannot_create_admin', async () => {
  const { res, json, fake } = await call(
    { ...staffBody, role: 'admin' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 403);
  assertEquals(json, { error: 'forbidden' });
  assert(!fake.calls.includes('createUser'));
});

Deno.test('admin_cannot_create_in_other_project', async () => {
  const { res, fake } = await call(
    { ...staffBody, project_id: PROJ_B },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 403);
  assert(!fake.calls.includes('createUser'));
});

Deno.test('plain_user_is_forbidden', async () => {
  const { res } = await call(staffBody, { sub: COLLECTOR_A });
  assertEquals(res.status, 403);
});

Deno.test('super_admin_can_create_admin', async () => {
  const { res, fake } = await call(
    { ...staffBody, role: 'admin' },
    { sub: SUPER },
  );
  assertEquals(res.status, 200);
  assertEquals(fake.memberInserts[0].role, 'admin');
});

Deno.test('create_collector_staff_id_sets_must_change', async () => {
  const { res, json, fake } = await call(staffBody, { sub: ADMIN_A });
  assertEquals(res.status, 200);
  assertEquals(json, { user_id: NEW_ID, collector_code: 'FK' });
  assertEquals(fake.created[0], {
    email: 'ar01@staff.mapskart.com.my',
    password: 'temp-pass-1',
    email_confirm: true,
  });
  assertEquals(fake.profileInserts[0].must_change_password, true);
  assertEquals(fake.profileInserts[0].staff_id, 'AR01');
  assertEquals(fake.memberInserts[0], {
    project_id: PROJ_A,
    user_id: NEW_ID,
    role: 'user',
    collector_code: 'FK',
  });
});

Deno.test('create_collector_email_invites', async () => {
  const { res, fake } = await call(
    {
      action: 'create_collector',
      project_id: PROJ_A,
      display_name: 'Farah Kamal',
      role: 'user',
      email: 'Farah@Example.com',
    },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 200);
  assert(fake.calls.includes('inviteUserByEmail'));
  assert(!fake.calls.includes('createUser'));
  assertEquals(fake.invited[0].email, 'farah@example.com');
  assertEquals(
    fake.invited[0].options.redirectTo,
    'https://dash.example.com/',
  );
  // Invitees choose their own password after the link signs them in.
  assertEquals(fake.profileInserts[0].must_change_password, true);
});

Deno.test('invite_redirect_to_on_same_origin_is_used', async () => {
  const { fake } = await call(
    {
      action: 'create_collector',
      project_id: PROJ_A,
      display_name: 'Farah Kamal',
      role: 'user',
      email: 'farah@example.com',
      redirect_to: 'https://dash.example.com/repo/dashboard/',
    },
    { sub: ADMIN_A },
  );
  assertEquals(
    fake.invited[0].options.redirectTo,
    'https://dash.example.com/repo/dashboard/',
  );
});

Deno.test('invite_redirect_to_on_other_origin_is_ignored', async () => {
  const { fake } = await call(
    {
      action: 'create_collector',
      project_id: PROJ_A,
      display_name: 'Farah Kamal',
      role: 'user',
      email: 'farah@example.com',
      redirect_to: 'https://evil.example.net/phish/',
    },
    { sub: ADMIN_A },
  );
  assertEquals(
    fake.invited[0].options.redirectTo,
    'https://dash.example.com/',
  );
});

Deno.test('create_collector_needs_password_or_email', async () => {
  const { res, json } = await call(
    { ...staffBody, temp_password: undefined },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 400);
  assertEquals(json, { error: 'invalid' });
});

Deno.test('create_collector_short_password_is_invalid', async () => {
  const { res } = await call(
    { ...staffBody, temp_password: 'short' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 400);
});

Deno.test('duplicate_staff_id_is_409', async () => {
  const fake = fakeDb({
    createError: { code: 'email_exists', status: 422, message: 'exists' },
  });
  const { res, json } = await call(staffBody, { sub: ADMIN_A }, fake);
  assertEquals(res.status, 409);
  assertEquals(json, { error: 'staff_id_taken' });
  assert(!fake.calls.includes('insertProfile'));
});

Deno.test('create_rolls_back_auth_user_on_member_failure', async () => {
  const fake = fakeDb({
    insertMemberErrors: [{ code: '23514', message: 'boom' }],
  });
  const { res } = await call(staffBody, { sub: ADMIN_A }, fake);
  assertEquals(res.status, 500);
  assert(fake.calls.includes(`deleteUser:${NEW_ID}`));
});

Deno.test('create_rolls_back_auth_user_on_profile_failure', async () => {
  const fake = fakeDb({ profileError: { code: '23505', message: 'dup' } });
  const { res, json } = await call(staffBody, { sub: ADMIN_A }, fake);
  assertEquals(res.status, 409);
  assertEquals(json, { error: 'staff_id_taken' });
  assert(fake.calls.includes(`deleteUser:${NEW_ID}`));
  assert(!fake.calls.includes('insertMember'));
});

Deno.test('create_retries_code_on_collision', async () => {
  const fake = fakeDb({
    codes: ['FK', 'FKA'],
    insertMemberErrors: [{
      code: '23505',
      message: 'duplicate key ... project_members_collector_code_key',
    }],
  });
  const { res, json } = await call(staffBody, { sub: ADMIN_A }, fake);
  assertEquals(res.status, 200);
  assertEquals(json.collector_code, 'FKA');
  assertEquals(fake.memberInserts.length, 2);
  assert(!fake.calls.some((c) => c.startsWith('deleteUser')));
});

Deno.test('create_gives_up_after_three_collisions', async () => {
  const clash = { code: '23505', message: 'collector_code_in_use' };
  const fake = fakeDb({
    codes: ['AA', 'AB', 'AC'],
    insertMemberErrors: [clash, clash, clash],
  });
  const { res } = await call(staffBody, { sub: ADMIN_A }, fake);
  assertEquals(res.status, 409);
  assertEquals(fake.memberInserts.length, 3);
  assert(fake.calls.includes(`deleteUser:${NEW_ID}`));
});

Deno.test('reset_password_sets_must_change_password', async () => {
  const { res, fake } = await call(
    { action: 'reset_password', user_id: COLLECTOR_A, temp_password: 'new-temp-9' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 200);
  const update = fake.calls.indexOf('updateUserById');
  const flag = fake.calls.indexOf('setMustChangePassword');
  assert(update >= 0 && flag > update, 'password first, then the flag');
  assertEquals(fake.flagUpdates, [true]);
});

Deno.test('admin_cannot_reset_other_project_user', async () => {
  const { res, json, fake } = await call(
    { action: 'reset_password', user_id: COLLECTOR_B, temp_password: 'new-temp-9' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 403);
  assertEquals(json, { error: 'forbidden' });
  assert(!fake.calls.includes('updateUserById'));
});

Deno.test('admin_cannot_reset_admin_or_super_admin', async () => {
  for (const target of [SUPER, ADMIN_A]) {
    const { res } = await call(
      { action: 'reset_password', user_id: target, temp_password: 'new-temp-9' },
      { sub: ADMIN_A },
    );
    assertEquals(res.status, 403);
  }
});

Deno.test('super_admin_can_reset_anyone', async () => {
  const { res } = await call(
    { action: 'reset_password', user_id: COLLECTOR_B, temp_password: 'new-temp-9' },
    { sub: SUPER },
  );
  assertEquals(res.status, 200);
});

Deno.test('add_member_same_organisation', async () => {
  const { res, json, fake } = await call(
    { action: 'add_member', project_id: PROJ_A, user_id: COLLECTOR_B, role: 'user' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 200);
  assertEquals(json.collector_code, 'FK');
  assertEquals(fake.memberInserts[0].user_id, COLLECTOR_B);
});

Deno.test('add_member_other_organisation_is_not_found', async () => {
  const { res, fake } = await call(
    { action: 'add_member', project_id: PROJ_A, user_id: OUTSIDER, role: 'user' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 404);
  assertEquals(fake.memberInserts.length, 0);
});

Deno.test('add_member_already_member_is_409', async () => {
  const { res, json } = await call(
    { action: 'add_member', project_id: PROJ_A, user_id: COLLECTOR_A, role: 'user' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 409);
  assertEquals(json, { error: 'already_member' });
});

Deno.test('add_member_admin_cannot_add_admin', async () => {
  const { res } = await call(
    { action: 'add_member', project_id: PROJ_A, user_id: COLLECTOR_B, role: 'admin' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 403);
});

Deno.test('unknown_action_and_bad_body_are_400', async () => {
  for (const body of [{ action: 'nope' }, undefined, 'x', []]) {
    const { res } = await call(body, { sub: SUPER });
    assertEquals(res.status, 400);
  }
});

Deno.test('admin_cannot_reset_admin_of_other_project', async () => {
  // ADMIN_B administers B and is also a plain user member of A.
  const { res, json, fake } = await call(
    { action: 'reset_password', user_id: ADMIN_B, temp_password: 'new-temp-9' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 403);
  assertEquals(json, { error: 'forbidden' });
  assert(!fake.calls.includes('updateUserById'));
});

Deno.test('admin_cannot_add_admin_of_other_project', async () => {
  const { res, json, fake } = await call(
    { action: 'add_member', project_id: PROJ_A, user_id: ADMIN_B, role: 'user' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 403);
  assertEquals(json, { error: 'forbidden' });
  assertEquals(fake.memberInserts.length, 0);
});

Deno.test('create_rolls_back_on_thrown_error', async () => {
  const fake = fakeDb({ throwOnMemberInsert: true });
  const { res } = await call(staffBody, { sub: ADMIN_A }, fake);
  assertEquals(res.status, 500);
  assert(fake.calls.includes(`deleteUser:${NEW_ID}`));
});

Deno.test('create_rejects_staff_id_with_email_or_at_sign', async () => {
  for (
    const extra of [
      { email: 'a@example.com' },
      { staff_id: 'ar@01' },
    ]
  ) {
    const { res, fake } = await call({ ...staffBody, ...extra }, {
      sub: ADMIN_A,
    });
    assertEquals(res.status, 400);
    assert(!fake.calls.includes('createUser'));
  }
});

Deno.test('admin_cannot_reset_user_who_also_works_for_another_organisation', async () => {
  // OUTSIDER is a user in C, of another organisation, and (here) in A.
  const fake = fakeDb({
    extraMembers: [{ project_id: PROJ_A, user_id: OUTSIDER, role: 'user' }],
  });
  const { res, json } = await call(
    { action: 'reset_password', user_id: OUTSIDER, temp_password: 'new-temp-9' },
    { sub: ADMIN_A },
    fake,
  );
  assertEquals(res.status, 403);
  assertEquals(json, { error: 'forbidden' });
  assert(!fake.calls.includes('updateUserById'));
});

Deno.test('admin_can_reset_user_of_several_projects_in_own_organisation', async () => {
  // COLLECTOR_A is a user in A and B, both of ORG.
  const { res } = await call(
    { action: 'reset_password', user_id: COLLECTOR_A, temp_password: 'new-temp-9' },
    { sub: ADMIN_A },
  );
  assertEquals(res.status, 200);
});

Deno.test('reset_flag_failure_answers_flag_failed', async () => {
  const fake = fakeDb({ flagError: { message: 'db down' } });
  const { res, json } = await call(
    { action: 'reset_password', user_id: COLLECTOR_A, temp_password: 'new-temp-9' },
    { sub: ADMIN_A },
    fake,
  );
  assertEquals(res.status, 500);
  assertEquals(json, { error: 'flag_failed' });
  assert(fake.calls.includes('updateUserById'));
});
