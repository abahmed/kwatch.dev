---
sidebar_position: 9
title: "What kwatch checks for you: automatic Kubernetes evidence"
sidebar_label: What kwatch checks for you
description: The read-only checks kwatch Pro runs for each incident, how it correlates them, and the settings and API fields that control them.
keywords: [kwatch Pro, auto-evidence, kubectl checks, root cause evidence, investigation.logs, rbac.readyz]
---

# 🔎 What kwatch checks for you <span className="kw-pro">Pro</span>

:::info Pro
Automatic evidence is part of kwatch Pro, which is free during early access.
Community is unchanged. Install and manage licenses with the
[installer](/installation).
:::

When something breaks, kwatch runs the read-only checks you would run with
`kubectl` yourself and shows the result. Only commands that change the cluster
stay as commands for you to run. A Pro message therefore carries the confirmed
cause, the proof, a log quote and the fix commands. The full picture is in the
Evidence tab of the [dashboard](/dashboard).

kwatch is source available under ELv2. Every check only reads. Secret and
ConfigMap values are never shown, stored or sent; only key names appear.
Credentials are hidden in log lines.

## What kwatch checks, by scenario

| Scenario | Checks |
| --- | --- |
| Crash loop or failing container | Pod state, previous and current logs, events, probes |
| Out of memory | Pod state, previous logs, current usage, node |
| Image will not pull | Image, pull secrets, the registry's answer, events |
| Pending pod | Pod state, events, node, PVC, quota |
| Missing Secret or ConfigMap key | Secret and ConfigMap key names (never values), pod state |
| Service or Ingress not answering | Ingress, Service, endpoints, backing pods, the Service's target port against the ports its pods declare |
| Caller cannot reach a service | NetworkPolicies that select the target pods and the callers they admit |
| Missing environment variable | Env variable names on the workload and the revision that removed one (names only, never values) |
| Admission webhook rejects a change | Webhooks that touch the object, events |
| Bad rollout | Rollout status, the diff against the last healthy revision |
| Failed rollout (Deployment, StatefulSet, DaemonSet) | New and previous image, cause, whether the previous version still serves |
| Expired, expiring or invalid certificate | Certificates |
| Autoscaling or Job stuck | HPA, Job, quota |
| Node or control plane trouble | Node, pods on the node, control plane `/readyz` |

## Causes kwatch names

**A NetworkPolicy that excludes the caller.** kwatch reads the policies that
select the target pods and names the one that leaves the caller out:

> orders in shop (prod-eu-1) can't reach postgres:5432: network policy db-ingress (created 10:05 UTC by bob) admits ingress only from pods app=admin, which excludes orders.

**A missing environment variable.** kwatch reads variable names only, never
values:

> STRIPE_KEY is not in the env of deployment/checkout.

When a release removed it, the message adds the change:

> Only change in revision 14: env STRIPE_KEY removed (by alice); pods crash-looping since.

**An image pull that names the registry.**

> Its image cannot be pulled: ghcr.io answers "403 Forbidden".

**A Service target port that no pod declares.** This applies to a numeric
`targetPort` that no container behind the Service declares:

> Service web in shop (prod-eu-1) is unreachable because it targets a port its pods do not declare.

The proof reads:

> Service web targets port 8080, but its pods declare only port 80.

## Evidence after the pod is gone

When a pod is deleted, replaced or evicted, kwatch keeps what it saw: the last
log lines of a crashed container, the containers from the last snapshot (shown
with an "as of" time) and the warning events of the deleted pod. The incident
still shows its evidence.

## 🧪 How kwatch handles the hard cases

- **Cause not found yet.** In the dashboard, when kwatch has no cause it says so and lists what it checked, instead of guessing.
- **Secrets stay out of the evidence.** Values in logs and messages are redacted before anything is sent. See [what kwatch redacts](/security-and-data#what-kwatch-redacts).
- **Termination reasons.** kwatch names grace-period kills, preemption and admission rejections apart, each with the reason Kubernetes recorded.

## How kwatch correlates

- **Log signature to cluster object.** A line such as a refused connection is
  matched to the Service, Secret or volume it points at.
- **Nearest prior change.** The closest earlier change to that object.
- **Spread.** How many pods and nodes show the same failure.
- **Rollout diff.** What differs from the last healthy revision.

When the evidence proves the cause, the message says it is confirmed and why.

## Application errors

kwatch recognises application error text from common databases, caches,
queues, gRPC, TLS and runtimes: PostgreSQL, MySQL and MariaDB, Redis, Kafka,
gRPC, TLS and x509, and Java, .NET, Python, Node and Go parse errors. That
sharpens the root cause. Rejected credentials point to a changed Secret, and a
missing table after a new image points to that rollout.

When the cause is not found yet, the message names the kind of error:

> Cause not found yet: its registry is healthy and unchanged. It fails with a
> missing database table or column: "relation "users" does not exist".

The kinds kwatch names:

- Rejected credentials
- A missing database table or column
- No disk space or a read-only filesystem
- An expired certificate, or one about to expire that nothing renews
- An untrusted or invalid certificate
- A forbidden request
- An invalid setting

## Settings

| Setting | Default | What it does |
| --- | --- | --- |
| `investigation.logs` (Helm `config.investigation.logs`) | `true` | Reads container logs for evidence. Set `false` to read none; the dashboard shows the Logs section as turned off. |
| `rbac.readyz` (Helm) | `true` | Grants `get` on the API server's `/readyz`, for the control plane check. |

```yaml
# Helm values
rbac:
  readyz: true
config:
  investigation:
    logs: true
```

The Secret and certificate checks use `watch.secrets: true`, which is the
default.

When a read is not allowed, the dashboard says which value to set and shows
every other check.

## Dashboard API <span className="kw-pro">Pro</span>

`GET /api/incidents/{id}` (see [Dashboard API](/dashboard-api)) adds:

| Field | Contents |
| --- | --- |
| `evidence` | One section per check: `check`, `title`, `status` (`ok`, `denied`, `timeout`, `absent`), optional `reason` (`rbac`, `off`), `subject`, `run` (`previous` or `current` for logs), `facts`, `lines` and `matched` (indexes of the lines carrying the failure's signature) |
| `correlation` | `confirmed` (why the cause is proven, when it is) and `facts` labelled `Signature`, `Matches`, `Change`, `Spread` and `Before and after` |

Both fields are absent in Community.

## Audit log <span className="kw-pro">Pro</span>

Each audit entry adds `evidence`, a list of `check:status` strings for the
checks that ran, and `readSteps`, the number of read-only commands kwatch ran
for you instead of listing them.
