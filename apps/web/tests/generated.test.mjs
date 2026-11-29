import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { validateAccuracy, validateSamples, loadGenerated } from '../src/lib/generated.mjs';

const fx = (n) => JSON.parse(readFileSync(new URL(`../src/data/fixtures/${n}`, import.meta.url), 'utf8'));

test('fixtures are valid', () => {
  validateAccuracy(fx('accuracy.json'));
  validateSamples(fx('sample-alerts.json'));
});

test('invalid accuracy data is rejected', () => {
  assert.throws(() => validateAccuracy({}));
  assert.throws(() => validateAccuracy({ ...fx('accuracy.json'), accuracy: 120 }));
  assert.throws(() => validateAccuracy({ ...fx('accuracy.json'), version: 'latest' }));
});

test('a sample that names a tool is rejected', () => {
  const s = fx('sample-alerts.json');
  s.pro.lines[1].text = 'deploy-bot, via Argo CD';
  assert.throws(() => validateSamples(s), /neutral actor/);
});

test('the production build fails when the real data cannot be fetched', async () => {
  const keep = { ...process.env };
  delete process.env.KWATCH_USE_FIXTURES;
  process.env.KWATCH_ACCURACY_URL = 'http://127.0.0.1:9/accuracy.json';
  process.env.KWATCH_SAMPLE_ALERTS_URL = 'http://127.0.0.1:9/sample-alerts.json';
  try { await assert.rejects(loadGenerated({ dev: false })); } finally { Object.assign(process.env, keep); }
});
