---
sidebar_position: 2
slug: /upgrade-from-0-10
title: Upgrade from v0.10.x to the current kwatch
sidebar_label: Upgrade from v0.10.x
description: Move a v0.10.x kwatch install to the current release with one installer command, or with Helm. What changes, the replaced config keys, and how to go back.
keywords: [kwatch upgrade, upgrade from 0.10, v0.10.5, helm upgrade, kwatch.sh, migration, ignoreLogPatterns, silences]
---

# ⬆️ Upgrade from v0.10.x

Moving from `v0.10.x` to the current kwatch takes one command. The installer
backs up your old setup, installs the current release and keeps your cluster
watched.

## The one-command path

```bash
bash <(curl -fsSL https://kwatch.dev/kwatch.sh)
```

Run it again whenever you want to upgrade. Select your cluster and the
installer takes it from there:

1. **Uninstall legacy kwatch and fresh-install** is offered when it finds a
   running `v0.10.x`. It saves a timestamped backup Secret with your old
   configuration and manifests, shows its name, and continues once you confirm.
2. Enter your notification providers again. The installer stores their
   credentials in a Secret and mounts them as files.
3. kwatch starts on the newest Stable release. Open **View status** to check it.

See the [installer guide](/kwatch-manager) for every menu option.

## The Helm path

If you manage kwatch with Helm, the installer is still the supported path.
`helm upgrade` with your `v0.10.x` values works too:

```bash
helm repo add kwatch https://kwatch.dev/charts
helm repo update
helm upgrade kwatch kwatch/kwatch --namespace kwatch --values values.yaml
```

The chart rejects unknown values, so compare your values file with the chart's
`values.yaml` first. Provider credentials need `configSecretName`; the old
`service` block is gone. Chart values are listed in the
[chart README](https://github.com/abahmed/kwatch/blob/main/deploy/chart/README.md).

Applied raw manifests with `kubectl`? Delete the old Deployment first, because
its selector changed, then apply the new manifests:

```bash
kubectl -n kwatch delete deployment kwatch
```

## What changes

| Area | `v0.10.x` | Current kwatch |
| --- | --- | --- |
| State | In memory, lost on every restart | A volume mounted at `/var/lib/kwatch` with <span className="kw-pro">Pro</span>; Community keeps it in memory |
| Credentials | Inline in the config | Files from a Secret, referenced as `${file:/absolute/path}`; the installer sets this up |
| Replicas | Deployment default | One replica, `Recreate` strategy |
| Endpoints | `/healthz`, `/health` | Adds `/readyz`, `/availabilityz`, and `/metrics` and `/status` with Pro |
| Memory | 128Mi limit | 512Mi limit |
| Edition | One feature set | Community, or Pro (free during early access) |

There is no state to migrate. kwatch learns your baselines from scratch and
sends one startup summary.

## Community and Pro

A `v0.10.x` install has no license, so it starts on **Community**. Community
keeps detection and alerting running with one alert provider, and names the
type of cause. Pro adds the exact cause, the fix, every provider, the
dashboard and more. See [Community vs Pro](/editions).

Pro is free during early access. To add it, run the installer again and open
the **License / Pro** menu. Nothing else changes in your install.

## Config keys that were replaced

kwatch does not stop on an unknown key. It logs one warning per key with its
line, so check the startup log after you upgrade. `kwatch lint --strict`
rejects them instead.

| `v0.10.x` key | Now |
| --- | --- |
| `ignoreLogPatterns` | Use a [silence](/general-configuration#-silences--advanced-suppression) with `containerMessages` |
| `ignoreFailedGracefulShutdown` | Use a silence for the container or message you want quiet |
| `maxRecentLogLines` | Removed. Log evidence is bounded and redacted for you; `investigation.logs: false` turns it off |
| `ignoreContainerNames`, `ignorePodNames`, `ignoreNodeReasons`, `ignoreNodeMessages` | Still read, each becomes one silence rule. Move them to `silences` |
| `pvcMonitor.*`, `nodeMonitor.*` | Removed. kwatch watches volumes and nodes on its own |
| `alert.line` | Ignored; the LINE Notify service shut down. Use another provider |

Also worth a look:

- Alert keys now read `kwatch-<cluster>-<incident key>`. Close alerts that
  `v0.10.x` left open in Opsgenie or PagerDuty by hand, once.
- Annotations and labels use the `kwatch.dev/` prefix (`kwatch.dev/maintenance`,
  `kwatch.dev/ack` and so on). Re-annotate objects that use `kwatch.io/`.
- If you run a NetworkPolicy, allow kwatch to reach port 10250 on your nodes.

## Verify

1. `kubectl -n kwatch get pods,pvc` shows the Pod `Running` and, with Pro, the claim `Bound`.
2. **View status** in the installer shows a healthy install and the license state.
3. The first startup summary arrives in your channel.

## Go back

The installer keeps the backup Secret `kwatch-legacy-backup-<timestamp>` after
it replaces a `v0.10.x` install, so your old settings stay readable. To go
back, run the installer and install the earlier release, then enter your
providers again with the backup as a reference. With Helm, run
`helm rollback kwatch --namespace kwatch` and use your old values file.

`v0.10.x` kept state in memory, so going back loses only what the new release
learned. Detection and alerting never stop.

## Already on v1.x?

Run **Upgrade** in the installer. For the changes between 1.x releases, read
[Upgrading](/upgrading).
