---
sidebar_position: 8
title: "Who changed what: see the change behind a failure"
sidebar_label: Who changed what
description: kwatch keeps a record of changes to configs, secrets, permissions, images, replicas and more, and names who made the change that caused a failure.
keywords: [kwatch changes, who changed, audit changes, GitOps links, Kubernetes change tracking]
---

# 🕵️ Who changed what

kwatch keeps a live map of your cluster and every change made to it: configs,
secrets, permissions, images, replicas, taints, labels, network rules, quotas
and disruption budgets. When a failure follows a change, the alert says which
change, when it happened and, with <span className="kw-pro">Pro</span>, who made it.

Secret and ConfigMap values are never shown or stored. kwatch records that a
value changed, never its content (see [Security and data](/security-and-data)).

## What the alert shows

```text
🔴 service-b is down in shop after the 14:02 UTC release of service-b:2.3. alice released it; the previous image was service-b:2.2. Only pods of the new revision fail.
```

The sentence names the release, the author and the previous version. Where the
cause is a change, the Changes tab of the [dashboard](/dashboard) lists the same
change with its time.

## How long changes are kept

Change records are kept for 168 hours by default. `state.retention.changes`
sets another time between 24h and 720h. It needs a restart. See the
[configuration reference](/reference/generated/configuration).

## Links to the source of a change <span className="kw-pro">Pro</span>

kwatch links a change to where it came from, using only what your objects
already carry: the GitOps application, and the commit from the image's
`org.opencontainers.image.source` label. The application is named always and
linked when `app.gitOpsLinks` gives that tool's web address, with `{app}` where
the application name goes.

```yaml
app:
  gitOpsLinks:
    argocd: "https://argocd.example.com/applications/{app}"
    flux: "https://flux.example.com/{app}"
    helm: "https://charts.example.com/{app}"
```

## What kwatch reads

Change tracking reads objects through the same read-only access as the rest of
kwatch. See [RBAC and security](/operations/rbac-and-security).

## Related

- [Runbooks](/runbooks): link your own runbook to each cause
- [Incident lifecycle](/incident-lifecycle)
