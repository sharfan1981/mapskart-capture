// Pure logic of the `plantnet_identify` Edge Function. `index.ts` does the
// HTTP wiring; this file gets `fetch`, the key and the caller's user lookup
// injected so it can be tested without a network.
//
// Body: {images: [{data: <base64 jpeg>, organ}], project?: string}
// - 1 to 5 images, each at most 5 MB once decoded.
// - organ: leaf | bark | flower | fruit | auto.
// - project: a Pl@ntNet flora id, default `k-malesia`.
//
// Answers:
// - 401 {error:'unauthorized'} unless the caller is a signed-in user.
//   `verify_jwt` alone is not enough: the public anon key is a valid JWT.
// - Pl@ntNet's JSON with Pl@ntNet's status code, except:
//   - no match (Pl@ntNet 404) is 200 {results: []};
//   - Pl@ntNet refusing the key (401/403) is 502 {error:'bad_key'}.
// - 400 {error:'invalid'} for a bad body.
// - 503 {error:'not_configured'} when PLANTNET_API_KEY is not set.
// - 502 {error:'upstream'} when Pl@ntNet (or the auth server) can't be
//   reached.
//
// The key never appears in an answer or a log line.

export const PLANTNET_BASE = 'https://my-api.plantnet.org/v2/identify/';
export const DEFAULT_PROJECT = 'k-malesia';
export const MAX_IMAGES = 5;
export const MAX_IMAGE_BYTES = 5 * 1024 * 1024;
export const ORGANS = ['leaf', 'bark', 'flower', 'fruit', 'auto'];

export interface Deps {
  fetch: typeof fetch;
  apiKey: string | undefined;

  /// The calling user's id, or null for anyone else (no token, the anon
  /// key, an expired token). May throw when the auth server can't be reached.
  getUser: () => Promise<string | null>;
}

interface Image {
  bytes: Uint8Array<ArrayBuffer>;
  organ: string;
}

const JSON_HEADERS = { 'Content-Type': 'application/json' };

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), { status, headers: JSON_HEADERS });
}

/** Decodes base64, or null when it isn't valid base64. */
function decodeBase64(data: string): Uint8Array<ArrayBuffer> | null {
  try {
    const raw = atob(data);
    const bytes = new Uint8Array(raw.length);
    for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
    return bytes;
  } catch {
    return null;
  }
}

/** The images and project of a valid body, or null. */
function parseBody(
  body: unknown,
): { images: Image[]; project: string } | null {
  if (typeof body !== 'object' || body === null) return null;
  const { images, project } = body as Record<string, unknown>;
  if (!Array.isArray(images)) return null;
  if (images.length < 1 || images.length > MAX_IMAGES) return null;
  if (project !== undefined && project !== null) {
    // A path segment only: no slashes, query or traversal.
    if (typeof project !== 'string' || !/^[a-z0-9_-]{1,64}$/.test(project)) {
      return null;
    }
  }
  const parsed: Image[] = [];
  for (const image of images) {
    if (typeof image !== 'object' || image === null) return null;
    const { data, organ } = image as Record<string, unknown>;
    if (typeof data !== 'string' || typeof organ !== 'string') return null;
    if (!ORGANS.includes(organ)) return null;
    // Refuse before decoding: base64 is 4 characters per 3 bytes.
    if (Math.floor((data.length * 3) / 4) > MAX_IMAGE_BYTES + 2) return null;
    const bytes = decodeBase64(data);
    if (bytes === null || bytes.length === 0) return null;
    if (bytes.length > MAX_IMAGE_BYTES) return null;
    parsed.push({ bytes, organ });
  }
  return {
    images: parsed,
    project: typeof project === 'string' ? project : DEFAULT_PROJECT,
  };
}

/** Replaces every occurrence of [key] in [text]. */
function redact(text: string, key: string): string {
  return key ? text.split(key).join('[redacted]') : text;
}

/**
 * The id of the user [authorization] (`Bearer <jwt>`) belongs to, asked of
 * Supabase Auth (`/auth/v1/user`). Null for the anon key, an expired or
 * forged token, or no token. Throws when Auth can't be reached.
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

/** Handles one request body (already parsed from JSON, or undefined). */
export async function handle(body: unknown, deps: Deps): Promise<Response> {
  let user: string | null;
  try {
    user = await deps.getUser();
  } catch (e) {
    console.error(`plantnet_identify: auth check failed: ${String(e)}`);
    return json(502, { error: 'upstream' });
  }
  if (user === null) return json(401, { error: 'unauthorized' });

  const req = parseBody(body);
  if (req === null) return json(400, { error: 'invalid' });

  const key = deps.apiKey ?? '';
  if (!key) {
    console.error('plantnet_identify: PLANTNET_API_KEY is not set');
    return json(503, { error: 'not_configured' });
  }

  const url = new URL(PLANTNET_BASE + req.project);
  url.searchParams.set('api-key', key);
  url.searchParams.set('lang', 'en');
  url.searchParams.set('nb-results', '3');

  const form = new FormData();
  req.images.forEach((image, i) => {
    form.append(
      'images',
      new Blob([image.bytes], { type: 'image/jpeg' }),
      `image${i}.jpg`,
    );
    form.append('organs', image.organ);
  });

  let upstream: Response;
  let text: string;
  try {
    upstream = await deps.fetch(url, { method: 'POST', body: form });
    text = await upstream.text();
  } catch (e) {
    // A fetch error can quote the URL, and the URL holds the key.
    console.error(`plantnet_identify: upstream failed: ${redact(String(e), key)}`);
    return json(502, { error: 'upstream' });
  }
  // Pl@ntNet's "Species not found".
  if (upstream.status === 404) return json(200, { results: [] });
  if (upstream.status === 401 || upstream.status === 403) {
    // The server's key is wrong: not the caller's session.
    console.error(`plantnet_identify: Pl@ntNet refused the key (${upstream.status})`);
    return json(502, { error: 'bad_key' });
  }
  return new Response(redact(text, key), {
    status: upstream.status,
    headers: JSON_HEADERS,
  });
}
