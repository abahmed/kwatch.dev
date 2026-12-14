// Every fact about another product lives here, one entry per product, so a
// recheck changes one place. Source: specs/competitor-facts.md and
// specs/comparisons-and-migrations.md (checked 2026-12-14). Values may hold
// inline HTML (links, <code>); nothing here is user input.

export const CHECKED = '2026-12-14';
export const TELL_US = 'https://docs.kwatch.dev/getting-help';
export const SUPPORT_EMAIL = 'support@kwatch.dev';

export const heroLine = 'kwatch finds why it broke, with the evidence, inside your cluster. Here is how that sits next to other tools.';
export const introLine = 'How kwatch fits next to other Kubernetes tools. Every fact about another product is taken from its own published pages and dated at the bottom of each page.';
export const kwatchSummary = 'kwatch: runs in your cluster, traces a failure back to what started it, and sends one message.';

export const trustBlock = [
  'Every cause comes with the <a href="https://docs.kwatch.dev/accuracy">evidence</a>.',
  'When kwatch isn\'t sure, it says <a href="https://docs.kwatch.dev/likely-causes">Likely</a> and shows the line it read.',
  'It names a cause only from what it saw.',
];
export const dataStatement = 'kwatch runs in your cluster. Your data stays in your cluster. <a href="https://docs.kwatch.dev/data-and-telemetry">Only optional anonymous usage stats and Pro license checks reach kwatch.dev.</a>';
export const readOnlyStatement = 'kwatch is read-only toward your workloads. It runs no remediation; suggested steps are labelled read-only, changes the cluster, or advice, for you to run.';

export const groups = [
  { title: 'Investigating why it broke', slugs: ['holmesgpt', 'k8sgpt', 'komodor'] },
  { title: 'Notifying about changes and chat', slugs: ['kubewatch', 'botkube'] },
];

export interface Product {
  slug: string;
  name: string;
  summary: string;
  description: string;
  pickThem: string[];
  pickKwatch: string[];
  rows: [string, string, string][];
  differences: string[];
  using?: string;
  links: [string, string][];
}

const ELV2 = 'Elastic License 2.0, source available';
const CHANNELS = 'One on Community; Slack, Discord, email and 50+ other channels on Pro';

export const products: Product[] = [
  {
    slug: 'holmesgpt',
    name: 'HolmesGPT',
    summary: 'HolmesGPT: an open-source tool that investigates production incidents and looks for root causes; it is a CNCF Sandbox project, created by Robusta.Dev with contributions from Microsoft.',
    description: 'kwatch and HolmesGPT side by side: license, how each runs, alert sources, channels and remediation, and who should pick which. Facts checked 2026-12-14.',
    pickThem: [
      'you want to ask questions about an incident in chat with a language model you choose',
      'you want it to pull from AlertManager, PagerDuty, OpsGenie or Jira',
      'you want findings written back to those tools',
      'you want it to open pull requests through the GitHub integration',
    ],
    pickKwatch: ['you want an always-on watcher in the cluster that groups related failures into one incident and sends one message with the cause and the next step'],
    rows: [
      ['License', ELV2, 'Apache-2.0, open source'],
      ['Runs', 'In your cluster', 'An "agentic loop" that queries observability data; operator mode runs in Kubernetes; Kubernetes not required'],
      ['Alert sources', 'Watches the cluster directly; Alertmanager receiver on Pro', 'AlertManager, PagerDuty, OpsGenie, Jira'],
      ['Channels', CHANNELS, 'Slack, in operator mode'],
      ['Remediation', 'Runs none', 'With the GitHub integration, operator mode can open PRs'],
    ],
    differences: [
      'kwatch groups failures into one incident and sends one message, then stays quiet until something new is true.',
      dataStatement,
      readOnlyStatement,
    ],
    using: 'Use kwatch for the first message with the cause. Use HolmesGPT when you want to ask follow-up questions in chat.',
    links: [['https://github.com/robusta-dev/holmesgpt', 'HolmesGPT on GitHub'], ['https://holmesgpt.dev/ai-providers/', 'HolmesGPT AI providers']],
  },
  {
    slug: 'k8sgpt',
    name: 'k8sgpt',
    summary: 'k8sgpt: an open-source command-line tool that scans a Kubernetes cluster with built-in analyzers and can explain what it finds with a language model.',
    description: 'kwatch and k8sgpt side by side: license, how each runs, how each explains a failure and how each handles data, and who should pick which. Checked 2026-12-14.',
    pickThem: [
      'you want to run a scan on demand from a terminal',
      'you want to choose among OpenAI, Azure, Cohere, Amazon Bedrock, Google Gemini or local models',
      'you want its anonymize option on explain',
      'you want its MCP support',
    ],
    pickKwatch: ['you want continuous in-cluster watching that sends one message per incident'],
    rows: [
      ['License', ELV2, 'Apache-2.0, open source'],
      ['Runs', 'In your cluster, continuously', 'A CLI, with in-cluster use through the separate <code>k8sgpt-operator</code>'],
      ['Explanation', 'Traces a failure to the first cause and sends one message', 'Rule-based analyzers with an optional language-model <code>--explain</code>'],
      ['Data handling', 'Cluster data stays in your cluster, with documented exceptions', 'README describes an "Anonymize during explain" option and says data goes to the configured backend unless a local model is used'],
    ],
    differences: [
      'kwatch watches continuously in the cluster and sends one message per incident.',
      dataStatement,
    ],
    using: 'Run k8sgpt analyze for an on-demand scan; keep kwatch for continuous alerts.',
    links: [['https://github.com/k8sgpt-ai/k8sgpt', 'k8sgpt on GitHub']],
  },
  {
    slug: 'komodor',
    name: 'Komodor',
    summary: 'Komodor: a commercial platform that describes itself as "The Agentic Operations Platform for Production", with AI SRE, cost optimization and AI software operations.',
    description: 'kwatch and Komodor side by side: model, deployment, scope, remediation and in-cluster component, and who should pick which. Facts checked 2026-12-14.',
    pickThem: ['you want a commercial platform with a broader scope (alert intelligence, incident management, troubleshooting with root cause analysis, cost optimization, production readiness) and the option to run it on your cloud, on-prem, or Komodor Cloud, with any model, as its home page states'],
    pickKwatch: ['you want one focused thing: a watcher that runs in your cluster and sends one message with the cause and next step'],
    rows: [
      ['Model', 'Community is free. Pro is free during early access, then $49 per cluster per month', 'Commercial. Sign-up through "Book a Demo" and "Get Started"'],
      ['Deployment', 'In your cluster', 'On your cloud, on-prem, or Komodor Cloud, with any model (home page)'],
      ['Scope', 'Failure causes and next steps', 'Home page lists AI SRE modules, cost optimization and AI software operations'],
      ['Remediation', 'Runs none', 'Home page mentions remediation'],
      ['In-cluster component', 'One small pod', 'A public Helm chart named <code>komodor-agent</code>'],
    ],
    differences: ['kwatch is read-only toward your workloads and runs no remediation.'],
    links: [['https://komodor.com/', 'komodor.com'], ['https://github.com/komodorio/helm-charts', 'Komodor Helm charts']],
  },
  {
    slug: 'kubewatch',
    name: 'Kubewatch',
    summary: 'Kubewatch: an open-source Kubernetes watcher that publishes resource-change notifications to notification channels through webhooks, originally by Bitnami and now maintained by Robusta.dev.',
    description: 'kwatch and Kubewatch side by side: license, output, channels, root cause and grouping, and how each runs, and who should pick which. Checked 2026-12-14.',
    pickThem: ['you want a notification for each resource change (deployments, pods, services, namespaces, secrets, configmaps, ingress, events and custom resources) sent to one of slack, slackwebhook, msteams, hipchat, mattermost, flock, webhook, cloudevent or smtp'],
    pickKwatch: ['you want failures grouped into one incident with a cause and a next step'],
    rows: [
      ['License', ELV2, 'Apache-2.0, open source'],
      ['Output', 'One incident with cause and next step', 'Resource-change notifications'],
      ['Channels', 'One on Community; 50+ on Pro', 'Nine channel types listed by <code>kubewatch -h</code>'],
      ['Root cause, grouping, remediation', 'Groups failures into one incident; runs no remediation', 'None documented in the README'],
      ['Runs', 'In your cluster', 'In cluster via Helm or a plain manifest, or as a local container'],
    ],
    differences: ['kwatch groups failures into one incident with a cause, where Kubewatch forwards resource changes.'],
    using: 'Keep Kubewatch for change notifications you already route; add kwatch for the cause of failures.',
    links: [['https://github.com/robusta-dev/kubewatch', 'Kubewatch on GitHub']],
  },
  {
    slug: 'botkube',
    name: 'Botkube',
    summary: 'Botkube: a messaging bot, from Kubeshop, for monitoring and debugging Kubernetes clusters from chat.',
    description: 'kwatch and Botkube side by side: license, latest open-source release, running commands from chat, channels and how each runs. Facts checked 2026-12-14.',
    pickThem: ['you want to run <code>kubectl</code> and <code>helm</code> and other commands from Slack, Discord or Mattermost, set up automated actions, and use plugins'],
    pickKwatch: ['you want read-only incident messages with the cause and next step, and no commands run from chat'],
    rows: [
      ['License', ELV2, 'MIT for the open-source repository'],
      ['Latest OSS release', 'See <a href="https://github.com/abahmed/kwatch/releases">kwatch releases</a>', 'v1.14.0, 2024-11-13'],
      ['Runs commands', 'No, kwatch runs no remediation', 'Yes, <code>kubectl</code> and <code>helm</code> from chat, and "automated actions"'],
      ['Channels', 'One on Community; 50+ on Pro', 'Slack, Discord and Mattermost per the README, plus plugins'],
      ['Runs', 'In your cluster', 'In cluster, installed with the <code>botkube install</code> CLI'],
    ],
    differences: [readOnlyStatement],
    using: 'Botkube for commands from chat; kwatch for the cause of a failure.',
    links: [['https://github.com/kubeshop/botkube', 'Botkube on GitHub'], ['https://botkube.io', 'botkube.io'], ['https://docs.botkube.io/installation/slack/', 'Botkube Slack install docs']],
  },
];

export const bySlug = (s: string) => products.find((p) => p.slug === s)!;
