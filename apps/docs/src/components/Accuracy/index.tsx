import React from 'react';
import {usePluginData} from '@docusaurus/useGlobalData';

type Stated = {cases: number; stated: number; wrong: number; percent: number};
type Set = {statedCauseRate: Stated | null; scenarios: number; cases: number; correct: number; accuracyPercent: number; categories: Record<string, {cases: number; correct: number}>};
type Data = Set & {version: string; commit: string; generatedAt: string; method: string; wrongHighConfidence: number; heldOut: Set};

const fmt = (n: number) => n.toLocaleString('en-US');
const day = (s: string) => s.slice(0, 10);

export default function Accuracy({part}: {part: 'headline' | 'table' | 'meta' | 'categories'}) {
  const d = usePluginData('kwatch-accuracy') as Data;
  if (part === 'headline')
    return (
      <p>
        <strong>{d.accuracyPercent.toFixed(1)}%</strong> of {fmt(d.cases)} labelled cases were traced to the right object, across {fmt(d.scenarios)} recorded scenarios.{d.statedCauseRate && <> In <strong>{d.statedCauseRate.percent.toFixed(1)}%</strong> of cases kwatch also named the specific cause.</>} kwatch {d.version}, measured {day(d.generatedAt)}.
      </p>
    );
  if (part === 'meta')
    return (
      <p>
        These figures come from kwatch {d.version} (commit <code>{d.commit}</code>), generated {day(d.generatedAt)}. Wrong answers stated with high confidence: <strong>{fmt(d.wrongHighConfidence)}</strong>.
      </p>
    );
  if (part === 'categories')
    return (
      <table>
        <thead><tr><th>Expected root</th><th>Cases</th><th>Correct</th><th>Accuracy</th></tr></thead>
        <tbody>
          {Object.entries(d.categories).sort(([a], [b]) => a.localeCompare(b)).map(([k, c]) => (
            <tr key={k}><td>{k}</td><td>{fmt(c.cases)}</td><td>{fmt(c.correct)}</td><td>{c.cases ? ((c.correct / c.cases) * 100).toFixed(1) : '0.0'}%</td></tr>
          ))}
        </tbody>
      </table>
    );
  const rows: [string, Set][] = [['Labelled set', d], ['Held-out set', d.heldOut]];
  const named = rows.some(([, s]) => s.statedCauseRate);
  return (
    <table>
      <thead><tr><th>Set</th><th>Scenarios</th><th>Cases</th><th>Correct</th><th>Right object (accuracy)</th>{named && <th>Cause named</th>}</tr></thead>
      <tbody>
        {rows.map(([n, s]) => (
          <tr key={n}><td>{n}</td><td>{fmt(s.scenarios)}</td><td>{fmt(s.cases)}</td><td>{fmt(s.correct)}</td><td>{s.accuracyPercent.toFixed(1)}%</td>{named && <td>{s.statedCauseRate ? `${s.statedCauseRate.percent.toFixed(1)}%` : '-'}</td>}</tr>
        ))}
      </tbody>
    </table>
  );
}
