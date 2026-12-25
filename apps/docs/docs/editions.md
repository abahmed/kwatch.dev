---
sidebar_position: 8
title: "kwatch Community vs Pro: features and early access"
sidebar_label: Community vs Pro
description: What kwatch Community includes, what kwatch Pro adds, and how early access licensing works.
keywords: [kwatch Pro, kwatch Community, editions, early access, license]
---

# ⭐ Community vs Pro

kwatch ships in two editions from the same binary. Community is free forever,
with no account and no key. Pro needs a license key, one per cluster.

:::info Early access
Pro is **free during early access**. Licenses renew for free, and
one license runs one cluster, with up to 5 clusters per company with a work email, 2 with a personal email. Need more? Ask from your account. After early
access, Pro is $49 per cluster per month, announced in advance.
:::

## At a glance

| | Community | Pro |
| --- | --- | --- |
| Cost | Free, no account, no key | Free during early access, then $49 per cluster per month |
| Detection | Pod crashes, CrashLoop, OOM, image pull and config errors; Pending, Unschedulable, Evicted, Failed and stuck Terminating pods; liveness and startup probe failures; node NotReady | Adds readiness probe failures, node pressure and draining, rollouts, Jobs and CronJobs, PDBs, HPAs, storage, network, admission, certificates, quota, custom resources, control plane, probes and unusual events |
| Analysis | What is failing and the type of cause, never the object | The exact cause, full proof, shared-factor suspects, who changed what, impact, redacted log excerpts, fix commands and recurrence lines ("the third time this week") |
| Incidents | Basic dedup and noise control, state in memory | Flapping detection, startup summary, state kept on disk across restarts, changes made while kwatch was down, gap report |
| Delivery | 1 provider, namespace filters and silences | All providers, routing by scope, threads, text templates, audit log |
| Failover | Kubernetes restarts the pod | [Standby replicas](/operations/replication-and-failover#standby-replicas) that take over with the whole state |
| Operations | RBAC audit, secret redaction, health | Prometheus `/metrics`, `/status` (text and JSON), severity overrides, maintenance holds, runbook links, heartbeat, flight recorder and `replay-export` |
| Dashboard | None | Read-only web dashboard, with browser notifications (Web Push) when it is closed, and [single sign-on](/dashboard-sso) |
| Context | None | [Metrics and logs](/observability) in the incident (on by default on Pro, off with `observability.disabled`), who changed it (author and a link to the commit or GitOps application), a runbook link on every cause, maintenance holds for planned work |
| Integrations | None | Incidents API with a live event stream, Alertmanager receiver, read-only MCP endpoint, audit log, outside heartbeat monitor |
| Support | GitHub issues and Discussions | Dedicated support: installation help, feature requests and fixes first |

The per-capability list is on the [Pro page](https://kwatch.dev/pro) and in the
[generated feature reference](/reference/generated/features). Every
capability there carries its tier.

## Community

Community is free forever and works without contacting any server.

- **Detection** of pod crashes, CrashLoop, OOM kills, image pull and config
  errors, Pending, Unschedulable, Evicted, Failed and stuck Terminating pods,
  liveness and startup probe failures, and NotReady nodes.
- **The type of cause** on every incident (for example "Most likely cause: a config change"), without naming the object, a fix command or a recurrence line.
- **Noise control**: deduplication, namespace filters, ignore lists and silences.
- **One alert provider.** If you configure several, Community keeps the one in
  `app.communityProvider`, or the first by name when that is empty.
- **State in memory.** After a restart kwatch takes a fresh baseline: existing
  failures are not re-sent, and only new or worsening ones alert.

Pro-only checks still run in Community and only count. Alerts can end with
one Pro line (a short note, or a note that Pro found a likely cause), and the
startup message and the installer show how many issues the Pro
checks found, by category only: readiness probes, shared causes, preemption
and admission, and scheduling gates. The counts are computed in your cluster
and never leave it. Set `app.hideProHints: true` to remove the alert line, the
cause note and the startup count; the installer keeps its count.

These moved to Pro: readiness probe failures, shared-factor causes, the
Prometheus `/metrics` endpoint, preemption, admission rejection, grace-period
kills and scheduling gates. Fix commands, recurrence lines and the `/status`
page are Pro too. In Community `/metrics` answers `404` and kwatch logs one
line saying it is part of Pro; `/status` answers `402`.

## Pro

Pro adds everything marked <span className="kw-pro">Pro</span> across these
docs: the extra detectors, the full root-cause and change history, routing,
threads, templates, severity overrides, maintenance holds, runbooks, audit
log, heartbeat and probes, persistence, the flight recorder, `/status`, the
[dashboard](/dashboard) with browser notifications and more. Configuration for Pro features is accepted in
Community and ignored; `kwatch lint` prints an `info:` line for each one, and
the file stays valid when you upgrade.

Pro also includes dedicated support. See [Getting help](/getting-help).

## How Pro licensing works

- **One license, one cluster.** The first successful check binds the key to
  that cluster.
- **Early access limits.** Up to 5 clusters per company with a work email, 2
  with a personal email. Need more? Ask from your account.
- **Renews automatically.** During early access, licenses renew for free.
- **Offline for up to 7 days.** kwatch renews daily. A renewal is valid for 3 days,
  followed by a 4-day grace period, then kwatch falls back to Community
  features. Monitoring and alerts continue; reconnecting restores Pro automatically.
- **3 moves per 30 days** to another cluster, with the installer
  (**License / Pro**, then **Move license to this cluster**) or **Transfer** on
  your account page.
- **When a license ends**, kwatch falls back to Community. Detection and
  alerting never stop.
- **What is sent:** a hashed cluster id, the kwatch version, the node count and the instance public key.
  A Community install without a key makes no license calls.

## 🔑 Get Pro

1. [Sign up](https://app.kwatch.dev) and open the sign-in link.
2. Choose **Get Pro free** on your [account](https://app.kwatch.dev) page.
3. Run the [installer](/kwatch-sh), open **License / Pro** and choose
   **Add or replace key**.

Details, moving a license and troubleshooting are on the
[License](/license) page, and the commands are in the
[CLI reference](/cli-commands).

## 📄 Source available

kwatch is source available under the Elastic License 2.0 (ELv2). You may run
it for free in your own clusters, read and change the code, and share it. You
may not offer it as a hosted service or remove its license-key checks.
Releases up to and including `v1.0.0-rc.10` stay under the MIT License. See
[licensing](/licensing).
