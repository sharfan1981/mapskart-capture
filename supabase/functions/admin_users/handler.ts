// Pure logic of the `admin_users` Edge Function. `index.ts` does the HTTP
// wiring and builds the service-role client; this file gets that client
// (as the narrow `AdminDb` interface) and `fetch` injected, so it can be
// tested without a network.
//
// Body: {action, ...}
// - create_collector {project_id, display_name, role, staff_id?, email?,
//   redirect_to? (invites only; used when on the caller's Origin),
//   temp_password?}: either staff_id + temp_password (an account without a
//   mailbox, forced to change the password at first sign-in) or email
//   without a password (an invitation by email).
// - add_member {project_id, user_id, role}: an existing person of the same
//   organisation joins the project.
// - reset_password {user_id, temp_password}.
//
// Answers:
// - 401 {error:'unauthorized'} unless the caller is a signed-in user.
// - 403 {error:'needs_aal2'} unless the caller's token is aal2 (2-step).
// - 403 {error:'forbidden'} when the caller may not do this. A Super Admin
//   may do anything; an Admin only works on `user` people in a project they
//   administer.
// - 400 {error:'invalid'} for a bad body.
// - 409 {error:'staff_id_taken' | 'email_taken' | 'already_member'}.
// - 404 {error:'not_found'} (only after the caller is known to be allowed
//   to act, so it reveals nothing to an Admin about other projects).
// - 502 {error:'upstream'} when the auth server can't be reached.
// - 500 {error:'flag_failed'} (reset_password only) when the new password
//   was set but must_change_password couldn't be: the temporary password
//   works, so the dashboard still shows it.
//
// Neither the service-role key nor a temporary password is logged.

export const STAFF_EMAIL_DOMAIN = 'staff.mapskart.com.my';
export const MIN_PASSWORD_LENGTH = 8;
export const MAX_PASSWORD_LENGTH = 72;
export const MAX_CODE_ATTEMPTS = 3;

export type Role = 'admin' | 'user';

export interface DbError {
  code?: string;
  message: string;
}

export interface AuthError {
  code?: string;
  status?: number;
  message: string;
}

export interface AuthResult {
  data: { user: { id: string } | null };
  error: AuthError | null;
}

/** The part of the service-role Supabase client this function uses. */
export interface AdminDb {
  auth: {
    admin: {
      createUser(attrs: {
        email: string;
        password: string;
        email_confirm: boolean;
      }): Promise<AuthResult>;
      inviteUserByEmail(
        email: string,
        options: { redirectTo?: string },
      ): Promise<AuthResult>;
      updateUserById(
        id: string,
        attrs: { password: string },
      ): Promise<AuthResult>;
      deleteUser(id: string): Promise<{ error: AuthError | null }>;
    };
  };

  /** profiles.is_super_admin of [userId]; false when there is no profile. */
  isSuperAdmin(userId: string): Promise<boolean>;
  /** The profile of [userId], or null when there is none. */
  profileOf(userId: string): Promise<{ display_name: string | null } | null>;
  /** All project_members rows of [userId]. */
  membershipsOf(
    userId: string,
  ): Promise<{ project_id: string; role: Role }[]>;
  /** projects.organisation_id, or null when the project doesn't exist. */
  organisationOf(projectId: string): Promise<string | null>;
  insertProfile(row: {
    id: string;
    display_name: string;
    staff_id: string | null;
    email: string | null;
    must_change_password: boolean;
  }): Promise<DbError | null>;
  setMustChangePassword(userId: string, value: boolean): Promise<DbError | null>;
  insertMember(row: {
    project_id: string;
    user_id: string;
    role: Role;
    collector_code: string;
  }): Promise<DbError | null>;
  /** `rpc('next_collector_code', {p_project, p_name})`. */
  nextCollectorCode(
    projectId: string,
    name: string,
  ): Promise<{ code: string | null; error: DbError | null }>;
}

export interface Env {
  db: AdminDb;
  fetch: typeof fetch;
  supabaseUrl: string;
  anonKey: string;
}

export interface Caller {
  /** The `Authorization` header (`Bearer <jwt>`), or null. */
  authorization: string | null;
  /** The request's `Origin` header, or null. */
  origin: string | null;
}

const JSON_HEADERS = { 'Content-Type': 'application/json' };

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: JSON_HEADERS });
}

const invalid = () => json(400, { error: 'invalid' });
const forbidden = () => json(403, { error: 'forbidden' });
const notFound = () => json(404, { error: 'not_found' });

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

/** The email a staff ID signs in with (same rule as Dart `loginEmailFor`). */
export function loginEmailFor(staffId: string): string {
  const id = staffId.trim().toLowerCase();
  return id.includes('@') ? id : `${id}@${STAFF_EMAIL_DOMAIN}`;
}

/**
 * The id of the user [authorization] belongs to, asked of Supabase Auth
 * (`/auth/v1/user`). Null for the anon key, an expired or forged token, or
 * no token. Throws when Auth can't be reached.
 */
export async function userIdFor(
  authorization: string | null,
  env: { fetch: typeof fetch; supabaseUrl: string; anonKey: string },
): Promise<string | null> {
  if (!authorization || !/^Bearer\s+\S+$/i.test(authorization)) return null;
  const res = await env.fetch(`${env.supabaseUrl}/auth/v1/user`, {
    headers: { Authorization: authorization, apikey: env.anonKey },
  });
  if (!res.ok) {
    await res.body?.cancel();
    return null;
  }
  const user = await res.json().catch(() => null);
  const id = (user as { id?: unknown } | null)?.id;
  return typeof id === 'string' && id.length > 0 ? id : null;
}

/**
 * The `aal` claim of [authorization]'s token. Only call this after
 * `userIdFor` accepted the token: the signature is not checked here.
 */
export function aalOf(authorization: string | null): string | null {
  const token = authorization?.replace(/^Bearer\s+/i, '') ?? '';
  const part = token.split('.')[1];
  if (!part) return null;
  try {
    const b64 = part.replace(/-/g, '+').replace(/_/g, '/');
    const padded = b64 + '='.repeat((4 - (b64.length % 4)) % 4);
    const claims = JSON.parse(atob(padded)) as { aal?: unknown };
    return typeof claims.aal === 'string' ? claims.aal : null;
  } catch {
    return null;
  }
}

function str(v: unknown): string | null {
  return typeof v === 'string' ? v.trim() : null;
}

function parseRole(v: unknown): Role | null {
  return v === 'admin' || v === 'user' ? v : null;
}

function parseUuid(v: unknown): string | null {
  return typeof v === 'string' && UUID.test(v) ? v.toLowerCase() : null;
}

function parsePassword(v: unknown): string | null {
  return typeof v === 'string' &&
      v.length >= MIN_PASSWORD_LENGTH &&
      v.length <= MAX_PASSWORD_LENGTH
    ? v
    : null;
}

/** Whether [caller] may add a person with [role] to [projectId]. */
async function mayManageProject(
  db: AdminDb,
  callerId: string,
  projectId: string,
  role: Role,
): Promise<boolean> {
  if (await db.isSuperAdmin(callerId)) return true;
  if (role !== 'user') return false;
  const mine = await db.membershipsOf(callerId);
  return mine.some((m) => m.project_id === projectId && m.role === 'admin');
}

/** Whether [userId] is a Super Admin or has role 'admin' in any project. */
async function isAdminAnywhere(db: AdminDb, userId: string): Promise<boolean> {
  if (await db.isSuperAdmin(userId)) return true;
  const theirs = await db.membershipsOf(userId);
  return theirs.some((m) => m.role === 'admin');
}

function isAlreadyExists(e: AuthError): boolean {
  return e.code === 'email_exists' ||
    e.code === 'user_already_exists' ||
    e.code === 'email_address_exists' ||
    /already (been )?(registered|exists)/i.test(e.message);
}

/** A project_members row for [userId], retrying a code collision. */
async function addMember(
  db: AdminDb,
  row: { project_id: string; user_id: string; role: Role },
  name: string,
): Promise<
  { ok: true; code: string } | { ok: false; response: Response }
> {
  for (let attempt = 0; attempt < MAX_CODE_ATTEMPTS; attempt++) {
    const next = await db.nextCollectorCode(row.project_id, name);
    if (next.error !== null || next.code === null) {
      console.error(`admin_users: next_collector_code failed: ${next.error?.message}`);
      const missing = next.error?.code === 'P0002';
      return { ok: false, response: missing ? notFound() : json(500, { error: 'failed' }) };
    }
    const err = await db.insertMember({ ...row, collector_code: next.code });
    if (err === null) return { ok: true, code: next.code };
    if (err.code !== '23505') {
      console.error(`admin_users: member insert failed: ${err.message}`);
      return { ok: false, response: json(500, { error: 'failed' }) };
    }
    if (err.message.includes('project_members_pkey')) {
      return { ok: false, response: json(409, { error: 'already_member' }) };
    }
    // Another create took the code in between (or the guard trigger said
    // `collector_code_in_use`): ask for a fresh one.
  }
  return { ok: false, response: json(409, { error: 'collector_code_conflict' }) };
}

async function createCollector(
  body: Record<string, unknown>,
  callerId: string,
  origin: string | null,
  db: AdminDb,
): Promise<Response> {
  const projectId = parseUuid(body.project_id);
  const displayName = str(body.display_name);
  const role = parseRole(body.role);
  if (projectId === null || role === null) return invalid();
  if (!displayName || displayName.length > 100) return invalid();

  const staffId = body.staff_id === undefined || body.staff_id === null
    ? null
    : str(body.staff_id);
  const email = body.email === undefined || body.email === null
    ? null
    : str(body.email)?.toLowerCase() ?? null;
  const hasPassword = body.temp_password !== undefined &&
    body.temp_password !== null;
  const password = hasPassword ? parsePassword(body.temp_password) : null;
  if (body.staff_id != null && (staffId === null || staffId.length < 2 || staffId.length > 64 || /\s/.test(staffId) || staffId.includes('@'))) {
    return invalid();
  }
  if (body.email != null && (email === null || !EMAIL.test(email))) {
    return invalid();
  }

  // Exactly one of: staff_id + temp_password, or email without a password.
  if (staffId !== null && email !== null) return invalid();
  const staffMode = staffId !== null && hasPassword;
  const inviteMode = !hasPassword && email !== null;
  if (staffMode === inviteMode) return invalid();
  if (staffMode && password === null) return invalid();
  if (staffMode && !EMAIL.test(loginEmailFor(staffId))) return invalid();

  if (!(await mayManageProject(db, callerId, projectId, role))) {
    return forbidden();
  }
  if ((await db.organisationOf(projectId)) === null) return notFound();

  let created: AuthResult;
  if (staffMode) {
    created = await db.auth.admin.createUser({
      email: loginEmailFor(staffId),
      password: password as string,
      email_confirm: true,
    });
  } else {
    let redirectTo: string | undefined;
    try {
      const o = origin === null ? null : new URL(origin);
      if (o !== null && (o.protocol === 'https:' || o.protocol === 'http:')) {
        // The invite link signs the person in, and the dashboard then sends
        // them to choose a password. Use the dashboard's own address
        // (`redirect_to`) only when it is on the caller's origin, so the
        // function is not an open redirect; else the bare origin.
        redirectTo = `${o.origin}/`;
        if (typeof body.redirect_to === 'string') {
          try {
            const r = new URL(body.redirect_to);
            if (r.origin === o.origin) redirectTo = r.origin + r.pathname;
          } catch {
            // Keep the bare origin.
          }
        }
      }
    } catch {
      redirectTo = undefined;
    }
    created = await db.auth.admin.inviteUserByEmail(
      email as string,
      redirectTo === undefined ? {} : { redirectTo },
    );
  }
  if (created.error !== null || created.data.user === null) {
    const e = created.error;
    if (e !== null && isAlreadyExists(e)) {
      return json(409, { error: staffMode ? 'staff_id_taken' : 'email_taken' });
    }
    console.error(`admin_users: creating the account failed: ${e?.message}`);
    return json(500, { error: 'failed' });
  }
  const userId = created.data.user.id;

  const rollback = async () => {
    const { error } = await db.auth.admin.deleteUser(userId);
    if (error !== null) {
      console.error(`admin_users: could not remove ${userId}: ${error.message}`);
    }
  };

  try {
    const profileErr = await db.insertProfile({
      id: userId,
      display_name: displayName,
      staff_id: staffId,
      email,
      must_change_password: true,
    });
    if (profileErr !== null) {
      await rollback();
      if (profileErr.code === '23505') {
        return json(409, { error: staffId !== null ? 'staff_id_taken' : 'email_taken' });
      }
      console.error(`admin_users: profile insert failed: ${profileErr.message}`);
      return json(500, { error: 'failed' });
    }

    const member = await addMember(
      db,
      { project_id: projectId, user_id: userId, role },
      displayName,
    );
    if (!member.ok) {
      await rollback();
      return member.response;
    }
    return json(200, { user_id: userId, collector_code: member.code });
  } catch (e) {
    console.error(`admin_users: create failed after the account was made: ${String(e)}`);
    await rollback();
    return json(500, { error: 'failed' });
  }
}

async function addExistingMember(
  body: Record<string, unknown>,
  callerId: string,
  db: AdminDb,
): Promise<Response> {
  const projectId = parseUuid(body.project_id);
  const userId = parseUuid(body.user_id);
  const role = parseRole(body.role);
  if (projectId === null || userId === null || role === null) return invalid();

  if (!(await mayManageProject(db, callerId, projectId, role))) {
    return forbidden();
  }
  // An Admin never acts on a Super Admin or on anyone who is an Admin
  // somewhere: that would let them take the person over.
  if (!(await db.isSuperAdmin(callerId)) && await isAdminAnywhere(db, userId)) {
    return forbidden();
  }
  const org = await db.organisationOf(projectId);
  if (org === null) return notFound();
  const profile = await db.profileOf(userId);
  if (profile === null) return notFound();

  const theirs = await db.membershipsOf(userId);
  if (theirs.some((m) => m.project_id === projectId)) {
    return json(409, { error: 'already_member' });
  }
  // The person must already belong to this project's organisation. A
  // person nobody has added anywhere yet is "not found" to an Admin.
  const orgs = await Promise.all(
    theirs.map((m) => db.organisationOf(m.project_id)),
  );
  if (!orgs.includes(org)) return notFound();

  const member = await addMember(
    db,
    { project_id: projectId, user_id: userId, role },
    profile.display_name ?? '',
  );
  if (!member.ok) return member.response;
  return json(200, { user_id: userId, collector_code: member.code });
}

async function resetPassword(
  body: Record<string, unknown>,
  callerId: string,
  db: AdminDb,
): Promise<Response> {
  const userId = parseUuid(body.user_id);
  const password = parsePassword(body.temp_password);
  if (userId === null || password === null) return invalid();

  if (!(await db.isSuperAdmin(callerId))) {
    if (await isAdminAnywhere(db, userId)) return forbidden();
    const mine = await db.membershipsOf(callerId);
    const adminOf = new Set(
      mine.filter((m) => m.role === 'admin').map((m) => m.project_id),
    );
    const theirs = await db.membershipsOf(userId);
    const allowed = theirs.some(
      (m) => m.role === 'user' && adminOf.has(m.project_id),
    );
    if (!allowed) return forbidden();
    // A password works everywhere the person does: an Admin may only reset
    // someone who works for no organisation but the Admin's own.
    const myOrgs = new Set(
      await Promise.all([...adminOf].map((p) => db.organisationOf(p))),
    );
    const theirOrgs = await Promise.all(
      theirs.map((m) => db.organisationOf(m.project_id)),
    );
    if (theirOrgs.some((o) => o === null || !myOrgs.has(o))) {
      return forbidden();
    }
  }
  if ((await db.profileOf(userId)) === null) return notFound();

  // The password first: changing it fires `on_auth_password_change`, which
  // clears must_change_password. Only then is the flag set.
  const updated = await db.auth.admin.updateUserById(userId, { password });
  if (updated.error !== null) {
    console.error(`admin_users: password update failed: ${updated.error.message}`);
    return json(500, { error: 'failed' });
  }
  const flagErr = await db.setMustChangePassword(userId, true);
  if (flagErr !== null) {
    console.error(`admin_users: flag update failed: ${flagErr.message}`);
    return json(500, { error: 'flag_failed' });
  }
  return json(200, { user_id: userId });
}

/** Handles one request body (already parsed from JSON, or undefined). */
export async function handle(
  body: unknown,
  caller: Caller,
  env: Env,
): Promise<Response> {
  let callerId: string | null;
  try {
    callerId = await userIdFor(caller.authorization, env);
  } catch (e) {
    console.error(`admin_users: auth check failed: ${String(e)}`);
    return json(502, { error: 'upstream' });
  }
  if (callerId === null) return json(401, { error: 'unauthorized' });
  if (aalOf(caller.authorization) !== 'aal2') {
    return json(403, { error: 'needs_aal2' });
  }

  if (typeof body !== 'object' || body === null || Array.isArray(body)) {
    return invalid();
  }
  const b = body as Record<string, unknown>;
  try {
    switch (b.action) {
      case 'create_collector':
        return await createCollector(b, callerId, caller.origin, env.db);
      case 'add_member':
        return await addExistingMember(b, callerId, env.db);
      case 'reset_password':
        return await resetPassword(b, callerId, env.db);
      default:
        return invalid();
    }
  } catch (e) {
    console.error(`admin_users: unexpected failure: ${String(e)}`);
    return json(500, { error: 'failed' });
  }
}
