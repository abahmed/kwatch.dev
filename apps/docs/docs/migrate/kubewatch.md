---
slug: /migrate/kubewatch
title: "Move from Kubewatch to kwatch"
sidebar_label: From Kubewatch
description: Already running Kubewatch? Run kwatch next to it, compare, and then remove it. Concept map, four steps and what has no direct match.
keywords: [Kubewatch alternative, migrate from Kubewatch, kwatch, Kubernetes alerts]
---

# 🔀 Move from Kubewatch to kwatch

Already running Kubewatch? Here is how to run kwatch next to it, compare, and then remove it.

kwatch is read-only toward your workloads. It watches every supported resource and filters only what it delivers. Your data stays in your cluster, with the exceptions in [Data and telemetry](/data-and-telemetry).

## 🗺️ Concept map

| Kubewatch | kwatch | Note |
| --- | --- | --- |
| `slack.channel`, `slack.token` | `alert.slack.channel`, `alert.slack.token` | Bot token mode |
| channel `slackwebhook` | `alert.slack.webhook` | Webhook mode |
| channel `msteams` | `alert.teams.webhook` (`alert.teams.title`) | |
| channel `mattermost` | `alert.mattermost.webhook` | |
| channel `flock` | `alert.flock.webhook` | In the [provider catalog](/channels/providers) |
| channel `webhook` | `alert.webhook.url` (`headers`, `basicAuth`) | |
| channel `smtp` | `alert.email.host`, `.port`, `.from`, `.to`, `.password` | |
| `resourcesToWatch.<kind>: true\|false` | no per-kind switch | kwatch always watches every supported resource; use `namespaces` and `reasons` to filter delivery |
| `customresources[]` (group, version, resource) | Helm `rbac.mode=full` | Watches custom resources and kinds added later; the installer's default `least-privilege` does not |
| `rbac.create`, `rbac.customRoles` | chart `rbac.mode` | See [RBAC and deployment security](/operations/rbac-and-security) |
| `$HOME/.kubewatch.yaml` | the installer's **Edit notification providers** menu | Do not edit the managed files |

Credentials use `${file:/absolute/path}` references. See [General configuration](/general-configuration). After changing a provider, run `kwatch lint`, then `kwatch lint --check` or `kwatch test-alert`.

## 🚀 Four steps

1. **Install kwatch** with the installer. Helm is the alternative (see [Already use Helm?](/installation#already-use-helm); chart repository `https://kwatch.dev/charts`). Choose the same destination, or a test channel.

   ```bash
   bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
   ```

2. **Run both side by side.** Expect many Kubewatch messages and one kwatch incident for the same failure.
3. **Compare.** Use `kwatch test-alert` to confirm delivery. Decide which old rules you still need (see "No direct match").
4. **Remove Kubewatch.** Kubewatch's README has no uninstall instructions, so these are the reverse of its install commands.

   If you installed with Helm as release kubewatch:

   ```bash
   helm uninstall kubewatch
   ```

   If you installed with `kubectl create -f kubewatch.yaml`, remove it with the same file.

   Then confirm with **View status** in the installer.

## 🚫 No direct match

- The `hipchat` and `cloudevent` channels. They are not in kwatch's [channel catalog](/channels/providers).
- Per-resource-kind change notifications (`resourcesToWatch`). kwatch reports failures and their cause, not every change. For failure context, see [Who changed what](/who-changed-what).

Need a hand? See [Getting help](/getting-help). Or look at the [comparison](https://kwatch.dev/compare).

---

Facts about Kubewatch checked on <time datetime="2026-12-14">2026-12-14</time> from the [Kubewatch README](https://github.com/robusta-dev/kubewatch). Spotted something out of date? [Tell us](/getting-help).
