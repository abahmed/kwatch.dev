import { count, isDownload } from '../lib/count.mjs';

// Serves the installer as plain text. Programmatic fetches (curl, wget) count
// as one download; a browser viewing the script does not.
export async function onRequestGet({ request, env }) {
  if (isDownload(request)) count(env, 'download_script');
  const res = await env.ASSETS.fetch(request);
  const out = new Response(res.body, res);
  out.headers.set('content-type', 'text/plain; charset=utf-8');
  out.headers.set('cache-control', 'public, max-age=300');
  return out;
}
