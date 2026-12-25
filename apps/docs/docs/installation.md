---
sidebar_position: 2
title: Install kwatch on Kubernetes with the kwatch.sh installer
sidebar_label: Installation
description: install and manage kwatch on Kubernetes with the interactive kwatch.sh manager and Secret-backed credentials
keywords: [kwatch, kubernetes installation, kwatch.sh, Kubernetes monitoring, cluster alerts, Kubernetes Secret]
pagination_next: kwatch-manager
pagination_prev: getting-started
---

# 🚀 Installation

One command, and it walks you through it.

> **Supported path:** use `kwatch.sh` for installation, upgrades, configuration,
> and removal. It creates the Secret, applies the matching release resources,
> enables the namespace security labels, and verifies the workload posture.
> Do not apply `deploy.yaml` or `config.yaml` manually.

For the normal lifecycle, use the manager:

| You want to... | Use |
| --- | --- |
| Try kwatch with the fewest decisions | [Run the installer](#-run-the-installer) |
| Need to inspect the generated resources | [Release artifacts](https://github.com/abahmed/kwatch/tree/main/deploy) |
| Move from v0.10.x | [Upgrading to v1.0.0](/upgrading) |
| Already use [Helm](/glossary#helm)? | [Already use Helm?](#already-use-helm) |

The installer asks one question about Secrets. [Security and data](/security-and-data#secrets-the-installer-asks) shows what each answer changes.

## 🚀 Before you begin

You need:

- A supported Kubernetes cluster.
- `kubectl` configured for that cluster.
- `curl` for the manager.

Check access before installing:

```bash
kubectl cluster-info
```

The default installation runs one small Pod with its state on a 2Gi volume
(set `KWATCH_STORAGE=emptydir` to skip the volume). The [pod](/glossary#pod) reads cluster
resources through Kubernetes [RBAC](/glossary#rbac), and the manager applies the required
permissions. TLS monitoring needs additional Secret access and is off by
default. With Pro you can add
[standby replicas](/operations/replication-and-failover#standby-replicas) that take
over when that Pod or its node fails.

## 🚀 Run the installer {#-run-the-installer}

Run one command:

```bash
bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
```

The manager will:

1. Ask which Kubernetes cluster to manage.
2. Check the selected cluster and your permissions.
3. Ask where alerts should go.
4. Store notification credentials in a Secret.
5. Install the CRD and kwatch workload.
6. Wait for kwatch to become ready.

Run the same command later to configure, upgrade, manage your license,
check status, or uninstall.
The manager is fully interactive: select the cluster first, then it detects
the running kwatch version and shows only the actions valid for that state.
Read the [kwatch.sh manager guide](/kwatch-manager) for every menu option,
legacy migration, recovery behavior, and advanced usage.

The release artifacts below are for inspection only. The supported lifecycle is
through `kwatch.sh`; do not apply or delete the files directly.

## 🔑 Add a Pro license (optional)

Community needs no key. Pro is free during early access: get a
key on your [account page](https://app.kwatch.dev) and choose **License / Pro** then **Add or
replace key** in the manager. A fresh install also offers it at the end. For a
scripted run, set `KWATCH_LICENSE_KEY`. See [License](/license).

## 🔎 Release artifacts (inspection only)

The repository contains the CRD, Deployment, RBAC, chart, and catalog files so
that users can audit exactly what the manager applies. They are not a second
supported installation path. Do not apply or delete these files directly: the
manager owns namespace safety, Secret references, upgrades, rollback behavior,
and ownership-aware cleanup.

Run the interactive manager again for the lifecycle of every manager-created
installation. If a deployment must be customized beyond the manager's
options, treat it as an unsupported fork and keep it separate from a
`kwatch.sh`-managed release.

The main environment variables inside the workload are:

| Variable | Default | Purpose |
| --- | --- | --- |
| `CONFIG_FILE` | `/config/config.yaml` | Config file path |
| `POD_NAMESPACE` | detected from the Pod | Namespace for persisted state |
| `GOMEMLIMIT` | based on the resource limit | Soft Go memory limit |

## ❓ Troubleshooting

### The pod is not ready

```bash
kubectl describe pod -n kwatch -l app=kwatch
kubectl logs -n kwatch deployment/kwatch
```

Look for an invalid provider credential, a missing permission, or a Kubernetes
API access problem.

### Check the health endpoint

```bash
kubectl port-forward -n kwatch deployment/kwatch 8060:8060
curl http://localhost:8060/healthz
curl http://localhost:8060/readyz
```

`/healthz` should return a successful liveness response. `/readyz` returns a
successful response only when the required state, sources, and informer caches
are ready; a pod still restoring state is expected to be not ready.
`/availabilityz` is an internal Deployment probe that lets a rolling update
progress without claiming that the pod is monitoring-ready.

### Change configuration safely

Run `kwatch lint` before applying a changed config. Use `kwatch lint --check`
when you also want to test credentials for providers that support checks. See the [configuration
reference](/general-configuration).

## 📦 Already use Helm? {#already-use-helm}

The installer is the supported path and is always first. If you already
manage your cluster with [Helm](/glossary#helm), the chart is an alternative;
see [Upgrading](/upgrading#if-you-use-helm-advanced) for a short pointer.

<details>
<summary>Helm details: RBAC modes, values and Secret access</summary>

The chart repository is `https://kwatch.dev/charts`. The chart defaults to
`rbac.mode: least-privilege`; pass `--set rbac.mode=full` to watch custom
resources and kinds added later. Watching Secrets is on by default; set
`watch.secrets: false` to remove all Secret access. Chart values are listed in
the [chart README](https://github.com/abahmed/kwatch/blob/main/deploy/chart/README.md).
See [RBAC and deployment security](/operations/rbac-and-security). Manage
licenses only through the installer's **License / Pro** menu.

</details>
