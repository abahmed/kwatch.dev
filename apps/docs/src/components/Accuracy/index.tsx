import React from 'react';
import {usePluginData} from '@docusaurus/useGlobalData';

type Set = {scenarios: number; cases: number; correct: number; accuracyPercent: number; categories: Record<string, number | {cases?: number; correct?: number}>};
type Data = Set & {version: string; commit: string; generatedAt: string; method: string; wrongHighConfidence: number; heldOut: Set};

const fmt = (n: number) => n.toLocaleString('en-US');
const day = (s: string) => s.slice(0, 10);

export default function Accuracy({part}: {part: 'headline' | 'table' | 'meta'}) {
  const d = usePluginData('kwatch-accuracy') as Data;
  if (part === 'headline')
    return (
      <p>
        <strong>{d.accuracyPercent.toFixed(1)}%</strong> of {fmt(d.cases)} labelled cases ended with the correct root cause, across {fmt(d.scenarios)} recorded scenarios. kwatch {d.version}, measured {day(d.generatedAt)}.
      </p>
    );
  if (part === 'meta')
    return (
      <p>
        These figures come from kwatch {d.version} (commit <code>{d.commit}</code>), generated {day(d.generatedAt)}. Wrong answers stated with high confidence: <strong>{fmt(d.wrongHighConfidence)}</strong>.
      </p>
    );
  const rows: [string, Set][] = [['Labelled set', d], ['Held-out set', d.heldOut]];
  return (
    <table>
      <thead><tr><th>Set</th><th>Scenarios</th><th>Cases</th><th>Correct</th><th>Accuracy</th></tr></thead>
      <tbody>
        {rows.map(([n, s]) => (
          <tr key={n}><td>{n}</td><td>{fmt(s.scenarios)}</td><td>{fmt(s.cases)}</td><td>{fmt(s.correct)}</td><td>{s.accuracyPercent.toFixed(1)}%</td></tr>
        ))}
      </tbody>
    </table>
  );
}
