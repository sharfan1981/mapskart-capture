// `plantnet_identify` Edge Function: HTTP wiring only. The logic is in
// `handler.ts`. Needs the PLANTNET_API_KEY secret
// (`supabase secrets set PLANTNET_API_KEY=...`).
//
// Callers must be signed-in users. `verify_jwt` (the default) only checks
// the token's signature, and the public anon key passes that, so the
// handler also asks Supabase Auth who the token belongs to.
// SUPABASE_URL and SUPABASE_ANON_KEY are set for every Edge Function.

import { handle, userIdFor } from './handler.ts';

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
  const res = await handle(body, {
    fetch,
    apiKey: Deno.env.get('PLANTNET_API_KEY'),
    getUser: () =>
      userIdFor(req.headers.get('Authorization'), {
        fetch,
        supabaseUrl: Deno.env.get('SUPABASE_URL') ?? '',
        anonKey: Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      }),
  });
  return withCors(res);
});
