import { test } from 'node:test';
import assert from 'node:assert/strict';
import { count, isDownload, EVENTS } from '../lib/count.mjs';
import { onRequestPost } from '../functions/t/[event].js';
import { onRequestGet } from '../functions/kwatch.sh.js';

const fakeEnv = () => { const points = []; return { points, COUNTS: { writeDataPoint: (p) => points.push(p) } }; };

test('only known events are counted, and only the name and a 1 are stored', () => {
  const env = fakeEnv();
  assert.equal(count(env, 'copy_install'), true);
  assert.equal(count(env, 'anything_else'), false);
  assert.deepEqual(env.points, [{ blobs: ['copy_install'], doubles: [1], indexes: ['copy_install'] }]);
  assert.ok(EVENTS.has('download_script'));
});

test('POST /t/<event> answers 204 and unknown events 404', async () => {
  const env = fakeEnv();
  assert.equal((await onRequestPost({ params: { event: 'cta_install' }, env })).status, 204);
  assert.equal((await onRequestPost({ params: { event: 'nope' }, env })).status, 404);
  assert.equal(env.points.length, 1);
});

test('a browser viewing the script is not a download', () => {
  const req = (h) => new Request('https://kwatch.dev/kwatch.sh', { headers: h });
  assert.equal(isDownload(req({ 'sec-fetch-dest': 'document', accept: 'text/html' })), false);
  assert.equal(isDownload(req({ accept: 'text/html,application/xhtml+xml' })), false);
  assert.equal(isDownload(req({ 'user-agent': 'curl/8', accept: '*/*' })), true);
});

test('/kwatch.sh serves text/plain and counts curl only', async () => {
  const env = fakeEnv();
  env.ASSETS = { fetch: async () => new Response('#!/usr/bin/env bash\n', { headers: { 'content-type': 'application/octet-stream' } }) };
  const curl = await onRequestGet({ request: new Request('https://kwatch.dev/kwatch.sh', { headers: { accept: '*/*' } }), env });
  assert.equal(curl.headers.get('content-type'), 'text/plain; charset=utf-8');
  await onRequestGet({ request: new Request('https://kwatch.dev/kwatch.sh', { headers: { 'sec-fetch-dest': 'document' } }), env });
  assert.equal(env.points.length, 1);
});
