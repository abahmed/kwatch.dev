---
slug: /migrate/robusta
title: "Move from Robusta to kwatch"
sidebar_label: From Robusta
description: Already running Robusta? Run kwatch next to it, compare, and then remove it. Concept map, four steps and what has no direct match.
keywords: [Robusta alternative, migrate from Robusta, kwatch, Kubernetes alerts]
---

# 🔀 Move from Robusta to kwatch

Already running Robusta? Here is how to run kwatch next to it, compare, and then remove it.

Robusta is now part of Freshworks ([source](https://www.freshworks.com/theworks/company-news/freshworks-robusta-acquisition/)).

kwatch is read-only toward your workloads. It watches every supported resource and filters only what it delivers. Your data stays in your cluster, with the exceptions in [Data and telemetry](/data-and-telemetry).

## 🗺️ Concept map

| Robusta | kwatch | Note |
| --- | --- | --- |
| `sinksConfig:` list | `alert:` section | One provider on Community |
| `slack_sink` `api_key` | `alert.slack.token` | |
| `slack_sink` `slack_channel` | `alert.slack.channel` | |
| `generated_values.yaml`, `clusterName` | the installer; no file to carry over | Run the installer instead |
| Prometheus alerts, enriched | Alertmanager receiver `alertmanager: {enabled, port, token}` | <span className="kw-pro">Pro</span>, free during early access ([Alertmanager](/alertmanager)). Keep Prometheus. |
| Routing by team or namespace | provider `routes` with `namespaces`, `severities` | <span className="kw-pro">Pro</span> ([Channels](/channels)) |
| Smart Grouping | one incident per cause | [Incident lifecycle](/incident-lifecycle) |
| Change tracking | [Who changed what](/who-changed-what) | Only as described there |

Credentials use `${file:/absolute/path}` references. See [General configuration](/general-configuration). After changing a provider, run `kwatch lint`, then `kwatch lint --check` or `kwatch test-alert`.

## 🚀 Four steps

1. **Install kwatch** with the installer. Helm is the alternative (see [Already use Helm?](/installation#already-use-helm); chart repository `https://kwatch.dev/charts`). Choose the same Slack destination, or a test channel.

   ```bash
   bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
   ```

2. **Run both side by side.** You will see two sets of messages: Robusta's and kwatch's one message per incident.
3. **Compare.** Use `kwatch test-alert` to confirm delivery. Decide which old rules you still need (see "No direct match").
4. **Remove Robusta** with the command from its docs, then confirm with **View status** in the installer.

   ```bash
   helm uninstall robusta
   ```

   Robusta's install command uses `-n robusta`. Add `-n robusta` only if you used it (our note, not from their docs).

## 🚫 No direct match

- Self-healing and auto-remediation rules.
- Jira auto-resolve.
- The hosted Robusta platform.
- AI investigation through HolmesGPT. HolmesGPT can be used alongside kwatch; see the [comparison](https://kwatch.dev/compare/holmesgpt).

Need a hand? See [Getting help](/getting-help). Or look at the [comparison pages](https://kwatch.dev/compare).

---

Facts about Robusta checked on <time datetime="2026-12-14">2026-12-14</time> from the [Robusta README](https://github.com/robusta-dev/robusta), [Slack sink docs](https://github.com/robusta-dev/robusta/blob/master/docs/configuration/sinks/slack.rst), [installation docs](https://github.com/robusta-dev/robusta/blob/master/docs/setup-robusta/installation/index.rst), [upgrade docs](https://docs.robusta.dev/master/setup-robusta/upgrade.html) and [Freshworks news](https://www.freshworks.com/theworks/company-news/freshworks-robusta-acquisition/). Spotted something out of date? [Tell us](/getting-help).
