---
slug: /migrate
title: "Migrate to kwatch from Botkube, Kubewatch or Robusta"
sidebar_label: Migrate from another tool
description: Already running Botkube, Kubewatch or Robusta? Run kwatch next to it, compare, and then remove the old tool. One short guide per tool.
keywords: [migrate to kwatch, Botkube alternative, Kubewatch alternative, Robusta alternative, Kubernetes alerts]
---

# 🔀 Migrate from another tool

Already running Botkube, Kubewatch or Robusta? Each guide shows how to run
kwatch next to it, compare, and then remove it.

| Your tool | Guide |
| --- | --- |
| Botkube | [Move from Botkube to kwatch](/migrate/botkube) |
| Kubewatch | [Move from Kubewatch to kwatch](/migrate/kubewatch) |
| Robusta | [Move from Robusta to kwatch](/migrate/robusta) |

## 🚀 The same four steps in every guide

1. Install kwatch with the installer, and choose the same destination or a test channel.
2. Run both side by side.
3. Compare the messages, and decide which old rules you still need.
4. Remove the old tool with the command from its own docs.

Install with the installer:

```bash
bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
```

See [Installation](/installation). If you already manage your cluster with
Helm, see [Already use Helm?](/installation#already-use-helm).

kwatch is read-only toward your workloads. It runs in your cluster and your
data stays there, with the exceptions listed in
[Data and telemetry](/data-and-telemetry).

Want the side-by-side view first? See the [comparison pages](https://kwatch.dev/compare).

## 💳 Editions

Community sends to one provider. Pro sends to 50+ channels and is free during
early access, then $49 per cluster per month. Manage licenses from the
installer's License / Pro menu. See [Editions](/editions).

Need a hand? See [Getting help](/getting-help).
