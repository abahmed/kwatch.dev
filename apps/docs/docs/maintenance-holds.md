---
sidebar_position: 11
title: "Maintenance holds: stay quiet during planned work"
sidebar_label: Maintenance holds
description: Annotate a workload, namespace or object with kwatch.dev/maintenance and kwatch holds its alerts until the window ends.
keywords: [kwatch maintenance, maintenance window, kwatch.dev/maintenance, hold alerts]
---

# 🛠️ Maintenance holds <span className="kw-pro">Pro</span>

Planned work stays quiet. Annotate a workload with `kwatch.dev/maintenance` and
kwatch holds its alerts until the window ends.

```bash
kubectl annotate deployment/checkout -n shop kwatch.dev/maintenance=true
```

To end the hold at a set time, give an RFC3339 time:

```bash
kubectl annotate deployment/checkout -n shop kwatch.dev/maintenance-until=2026-12-20T23:00:00Z
```

To end it early, remove the annotation:

```bash
kubectl annotate deployment/checkout -n shop kwatch.dev/maintenance-
```

## What a hold does

- `true`, `1`, `yes` or `on` (any case) hold. Any other value does not.
- When both annotations are set, the until time bounds the hold.
- An annotated workload holds what it runs: a Deployment's ReplicaSets, pods and
  containers, and a CronJob's Jobs and their pods. A namespace annotation holds
  the objects in it.
- An incident is held when all of its findings are on held objects. After the
  hold ends, kwatch carries on with the incident as usual.

The annotation names can be changed with `maintenance.annotation` and
`maintenance.untilAnnotation`. See the
[configuration reference](/reference/generated/configuration).

Maintenance holds are part of Pro, which is free during early access.
