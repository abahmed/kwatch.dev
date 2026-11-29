import { count } from '../../lib/count.mjs';

const base = { 'cache-control': 'no-store' };

export async function onRequestPost({ params, env }) {
  const ok = count(env, String(params.event));
  return new Response(null, { status: ok ? 204 : 404, headers: base });
}

export async function onRequest() {
  return new Response(null, { status: 405, headers: { ...base, allow: 'POST' } });
}
