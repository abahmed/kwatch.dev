// Anonymous aggregate counts. A data point is an event name and a 1; the
// platform adds the time. No cookie, IP address, user agent, referrer or
// identifier is read or written here.
export const EVENTS = new Set(['cta_install', 'copy_install', 'copy_helm', 'download_script']);

export function count(env, event) {
  if (!EVENTS.has(event) || !env || !env.COUNTS) return false;
  env.COUNTS.writeDataPoint({ blobs: [event], doubles: [1], indexes: [event] });
  return true;
}

// A browser opening /kwatch.sh to read it is a view, not a download.
export function isDownload(request) {
  if (request.method !== 'GET') return false;
  const dest = request.headers.get('sec-fetch-dest');
  if (dest === 'document' || dest === 'iframe') return false;
  const accept = request.headers.get('accept') || '';
  return !accept.includes('text/html');
}
