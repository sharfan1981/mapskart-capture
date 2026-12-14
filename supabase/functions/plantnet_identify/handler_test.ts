// Run: deno test supabase/functions/plantnet_identify/

import { assert, assertEquals } from 'jsr:@std/assert@1';

import { handle, MAX_IMAGE_BYTES } from './handler.ts';

const KEY = 'secret-plantnet-key-123';
const PLANTNET_JSON = JSON.stringify({
  results: [
    {
      score: 0.62,
      species: { scientificNameWithoutAuthor: 'Pterocarpus indicus' },
    },
  ],
});

/** base64 of a tiny "jpeg". */
const JPEG = btoa(String.fromCharCode(0xff, 0xd8, 0xff, 0xd9));

interface Sent {
  url: URL;
  init: RequestInit | undefined;
}

/** A fake fetch that records the call and answers [status] [body]. */
function fakeFetch(status = 200, body = PLANTNET_JSON) {
  const sent: Sent[] = [];
  const fn = ((input: string | URL | Request, init?: RequestInit) => {
    sent.push({ url: new URL(String(input)), init });
    return Promise.resolve(
      new Response(body, {
        status,
        headers: { 'Content-Type': 'application/json' },
      }),
    );
  }) as typeof fetch;
  return { fn, sent };
}

function images(n: number, organ = 'leaf') {
  return Array.from({ length: n }, () => ({ data: JPEG, organ }));
}

Deno.test('forwards_images_and_key', async () => {
  const { fn, sent } = fakeFetch();
  const res = await handle(
    {
      images: [
        { data: JPEG, organ: 'leaf' },
        { data: JPEG, organ: 'bark' },
      ],
      project: 'all',
    },
    { fetch: fn, apiKey: KEY },
  );

  assertEquals(res.status, 200);
  assertEquals(await res.json(), JSON.parse(PLANTNET_JSON));
  assertEquals(sent.length, 1);
  const { url, init } = sent[0];
  assertEquals(url.origin, 'https://my-api.plantnet.org');
  assertEquals(url.pathname, '/v2/identify/all');
  assertEquals(url.searchParams.get('api-key'), KEY);
  assertEquals(url.searchParams.get('lang'), 'en');
  assertEquals(url.searchParams.get('nb-results'), '3');
  assertEquals(init?.method, 'POST');
  const form = init?.body as FormData;
  assertEquals(form.getAll('organs'), ['leaf', 'bark']);
  const files = form.getAll('images') as File[];
  assertEquals(files.length, 2);
  assertEquals(
    new Uint8Array(await files[0].arrayBuffer()),
    new Uint8Array([0xff, 0xd8, 0xff, 0xd9]),
  );
});

Deno.test('passes_plantnet_status_through', async () => {
  const { fn } = fakeFetch(404, '{"message":"Species not found"}');
  const res = await handle({ images: images(1) }, { fetch: fn, apiKey: KEY });
  assertEquals(res.status, 404);
});

Deno.test('default_project_is_k_malesia', async () => {
  const { fn, sent } = fakeFetch();
  await handle({ images: images(1) }, { fetch: fn, apiKey: KEY });
  assertEquals(sent[0].url.pathname, '/v2/identify/k-malesia');
});

Deno.test('rejects_empty_or_six_images', async () => {
  for (const body of [{ images: [] }, { images: images(6) }]) {
    const { fn, sent } = fakeFetch();
    const res = await handle(body, { fetch: fn, apiKey: KEY });
    assertEquals(res.status, 400);
    assertEquals(await res.json(), { error: 'invalid' });
    assertEquals(sent.length, 0);
  }
});

Deno.test('rejects_other_bad_bodies', async () => {
  const bad: unknown[] = [
    undefined,
    null,
    'text',
    {},
    { images: [{ data: JPEG, organ: 'root' }] },
    { images: [{ data: '!!not base64!!', organ: 'leaf' }] },
    { images: [{ data: 42, organ: 'leaf' }] },
    { images: images(1), project: '../v1/other' },
  ];
  for (const body of bad) {
    const { fn, sent } = fakeFetch();
    const res = await handle(body, { fetch: fn, apiKey: KEY });
    assertEquals(res.status, 400, `body: ${JSON.stringify(body)}`);
    assertEquals(sent.length, 0);
  }
});

Deno.test('rejects_oversize_image', async () => {
  const big = new Uint8Array(MAX_IMAGE_BYTES + 1);
  let raw = '';
  const chunk = 0x8000;
  for (let i = 0; i < big.length; i += chunk) {
    raw += String.fromCharCode(...big.subarray(i, i + chunk));
  }
  const { fn, sent } = fakeFetch();
  const res = await handle(
    { images: [{ data: btoa(raw), organ: 'leaf' }] },
    { fetch: fn, apiKey: KEY },
  );
  assertEquals(res.status, 400);
  assertEquals(sent.length, 0);
});

Deno.test('missing_key_is_503', async () => {
  for (const apiKey of [undefined, '']) {
    const { fn, sent } = fakeFetch();
    const res = await handle({ images: images(1) }, { fetch: fn, apiKey });
    assertEquals(res.status, 503);
    assertEquals(await res.json(), { error: 'not_configured' });
    assertEquals(sent.length, 0);
  }
});

Deno.test('key_not_in_error_body', async () => {
  // A network error that quotes the URL (and so the key).
  const throwing = ((input: string | URL | Request) =>
    Promise.reject(new TypeError(`error sending request for url (${input})`))) as typeof fetch;
  const logged: string[] = [];
  const original = console.error;
  console.error = (...args: unknown[]) => logged.push(args.join(' '));
  try {
    const failed = await handle(
      { images: images(1) },
      { fetch: throwing, apiKey: KEY },
    );
    assert(!(await failed.text()).includes(KEY));

    // An upstream answer that echoes the key.
    const { fn } = fakeFetch(401, `{"message":"bad key ${KEY}"}`);
    const echoed = await handle({ images: images(1) }, { fetch: fn, apiKey: KEY });
    assertEquals(echoed.status, 401);
    assert(!(await echoed.text()).includes(KEY));
  } finally {
    console.error = original;
  }
  assert(logged.length > 0);
  for (const line of logged) assert(!line.includes(KEY), line);
});

Deno.test('upstream_failure_is_502', async () => {
  const throwing = (() =>
    Promise.reject(new TypeError('network down'))) as typeof fetch;
  const original = console.error;
  console.error = () => {};
  try {
    const res = await handle(
      { images: images(1) },
      { fetch: throwing, apiKey: KEY },
    );
    assertEquals(res.status, 502);
    assertEquals(await res.json(), { error: 'upstream' });
  } finally {
    console.error = original;
  }
});
