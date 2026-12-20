---
sidebar_position: 2
title: "What a kwatch alert tells you, line by line"
sidebar_label: What an alert tells you
description: Read a kwatch alert line by line, with real examples. See what each line says, where it comes from and what to do next.
keywords: [kwatch alert, Kubernetes alert, root cause, who changed what, rollback, related alerts]
---

# What an alert tells you

Every kwatch alert is built from the same parts, in the same order. This page
walks one alert line by line, then shows the lines that appear in other
alerts. Lines that need Pro carry the <span className="kw-pro">Pro</span>
badge.

{/* Alert text below is copied verbatim from kwatch goldens:
internal/scenarios/testdata/messages/ambiguous-image-and-config-image.golden,
internal/scenarios/testdata/messages/dns-scaled-to-zero-cause-is-cluster-dns.golden,
internal/notification/compose/testdata/recurrence_pro.golden,
internal/notification/compose/testdata/recurrence_community.golden,
internal/notification/compose/testdata/alert_cause_not_clear.golden,
internal/notification/compose/testdata/resolved_by_rollback.golden */}

## The example

```text
🟠 checkout is failing in shop (prod-eu-1) after the 10:10 UTC release of registry.example.com/checkout:2.4. The previous image was registry.example.com/checkout:2.3. It fails with "panic: runtime error: index out of range at checkout/v2/pricing.go:88 (new in 2.4)". Also changed before it broke: bob changed config map checkout-config at 10:10 UTC. Fix: change the image of container app in deployment/checkout. To see the rollout state, run kubectl rollout status deployment/checkout -n shop
Proof: both replicas fail, on 2 nodes.
```

## Line by line

### `checkout is failing in shop (prod-eu-1) after the 10:10 UTC release of ...`

The cause comes first, named in the opening sentence, with the workload,
namespace and cluster. Here the failure started with a release, so the alert
gives the time and the new image, and the previous image so you can compare.
Community names the kind of cause. <span className="kw-pro">Pro</span> names
the exact cause.

### `It fails with "panic: ..."`

<span className="kw-pro">Pro</span> The error from the crash, quoted from the
previous container's log, with the version it first appeared in. Use it to
find the code that broke.

### `Also changed before it broke: bob changed config map checkout-config at 10:10 UTC.`

<span className="kw-pro">Pro</span> A second change near the same minute, with
who made it and when. The release is the obvious suspect, but not always the
only one. See [Who changed what](/who-changed-what).

### `Fix:` and `To see the rollout state, run`

The next step is always a command you can paste. A command that changes the
cluster says so in the sentence, for example "undoes it (changes the
cluster)".

### `Proof: both replicas fail, on 2 nodes.`

What kwatch saw to say this, so you can check the claim before you act on it.

### `Affected: ...` and `Both failing apps use it.`

Who else is hurt. In this alert from a cluster DNS failure, the apps that use
the failing part are listed first:

```text
🔴 Cluster DNS (prod-eu-1) has been failing for about two minutes. It reports "lookup kubernetes.default.svc.cluster.local on 10.96.0.10:53: read udp 10.244.1.7:41234->10.96.0.10:53: i/o timeout". Both failing apps use it. Affected: invoices in service-c; cart in shop.
Related alerts: 4 crash loops
To see the cluster DNS pods, run kubectl -n kube-system get pods -l k8s-app=kube-dns
Proof: both replicas fail, on 2 nodes (invoices); both replicas fail, on 2 nodes (cart).
```

### `Related alerts: 4 crash loops`

The alerts you would otherwise have received separately, folded into this one
message and counted by type. Here one cause, cluster DNS, replaces four
crash-loop alerts.

### `Seen 3 times in the last 30 days.`

Whether this is new or a repeat. Community shows the count:

```text
🔴 service-b in shop is crash looping because the rollout that changed image service-b:2.2 → service-b:2.3. Service service-b and ingress storefront can't serve traffic. Affected: checkout. Seen 3 times in the last 30 days.
```

### `Last fixed by alice, rollback to revision 13 (2d ago).`

<span className="kw-pro">Pro</span> Who fixed it last time and how.

```text
🔴 service-b is down in shop after the 14:02 UTC release of service-b:2.3. alice released it; the previous image was service-b:2.2. Only pods of the new revision fail. Service service-b and ingress storefront can't serve traffic. Affected: checkout. Seen 3 times in the last 30 days. Last fixed by alice, rollback to revision 13 (2d ago). Rolling back to revision 13, the one before this release, undoes it (changes the cluster): kubectl rollout undo deployment/service-b -n shop --to-revision=13
```

### `The cause is not clear yet.`

When kwatch checked and found no single cause, it says so instead of guessing.
You know to look yourself, and the alert gives the command to start with:

```text
🟡 Prometheus alert HighErrorRate fired for checkout in shop. The cause is not clear yet. kwatch sees it failing too. To see the object's state and events, run kubectl describe deployment checkout -n shop
```

"kwatch sees it failing too" confirms an external alert against the cluster.
The [dashboard](/dashboard) lists what kwatch checked.

## Node findings

With node-problem-detector running, kwatch reads the conditions it reports and
names a node finding (disk pressure, a failing kernel or runtime) as the cause
of the pods on that node.

## When kwatch goes quiet

When the problem ends, kwatch closes the alert and says what ended it:

```text
✅ service-b in shop is healthy again. alice rolled back to revision 13 at 14:09 UTC; it was down for seven minutes.
```

## Next

- [Community vs Pro](/editions) for which lines each edition shows.
- [Dashboard](/dashboard) for the history behind "Seen before".
- [Channels](/channels) for where alerts are delivered.
