---
slug: /migrate/botkube
title: "Move from Botkube to kwatch"
sidebar_label: From Botkube
description: Already running Botkube? Run kwatch next to it, compare, and then remove it. Concept map, four steps and what has no direct match.
keywords: [Botkube alternative, migrate from Botkube, kwatch Slack, Kubernetes alerts]
---

# 🔀 Move from Botkube to kwatch

Already running Botkube? Here is how to run kwatch next to it, compare, and then remove it.

The Botkube open-source repository's last release is v1.14.0 (Nov 2024).

kwatch is read-only toward your workloads. It watches every supported resource and filters only what it delivers. Your data stays in your cluster, with the exceptions in [Data and telemetry](/data-and-telemetry).

## 🗺️ Concept map

| Botkube | kwatch | Note |
| --- | --- | --- |
| `communications.default-group.socketSlack.enabled` | `alert.slack` section present | Choose Slack in the installer's provider step |
| `communications.default-group.socketSlack.botToken` | `alert.slack.token` (`xoxb-...`) | Bot token mode. Store as `${file:/config/...}` |
| `communications.default-group.socketSlack.channels.default.name` | `alert.slack.channel` | Required in bot token mode |
| `communications.default-group.socketSlack.appToken` | no match | Used by Botkube's Socket Mode chat; kwatch does not take commands from chat |
| `settings.clusterName` | `app.clusterName` | kwatch's name shown in alerts so you know which cluster |
| `sources` | `namespaces`, `reasons` | `namespaces: ["!kube-system"]` or a list; `reasons: ["!Started"]`; quote `!` entries |
| `executors.k8s-default-tools.botkube/kubectl.enabled`, `actions`, `aliases` | no match | See "No direct match" |
| `existingCommunicationsSecretName` | `${file:/absolute/path}` from a Kubernetes Secret | Secrets are managed by the installer |

Discord and Mattermost, which the Botkube README lists, map to `alert.discord.webhook` and `alert.mattermost.webhook`.

Credentials use `${file:/absolute/path}` references. See [General configuration](/general-configuration). After changing a provider, run `kwatch lint`, then `kwatch lint --check` or `kwatch test-alert`.

## 🚀 Four steps

1. **Install kwatch** with the installer. Helm is the alternative (see [Already use Helm?](/installation#already-use-helm); chart repository `https://kwatch.dev/charts`). Choose the same Slack or Mattermost destination, or a test channel.

   ```bash
   bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
   ```

2. **Run both side by side.** You will see two sets of messages: Botkube's per-event messages and kwatch's one message per incident.
3. **Compare.** Use `kwatch test-alert` to confirm delivery. Compare the one kwatch message against Botkube's messages for the same failure, and decide which old rules you still need (see "No direct match").
4. **Remove Botkube** with the command from its docs. Per Botkube's docs it removes "Botkube and related resources". Then confirm with **View status** in the installer.

   ```bash
   botkube uninstall
   ```

## 🚫 No direct match

- Running `kubectl`, `helm` or other commands from chat.
- Automated actions.
- Aliases.
- Plugins.
- Botkube's own AI features.

kwatch sends a message with next steps labelled `read-only`, `changes the cluster` or `advice` for you to run. See [Audit log](/audit-log).

Need a hand? See [Getting help](/getting-help). Or look at the [comparison](https://kwatch.dev/compare).

---

Facts about Botkube checked on <time datetime="2026-12-14">2026-12-14</time> from [Botkube README](https://github.com/kubeshop/botkube), [install docs](https://docs.botkube.io/installation/slack/) and [chart values.yaml](https://github.com/kubeshop/botkube/blob/main/helm/botkube/values.yaml). Spotted something out of date? [Tell us](/getting-help).
