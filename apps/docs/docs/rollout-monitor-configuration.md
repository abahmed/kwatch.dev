---
sidebar_position: 10
title: Stuck Deployment rollout alerts
description: Detect Kubernetes Deployments whose rollout has exceeded its progress deadline, then inspect the failing Pods and rollout conditions with kwatch.
keywords: [kwatch, Kubernetes Deployment monitoring, stuck rollout, ProgressDeadlineExceeded]
---

# Stuck Deployment rollout alerts

:::info Pro
This feature is part of kwatch Pro, which is free during early access. See [Community vs Pro](/editions).
:::

A Deployment rollout replaces old Pods with new ones. If the new Pods cannot
become available, Kubernetes may report `ProgressDeadlineExceeded`. kwatch
watches that signal so the team can investigate the stalled rollout.

## What kwatch detects

The rollout detector is part of kwatch Pro. It reports a Deployment that has
exceeded its progress deadline. The alert points to the affected workload;
the exact cause still depends on the new Pods and their Events.

There is no on/off switch for this detector: kwatch always watches every supported resource. To silence a known, intentional case use `silences` or a maintenance annotation (see [General configuration](/general-configuration)).

## What the report says

A failed rollout of a Deployment, StatefulSet or DaemonSet gets one report. It
names the workload, the new image, the previous image and the cause. When the
previous version is still serving, it says so.

```text
🟠 queue in streaming (prod-eu-1): the new version (queue:5) keeps failing; the previous version (queue:4) is still serving. Fix: change the image of container app in statefulset/queue.
```

When the new pods run but never pass their readiness check, the report says
its new pods run but never become ready:

```text
🟠 ledger is failing in shop (prod-eu-1) after the 10:05 UTC release of registry.example.com/ledger:10, and its new pods run but never become ready. The previous image was registry.example.com/ledger:9.
```

## Investigate a stuck rollout

Start with the Deployment and its rollout status:

```bash
kubectl rollout status deployment/<name> -n <namespace>
kubectl describe deployment <name> -n <namespace>
kubectl get pods -n <namespace>
```

Check the Deployment conditions and the new Pods. Image pull failures,
scheduling problems, container crashes, and readiness failures lead to
different fixes. Inspect a failing Pod with `kubectl describe pod` and its
recent logs before changing the rollout.

## Related

See the [Kubernetes coverage guide](/kubernetes-coverage) for related workload signals.
