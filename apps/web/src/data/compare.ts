// Every fact about another product lives here. Source: specs/competitor-facts.md
// (checked 2026-12-14). Cells are shortened from the published wording.

export const CHECKED = '2026-12-14';
export const TELL_US = 'https://docs.kwatch.dev/getting-help';

export const heroLine = 'kwatch finds why it broke, with the evidence, inside your cluster.';
export const introLine = 'Facts about other products come from their own published pages, checked on the date below the table.';

export const groups = [
  { title: 'Investigating why it broke', slugs: ['holmesgpt', 'k8sgpt', 'robusta', 'komodor'] },
  { title: 'Notifying about changes and chat', slugs: ['kubewatch', 'botkube'] },
];

export interface Product {
  slug: string;
  name: string;
  does: string;
  runs: string;
  model: string;
  pick: string;
}

export const kwatch: Product = {
  slug: 'kwatch',
  name: 'kwatch',
  does: 'Traces a failure to the first cause and sends one message',
  runs: 'In your cluster',
  model: 'Source available (ELv2). Community is free; Pro is free during early access, then $49 per cluster per month',
  pick: 'you want one message per incident with the cause and next step',
};

export const products: Product[] = [
  { slug: 'holmesgpt', name: 'HolmesGPT', does: 'Investigates production incidents and looks for root causes', runs: 'Operator mode runs in Kubernetes; Kubernetes not required', model: 'Apache-2.0, open source', pick: 'you want an AI investigation pulled from your alert sources' },
  { slug: 'k8sgpt', name: 'k8sgpt', does: 'Scans a cluster with built-in analyzers, optional language-model explain', runs: 'A CLI; in cluster through the k8sgpt-operator', model: 'Apache-2.0, open source', pick: 'you want to run a scan on demand from a terminal' },
  { slug: 'robusta', name: 'Robusta', does: 'Enriches Prometheus alerts with logs, grouping and optional AI investigation; now part of Freshworks', runs: 'In cluster via Helm, with an optional hosted platform', model: 'MIT for the open-source repository', pick: 'you want to enrich Prometheus alerts and define auto-remediation rules' },
  { slug: 'komodor', name: 'Komodor', does: 'Commercial platform: AI SRE, cost optimization, AI software operations', runs: 'On your cloud, on-prem, or Komodor Cloud', model: 'Commercial', pick: 'you want a commercial platform with a broader scope' },
  { slug: 'kubewatch', name: 'Kubewatch', does: 'Resource-change notifications', runs: 'In cluster via Helm or a plain manifest', model: 'Apache-2.0, open source', pick: 'you want a notification for each resource change' },
  { slug: 'botkube', name: 'Botkube', does: 'Messaging bot for monitoring and debugging from chat; runs kubectl and helm', runs: 'In cluster, installed with the botkube install CLI', model: 'MIT for the open-source repository', pick: 'you want to run kubectl and helm from chat' },
];
