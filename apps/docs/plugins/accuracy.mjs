// Build-time accuracy figures from the latest kwatch release. Production
// builds fail if the file is missing or invalid; the fixture is used only for
// dev and when KWATCH_USE_FIXTURES=1.
import {readFile} from 'node:fs/promises';

const URL_ = process.env.KWATCH_ACCURACY_URL || 'https://github.com/abahmed/kwatch/releases/latest/download/accuracy.json';
const num = (v, k) => { if (typeof v !== 'number' || !Number.isFinite(v) || v < 0) throw new Error(`accuracy.json: ${k} must be a non-negative number`); return v; };
const str = (v, k) => { if (typeof v !== 'string' || !v.trim()) throw new Error(`accuracy.json: ${k} must be a string`); return v; };
const cats = (c) => { if (!c || typeof c !== 'object') throw new Error('accuracy.json: categories must be an object'); return Object.fromEntries(Object.entries(c).map(([k, v]) => [k, {cases: num(v?.cases, `categories.${k}.cases`), correct: num(v?.correct, `categories.${k}.correct`)}])); };
// How often a message names the specific cause. Files from older releases lack it.
const stated = (r, k) => (r === undefined ? null : {cases: num(r?.cases, `${k}.cases`), stated: num(r?.stated, `${k}.stated`), wrong: num(r?.wrong, `${k}.wrong`), percent: num(r?.percent, `${k}.percent`)});
const set = (d, k) => ({scenarios: num(d?.scenarios, `${k}.scenarios`), cases: num(d?.cases, `${k}.cases`), correct: num(d?.correct, `${k}.correct`), accuracyPercent: num(d?.accuracyPercent, `${k}.accuracyPercent`), statedCauseRate: stated(d?.statedCauseRate, `${k}.statedCauseRate`), categories: cats(d?.categories)});

export function validate(d) {
  if (!d || typeof d !== 'object') throw new Error('accuracy.json is not an object');
  const out = {version: str(d.version, 'version').replace(/^v/, ''), commit: str(d.commit, 'commit'), generatedAt: str(d.generatedAt, 'generatedAt'), method: str(d.method, 'method'), wrongHighConfidence: num(d.wrongHighConfidence, 'wrongHighConfidence'), ...set(d, 'labelled'), heldOut: set(d.heldOut, 'heldOut')};
  if (out.accuracyPercent > 100) throw new Error('accuracy.json: accuracyPercent above 100');
  return out;
}

export default function accuracyPlugin() {
  return {
    name: 'kwatch-accuracy',
    async loadContent() {
      if (process.env.KWATCH_USE_FIXTURES === '1' || process.env.NODE_ENV === 'development') {
        return validate(JSON.parse(await readFile(new URL('../src/data/fixtures/accuracy.json', import.meta.url), 'utf8')));
      }
      const res = await fetch(URL_, {redirect: 'follow', headers: {'user-agent': 'kwatch-docs-build'}});
      if (!res.ok) throw new Error(`${URL_} returned ${res.status}`);
      return validate(await res.json());
    },
    async contentLoaded({content, actions}) {
      actions.setGlobalData(content);
    },
  };
}
